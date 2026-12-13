extends "res://tests/reach_ui_test.gd"
## Starts the optional tour from the real menu. For native layout evidence, set
## AF_REACH_HERO_CAPTURE_DIR and run without --headless.
const Display := preload("res://scripts/ui/reach_display.gd")

func launch(preset: int, still: bool):
	Display.graphics = preset
	Display.reduced = still
	root.get_node("ReachDisplay").apply_graphics()
	change_scene_to_file(HOME)
	await scene_changed
	await ticks(5)
	var menu = current_scene
	var button := menu.get_node("%TourReach") as Button
	var shadows: bool = menu.get_node("%Studio/Key").shadow_enabled
	check(shadows == (preset != Display.Graphics.PERFORMANCE),"Portrait shadow budget")
	if native and preset == Display.Graphics.BALANCED:
		for size in VIEWS:
			await resize_to(size)
			visible_buttons([menu.enter_button,button],"Home "+str(size))
			await capture("Command-"+str(size.x))
		await resize_to(VIEWS[0])
	button.grab_focus()
	press_key(KEY_ENTER)
	await scene_changed
	await ticks(4)
	var world = current_scene
	var tour = world.get_node("ReachTour")
	check(world.current_drill == "HUB" and world.player.position.is_equal_approx(world.HUB_ARRIVAL),"Hub spawn held")
	check(not world.is_physics_processing() and not world.normal_hud.visible and not world.touch_ui.visible,"No drill input or HUD")
	check(root.get_camera_3d() == tour.lens and not tour.lens.get_cull_mask_value(2),"Tour camera excludes navigation signs")
	var air := current_scene.get_node_or_null("ValleyAir") as MeshInstance3D
	check((air == null) == (preset == Display.Graphics.PERFORMANCE),"Performance bypasses cloud pass")
	if air:
		check(air.material_override.get_shader_parameter("contact") == (preset == Display.Graphics.QUALITY),"Contact shading budget")
		check(air.material_override.get_shader_parameter("motion") == (0. if still else 1.),"Weather follows motion preference")
	return tour

func in_hub() -> void:
	await ticks(4)
	var world = current_scene
	check(not world.has_node("ReachTour") and root.get_camera_3d() == world.camera,"Normal camera restored")
	check(world.player.visible and world.normal_hud.visible and world.is_physics_processing(),"Player, HUD and controls restored")
	check(world.current_drill == "HUB" and not world.pad.menu,"No menu or drill leaked through skip")
	check(world.player.position.distance_to(world.HUB_ARRIVAL)<.25,"No movement during tour")

func run() -> void:
	Display.sound = false
	Display.music = false
	var tour = await launch(Display.Graphics.BALANCED,false)
	press_key(KEY_SPACE)
	var held: Transform3D = tour.lens.transform
	await ticks(4)
	check(tour.stopped and tour.lens.transform == held,"Pause holds the camera")
	if native:
		for size in VIEWS:
			await resize_to(size)
			visible_buttons(tour.controls.get_children(),"Tour "+str(size))
			check(root.get_visible_rect().encloses(tour.caption.get_global_rect()),"Caption within view")
			await capture("Tour-"+str(size.x))
		await resize_to(VIEWS[0])
	press_key(KEY_SPACE)
	await ticks(5)
	check(not tour.stopped and tour.lens.transform != held,"Resume continues movement")
	tour.next_button.pressed.emit()
	check(tour.shot == 1 and tour.caption.text == tour.SHOTS[1][0],"Advance by one location")
	press_pad(JOY_BUTTON_B)
	await in_hub()

	tour = await launch(Display.Graphics.QUALITY,true)
	held = tour.lens.transform
	tour._process(10.)
	check(tour.stopped and not tour.pause_button.visible and tour.lens.transform == held and tour.shade.color.a == 0.,"Reduced motion has no dolly or fade")
	for i in tour.SHOTS.size():
		check(tour.shot == i,"Each still available")
		tour.next_button.pressed.emit()
	await in_hub()

	tour = await launch(Display.Graphics.PERFORMANCE,false)
	for i in tour.SHOTS.size():
		check(tour.shot == i,"Each moving shot available")
		tour._process(tour.DURATION)
	await in_hub()
	current_scene.queue_free()
	await ticks(4)
	if failures == 0:
		print("REACH_CINEMATIC_PASS: menu, pause, camera, skip, reduced motion, automatic finish and all three presets")
	quit(int(failures > 0))
