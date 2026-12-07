extends Control

const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const Kits := preload("res://scripts/characters/roster_kits.gd")
const ModelBounds := preload("res://scripts/characters/model_bounds.gd")
const Practice := preload("res://scenes/characters/heroes/RosterTrial.tscn")
const TITLE := "res://scenes/bootstrap/main.tscn"

@onready var heroes: ItemList = %Heroes
@onready var play: Button = %Play
@onready var preview: SubViewport = %Preview
@onready var model_pivot: Node3D = %ModelPivot

var current_group: Array
var current_role := "Tank"
var selected: Dictionary

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	%Title.pressed.connect(_back)
	play.pressed.connect(_launch)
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
		tab.button_pressed = role == "Tank"
	var camera: Camera3D = %PreviewCamera
	camera.position = Vector3(1.4, 0.9, 5.4)
	camera.look_at(Vector3.ZERO)
	_show_group("Tank")
	heroes.grab_focus()

func _show_group(role: String) -> void:
	current_role = role
	current_group = Catalog.GROUPS[role]
	heroes.clear()
	for entry in current_group:
		heroes.add_item(entry.name)
		if entry.has("trial") or Kits.KITS.has(entry.id):
			heroes.set_item_custom_fg_color(heroes.item_count - 1, Color("ddbbf9"))
	heroes.select(0)
	_show_hero(0)

func _show_hero(index: int) -> void:
	selected = current_group[index]
	%HeroName.text = selected.name
	%HeroTitle.text = selected.title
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
	if %ModelPreview.visible:
		model_pivot.rotate_y(delta * 0.32)

func _launch() -> void:
	var path := Catalog.trial_path(selected)
	if not path.is_empty():
		get_tree().change_scene_to_file(path)
	elif Kits.KITS.has(selected.id):
		var drill := Practice.instantiate()
		drill.configure(selected, Kits.KITS[selected.id], Catalog.model_path(selected), current_role)
		get_tree().change_scene_to_node(drill)

func _back() -> void:
	get_tree().change_scene_to_file(TITLE)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()
