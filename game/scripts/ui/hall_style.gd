extends RefCounted
## Shared, sliced enamel trim. Each state is rasterised once at menu load.
# ReachDisplay is an autoload, parsed before the first editor import.
# Resolve imported font files on first use by the running UI.
static var body_font: FontFile
const PALETTES := {
	"ink":["453157","19132f","100d22","8a7192","64547b"],
	"lit":["754086","391648","23183c","ffdba1","b690ce"],
	"wine":["d74287","8a134f","410e3a","fff4b9","ffaf68"],
	"fire":["ff837a","c01e65","731345","ffffff","ffdb74"],
	"loss":["771543","370e2a","1e0c21","ffa3aa","fa725a"],
	"glass":["241836","110c24","0d0b1c","9879ad","564366"],
	"focus":["090514","0b0717","130d29","fff1b0","ffd885"],
	"selected":["52427e","321956","1b1032","ffecbb","e6a355"],
}
static var frames := {}
static var display: FontVariation

static func body() -> FontFile:
	if not body_font:
		body_font = load("res://assets/fonts/barlowsemicondensed/BarlowSemiCondensed-SemiBold.ttf")
	return body_font

static func title() -> FontVariation:
	if not display:
		display = FontVariation.new()
		display.base_font = load("res://assets/fonts/cinzel/Cinzel.ttf")
		display.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"):725}
		display.spacing_glyph = 1
	return display

static func panel(tone: String, margin := 6) -> StyleBoxTexture:
	var id := tone+str(margin)
	if not frames.has(id):
		var colors: Array = PALETTES[tone]
		var svg := """<svg width="128" height="64" viewBox="0 0 128 64" xmlns="http://www.w3.org/2000/svg">
		<defs><linearGradient id="base" x2="0" y2="1">
		<stop stop-color="#%s"/><stop offset=".44" stop-color="#%s"/><stop offset="1" stop-color="#%s"/>
		</linearGradient><linearGradient id="gilt" x2=".15" y2="1">
		<stop stop-color="#%s"/><stop offset=".55" stop-color="#876248"/><stop offset=".94" stop-color="#%s"/>
		</linearGradient></defs>
		<path d="M1 12L12 1H122L127 6V52L116 63H6L1 58Z" fill="url(#base)" stroke="url(#gilt)" stroke-width="1.5"/>
		<path d="M4 15L15 4H120M124 49L113 60H8" fill="none" stroke="url(#gilt)" opacity=".48"/>
		<path d="M2 14L14 2L2 8ZM126 50L114 62L126 56Z" fill="url(#gilt)"/>
		</svg>""" % colors
		var image := Image.new()
		if image.load_svg_from_string(svg) != OK:
			push_error("Failed to load menu trim")
		var style := StyleBoxTexture.new()
		style.texture = ImageTexture.create_from_image(image)
		style.set_texture_margin_all(16)
		style.set_content_margin_all(margin)
		frames[id] = style
	return frames[id]

static func enamel(button: Button, contrast: bool, primary := false) -> void:
	var normal := "focus" if contrast else ("wine" if primary else "ink")
	button.add_theme_stylebox_override("normal",panel(normal))
	button.add_theme_stylebox_override("hover",panel("fire" if primary else "lit"))
	var down := panel("fire" if primary else "selected")
	button.add_theme_stylebox_override("pressed",down)
	button.add_theme_stylebox_override("hover_pressed",down)
	button.add_theme_font_override("font",body())
	button.add_theme_color_override("font_color",Color("fffaeb" if primary else "f2e7ff"))
	button.add_theme_color_override("font_hover_color",Color.WHITE)

static func tab(button: Button, contrast: bool) -> void:
	if contrast:
		return
	for state in ["normal","pressed","hover","hover_pressed"]:
		var style := StyleBoxFlat.new()
		var active: bool = "pressed" in state
		style.bg_color = Color("48164186") if active else (Color("541d434d") if state=="hover" else Color.TRANSPARENT)
		style.border_width_bottom = 3 if active else 1
		style.border_color = Color("ffcc79") if active else Color("9976a396")
		style.set_content_margin_all(6)
		button.add_theme_stylebox_override(state,style)
	button.add_theme_color_override("font_pressed_color",Color("ffe2a1"))

static func heading(label: Label, tint := Color("ffe3ad")) -> void:
	label.add_theme_font_override("font",title())
	label.add_theme_color_override("font_color",tint)
	label.add_theme_color_override("font_shadow_color",Color("0e071dda"))
	label.add_theme_constant_override("shadow_offset_y",3)
	label.add_theme_constant_override("shadow_outline_size",4)

static func scene_art(panel_control: Control, key: String, opacity := .75, shade := .025) -> void:
	# Internal panels already own their content control. Position the art behind
	# the text while allowing the container to keep measuring the original row.
	var art := TextureRect.new()
	art.name = "Vista"
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture = load("res://assets/ui/command/Realms/"+key+".webp")
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://assets/ui/command/landscape.gdshader")
	ink.set_shader_parameter("opacity",opacity)
	ink.set_shader_parameter("shade",shade)
	art.material = ink
	panel_control.add_child(art)
	panel_control.move_child(art,0)

static func studio(view: SubViewport, shadows: bool) -> void:
	var key := view.get_node("Key") as DirectionalLight3D
	var rim := view.get_node("Rim") as DirectionalLight3D
	key.light_color = Color("ffedd9")
	key.light_energy = 1.57
	# In a portrait the camera and subject share a small, fixed studio.
	key.shadow_enabled = shadows
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 12.
	key.shadow_bias = .023
	key.shadow_normal_bias = .65
	key.shadow_opacity = .76
	rim.light_color = Color("76dfff")
	rim.light_energy = 2.32
	rim.rotation_degrees = Vector3(-24,138,0)
	var fill := DirectionalLight3D.new()
	fill.name = "VioletFill"
	fill.rotation_degrees = Vector3(14,-75,0)
	fill.light_color = Color("d98aff")
	fill.light_energy = .81
	view.add_child(fill)
