extends "res://scenes/levels/realms/unbound_reach/terrain.gd"
## Common player input, sentry, and arena controls for the hero trials.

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

var stops := STOPS
var hero: Node3D
var player: CharacterBody3D
var camera: Camera3D
var sentry: StaticBody3D
var trace: MeshInstance3D
var status: Label
var controls: Label
var buttons: Array[Button] = []
var cooldowns := PackedFloat32Array()
var pending: Array[int] = []
var player_hp := 100.0
var sentry_hp := 100.0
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
	_reset_touch()
	pending.clear()

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	cooldowns.resize(action_labels.size())
	if not open_picker.is_valid():
		make_world()
	_build_combatants()
	trace = box("ShotTrace", Vector3.ZERO, Vector3.ONE, RED, false, true) as MeshInstance3D
	trace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_setup_kit()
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
	add_child(camera)
	sentry = box("PracticeSentry", SENTRY_POSITION, Vector3(1.15, 2.4, 1.1), Color("482c37")) as StaticBody3D
	var core := box("SentryCore", Vector3(0.0, 0.34, 0.57), Vector3(0.55, 0.55, 0.12), RED, false, true)
	core.reparent(sentry, false)

func _build_controls() -> void:
	controls_layer = CanvasLayer.new()
	add_child(controls_layer)
	var ui := Control.new()
	ui.name = "TrialHUD"
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var summary := VBoxContainer.new()
	ui.add_child(summary)
	summary.position = Vector2(16.0, 14.0)
	status = Label.new()
	summary.add_child(status)
	status.add_theme_constant_override("outline_size", 7)
	status.add_theme_font_size_override("font_size", 20)
	controls = Label.new()
	summary.add_child(controls)
	controls.add_theme_constant_override("outline_size", 6)
	controls.add_theme_font_size_override("font_size", 14)
	var navigation := VBoxContainer.new()
	navigation.name = "TrialNavigation"
	ui.add_child(navigation)
	navigation.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	navigation.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	navigation.offset_top = 14
	navigation.offset_right = -16
	var nav_row := HBoxContainer.new()
	navigation.add_child(nav_row)
	var actions := [["Retry", "RETRY", reset_trial], ["Heroes", return_label, _back_to_title]]
	if return_to_hub.is_valid():
		actions.append(["Hub", "HUB", return_to_hub])
	for nav in actions:
		var button := Button.new()
		button.name = nav[0]
		button.text = nav[1]
		button.custom_minimum_size = Vector2(76, 42)
		button.focus_mode = Control.FOCUS_NONE
		nav_row.add_child(button)
		button.pressed.connect(nav[2])
	if open_picker.is_valid():
		var pressure := CheckButton.new()
		pressure.name = "SentryFire"
		pressure.text = "SENTRY FIRE"
		pressure.custom_minimum_size.y = 44.0
		pressure.size_flags_horizontal = Control.SIZE_SHRINK_END
		pressure.focus_mode = Control.FOCUS_NONE
		pressure.set_pressed_no_signal(sentry_enabled)
		pressure.toggled.connect(_set_sentry_fire)
		navigation.add_child(pressure)
	var bottom := CenterContainer.new()
	ui.add_child(bottom)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -76.0
	bottom.offset_bottom = -12.0
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(row)
	for i in range(action_labels.size()):
		var button := Button.new()
		button.custom_minimum_size = Vector2(76.0, 54.0)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 14)
		button.name = action_labels[i].capitalize()
		button.pressed.connect(_queue_action.bind(i))
		row.add_child(button)
		buttons.append(button)

func _queue_action(action: int) -> void:
	if not finished and action < cooldowns.size() and action not in pending:
		pending.append(action)

func _set_sentry_fire(enabled: bool) -> void:
	sentry_enabled = enabled
	until_shot = 2.0
	_update_hud()

func reset_trial() -> void:
	player.position = START
	player.rotation.y = 0.0
	player.velocity = Vector3.ZERO
	player_hp = max_hp
	sentry_hp = 100.0
	until_shot = 2.0
	trace_left = 0.0
	cooldowns.fill(0.0)
	pending.clear()
	_reset_touch()
	finished = false
	sentry.show()
	trace.hide()
	last_event = "Sentry charging" if sentry_enabled else "Ready to practice"
	_reset_kit()
	_update_view()
	_update_hud()

func _back_to_title() -> void:
	if open_picker.is_valid():
		open_picker.call()
	else:
		get_tree().change_scene_to_file(return_scene)

func _reset_touch() -> void:
	touch_index = -1
	touch_move = Vector2.ZERO

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_reset_touch()
		pending.clear()

func _input(event: InputEvent) -> void:
	# Finish captured drags even when the finger is released over a HUD button.
	if event is InputEventScreenDrag and event.index == touch_index:
		touch_move = ((event.position - touch_start) / 70.0).limit_length()
	elif event is InputEventScreenTouch and not event.pressed and event.index == touch_index:
		_reset_touch()

func _unhandled_input(event: InputEvent) -> void:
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
	elif event is InputEventScreenTouch:
		pad_active = false
		var view := get_viewport().get_visible_rect().size
		if event.pressed and touch_index < 0 and event.position.x < view.x * 0.47 and event.position.y > view.y * 0.25:
			touch_index = event.index
			touch_start = event.position

func _move_player(delta: float) -> void:
	var move := Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))) + touch_move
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
	_animate_movement(speed / move_speed, delta)

func _intended_velocity(move: Vector2) -> Vector2:
	if not move.is_zero_approx():
		player.rotation.y = atan2(-move.x, -move.y)
	return move * move_speed

func _update_view() -> void:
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
		last_event = "%s reduced the hit to %d" % [mitigation_label, damage] if damage < SENTRY_DAMAGE else "Sentry hit for %d" % damage
	else:
		last_event = _cover_message(hit["collider"])

func _finish(won: bool) -> void:
	finished = true
	pending.clear()
	_animate_movement(0.0, 0.0)
	last_event = "Sentry defeated" if won else character_name + " down"
	if won:
		sentry.hide()

func _physics_process(delta: float) -> void:
	if finished:
		return
	_move_player(delta)
	_update_view()
	for i in range(cooldowns.size()):
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
	trace_left = maxf(0.0, trace_left - delta)
	trace.visible = trace_left > 0.0
	_tick_kit(delta)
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
	_update_hud()

func _update_hud() -> void:
	status.text = "%s  %d HP  |  SENTRY  %d HP\n%s" % [character_name.to_upper(), ceili(player_hp), ceili(sentry_hp), last_event]
	var touch := DisplayServer.is_touchscreen_available() or OS.get_environment("AF_FORCE_TOUCH_UI") == "1"
	if finished:
		controls.text = "Retry to play again"
	else:
		var movement := "Drag left side to move" if touch else "WASD to move"
		if pad_active:
			movement = "Left stick to move"
		controls.text = movement + ("  ·  Next shot %.1fs" % until_shot if sentry_enabled else "  ·  Sentry fire off")
	for i in range(buttons.size()):
		var ready := cooldowns[i] <= 0.0
		var key := _action_hint(i, touch)
		buttons[i].text = action_labels[i] + "\n" + (key if ready else "%.1fs" % cooldowns[i])
		buttons[i].disabled = not ready or finished

func _action_hint(index: int, touch: bool) -> String:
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
