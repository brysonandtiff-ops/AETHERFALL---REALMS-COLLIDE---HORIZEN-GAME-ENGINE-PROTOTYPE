extends SceneTree
## Native Godot layout check for injected logical cutouts; NOT phone UI proof.

func _initialize() -> void:
    call_deferred("_test")


func _fail(message: String) -> void:
    printerr("FAIL: " + message)
    quit(1)


func _dispatch_touch(finger: int, point: Vector2, pressed: bool) -> void:
    var event := InputEventScreenTouch.new()
    event.index = finger
    # Input.parse_input_event takes screen-space coordinates, while our
    # assertions use the logical Control canvas after viewport stretching.
    # Godot's headless visible_rect remains the project design resolution.
    var ratio := Vector2(root.size) / root.get_visible_rect().size
    event.position = point * ratio
    event.pressed = pressed
    Input.parse_input_event(event)


func _dispatch_drag(finger: int, point: Vector2, relative: Vector2) -> void:
    var event := InputEventScreenDrag.new()
    event.index = finger
    var ratio := Vector2(root.size) / root.get_visible_rect().size
    event.position = point * ratio
    event.relative = relative * ratio
    Input.parse_input_event(event)


func _settle() -> void:
    for i in range(4):
        await process_frame


func _test() -> void:
    var packed: PackedScene = load("res://scenes/levels/arenas/unbound_reach_mechanics_lab.tscn")
    if packed == null:
        _fail("Practice scene missing")
        return
    root.size = Vector2i(1280, 720)
    var scene := packed.instantiate()
    root.add_child(scene)
    current_scene = scene
    await process_frame

    var hud = scene.get_node_or_null("MobileControls/TouchHUD")
    var pilot = scene.get_node_or_null("TrainingPlayer")
    if hud == null or pilot == null or hud._buttons.size() != 6:
        _fail("Existing touch UI missing")
        return

    var sizes := [
        Vector2(1280, 720),   # 16:9 mobile reference
        Vector2(960, 540),    # compact landscape phone
        Vector2(800, 480),    # compact landscape with gestures
        Vector2(1600, 1000),  # landscape tablet 16:10
        Vector2(1920, 1080)   # large tablet
    ]
    var checked := 0

    for size in sizes:
        root.size = Vector2i(size)
        await _settle()
        var inset := Vector2(40.0 if size.x > 1000.0 else 24.0, 22.0)
        var safe := Rect2(inset, size - inset * 2.0)
        hud._apply_safe_layout_for_test(size, safe)

        if not hud._safe_ui_rect.is_equal_approx(safe):
            _fail("Safe bounds not retained for %s" % size)
            return

        for a in range(hud._buttons.size()):
            var button: Button = hud._buttons[a]
            var rect: Rect2 = button.get_global_rect()
            if not safe.encloses(rect):
                _fail("Button outside safe bounds on %s: %s %s" % [size, button.text, rect])
                return
            if rect.size.x < 54.0 or rect.size.y < 54.0 and a < 4:
                _fail("Touch target too small: %s" % button.text)
                return
            for b in range(a + 1, hud._buttons.size()):
                if rect.intersects(hud._buttons[b].get_global_rect()):
                    _fail("Buttons overlap on %s: %s and %s" % [size, button.text, hud._buttons[b].text])
                    return
        checked += 1

    var size := Vector2(960, 540)
    root.size = Vector2i(size)
    await _settle()
    var safe := Rect2(Vector2(44.0, 26.0), Vector2(872.0, 488.0))
    hud._apply_safe_layout_for_test(size, safe)
    _dispatch_touch(0, Vector2(10, 360), true)
    await _settle()
    if hud._move_finger != -1 or pilot.touch_move.length() > 0.01:
        _fail("Touch inside unsafe inset was accepted")
        return

    var move := Vector2(safe.position.x + 120.0, safe.end.y - 115.0)
    var look := Vector2(safe.end.x - 150.0, safe.position.y + safe.size.y * 0.40)
    _dispatch_touch(1, move, true)
    _dispatch_drag(1, move + Vector2(0, -90), Vector2(0, -90))
    _dispatch_touch(2, look, true)
    _dispatch_drag(2, look + Vector2(45, -20), Vector2(45, -20))
    await _settle()
    if hud._move_finger != 1 or hud._look_finger != 2 or pilot.touch_move.y > -0.8:
        _fail("Safe area two-finger move/look input failed")
        return

    _dispatch_touch(1, move + Vector2(0, -90), false)
    _dispatch_touch(2, look + Vector2(45, -20), false)
    await _settle()
    if hud._move_finger != -1 or hud._look_finger != -1 or pilot.touch_move.length() > 0.01:
        _fail("Safe area fingers not released")
        return

    var fire: Button = hud._buttons[0]
    var fire_center := fire.get_global_rect().get_center()
    _dispatch_touch(3, fire_center, true)
    await _settle()
    if not pilot.touch_actions.get("fire", false):
        _fail("Safe area FIRE button did not register")
        return
    _dispatch_touch(3, fire_center, false)
    await _settle()
    if pilot.touch_actions.get("fire", false):
        _fail("Safe area FIRE button stayed active")
        return

    hud.release_input_state()
    print("PASS: Godot safe HUD geometry in %d phone/tablet layouts + inset multitouch/fire" % checked)
    print("NOT_TESTED: actual Android notch, device finger input, orientation, APK or tablet hardware")
    quit(0)
