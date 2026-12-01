extends SceneTree
var failures := 0
var arena

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + label)

func run() -> void:
	arena = load("res://scenes/levels/arenas/starfall_practice_combat.tscn").instantiate()
	root.add_child(arena)
	arena.test_override = true
	await physics_frame
	await physics_frame
	arena.try_attack()
	check(arena.opponent_state.health == 100, "out of range attack rejected")
	arena.pilot.position = Vector3(0, 3.1, 5)
	for i in range(10):
		await physics_frame
	check(arena.in_range(), "central practice opponent accessible")
	for i in range(4):
		arena.attack_delay = 0.0
		arena.try_attack()
	check(not arena.opponent_state.alive() and arena.player_state.eliminations == 1, "four hits eliminate opponent")
	arena.opponent_respawn = 0.0
	for i in range(3):
		await physics_frame
	check(arena.opponent_state.alive() and arena.opponent.visible, "opponent respawns")
	arena.opponent_state.hit(arena.player_state, 100)
	arena.respawn_delay = 0.0
	for i in range(3):
		await physics_frame
	check(arena.player_state.alive() and arena.player_state.deaths == 1, "player respawns")
	check(arena.pilot.position.distance_to(arena.SPAWN_A) < 1.0, "player returns to spawn")
	if failures == 0:
		print("PASS: Starfall practice combat")
	quit(0 if failures == 0 else 1)
