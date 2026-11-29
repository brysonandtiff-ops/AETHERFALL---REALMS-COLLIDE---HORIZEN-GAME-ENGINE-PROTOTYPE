extends Node
## AF-MOBILE-AUTO-001 — opt-in test-pilot input tour for the greybox range.
## Executes existing movement/aim/fire/jump/dash code, not a prerecorded
## animation or a substitute for actual phone/tablet acceptance.

const PHASE_NAMES: PackedStringArray = PackedStringArray([
    "TARGET FIRE", "MOVE + FIRE", "DASH", "JUMP + AIM", "LOOK + FIRE"
])
const PHASE_DURATIONS: PackedFloat32Array = PackedFloat32Array([
    1.2, 1.3, 1.1, 1.2, 1.4
])

var player = null
var enabled := false
var phase_index := 0
var phase_elapsed := 0.0
var cycles_completed := 0


func bind_player(value: Node) -> void:
    player = value


func set_enabled(value: bool) -> void:
    if not is_instance_valid(player):
        enabled = false
        return
    if value == enabled:
        return
    enabled = value
    _clear_commands()
    if enabled:
        phase_index = 0
        phase_elapsed = 0.0
        _reset_pilot_for_cycle()


func current_phase() -> String:
    if not enabled:
        return "OFF"
    return PHASE_NAMES[phase_index]


func _physics_process(delta: float) -> void:
    if not enabled:
        return
    if not is_instance_valid(player):
        enabled = false
        return

    phase_elapsed += delta
    if phase_elapsed >= PHASE_DURATIONS[phase_index]:
        phase_elapsed = 0.0
        phase_index += 1
        if phase_index >= PHASE_NAMES.size():
            cycles_completed += 1
            phase_index = 0
            _reset_pilot_for_cycle()

    _clear_commands()
    match phase_index:
        0:
            player.set_touch_action("fire", true)
        1:
            player.set_touch_move(Vector2(0.0, -0.8))
            player.set_touch_action("fire", true)
        2:
            player.set_touch_move(Vector2(0.9, 0.0))
            player.set_touch_action("dash", phase_elapsed < 0.20)
        3:
            player.set_touch_move(Vector2(-0.15, -0.4))
            player.set_touch_action("jump", phase_elapsed < 0.20)
            player.set_touch_action("aim", true)
        4:
            player.apply_look(Vector2(-110.0 * delta, 0.0))
            player.set_touch_action("fire", true)


func _reset_pilot_for_cycle() -> void:
    _clear_commands()
    # Resetting the *temporary test pilot* makes an infinite guided tour safe.
    # No character data, checkpoint, persistent state or locked art is modified.
    player.velocity = Vector3.ZERO
    player.global_position = Vector3(0.0, 1.2, 7.0)
    player.rotation.y = 0.0


func _clear_commands() -> void:
    if not is_instance_valid(player):
        return
    player.set_touch_move(Vector2.ZERO)
    for action in ["fire", "aim", "jump", "dash"]:
        player.set_touch_action(action, false)


func _exit_tree() -> void:
    _clear_commands()
