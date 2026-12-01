extends SceneTree
## Scripted native viewport evidence, not a continuous human-played match.
var arena
var output := ""
var failures := 0
var frame_index := 0
var record_video := false

func _initialize() -> void:
	call_deferred("run")

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame
		if record_video and i % 4 == 0:
			await record_frame()

func record_frame() -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var file := output.path_join("frames/frame-%06d.png" % frame_index)
	if img.is_empty() or img.save_png(file) != OK:
		failures += 1
		printerr("FAIL: video frame")
	frame_index += 1

func capture(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img.is_empty() or img.save_png(output.path_join(label + ".png")) != OK:
		failures += 1
		printerr("FAIL: capture " + label)
	if record_video:
		await frames(24)

func run() -> void:
	output = OS.get_environment("AF_CAPTURE_DIR")
	if output.is_empty() or DisplayServer.get_name() == "headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output)
	record_video = OS.get_environment("AF_RECORD_VIDEO") == "1"
	if record_video:
		DirAccess.make_dir_recursive_absolute(output.path_join("frames"))
	arena = load("res://scenes/levels/arenas/starfall_objective_match.tscn").instantiate()
	root.add_child(arena)
	arena.test_override = true
	await frames(2)
	await capture("01-countdown")
	arena.remaining = 0.01
	await frames(4)
	arena.pilot.position = Vector3(0, 3.1, 10)
	await frames(30)
	await capture("02-pursuit")
	arena.pilot.position = Vector3(0, 3.1, 5)
	await frames(10)
	if not arena.in_range():
		failures += 1
		printerr("FAIL: opponent out of range")
	arena.try_attack()
	await frames(2)
	await capture("03-attack")
	for i in range(3):
		arena.attack_delay = 0.0
		arena.try_attack()
		await frames(2)
	if arena.opponent_state.alive():
		failures += 1
		printerr("FAIL: opponent not eliminated")
	await capture("04-elimination")
	arena.opponent_respawn = 0.0
	await frames(4)
	await capture("05-opponent-respawn")
	arena.pilot.position = Vector3(0, 3.1, 0)
	await frames(150)
	await capture("06-objective")
	# Explicit test-only score setup for result screen; not full match completion.
	arena.scores[0] = arena.TARGET_SCORE
	await frames(4)
	await capture("07-victory")
	arena.queue_free()
	await process_frame
	arena = load("res://scenes/levels/arenas/starfall_objective_match.tscn").instantiate()
	root.add_child(arena)
	await frames(2)
	arena.remaining = 0.01
	await frames(4)
	arena.remaining = 0.01
	await frames(4)
	await capture("08-defeat")
	if failures == 0:
		print("PASS: scripted Starfall combat viewport capture")
	quit(0 if failures == 0 else 1)
