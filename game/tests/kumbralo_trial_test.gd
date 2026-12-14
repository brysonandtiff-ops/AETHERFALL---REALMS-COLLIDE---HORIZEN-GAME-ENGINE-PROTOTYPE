extends SceneTree

const Shutdown := preload("res://tests/capture_audio_shutdown.gd")

const TITLE := "res://scenes/bootstrap/main.tscn"
const TRIAL := "res://scenes/characters/heroes/KumbraloTrial.tscn"
const MODEL := "res://assets/characters/heroes/CHR_Kumbralo/Kumbralo_Trial.glb"
const MODEL_SHA := "96b5f378a6f46a1249ea32fbb94cbc85350a176034ee62f98546f058d50e57fd"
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

func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code, true)
	key(code, false)

func capture(level: Node3D, filename: String, offset: Vector3, focus: Vector3) -> void:
	var folder := OS.get_environment("AF_KUMBRALO_CAPTURE_DIR")
	if folder.is_empty():
		return
	if DisplayServer.get_name() == "headless" or not DirAccess.dir_exists_absolute(folder):
		check(false, "Kumbralo capture needs a graphical viewport and output directory")
		return
	level.set_physics_process(false)
	level.camera.position = level.player.position + offset
	level.camera.look_at(level.player.position + focus)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(image != null and not image.is_empty() and image.save_png(folder.path_join(filename)) == OK,
			"Save native Kumbralo capture " + filename)
	level.set_physics_process(true)

func test_transport(level: Node3D) -> void:
	var left: Node3D = level.allies[0]
	var right: Node3D = level.allies[1]
	var wall = level.box("BoardingWall", Vector3(0.8, 0.8, 3.2), Vector3(0.25, 1.6, 1.6), Color.WHITE)
	left.set_meta("consent_to_ride", false)
	await ticks(3)
	tap(KEY_E)
	await ticks(3)
	check(level.passengers.is_empty(), "Refused and obstructed allies cannot board")
	wall.queue_free()
	await ticks(3)
	level.buttons[level.Action.CARRY].pressed.emit()
	await ticks(3)
	check(level.passengers == [right] and left.visible and not right.visible, "Carry boards only the eligible ally")
	left.set_meta("consent_to_ride", true)
	await ticks(22)
	tap(KEY_E)
	await ticks(3)
	check(level.passengers.size() == 2 and not left.visible and not right.visible, "Two opted-in allies can ride")
	check(level.cargo_lights[0].visible and level.cargo_lights[1].visible, "Both cargo indicators light up")
	var start: Vector3 = level.player.position
	key(KEY_W, true)
	await ticks(23)
	key(KEY_W, false)
	check(level.player.position.z < start.z - 0.5 and level.passengers.size() == 2, "Allies travel with the moving tank")
	await capture(level, "Kumbralo_Transport.png", Vector3(4.8, 3.0, -5.7), Vector3(0, 1.40, 0))
	tap(KEY_E)
	await ticks(3)
	check(level.passengers.size() == 2 and "Both seats occupied" in level.last_event, "Carry respects the two-seat limit")
	level.player.position = Vector3(0.0, 12.0, 19.0)
	level.player.velocity = Vector3.ZERO
	await ticks(3)
	tap(KEY_F)
	await ticks(4)
	check(level.passengers.size() == 2 and "No safe landing" in level.last_event, "An unsafe release keeps both allies aboard")
	level.player.position = Vector3(0.0, 0.10, 2.0)
	level.player.velocity = Vector3.ZERO
	await ticks(8)
	tap(KEY_F)
	await ticks(4)
	check(level.passengers.is_empty() and left.visible and right.visible and "Released 2 allies" in level.last_event,
			"Release unloads both allies together on a valid landing")
	check(absf(left.position.y) < 0.16 and absf(right.position.y) < 0.16
			and left.position.distance_to(right.position) > 0.95 and left.position.distance_to(level.player.position) < 2.0,
			"Released practice allies occupy distinct, grounded spots beside Kumbralo")
	check(not level.cargo_lights[0].visible and not level.cargo_lights[1].visible, "Release clears the cargo indicators")

func test_combat(level: Node3D) -> void:
	level.reset_trial()
	await ticks(8)
	tap(KEY_R)
	await ticks(3)
	check(level.sentry_hp == 100.0 and not level.mist_hitting and "missed" in level.last_event,
			"Distant sentry is outside both Body Bash and Mushroom Mist")
	tap(KEY_Q)
	await ticks(4)
	level.until_shot = 0.01
	await ticks(4)
	check(level.player_hp == 115.0 and level.barrier.visible and "Belly Barrier reduced the hit" in level.last_event,
			"Belly Barrier halves a real sentry shot")
	var cover = level.box("MistCover", Vector3(0.0, 1.0, -3.05), Vector3(1.6, 2.0, 0.28), Color.WHITE)
	await ticks(3)
	level.player.position = Vector3(0.0, 0.10, -1.85)
	await ticks(10)
	check(not level.mist_hitting and level.sentry_hp == 100.0, "Cover blocks Mushroom Mist damage")
	cover.queue_free()
	await ticks(10)
	check(level.mist_hitting and level.sentry_hp < 100.0 and level.mist_spores.visible, "Visible mist damages a nearby exposed sentry")
	await capture(level, "Kumbralo_Mist.png", Vector3(5.7, 3.4, -2.7), Vector3(0, 1.30, -0.7))
	await ticks(42)
	var health: float = level.sentry_hp
	tap(KEY_R)
	await ticks(4)
	check(health - level.sentry_hp >= 22.0 and "Body Bash hit" in level.last_event, "Body Bash lands for 22 at close range")
	await ticks(75)
	check(not level.barrier.visible, "Belly Barrier expires")
	level.until_shot = 0.01
	await ticks(4)
	check(level.player_hp == 95.0, "The next unguarded shot deals full damage")
	level.sentry_hp = 1.0
	await ticks(12)
	check(level.finished and level.sentry_hp == 0.0 and not level.mist_ring.visible, "Mist can finish the sentry and ends with the trial")
	tap(KEY_T)
	await ticks(8)
	check(not level.finished and level.player_hp == 125.0 and level.sentry_hp == 100.0 and level.allies.all(func(ally): return ally.visible),
			"Retry restores the sentry, tank and practice allies")

func run() -> void:
	if change_scene_to_file(TITLE) != OK:
		await Shutdown.finish(self, 1)
		return
	await process_frame
	await process_frame
	current_scene.get_node("%LabNav").pressed.emit()
	var launch := current_scene.get_node_or_null("%KumbraloTrial") as Button
	if launch == null:
		check(false, "Title exposes the Kumbralo trial")
		await Shutdown.finish(self, 1)
		return
	launch.pressed.emit()
	await process_frame
	await process_frame
	var level := current_scene
	if level == null or level.scene_file_path != TRIAL:
		check(false, "Title button opens the Kumbralo trial")
		await Shutdown.finish(self, 1)
		return
	await ticks(8)
	check(FileAccess.get_sha256(MODEL) == MODEL_SHA, "Tank trial uses the expected Blender export")
	check(level.hero.get_parent() == level.player and level.legs.size() == 4 and level.allies.size() == 2,
			"Kumbralo's rigid pivots are mounted on the player alongside the two practice allies")
	check(level.player.is_on_floor() and level.player_hp == 125.0, "Kumbralo starts grounded with 125 HP")
	await capture(level, "Kumbralo.png", Vector3(4.6, 2.9, -5.1), Vector3(0, 1.48, 0))
	await test_transport(level)
	await test_combat(level)
	tap(KEY_F10)
	await process_frame
	await process_frame
	check(current_scene != null and current_scene.scene_file_path == TITLE, "Kumbralo returns to the title")
	if failures == 0:
		print("KUMBRALO_TRIAL_PASS: exact prototype mesh, title route, consent and cover, two moving passengers, safe release, mist, bash, barrier expiry and reset")
	await Shutdown.finish(self, 0 if failures == 0 else 1)
