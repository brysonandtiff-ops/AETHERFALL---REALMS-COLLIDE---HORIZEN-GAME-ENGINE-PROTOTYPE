extends SceneTree
## Geometry baseline taken from the 0.5.14 scene at e5ecdcd.
const Display := preload("res://scripts/ui/reach_display.gd")
const MAP := "res://scenes/levels/realms/unbound_reach/unbound_reach.tscn"
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func static_layout(level: Node) -> String:
	var rows := PackedStringArray()
	for body in level.find_children("*", "StaticBody3D", true, false):
		# The twelve drones move between frames and have separate gameplay tests.
		if body in level.drones:
			continue
		for child in body.get_children():
			if not child is CollisionShape3D:
				continue
			var shape: Shape3D = child.shape
			var t: Transform3D = child.global_transform
			var data := PackedVector3Array([t.origin, t.basis.x, t.basis.y, t.basis.z])
			if shape is BoxShape3D:
				data.append(shape.size)
			elif shape is CylinderShape3D:
				data.append(Vector3(shape.radius, shape.height, 0))
			elif shape is ConvexPolygonShape3D:
				data.append_array(shape.points)
			else:
				check(false, "Unexpected shape on " + str(body.name))
			var row := str(body.name, "|", shape.get_class(), "|", body.collision_layer, "|", body.collision_mask, "|", child.disabled)
			for point in data:
				row += str((point * 1000.0).round() as Vector3i)
			rows.append(row)
	rows.sort()
	check(rows.size() == 170, "Original static collision count")
	return "\n".join(rows).sha256_text()

func run() -> void:
	var previous := Display.reduced
	Display.reduced = false
	change_scene_to_file(MAP)
	await scene_changed
	await physics_frame
	await physics_frame
	var level = current_scene
	check(static_layout(level) == "35d294e1602e3f81e8e88e9f3991e277b0e78a90fffee06527057b354767ca80",
			"Decks, ramps, cover and interaction hitboxes must match 0.5.14 to the millimetre")
	var art := level.get_node("ReachArchitecture") as Node3D
	check(art.find_children("*","CollisionObject3D",true,false).is_empty(), "Scenery adds no physics")
	for district in ["ObsidianHall","CrystalAcademy","GildedCrossings","IvyGate","RestorationGarden",
			"LookoutA","LookoutB","LookoutC","LookoutD","NorthernSanctuary","IslandCornices"]:
		var region := art.get_node_or_null(district) as MeshInstance3D
		check(region != null and region.mesh.get_surface_count() <= 2 and region.get_aabb().has_volume(),
				"Missing or unbatched scenery in " + district)
	for deck in level.find_children("Deck*", "StaticBody3D", false, false):
		var kind: int = deck.get_child(1).material_override.get_shader_parameter("surface_kind")
		var center: Vector3 = deck.position + Vector3.UP * 0.5
		if center == level.STOPS.Hub:
			check(kind == level.Surface.OBSIDIAN, "Hub obsidian")
		if center == level.STOPS.Arena:
			check(kind == level.Surface.MARBLE, "Arena marble")
		if center in [level.STOPS.Arch, level.STOPS.Rescue]:
			check(kind == level.Surface.GROUND, "Garden and Arch paving")
	check(level.hub_cards.size() == 4, "Four station plaques")
	for card in level.hub_cards:
		var pos: Vector3 = card.global_position
		var ray := PhysicsRayQueryParameters3D.create(level.camera.global_position, pos)
		ray.exclude = [level.player.get_rid()]
		var result: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(ray)
		check(result.get("collider") == card, "Clear click path to " + str(card.name))
	check(art.has_node("Pollen"), "Default ambience")
	for reduced in [false, true]:
		if reduced:
			Display.reduced = true
			change_scene_to_file(MAP)
			await scene_changed
			await process_frame
			art = current_scene.get_node("ReachArchitecture")
			check(not art.has_node("Pollen"), "Reduced motion omits drifting particles")
		for group in ["Cascades","Banners","SuspendedCrystals"]:
			var batch := art.get_node(group) as MultiMeshInstance3D
			check(batch.multimesh.instance_count > 0, "Instanced detail for " + group)
			check(batch.material_override.get_shader_parameter("motion") == (0.0 if reduced else 1.0),
					"Reduced motion for " + group)
	Display.reduced = previous
	if failures == 0:
		print("REACH_ENVIRONMENT_PASS: 170 static shapes, 4 station rays, district meshes and reduced motion")
	quit(int(failures > 0))
