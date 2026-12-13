extends SceneTree
var arena
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + label)

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame

func run() -> void:
	arena = load("res://scenes/levels/arenas/starfall_practice_ai.tscn").instantiate()
	root.add_child(arena)
	arena.test_override = true
	await frames(15)
	arena.pilot.position = Vector3(0, 3.1, 10)
	await frames(30)
	check(arena.bot_body.position.z > 0.5, "bot pursues on central deck")
	arena.opponent_state.health = 25
	var previous: float = arena.bot_body.position.z
	await frames(20)
	check(arena.bot_mode == "RETREAT" and arena.bot_body.position.z < previous - 0.3, "low health retreats")
	await frames(180)
	check(absf(arena.bot_body.position.z) <= 7.1 and arena.bot_body.position.y > 2.0, "bot stays on central deck")
	arena.player_state.hit(arena.opponent_state, 100)
	arena.opponent.hide()
	arena.opponent_respawn = 0.2
	await frames(3)
	check(arena.bot_mode == "DOWN" and arena.bot_body.collision_layer == 0, "down bot has no collision")
	await frames(30)
	check(arena.opponent_state.alive() and arena.bot_body.collision_layer == 1 and arena.opponent.visible, "bot respawns")
	if failures == 0:
		print("PASS: Starfall training AI")
	quit(0 if failures == 0 else 1)
