extends SceneTree
## Continuous camera flight through the native Reach. Run at fixed 24 fps.
## Keep the normal camera lens and scene. Hide only HUD, touch controls and tool.
const TRACK := [
	[Vector3(0,29.72,68), Vector3(0,27.19,55)],
	[Vector3(0,30.5,62), Vector3(1.2,30.5,54)],
	[Vector3(0,35,55), Vector3(1,20,12)],
	[Vector3(-6,29,45), Vector3(-9,5,-24)],
	[Vector3(-16,18,38), Vector3(-31,11,29)],
	[Vector3(-26,12.4,33), Vector3(-38,12,31)],
	[Vector3(-32,13,24), Vector3(-39,9,12)],
	[Vector3(-31,10,14), Vector3(-33,4.7,0)],
	[Vector3(-26,6.7,4), Vector3(-32,5.2,0)],
	[Vector3(-26,8.3,-6), Vector3(-35,10,-21)],
	[Vector3(-29,16,-20), Vector3(-38,18,-35)],
	[Vector3(-30,20,-31), Vector3(-40,20,-44)],
	[Vector3(-22,20,-42), Vector3(-8,21,-90)],
	[Vector3(-8,15,-49), Vector3(0,24,-105)],
	[Vector3(9,15,-48), Vector3(0,24,-105)],
	[Vector3(17,17,-46), Vector3(31,18,-57)],
	[Vector3(22,17,-41), Vector3(35,17,-38)],
	[Vector3(26,16,-31), Vector3(38,16,-32)],
	[Vector3(30,14,-21), Vector3(40,11,-10)],
	[Vector3(32,11,-12), Vector3(36,7.5,0)],
	[Vector3(33,8.4,-3), Vector3(38,7.6,4)],
	[Vector3(33,8.8,5), Vector3(38,8.3,9)],
	[Vector3(32,11.9,14), Vector3(36,13,32)],
	[Vector3(29,13.4,25), Vector3(37,14,34)],
	[Vector3(28,14,35), Vector3(35,14,38)],
	[Vector3(25,17,40), Vector3(35,12,32)],
	[Vector3(20,18,40), Vector3(20,9,10)],
	[Vector3(10,13,35), Vector3(0,3,-28)],
	[Vector3(0,6,27), Vector3(0,3,-18)],
	[Vector3(0,2.3,17), Vector3(0,1.35,-4)],
	[Vector3(0,1.82,8.3), Vector3(0,1.3,-9)],
	[Vector3(0,2.8,2), Vector3(0,9,-49)],
	[Vector3(0,8.5,-5), Vector3(0,19,-85)]
]
const FRAMES_PER_LEG := 28

func _initialize() -> void:
	run.call_deferred()

func key_point(index: int, direction: bool) -> Vector3:
	var pair: Array = TRACK[clampi(index, 0, TRACK.size()-1)]
	var origin: Vector3 = pair[0]
	return origin.direction_to(pair[1]) if direction else origin

func sample_track(leg: int, direction: bool, weight: float) -> Vector3:
	# Interpolate unit view directions to keep distant landmarks from snapping
	# the camera away from a nearby object between keyframes.
	return key_point(leg,direction).cubic_interpolate(key_point(leg+1,direction),
			key_point(leg-1,direction), key_point(leg+2,direction), weight)

func run() -> void:
	var output := OS.get_environment("AF_REACH_TOUR_DIR")
	if DisplayServer.get_name() == "headless" or not DirAccess.dir_exists_absolute(output):
		push_error("Set AF_REACH_TOUR_DIR to an existing directory and run with graphics.")
		quit(1)
		return
	change_scene_to_file("res://scenes/levels/realms/unbound_reach/unbound_reach.tscn")
	await scene_changed
	for i in 4:
		await process_frame
	var reach = current_scene
	reach.set_physics_process(false)
	reach.normal_hud.hide()
	reach.touch_ui.hide()
	reach.camera.get_node("ForearmTool").hide()
	var frame := 0
	for leg in range(TRACK.size()-1):
		for tick in FRAMES_PER_LEG:
			var weight := float(tick)/FRAMES_PER_LEG
			reach.camera.global_position = sample_track(leg,false,weight)
			reach.camera.look_at(reach.camera.global_position + sample_track(leg,true,weight))
			await RenderingServer.frame_post_draw
			var path := output.path_join("frame-%04d.png" % frame)
			if root.get_texture().get_image().save_png(path) != OK:
				push_error("Frame write failed at " + path)
				quit(1)
				return
			frame += 1
	print("REACH_TOUR_PASS: ", frame, " consecutive frames")
	quit()
