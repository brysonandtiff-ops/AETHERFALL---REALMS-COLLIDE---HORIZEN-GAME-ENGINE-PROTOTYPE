extends "res://tests/reach_hero_playtest_test.gd"
## Run with a graphical display, --fixed-fps 24 and AF_REACH_HERO_CAPTURE_DIR.

func run() -> void:
	if capture_dir.is_empty() or DisplayServer.get_name() == "headless":
		push_error("A display and AF_REACH_HERO_CAPTURE_DIR are required")
		quit(1)
		return
	RenderingServer.render_loop_enabled = false
	change_scene_to_file("res://scenes/bootstrap/main.tscn")
	await scene_changed
	current_scene.get_node("%EnterRange").pressed.emit()
	await scene_changed
	var practice: Node = current_scene.hero_practice
	press_key(KEY_F2)
	await process_frame
	var frame := 0
	for id in ["CHR_KRAIT", "CHR_Syphra"]:
		var trial := await choose(practice, "Tank" if id == "CHR_KRAIT" else "Damage", id)
		trial._set_sentry_fire(false)
		press_key(KEY_V)
		RenderingServer.render_loop_enabled = true
		root.size = Vector2i(390, 844)
		await process_frame
		await process_frame
		await capture(id + "-portrait")
		check(trial.controls.get_global_rect().end.y < trial.navigation.get_global_rect().position.y,
				id + " portrait hints clear navigation")
		check(trial.viewmodel.model_camera.position.z > 0.0 and trial.viewmodel.arms.scale.is_equal_approx(
				trial.viewmodel.resting_pose.basis.get_scale()), id + " portrait preserves model proportions")
		for button in trial.buttons:
			check(root.get_visible_rect().encloses(button.get_global_rect()), id + " portrait controls fit")
		root.size = Vector2i(960, 540)
		await process_frame
		await process_frame
		trial.reset_trial()
		trial.touch_move = Vector2.UP
		for i in range(96):
			match i:
				32: trial.touch_move = Vector2.ZERO
				38, 56: trial.buttons[0].pressed.emit()
				74: trial.buttons[1].pressed.emit()
			await capture("frame-%03d" % frame)
			if i == 0:
				check(trial.viewmodel.model_camera.position.is_zero_approx(), id + " landscape framing restored")
			if i == 39:
				check(trial.reticle.hit_left > 0.0, id + " primary hits in live capture")
			frame += 1
		RenderingServer.render_loop_enabled = false
		nav(trial, "Heroes").pressed.emit()
		await process_frame
	RenderingServer.render_loop_enabled = true
	if failures == 0:
		print("FIRST_PERSON_CAPTURE_PASS: ", frame, " gameplay frames")
	quit(0 if failures == 0 else 1)
