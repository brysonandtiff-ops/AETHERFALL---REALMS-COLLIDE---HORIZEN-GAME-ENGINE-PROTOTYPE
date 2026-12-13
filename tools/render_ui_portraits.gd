extends SceneTree
## Render menu thumbnails from the shipped gallery models in an imported Godot project.
## AF_PORTRAIT_DIR=/absolute/output godot --path game --resolution 640x480 -s /absolute/path/to/tools/render_ui_portraits.gd
const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const Bounds := preload("res://scripts/characters/model_bounds.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var gallery = load("res://scenes/ui/HeroRoster.tscn").instantiate()
	root.add_child(gallery)
	var studio: SubViewport = gallery.preview
	studio.get_parent().stretch = false
	studio.size = Vector2i(224, 224)
	studio.transparent_bg = true
	var camera: Camera3D = gallery.get_node("%PreviewCamera")
	var out := OS.get_environment("AF_PORTRAIT_DIR")
	if not out.is_absolute_path() or DirAccess.make_dir_recursive_absolute(out) != OK:
		push_error("Set AF_PORTRAIT_DIR to a writable absolute path")
		quit(1)
		return
	for role in Catalog.GROUPS:
		for i in Catalog.GROUPS[role].size():
			var entry: Dictionary = Catalog.GROUPS[role][i]
			if Catalog.model_path(entry).is_empty() or (OS.has_environment("AF_ARTISAN_ONLY") and entry.get("mesh","") != "Artisan_World.glb"):
				continue
			gallery._show_group(role, i)
			gallery.set_process(false)
			studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			var model: Node3D = gallery.model_pivot.get_child(0)
			var height := Bounds.of(model).size.y
			camera.size = maxf(1.12, height * 0.60)
			camera.position = Vector3(0, height * 0.24, 6)
			camera.rotation = Vector3.ZERO
			for frame in 3:
				await process_frame
				await RenderingServer.frame_post_draw
			var image := studio.get_texture().get_image()
			if not image.get_used_rect().has_area() or image.save_webp(out.path_join(entry.id + ".webp"), true, 0.94) != OK:
				quit(1)
				return
	quit()
