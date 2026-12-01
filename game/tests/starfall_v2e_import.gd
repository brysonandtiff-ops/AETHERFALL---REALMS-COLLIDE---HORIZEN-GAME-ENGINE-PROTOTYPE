extends SceneTree
## Native import gate only. Never attach moving meshes as static collision.
const BASE = "res://assets/maps/starfall/v2e/"
var failed := false

func _initialize() -> void:
	call_deferred("run")

func inspect(node: Node, counts: Dictionary) -> void:
	if node is MeshInstance3D:
		var instance := node as MeshInstance3D
		if instance.mesh == null or instance.mesh.get_surface_count() == 0:
			failed = true
		else:
			counts["meshes"] += 1
	if node is AnimationPlayer:
		counts["animations"] += node.get_animation_list().size()
	for child in node.get_children():
		inspect(child, counts)

func run() -> void:
	for filename in ["Starfall_Arena_Greybox_V2e.glb", "Starfall_Arena_Static_Collision_V2e.glb", "Starfall_Arena_Dynamic_Collision_V2e.glb"]:
		var resource := load(BASE + filename) as PackedScene
		if resource == null:
			printerr("FAIL: native import " + filename)
			failed = true
			continue
		var instance := resource.instantiate()
		root.add_child(instance)
		var counts := {"meshes": 0, "animations": 0}
		inspect(instance, counts)
		print(filename, " ", counts)
		if counts["meshes"] == 0:
			failed = true
		if filename == "Starfall_Arena_Greybox_V2e.glb" and counts["animations"] == 0:
			failed = true
		root.remove_child(instance)
		instance.free()
	if not failed:
		print("PASS: V2e native asset import; no gameplay certification")
	quit(1 if failed else 0)
