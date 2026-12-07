extends "res://scenes/levels/realms/unbound_reach/terrain.gd"
## Third-person practice with the archived ThornDell blockout and trial-only tuning.

enum Action { ATTACK, ROOT, VENOM, GUARD }
const ThornDellMotion := preload("res://scripts/characters/thorndell_motion.gd")
const START := Vector3(0.0, 0.10, 3.1)
const MOVE_SPEED := 3.5
const SENTRY_POSITION := Vector3(0.0, 1.20, -4.2)
const ROOT_LAYER := 4
const SHOT_LAYERS := 1 | ROOT_LAYER
const FIELD_RADIUS := 2.8
const FIELD_DPS := 12.0
const GUARD_REDUCTION := 0.60
const SENTRY_PERIOD := 2.5
const COOLDOWNS := [0.65, 4.0, 5.0, 5.0]
const ACTION_LABELS := ["ATTACK", "ROOT", "VENOM", "GUARD"]
const ACTION_GESTURES := [&"attack", &"root", &"venom", &"guard"]
const KEY_LABELS := ["R", "Q", "E", "F"]
const PAD_LABELS := ["X", "LB", "RB", "B"]
const KEY_ACTIONS := {KEY_R: Action.ATTACK, KEY_Q: Action.ROOT, KEY_E: Action.VENOM, KEY_F: Action.GUARD}
const PAD_ACTIONS := {JOY_BUTTON_X: Action.ATTACK, JOY_BUTTON_LEFT_SHOULDER: Action.ROOT,
		JOY_BUTTON_RIGHT_SHOULDER: Action.VENOM, JOY_BUTTON_B: Action.GUARD}
@export var hero_scene: PackedScene

var stops := STOPS
var hero: Node3D
var motion: ThornDellMotion
var player: CharacterBody3D
var camera: Camera3D
var sentry: StaticBody3D
var wall: StaticBody3D
var venom: Node3D
var guard: Node3D
var trace: MeshInstance3D
var status: Label
var controls: Label
var buttons: Array[Button] = []
var cooldowns := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var pending: Array[Action] = []
var player_hp := 100.0
var sentry_hp := 100.0
var wall_left := 0.0
var venom_left := 0.0
var guard_left := 0.0
var until_shot := 2.0
var trace_left := 0.0
var last_event := "Sentry charging"
var finished := false
var pad_active := false
var touch_index := -1
var touch_start := Vector2.ZERO
var touch_move := Vector2.ZERO

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	make_world()
	_build_combatants()
	_build_effects()
	_build_controls()
	reset_trial()

func _build_combatants() -> void:
	player = CharacterBody3D.new()
	player.name = "ThornDellPlayer"
	player.collision_layer = 2
	player.floor_snap_length = 0.35
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.72
	capsule.height = 3.2
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = capsule.height * 0.5
	player.add_child(collider)
	hero = hero_scene.instantiate() as Node3D
	hero.name = "ThornDellModel"
	hero.rotation.y = PI
	player.add_child(hero)
	add_child(player)
	motion = ThornDellMotion.new(hero)
	camera = Camera3D.new()
	camera.fov = 58.0
	camera.current = true
	add_child(camera)
	sentry = box("PracticeSentry", SENTRY_POSITION, Vector3(1.15, 2.4, 1.1), Color("482c37")) as StaticBody3D
	var core := box("SentryCore", Vector3(0.0, 0.34, 0.57), Vector3(0.55, 0.55, 0.12), RED, false, true)
	core.reparent(sentry, false)

func _build_effects() -> void:
	wall = StaticBody3D.new()
	wall.name = "RootBulwark"
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.25, 2.65, 0.68)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.size.y * 0.5
	wall.add_child(collider)
	add_child(wall)
	for i in range(7):
		var height := 2.3 + float(i % 3) * 0.23
		var x := (i - 3) * 0.44
		var post := drum("RootPost", Vector3(x, height * 0.5, 0.0), 0.25, height, Color("54412c"))
		post.reparent(wall, false)
		post.rotation.z = (i - 3) * -0.035
		var thorn := shard(Vector3(x, height - 0.17, 0.0), 0.25, 0.41, GREEN, true)
		thorn.reparent(wall, false)
	venom = Node3D.new()
	venom.name = "VenomField"
	add_child(venom)
	for radius in [FIELD_RADIUS, 1.9, 0.9]:
		var ring_view := ring(Vector3(0.0, 0.08, 0.0), radius, 0.045, Color("aadf45"))
		ring_view.reparent(venom, false)
	guard = Node3D.new()
	guard.name = "GuardAura"
	player.add_child(guard)
	for height in [0.15, 0.52, 0.9]:
		var ring_view := ring(Vector3(0.0, height, 0.0), 1.65 - height * 0.25, 0.047, CYAN)
		ring_view.reparent(guard, false)
	trace = box("ShotTrace", Vector3.ZERO, Vector3.ONE, RED, false, true) as MeshInstance3D
	trace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_controls() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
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
	var navigation := HBoxContainer.new()
	ui.add_child(navigation)
	navigation.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	navigation.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	navigation.offset_top = 14
	navigation.offset_right = -16
	for nav in [["RETRY", reset_trial], ["TITLE", _back_to_title]]:
		var button := Button.new()
		button.text = nav[0]
		button.custom_minimum_size = Vector2(76, 42)
		button.focus_mode = Control.FOCUS_NONE
		navigation.add_child(button)
		button.pressed.connect(nav[1])
	var bottom := CenterContainer.new()
	ui.add_child(bottom)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -76.0
	bottom.offset_bottom = -12.0
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(row)
	for i in range(ACTION_LABELS.size()):
		var button := Button.new()
		button.custom_minimum_size = Vector2(76.0, 54.0)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 14)
		button.name = ACTION_LABELS[i].capitalize()
		button.pressed.connect(_queue_action.bind(i as Action))
		row.add_child(button)
		buttons.append(button)

func _queue_action(action: Action) -> void:
	if not finished and action not in pending:
		pending.append(action)

func reset_trial() -> void:
	player.position = START
	player.rotation.y = 0.0
	player.velocity = Vector3.ZERO
	player_hp = 100.0
	sentry_hp = 100.0
	until_shot = 2.0
	wall_left = 0.0
	venom_left = 0.0
	guard_left = 0.0
	trace_left = 0.0
	cooldowns.fill(0.0)
	pending.clear()
	_reset_touch()
	finished = false
	sentry.show()
	wall.collision_layer = 0
	wall.hide()
	venom.hide()
	guard.hide()
	trace.hide()
	last_event = "Sentry charging"
	motion.reset()
	_update_view()
	_update_hud()

func _back_to_title() -> void:
	get_tree().change_scene_to_file("res://scenes/bootstrap/main.tscn")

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
		elif key == KEY_T:
			reset_trial()
	elif event is InputEventJoypadButton and event.pressed:
		pad_active = true
		if PAD_ACTIONS.has(event.button_index):
			_queue_action(PAD_ACTIONS[event.button_index])
		elif event.button_index == JOY_BUTTON_BACK:
			_back_to_title()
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
	move = move.limit_length()
	if not move.is_zero_approx():
		player.rotation.y = atan2(-move.x, -move.y)
	player.velocity.x = move.x * MOVE_SPEED
	player.velocity.z = move.y * MOVE_SPEED
	if not player.is_on_floor():
		player.velocity.y -= 21.0 * delta
	player.move_and_slide()
	if player.position.y < -12.0:
		reset_trial()
		return
	var actual := player.get_real_velocity()
	var speed := Vector2(actual.x, actual.z).length() if player.is_on_floor() else 0.0
	motion.set_move_ratio(speed / MOVE_SPEED)

func _update_view() -> void:
	camera.position = player.position + Vector3(4.3, 4.4, 7.9)
	camera.look_at(player.position + Vector3(0.0, 1.85, -1.6))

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

func _use_action(action: Action) -> void:
	if cooldowns[action] > 0.0:
		return
	var forward := -player.global_basis.z
	match action:
		Action.ATTACK:
			var origin := player.global_position + Vector3.UP * 1.45
			var aim := sentry.global_position - origin
			var endpoint := origin + forward * 11.0
			if aim.length() < 11.0 and aim.normalized().dot(forward) > 0.78:
				endpoint = sentry.global_position
			var hit := _ray(origin, endpoint)
			if hit.get("collider") == sentry:
				sentry_hp = maxf(0.0, sentry_hp - 25.0)
				last_event = "Attack hit"
			else:
				last_event = "Attack missed"
			_show_trace(origin, hit.get("position", endpoint), GREEN)
		Action.ROOT:
			wall.position = player.position + forward * 2.2
			wall.rotation.y = player.rotation.y
			wall.collision_layer = ROOT_LAYER
			wall.show()
			wall_left = 2.5
			last_event = "Root Bulwark raised"
		Action.VENOM:
			venom.position = player.position + forward * 5.0
			venom.show()
			venom_left = 3.5
			last_event = "Venom Field active"
		Action.GUARD:
			guard.show()
			guard_left = 2.0
			last_event = "Guard Aura active"
	cooldowns[action] = COOLDOWNS[action]
	motion.play_gesture(ACTION_GESTURES[action])

func _sentry_fire() -> void:
	var origin := sentry.global_position
	var endpoint := player.global_position + Vector3.UP * 1.45
	if origin.distance_to(endpoint) > 20.0:
		return
	var hit := _ray(origin, endpoint, true)
	_show_trace(origin, hit.get("position", endpoint), RED)
	if hit.get("collider") == wall:
		last_event = "Root Bulwark blocked the shot"
	elif hit.is_empty():
		var damage := 20.0 * (1.0 - GUARD_REDUCTION if guard_left > 0.0 else 1.0)
		player_hp = maxf(0.0, player_hp - damage)
		last_event = "Guard reduced the hit to 8" if guard_left > 0.0 else "Sentry hit for 20"
	else:
		last_event = "Shot hit arena cover"

func _finish(won: bool) -> void:
	finished = true
	pending.clear()
	motion.set_move_ratio(0.0)
	last_event = "Sentry defeated" if won else "ThornDell down"
	if won:
		sentry.hide()

func _physics_process(delta: float) -> void:
	if finished:
		return
	_move_player(delta)
	_update_view()
	for i in range(cooldowns.size()):
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
	wall_left = maxf(0.0, wall_left - delta)
	guard_left = maxf(0.0, guard_left - delta)
	trace_left = maxf(0.0, trace_left - delta)
	if wall_left <= 0.0 and wall.visible:
		wall.collision_layer = 0
		wall.hide()
	guard.visible = guard_left > 0.0
	trace.visible = trace_left > 0.0
	if venom_left > 0.0:
		if venom.position.distance_to(sentry.position - Vector3.UP * SENTRY_POSITION.y) < FIELD_RADIUS:
			sentry_hp = maxf(0.0, sentry_hp - FIELD_DPS * minf(delta, venom_left))
		venom_left = maxf(0.0, venom_left - delta)
		venom.visible = venom_left > 0.0
	for action in pending:
		if sentry_hp > 0.0:
			_use_action(action)
	pending.clear()
	until_shot -= delta
	if sentry_hp <= 0.0:
		_finish(true)
	elif until_shot <= 0.0:
		until_shot = SENTRY_PERIOD
		_sentry_fire()
		if player_hp <= 0.0:
			_finish(false)
	_update_hud()

func _update_hud() -> void:
	status.text = "THORNDELL  %d HP  |  SENTRY  %d HP\n%s" % [ceili(player_hp), ceili(sentry_hp), last_event]
	var touch := DisplayServer.is_touchscreen_available() or OS.get_environment("AF_FORCE_TOUCH_UI") == "1"
	if finished:
		controls.text = "Retry to play again"
	elif pad_active:
		controls.text = "Left stick to move  ·  Next shot %.1fs" % until_shot
	else:
		controls.text = ("Drag left side to move" if touch else "WASD to move") + "  ·  Next shot %.1fs" % until_shot
	for i in range(buttons.size()):
		var ready := cooldowns[i] <= 0.0
		var key: String = PAD_LABELS[i] if pad_active else ("Ready" if touch else KEY_LABELS[i])
		buttons[i].text = ACTION_LABELS[i] + "\n" + (key if ready else "%.1fs" % cooldowns[i])
		buttons[i].disabled = not ready or finished
