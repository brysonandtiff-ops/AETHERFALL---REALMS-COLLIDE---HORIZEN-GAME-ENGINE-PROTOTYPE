extends RefCounted
## Share imported ArrayMeshes between the terrain, hero trials and transient effects.
const KIT := preload("res://assets/worlds/realms/Realm.glb")
static var library := {}

static func mesh(part: String) -> Mesh:
	if library.is_empty():
		var source := KIT.instantiate()
		for node in source.find_children("*","MeshInstance3D",true,false):
			library[String(node.name)] = node.mesh
		source.free()
	return library[part]
