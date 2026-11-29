extends Control
const AUTO_TOUR_SCRIPT = preload("res://scripts/systems/practice_auto_run.gd")
const SAFE_LAYOUT = preload("res://scripts/ui/mobile_safe_layout.gd")
const INPUT_PREFERENCES = preload("res://scripts/systems/mobile_input_preferences.gd")
## Input-only phone/tablet HUD for the temporary mechanics lab.
## This is NOT the approved final AETHERFALL HUD/artwork.

var player = null
var _move_finger := -1
var _look_finger := -1
var _move_origin := Vector2.ZERO
var _buttons: Array[Button] = []
var _stats: Label
var _heading: Label
var _instructions: Label
var _status_hint: Label
var _move_hint: Label
var _reticle: Label
var _safe_ui_rect := Rect2()
var _layout_ready := false
var _auto_button: Button
var _auto_runner = null
var _input_preferences = null


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _input_preferences = INPUT_PREFERENCES.new()
    _input_preferences.load_settings()
    if is_instance_valid(player):
        player.set_look_preferences(
            _input_preferences.look_sensitivity, _input_preferences.invert_vertical
        )
    _build_interface()
    _auto_runner = AUTO_TOUR_SCRIPT.new()
    _auto_runner.name = "AutoPracticeTour"
    _auto_runner.bind_player(player)
    add_child(_auto_runner)
    _layout_ready = true
    get_viewport().size_changed.connect(_refresh_layout)
    _refresh_layout()


func bind_player(value: Node) -> void:
    player = value
    if is_instance_valid(_input_preferences):
        player.set_look_preferences(
            _input_preferences.look_sensitivity, _input_preferences.invert_vertical
        )


func update_control_preferences(
    sensitivity: float, invert: bool, joystick_radius: float, persist: bool = true
) -> Error:
    # Technical adapter only. User-facing customization UI needs separate
    # approved AETHERFALL UI design and real-device accessibility review.
    if not is_instance_valid(_input_preferences):
        return ERR_UNAVAILABLE
    _input_preferences.set_values(sensitivity, invert, joystick_radius)
    if is_instance_valid(player):
        player.set_look_preferences(
            _input_preferences.look_sensitivity, _input_preferences.invert_vertical
        )
    if persist:
        return _input_preferences.save_settings()
    return OK


func _build_interface() -> void:
    _heading = _label("AETHERFALL  /  UNBOUND REACH  /  MECHANICS TEST", 21)
    _heading.offset_left = 24
    _heading.offset_top = 16
    _heading.anchor_right = 1.0
    _heading.offset_right = -300
    _heading.clip_text = true
    _heading.offset_bottom = 52

    _instructions = _label("Move: WASD / left stick / left touch    Aim: mouse / right stick / right touch", 15)
    _instructions.offset_left = 24
    _instructions.offset_top = 54
    _instructions.anchor_right = 1.0
    _instructions.offset_right = -300
    _instructions.clip_text = true
    _instructions.offset_bottom = 86

    _stats = _label("SHOTS 0    HITS 0    DASH READY", 20)
    _stats.offset_left = 24
    _stats.offset_top = 94
    _stats.offset_right = 600
    _stats.offset_bottom = 130

    _status_hint = _label("GREYBOX ONLY  |  NOT A FINISHED MAP OR HERO", 15)
    _status_hint.anchor_top = 1.0
    _status_hint.anchor_bottom = 1.0
    _status_hint.offset_left = 22
    _status_hint.offset_right = 560
    _status_hint.offset_top = -46
    _status_hint.offset_bottom = -16

    _move_hint = _label("MOVE", 26)
    _move_hint.anchor_top = 1.0
    _move_hint.anchor_bottom = 1.0
    _move_hint.offset_left = 60
    _move_hint.offset_right = 225
    _move_hint.offset_top = -175
    _move_hint.offset_bottom = -135

    _reticle = _label("+", 38)
    _reticle.anchor_left = 0.5
    _reticle.anchor_top = 0.5
    _reticle.anchor_right = 0.5
    _reticle.anchor_bottom = 0.5
    _reticle.offset_left = -11
    _reticle.offset_top = -32
    _reticle.offset_right = 24
    _reticle.offset_bottom = 22

    _action_button("FIRE", "fire", -130, -127, -19, -22)
    _action_button("JUMP", "jump", -238, -118, -139, -25)
    _action_button("DASH", "dash", -346, -118, -249, -25)
    _action_button("AIM", "aim", -132, -230, -20, -140)

    var back := Button.new()
    back.text = "BACK"
    back.focus_mode = Control.FOCUS_NONE
    back.anchor_left = 1.0
    back.anchor_right = 1.0
    back.offset_left = -139
    back.offset_right = -20
    back.offset_top = 15
    back.offset_bottom = 65
    back.pressed.connect(_return_to_bootstrap)
    add_child(back)
    _buttons.append(back)

    _auto_button = Button.new()
    _auto_button.text = "AUTO: OFF"
    _auto_button.focus_mode = Control.FOCUS_NONE
    _auto_button.anchor_left = 1.0
    _auto_button.anchor_right = 1.0
    _auto_button.offset_left = -275
    _auto_button.offset_right = -150
    _auto_button.offset_top = 15
    _auto_button.offset_bottom = 65
    _auto_button.pressed.connect(_toggle_auto)
    add_child(_auto_button)
    _buttons.append(_auto_button)


func _refresh_layout() -> void:
    # Godot may dispatch RESIZED during _ready before all children exist.
    if not _layout_ready or _buttons.size() < 6:
        return
    var canvas := get_viewport_rect().size
    _safe_ui_rect = SAFE_LAYOUT.arrange(self, canvas, SAFE_LAYOUT.device_safe_rect(canvas))


func _apply_safe_layout_for_test(canvas: Vector2, safe: Rect2) -> void:
    # Isolated native-test entrypoint. Production uses physical OS safe area.
    _safe_ui_rect = SAFE_LAYOUT.arrange(self, canvas, safe)


func _label(value: String, font_size: int) -> Label:
    var result := Label.new()
    result.text = value
    result.add_theme_font_size_override("font_size", font_size)
    result.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(result)
    return result


func _action_button(title: String, action: String, left: float, top: float, right: float, bottom: float) -> void:
    var button := Button.new()
    button.text = title
    button.focus_mode = Control.FOCUS_NONE
    button.anchor_left = 1.0
    button.anchor_top = 1.0
    button.anchor_right = 1.0
    button.anchor_bottom = 1.0
    button.offset_left = left
    button.offset_top = top
    button.offset_right = right
    button.offset_bottom = bottom
    button.button_down.connect(func(): _set_button(action, true))
    button.button_up.connect(func(): _set_button(action, false))
    add_child(button)
    _buttons.append(button)


func _set_button(action: String, is_down: bool) -> void:
    if is_down and is_instance_valid(_auto_runner) and _auto_runner.enabled:
        set_auto_enabled(false)
    if is_instance_valid(player):
        player.set_touch_action(action, is_down)


func _toggle_auto() -> void:
    set_auto_enabled(not _auto_runner.enabled)


func set_auto_enabled(value: bool) -> void:
    if not is_instance_valid(player) or not is_instance_valid(_auto_runner):
        return
    # The tour must never fight a held touchscreen control.
    _move_finger = -1
    _look_finger = -1
    player.set_touch_move(Vector2.ZERO)
    _auto_runner.set_enabled(value)
    _auto_button.text = "AUTO: ON" if value else "AUTO: OFF"


func _input(event: InputEvent) -> void:
    if not is_instance_valid(player):
        return
    if event is InputEventScreenTouch:
        # Android can cancel a finger without a matching normal release,
        # e.g. a system gesture or an interrupted multi-touch sequence.
        if event.canceled:
            _release_touch_finger(event.index)
            return
        if event.pressed:
            # Any manual touch except the AUTO toggle immediately takes control.
            if is_instance_valid(_auto_runner) and _auto_runner.enabled:
                if not _auto_button.get_global_rect().has_point(event.position):
                    set_auto_enabled(false)
            if _over_button(event.position):
                return
            # A notch, gesture bar or non-interactive inset cannot start input.
            if not _safe_ui_rect.has_point(event.position):
                return
            var split_x := _safe_ui_rect.position.x + _safe_ui_rect.size.x * 0.44
            var move_min_y := _safe_ui_rect.position.y + _safe_ui_rect.size.y * 0.33
            if event.position.x < split_x and event.position.y > move_min_y and _move_finger == -1:
                _move_finger = event.index
                _move_origin = event.position
                _move_update(event.position)
            elif event.position.x >= split_x and _look_finger == -1:
                _look_finger = event.index
        else:
            _release_touch_finger(event.index)

    elif event is InputEventScreenDrag:
        if event.index == _move_finger:
            _move_update(event.position)
        elif event.index == _look_finger:
            # Preserve the existing touch scaling while the shared player
            # camera applies the persisted sensitivity / invert-Y profile.
            player.apply_look(event.relative * 1.35)


func _release_touch_finger(index: int) -> void:
    if index == _move_finger:
        _move_finger = -1
        if is_instance_valid(player):
            player.set_touch_move(Vector2.ZERO)
    if index == _look_finger:
        _look_finger = -1


func _notification(what: int) -> void:
    if what in [
        NOTIFICATION_APPLICATION_PAUSED,
        NOTIFICATION_APPLICATION_FOCUS_OUT,
        NOTIFICATION_WM_WINDOW_FOCUS_OUT
    ]:
        release_input_state()
    elif what in [
        NOTIFICATION_APPLICATION_FOCUS_IN,
        NOTIFICATION_WM_WINDOW_FOCUS_IN,
        NOTIFICATION_RESIZED
    ]:
        if _layout_ready:
            _refresh_layout()


func release_input_state() -> void:
    # Reset the input adapter even if Android does not send touch-up events.
    _move_finger = -1
    _look_finger = -1
    if is_instance_valid(_auto_runner):
        _auto_runner.set_enabled(false)
    if is_instance_valid(_auto_button):
        _auto_button.text = "AUTO: OFF"
    if is_instance_valid(player):
        player.set_touch_move(Vector2.ZERO)
        for action in ["fire", "jump", "dash", "aim"]:
            player.set_touch_action(action, false)


func _over_button(point: Vector2) -> bool:
    for button in _buttons:
        if button.get_global_rect().has_point(point):
            return true
    return false


func _move_update(position: Vector2) -> void:
    var radius := 90.0
    if is_instance_valid(_input_preferences):
        radius = _input_preferences.move_radius
    var axis := ((position - _move_origin) / radius).limit_length(1.0)
    player.set_touch_move(axis)


func _process(_delta: float) -> void:
    if not is_instance_valid(player):
        return
    var dash_label := "READY"
    if player.dash_cooldown > 0.0:
        dash_label = "%.1fs" % player.dash_cooldown
    var auto_status := ""
    if is_instance_valid(_auto_runner) and _auto_runner.enabled:
        auto_status = "    AUTO " + _auto_runner.current_phase()
    _stats.text = "SHOTS %d    HITS %d    DASH %s%s" % [player.shots_fired, player.targets_hit, dash_label, auto_status]


func _return_to_bootstrap() -> void:
    release_input_state()
    get_tree().change_scene_to_file("res://scenes/bootstrap/main.tscn")


func _exit_tree() -> void:
    release_input_state()
