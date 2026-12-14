extends SceneTree

const Shutdown := preload("res://tests/capture_audio_shutdown.gd")
## Scripted 24 fps Godot viewport capture of the trial's native input and animation path.

const TRIAL := "res://scenes/characters/heroes/ThornDellTrial.tscn"
const FRAME_COUNT := 168
var shown: Dictionary[StringName, bool] = {}

func _initialize() -> void:
	call_deferred("run")

func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)

func _fail(message: String) -> void:
	push_error("THORNDELL_MOTION_CAPTURE_FAILED: " + message)
	await Shutdown.finish(self, 1)

func run() -> void:
	var output := OS.get_environment("AF_THORNDELL_MOTION_DIR")
	if output.is_empty() or not DirAccess.dir_exists_absolute(output) or DisplayServer.get_name() == "headless":
		await _fail("A graphical viewport and an existing AF_THORNDELL_MOTION_DIR are required")
		return
	if change_scene_to_file(TRIAL) != OK:
		await _fail("Could not load ThornDell Trial")
		return
	await process_frame
	await process_frame
	var level = current_scene
	level.until_shot = 2.65
	var initial_health: float = level.sentry_hp
	var initial_position: Vector3 = level.player.position
	var saw_block := false
	var saw_guard := false
	for frame in range(FRAME_COUNT):
		match frame:
			12: _key(KEY_W, true)
			34: _key(KEY_W, false)
			42: _tap(KEY_R)
			59: _tap(KEY_Q)
			83: _tap(KEY_E)
			112: _tap(KEY_F)
			139: _tap(KEY_R)
		await process_frame
		var position: Vector3 = level.player.position
		level.camera.position = position + Vector3(7.2, 3.9, -4.3)
		level.camera.look_at(position + Vector3(0.0, 1.76, -2.0))
		await RenderingServer.frame_post_draw
		shown[level.motion.gait.current_animation] = true
		shown[level.motion.gesture.current_animation] = true
		saw_block = saw_block or "blocked" in level.last_event
		saw_guard = saw_guard or "reduced" in level.last_event
		var image := root.get_texture().get_image()
		if image == null or image.is_empty() or image.save_png(output.path_join("frame-%03d.png" % frame)) != OK:
			await _fail("Could not save frame %d" % frame)
			return
	for sequence in [&"idle", &"walk", &"attack", &"root", &"venom", &"guard"]:
		if not shown.has(sequence):
			await _fail("Missing animation %s" % sequence)
			return
	if level.player.position.distance_to(initial_position) < 2.0 or level.sentry_hp >= initial_health or not saw_block or not saw_guard:
		await _fail("The recording did not exercise movement, damage, shot blocking and Guard mitigation")
		return
	print("THORNDELL_MOTION_CAPTURE_PASS: %d rendered frames, walk and four combat gestures" % FRAME_COUNT)
	await Shutdown.finish(self, 0)
