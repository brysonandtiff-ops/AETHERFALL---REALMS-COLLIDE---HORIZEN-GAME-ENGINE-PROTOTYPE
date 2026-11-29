extends RefCounted
## Technical-only positioning of the existing Practice Lab HUD controls.
## Uses the OS physical safe area (camera cutouts/system insets) but sizes UI
## in the Godot logical canvas. No character/art/styling changes.

static func device_safe_rect(canvas_size: Vector2) -> Rect2:
    var canvas := Rect2(Vector2.ZERO, canvas_size)
    if not OS.has_feature("mobile"):
        return canvas
    var screen := DisplayServer.screen_get_size()
    var safe := DisplayServer.get_display_safe_area()
    if screen.x <= 0 or screen.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
        return canvas
    var scale := Vector2(canvas_size.x / float(screen.x), canvas_size.y / float(screen.y))
    var normalised := Rect2(
        Vector2(safe.position.x * scale.x, safe.position.y * scale.y),
        Vector2(safe.size.x * scale.x, safe.size.y * scale.y)
    ).intersection(canvas)
    if normalised.size.x < 420.0 or normalised.size.y < 250.0:
        return canvas
    return normalised


static func position_control(control: Control, area: Rect2) -> void:
    control.anchor_left = 0.0
    control.anchor_top = 0.0
    control.anchor_right = 0.0
    control.anchor_bottom = 0.0
    control.offset_left = area.position.x
    control.offset_top = area.position.y
    control.offset_right = area.end.x
    control.offset_bottom = area.end.y


static func arrange(hud, canvas_size: Vector2, proposed_safe: Rect2) -> Rect2:
    var canvas := Rect2(Vector2.ZERO, canvas_size)
    var safe := proposed_safe.intersection(canvas)
    if safe.size.x < 420.0 or safe.size.y < 250.0:
        safe = canvas

    var margin := clampf(safe.size.y * 0.027, 12.0, 22.0)
    var gap := clampf(safe.size.y * 0.016, 8.0, 15.0)
    var button_size := clampf(safe.size.y * 0.153, 64.0, 110.0)
    var aim_size := button_size * 0.86
    var top_button_height := clampf(safe.size.y * 0.074, 42.0, 56.0)
    var auto_width := clampf(safe.size.x * 0.12, 94.0, 132.0)
    var back_width := clampf(safe.size.x * 0.10, 82.0, 115.0)
    var right := safe.end.x - margin
    var bottom := safe.end.y - margin
    var left := safe.position.x + margin
    var top := safe.position.y + margin
    var available_heading := maxf(100.0, right - auto_width - back_width - gap * 3.0 - left)

    position_control(hud._heading, Rect2(left, top, available_heading, 32.0))
    position_control(hud._instructions, Rect2(left, top + 32.0, available_heading, 25.0))
    position_control(hud._stats, Rect2(left, top + 65.0, safe.size.x - margin * 2.0, 36.0))
    position_control(hud._buttons[4], Rect2(right - back_width, top, back_width, top_button_height))
    position_control(hud._auto_button, Rect2(right - back_width - gap - auto_width, top, auto_width, top_button_height))

    position_control(hud._buttons[0], Rect2(right - button_size, bottom - button_size, button_size, button_size))
    position_control(hud._buttons[1], Rect2(right - button_size * 2.0 - gap, bottom - button_size, button_size, button_size))
    position_control(hud._buttons[2], Rect2(right - button_size * 3.0 - gap * 2.0, bottom - button_size, button_size, button_size))
    position_control(hud._buttons[3], Rect2(right - aim_size, bottom - button_size - gap - aim_size, aim_size, aim_size))

    position_control(hud._move_hint, Rect2(left + 24.0, bottom - button_size - 52.0, minf(145.0, safe.size.x * 0.27), 34.0))
    position_control(hud._status_hint, Rect2(left, bottom - 28.0, safe.size.x * 0.56, 25.0))
    # The reticle follows the *camera* centre, not the notch-safe HUD centre.
    position_control(hud._reticle, Rect2(canvas_size.x * 0.5 - 12.0, canvas_size.y * 0.5 - 22.0, 34.0, 45.0))

    var compact := safe.size.x < 1000.0 or safe.size.y < 550.0
    hud._heading.add_theme_font_size_override("font_size", 17 if compact else 21)
    hud._instructions.add_theme_font_size_override("font_size", 12 if compact else 15)
    hud._stats.add_theme_font_size_override("font_size", 16 if compact else 20)
    hud._status_hint.add_theme_font_size_override("font_size", 12 if compact else 15)
    return safe
