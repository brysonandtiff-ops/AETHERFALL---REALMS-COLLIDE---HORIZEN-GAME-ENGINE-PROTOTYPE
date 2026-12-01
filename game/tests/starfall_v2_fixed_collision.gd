extends SceneTree
## Isolated fixed collision probe; no changes to the playable V1/V2 visual scenes.
const MODEL = preload("res://assets/maps/starfall/v2e/Starfall_Arena_Static_Collision_V2e.glb")
var bodies := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func build(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		var shape := mesh_node.mesh.create_trimesh_shape()
		if shape == null:
			failures += 1
		else:
			shape.backface_collision = true
			var body := StaticBody3D.new()
			var collider := CollisionShape3D.new()
			collider.shape = shape
			body.add_child(collider)
			root.add_child(body)
			body.global_transform = mesh_node.global_transform
			bodies += 1
	for child in node.get_children():
		build(child)

func run() -> void:
	var model := MODEL.instantiate()
	root.add_child(model)
	build(model)
	await physics_frame
	await physics_frame
	var space := root.world_3d.direct_space_state
	for point in [Vector3(-66, 0, 0), Vector3(66, 0, 0), Vector3(0, 3, 0), Vector3(0, 3, -30), Vector3(0, 3, 30)]:
		var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 1.5, point - Vector3.UP * 1.5)
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			printerr("FAIL: missing fixed floor at ", point)
			failures += 1
		else:
			print("Fixed floor probe ", point, " hit ", hit.position)
			if absf(hit.position.y - point.y) > 0.35:
				failures += 1
	print("Fixed collision bodies: ", bodies)
	if failures == 0 and bodies > 0:
		print("PASS: V2 fixed collision floor probes")
		quit(0)
	else:
		quit(1)
