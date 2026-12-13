extends SceneTree
## Walk every bridge in both directions with the in-game touch axis.
## Position the player once on each starting deck, clear of the existing piers.
func _initialize():
	run.call_deferred()

func walk(w, start: Vector3, finish: Vector3) -> bool:
	w.touch_move_axis = Vector2.ZERO
	w.player.position = start+Vector3.UP*0.12
	w.player.velocity = Vector3.ZERO
	w.player.rotation.y = 0
	for i in 9: await physics_frame
	for i in 480:
		var diff: Vector3 = finish-w.player.position
		var axis := Vector2(diff.x,diff.z)
		if axis.length()<0.17:
			break
		w.touch_move_axis = axis.normalized()
		await physics_frame
	w.touch_move_axis = Vector2.ZERO
	for i in 9: await physics_frame
	var passed: bool = w.player.is_on_floor() and w.player.position.distance_to(finish) < 0.24
	print("OK " if passed else "FAILED ",start," to ",finish," landed ",w.player.position)
	return passed

func run():
	change_scene_to_file("res://scenes/levels/realms/unbound_reach/unbound_reach.tscn")
	await scene_changed
	var w = current_scene
	await process_frame
	var pairs = [[Vector3(-13,0,0),Vector3(-28,2,0)],[Vector3(13,0,0),Vector3(25,6,0)]]
	for z in [-1,1]:
		var junction := Vector3(0,0,31*z)
		pairs.append([Vector3(0,0,13*z), junction])
		for x in [-1,1]:
			var key := ("A" if x<0 else "B") if z<0 else ("C" if x<0 else "D")
			var ledge: Vector3 = w.STOPS[key]
			var deck: Vector3 = w.STOPS.Arch if x<0 else w.STOPS.Rescue
			pairs.append([junction, ledge-Vector3(x*4,0,0)])
			pairs.append([deck+Vector3(0,0,z*(6.65 if x<0 else 10.0)),ledge-Vector3(0,0,z*4.4)])
	var passed := 0
	for pair in pairs:
		passed += int(await walk(w,pair[0],pair[1]))
		passed += int(await walk(w,pair[1],pair[0]))
	print("BRIDGE_TRAVERSALS ",passed,"/",2*pairs.size())
	quit(0 if passed == 24 else 1)
