extends RefCounted
## Apply the same light response to stage, roster and trial instances. A cloak
## can still replace the whole mesh and reveal these surfaces when it ends.
const Display := preload("res://scripts/ui/reach_display.gd")
const ENGRAVING := preload("res://assets/textures/Reach/filigree_normal.png")

static func apply(model: Node3D) -> void:
	# The dummy renderer cannot resolve imported per-surface materials.
	if DisplayServer.get_name() == "headless":
		return
	var variants := {}
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not part.mesh or part.material_override:
			continue
		for i in part.mesh.get_surface_count():
			var source := part.get_active_material(i) as BaseMaterial3D
			if not source or source.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
					or source.shading_mode != BaseMaterial3D.SHADING_MODE_PER_PIXEL or source.emission_enabled:
				continue
			if not variants.has(source):
				var finish := source.duplicate() as BaseMaterial3D
				finish.rim_enabled = true
				finish.rim = .19
				finish.rim_tint = .64
				if Display.graphics != Display.Graphics.PERFORMANCE:
					finish.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					# Never reproject existing UV-mapped artwork, including packed ORM.
					if finish is StandardMaterial3D and finish.metallic >= .40 and not finish.albedo_texture \
							and not finish.normal_enabled and not finish.metallic_texture and not finish.roughness_texture:
						finish.clearcoat_enabled = true
						finish.clearcoat = .28
						finish.clearcoat_roughness = .37
						finish.uv1_triplanar = true
						finish.uv1_scale = Vector3.ONE * 1.6
						finish.normal_enabled = true
						finish.normal_texture = ENGRAVING
						finish.normal_scale = .24
				variants[source] = finish
			part.set_surface_override_material(i,variants[source])
