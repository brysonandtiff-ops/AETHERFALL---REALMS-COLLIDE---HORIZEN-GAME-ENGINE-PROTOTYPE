extends SceneTree

const Shutdown := preload("res://tests/capture_audio_shutdown.gd")

const TITLE := "res://scenes/bootstrap/main.tscn"
const TRIAL := "res://scenes/characters/heroes/LockjawTrial.tscn"
const MODEL := "res://assets/characters/heroes/CHR_Lockjaw/Lockjaw_Trial.glb"
const MODEL_SHA := "b1bde1dec83223e9bd08484f125ffd706227e10958b09e4a85bee31e2fcccedd"
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func tap(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func capture(filename: String) -> void:
	var folder := OS.get_environment("AF_LOCKJAW_CAPTURE_DIR")
	if folder.is_empty():
		return
	if DisplayServer.get_name() == "headless" or not DirAccess.dir_exists_absolute(folder):
		check(false, "Lockjaw capture needs a graphical viewport and output directory")
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image != null and not image.is_empty() and image.save_png(folder.path_join(filename)) == OK,
			"Save native Lockjaw capture " + filename)

func run() -> void:
	if change_scene_to_file(TITLE) != OK:
		await Shutdown.finish(self, 1)
		return
	await process_frame
	await process_frame
	current_scene.get_node("%LabNav").pressed.emit()
	var launch := current_scene.get_node_or_null("%LockjawTrial") as Button
	if launch == null:
		check(false, "Title exposes the Lockjaw trial")
		await Shutdown.finish(self, 1)
		return
	launch.pressed.emit()
	await process_frame
	await process_frame
	var level = current_scene
	if level == null or level.scene_file_path != TRIAL:
		check(false, "Title button opens the playable Lockjaw scene")
		await Shutdown.finish(self, 1)
		return
	await ticks(8)
	check(FileAccess.get_sha256(MODEL) == MODEL_SHA, "Trial uses the verified hound export")
	check(level.hero.get_parent() == level.player and level.legs.size() == 4,
			"Hound model and all four leg pivots are mounted on the controllable player")
	check(level.player.is_on_floor() and level.player_hp == 75.0, "Damage trial starts grounded with 75 HP")
	level.set_physics_process(false)
	level.camera.position = level.player.position + Vector3(3.55, 2.45, -4.0)
	level.camera.look_at(level.player.position + Vector3(0.0, 1.05, 0.0))
	await capture("Lockjaw.png")
	level.set_physics_process(true)

	tap(KEY_R)
	await ticks(4)
	check(level.sentry_hp == 100.0 and "missed" in level.last_event, "Bite cannot damage a distant sentry")
	var cover = level.box("TestCover", Vector3(0.0, 1.2, 1.25), Vector3(3.0, 2.4, 0.55), Color.WHITE)
	await ticks(3)
	tap(KEY_Q)
	await ticks(26)
	check(level.player.position.z > 1.5 and level.sentry_hp == 100.0 and "Cover stopped" in level.last_event,
			"Pounce respects solid cover and cannot hit through a wall")
	cover.queue_free()
	await ticks(3)
	level.reset_trial()
	await ticks(8)
	level.buttons[level.Action.POUNCE].pressed.emit()
	await ticks(9)
	check(level.pouncing and level.hero.position.y > 0.03, "Pounce visibly lifts the hound while moving")
	await ticks(19)
	check(level.player.position.z < -1.3 and level.sentry_hp == 76.0 and not level.pouncing,
			"One pounce closes the gap and hits once for 24")
	tap(KEY_Q)
	tap(KEY_R)
	await ticks(5)
	check(level.sentry_hp == 51.0 and not level.pouncing, "Bite follows a pounce and cooldown holds the next pounce")
	tap(KEY_E)
	await ticks(16)
	check(level.bleed_ring.visible and level.sentry_hp < 39.0, "Rend lands and deals damage over time")
	level.set_physics_process(false)
	level.camera.position = level.player.position + Vector3(4.25, 2.55, -3.2)
	level.camera.look_at(level.player.position + Vector3(0.0, 1.1, -1.2))
	await capture("Lockjaw_Rend.png")
	level.set_physics_process(true)
	await ticks(144)
	check(not level.bleed_ring.visible and is_equal_approx(level.sentry_hp, 15.0), "Bleed expires after dealing 24 damage")
	tap(KEY_R)
	await ticks(5)
	check(level.finished and level.sentry_hp == 0.0, "A close-range finisher defeats the sentry")
	level.reset_trial()
	await ticks(8)
	var start: Vector3 = level.player.position
	var facing: float = level.player.rotation.y
	level.until_shot = 0.1
	tap(KEY_F)
	await ticks(18)
	check(level.player.position.z > start.z + 2.0 and is_equal_approx(level.player.rotation.y, facing),
			"Backstep retreats without turning")
	check(level.player_hp == 55.0 and level.sentry_hp == 100.0, "Backstep grants no damage immunity and Retry resets HP")
	tap(KEY_F10)
	await process_frame
	await process_frame
	check(current_scene != null and current_scene.scene_file_path == TITLE, "Lockjaw returns to the title")
	if failures == 0:
		print("LOCKJAW_TRIAL_PASS: exact hound export, title route, melee reach, cover-limited Pounce, Rend expiry, Backstep, victory and reset")
	await Shutdown.finish(self, 0 if failures == 0 else 1)
