extends Control

const Journal := preload("res://scripts/characters/trial_journal.gd")
const MasteryStrip := preload("res://scripts/ui/mastery_strip.gd")
var progress := MasteryStrip.new()
var alternate := MasteryStrip.new()
@onready var journal: Journal = get_node("/root/ReachDisplay").journal
const Hall := preload("res://scripts/ui/hall_style.gd")
const Display := preload("res://scripts/ui/reach_display.gd")
const Runes := preload("res://scripts/ui/runes.gd")
const Astral := preload("res://scripts/ui/astral_frame.gd")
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

var turntable := 0.0
var bearing := 0.0
var detail_open := false
var list_button := Button.new()
var heading_row := HBoxContainer.new()
var split := HBoxContainer.new()
var ornament := Astral.new()
@onready var details: PanelContainer = $Layout/Columns/Details

func _ready() -> void:
	Hall.studio(preview,Display.graphics != Display.Graphics.PERFORMANCE)
	Hall.heading(%Heading)
	Hall.heading(%HeroName)
	for item in [%HeroTitle,%Hook,%ModelStatus,%KitStatus,%Note,heroes]:
		item.add_theme_font_override("font",Hall.body())
	%HeroTitle.add_theme_color_override("font_color",Color("9defff"))
	heroes.add_theme_font_size_override("font_size",19)
	heroes.add_theme_color_override("font_selected_color",Color("ffebb9"))
	play.theme_type_variation = &"AccentButton"
	var profile := %HeroName.get_parent()
	profile.add_child(heading_row)
	profile.move_child(heading_row,0)
	%HeroName.reparent(heading_row)
	%HeroName.size_flags_horizontal = SIZE_EXPAND_FILL
	%HeroName.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	%Partner.reparent(heading_row)
	Display.style_button(%Partner,Runes.icon("link"),20)
	profile.add_child(split)
	profile.move_child(split,%Scroll.get_index())
	split.size_flags_vertical = SIZE_EXPAND_FILL
	%Scroll.reparent(split)
	%Scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	%Artwork.reparent(split)
	split.move_child(%Artwork,0)
	%Artwork.size_flags_vertical = SIZE_EXPAND_FILL
	%ModelPreview.size_flags_vertical = SIZE_EXPAND_FILL
	%ModelPreview.add_child(ornament)
	%ModelPreview.resized.connect(_fit_preview)
	ornament.show_behind_parent = true
	ornament.centered = true
	%Preview.transparent_bg = true
	%PreviewCamera.size = 3.15
	list_button.text = "All heroes"
	list_button.pressed.connect(focus_list)
	%Heading.get_parent().add_child(list_button)
	Display.style_button(list_button)
	Display.style_button(%Title)
	Display.style_button(play,Runes.icon("wing"))
	Display.style_button(%BloodshieldTrial,Runes.icon("Tank"))
	play.size_flags_horizontal = SIZE_EXPAND_FILL
	%BloodshieldTrial.size_flags_horizontal = SIZE_EXPAND_FILL
	heroes.fixed_icon_size = Vector2i(59,59)
	heroes.add_theme_constant_override("icon_margin",12)
	heroes.add_theme_constant_override("v_separation",4)
	heroes.add_theme_stylebox_override("panel", Hall.panel("focus" if Display.contrast else "glass",4))
	for state in ["selected","selected_focus"]:
		heroes.add_theme_stylebox_override(state,Hall.panel("selected",4))
	for item in [%Index,details]:
		item.add_theme_stylebox_override("panel",Hall.panel("focus" if Display.contrast else "glass",10))
	%Scroll.follow_focus = true
	%Scroll.focus_mode = FOCUS_ALL
	var info := %Abilities.get_parent()
	progress.name = "HeroMastery"
	alternate.name = "BloodshieldMastery"
	info.add_child(progress)
	info.add_child(alternate)
	info.move_child(progress,0)
	info.move_child(alternate,1)
	info.move_child(%ModelStatus,info.get_child_count()-1)
	info.move_child(%KitStatus,info.get_child_count()-1)
	%KitStatus.add_theme_font_size_override("font_size",14)
	info.add_theme_constant_override("separation",8)
	%Abilities.add_theme_constant_override("separation",5)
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
	# Click also fires on the already highlighted first card. Keyboard arrows only browse.
	heroes.item_clicked.connect(func(index: int,_position: Vector2,button: int):
		if _compact() and button == MOUSE_BUTTON_LEFT:
			_pick_card(index))
	heroes.item_activated.connect(func(index: int):
		if _compact() and not detail_open:
			_pick_card(index)
		else:
			_launch())
	var group := ButtonGroup.new()
	for role in Catalog.GROUPS:
		var tab := Button.new()
		tab.text = role
		Display.style_button(tab,Runes.icon(role),24)
		tab.custom_minimum_size = Vector2(110, 44)
		tab.toggle_mode = true
		tab.button_group = group
		tab.pressed.connect(_show_group.bind(role))
		%Roles.add_child(tab)
		role_tabs[role] = tab
	preview.msaa_3d = Display.antialiasing()
	var camera: Camera3D = %PreviewCamera
	camera.position = Vector3(0.75, 0.45, 5.4)
	camera.look_at(Vector3.ZERO)
	_select_profile(_find_profile(preferred_hero, ["Tank", 0]))
	resized.connect(_layout)
	_layout()
	visibility_changed.connect(_set_input_active)
	_set_input_active()
	heroes.grab_focus()

func _compact() -> bool:
	return size.x < 750.0 or size.y < 380.0

func focus_list() -> void:
	detail_open = false
	_layout()
	heroes.grab_focus()
	heroes.ensure_current_is_visible.call_deferred()

func _pick_card(index: int) -> void:
	if selected != current_group[index]:
		_show_hero(index)
	if _compact():
		detail_open = true
		_layout()
		play.grab_focus()

func _layout() -> void:
	var compact := _compact()
	var narrow := size.x < 570
	var short := size.y < 420
	var single := size.x < 735
	var show_list := not compact or not detail_open
	%Index.visible = show_list
	details.visible = not compact or detail_open
	list_button.visible = compact and detail_open
	%Index.size_flags_horizontal = SIZE_EXPAND_FILL if compact else SIZE_FILL
	%Index.custom_minimum_size.x = 0 if compact else 252
	%Index.custom_minimum_size.y = 0
	%Heading.text = "Heroes" if narrow else ("Hero Gallery" if in_menu else "Hero Trials")
	%Heading.add_theme_font_size_override("font_size",21 if narrow or short else 29)
	%BloodshieldTrial.add_theme_font_size_override("font_size",14 if narrow else 16)
	%BloodshieldTrial.text = "Bloodshield Tank" if narrow else "Bloodshield Tank trial"
	$Layout.add_theme_constant_override("separation",5 if short else 9)
	%Roles.add_theme_constant_override("separation",4 if narrow else 10)
	if not in_menu:
		$Layout.offset_left = 10 + Display.inset.x
		$Layout.offset_right = -10 - Display.inset.z
		$Layout.offset_top = 8 + Display.inset.y
		$Layout.offset_bottom = -8 - Display.inset.w
	%Roles.visible = not list_button.visible
	for tab in role_tabs.values():
		tab.custom_minimum_size.x = 0 if narrow else 118
		tab.size_flags_horizontal = SIZE_EXPAND_FILL if narrow else SIZE_FILL
		tab.add_theme_font_size_override("font_size",13 if narrow else 16)
		tab.add_theme_constant_override("icon_max_width",16 if narrow else 24)
	%HeroName.add_theme_font_size_override("font_size",19 if narrow or short else 26)
	%Reference.custom_minimum_size.y = 190 if single else 0
	%Reference.size_flags_vertical = SIZE_EXPAND_FILL
	%HeroTitle.visible = not short
	%Partner.add_theme_font_size_override("font_size",12 if narrow else 15)
	%Title.custom_minimum_size.x = 70
	%Body.vertical = single
	var destination := %Body if single else split
	if %Artwork.get_parent() != destination:
		%Artwork.reparent(destination)
		destination.move_child(%Artwork,0)
	%Artwork.custom_minimum_size.x = 0 if single else clampf(size.x*0.31,218,465)
	%ModelPreview.custom_minimum_size.y = 230 if single else 0
	%Artwork.size_flags_horizontal = SIZE_EXPAND_FILL if single else SIZE_FILL
	%Body.add_theme_constant_override("separation",10)

func _set_input_active() -> void:
	set_process_unhandled_input(is_visible_in_tree())

func _find_profile(hero_id: String, fallback: Array = []) -> Array:
	for role in Catalog.GROUPS:
		var index: int = Catalog.GROUPS[role].find_custom(func(entry: Dictionary): return entry.id == hero_id)
		if index >= 0:
			return [role, index]
	return fallback

func _select_profile(profile: Array) -> void:
	_show_group(profile[0], profile[1])

func _show_partner() -> void:
	var profile := _find_profile(selected.get("partner", ""))
	if not profile.is_empty():
		_select_profile(profile)
		if _compact():
			play.grab_focus()
		else:
			heroes.grab_focus()

func _show_group(role: String, index := 0) -> void:
	for key in role_tabs:
		role_tabs[key].set_pressed_no_signal(key == role)
	current_role = role
	current_group = Catalog.GROUPS[role]
	heroes.clear()
	for entry in current_group:
		var earned: int = journal.summary(entry.id).count
		var marks := "   " + "✦".repeat(earned) if earned else ""
		heroes.add_item(entry.name+marks,Runes.portrait(entry.id,role))
		if entry.has("trial") or Kits.KITS.has(entry.id):
			heroes.set_item_custom_fg_color(heroes.item_count - 1, Color("ddbbf9"))
	heroes.select(index)
	heroes.ensure_current_is_visible.call_deferred()
	_show_hero(index)

func _show_hero(index: int) -> void:
	selected = current_group[index]
	progress.update_record(journal.summary(selected.id),"DAMAGE" if selected.id=="CHR_Vellaris_Bloodshield" else "MASTERY")
	alternate.visible = selected.id=="CHR_Vellaris_Bloodshield"
	if alternate.visible:
		alternate.update_record(journal.summary(Journal.BLOODSHIELD),"TANK")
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
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row := HBoxContainer.new()
	var icon := TextureRect.new()
	var slot := %Abilities.get_child_count()
	var keys: Array = journal.actions.get(selected.id,[])
	var live_slot := slot
	if selected.id == "CHR_Syphra" and slot in [4,5]:
		live_slot = 9-slot
	var short: String = keys[live_slot] if live_slot < keys.size() else "crystal"
	var learned: bool = short in journal.records.get(selected.id,{}).get("casts",[])
	if content.count(" · ") >= 2 and not content.begins_with("Passive"):
		var description := content.split(" · ",true,1)[1]
		if OS.get_environment("AF_FORCE_TOUCH_UI") == "1" or DisplayServer.is_touchscreen_available():
			content = description
		elif not Input.get_connected_joypads().is_empty():
			content = ["X","LB","RB","B","↑","→"][live_slot] + " · " + description
		if Runes.ULTIMATES.get(selected.id,"") == short:
			content = "Ultimate · " + content
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation",0)
	var split_at := content.rfind(" · ")
	if split_at > 0:
		var header := Label.new()
		header.text = content.left(split_at) + ("   ·   Used" if learned else "")
		header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		header.add_theme_color_override("font_color",Color("ffe391") if content.begins_with("Ultimate") else Color("b4eaff"))
		header.add_theme_font_size_override("font_size",17)
		header.add_theme_font_override("font",Hall.body())
		copy.add_child(header)
		content = content.substr(split_at+3)
	line.text = content
	line.add_theme_font_override("font",Hall.body())
	icon.texture = Runes.icon(short,live_slot,selected.id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(37,37)
	icon.size_flags_vertical = SIZE_SHRINK_BEGIN
	line.add_theme_font_size_override("font_size",15)
	line.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(icon)
	copy.add_child(line)
	row.add_theme_constant_override("separation",8)
	row.add_child(copy)
	%Abilities.add_child(row)

func _fit_preview() -> void:
	var extent: Vector2 = %ModelPreview.size
	if extent.y > 0:
		%PreviewCamera.size = 3.0 / minf(1.0,maxf(extent.aspect(),0.1))

func _show_art() -> void:
	for child in model_pivot.get_children():
		model_pivot.remove_child(child)
		child.queue_free()
	var mesh_path := Catalog.model_path(selected)
	var reference_path := Catalog.REFERENCES.path_join(selected.id + ".webp")
	%Reference.texture = load(reference_path) if ResourceLoader.exists(reference_path) else null
	%Reference.visible = %Reference.texture != null
	%ModelPreview.visible = not mesh_path.is_empty() and ResourceLoader.exists(mesh_path, "PackedScene")
	%Artwork.show()
	if not %Reference.visible and not %ModelPreview.visible:
		%Reference.texture = Runes.icon(current_role)
		%Reference.show()
		%ModelStatus.text = "Practice avatar · 3D export pending"
		preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if not %ModelPreview.visible:
		%ModelStatus.text = "Meshy reference · 3D export pending" if %Reference.visible else "3D export pending"
		return
	var scene := load(mesh_path) as PackedScene
	var model := scene.instantiate() as Node3D
	model_pivot.add_child(model)
	preload("res://scripts/characters/hero_finish.gd").apply(model)
	var bounds := ModelBounds.of(model)
	if bounds.has_volume():
		var extent := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
		var fit := 2.93 / extent
		model.position -= bounds.get_center() * fit
		model.scale *= fit
	turntable = 0.0
	bearing = PI if selected.get("faces_negative_z", false) else 0.0
	model_pivot.rotation.y = bearing
	preview.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	%Reference.hide()
	Display.animate_preview(model)
	%ModelStatus.text = selected.get("art", "Optimized Meshy export · 3D preview")

func _process(delta: float) -> void:
	if %ModelPreview.is_visible_in_tree() and not Display.reduced:
		turntable += delta * .57
		model_pivot.rotation.y = bearing + sin(turntable)*.5
	if %Scroll.has_focus():
		%Scroll.scroll_vertical += roundi(Input.get_axis("ui_up","ui_down")*delta*380)

func _launch() -> void:
	_launch_trial(selected, current_role)

func _launch_bloodshield() -> void:
	_launch_trial(Catalog.bloodshield_tank(selected), "Tank")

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
		if _compact() and detail_open:
			focus_list()
		else:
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
			focus_list()
