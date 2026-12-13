extends Node
## One scale policy across menus, drills and both cameras.
const FILE := "user://reach_display.cfg"
static var scale_factor := 1.0
static var contrast := false
static var reduced := false
static var inset := Vector4.ZERO

func _ready() -> void:
	# Some Godot desktop builds ship keyboard-only accept and cancel events.
	for action in [&"ui_accept",&"ui_cancel"]:
		var event := InputEventJoypadButton.new()
		event.device = -1
		event.button_index = JOY_BUTTON_A if action == &"ui_accept" else JOY_BUTTON_B
		if not InputMap.action_has_event(action,event):
			InputMap.action_add_event(action,event)
	var cfg := ConfigFile.new()
	if cfg.load(FILE) == OK:
		scale_factor = clampf(float(cfg.get_value("ui", "scale", 1.0)), 0.85, 1.25)
		contrast = bool(cfg.get_value("ui", "contrast", false))
		reduced = bool(cfg.get_value("ui", "reduced", false))
	get_window().size_changed.connect(fit)
	fit()

func fit() -> void:
	var window := get_window()
	var pixels := Vector2(window.size)
	if pixels.x < 200 or pixels.y < 200:
		return
	var factor := maxf(1.0, minf(pixels.x / 1280.0, pixels.y / 720.0))
	if pixels.x < pixels.y:
		factor = maxf(1.0, minf(pixels.x / 600.0, pixels.y / 800.0))
	factor = minf(factor * scale_factor, minf(pixels.x / 390.0, pixels.y / 390.0))
	# Preserve a clear aiming lane between the stacked HUD sections on small folds.
	factor = minf(factor,maxf(pixels.x/740.0,pixels.y/690.0))
	var logical := Vector2i((pixels / factor).round())
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area().intersection(Rect2i(Vector2i.ZERO,window.size))
		inset = Vector4.ZERO
		if safe.has_area():
			inset = Vector4(safe.position.x,safe.position.y,pixels.x-safe.end.x,pixels.y-safe.end.y) / factor
	if window.content_scale_size != logical:
		window.content_scale_size = logical

func save_preferences() -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("ui", "scale", scale_factor)
	cfg.set_value("ui", "contrast", contrast)
	cfg.set_value("ui", "reduced", reduced)
	fit()
	return cfg.save(FILE)

static func plate(edge := Color("765391"), fill := Color("151025f5"), margin := 10) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("080610") if contrast else fill
	box.border_color = Color("ffe4a4") if contrast else edge
	box.set_border_width_all(2 if contrast else 1)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(margin)
	return box

static func style_button(button: Button, glyph: Texture2D = null, icon_size := 24) -> void:
	button.add_theme_stylebox_override("normal",plate(Color("75568c"),Color("1d1133ef"),6))
	var selected := plate(Color("ffe197"), Color("68204e"), 6)
	selected.bg_color = Color("4f164b") if contrast else Color("711657")
	selected.shadow_color = Color("e53afa69")
	selected.shadow_size = 5
	button.add_theme_stylebox_override("pressed",selected)
	button.add_theme_stylebox_override("hover_pressed",selected)
	if button.toggle_mode and not reduced:
		var flash := button.create_tween().set_loops()
		flash.tween_property(selected,"shadow_color",Color("ea46ffbc"),1.2)
		flash.tween_property(selected,"shadow_color",Color("c010fd57"),1.2)
	button.add_theme_stylebox_override("hover",plate(Color("e3aeff"),Color("432359"),6))
	var focus := plate(Color("ffdd8a"))
	focus.draw_center = false
	focus.set_border_width_all(3 if contrast else 2)
	if contrast:
		focus.border_color = Color("9efcff")
	button.add_theme_stylebox_override("focus",focus)
	button.add_theme_color_override("font_pressed_color",Color("ffe097"))
	button.custom_minimum_size.y = maxf(44,button.custom_minimum_size.y)
	button.icon = glyph
	button.add_theme_constant_override("icon_max_width",icon_size)

static func animate_preview(model: Node3D) -> void:
	if reduced:
		return
	var animator := model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	if animator and animator.has_animation(&"Idle"):
		animator.get_animation(&"Idle").loop_mode = Animation.LOOP_LINEAR
		animator.play(&"Idle")
