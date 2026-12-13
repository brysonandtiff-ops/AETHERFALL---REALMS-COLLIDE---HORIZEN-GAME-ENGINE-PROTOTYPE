extends "res://scenes/levels/realms/unbound_reach/terrain.gd"
## Common player input, sentry, and arena controls for the hero trials.

const TrialStage := preload("res://scripts/abilities/trial_stage.gd")
const Contact := preload("res://scripts/abilities/contact_burst.gd")
var stage: TrialStage
var contacts := {}
var primary_range := 0.0
var actor_motion: AnimationPlayer
const ReachCast := preload("res://scripts/abilities/reach_cast.gd")
const VIEWMODEL_SCENE := preload("res://scenes/characters/heroes/TrialViewmodel.tscn")
const FIRST_PERSON_FOV := 66.0
const VIEW_MOVEMENT: Array[StringName] = [&"Idle", &"March"]

const START := Vector3(0.0, 0.10, 3.1)
const SENTRY_POSITION := Vector3(0.0, 1.20, -4.2)
const ROOT_LAYER := 4
const SHOT_LAYERS := 1 | ROOT_LAYER
const SENTRY_PERIOD := 2.5
const SENTRY_DAMAGE := 20.0
const KEY_LABELS := ["R", "Q", "E", "F", "G"]
const PAD_LABELS := ["X", "LB", "RB", "B", "↑"]
const KEY_ACTIONS := {KEY_R: 0, KEY_Q: 1, KEY_E: 2, KEY_F: 3, KEY_G: 4}
const PAD_ACTIONS := {JOY_BUTTON_X: 0, JOY_BUTTON_LEFT_SHOULDER: 1,
		JOY_BUTTON_RIGHT_SHOULDER: 2, JOY_BUTTON_B: 3, JOY_BUTTON_DPAD_UP: 4}
@export var hero_scene: PackedScene
@export var character_name := "ThornDell"
@export var max_hp := 100.0
@export var move_speed := 3.5
@export var capsule_radius := 0.72
@export var capsule_height := 3.2
@export var shot_height := 1.45
@export var mitigation_label := "Guard"
@export var return_label := "TITLE"
@export_file("*.tscn") var return_scene := "res://scenes/bootstrap/main.tscn"
@export var camera_offset := Vector3(4.3, 4.4, 7.9)
@export var camera_focus := Vector3(0.0, 1.85, -1.6)
@export var action_labels: Array[String] = ["ATTACK", "ROOT", "VENOM", "GUARD"]
@export var action_cooldowns: Array[float] = [0.65, 4.0, 5.0, 5.0]

@export var first_person_model: PackedScene
var use_world_clips := false
var kit: Dictionary
var world_motion: AnimationPlayer
var viewmodel_actions: Array[StringName] = [&"Cast1", &"Cast2", &"Cast3", &"Cast4", &"Cast5"]
const Viewmodel := preload("res://scripts/abilities/trial_viewmodel.gd")
const Reticle := preload("res://scripts/abilities/trial_reticle.gd")
const RangePad := preload("res://scenes/levels/realms/unbound_reach/range_pad.gd")
var trial_pad := RangePad.new()
var trigger_down := false
var viewmodel: Viewmodel
var viewmodel_motion: AnimationPlayer
var view_button: CheckButton
var reticle: Reticle
var navigation: VBoxContainer
const Display := preload("res://scripts/ui/reach_display.gd")
const TrialHUD := preload("res://scripts/ui/trial_hud.gd")
const ActionButton := preload("res://scripts/ui/action_button.gd")
const TrialResult := preload("res://scripts/ui/trial_result.gd")
const Journal := preload("res://scripts/characters/trial_journal.gd")
var journal: Journal
var mastery_key := ""
var mastery := {}
var initial_seals: Array
var bloodshield_loadout := false
var timed_run := false
var elapsed := 0.0
var cast_count := 0
var hud: TrialHUD
var result: TrialResult
var options: HBoxContainer
var pressure_toggle: CheckButton
var first_person := false
var view_pitch := 0.0
var third_person_fov := 58.0
var look_finger := -1
var owns_pointer := false

var stops := STOPS
var hero: Node3D
var player: CharacterBody3D
var camera: Camera3D
var sentry: StaticBody3D
var trace: MeshInstance3D
var status: Label
var controls: Label
var action_grid: GridContainer
var buttons: Array[Button] = []
var cooldowns := PackedFloat32Array()
var pending: Array[int] = []
var buffered_action := -1
var player_hp := 100.0
var sentry_hp := 100.0:
	set(value):
		if value < sentry_hp and sentry:
			_contact(sentry,Contact.Kind.HIT,sentry_hp-value)
		sentry_hp = value
var until_shot := 2.0
var trace_left := 0.0
var last_event := "Sentry charging"
var finished := false
var pad_active := false
var touch_index := -1
var touch_start := Vector2.ZERO
var touch_move := Vector2.ZERO
var controls_layer: CanvasLayer
var open_picker: Callable
var return_to_hub: Callable
var advance_trial: Callable
var sentry_enabled := true

func use_reach_arena(pick_hero: Callable, leave_arena: Callable, pressure: bool) -> void:
	open_picker = pick_hero
	return_to_hub = leave_arena
	return_label = "HEROES"
	sentry_enabled = pressure
	for child in get_children():
		if child.is_in_group("standalone_trial_scenery"):
			child.free()

func set_picker_paused(paused: bool) -> void:
	set_physics_process(not paused)
	set_process_input(not paused)
	set_process_unhandled_input(not paused)
	controls_layer.visible = not paused
	for animation in [world_motion, viewmodel_motion]:
		if animation:
			animation.speed_scale = 0.0 if paused else 1.0
	if paused:
		_release_pointer()
	elif result:
		result.retry.grab_focus()
	_reset_controls()

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	cooldowns.resize(action_labels.size())
	if not open_picker.is_valid():
		make_world()
	_build_combatants()
	preload("res://scripts/characters/hero_finish.gd").apply(hero)
	if open_picker.is_valid():
		camera_offset *= .71
		camera_focus.x += .52
	if use_world_clips:
		world_motion = hero.find_child("AnimationPlayer", true, false) as AnimationPlayer
		_loop_model_movement(world_motion)
	trace = box("ShotTrace", Vector3.ZERO, Vector3.ONE, RED, false, true) as MeshInstance3D
	trace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_setup_kit()
	actor_motion = hero.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if not kit.is_empty():
		for step in kit.actions[0].get("steps",[]):
			if step.kind == "shot":
				primary_range = step.get("reach",12.)
				break
	_build_controls()
	reset_trial()

func _build_combatants() -> void:
	player = CharacterBody3D.new()
	player.name = character_name + "Player"
	player.collision_layer = 2
	player.floor_snap_length = 0.35
	var capsule := CapsuleShape3D.new()
	capsule.radius = capsule_radius
	capsule.height = capsule_height
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = capsule.height * 0.5
	player.add_child(collider)
	hero = hero_scene.instantiate() as Node3D if hero_scene else Node3D.new()
	hero.name = character_name + "Model"
	hero.rotation.y = PI
	player.add_child(hero)
	add_child(player)
	camera = Camera3D.new()
	camera.fov = 58.0
	camera.current = true
	if open_picker.is_valid():
		camera.set_cull_mask_value(2,false)
	add_child(camera)
	sentry = make_trial_sentry("PracticeSentry", SENTRY_POSITION, Vector3(1.15, 2.4, 1.1))

func make_trial_sentry(label: String, location: Vector3, size: Vector3) -> StaticBody3D:
	var body := box(label, location, size, Color("4c3742")) as StaticBody3D
	# The visible shell shares its centre with the existing gameplay box.
	(body.get_child(1) as MeshInstance3D).hide()
	var plating := preload("res://assets/worlds/realms/Sentry.glb").instantiate() as Node3D
	plating.name = "SentryArmor"
	plating.scale = size / Vector3(1.15,2.2,1.1)
	body.add_child(plating)
	return body

func _build_controls() -> void:
	controls_layer = CanvasLayer.new()
	add_child(controls_layer)
	hud = TrialHUD.new()
	controls_layer.add_child(hud)
	hud.setup(self)
	journal = get_node("/root/ReachDisplay").journal
	mastery_key = Journal.BLOODSHIELD if bloodshield_loadout else hud.hero_id
	status = Label.new()
	controls = Label.new()
	controls.add_theme_color_override("font_color",Color("dbc9f5"))
	for line in [status,controls]:
		line.clip_text = true
		line.clip_contents = true
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(line)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.max_lines_visible = 3
	navigation = VBoxContainer.new()
	navigation.name = "TrialNavigation"
	hud.add_child(navigation)
	var nav_row := HBoxContainer.new()
	navigation.add_child(nav_row)
	var actions := [["Retry", "RETRY", reset_trial], ["Heroes", "HEROES" if open_picker.is_valid() else return_label, _back_to_title]]
	if return_to_hub.is_valid():
		actions.append(["Hub", "HUB", return_to_hub])
	for nav in actions:
		var button := Button.new()
		button.name = nav[0]
		button.text = nav[1]
		button.custom_minimum_size = Vector2(76, 44)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Display.style_button(button)
		button.focus_mode = Control.FOCUS_NONE
		nav_row.add_child(button)
		button.pressed.connect(nav[2])
	options = HBoxContainer.new()
	navigation.add_child(options)
	if open_picker.is_valid():
		pressure_toggle = CheckButton.new()
		pressure_toggle.name = "SentryFire"
		pressure_toggle.text = "SENTRY FIRE"
		pressure_toggle.custom_minimum_size.y = 44.0
		pressure_toggle.size_flags_horizontal = Control.SIZE_SHRINK_END
		pressure_toggle.focus_mode = Control.FOCUS_NONE
		pressure_toggle.set_pressed_no_signal(sentry_enabled)
		pressure_toggle.toggled.connect(_set_sentry_fire)
		Display.style_button(pressure_toggle)
		pressure_toggle.add_theme_font_size_override("font_size",13)
		options.add_child(pressure_toggle)
	action_grid = GridContainer.new()
	action_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_grid.add_theme_constant_override("h_separation",4)
	action_grid.add_theme_constant_override("v_separation",4)
	hud.add_child(action_grid)
	for i in range(action_labels.size()):
		var button := ActionButton.new()
		button.setup(hud.hero_id,action_labels[i],i,action_cooldowns[i])
		button.pressed.connect(_queue_action.bind(i))
		action_grid.add_child(button)
		buttons.append(button)

	if first_person_model:
		_build_first_person()
	hud.layout()
	hud.layout.call_deferred()

func _build_first_person() -> void:
	viewmodel = VIEWMODEL_SCENE.instantiate() as Viewmodel
	controls_layer.add_child(viewmodel)
	controls_layer.move_child(viewmodel, 0)
	trial_pad.load_profile()
	viewmodel_motion = viewmodel.mount(first_person_model)
	_loop_model_movement(viewmodel_motion)

	view_button = CheckButton.new()
	view_button.name = "CameraMode"
	view_button.text = "FIRST PERSON"
	view_button.custom_minimum_size.y = 44.0
	view_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	view_button.focus_mode = Control.FOCUS_NONE
	Display.style_button(view_button)
	view_button.add_theme_font_size_override("font_size",13)
	options.add_child(view_button)
	view_button.toggled.connect(_set_first_person)

	reticle = Reticle.new()
	reticle.name = "AimReticle"
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_layer.add_child(reticle)
	reticle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	reticle.hide()

func _loop_model_movement(animation: AnimationPlayer) -> void:
	if animation:
		for clip in VIEW_MOVEMENT:
			animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR

func _live_target(body: Object) -> bool:
	return body == sentry and sentry_hp > 0.0

func _enemy_health() -> float:
	return sentry_hp

func _contact(target: Node3D, kind: Contact.Kind, amount: float) -> void:
	if Display.reduced or finished or amount <= 0.:
		return
	if not contacts.has(target):
		var batch := Contact.new()
		target.add_child(batch)
		contacts[target] = batch
	contacts[target].trigger(kind,amount,_eye())

func _update_sight() -> void:
	var hit := _ray(_eye(), _eye() + _aim_direction() * 100.0)
	var target := hit.get("collider") as Node3D
	var aimed := not finished and _live_target(target)
	var gap := 0
	if aimed and primary_range > 0.:
		gap = maxi(0,ceili((_eye().distance_to(target.global_position)-primary_range)*10.))
	reticle.update_sight(aimed,not finished and cooldowns[0] <= 0.,gap)

func _set_first_person(enabled: bool) -> void:
	if viewmodel == null or first_person == enabled:
		return
	first_person = enabled
	view_pitch = 0.0
	_reset_controls()
	_release_pointer()
	hero.visible = not enabled
	viewmodel.visible = enabled
	reticle.visible = enabled
	view_button.set_pressed_no_signal(enabled)
	var viewport := viewmodel.get_node("ArmViewport") as SubViewport
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if enabled else SubViewport.UPDATE_DISABLED
	camera.fov = FIRST_PERSON_FOV if enabled else third_person_fov
	_update_view()
	_update_hud()

func _queue_action(action: int) -> void:
	if finished or not is_physics_processing() or action < 0 or action >= cooldowns.size():
		return
	if cooldowns[action] > 0.:
		# Remember only the last deliberate press in the closing window.
		# A rejected cast never repeats, even if its target comes into range.
		if cooldowns[action] <= ActionButton.INPUT_WINDOW:
			buffered_action = action
		return
	if action not in pending:
		pending.append(action)

func _set_sentry_fire(enabled: bool) -> void:
	if not enabled:
		timed_run = false
	sentry_enabled = enabled
	if pressure_toggle:
		pressure_toggle.set_pressed_no_signal(enabled)
	until_shot = 2.0
	if last_event in ["Sentry charging", "Ready to practice"]:
		last_event = "Sentry charging" if enabled else "Ready to practice"
	_update_hud()

func _refresh_mastery() -> void:
	mastery = journal.summary(mastery_key)
	for i in buttons.size():
		var button := buttons[i] as ActionButton
		button.practised = action_labels[i] in journal.records.get(mastery_key,{}).get("casts",[])
		button.queue_redraw()
	hud.queue_redraw()

func reset_trial() -> void:
	elapsed = 0.
	cast_count = 0
	timed_run = sentry_enabled
	_refresh_mastery()
	initial_seals = mastery.seals.duplicate()
	for burst in contacts.values():
		burst.clear()
	for pulse in get_children():
		if pulse is ReachCast:
			pulse.queue_free()
	if stage:
		stage.restore(self)
		stage = null
	if result:
		result.hide()
		result.queue_free()
		result = null
		hud.show()
		if reticle:
			reticle.visible = first_person
	player.position = START
	player.rotation.y = 0.0
	player.velocity = Vector3.ZERO
	player_hp = max_hp
	sentry_hp = 100.0
	until_shot = 2.0
	trace_left = 0.0
	cooldowns.fill(0.0)
	_reset_controls()
	view_pitch = 0.0
	for animation in [world_motion, viewmodel_motion]:
		if animation:
			animation.speed_scale = 1.
			animation.stop()
			_play_model(animation, &"Idle")
	finished = false
	sentry.show()
	trace.hide()
	last_event = "Sentry charging" if sentry_enabled else "Ready to practice"
	_reset_kit()
	_ground_actors()
	_update_view()
	_update_hud()

func _back_to_title() -> void:
	if open_picker.is_valid():
		open_picker.call()
	else:
		get_tree().change_scene_to_file(return_scene)

func _ground_actors() -> void:
	if not arena_stone:
		return
	var feet := TrialStage.MARK if stage else player.position
	if absf(feet.y) > .26:
		feet.x = 120.
	var base := sentry.position if sentry.visible else Vector3.ONE*120.
	arena_stone.set_shader_parameter("actors",Vector4(feet.x,feet.z,base.x,base.z))

func _exit_tree() -> void:
	if arena_stone:
		arena_stone.set_shader_parameter("actors",Vector4.ONE*-120.)
	_release_pointer()

func _release_pointer() -> void:
	if owns_pointer:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		owns_pointer = false

func _reset_controls() -> void:
	buffered_action = -1
	pending.clear()
	trigger_down = false
	trial_pad.clear_state()
	if viewmodel:
		viewmodel.clear_motion()
		reticle.reset_sight()
	touch_index = -1
	touch_move = Vector2.ZERO
	look_finger = -1

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_reset_controls()
		_release_pointer()

func _input(event: InputEvent) -> void:
	if first_person and look_finger >= 0:
		if event is InputEventScreenDrag and event.index == look_finger:
			_turn_view(Display.look_delta(event,.005))
			return
		if event is InputEventScreenTouch and (not event.pressed or event.canceled) and event.index == look_finger:
			look_finger = -1
	# Finish captured drags even when the finger is released over a HUD button.
	if event is InputEventScreenDrag and event.index == touch_index:
		touch_move = ((event.position - touch_start) / 70.0).limit_length()
	elif event is InputEventScreenTouch and (not event.pressed or event.canceled) and event.index == touch_index:
		touch_index = -1
		touch_move = Vector2.ZERO

func _first_person_input(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_V:
			pad_active = false
			_set_first_person(not first_person)
			get_viewport().set_input_as_handled()
			return true
		if event.physical_keycode == KEY_ESCAPE and owns_pointer:
			_release_pointer()
			get_viewport().set_input_as_handled()
			return true
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_RIGHT_STICK:
		pad_active = true
		_set_first_person(not first_person)
		get_viewport().set_input_as_handled()
		return true
	if first_person and not finished:
		if event is InputEventJoypadMotion and event.axis == JOY_AXIS_TRIGGER_RIGHT:
			var threshold: float = trial_pad.settings["RT threshold"]
			if event.axis_value < threshold * 0.65:
				trigger_down = false
			elif not trigger_down and event.axis_value >= threshold:
				trigger_down = true
				pad_active = true
				_queue_action(0)
			return true
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
			pad_active = false
			if owns_pointer:
				_queue_action(0)
			else:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				owns_pointer = true
			get_viewport().set_input_as_handled()
			return true
		if event is InputEventMouseMotion and owns_pointer:
			_turn_view(Display.look_delta(event,.0025))
			return true
		if event is InputEventScreenTouch and event.pressed and look_finger < 0:
			var bounds := get_viewport().get_visible_rect().size
			if event.position.x > bounds.x * 0.53 and event.position.y > bounds.y * 0.25:
				pad_active = false
				look_finger = event.index
				return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if not finished and viewmodel and _first_person_input(event):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		pad_active = false
		var key: Key = event.physical_keycode
		if KEY_ACTIONS.has(key):
			_queue_action(KEY_ACTIONS[key])
		elif key in [KEY_ESCAPE, KEY_F10]:
			_back_to_title()
		elif key == KEY_F2 and open_picker.is_valid():
			open_picker.call()
		elif key == KEY_K and return_to_hub.is_valid():
			return_to_hub.call()
		elif key == KEY_T:
			reset_trial()
	elif event is InputEventJoypadButton and event.pressed:
		pad_active = true
		if PAD_ACTIONS.has(event.button_index):
			_queue_action(PAD_ACTIONS[event.button_index])
		elif event.button_index == JOY_BUTTON_BACK:
			_back_to_title()
		elif event.button_index == JOY_BUTTON_START and return_to_hub.is_valid():
			return_to_hub.call()
		elif event.button_index == JOY_BUTTON_Y:
			reset_trial()
	elif event is InputEventScreenTouch and not finished:
		pad_active = false
		var view := get_viewport().get_visible_rect().size
		if event.pressed and touch_index < 0 and event.position.x < view.x * 0.47 and event.position.y > view.y * 0.25:
			touch_index = event.index
			touch_start = event.position

func _turn_view(delta: Vector2) -> void:
	viewmodel.turn(delta)
	player.rotation.y = wrapf(player.rotation.y - delta.x, -PI, PI)
	view_pitch = clampf(view_pitch - delta.y, -1.1, 1.1)
	# Apply pointer deltas before the next draw even on high refresh displays.
	if first_person and not delta.is_zero_approx():
		_update_view()

func _poll_first_person_pad(delta: float) -> void:
	var joypads := Input.get_connected_joypads()
	if joypads.is_empty():
		trial_pad.axes.fill(0.0)
		return
	for axis in range(4):
		trial_pad.axes[axis] = Input.get_joy_axis(joypads[0], axis)
	var look := trial_pad.look()
	if not look.is_zero_approx() or not trial_pad.move().is_zero_approx():
		pad_active = true
	var rates := Vector2(trial_pad.settings["Horizontal speed"], trial_pad.settings["Vertical speed"])
	_turn_view(look * rates * (PI / 180.0) * delta)

func _move_player(delta: float) -> void:
	var move := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))) + touch_move
	if first_person:
		move += trial_pad.move()
	else:
		var joypads := Input.get_connected_joypads()
		if not joypads.is_empty():
			var stick := Vector2(Input.get_joy_axis(joypads[0], JOY_AXIS_LEFT_X), Input.get_joy_axis(joypads[0], JOY_AXIS_LEFT_Y))
			if stick.length() > 0.2:
				pad_active = true
				move += stick
	var velocity := _intended_velocity(move.limit_length())
	player.velocity.x = velocity.x
	player.velocity.z = velocity.y
	if not player.is_on_floor():
		player.velocity.y -= 21.0 * delta
	player.move_and_slide()
	if player.position.y < -12.0:
		reset_trial()
		return
	var actual := player.get_real_velocity()
	var speed := Vector2(actual.x, actual.z).length() if player.is_on_floor() else 0.0
	if first_person:
		var travel := Vector2(actual.x,actual.z).rotated(player.rotation.y)
		viewmodel.local_motion = (travel / move_speed).limit_length() if player.is_on_floor() else Vector2.ZERO
	_animate_movement(speed / move_speed, delta)
	for animation in [world_motion, viewmodel_motion]:
		if animation and (not animation.is_playing() or animation.current_animation in VIEW_MOVEMENT):
			_play_model(animation, &"March" if speed > 0.13 else &"Idle")
	# The gait follows actual displacement, including analog input and haste.
	for animation in [actor_motion,viewmodel_motion]:
		if animation and animation.current_animation in [&"March",&"Stride"]:
			animation.speed_scale = clampf(speed/move_speed,.38,1.42)
		elif animation:
			animation.speed_scale = 1.

func _intended_velocity(move: Vector2) -> Vector2:
	if first_person:
		return move.rotated(-player.rotation.y) * move_speed
	if not move.is_zero_approx():
		player.rotation.y = atan2(-move.x, -move.y)
	return move * move_speed

func _eye() -> Vector3:
	return player.global_position + Vector3.UP * shot_height

func _aim_direction() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.RIGHT, view_pitch).rotated(Vector3.UP, player.global_rotation.y)

func _update_view() -> void:
	if first_person:
		camera.global_position = _eye()
		camera.look_at(camera.global_position + _aim_direction())
		return
	camera.position = player.position + camera_offset
	camera.look_at(player.position + camera_focus)

func _ray(from: Vector3, to: Vector3, from_sentry := false) -> Dictionary:
	var excluded: Array[RID] = [player.get_rid()]
	if from_sentry:
		excluded.append(sentry.get_rid())
	var query := PhysicsRayQueryParameters3D.create(from, to, SHOT_LAYERS, excluded)
	return get_world_3d().direct_space_state.intersect_ray(query)

func _show_trace(from: Vector3, to: Vector3, tint: Color) -> void:
	if from.distance_squared_to(to) < 0.001:
		return
	trace.position = (from + to) * 0.5
	trace.scale = Vector3(0.038, 0.038, from.distance_to(to))
	trace.look_at(to)
	trace.material_override = material(tint, true)
	trace.show()
	trace_left = 0.15

func _use_action(action: int) -> void:
	if cooldowns[action] <= 0.0 and _cast(action):
		cooldowns[action] = action_cooldowns[action]
		_play_cast_motion(action)

func _play_cast_motion(action: int) -> void:
	# All kits reach this hook after the cast is accepted, including repeat casts.
	cast_count += 1
	for animation in [actor_motion,viewmodel_motion]:
		if animation:
			animation.speed_scale = 1.
	if journal.learn(mastery_key,action_labels[action]):
		_refresh_mastery()
	var effect := ReachCast.new()
	add_child(effect)
	effect.release(self,action)
	if first_person:
		viewmodel.kick(action == 0,effect.palette)
	for animation in [world_motion, viewmodel_motion]:
		if animation:
			_play_model(animation, viewmodel_actions[action], true)

func _play_model(animation: AnimationPlayer, clip: StringName, restart := false) -> void:
	if animation.current_animation != clip:
		animation.play(clip, 0.08)
	elif restart:
		animation.seek(0.0, true)

func _sentry_fire() -> void:
	var origin := sentry.global_position
	var endpoint := player.global_position + Vector3.UP * shot_height
	if origin.distance_to(endpoint) > 20.0:
		return
	var hit := _ray(origin, endpoint, true)
	_show_trace(origin, hit.get("position", endpoint), RED)
	if hit.is_empty():
		var damage := _incoming_damage(SENTRY_DAMAGE)
		player_hp = maxf(0.0, player_hp - damage)
		if damage > 0:
			get_node("/root/ReachDisplay").cue("Hit",-18.0)
			if not Display.reduced and world_motion and world_motion.has_animation(&"Flinch") and world_motion.current_animation in VIEW_MOVEMENT:
				_play_model(world_motion,&"Flinch")
		last_event = "%s reduced the hit to %d" % [mitigation_label, damage] if damage < SENTRY_DAMAGE else "Sentry hit for %d" % damage
	else:
		last_event = _cover_message(hit["collider"])

func _finish(won: bool) -> void:
	if finished:
		return
	finished = true
	_release_pointer()
	_reset_controls()
	player.velocity = Vector3.ZERO
	hud.hide()
	if reticle:
		reticle.hide()
	result = TrialResult.new()
	controls_layer.add_child(result)
	var choices := {"Retry": reset_trial}
	if open_picker.is_valid():
		choices["Change Hero"] = _back_to_title
	else:
		choices[return_label.capitalize()] = _back_to_title
	if return_to_hub.is_valid():
		choices["Hub"] = return_to_hub
	if won and advance_trial.is_valid():
		var candidate := journal.next_trial(mastery_key)
		if not candidate.is_empty():
			choices["Next trial"] = advance_trial.bind(candidate.entry,candidate.role)
	var stats := "Health   %d / %d     ·     Sentry   %d HP" % [maxi(0,ceili(player_hp)),max_hp,maxi(0,ceili(sentry_hp))]
	var ms := maxi(1,roundi(elapsed*1000.))
	var record := false
	if won:
		record = journal.win(mastery_key,ms if timed_run else 0)
	_refresh_mastery()
	var gained := []
	for i in 3:
		gained.append(mastery.seals[i] and not initial_seals[i])
	var review := {"summary":mastery,"gained":gained,"record":record,
			"casts":cast_count,"time":Journal.clock(ms),"timed":timed_run}
	var title := character_name + (" · Bloodshield Tank" if bloodshield_loadout else "")
	review.stage = open_picker.is_valid() and hero_scene != null
	result.present(won,title,stats,hud.portrait,choices,review)
	_animate_movement(0.0, 0.0)
	var outcome := &"Victory" if won else &"Defeat"
	if not Display.reduced and world_motion and world_motion.has_animation(outcome):
		_play_model(world_motion,outcome)
	if review.stage:
		if actor_motion:
			actor_motion.speed_scale = 1.
			if (Display.reduced or not actor_motion.has_animation(outcome)) and actor_motion.has_animation(&"Idle"):
				_play_model(actor_motion,&"Idle")
		stage = TrialStage.new()
		stage.begin(self,won)
	last_event = "Sentry defeated" if won else character_name + " down"
	if won:
		sentry.hide()
	_ground_actors()

func _physics_process(delta: float) -> void:
	if finished:
		if stage:
			stage.frame(self,delta)
		return
	elapsed += delta
	if first_person:
		_poll_first_person_pad(delta)
		viewmodel.local_motion = Vector2.ZERO
	_move_player(delta)
	if not first_person:
		_update_view()
	for i in range(cooldowns.size()):
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
	trace_left = maxf(0.0, trace_left - delta)
	trace.visible = trace_left > 0.0
	var before := _enemy_health() if first_person else 0.0
	_tick_kit(delta)
	if buffered_action >= 0:
		if cooldowns[buffered_action] <= 0.:
			_queue_action(buffered_action)
			buffered_action = -1
		elif cooldowns[buffered_action] > ActionButton.INPUT_WINDOW:
			buffered_action = -1
	for action in pending:
		if sentry_hp > 0.0:
			_use_action(action)
	pending.clear()
	if sentry_enabled:
		until_shot -= delta
	if sentry_hp <= 0.0:
		_finish(true)
	elif sentry_enabled and until_shot <= 0.0:
		until_shot = SENTRY_PERIOD
		_sentry_fire()
		if player_hp <= 0.0:
			_finish(false)
	if first_person and not finished:
		_update_view()
		_update_sight()
		if _enemy_health() < before:
			reticle.confirm_hit()
	_ground_actors()
	_update_hud()

func _update_hud() -> void:
	hud.reserve_hp = 0.
	hud.protection = ""
	hud.resource = ""
	status.text = last_event
	var touch := DisplayServer.is_touchscreen_available() or OS.get_environment("AF_FORCE_TOUCH_UI") == "1"
	if finished:
		controls.text = "Retry to play again"
	else:
		var movement := "Drag left to move" if touch else "WASD to move"
		if pad_active:
			movement = "Left stick to move"
		if first_person:
			movement += ("  ·  Right stick to aim" if pad_active else
					"  ·  Drag right to aim" if touch else "  ·  Esc to release" if owns_pointer else "  ·  Click to aim")
		controls.text = movement + ("  ·  Next shot %.1fs" % until_shot if sentry_enabled else "  ·  Sentry fire off")
	for i in range(buttons.size()):
		var button := buttons[i] as ActionButton
		button.refresh(action_labels[i],_action_hint(i,touch),cooldowns[i])

func _action_hint(index: int, touch: bool) -> String:
	if first_person and index == 0 and pad_active:
		return "RT / X"
	return PAD_LABELS[index] if pad_active else ("Ready" if touch else KEY_LABELS[index])

func _setup_kit() -> void:
	pass

func _reset_kit() -> void:
	pass

func _tick_kit(_delta: float) -> void:
	pass

func _animate_movement(_speed_ratio: float, _delta: float) -> void:
	pass

func _cast(_action: int) -> bool:
	return false

func _incoming_damage(damage: float) -> float:
	return damage

func _cover_message(_collider: Object) -> String:
	return "Shot hit arena cover"
