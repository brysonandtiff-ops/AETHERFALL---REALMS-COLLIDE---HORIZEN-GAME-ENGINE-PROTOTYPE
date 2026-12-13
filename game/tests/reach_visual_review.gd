extends "res://tests/reach_ui_test.gd"
## Native resize checks plus a short camera survey. Simulate all input and
## physics ticks but request a draw only at each capture on software renderers.
const VIEWS_3D := {
	"Hub":[Vector3(0,29.72,68),Vector3(0,27.19,55)],
	"Station":[Vector3(3.5,29.72,60),Vector3(3.5,29.8,55)],
	"Arena":[Vector3(0,1.65,8),Vector3(0,1.2,-8)],
	"West":[Vector3(-22,5.7,6),Vector3(-32,4,0)],
	"Garden":[Vector3(24,8.4,6),Vector3(34,7.7,0)],
	"A":[Vector3(-25,17,-26),Vector3(-36,17,-32)],
	"B":[Vector3(25,15,-27),Vector3(36,15,-32)],
	"C":[Vector3(-27,11,25),Vector3(-36,11,32)],
	"D":[Vector3(27,13,25),Vector3(36,13,32)],
	"Crossing":[Vector3(0,2,26),Vector3(0,3,-12)],
	"Valley":[Vector3(32,22,44),Vector3(-4,2,-12)],
	"North":[Vector3(-22,15,-38),Vector3(0,21,-99)],
	"Rescue":[Vector3(33,7.7,-0.5),Vector3(35,7.3,-5)],
	"Cover":[Vector3(4,1.6,1),Vector3(10,1,4)]
}

func run() -> void:
	if not native or not DirAccess.dir_exists_absolute(capture_dir):
		push_error("Run graphically with AF_REACH_HERO_CAPTURE_DIR pointing to a writable directory.")
		quit(1)
		return
	RenderingServer.render_loop_enabled = false
	await super.run()

func escort(reach: Node) -> void:
	await capture("Arrival")
	await super.escort(reach)

func trial_results(reach: Node) -> void:
	await super.trial_results(reach)
	await resize_to(VIEWS[0])
	reach.set_physics_process(false)
	reach.normal_hud.hide()
	reach.camera.get_child(0).hide()
	for label in VIEWS_3D:
		var pose: Array = VIEWS_3D[label]
		reach.camera.global_position = pose[0]
		reach.camera.look_at(pose[1])
		await capture(label)

func capture(label: String) -> void:
	if label.begins_with("Home-") or label.begins_with("Syphra-"):
		# A hidden viewport is first sampled by the main canvas on the next draw.
		# Let its visibility propagate before reading the completed frame.
		for frame in 15:
			await process_frame
		RenderingServer.force_draw(true)
		await process_frame
		if label.begins_with("Home-"):
			await save_view(label)
			for page in ["Practice","Display"]:
				current_scene._show_page(page)
				for frame in 15:
					await process_frame
				await save_view(page+"-"+str(root.size.x))
			current_scene._show_page("Home")
			return
	if label.begins_with("Trial-"):
		# The isolated first-person camera is also updated on demand.
		RenderingServer.force_draw(true)
	await save_view(label)
	if label.begins_with("Trial-"):
		var hands: Image = current_scene.hero_practice.trial.viewmodel.get_node("ArmViewport").get_texture().get_image()
		check(hands.get_used_rect().has_area(),"First-person model renders at "+label)
	if label.begins_with("Syphra-"):
		var preview: Image = current_scene.roster.preview.get_texture().get_image()
		var box := preview.get_used_rect()
		check(box.size.x > preview.get_width()*.08 and box.size.y > preview.get_height()*.08,
				"Gallery model renders at "+label)

func save_view(label: String) -> void:
	await process_frame
	RenderingServer.force_draw(true)
	var img := root.get_texture().get_image()
	check(img.save_png(capture_dir.path_join(label+".png")) == OK,"Capture "+label)
	print(label," ",img.get_size())
