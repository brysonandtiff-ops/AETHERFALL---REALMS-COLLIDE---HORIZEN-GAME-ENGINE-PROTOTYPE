extends Control
## Single entry point for the unified, pre-alpha practice build.
const RANGE_SCENE := "res://scenes/levels/realms/unbound_reach/unbound_reach.tscn"
const THORNDELL_TRIAL := "res://scenes/characters/heroes/ThornDellTrial.tscn"
const LOCKJAW_TRIAL := "res://scenes/characters/heroes/LockjawTrial.tscn"
const KUMBRALO_TRIAL := "res://scenes/characters/heroes/KumbraloTrial.tscn"
const HERO_ROSTER := "res://scenes/ui/HeroRoster.tscn"
@onready var enter_button: Button = $Center/Column/EnterRange

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	enter_button.pressed.connect(_enter_range)
	$Center/Column/ThornDellTrial.pressed.connect(_enter_thorndell_trial)
	$Center/Column/LockjawTrial.pressed.connect(_enter_lockjaw_trial)
	$Center/Column/KumbraloTrial.pressed.connect(_enter_kumbralo_trial)
	$Center/Column/HeroRoster.pressed.connect(_open_roster)
	enter_button.grab_focus()

func _enter_range() -> void:
	# Keep the reviewed hero hub and all drills in one scene.
	get_tree().change_scene_to_file(RANGE_SCENE)

func _enter_thorndell_trial() -> void:
	get_tree().change_scene_to_file(THORNDELL_TRIAL)

func _enter_lockjaw_trial() -> void:
	get_tree().change_scene_to_file(LOCKJAW_TRIAL)

func _enter_kumbralo_trial() -> void:
	get_tree().change_scene_to_file(KUMBRALO_TRIAL)

func _open_roster() -> void:
	get_tree().change_scene_to_file(HERO_ROSTER)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		_enter_range()
