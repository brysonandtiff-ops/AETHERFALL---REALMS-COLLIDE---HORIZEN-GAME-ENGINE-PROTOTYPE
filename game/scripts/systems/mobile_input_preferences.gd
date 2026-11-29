extends RefCounted
## AF-MOBILE-INPUT-001 — editable numeric control profile with persistent storage.
## No new visual interface is introduced: final UI remains owner-review gated.

const DEFAULT_PATH := "user://aetherfall_practice_controls.cfg"
const SCHEMA_VERSION := 1
const MIN_SENSITIVITY := 0.50
const MAX_SENSITIVITY := 2.50
const MIN_MOVE_RADIUS := 65.0
const MAX_MOVE_RADIUS := 140.0

var look_sensitivity := 1.0
var invert_vertical := false
var move_radius := 90.0
var storage_path: String = DEFAULT_PATH


func _init(path: String = DEFAULT_PATH) -> void:
    # Tests must never write into the owner's real preferences file.
    # Caller-supplied paths are restricted to Godot's user:// sandbox.
    if path.begins_with("user://") and not path.contains("..") and not path.contains("\\"):
        storage_path = path


func reset_defaults() -> void:
    look_sensitivity = 1.0
    invert_vertical = false
    move_radius = 90.0


func set_values(sensitivity: float, invert: bool, radius: float) -> void:
    look_sensitivity = _finite_range(sensitivity, 1.0, MIN_SENSITIVITY, MAX_SENSITIVITY)
    invert_vertical = invert
    move_radius = _finite_range(radius, 90.0, MIN_MOVE_RADIUS, MAX_MOVE_RADIUS)


func _finite_range(value: Variant, fallback: float, minimum: float, maximum: float) -> float:
    if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
        return fallback
    var number := float(value)
    if not is_finite(number):
        return fallback
    return clampf(number, minimum, maximum)


func load_settings() -> bool:
    reset_defaults()
    var config := ConfigFile.new()
    if config.load(storage_path) != OK:
        return false
    if config.get_value("practice_controls", "version", -1) != SCHEMA_VERSION:
        return false

    look_sensitivity = _finite_range(
        config.get_value("practice_controls", "look_sensitivity", null),
        1.0, MIN_SENSITIVITY, MAX_SENSITIVITY
    )
    var raw_invert: Variant = config.get_value("practice_controls", "invert_vertical", null)
    if typeof(raw_invert) == TYPE_BOOL:
        invert_vertical = raw_invert
    move_radius = _finite_range(
        config.get_value("practice_controls", "move_radius", null),
        90.0, MIN_MOVE_RADIUS, MAX_MOVE_RADIUS
    )
    return true


func save_settings() -> Error:
    var config := ConfigFile.new()
    config.set_value("practice_controls", "version", SCHEMA_VERSION)
    config.set_value("practice_controls", "look_sensitivity", look_sensitivity)
    config.set_value("practice_controls", "invert_vertical", invert_vertical)
    config.set_value("practice_controls", "move_radius", move_radius)
    return config.save(storage_path)
