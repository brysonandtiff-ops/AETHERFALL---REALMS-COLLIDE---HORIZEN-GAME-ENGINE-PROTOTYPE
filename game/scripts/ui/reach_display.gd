extends Node
## One scale policy across menus, drills and both cameras.
const Lines := preload("res://scenes/levels/realms/unbound_reach/starfall/voice_lines.gd")
const Hall := preload("res://scripts/ui/hall_style.gd")
var journal := preload("res://scripts/characters/trial_journal.gd").new()
const FILE := "user://reach_display.cfg"
static var scale_factor := 1.0
static var contrast := false
static var reduced := false
static var bloom := true
enum Graphics { QUALITY, BALANCED, PERFORMANCE }
const SENSITIVITIES := [50, 75, 100, 125, 150, 175, 200]
static var graphics := Graphics.BALANCED if OS.has_feature("mobile") else Graphics.QUALITY
static var sensitivity := 100
static var inset := Vector4.ZERO
const LEVELS := [100,75,50,25,0]
static var volume := {"effects":100,"music":100,"voices":100}
static var captions := true
const FOE_TINTS := {"Red":Color("ff3354"),"Yellow":Color("ffe14a"),"White":Color("ffffff")}
static var foe_tint := 0

static func gain(group: String) -> float:
	return linear_to_db(maxf(.0005,volume[group]*.01))

func _ready() -> void:
	# Custom SceneTree test runners must never grant progress in a player's profile.
	if get_tree().get_script() == null:
		journal.open_profile()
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
		bloom = bool(cfg.get_value("video","bloom",true))
		contrast = bool(cfg.get_value("ui", "contrast", false))
		reduced = bool(cfg.get_value("ui", "reduced", false))
		music = bool(cfg.get_value("audio","music",true))
		sound = bool(cfg.get_value("audio","sound",true))
		captions = bool(cfg.get_value("audio","captions",true))
		foe_tint = clampi(int(cfg.get_value("ui","foe_tint",0)),0,FOE_TINTS.size()-1)
		for group in volume:
			var level := int(cfg.get_value("audio",group+"_level",100))
			if level in LEVELS: volume[group] = level
		var preset := int(cfg.get_value("video","graphics",graphics))
		if preset in Graphics.values():
			graphics = preset
		var percent := int(cfg.get_value("input","sensitivity",100))
		if percent in SENSITIVITIES:
			sensitivity = percent
	apply_graphics()
	_prepare_audio()
	get_window().size_changed.connect(fit)
	fit()

# Scale only the 3D render target. Canvas text, the reticle and touch coordinates
# stay at the device resolution, independently of the interface scale setting.
func apply_graphics() -> void:
	var window := get_window()
	window.scaling_3d_scale = [1.0, 0.86, 0.72][graphics]
	window.mesh_lod_threshold = [1.35, 2.0, 3.0][graphics]
	window.msaa_3d = antialiasing()
	RenderingServer.directional_shadow_atlas_set_size([2048, 1024, 1024][graphics],true)

static func antialiasing() -> Viewport.MSAA:
	return Viewport.MSAA_2X if graphics == Graphics.QUALITY else Viewport.MSAA_DISABLED

static func look_delta(event: InputEvent, radians_per_pixel: float) -> Vector2:
	# Screen deltas bypass canvas stretch. Synthetic input may only carry relative.
	var pixels: Vector2 = event.screen_relative
	if pixels.is_zero_approx():
		pixels = event.relative
	return pixels * (radians_per_pixel * sensitivity * .01)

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
	cfg.set_value("audio","music",music)
	cfg.set_value("audio","sound",sound)
	cfg.set_value("audio","captions",captions)
	cfg.set_value("ui","foe_tint",foe_tint)
	for group in volume: cfg.set_value("audio",group+"_level",volume[group])
	cfg.set_value("video","bloom",bloom)
	cfg.set_value("video","graphics",graphics)
	cfg.set_value("input","sensitivity",sensitivity)
	cfg.set_value("ui", "scale", scale_factor)
	cfg.set_value("ui", "contrast", contrast)
	cfg.set_value("ui", "reduced", reduced)
	fit()
	var result := cfg.save(FILE)
	if result == OK:
		apply_graphics()
	return result

static func plate(edge := Color("765391"), fill := Color("151025f5"), margin := 10) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("080610") if contrast else fill
	box.border_color = Color("ffe4a4") if contrast else edge
	box.set_border_width_all(2 if contrast else 1)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(margin)
	return box

static func style_button(button: Button, glyph: Texture2D = null, icon_size := 24) -> void:
	Hall.enamel(button,contrast,button.theme_type_variation == &"AccentButton")
	var focus := plate(Color("ffdb8a"))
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

# Limit overlapping short sounds even when rapidly navigating with the gamepad.
const CUES := ["Select","Focus","Victory","Defeat","Hit","Pulse","Rush","Restore","Ward","Nova","Crit","Elim","Alert","Heart","StepLightA","StepLightB","StepHeavyA","StepHeavyB"]
const VOICES := ["KRAIT","Nyxara","Solsera","Syphra","Symbion","Temporis","Murkfin","Tidebreaker","Lockjaw","Voltex","Orion","Noxis"]
var clips := {}
var voices: Array[AudioStreamPlayer] = []
var voice_index := 0
static var music := true
static var sound := true

func _prepare_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for id in CUES:
		clips[id] = load("res://audio/sfx/"+id+".wav")
	for hero in VOICES:
		for kind in ["Hero_","Ult_"]:
			clips[kind+hero] = load("res://audio/sfx/heroes/"+kind+hero+".wav")
	for i in 10:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	get_tree().node_added.connect(_wire_audio)

func _wire_audio(node: Node) -> void:
	if node is BaseButton and not node.has_meta("reach_cues"):
		node.set_meta("reach_cues",true)
		node.mouse_entered.connect(cue.bind("Focus",-29.0,1.0))
		node.pressed.connect(cue.bind("Select",-21.0,1.0))

# Hero lines use one dedicated player, so they never cut off hit sounds.
var speaker: AudioStreamPlayer
func say(hero: String, event: String) -> void:
	if not sound or voices.is_empty() or volume.voices==0: return
	var file: String = Lines.path(hero,event)
	if not ResourceLoader.exists(file): return
	if not speaker:
		speaker = AudioStreamPlayer.new()
		add_child(speaker)
	speaker.stream = load(file)
	speaker.volume_db = -9.+gain("voices")
	speaker.play()

func cue(id: String, level := -15.0, pitch := 1.0) -> void:
	if not sound or voices.is_empty():
		return
	var player := voices[voice_index]
	voice_index = (voice_index+1)%voices.size()
	player.stream = clips[id]
	player.volume_db = level+gain("effects")
	player.pitch_scale = pitch
	player.play()
