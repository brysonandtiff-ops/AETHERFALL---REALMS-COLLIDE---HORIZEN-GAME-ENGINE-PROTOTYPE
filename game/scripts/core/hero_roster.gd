extends Control

const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const Kits := preload("res://scripts/characters/roster_kits.gd")
const ModelBounds := preload("res://scripts/characters/model_bounds.gd")
const TrialFactory := preload("res://scripts/characters/hero_trial_factory.gd")
const TITLE := "res://scenes/bootstrap/main.tscn"

signal hero_chosen(entry: Dictionary, role: String)
signal dismissed

@onready var heroes: ItemList = %Heroes
@onready var play: Button = %Play
@onready var preview: SubViewport = %Preview
@onready var model_pivot: Node3D = %ModelPivot

var current_group: Array
var current_role := "Tank"
var selected: Dictionary
var embedded := false
var in_menu := false
var preferred_hero := ""
var role_tabs: Dictionary = {}

func configure_for_reach(hero_id: String) -> void:
	embedded = true
	preferred_hero = hero_id

func configure_for_menu() -> void:
	embedded = true
	in_menu = true

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if in_menu:
		%Heading.text = "Hero Gallery"
		%Heading.add_theme_color_override("font_color", Color("f9d9a4"))
		%Title.hide()
		$Layout.offset_left = 0.0
		$Layout.offset_right = 0.0
		$Layout.offset_top = 2.0
		$Layout.offset_bottom = 0.0
		$Background.hide()
	elif embedded:
		%Heading.text = "Hero Trials"
		%Title.text = "Back"
	%Title.pressed.connect(_back)
	play.pressed.connect(_launch)
	%BloodshieldTrial.pressed.connect(_launch_bloodshield)
	%Partner.pressed.connect(_show_partner)
	heroes.item_selected.connect(_show_hero)
	heroes.item_activated.connect(func(_index: int): _launch())
	var group := ButtonGroup.new()
	for role in Catalog.GROUPS:
		var tab := Button.new()
		tab.text = role
		tab.custom_minimum_size = Vector2(110, 44)
		tab.toggle_mode = true
		tab.button_group = group
		tab.pressed.connect(_show_group.bind(role))
		%Roles.add_child(tab)
		role_tabs[role] = tab
	var camera: Camera3D = %PreviewCamera
	camera.position = Vector3(1.4, 0.9, 5.4)
	camera.look_at(Vector3.ZERO)
	_select_profile(_find_profile(preferred_hero, ["Tank", 0]))
	resized.connect(_layout)
	_layout()
	visibility_changed.connect(_set_input_active)
	_set_input_active()
	heroes.grab_focus()

func _layout() -> void:
	var compact := size.x < 770.0
	var narrow := size.x < 565.0
	%Index.custom_minimum_size.x = 118.0 if narrow else (182.0 if compact else 260.0)
	%Body.vertical = compact
	%Artwork.custom_minimum_size.x = 0.0 if compact else 310.0
	var art_height := clampf(size.y - 295.0, 195.0, 360.0) if in_menu else 360.0
	%ModelPreview.custom_minimum_size.y = 218.0 if compact else art_height
	for tab in role_tabs.values():
		tab.custom_minimum_size.x = 68.0 if narrow else 110.0

func _set_input_active() -> void:
	set_process_unhandled_input(is_visible_in_tree())

func _find_profile(hero_id: String, fallback: Array = []) -> Array:
	for role in Catalog.GROUPS:
		var index: int = Catalog.GROUPS[role].find_custom(func(entry: Dictionary): return entry.id == hero_id)
		if index >= 0:
			return [role, index]
	return fallback

func _select_profile(profile: Array) -> void:
	role_tabs[profile[0]].set_pressed_no_signal(true)
	_show_group(profile[0], profile[1])

func _show_partner() -> void:
	var profile := _find_profile(selected.get("partner", ""))
	if not profile.is_empty():
		_select_profile(profile)
		heroes.grab_focus()

func _show_group(role: String, index := 0) -> void:
	current_role = role
	current_group = Catalog.GROUPS[role]
	heroes.clear()
	for entry in current_group:
		heroes.add_item(entry.name)
		if entry.has("trial") or Kits.KITS.has(entry.id):
			heroes.set_item_custom_fg_color(heroes.item_count - 1, Color("ddbbf9"))
	heroes.select(index)
	heroes.ensure_current_is_visible.call_deferred()
	_show_hero(index)

func _show_hero(index: int) -> void:
	selected = current_group[index]
	%HeroName.text = selected.name
	%HeroTitle.text = selected.title
	var partner := _find_profile(selected.get("partner", ""))
	%Partner.visible = not partner.is_empty()
	if %Partner.visible:
		%Partner.text = "Partner · " + Catalog.GROUPS[partner[0]][partner[1]].name
	%Hook.text = selected.hook
	var draft: Dictionary = Kits.KITS.get(selected.id, {})
	%KitStatus.text = "Provisional practice kit" if not draft.is_empty() else selected.kit
	%Note.text = selected.get("note", "")
	%Note.visible = not %Note.text.is_empty()
	for child in %Abilities.get_children():
		%Abilities.remove_child(child)
		child.queue_free()
	if draft.is_empty():
		for ability in selected.get("abilities", []):
			_add_ability(ability)
	else:
		for i in range(draft.actions.size()):
			var action: Dictionary = draft.actions[i]
			_add_ability("%s · %s · %s" % [["R", "Q", "E", "F", "G"][i], action.name, action.text])
		if draft.has("passive"):
			_add_ability("Passive · %s · %s" % [draft.passive.name, draft.passive.text])
	%Scroll.scroll_vertical = 0
	play.visible = not Catalog.trial_path(selected).is_empty() or not draft.is_empty()
	%BloodshieldTrial.visible = selected.id == "CHR_Vellaris_Bloodshield"
	play.text = "  Open ability drill  " if Catalog.model_path(selected).is_empty() else "  Play trial  "
	_show_art()

func _add_ability(content: String) -> void:
	var line := Label.new()
	line.text = content
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	%Abilities.add_child(line)

func _show_art() -> void:
	for child in model_pivot.get_children():
		model_pivot.remove_child(child)
		child.queue_free()
	var mesh_path := Catalog.model_path(selected)
	var reference_path := Catalog.REFERENCES.path_join(selected.id + ".webp")
	%Reference.texture = load(reference_path) if ResourceLoader.exists(reference_path) else null
	%Reference.visible = %Reference.texture != null
	%ModelPreview.visible = not mesh_path.is_empty() and ResourceLoader.exists(mesh_path, "PackedScene")
	%Artwork.visible = %Reference.visible or %ModelPreview.visible
	preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if not %ModelPreview.visible:
		%ModelStatus.text = "Meshy reference · 3D export pending" if %Reference.visible else "3D export pending"
		return
	var scene := load(mesh_path) as PackedScene
	var model := scene.instantiate() as Node3D
	model_pivot.add_child(model)
	var bounds := ModelBounds.of(model)
	if bounds.has_volume():
		var extent := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
		var fit := 2.65 / extent
		model.position -= bounds.get_center() * fit
		model.scale *= fit
	model_pivot.rotation.y = PI - 0.24 if selected.get("faces_negative_z", false) else -0.24
	preview.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	%Reference.hide()
	%ModelStatus.text = selected.get("art", "Optimized Meshy export · 3D preview")

func _process(delta: float) -> void:
	if %ModelPreview.is_visible_in_tree():
		model_pivot.rotate_y(delta * 0.32)

func _launch() -> void:
	_launch_trial(selected, current_role)

func _launch_bloodshield() -> void:
	var entry := selected.duplicate()
	entry.erase("viewmodel")
	entry.merge({"mesh": "Reach_World.glb", "reach_rig": true, "bloodshield_loadout": true}, true)
	_launch_trial(entry, "Tank")

func _launch_trial(entry: Dictionary, role: String) -> void:
	if embedded:
		hero_chosen.emit(entry, role)
		return
	var trial := TrialFactory.create(entry, role)
	if trial:
		get_tree().change_scene_to_node(trial)

func _back() -> void:
	if embedded:
		dismissed.emit()
	else:
		get_tree().change_scene_to_file(TITLE)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
	elif embedded and event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_BACK:
			_back()
		elif event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			var roles := Catalog.GROUPS.keys()
			var step := 1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1
			var role: String = roles[posmod(roles.find(current_role) + step, roles.size())]
			role_tabs[role].button_pressed = true
			_show_group(role)
			heroes.grab_focus()
