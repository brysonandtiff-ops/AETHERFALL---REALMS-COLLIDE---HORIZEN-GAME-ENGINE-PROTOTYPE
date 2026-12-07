extends Control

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

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	%Footer.text = "Offline playtest  ·  v%s" % ProjectSettings.get_setting("application/config/version")
	var entries: Array = []
	for group in Catalog.GROUPS.values():
		entries.append_array(group)
	var model_count := entries.filter(func(entry: Dictionary): return not Catalog.model_path(entry).is_empty()).size()
	%Summary.text = "Try all %d hero kits in a shared arena. Switch heroes or retry without leaving the map." % entries.size()
	%GallerySummary.text = "%d kits  ·  %d imported models" % [entries.size(), model_count]
	for page in navigation:
		navigation[page].pressed.connect(_show_page.bind(page))
	enter_button.pressed.connect(_enter_range)
	%Hub.pressed.connect(_enter_range)
	%BrowseHeroes.pressed.connect(_show_page.bind("Heroes"))
	%BrowseDrills.pressed.connect(_show_page.bind("Practice"))
	%ThornDellTrial.pressed.connect(_open_solo_trial.bind(THORNDELL_TRIAL))
	%LockjawTrial.pressed.connect(_open_solo_trial.bind(LOCKJAW_TRIAL))
	%KumbraloTrial.pressed.connect(_open_solo_trial.bind(KUMBRALO_TRIAL))
	for details in STATIONS:
		_add_station(details)
	_prepare_portrait()
	resized.connect(_layout)
	_layout()
	_show_page("Home")

func _show_page(page: String) -> void:
	active_page = page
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
		roster.heroes.grab_focus()
	elif page == "Practice":
		%Hub.grab_focus()
	else:
		enter_button.grab_focus()

func _add_station(details: Dictionary) -> void:
	var card := PanelContainer.new()
	card.name = details.id
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 134.0
	%Drills.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	card.add_child(column)
	var heading := Label.new()
	heading.text = details.name
	heading.add_theme_font_size_override("font_size", 23)
	heading.add_theme_color_override("font_color", Color("f4d4a6"))
	column.add_child(heading)
	var description := Label.new()
	description.text = details.hint
	description.add_theme_font_size_override("font_size", 16)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(description)
	var launch := Button.new()
	launch.name = "Launch"
	launch.text = "Choose a hero" if details.id == "HeroTrials" else "Start drill"
	launch.custom_minimum_size.y = 44.0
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
	var bounds := ModelBounds.of(model)
	if bounds.has_volume():
		var extent := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
		var fit := 3.06 / extent
		model.position -= bounds.get_center() * fit
		model.scale *= fit
	pivot.rotation.y = PI - 0.32 if featured.get("faces_negative_z", false) else -0.32
	%PortraitCamera.look_at(Vector3(0, 0.10, 0))
	%FeaturedName.text = featured.name
	%FeaturedRole.text = "Tank  ·  " + featured.title

func _layout() -> void:
	if size.y <= 0.0:
		return
	var compact := size.x < 780.0
	var narrow := size.x < 580.0
	var margin := 16.0 if compact else 42.0
	$Shell.offset_left = margin
	$Shell.offset_right = -margin
	%Header.vertical = narrow
	%HomeLinks.vertical = compact
	%Shortcuts.vertical = narrow
	%Drills.columns = 1 if compact else 2
	%HomeNav.custom_minimum_size.x = 80.0 if narrow else 110.0
	%HeroRoster.custom_minimum_size.x = 84.0 if narrow else 110.0
	%LabNav.custom_minimum_size.x = 126.0 if narrow else 140.0
	%Feature.custom_minimum_size.y = 510.0 if compact else 390.0
	%FeaturedCopy.anchor_right = 1.0 if compact else 0.46
	%FeaturedCopy.anchor_bottom = 0.53 if compact else 1.0
	%FeaturedCopy.offset_left = 22.0 if compact else 38.0
	%ReachTitle.add_theme_font_size_override("font_size", 39 if compact else 59)
	%FeaturedViewport.anchor_left = 0.0 if compact else 0.42
	%FeaturedViewport.anchor_top = 0.50 if compact else 0.0
	%PortraitCaption.anchor_left = 0.0 if compact else 0.51
	%PortraitCaption.offset_right = 0.0 if compact else -24.0
	%CaptionFade.anchor_left = 0.0 if compact else 0.44
	var backdrop: ShaderMaterial = %Backdrop.material
	backdrop.set_shader_parameter("aspect", size.x / size.y)

func _enter_range() -> void:
	get_tree().change_scene_to_file(RANGE_SCENE)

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
