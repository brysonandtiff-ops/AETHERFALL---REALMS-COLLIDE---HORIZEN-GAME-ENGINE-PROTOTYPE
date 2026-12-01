extends SceneTree
## Controlled diagnostic: identical camera, geometry and lighting except shadows.
var arena
var output: String
var failures := 0
var meshes := 0
var coincident := []
var seen := {}

func _initialize() -> void:
	call_deferred("run")

func inspect(node: Node) -> void:
	if node is MeshInstance3D and node.is_visible_in_tree() and node.mesh != null:
		meshes += 1
		# Bounds and transform matches are candidates, not proof of duplicate triangles.
		var key := str(node.global_transform) + "|" + str(node.mesh.get_aabb())
		if seen.has(key):
			coincident.append([seen[key], str(node.get_path())])
		else:
			seen[key] = str(node.get_path())
	for child in node.get_children():
		inspect(child)

func capture(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img.is_empty() or img.save_png(output.path_join(name + ".png")) != OK:
		failures += 1
		printerr("FAIL: diagnostic screenshot " + name)

func run() -> void:
	output = OS.get_environment("AF_CAPTURE_DIR")
	if output.is_empty() or DisplayServer.get_name() == "headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(output)
	arena = load("res://scenes/levels/arenas/starfall_objective_match.tscn").instantiate()
	root.add_child(arena)
	arena.set_physics_process(false)
	arena.pilot.position = Vector3(0, 3.1, 5)
	arena.update_camera()
	arena.combat_hud.refresh(arena, 0.0)
	var lights: Array[DirectionalLight3D] = []
	for child in arena.get_children():
		if child is DirectionalLight3D:
			lights.append(child)
	if lights.is_empty():
		quit(1)
		return
	inspect(arena.v2_visual)
	var report := FileAccess.open(output.path_join("geometry_candidates.json"), FileAccess.WRITE)
	if report == null:
		quit(1)
		return
	report.store_string(JSON.stringify({"visible_imported_meshes": meshes, "coincident_bounds_candidates": coincident}, "\t"))
	report.close()
	await capture("01-shadows-on")
	for light in lights:
		light.shadow_enabled = false
	await capture("02-shadows-off")
	for light in lights:
		light.shadow_enabled = true
	await capture("03-shadows-restored")
	if failures == 0:
		print("PASS: Starfall controlled shadow diagnostic")
	quit(0 if failures == 0 else 1)
