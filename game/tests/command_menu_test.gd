extends SceneTree

const Shutdown := preload("res://tests/capture_audio_shutdown.gd")

const HOME := "res://scenes/bootstrap/main.tscn"
const REACH := "res://scenes/levels/realms/unbound_reach/unbound_reach.tscn"
const CAPTURE_DIR := "AF_COMMAND_MENU_CAPTURE_DIR"

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)

func settle() -> void:
	for i in range(4):
		await process_frame

func frame(name: String) -> void:
	var output := OS.get_environment(CAPTURE_DIR)
	if output.is_empty():
		return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(name + ".png")) == OK, "Save " + name)

func click(button: Button) -> void:
	check(button.is_visible_in_tree() and not button.disabled, "Available button: " + button.text)
	if OS.get_environment(CAPTURE_DIR).is_empty():
		button.pressed.emit()
		return
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = button.get_global_rect().get_center()
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)

func back() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_ESCAPE
	event.keycode = KEY_ESCAPE
	event.pressed = true
	root.push_input(event)

func title() -> Control:
	change_scene_to_file(HOME)
	await scene_changed
	await settle()
	return current_scene as Control

func station(menu: Control, id: String) -> Button:
	return menu.get_node("%Drills").get_node(id).find_child("Launch", true, false) as Button

func run() -> void:
	var phase := OS.get_environment("AF_SECONDARY_CAPTURE_PHASE")
	if phase not in ["", "gallery", "practice", "aimdash", "escort", "portals", "compact"]:
		check(false, "Unknown command-menu capture phase: " + phase)
		await Shutdown.finish(self, 1)
		return
	var menu: Control
	var reach: Node
	if phase in ["", "gallery"]:
		menu = await title()
		check(menu.active_page == "Home" and menu.get_node("%PortraitPivot").get_child_count() == 1,
				"Home opens with the imported featured hero")
		await frame("Command_Home")
		click(menu.get_node("%BrowseHeroes"))
		await settle()
		check(current_scene == menu and menu.active_page == "Heroes" and menu.roster.selected.id == "CHR_KRAIT",
				"Home opens the shared gallery and keeps the active role order")
		if menu.active_page != "Heroes":
			await Shutdown.finish(self, 1)
			return
		click(menu.roster.role_tabs["Damage"])
		await settle()
		check(menu.roster.selected.id == "CHR_Lockjaw", "Role tabs choose their own live profile")
		await frame("Command_Heroes")
		click(menu.roster.play)
		await settle()
		reach = current_scene
		check(reach.scene_file_path == REACH and reach.hero_practice.trial.character_name == "Lockjaw" and
				reach.hero_practice.trial.get_world_3d() == reach.get_world_3d(),
				"Gallery starts the selected hero on the shared Reach deck")
		if reach.scene_file_path != REACH:
			await Shutdown.finish(self, 1)
			return
		var hub := reach.hero_practice.trial.controls_layer.find_child("Hub", true, false) as Button
		click(hub)
		await settle()
		check(reach.current_drill == "HUB" and reach.hero_practice.trial == null, "Hub clears the hero session")
		reach.back_to_title()
		await settle()
		menu = current_scene as Control
		check(menu.active_page == "Home", "Return to title opens Home")
	if phase in ["", "practice"]:
		if phase == "practice":
			menu = await title()
		click(menu.get_node("%BrowseDrills"))
		await settle()
		check(menu.active_page == "Practice", "Home opens Practice Lab")
		await frame("Command_Practice_Lab")
		click(station(menu, "HeroTrials"))
		await settle()
		reach = current_scene
		check(reach.scene_file_path == REACH and reach.hero_practice.picker != null,
				"Hero Trials card enters the Reach with its picker open")
	for route in [["AimDash", "TARGET"], ["Escort", "ESCORT"], ["Portals", "PORTAL"]]:
		if not phase.is_empty() and phase != str(route[0]).to_lower():
			continue
		menu = await title()
		click(menu.get_node("%LabNav"))
		await settle()
		click(station(menu, route[0]))
		await settle()
		check(current_scene.scene_file_path == REACH and current_scene.current_drill == route[1],
				"Direct Practice Lab route: " + route[0])
	if phase in ["", "compact"]:
		menu = await title()
		click(menu.get_node("%HeroRoster"))
		await settle()
		click(menu.get_node("%LabNav"))
		await settle()
		back()
		await settle()
		check(menu.active_page == "Home", "Escape returns from Lab after browsing the gallery")
		root.content_scale_size = Vector2i(540, 760)
		root.size = Vector2i(540, 760)
		await settle()
		check(menu.get_node("%Header").vertical and menu.get_node("%HomeLinks").vertical and
				menu.get_node("%EnterRange").get_global_rect().end.x <= menu.size.x,
				"Narrow layout stacks navigation and keeps the launch button onscreen")
		await frame("Command_Compact")
	var audio_drained := await Shutdown.drain(self)
	check(audio_drained, "Audio playback drained before test shutdown")
	if failures == 0:
		if phase.is_empty():
			print("COMMAND_MENU_PASS: Home, Heroes, selected hero in the Reach, four Lab routes, and compact layout")
		else:
			print("COMMAND_MENU_PHASE_PASS: phase=" + phase)
	await Shutdown.finish(self, 0 if failures == 0 else 1)
