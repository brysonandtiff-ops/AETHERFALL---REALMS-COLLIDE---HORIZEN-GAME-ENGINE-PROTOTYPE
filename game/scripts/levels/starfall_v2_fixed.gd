extends "res://scripts/levels/starfall_v2_visual.gd"
## Separate experimental full fixed-geometry scene; V1 and visual checkpoint unchanged.
const FIXED = preload("res://assets/maps/starfall/v2e/Starfall_Arena_Static_Collision_V2e.glb")
var fixed_bodies := 0

func make_arena() -> void:
	super.make_arena()
	for child in get_children():
		if child is StaticBody3D:
			# Preserve the previously verified continuous ramp and landing surfaces.
			if not (child.name.begins_with("SpokeRamp") or child.name.begins_with("SpokeLanding")):
				child.free()
	var model := FIXED.instantiate() as Node3D
	add_child(model)
	model.hide()
	add_fixed(model)

func add_fixed(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		if str(mesh_node.name).begins_with("COL_STARFALL_SpokeRamp") or str(mesh_node.name).begins_with("COL_STARFALL_SpokeLanding"):
			return
		var shape := mesh_node.mesh.create_trimesh_shape()
		if shape != null:
			shape.backface_collision = true
			var body := StaticBody3D.new()
			body.name = "V2Fixed_" + str(mesh_node.name)
			var collider := CollisionShape3D.new()
			collider.shape = shape
			body.add_child(collider)
			add_child(body)
			body.global_transform = mesh_node.global_transform
			fixed_bodies += 1
	for child in node.get_children():
		add_fixed(child)
