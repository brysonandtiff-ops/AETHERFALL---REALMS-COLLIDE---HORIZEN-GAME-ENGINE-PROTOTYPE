extends MeshInstance3D
## A single world pass shared by every camera in this arena, including trials.
const Display := preload("res://scripts/ui/reach_display.gd")
const Parts := preload("reach_parts.gd")
static var weather: ImageTexture

func _ready() -> void:
	name = "ValleyAir"
	mesh = Parts.mesh("Veil")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 430.
	var air := ShaderMaterial.new()
	air.shader = preload("valley_air.gdshader")
	# Draw after opaque geometry but before glass, casting effects and HUD.
	air.render_priority = -120
	air.set_shader_parameter("contact", Display.graphics == Display.Graphics.QUALITY)
	air.set_shader_parameter("motion", 0. if Display.reduced else 1.)
	if not weather:
		var noise := FastNoiseLite.new()
		noise.seed = 2711
		noise.frequency = .019
		noise.fractal_octaves = 5
		noise.fractal_gain = .53
		var field := noise.get_seamless_image(384,384,false,false,.16)
		field.generate_mipmaps()
		weather = ImageTexture.create_from_image(field)
	air.set_shader_parameter("weather",weather)
	material_override = air
