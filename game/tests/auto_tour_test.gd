extends SceneTree
## Synthetic walkthrough checks: genuine Godot scene graph, not physical device input.
var failed := PackedStringArray()

func check(ok: bool, message: String) -> void:
	if not ok:
		failed.append(message)
		push_error("AUTO_TOUR_TEST: "+message)

func ticks(count: int = 2) -> void:
	for i in range(count):
		await physics_frame

func press(level: Node, code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	level._unhandled_input(e)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var packed := load("res://scenes/bootstrap/main.tscn") as PackedScene
	if packed == null:
		push_error("Auto tour cannot load real title screen")
		quit(1)
		return
	var title := packed.instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	var manual := title.get_node_or_null("Center/Column/EnterRange") as Button
	var auto := title.get_node_or_null("Center/Column/AutoTour") as Button
	check(manual != null and auto != null, "Both manual Play and Auto Tour buttons exist")
	if manual == null or auto == null:
		quit(1)
		return
	check("OFF" in auto.text, "Auto tour starts OFF on the title screen")
	manual.pressed.emit()
	await process_frame
	await process_frame
	var level = current_scene
	check(level != null and level.has_method("_toggle_auto_tour"),"Manual Play enters the unified level")
	if level == null or not level.has_method("_toggle_auto_tour"):
		quit(1)
		return
	check(not level.auto_tour.running and not level.cinematic_mode,"Manual Play never autostarts")
	check(not level.auto_status_panel.visible,"Progress backdrop hidden during normal manual play")
	level.back_to_title()
	await process_frame
	await process_frame
	title = current_scene
	auto = title.get_node_or_null("Center/Column/AutoTour") as Button
	check(auto != null and "OFF" in auto.text, "Returning to title restores OFF default")
	if auto == null:
		quit(1)
		return
	auto.pressed.emit()
	await process_frame
	await process_frame
	level = current_scene
	if level == null or not level.has_method("_toggle_auto_tour"):
		push_error("Auto Tour button did not enter actual Hero Hub")
		quit(1)
		return
	var tour = level.auto_tour
	check(tour.running and level.cinematic_mode,"Title auto button begins protected tour")
	check(tour.index == 0 and tour.title().contains("HERO HUB"),"First location is Hero Hub")
	check(tour.STAGES.size() == 15, "All 15 inspection stages are present")
	check(level.auto_toggle.visible and level.auto_toggle.text == "AUTO: ON","Visible in-game button indicates ON")
	check(level.auto_status_panel.visible,"Inspection progress has its own contrast backdrop")
	check(level.auto_status_panel.mouse_filter == Control.MOUSE_FILTER_IGNORE,"Inspection backdrop never steals player input")
	var status_style := level.auto_status_panel.get_theme_stylebox("panel") as StyleBoxFlat
	check(status_style != null and status_style.bg_color.a >= 0.8,"Inspection backdrop stays opaque enough over bright skies")
	for view in [Vector2(844,390),Vector2(390,844),Vector2(1024,768)]:
		level._layout_auto_ui(view)
		var area := Rect2(level.auto_status_panel.position,level.auto_status_panel.size)
		var action_area := Rect2(level.auto_toggle.position,level.auto_toggle.size)
		var inside: bool = area.position.x >= 0 and area.position.y >= 0 and area.end.x <= view.x and area.end.y <= view.y
		check(inside and not area.intersects(action_area),"Inspection plate fits and avoids toggle at %dx%d" % [int(view.x),int(view.y)])
		var stats_rect: Rect2 = (level.normal_hud.get_child(0) as Control).get_rect()
		check(not area.intersects(stats_rect),"Tour progress never covers existing player HUD statistics")
		var label_area := Rect2(level.auto_status.position,level.auto_status.size)
		check(area.encloses(label_area),"Inspection text stays inside its plate")
	level._layout_auto_ui(root.get_visible_rect().size)
	check(tour.remaining() >= 6 and tour.remaining() <= 7,"Tour holds each stop for readable inspection")
	# No synthetic gamepad fire may leak into tour mode.
	var before_shots: int = level.shots
	var rt := InputEventJoypadMotion.new()
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = 0.95
	rt.device = 7
	level._unhandled_input(rt)
	await ticks()
	check(level.shots == before_shots, "Manual trigger events ignored while Auto ON")
	var expected := ["HUB","TARGET","DRONES","ESCORT","PORTAL_A","PORTAL_B",
		"SUPPORT","TOUCH","SNIPER_A","SNIPER_B","SNIPER_C","SNIPER_D","ARCH","SETTINGS","RETURN"]
	for pos in range(1,expected.size()):
		tour.advance()
		await ticks(2)
		check(str(tour.STAGES[tour.index]["id"]) == expected[pos],"Tour stage %d order" % pos)
		if expected[pos] == "TARGET":
			check(level.current_drill == "TARGET", "Target drill truly starts")
			tour.elapsed = 1.75
			tour._physics_process(0.02)
			check(level.shots > before_shots, "Tour demonstrates actual firing")
			tour.elapsed = 3.15
			tour._physics_process(0.02)
			check(level.dash_cooldown > 0, "Tour demonstrates dash on the actual player")
		if expected[pos] == "ESCORT":
			await ticks(3)
			check(level.current_drill == "ESCORT" and level.shield_ring.visible, "Tour demonstrates Warden guard")
		if expected[pos] == "SUPPORT":
			check(level.holding_use and level.player.position.distance_to(level.pods[0].position)<3.0,"Tour holds support recovery close to ally")
		if expected[pos] == "TOUCH":
			check(level.touch_ui.visible and tour.preview_touch_ui,"Touch HUD preview is actually visible")
			for button in level.touch_buttons.values():
				check((button as Button).mouse_filter == Control.MOUSE_FILTER_IGNORE,"Touch preview doesn't inject gameplay")
		if expected[pos] == "SETTINGS":
			check(level.pad.menu and level.settings_panel.visible,"Tour exposes actual Xbox settings overlay")
			check(level.auto_toggle.visible,"AUTO OFF remains accessible above controller settings")
			# Model the actual centered 570×426 controller panel with the same
			# margin used by the reviewed native scene. Resize the Auto Tour
			# plate at each viewport without changing device display settings.
			for view in [Vector2(960,540),Vector2(844,390),Vector2(390,844),Vector2(1024,768)]:
				level._layout_auto_ui(view)
				var modal_bounds := Rect2(Vector2(view.x*0.5-285.0,view.y*0.5-213.0),Vector2(570,426))
				var plate_bounds := Rect2(level.auto_status_panel.position,level.auto_status_panel.size)
				check(not level.auto_status_panel.visible or not plate_bounds.intersects(modal_bounds),
					"Auto Tour progress never obstructs Xbox settings at %dx%d" % [int(view.x),int(view.y)])
				check(level.auto_toggle.visible,"AUTO OFF remains reachable with controller menu open")
			level._layout_auto_ui(root.get_visible_rect().size)
		if expected[pos] == "RETURN":
			check(not level.pad.menu and level.current_drill == "HUB","Settings close without changing saved mappings")
	tour.advance()
	await ticks(2)
	check(tour.index == 0 and tour.loops == 1,"Tour loops automatically until switched OFF")
	# Verify the actual physics timer advances, not only explicit test shortcuts.
	tour.elapsed = float(tour.STAGES[tour.index]["seconds"])-0.08
	await ticks(10)
	check(tour.index == 1 and tour.loops == 1, "Timer automatically moves to the next inspection stage")
	# Tour OFF must hand control back immediately and avoid changing location.
	var here: Vector3 = level.player.position
	level.auto_toggle.pressed.emit()
	await ticks()
	check(not tour.running and not level.cinematic_mode,"AUTO OFF gives manual control back")
	check(here.distance_to(level.player.position)<0.5,"AUTO OFF leaves player where inspection stopped")
	check(level.auto_toggle.text == "AUTO: OFF" and not level.auto_status.visible,"OFF button and status update correctly")
	check(not level.auto_status_panel.visible,"OFF hides progress backdrop completely")
	check(not level.holding_use and level.touch_actions.is_empty() and not level.pad.menu,"No held inputs or modal menu leak after OFF")
	for button in level.touch_buttons.values():
		check((button as Button).mouse_filter == Control.MOUSE_FILTER_STOP,"Touch buttons reenable when tour stops")
	press(level,KEY_F9)
	check(tour.running,"F9 also enables the optional tour")
	press(level,KEY_ESCAPE)
	check(not tour.running, "Escape cancels the tour immediately")
	level.auto_toggle.pressed.emit()
	check(tour.running,"Tour can restart repeatedly")
	var original_binding: String = level.pad.glyph("Interact")
	for i in range(13): tour.advance()
	await ticks()
	check(tour.index == 13 and level.pad.menu, "Controller settings stage remains available")
	level.auto_toggle.pressed.emit()
	await ticks()
	check(not tour.running and not level.pad.menu, "AUTO OFF closes settings even during the modal")
	check(level.pad.glyph("Interact") == original_binding, "Inspecting settings cannot overwrite saved bindings")
	level.auto_toggle.pressed.emit()
	check(tour.running, "AUTO can restart after stopping in settings")
	level._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not tour.running,"Background/focus loss safely stops the tour")
	if failed.is_empty():
		print("AETHERFALL_AUTO_TOUR_PASS: title ON/OFF, 15 scripted locations, real aim/fire/dash/escort, touch preview, Xbox menu, automatic loop, manual regain, F9/Escape and focus recovery")
	quit(0 if failed.is_empty() else 1)
