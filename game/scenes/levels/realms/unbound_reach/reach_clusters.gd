extends RefCounted
## Cull repeated GLB scenery in local cells. Keep each transform intact and
## never duplicate the imported mesh, textures or gameplay collision.

static func place(parent: Node3D, label: String, mesh: Mesh, transforms: Array,
		material: Material, cell_width: float, shadows: bool) -> void:
	var cells := {}
	for frame: Transform3D in transforms:
		var center := Vector2(frame.origin.x,frame.origin.z)
		var key := Vector2i((center/cell_width).round())
		if not cells.has(key):
			cells[key] = []
		cells[key].append(frame)
	var index := 0
	for key: Vector2i in cells:
		var cluster := MultiMesh.new()
		cluster.transform_format = MultiMesh.TRANSFORM_3D
		cluster.mesh = mesh
		cluster.instance_count = cells[key].size()
		for i in cluster.instance_count:
			cluster.set_instance_transform(i,cells[key][i])
		var group := MultiMeshInstance3D.new()
		group.name = label if index == 0 else label + str(index + 1)
		group.multimesh = cluster
		group.material_override = material
		if not shadows:
			group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(group)
		index += 1
