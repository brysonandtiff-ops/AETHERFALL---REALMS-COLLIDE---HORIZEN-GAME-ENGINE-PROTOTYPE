extends "res://scripts/abilities/roster_trial.gd"

const Kits := preload("res://scripts/characters/roster_kits.gd")
const VIEWMODEL_SCENE := preload("res://scenes/characters/heroes/KraitorViewmodel.tscn")
const ACTION_MOTION: Array[StringName] = [&"RiftKnuckles", &"VaultDrive", &"GuardianIntercept", &"Breakthrough", &"Rescue"]
const MOVEMENT_MOTION: Array[StringName] = [&"Idle", &"March"]
const FIRST_PERSON_FOV := 66.0

var motion: AnimationPlayer
var viewmodel_motion: AnimationPlayer
var viewmodel: SubViewportContainer
var view_button: CheckButton
var reticle: Label
var navigation: VBoxContainer
var trial_window: Window
var original_scale_size: Vector2i
var original_scale_aspect: Window.ContentScaleAspect
var first_person := false
var view_pitch := 0.0
var third_person_fov := 58.0
var look_finger := -1
var owns_pointer := false

func _ready() -> void:
	configure({"id": "CHR_KRAIT", "name": "K.R.A.I.T.O.R"}, Kits.KITS.CHR_KRAIT, "", "Tank")
	super._ready()

func _setup_kit() -> void:
	super._setup_kit()
	motion = hero.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_loop_movement(motion)
	third_person_fov = camera.fov

func _build_controls() -> void:
	super._build_controls()
	viewmodel = VIEWMODEL_SCENE.instantiate() as SubViewportContainer
	controls_layer.add_child(viewmodel)
	controls_layer.move_child(viewmodel, 0)
	viewmodel_motion = viewmodel.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_loop_movement(viewmodel_motion)
	viewmodel.resized.connect(_fit_viewmodel)
	_fit_viewmodel()

	navigation = controls_layer.find_child("TrialNavigation", true, false) as VBoxContainer
	trial_window = get_tree().root
	trial_window.size_changed.connect(_fit_trial_layout)
	view_button = CheckButton.new()
	view_button.name = "CameraMode"
	view_button.text = "FIRST PERSON"
	view_button.custom_minimum_size.y = 44.0
	view_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	view_button.focus_mode = Control.FOCUS_NONE
	navigation.add_child(view_button)
	view_button.toggled.connect(_set_first_person)

	reticle = Label.new()
	reticle.name = "AimReticle"
	reticle.text = "+"
	reticle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reticle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle.add_theme_font_size_override("font_size", 21)
	reticle.add_theme_constant_override("outline_size", 5)
	controls_layer.add_child(reticle)
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	reticle.hide()

func _loop_movement(animation: AnimationPlayer) -> void:
	if animation:
		for clip in MOVEMENT_MOTION:
			if animation.has_animation(clip):
				animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR

func _fit_viewmodel() -> void:
	if viewmodel.size.y > 0.0:
		var arms := viewmodel.get_node("ArmViewport/Arms") as Node3D
		arms.scale.x = clampf(viewmodel.size.aspect() / 1.60, 0.30, 1.0)

func _set_first_person(enabled: bool) -> void:
	if first_person == enabled:
		return
	if enabled:
		original_scale_size = trial_window.content_scale_size
		original_scale_aspect = trial_window.content_scale_aspect
	first_person = enabled
	view_pitch = 0.0
	_reset_touch()
	_release_pointer()
	hero.visible = not enabled
	viewmodel.visible = enabled
	reticle.visible = enabled
	view_button.set_pressed_no_signal(enabled)
	var viewport := viewmodel.get_node("ArmViewport") as SubViewport
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if enabled else SubViewport.UPDATE_DISABLED
	camera.fov = FIRST_PERSON_FOV if enabled else third_person_fov
	if enabled:
		_fit_trial_layout()
	else:
		_restore_trial_layout()
	_update_view()
	_update_hud()

func _fit_trial_layout() -> void:
	if first_person and trial_window.size.x < trial_window.size.y:
		navigation.offset_top = 113.0
		trial_window.content_scale_size = Vector2i(480, 820)
		trial_window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	elif first_person:
		_restore_trial_layout()

func _restore_trial_layout() -> void:
	navigation.offset_top = 14.0
	trial_window.content_scale_size = original_scale_size
	trial_window.content_scale_aspect = original_scale_aspect

func _reset_kit() -> void:
	super._reset_kit()
	view_pitch = 0.0
	for animation in [motion, viewmodel_motion]:
		if animation:
			animation.stop()
	_play_models(&"Idle", 0.0)

func set_picker_paused(paused: bool) -> void:
	super.set_picker_paused(paused)
	for animation in [motion, viewmodel_motion]:
		if animation:
			animation.speed_scale = 0.0 if paused else 1.0
	if paused:
		_release_pointer()

func _exit_tree() -> void:
	_release_pointer()
	if first_person and is_instance_valid(trial_window):
		_restore_trial_layout()

func _release_pointer() -> void:
	if owns_pointer:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		owns_pointer = false

func _reset_touch() -> void:
	super._reset_touch()
	look_finger = -1

func _input(event: InputEvent) -> void:
	if first_person and look_finger >= 0:
		if event is InputEventScreenDrag and event.index == look_finger:
			_turn_view(event.screen_relative * 0.005)
			return
		if event is InputEventScreenTouch and not event.pressed and event.index == look_finger:
			look_finger = -1
	super._input(event)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_V:
			_set_first_person(not first_person)
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_ESCAPE and owns_pointer:
			_release_pointer()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_RIGHT_STICK:
		_set_first_person(not first_person)
		get_viewport().set_input_as_handled()
		return
	if first_person:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
			if owns_pointer:
				_queue_action(0)
			else:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				owns_pointer = true
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseMotion and owns_pointer:
			_turn_view(event.screen_relative * 0.0025)
			return
		if event is InputEventScreenTouch and event.pressed and look_finger < 0:
			var bounds := get_viewport().get_visible_rect().size
			if event.position.x > bounds.x * 0.53 and event.position.y > bounds.y * 0.25:
				look_finger = event.index
				return
	super._unhandled_input(event)

func _turn_view(delta: Vector2) -> void:
	player.rotation.y = wrapf(player.rotation.y - delta.x, -PI, PI)
	view_pitch = clampf(view_pitch - delta.y, -1.1, 1.1)

func _move_player(delta: float) -> void:
	if first_person:
		var pads := Input.get_connected_joypads()
		if not pads.is_empty():
			var stick := Vector2(Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_X), Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_Y))
			if stick.length() > 0.18:
				_turn_view(stick * (1.9 * delta))
	super._move_player(delta)

func _walk_velocity(move: Vector2) -> Vector2:
	if first_person:
		return move.rotated(-player.rotation.y) * move_speed
	return super._walk_velocity(move)

func _aim_direction() -> Vector3:
	if first_person:
		return Vector3.FORWARD.rotated(Vector3.RIGHT, view_pitch).rotated(Vector3.UP, player.global_rotation.y)
	return super._aim_direction()

func _update_view() -> void:
	if first_person:
		camera.global_position = _eye()
		camera.look_at(camera.global_position + _aim_direction())
	else:
		super._update_view()

func _cast(action: int) -> bool:
	if not super._cast(action):
		return false
	_play_models(ACTION_MOTION[action], 0.08, true)
	return true

func _animate_movement(speed: float, delta: float) -> void:
	if motion == null:
		super._animate_movement(speed, delta)
	elif not motion.is_playing() or motion.current_animation in MOVEMENT_MOTION:
		var clip := &"March" if speed > 0.13 else &"Idle"
		if motion.current_animation != clip:
			_play_models(clip, 0.13)

func _play_models(clip: StringName, blend: float, restart := false) -> void:
	for animation in [motion, viewmodel_motion]:
		if animation and animation.has_animation(clip):
			if animation.current_animation != clip:
				animation.play(clip, blend)
			elif restart:
				animation.seek(0.0, true)
