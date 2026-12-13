extends SceneTree
## Real native physics smoke, not an online multiplayer test.
var arena
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func require(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL: " + message)

func drive(target: Vector3) -> bool:
	for frame in range(1200):
		var p: Vector3 = arena.pilot.position
		var offset := Vector2(target.x - p.x, target.z - p.z)
		if offset.length() < 0.45:
			arena.test_direction = Vector2.ZERO
			return true
		arena.test_direction = offset.limit_length(1.0)
		await physics_frame
	arena.test_direction = Vector2.ZERO
	printerr("ROUTE_DIAGNOSTIC target=%s position=%s velocity=%s floor=%s" % [target, arena.pilot.position, arena.pilot.velocity, arena.pilot.is_on_floor()])
	for index in range(arena.pilot.get_slide_collision_count()):
		var hit: KinematicCollision3D = arena.pilot.get_slide_collision(index)
		printerr("ROUTE_COLLISION collider=%s normal=%s" % [hit.get_collider(), hit.get_normal()])
	return false

func wait_frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func route_from_spawn(side: float, flank: float) -> bool:
	var route := [Vector3(side * 62, 0, flank * 9), Vector3(side * 46.765, 0, flank * 27), Vector3(side * 54, 0, 0), Vector3(side * 30, 3, 0), Vector3(0, 3, 0)]
	for target in route:
		if not await drive(target):
			return false
	return true

func run() -> void:
	arena = load("res://scenes/levels/arenas/starfall_v2_fixed.tscn").instantiate()
	root.add_child(arena)
	arena.test_override = true
	require(is_instance_valid(arena.v2_visual), "actual V2 visual scene instantiated")
	require(arena.fixed_bodies > 0, "actual V2 fixed collision bodies installed")
	await wait_frames(10)
	require(arena.pilot.is_on_floor(), "proxy settles onto spawn floor")
	# Validate both independent exits from each spawn using native move_and_slide.
	for team in [0, 1]:
		for flank in [-1.0, 1.0]:
			arena.team = team
			arena.active_point = 0
			arena.reset_pilot()
			await wait_frames(5)
			var side := -1.0 if team == 0 else 1.0
			var reached := await route_from_spawn(side, flank)
			require(reached, "team %d exit %s reaches central objective" % [team, flank])
			require(absf(arena.pilot.position.y - 3.0) < 0.6, "ramp and elevated deck height")
	# Stationary hold changes control point and credits selected team.
	arena.active_point = 0
	arena.hold = 0.0
	var old_score: int = arena.scores[arena.team]
	await wait_frames(150)
	require(arena.scores[arena.team] == old_score + 1, "objective scores once")
	require(arena.active_point == 1, "objective rotates north")
	for target in [Vector3(0, 3, -30), Vector3(0, 3, 0), Vector3(0, 3, 30)]:
		require(await drive(target), "walkable north/south spoke: %s" % target)
	# Actual collision: moving straight into the spawn screen cannot cross it.
	arena.team = 0
	arena.reset_pilot()
	await wait_frames(5)
	arena.test_direction = Vector2.RIGHT
	await wait_frames(100)
	arena.test_direction = Vector2.ZERO
	require(arena.pilot.position.x < -59.5, "solid spawn sight screen stops proxy")
	# Native fall recovery (explicit test injection, not a player action).
	arena.pilot.position = Vector3(0, -7, 0)
	await wait_frames(5)
	require(arena.pilot.position.distance_to(arena.SPAWN_A) < 1.0, "fall resets to selected spawn")
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		arena.overview = true
		arena.update_camera()
		await process_frame
		await RenderingServer.frame_post_draw
		var target := OS.get_environment("AF_CAPTURE_DIR")
		if not target.is_empty():
			DirAccess.make_dir_recursive_absolute(target)
			var image := root.get_texture().get_image()
			require(image.save_png(target.path_join("starfall_v2_fixed_overview.png")) == OK, "native viewport screenshot saved")
	if failures.is_empty():
		print("PASS: Starfall V2 fixed physics routes, capture rotation, collision and recovery; no multiplayer or device proof")
	quit(0 if failures.is_empty() else 1)
