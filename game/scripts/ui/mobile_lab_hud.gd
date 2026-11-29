extends Control
const AUTO_TOUR_SCRIPT = preload("res://scripts/systems/practice_auto_run.gd")
## Input-only phone/tablet HUD for the temporary mechanics lab.
## This is NOT the approved final AETHERFALL HUD/artwork.

var player = null
var _move_finger := -1
var _look_finger := -1
var _move_origin := Vector2.ZERO
var _buttons: Array[Button] = []
var _stats: Label
var _auto_button: Button
var _auto_runner = null


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _build_interface()
    _auto_runner = AUTO_TOUR_SCRIPT.new()
    _auto_runner.name = "AutoPracticeTour"
    _auto_runner.bind_player(player)
    add_child(_auto_runner)


func bind_player(value: Node) -> void:
    player = value


func _build_interface() -> void:
    var heading := _label("AETHERFALL  /  UNBOUND REACH  /  MECHANICS TEST", 21)
    heading.offset_left = 24
    heading.offset_top = 16
    heading.anchor_right = 1.0
    heading.offset_right = -300
    heading.clip_text = true
    heading.offset_bottom = 52

    var instructions := _label("Move: WASD / left stick / left touch    Aim: mouse / right stick / right touch", 15)
    instructions.offset_left = 24
    instructions.offset_top = 54
    instructions.anchor_right = 1.0
    instructions.offset_right = -300
    instructions.clip_text = true
    instructions.offset_bottom = 86

    _stats = _label("SHOTS 0    HITS 0    DASH READY", 20)
    _stats.offset_left = 24
    _stats.offset_top = 94
    _stats.offset_right = 600
    _stats.offset_bottom = 130

    var status := _label("GREYBOX ONLY  |  NOT A FINISHED MAP OR HERO", 15)
    status.anchor_top = 1.0
    status.anchor_bottom = 1.0
    status.offset_left = 22
    status.offset_right = 560
    status.offset_top = -46
    status.offset_bottom = -16

    var move_hint := _label("MOVE", 26)
    move_hint.anchor_top = 1.0
    move_hint.anchor_bottom = 1.0
    move_hint.offset_left = 60
    move_hint.offset_right = 225
    move_hint.offset_top = -175
    move_hint.offset_bottom = -135

    var reticle := _label("+", 38)
    reticle.anchor_left = 0.5
    reticle.anchor_top = 0.5
    reticle.anchor_right = 0.5
    reticle.anchor_bottom = 0.5
    reticle.offset_left = -11
    reticle.offset_top = -32
    reticle.offset_right = 24
    reticle.offset_bottom = 22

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
            var viewport_size := get_viewport_rect().size
            if event.position.x < viewport_size.x * 0.44 and event.position.y > viewport_size.y * 0.33 and _move_finger == -1:
                _move_finger = event.index
                _move_origin = event.position
                _move_update(event.position)
            elif event.position.x >= viewport_size.x * 0.44 and _look_finger == -1:
                _look_finger = event.index
        else:
            _release_touch_finger(event.index)

    elif event is InputEventScreenDrag:
        if event.index == _move_finger:
            _move_update(event.position)
        elif event.index == _look_finger:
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
    var axis := ((position - _move_origin) / 90.0).limit_length(1.0)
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
