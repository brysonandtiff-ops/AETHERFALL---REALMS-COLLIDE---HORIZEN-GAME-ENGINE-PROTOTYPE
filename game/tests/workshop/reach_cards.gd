extends "res://tests/reach_visual_review.gd"
## Export from a 928x522 window to a separate directory for art review.
func run() -> void:
	if not native or not DirAccess.dir_exists_absolute(capture_dir):
		push_error("Set AF_REACH_HERO_CAPTURE_DIR to a writable directory and run graphically.")
		quit(1)
		return
	RenderingServer.render_loop_enabled=false
	change_scene_to_file("res://scenes/levels/realms/unbound_reach/unbound_reach.tscn")
	await scene_changed
	for i in 5: await process_frame
	var reach = current_scene
	reach.normal_hud.hide()
	reach.camera.get_child(0).hide()
	reach.set_physics_process(false)
	for name in ["Crossing","Garden","West","North","Arena"]:
		var pose: Array = VIEWS_3D[name]
		reach.camera.global_position = pose[0]
		reach.camera.look_at(pose[1])
		await process_frame
		RenderingServer.force_draw(true)
		var img := root.get_texture().get_image()
		check(img.save_webp(capture_dir.path_join(name+".webp"),false,.93)==OK,name)
		print(name)
	quit(1 if failures else 0)
