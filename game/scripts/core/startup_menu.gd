extends Control
## Single entry point for the unified, pre-alpha practice build.
const RANGE_SCENE := "res://scenes/levels/realms/unbound_reach/unbound_reach.tscn"
const STARFALL_SCENE := "res://scenes/levels/arenas/starfall_objective_match.tscn"
var scene_transition_pending := false
@onready var starfall_button: Button = $Center/Column/EnterStarfall
@onready var enter_button: Button = $Center/Column/EnterRange
@onready var auto_start_button: Button = $Center/Column/AutoTour

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	enter_button.pressed.connect(_enter_range)
	auto_start_button.pressed.connect(_enter_auto_tour)
	starfall_button.pressed.connect(_enter_starfall)
	enter_button.grab_focus()

func _enter_range() -> void:
	# Keep the reviewed hero hub and all drills in one scene.
	_enter_scene(RANGE_SCENE)

func _enter_starfall() -> void:
	if scene_transition_pending: return
	if get_tree().has_meta("af_auto_tour_on_launch"):
		get_tree().remove_meta("af_auto_tour_on_launch")
	_enter_scene(STARFALL_SCENE)

func _enter_scene(path: String) -> void:
	if scene_transition_pending: return
	scene_transition_pending = true
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		scene_transition_pending = false
		if get_tree().has_meta("af_auto_tour_on_launch"):
			get_tree().remove_meta("af_auto_tour_on_launch")
		push_error("AETHERFALL scene transition failed: %s" % error)

func _enter_auto_tour() -> void:
	if scene_transition_pending: return
	# One-time runtime flag: auto mode never silently persists after a relaunch.
	get_tree().set_meta("af_auto_tour_on_launch",true)
	_enter_range()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		_enter_range()
