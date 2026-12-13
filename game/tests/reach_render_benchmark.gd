extends "res://tests/reach_hero_playtest_test.gd"
## Compare work submitted by identical fixed-step poses in the GL renderer.
## The timer includes GPU readback, excludes physics and PNG encoding, and
## is only meaningful relative to an identical run on the same machine.

var samples := 9

func sample(label: String) -> void:
	var times: Array[float] = []
	var frame: Image
	for i in samples + 3:
		await process_frame
		var begin := Time.get_ticks_usec()
		RenderingServer.force_draw(true)
		frame = root.get_texture().get_image()
		if i >= 3:
			times.append((Time.get_ticks_usec()-begin)*.001)
	times.sort()
	var draws := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var primitives := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	check(draws > 0 and primitives > 0 and frame.get_size() == root.size,"Rendered "+label)
	print("SAMPLE ",label," ",root.size," draws ",draws," prim ",primitives,
			" median ",times[samples >> 1]," ms ",times)
	if not capture_dir.is_empty():
		check(frame.save_png(capture_dir.path_join(label+".png")) == OK,"Capture "+label)

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("The render benchmark needs a graphical viewport")
		quit(1)
		return
	RenderingServer.render_loop_enabled = false
	# Use preferences from an isolated HOME. Keep this runner usable on 0.5.19.
	change_scene_to_file("res://scenes/levels/realms/unbound_reach/unbound_reach.tscn")
	await scene_changed
	await ticks(12)
	var reach = current_scene
	print("Render scale ",root.scaling_3d_scale," MSAA ",root.msaa_3d,
			" shadow distance ",reach.get_node("Sun").directional_shadow_max_distance)
	await sample("Hub")
	reach.warp("Arena")
	reach.player.position.z = 24
	await sample("Crossing")
	reach.warp("Rescue")
	await sample("Garden")
	var practice = reach.hero_practice
	practice.open_picker()
	await process_frame
	var trial = await choose(practice,"Damage","CHR_Syphra")
	trial._set_sentry_fire(false)
	trial.reset_trial()
	trial._set_first_person(true)
	await sample("First")
	trial._set_first_person(false)
	await sample("Arena")
	quit(int(failures>0))
