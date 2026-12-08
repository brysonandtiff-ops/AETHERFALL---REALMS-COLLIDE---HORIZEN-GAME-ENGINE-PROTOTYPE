extends SceneTree
## Genuine Godot viewport frames from the actual AUTO ON/OFF implementation.
## Preview advances stages faster than the in-app dwell times; no human input claim.
func _initialize() -> void:
	call_deferred("run")

func fail(message: String) -> void:
	push_error("AUTO_TOUR_CAPTURE_FAILED: "+message)
	quit(1)

func run() -> void:
	var output := OS.get_environment("AF_AUTO_CAPTURE_DIR")
	if output.is_empty() or not DirAccess.dir_exists_absolute(output) or DisplayServer.get_name()=="headless":
		fail("A real renderer and AF_AUTO_CAPTURE_DIR are required")
		return
	root.size = Vector2i(960,540)
	var packed := load("res://scenes/bootstrap/main.tscn") as PackedScene
	if packed == null:
		fail("Missing title scene")
		return
	var title := packed.instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	var start := title.get_node_or_null("Center/Column/AutoTour") as Button
	if start == null:
		fail("Actual title Auto Tour button missing")
		return
	var level: Node = null
	var stages := PackedStringArray()
	var stopped := false
	var controller_menu_seen := false
	var touch_preview_seen := false
	var frames := 305
	for frame in range(frames):
		if frame == 18: start.pressed.emit()
		if frame == 37:
			level = current_scene
			if level == null or not level.has_method("_toggle_auto_tour") or not level.auto_tour.running:
				fail("ON did not launch the real unified level")
				return
			stages.append(str(level.auto_tour.STAGES[level.auto_tour.index]["id"]))
		if level != null and frame >= 50 and frame <= 260 and (frame-50)%15 == 0:
			level.auto_tour.advance()
			stages.append(str(level.auto_tour.STAGES[level.auto_tour.index]["id"]))
		if frame == 149 and level != null:
			touch_preview_seen = level.auto_tour.preview_touch_ui and level.touch_ui.visible
		if frame == 239 and level != null:
			controller_menu_seen = level.pad.menu and level.settings_panel.visible
		if frame == 275 and level != null:
			# Press the same visible button a human uses to stop the tour.
			level.auto_toggle.pressed.emit()
		if frame == 286 and level != null:
			stopped = not level.auto_tour.running and not level.cinematic_mode and level.auto_toggle.text=="AUTO: OFF"
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if img == null or img.is_empty() or img.save_png(output.path_join("frame-%03d.png" % frame))!=OK:
			fail("Could not write genuine viewport frame %d" % frame)
			return
		match frame:
			10: img.save_png(output.get_base_dir().get_base_dir().path_join("auto-01-title-off.png"))
			42: img.save_png(output.get_base_dir().get_base_dir().path_join("auto-02-hub-on.png"))
			57: img.save_png(output.get_base_dir().get_base_dir().path_join("auto-03-target.png"))
			87: img.save_png(output.get_base_dir().get_base_dir().path_join("auto-04-warden.png"))
			147: img.save_png(output.get_base_dir().get_base_dir().path_join("auto-05-touch-preview.png"))
			239: img.save_png(output.get_base_dir().get_base_dir().path_join("auto-06-controller-menu.png"))
			288: img.save_png(output.get_base_dir().get_base_dir().path_join("auto-07-off-manual.png"))
	if stages.size()!=16 or not stopped or not controller_menu_seen or not touch_preview_seen:
		fail("Stages=%s, stop=%s, menu=%s, touch=%s" % [stages,stopped,controller_menu_seen,touch_preview_seen])
		return
	print("AETHERFALL_AUTO_TOUR_VISUAL_PASS: 305 genuine viewport frames, title AUTO OFF -> ON -> all 15 inspection stages -> OFF/manual; accelerated stage preview, actual dwell times unchanged; renderer=",RenderingServer.get_video_adapter_name())
	quit(0)
