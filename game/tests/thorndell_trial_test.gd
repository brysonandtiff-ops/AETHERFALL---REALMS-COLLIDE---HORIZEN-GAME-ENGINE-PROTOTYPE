extends SceneTree

const Shutdown := preload("res://tests/capture_audio_shutdown.gd")

const TITLE := "res://scenes/bootstrap/main.tscn"
const TRIAL := "res://scenes/characters/heroes/ThornDellTrial.tscn"
const MODEL := "res://assets/characters/heroes/CHR_ThornDell/ThornDell_Trial.glb"
const MODEL_SHA := "89a8510215b9a187735afb12129a89a1880729057cca6460c6a30c973691a935"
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

func press(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	press(code, true)
	press(code, false)

func capture(filename: String) -> void:
	var folder := OS.get_environment("AF_THORNDELL_CAPTURE_DIR")
	if folder.is_empty():
		return
	if DisplayServer.get_name() == "headless" or not DirAccess.dir_exists_absolute(folder):
		check(false, "ThornDell capture requires a graphical viewport and output directory")
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(not image.is_empty() and image.save_png(folder.path_join(filename)) == OK, "Save native ThornDell capture " + filename)

func check_bind_pose(level: Node) -> void:
	var original := level.hero_scene.instantiate() as Node3D
	original.hide()
	root.add_child(original)
	var original_parts := {}
	for mesh in original.find_children("*", "MeshInstance3D", true, false):
		original_parts[mesh.name] = original.global_transform.affine_inverse() * mesh.global_transform
	level.motion.reset()
	var model_space: Transform3D = level.hero.global_transform.affine_inverse()
	var all_parts_match := true
	for mesh in level.hero.find_children("*", "MeshInstance3D", true, false):
		var rest: Transform3D = model_space * mesh.global_transform
		if not rest.is_equal_approx(original_parts[mesh.name]):
			all_parts_match = false
			break
	check(all_parts_match, "Runtime pivots preserve every imported mesh transform at rest")
	original.free()

func run() -> void:
	if change_scene_to_file(TITLE) != OK:
		await Shutdown.finish(self, 1)
		return
	await process_frame
	await process_frame
	current_scene.get_node("%LabNav").pressed.emit()
	var launch := current_scene.get_node_or_null("%ThornDellTrial") as Button
	if launch == null:
		check(false, "Title exposes the ThornDell trial")
		await Shutdown.finish(self, 1)
		return
	launch.pressed.emit()
	await process_frame
	await process_frame
	var level = current_scene
	if level == null or level.scene_file_path != TRIAL:
		check(false, "Title button opens the playable ThornDell scene")
		await Shutdown.finish(self, 1)
		return
	await ticks(8)
	check(FileAccess.get_sha256(MODEL) == MODEL_SHA, "Trial uses the exact archived GLB bytes")
	check(level.hero.get_parent() == level.player and level.hero.find_children("*", "MeshInstance3D", true, false).size() == 316,
			"All 316 real imported mesh parts are on the controllable player")
	check(level.player.is_on_floor(), "ThornDell stands on arena collision")
	check_bind_pose(level)
	var start: Vector3 = level.player.position
	press(KEY_W, true)
	await ticks(14)
	check(level.motion.gait.current_animation == "walk" and absf(level.motion.joints[&"ShinR"].rotation_degrees.x) > 3.0,
			"Walking plays the gait and visibly bends the shin joint")
	tap(KEY_F)
	await ticks(8)
	check(level.motion.gait.current_animation == "walk" and level.motion.gesture.current_animation == "guard",
			"Guard plays on the upper body while ThornDell keeps stepping")
	press(KEY_W, false)
	check(level.player.position.z < start.z - 0.5, "Keyboard moves the imported ThornDell actor")
	await ticks(12)
	check(level.motion.gait.current_animation == "idle", "Gait returns to idle when movement stops")
	var view := root.get_visible_rect().size
	var touch := InputEventScreenTouch.new()
	touch.index = 12
	touch.position = view * Vector2(0.1, 0.5)
	touch.pressed = true
	root.push_input(touch, true)
	var drag := InputEventScreenDrag.new()
	drag.index = touch.index
	drag.position = touch.position + Vector2(65.0, 0.0)
	root.push_input(drag, true)
	await ticks(14)
	check(level.player.position.x > 0.5, "Touch drag moves the same actor through native physics")
	touch.pressed = false
	touch.position = view * Vector2(0.5, 0.94)
	root.push_input(touch, true)
	check(level.touch_move.is_zero_approx(), "Releasing the movement finger over the HUD clears motion")
	level.reset_trial()
	await ticks(5)

	level.set_physics_process(false)
	level.camera.position = level.player.position + Vector3(-4.9, 3.15, -5.7)
	level.camera.look_at(level.player.position + Vector3(0.0, 1.94, 0.0))
	await capture("ThornDell.png")
	level.set_physics_process(true)

	tap(KEY_Q)
	await ticks(4)
	check(level.wall.visible and level.wall.collision_layer == level.ROOT_LAYER, "Root Bulwark enables a real blocking body")
	check(level.motion.gesture.current_animation == "root", "Root Bulwark plays its own gesture")
	level.until_shot = 0.01
	await ticks(4)
	check(level.player_hp == 100.0 and "blocked" in level.last_event, "The sentry ray hits the Root Bulwark before ThornDell")
	var remaining: float = level.wall_left
	tap(KEY_Q)
	await ticks(3)
	check(level.wall_left < remaining, "Root Bulwark cooldown rejects a repeat cast")

	var venom_hp: float = level.sentry_hp
	level.buttons[level.Action.VENOM].pressed.emit()
	await ticks(15)
	check(level.venom.visible and level.sentry_hp < venom_hp, "The Venom button starts a damage-over-time field in range")
	check(level.motion.gesture.current_animation == "venom", "Venom Field plays its own gesture")
	tap(KEY_F)
	await ticks(3)
	check(level.guard.visible and level.guard_left > 0.0, "Guard Aura activates through keyboard input")
	await capture("ThornDell_Abilities.png")
	level.wall_left = 0.0
	await ticks(3)
	check(not level.wall.visible and level.wall.collision_layer == 0, "An expired Root Bulwark stops blocking")
	level.until_shot = 0.01
	await ticks(4)
	check(is_equal_approx(level.player_hp, 92.0), "Guard Aura reduces an actual sentry hit from 20 damage to 8")

	level.reset_trial()
	await ticks(3)
	tap(KEY_R)
	await ticks(3)
	check(level.sentry_hp == 75.0, "Attack ray damages a real sentry collider")
	check(level.motion.gesture.current_animation == "attack", "Attack plays its own gesture")
	level.until_shot = 0.01
	await ticks(4)
	check(level.player_hp == 80.0, "An unguarded hit applies full damage")
	for i in range(3):
		await ticks(41)
		tap(KEY_R)
		await ticks(3)
	check(level.finished and level.sentry_hp == 0.0 and "defeated" in level.last_event, "Four clear attacks finish the trial")
	level.reset_trial()
	await ticks(4)
	check(not level.finished and level.sentry_hp == 100.0 and level.player_hp == 100.0, "Retry restores combatants and clears ability state")
	check(level.motion.gait.current_animation == "idle" and level.motion.gesture.current_animation == "ready",
			"Retry returns both animation layers to rest")
	for i in range(5):
		level.until_shot = 0.01
		await ticks(3)
	check(level.finished and level.player_hp == 0.0 and "down" in level.last_event, "Repeated sentry hits can defeat ThornDell")
	tap(KEY_F10)
	await process_frame
	await process_frame
	check(current_scene != null and current_scene.scene_file_path == TITLE, "Trial returns to the title")
	var audio_drained := await Shutdown.drain(self)
	check(audio_drained, "Audio playback drained before test shutdown")
	if failures == 0:
		print("THORNDELL_TRIAL_PASS: exact GLB and bind pose, layered gait and gestures, Root cover, Venom DoT, Guard mitigation, attack, victory and retry")
	await Shutdown.finish(self, 0 if failures == 0 else 1)
