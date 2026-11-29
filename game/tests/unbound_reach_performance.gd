extends SceneTree
## Actual real-time renderer throughput sampler. Unlike the 24-fps capture, this
## does not use --fixed-fps. Software-virtual-GPU results are NOT device FPS proof.
var zones := ["Hub","Arena","Rescue"]
func _initialize() -> void:
	call_deferred("measure")

func measure() -> void:
	var output := OS.get_environment("AF_PERF_FILE")
	if DisplayServer.get_name()=="headless" or output.is_empty():
		push_error("Graphical renderer and AF_PERF_FILE required")
		quit(1)
		return
	var packed := load(str(ProjectSettings.get_setting("application/run/main_scene"))) as PackedScene
	if packed == null:
		quit(1)
		return
	var level = packed.instantiate()
	root.add_child(level)
	await process_frame
	if not level.has_method("warp"):
		push_error("Expected interactive Unbound Reach")
		quit(1)
		return
	var samples := []
	for zone in zones:
		level.warp(zone)
		for i in range(8):
			await process_frame
			await RenderingServer.frame_post_draw
		var start_usec := Time.get_ticks_usec()
		for i in range(30):
			await process_frame
			await RenderingServer.frame_post_draw
		var seconds := float(Time.get_ticks_usec()-start_usec)/1000000.0
		samples.append({"zone":zone,"frames":30,"elapsed_seconds":snappedf(seconds,0.001),"measured_fps":snappedf(30.0/maxf(seconds,0.0001),0.1)})
	var result := {
		"method":"unthrottled Godot graphical viewport, 30 sequential frame_post_draw samples per zone after 8 warmup frames",
		"renderer":RenderingServer.get_video_adapter_name(),
		"display_driver":DisplayServer.get_name(),
		"engine":Engine.get_version_info().get("string","unknown"),
		"viewport":str(root.get_visible_rect().size),
		"device_certified":false,
		"source_commit":OS.get_environment("PR_HEAD_SHA"),
		"zones":samples
	}
	var file := FileAccess.open(output,FileAccess.WRITE)
	if file == null:
		push_error("Cannot save measured FPS evidence")
		quit(1)
		return
	file.store_string(JSON.stringify(result,"  ")+"\n")
	file.close()
	print("UNBOUND_REACH_REALTIME_MEASURED: ",JSON.stringify(result))
	quit(0)
