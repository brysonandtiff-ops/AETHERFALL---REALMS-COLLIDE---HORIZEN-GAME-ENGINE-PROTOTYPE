extends SceneTree
## AF-UNIFIED-PLAYTEST-001: native scene routing, simulated signals only.
const TITLE := "res://scenes/bootstrap/main.tscn"
const HUB := "res://scenes/levels/realms/unbound_reach/unbound_reach.tscn"
const ARENA := "res://scenes/levels/arenas/starfall_objective_match.tscn"
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + label)

func settle() -> void:
	for i in range(5):
		await process_frame

func at(path: String) -> bool:
	return is_instance_valid(current_scene) and current_scene.scene_file_path == path

func run() -> void:
	check(change_scene_to_file(TITLE) == OK, "title loads")
	await settle()
	if not at(TITLE):
		quit(1)
		return
	current_scene.get_node("Center/Column/EnterRange").pressed.emit()
	await settle()
	check(at(HUB), "title enters existing Hero Hub")
	if not at(HUB):
		quit(1)
		return
	var hub = current_scene
	check(hub.touch_buttons.size() == 8, "existing touch controls retained")
	hub.activate_pedestal(0)
	hub.open_starfall()
	await settle()
	check(at(HUB) and hub.current_drill == "TARGET", "arena launch blocked during existing drill")
	hub.return_to_hub()
	hub.auto_tour.start()
	hub.open_starfall()
	await settle()
	check(at(HUB), "arena launch blocked during Auto Tour")
	hub.auto_tour.stop()
	hub.return_to_hub()
	var safe := Rect2(48,14,748,358)
	hub._layout_touch_controls(Vector2(844,390),safe)
	hub._layout_auto_ui(Vector2(844,390),safe)
	var entry := Rect2(hub.starfall_button.position,hub.starfall_button.size)
	check(hub.starfall_button.visible and safe.encloses(entry), "Hub arena entry fits safe area")
	check(not entry.intersects(Rect2(hub.auto_toggle.position,hub.auto_toggle.size)), "Auto Tour remains accessible")
	for button in hub.touch_buttons.values():
		check(not entry.intersects(Rect2(button.position,button.size)), "existing touch button not obstructed")
	hub.starfall_button.pressed.emit()
	await settle()
	check(at(ARENA), "Hub launches actual Starfall objective scene")
	if not at(ARENA):
		quit(1)
		return
	var arena = current_scene
	check(arena.match_state == "COUNTDOWN", "fresh match starts with countdown")
	arena.test_override = true
	arena.advance_match(3.1)
	check(arena.match_state == "ACTIVE", "countdown transitions to combat")
	# Inject a score only to exercise the existing match result transition.
	arena.scores[0] = arena.TARGET_SCORE
	arena.advance_match(0.01)
	check(arena.match_state == "FINISHED" and arena.result_text == "VICTORY", "match result")
	arena.restart_match()
	await settle()
	check(at(ARENA) and current_scene.match_state == "COUNTDOWN" and current_scene.scores[0] == 0, "rematch starts clean")
	if not at(ARENA):
		quit(1)
		return
	current_scene.return_button.pressed.emit()
	await settle()
	check(at(HUB) and current_scene.current_drill == "HUB", "match returns to Hero Hub")
	if not at(HUB):
		quit(1)
		return
	current_scene.back_to_title()
	await settle()
	check(at(TITLE), "existing Hub title navigation works")
	if not at(TITLE):
		quit(1)
		return
	current_scene.get_node("Center/Column/EnterStarfall").pressed.emit()
	await settle()
	check(at(ARENA), "compact screen title fallback launches same arena")
	if failures == 0:
		print("AF_UNIFIED_STARFALL_FLOW_PASS")
	quit(0 if failures == 0 else 1)
