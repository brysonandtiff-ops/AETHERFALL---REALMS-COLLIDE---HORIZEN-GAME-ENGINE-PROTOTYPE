extends RefCounted

static func of(node: Node3D, parent_transform := Transform3D.IDENTITY) -> AABB:
	var relative := parent_transform * node.transform
	var bounds := AABB()
	if node is MeshInstance3D:
		bounds = relative * node.get_aabb()
	for child in node.get_children():
		if child is Node3D:
			var part := of(child, relative)
			if part.has_volume():
				bounds = bounds.merge(part) if bounds.has_volume() else part
	return bounds
