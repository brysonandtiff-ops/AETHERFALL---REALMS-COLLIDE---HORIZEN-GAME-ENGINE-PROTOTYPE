extends Control
## Single entry point for the unified, pre-alpha practice build.
const RANGE_SCENE := "res://scenes/levels/realms/unbound_reach/unbound_reach.tscn"
@onready var enter_button: Button = $Center/Column/EnterRange
@onready var auto_start_button: Button = $Center/Column/AutoTour

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	enter_button.pressed.connect(_enter_range)
	auto_start_button.pressed.connect(_enter_auto_tour)
	enter_button.grab_focus()

func _enter_range() -> void:
	# Keep the reviewed hero hub and all drills in one scene.
	get_tree().change_scene_to_file(RANGE_SCENE)

func _enter_auto_tour() -> void:
	# One-time runtime flag: auto mode never silently persists after a relaunch.
	get_tree().set_meta("af_auto_tour_on_launch",true)
	_enter_range()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		_enter_range()
