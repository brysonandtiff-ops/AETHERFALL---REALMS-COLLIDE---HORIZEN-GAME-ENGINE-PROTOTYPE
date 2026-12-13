extends "res://tests/reach_hero_playtest_test.gd"
## Move actual match capsules across each span in both directions.
const MAP := "res://scenes/levels/realms/unbound_reach/starfall/starfall.tscn"

func run() -> void:
	await traverse(MAP,24)
	await traverse(MAP.replace("starfall.tscn","vesper.tscn"),36)
	if not failures: print("STARFALL_ROUTES_PASS: 24 Starfall and 36 Vesper traversals")
	quit(int(failures>0))

func traverse(path: String, expected: int) -> void:
	change_scene_to_file(path)
	await scene_changed
	var world = current_scene
	world.set_physics_process(false)
	world.deploy()
	await ticks(4)
	var links := []
	for team in 2:
		var home: Vector3 = world.home(team)
		var lane := Vector3(-2.1,0,0)
		if world.arena:
			links.append([home+lane,world.gate(team)+lane])
			links.append([world.gate(team)+lane,lane])
			for side in [-1,1]:
				links.append([world.gate(team)+Vector3(side*2.,0,0),world.wing(side,team)])
		else: links.append([home+lane,lane])
		for side in [-1,1]:
			var wing: Vector3 = world.wing(side,team)
			links.append([home,wing])
			links.append([wing,world.gallery(side)])
	for side in [-1,1]:
		links.append([Vector3.ZERO,world.gallery(side)])
	var trips := []
	for link in links:
		trips.append(link)
		trips.append([link[1],link[0]])
	var arrived := 0
	for group in range(0,trips.size(),6):
		for i in 6:
			world.fighters[i].respawn(trips[group+i][0],world.route(0,0,1))
		for frame in 370:
			await physics_frame
			var done := true
			for i in 6:
				var f = world.fighters[i]
				var dest: Vector3 = trips[group+i][1]
				var delta: Vector3 = (dest-f.position)*Vector3(1,0,1)
				if delta.length()>.58:
					f.drive(delta.normalized(),false,1./60.)
					done = false
			if done: break
		for i in 6:
			var f = world.fighters[i]
			var link: Array = trips[group+i]
			var success: bool = f.position.distance_to(link[1])<.8
			check(success,"Traversal %s stalled at %s" % [link,f.position])
			if success: arrived += 1
	check(arrived==expected,"All lanes traversable both ways")
	for object in world.find_children("*","MeshInstance3D",true,false):
		check(object.mesh and ".glb::" in object.mesh.resource_path,"Imported GLB at "+str(object.get_path()))
	for batch in world.find_children("*","MultiMeshInstance3D",true,false):
		check(".glb::" in batch.multimesh.mesh.resource_path,"Batched GLB at "+str(batch.get_path()))
	current_scene.queue_free()
	await ticks(5)
	print("TRAVERSALS ",path," ",arrived,"/",expected)
