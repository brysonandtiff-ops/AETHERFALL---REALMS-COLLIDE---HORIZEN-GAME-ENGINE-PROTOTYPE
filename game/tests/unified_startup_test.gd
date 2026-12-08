extends SceneTree
## Real Godot scene transitions with simulated button presses; no human controller claim.
var failures := PackedStringArray()

func check(ok: bool, description: String) -> void:
	if not ok:
		failures.append(description)
		push_error(description)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := load("res://scenes/bootstrap/main.tscn") as PackedScene
	if scene == null:
		push_error("Cannot load startup scene")
		quit(1)
		return
	var start := scene.instantiate()
	root.add_child(start)
	current_scene = start
	await process_frame
	var enter := start.get_node_or_null("Center/Column/EnterRange") as Button
	check(enter != null and enter.text == "ENTER HERO HUB","Startup shows a selectable Play button")
	if enter == null:
		quit(1)
		return
	enter.pressed.emit()
	await process_frame
	await process_frame
	var level := current_scene
	check(level != null and level.has_method("activate_pedestal"),"Startup Play enters unified Hero Hub")
	if level == null or not level.has_method("activate_pedestal"):
		quit(1)
		return
	check(level.touch_buttons.has("FIRE") and level.touch_buttons.has("AIM") and level.touch_buttons.has("JUMP") and level.touch_buttons.has("RETURN") and level.touch_buttons.has("TITLE"),"One scene has phone actions, aim, jump and navigation")
	check(level.pad.glyph("Dash") == "B" and level.pad.glyph("Title") == "View","Xbox mapping integrates dash and title navigation")
	level.activate_pedestal(0)
	check(level.current_drill == "TARGET", "Hero Hub practice opens target/dash")
	level._request_dash()
	check(level.dash_cooldown > 0.0,"Dash works in unified scene")
	level.return_to_hub()
	check(level.current_drill == "HUB","Return button restores hub mode")
	level.activate_pedestal(1)
	check(level.current_drill == "ESCORT","Escort drill shares same scene")
	level.return_to_hub()
	level.activate_pedestal(2)
	check(level.current_drill == "PORTAL","Portal drill shares same scene")
	level.touch_buttons["TITLE"].pressed.emit()
	await process_frame
	await process_frame
	check(current_scene != null and current_scene.scene_file_path == "res://scenes/bootstrap/main.tscn","Return to Title reloads startup correctly")
	if failures.is_empty(): print("AETHERFALL_UNIFIED_STARTUP_PASS: title -> Hero Hub -> target/dash -> escort -> portal -> title, Xbox and touch bindings in one native scene")
	quit(0 if failures.is_empty() else 1)
