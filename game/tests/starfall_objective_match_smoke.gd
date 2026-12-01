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
	var scene = load("res://scenes/levels/arenas/starfall_objective_match.tscn")
	arena = scene.instantiate()
	root.add_child(arena)
	current_scene = arena
	arena.test_override = true
	await frames(2)
	check(arena.match_state == "COUNTDOWN", "starts with countdown")
	arena.try_attack()
	check(arena.opponent_state.health == 100, "countdown blocks attack")
	arena.remaining = 0.01
	await frames(3)
	check(arena.match_state == "ACTIVE", "countdown enters active match")
	arena.swap_team()
	check(arena.team == 0, "team locked")
	arena.scores[0] = 3
	await frames(3)
	check(arena.match_state == "FINISHED" and arena.result_text == "VICTORY", "score wins match")
	var old_hp: int = arena.opponent_state.health
	arena.try_attack()
	await frames(3)
	check(arena.opponent_state.health == old_hp, "finished match blocks damage")
	arena.restart_match()
	await process_frame
	await process_frame
	arena = current_scene
	check(is_instance_valid(arena) and arena.match_state == "COUNTDOWN" and arena.scores[0] == 0, "restart resets match")
	arena.remaining = 0.01
	await frames(3)
	arena.remaining = 0.01
	await frames(3)
	check(arena.match_state == "FINISHED" and arena.result_text == "DEFEAT", "timeout loses match")
	if failures == 0:
		print("PASS: Starfall objective match")
	quit(0 if failures == 0 else 1)
