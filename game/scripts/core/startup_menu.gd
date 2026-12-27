extends Control

const Display := preload("res://scripts/ui/reach_display.gd")
const Runes := preload("res://scripts/ui/runes.gd")
const Hall := preload("res://scripts/ui/hall_style.gd")
const Astral := preload("res://scripts/ui/astral_frame.gd")
const RANGE_SCENE := "res://scenes/levels/realms/unbound_reach/unbound_reach.tscn"
const THORNDELL_TRIAL := "res://scenes/characters/heroes/ThornDellTrial.tscn"
const LOCKJAW_TRIAL := "res://scenes/characters/heroes/LockjawTrial.tscn"
const KUMBRALO_TRIAL := "res://scenes/characters/heroes/KumbraloTrial.tscn"
const Roster := preload("res://scenes/ui/HeroRoster.tscn")
const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const ModelBounds := preload("res://scripts/characters/model_bounds.gd")
const STATIONS := [
	{"id": "HeroTrials", "station": 3, "name": "Hero Trials", "hint": "Test abilities against sentries and practice allies."},
	{"id": "AimDash", "station": 0, "name": "Aim & Dash", "hint": "Track targets and dash between pieces of cover."},
	{"id": "Escort", "station": 1, "name": "Warden Escort", "hint": "Escort the crystal courier and shield it from fire."},
	{"id": "Portals", "station": 2, "name": "Portal Hops", "hint": "Hop between the Arena, Rescue, and Hub."},
]

@onready var enter_button: Button = %EnterRange
@onready var pages := {"Home": %Home, "Heroes": %HeroesPage, "Practice": %Practice}
@onready var navigation := {"Home": %HomeNav, "Heroes": %HeroRoster, "Practice": %LabNav}

var active_page := ""
var roster: Control
var frame := Astral.new()
var settings_button := Button.new()
var scale_picker := OptionButton.new()
var graphics_picker := OptionButton.new()
var aim_picker := OptionButton.new()
var high := CheckButton.new()
var still := CheckButton.new()
var light_fx := CheckButton.new()
var insignia := TextureRect.new()
var settings_guide := Label.new()
var settings_preview := TextureRect.new()
var save := Button.new()
var music_toggle := CheckButton.new()
var sound_toggle := CheckButton.new()
var level_pickers := {"effects":OptionButton.new(),"music":OptionButton.new(),"voices":OptionButton.new()}
var captions := CheckButton.new()
var foe_picker := OptionButton.new()
var elapsed := 0.0
var city := preload("res://scenes/levels/realms/unbound_reach/reach_citadel.gd").new()
var transition: Tween
var score: AudioStreamPlayer

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	city.name = "CommandHall"
	add_child(city)
	city.command_hall()
	if Display.music and DisplayServer.get_name() != "headless":
		score = AudioStreamPlayer.new()
		score.stream = preload("res://audio/music/Hall.wav")
		score.volume_db = -19.0+Display.gain("music")
		add_child(score)
		score.finished.connect(score.play)
		score.play()
	%Backdrop.material = %Backdrop.material.duplicate()
	%Backdrop.material.set_shader_parameter("motion",0.0 if Display.reduced else 1.0)
	%Studio.msaa_3d = Display.antialiasing()
	Hall.studio(%Studio,Display.graphics != Display.Graphics.PERFORMANCE)
	%FeaturedViewport.resized.connect(_fit_feature)
	insignia.texture = preload("res://assets/ui/command/Wingmark.svg")
	insignia.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	insignia.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	insignia.custom_minimum_size.x = 98
	%Header.add_child(insignia)
	%Header.move_child(insignia,0)
	for heading in [$Shell/Header/Brand/Title,%ReachTitle,%FeaturedName,$Shell/Pages/Practice/LabLayout/Title]:
		Hall.heading(heading)
	%FeaturedRole.add_theme_font_override("font",Hall.body())
	%FeaturedRole.add_theme_font_size_override("font_size",17)
	%ReachTitle.add_theme_constant_override("line_spacing",-8)
	%FeaturedCopy.get_node("Context").text = "T R A I N I N G    G R O U N D S"
	%FeaturedCopy.get_node("Context").add_theme_font_override("font",Hall.body())
	%FeaturedCopy.get_node("Context").add_theme_font_size_override("font_size",17)
	%Summary.add_theme_font_override("font",Hall.body())
	%Footer.add_theme_font_override("font",Hall.body())
	%Footer.add_theme_font_size_override("font_size",15)
	%FeaturedCopy.get_node("Context").add_theme_color_override("font_color", Color("ffcf85"))
	for pair in [[%BrowseHeroes,"crown"],[%BrowseDrills,"target"]]:
		var row: HBoxContainer = pair[0].get_parent()
		var emblem := TextureRect.new()
		emblem.name = "Emblem"
		emblem.texture = Runes.icon(pair[1])
		emblem.custom_minimum_size.x = 52
		emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(emblem)
		row.move_child(emblem,0)
		row.add_theme_constant_override("separation",12)
		var tile: PanelContainer = row.get_parent()
		tile.add_theme_stylebox_override("panel",Hall.panel("glass",10))
		var title: Label = row.get_child(1).get_child(0)
		Hall.heading(title)
		if not Display.contrast:
			Hall.scene_art(tile,"North" if pair[0]==%BrowseHeroes else "Crossing",.66)
	%Footer.text = "Offline playtest  ·  v%s" % ProjectSettings.get_setting("application/config/version")
	var entries: Array = []
	for group in Catalog.GROUPS.values():
		entries.append_array(group)

	%Summary.text = "Choose from %d heroes. Learn their abilities and take on the trials of the floating citadel." % entries.size()
	var journal = get_node("/root/ReachDisplay").journal
	%GallerySummary.text = "%d heroes  ·  %d/%d seals" % [entries.size(),journal.total_seals(),journal.actions.size()*3]
	_add_preferences()
	var stage := %FeaturedViewport.get_parent()
	stage.add_child(frame)
	stage.move_child(frame,0)
	Display.style_button(%EnterRange,Runes.icon("wing"),30)
	Display.style_button(%TourReach,Runes.icon("portal"),24)
	%TourReach.pressed.connect(_enter_tour)
	Display.style_button(%Hub,Runes.icon("wing"),24)
	for page in navigation:
		Display.style_button(navigation[page])
		Hall.tab(navigation[page],Display.contrast)
		navigation[page].text = navigation[page].text.to_upper()
		navigation[page].pressed.connect(_show_page.bind(page))
	Display.style_button(%BotMatch)
	%BotMatch.pressed.connect(func():
		get_tree().change_scene_to_file("res://scenes/levels/realms/unbound_reach/starfall/starfall.tscn"))
	enter_button.pressed.connect(_enter_range)
	%Hub.pressed.connect(_enter_range)
	%BrowseHeroes.pressed.connect(_show_page.bind("Heroes"))
	%BrowseDrills.pressed.connect(_show_page.bind("Practice"))
	%ThornDellTrial.pressed.connect(_open_solo_trial.bind(THORNDELL_TRIAL))
	%LockjawTrial.pressed.connect(_open_solo_trial.bind(LOCKJAW_TRIAL))
	%KumbraloTrial.pressed.connect(_open_solo_trial.bind(KUMBRALO_TRIAL))
	for details in STATIONS:
		_add_station(details)
	for solo in [%ThornDellTrial,%LockjawTrial,%KumbraloTrial]:
		Display.style_button(solo,Runes.portrait("CHR_"+solo.text,"Tank"),39)
	for link in [%BrowseHeroes,%BrowseDrills]:
		Display.style_button(link)
	_prepare_portrait()
	resized.connect(_layout)
	_layout()
	_show_page("Home")

func _show_page(page: String) -> void:
	active_page = page
	%Backdrop.material.set_shader_parameter("overlay",1.0 if Display.contrast else (0.0 if page == "Home" else .86))
	if transition:
		transition.kill()
	if not Display.reduced:
		transition = create_tween()
		transition.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		transition.tween_property(pages[page],"modulate",Color.WHITE,.22).from(Color(.79,.72,.95,.72))
	for key in pages:
		pages[key].visible = key == page
		navigation[key].set_pressed_no_signal(key == page)
	if page == "Heroes":
		if roster == null:
			roster = Roster.instantiate()
			roster.configure_for_menu()
			roster.hero_chosen.connect(_enter_hero_trial)
			roster.dismissed.connect(_show_page.bind("Home"))
			%HeroesPage.add_child(roster)
			roster.get_node("%Heading").add_theme_font_override("font", %ReachTitle.get_theme_font("font"))
		roster.focus_list()
	elif page == "Display":
		scale_picker.grab_focus()
		pages.Display.scroll_vertical = 0
	elif page == "Practice":
		%Drills.get_node("HeroTrials").find_child("Launch",true,false).grab_focus()
		%Practice.scroll_vertical = 0
	else:
		enter_button.grab_focus()

func _add_station(details: Dictionary) -> void:
	var card := PanelContainer.new()
	card.name = details.id
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 155.0
	%Drills.add_child(card)
	card.add_theme_stylebox_override("panel",Hall.panel("focus" if Display.contrast else "glass",10))
	var row := HBoxContainer.new()
	card.add_child(row)
	var art := TextureRect.new()
	art.texture = Runes.icon(["target","crystal","portal","crown"][details.station])
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size.x = 64
	row.add_child(art)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	if not Display.contrast:
		Hall.scene_art(card,["Arena","Garden","West","North"][details.station],.87)
	var heading := Label.new()
	Hall.heading(heading)
	heading.text = details.name
	heading.add_theme_font_size_override("font_size", 23)
	heading.add_theme_color_override("font_color", Color("f4d4a6"))
	column.add_child(heading)
	var description := Label.new()
	description.text = details.hint
	description.add_theme_constant_override("shadow_outline_size",5)
	description.add_theme_color_override("font_shadow_color",Color("0c071b"))
	description.add_theme_font_override("font",Hall.body())
	description.add_theme_font_size_override("font_size", 18)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(description)
	var launch := Button.new()
	launch.name = "Launch"
	launch.text = ["Start aim drill","Start escort","Open portals","Choose a hero"][details.station]
	Display.style_button(launch)
	launch.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	launch.pressed.connect(_enter_station.bind(details.station))
	column.add_child(launch)

func _prepare_portrait() -> void:
	var featured: Dictionary = Catalog.GROUPS.Tank[0]
	var portrait := load(Catalog.model_path(featured)) as PackedScene
	if portrait == null:
		return
	var pivot: Node3D = %PortraitPivot
	var model := portrait.instantiate() as Node3D
	pivot.add_child(model)
	preload("res://scripts/characters/hero_finish.gd").apply(model)
	var bounds := ModelBounds.of(model)
	if bounds.has_volume():
		var extent := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
		var fit := 4.26 / extent
		model.position -= bounds.get_center() * fit
		model.scale *= fit
	Display.animate_preview(model)
	pivot.rotation.y = PI - 0.32 if featured.get("faces_negative_z", false) else -0.32
	%PortraitCamera.look_at(Vector3(0, 0.02, 0))
	%FeaturedName.text = featured.name
	%FeaturedRole.text = "Tank  ·  " + featured.title

func _fit_feature() -> void:
	var extent: Vector2 = %FeaturedViewport.size
	if extent.y > 0. and extent.x > 0.:
		# Keep the widest idle pose in frame on near-square windows.
		var height := 3.98 if frame.centered else 3.82
		%PortraitCamera.size = maxf(height,4.64/extent.aspect())

func _layout() -> void:
	if size.y <= 0.0:
		return
	var compact := size.x-Display.inset.x-Display.inset.z < 750.0
	var short := size.y < 580
	var small_header := size.x < 980
	var header := $Shell/Header/Brand
	insignia.visible = size.x >= 980 and not short
	settings_preview.get_parent().visible = size.x >= 935 and not short and not Display.contrast
	header.visible = not short and (size.x >= 870 or size.x < 580)
	header.get_node("Title").add_theme_font_size_override("font_size",26 if small_header else 34)
	$Shell.offset_top = (6 if short else 12) + Display.inset.y
	$Shell.offset_bottom = -8 - Display.inset.w
	%Header.add_theme_constant_override("separation",6 if small_header else 10)
	$Shell.add_theme_constant_override("separation",5 if short else 9)
	%Footer.visible = not short
	%Header.get_node("Navigation").add_theme_constant_override("separation",3 if small_header else 8)
	for node in navigation.values():
		node.add_theme_font_size_override("font_size",16 if small_header else 20)
	var tight := size.x-Display.inset.x-Display.inset.z < 784.
	for tab in navigation.values():
		if tight:
			tab.add_theme_font_size_override("font_size",14)
	%BotMatch.custom_minimum_size.x = 79 if tight else 130
	%BotMatch.add_theme_font_size_override("font_size",14 if tight else 19)
	settings_button.custom_minimum_size.x = 60 if tight else (76 if small_header else 112)
	%Summary.add_theme_font_size_override("font_size",17 if short or compact else 21)
	%FeaturedCopy.add_theme_constant_override("separation",7 if short or compact else 11)
	for link in [%BrowseHeroes,%BrowseDrills]:
		link.get_parent().get_node("Emblem").visible = size.x >= 1060 and not compact
		link.custom_minimum_size.x = 97 if compact else 122
		link.add_theme_font_size_override("font_size",16 if compact else 18)
	for copy in [%GallerySummary,$Shell/Pages/Home/HomeContent/HomeLinks/LabCard/LabContent/LabCopy/LabSummary]:
		copy.get_parent().get_child(0).add_theme_font_size_override("font_size",16 if compact else 21)
		copy.add_theme_font_size_override("font_size",13 if compact else 15)
	%FeaturedViewport.offset_bottom = -53
	frame.centered = compact
	frame.anchor_top = 0.48 if compact else 0.0
	frame.offset_bottom = -48 if compact else 0
	%PortraitCaption.offset_top = -69
	%PortraitCaption.add_theme_constant_override("separation",0)
	var narrow := size.x < 580.0
	var margin := 10.0 if compact or short else 38.0
	$Shell.offset_left = margin + Display.inset.x
	$Shell.offset_right = -margin - Display.inset.z
	%Header.vertical = narrow
	%HomeLinks.vertical = compact
	%Shortcuts.vertical = narrow
	%Drills.columns = 1 if compact else 2
	%HomeNav.custom_minimum_size.x = 52 if tight else 110
	%HeroRoster.custom_minimum_size.x = 57.0 if tight else 110.0
	%LabNav.custom_minimum_size.x = 90.0 if tight else 140.0
	%Feature.custom_minimum_size.y = 585 if compact else (299 if short else 365)
	%FeaturedCopy.anchor_right = 1.0 if compact else 0.46
	%FeaturedCopy.anchor_bottom = 0.53 if compact else 1.0
	%FeaturedCopy.offset_left = 22.0 if compact else 38.0
	var heading_size := 36 if compact or short else (42 if size.x < 1080 else 59)
	var available := (size.x-margin*2-Display.inset.x-Display.inset.z)*(1. if compact else .46)-55.
	var small_actions := available < 422.
	%EnterRange.custom_minimum_size.x = 126 if small_actions else 230
	%TourReach.custom_minimum_size.x = 108 if small_actions else 178
	%EnterRange.icon = null if small_actions else Runes.icon("wing")
	%TourReach.icon = null if small_actions else Runes.icon("portal")
	%EnterRange.add_theme_font_size_override("font_size",16 if small_actions else 22)
	%TourReach.add_theme_font_size_override("font_size",16 if small_actions else 19)
	while heading_size > 25 and Hall.title().get_string_size("The Unbound",HORIZONTAL_ALIGNMENT_LEFT,-1,heading_size).x > available:
		heading_size -= 1
	%ReachTitle.add_theme_font_size_override("font_size",heading_size)
	%FeaturedViewport.anchor_left = 0.0 if compact else 0.42
	%FeaturedViewport.anchor_top = 0.50 if compact else 0.0
	_fit_feature()
	%PortraitCaption.anchor_left = 0.0 if compact else 0.51
	%PortraitCaption.offset_right = 0.0 if compact else -24.0
	%CaptionFade.anchor_left = 0.0 if compact else 0.44
	var backdrop: ShaderMaterial = %Backdrop.material
	backdrop.set_shader_parameter("aspect", size.x / size.y)

func _enter_range() -> void:
	get_tree().change_scene_to_file(RANGE_SCENE)

func _enter_tour() -> void:
	var scene := load(RANGE_SCENE) as PackedScene
	var reach := scene.instantiate()
	reach.initial_tour = true
	if score:
		reach.tour_music_position = score.get_playback_position()
	get_tree().change_scene_to_node(reach)

func _enter_station(index: int) -> void:
	var scene := load(RANGE_SCENE) as PackedScene
	var reach := scene.instantiate()
	reach.initial_station = index
	get_tree().change_scene_to_node(reach)

func _enter_hero_trial(entry: Dictionary, role: String) -> void:
	var scene := load(RANGE_SCENE) as PackedScene
	var reach := scene.instantiate()
	reach.initial_hero = entry
	reach.initial_role = role
	get_tree().change_scene_to_node(reach)

func _open_solo_trial(path: String) -> void:
	get_tree().change_scene_to_file(path)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		_enter_range()
	elif active_page != "Home" and event.is_action_pressed("ui_cancel"):
		_show_page("Home")

func _process(delta: float) -> void:
	if Display.reduced or active_page != "Home":
		return
	elapsed += delta
	city.pan(elapsed)
	%PortraitPivot.rotation.y += (sin(elapsed*0.72)-sin((elapsed-delta)*0.72))*0.26
	%EnterRange.self_modulate = Color(1,0.92+0.08*cos(elapsed*2),1)

func _add_preferences() -> void:
	settings_button.text = "Display"
	settings_button.toggle_mode = true
	$Shell/Header/Navigation.add_child(settings_button)
	navigation.Display = settings_button
	var panel := ScrollContainer.new()
	panel.follow_focus = true
	panel.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	$Shell/Pages.add_child(panel)
	panel.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	pages.Display = panel
	var row := HBoxContainer.new()
	row.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation",40)
	panel.add_child(row)
	var choices := VBoxContainer.new()
	choices.add_theme_constant_override("separation",6)
	choices.size_flags_horizontal = SIZE_EXPAND_FILL
	choices.size_flags_stretch_ratio = 1.15
	row.add_child(choices)
	var preview := VBoxContainer.new()
	preview.size_flags_horizontal = SIZE_EXPAND_FILL
	preview.size_flags_stretch_ratio = 1.6
	preview.add_theme_constant_override("separation",22)
	preview.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(preview)
	settings_preview.texture = preload("res://assets/ui/command/Realms/North.webp")
	settings_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	settings_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	settings_preview.custom_minimum_size.y = 242
	preview.add_child(settings_preview)
	settings_guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	settings_guide.add_theme_font_size_override("font_size",19)
	settings_guide.add_theme_font_override("font",Hall.body())
	preview.add_child(settings_guide)
	var title := Label.new()
	title.text = "Display & sound"
	Hall.heading(title)
	title.add_theme_font_size_override("font_size",28)
	title.add_theme_color_override("font_color",Color("ffda99"))
	choices.add_child(title)
	for value in [85,100,110,125]:
		scale_picker.add_item("UI scale   ·   %d%%" % value,value)
	scale_picker.select(scale_picker.get_item_index(roundi(Display.scale_factor*100)))
	for quality in ["Quality","Balanced","Performance"]:
		graphics_picker.add_item("Graphics   ·   "+quality)
	graphics_picker.select(Display.graphics)
	for percent in Display.SENSITIVITIES:
		aim_picker.add_item("Look speed   ·   %d%%" % percent,percent)
	aim_picker.select(aim_picker.get_item_index(Display.sensitivity))
	high.text = "High contrast"
	high.button_pressed = Display.contrast
	still.text = "Reduced motion"
	still.button_pressed = Display.reduced
	light_fx.text = "Bloom & colour grading"
	light_fx.button_pressed = Display.bloom
	music_toggle.text = "Menu music"
	music_toggle.button_pressed = Display.music
	sound_toggle.text = "Sound effects"
	sound_toggle.button_pressed = Display.sound
	for group in level_pickers:
		for value in Display.LEVELS: level_pickers[group].add_item("%s volume   ·   %d%%" % [group.capitalize(),value],value)
		level_pickers[group].select(Display.LEVELS.find(Display.volume[group]))
	captions.text = "Hero captions"
	captions.button_pressed = Display.captions
	for tone in Display.FOE_TINTS: foe_picker.add_item("Enemy outline   ·   "+tone)
	foe_picker.select(Display.foe_tint)
	save.text = "Apply settings"
	save.theme_type_variation = &"AccentButton"
	var hints := ["Adjust the size of text and controls to suit your screen.",
		"Quality keeps full detail. Balanced and Performance lower 3D resolution and shadow distance. Text stays sharp.",
		"Change mouse and touch sensitivity in the Reach and first-person trials. Adjust sticks separately in the controller menu.",
		"Use a darker backdrop and brighter outlines for menus and controls.",
		"Pause decorative motion and skip extra spell effects.",
		"Soften bright lights and deepen shadows. Turn this off to reduce the graphics load.",
		"Play the theme in the command hall and the Reach tour.","Hear menu feedback, hits and ability cues.",
		"Set the level of hits, footsteps and abilities.","Set the level of menu and match music.","Set the level of hero lines.",
		"Show what heroes say as text during a match.","Pick the enemy outline that is easiest for you to see.",
		"Save these preferences and return to the command hall."]
	settings_guide.text = hints[0]
	for item in [scale_picker,graphics_picker,aim_picker,high,still,light_fx,music_toggle,sound_toggle,level_pickers.effects,level_pickers.music,level_pickers.voices,captions,foe_picker,save]:
		var tip: String = hints[choices.get_child_count()-1]
		item.mouse_entered.connect(func(): settings_guide.text = tip)
		item.focus_entered.connect(func(): settings_guide.text = tip)
		item.custom_minimum_size = Vector2(286,46)
		item.size_flags_horizontal = SIZE_FILL
		Display.style_button(item)
		choices.add_child(item)
	save.pressed.connect(_apply_preferences)

func _apply_preferences() -> void:
	Display.scale_factor = scale_picker.get_selected_id() / 100.0
	Display.graphics = graphics_picker.selected
	Display.sensitivity = aim_picker.get_selected_id()
	Display.contrast = high.button_pressed
	Display.reduced = still.button_pressed
	Display.bloom = light_fx.button_pressed
	Display.music = music_toggle.button_pressed
	Display.sound = sound_toggle.button_pressed
	for group in level_pickers: Display.volume[group] = level_pickers[group].get_selected_id()
	Display.captions = captions.button_pressed
	Display.foe_tint = foe_picker.selected
	if get_node("/root/ReachDisplay").save_preferences() == OK:
		get_tree().reload_current_scene()
	else:
		save.text = "Save failed · Retry"
