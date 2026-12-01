extends SceneTree
## Controlled diagnostic: identical camera, geometry and lighting except shadows.
var arena
var output: String
var failures := 0
var meshes := 0
var coincident := []
var seen := {}
var triangle_keys := {}
var duplicate_triangles := 0
var triangle_count := 0
var duplicate_pairs := {}
var horizontal_buckets := {}
var overlap_pairs := {}

func horizontal_surface(a: Vector3, b: Vector3, c: Vector3, owner: String) -> void:
	if absf(a.y - b.y) > 0.0001 or absf(a.y - c.y) > 0.0001:
		return
	var polygon := PackedVector2Array([Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z)])
	if absf((polygon[1] - polygon[0]).cross(polygon[2] - polygon[0])) < 0.0001:
		return
	var bounds := Rect2(polygon[0], Vector2.ZERO).expand(polygon[1]).expand(polygon[2])
	var level := roundi(a.y * 10000.0)
	if not horizontal_buckets.has(level):
		horizontal_buckets[level] = []
	for previous in horizontal_buckets[level]:
		if not bounds.intersects(previous.bounds):
			continue
		var area := 0.0
		for intersection in Geometry2D.intersect_polygons(polygon, previous.polygon):
			var twice := 0.0
			for i in range(intersection.size()):
				twice += intersection[i].cross(intersection[(i + 1) % intersection.size()])
			area += absf(twice) * 0.5
		if area > 0.001:
			var names := [owner, previous.owner]
			names.sort()
			var key := " | ".join(names)
			var pair: Dictionary = overlap_pairs.get(key, {"triangle_pairs": 0, "overlap_area": 0.0})
			pair.triangle_pairs += 1
			pair.overlap_area += area
			overlap_pairs[key] = pair
	horizontal_buckets[level].append({"polygon": polygon, "bounds": bounds, "owner": owner})

func _initialize() -> void:
	call_deferred("run")

func vertex_key(v: Vector3) -> String:
	return "%d,%d,%d" % [roundi(v.x * 10000.0), roundi(v.y * 10000.0), roundi(v.z * 10000.0)]

func inspect_triangles(node: MeshInstance3D) -> void:
	var vertices := node.mesh.get_faces()
	for i in range(0, vertices.size() - 2, 3):
		var a := node.global_transform * vertices[i]
		var b := node.global_transform * vertices[i + 1]
		var c := node.global_transform * vertices[i + 2]
		var owner := str(node.get_path())
		horizontal_surface(a, b, c, owner)
		var keys := [vertex_key(a), vertex_key(b), vertex_key(c)]
		keys.sort()
		var key := "|".join(keys)
		triangle_count += 1
		if triangle_keys.has(key):
			duplicate_triangles += 1
			var names := [owner, triangle_keys[key]]
			names.sort()
			var pair := " | ".join(names)
			duplicate_pairs[pair] = int(duplicate_pairs.get(pair, 0)) + 1
		else:
			triangle_keys[key] = owner

func inspect(node: Node) -> void:
	if node is MeshInstance3D and node.is_visible_in_tree() and node.mesh != null:
		meshes += 1
		inspect_triangles(node)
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
	report.store_string(JSON.stringify({"visible_imported_meshes": meshes, "coincident_bounds_candidates": coincident, "triangles_checked": triangle_count, "duplicate_triangle_candidates": duplicate_triangles, "duplicate_mesh_pairs": duplicate_pairs, "horizontal_overlap_pairs": overlap_pairs}, "\t"))
	report.close()
	await capture("01-shadows-on")
	for light in lights:
		light.shadow_enabled = false
	await capture("02-shadows-off")
	for light in lights:
		light.shadow_enabled = true
	await capture("03-shadows-restored")
	var original_near: float = arena.camera.near
	var original_far: float = arena.camera.far
	arena.camera.near = 1.0
	arena.camera.far = 250.0
	await capture("04-depth-range")
	arena.camera.near = original_near
	arena.camera.far = original_far
	await capture("05-depth-restored")
	if failures == 0:
		print("PASS: Starfall controlled shadow diagnostic")
	quit(0 if failures == 0 else 1)
