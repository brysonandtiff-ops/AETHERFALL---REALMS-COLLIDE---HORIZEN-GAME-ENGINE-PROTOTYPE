extends SceneTree
## Device input lifecycle regression. These are injected events, not real finger or APK evidence.

func _initialize() -> void:
    call_deferred("_test")


func _touch(finger: int, at: Vector2, down: bool, canceled := false) -> void:
    var event := InputEventScreenTouch.new()
    event.index = finger
    event.position = at
    event.pressed = down
    event.canceled = canceled
    Input.parse_input_event(event)


func _drag(finger: int, at: Vector2, shift: Vector2) -> void:
    var event := InputEventScreenDrag.new()
    event.index = finger
    event.position = at
    event.relative = shift
    Input.parse_input_event(event)


func _frames() -> void:
    for i in range(4):
        await process_frame


func _has_stuck_input(pilot: Node, hud: Node) -> bool:
    if hud._move_finger != -1 or hud._look_finger != -1 or pilot.touch_move.length() > 0.01:
        return true
    if hud._auto_runner.enabled or hud._auto_button.text != "AUTO: OFF":
        return true
    for action in ["fire", "jump", "dash", "aim"]:
        if pilot.touch_actions.get(action, false):
            return true
    return false


func _test() -> void:
    root.size = Vector2i(1280, 720)
    var resource: PackedScene = load("res://scenes/levels/arenas/unbound_reach_mechanics_lab.tscn")
    if resource == null:
        _fail("missing practice scene")
        return
    var lab := resource.instantiate()
    root.add_child(lab)
    current_scene = lab
    await process_frame
    await physics_frame

    var pilot = lab.get_node_or_null("TrainingPlayer")
    var hud = lab.get_node_or_null("MobileControls/TouchHUD")
    if pilot == null or hud == null:
        _fail("practice player/HUD missing")
        return

    # Real Godot InputEventScreenTouch and drag dispatch; synthetic locations.
    _touch(0, Vector2(140, 530), true)
    _drag(0, Vector2(140, 440), Vector2(0, -90))
    _touch(1, Vector2(790, 400), true)
    _drag(1, Vector2(840, 375), Vector2(50, -25))
    await _frames()
    if pilot.touch_move.y > -0.8 or hud._move_finger != 0 or hud._look_finger != 1:
        _fail("two-finger movement/look events did not reach the HUD")
        return
    hud._set_button("fire", true)
    hud._set_button("aim", true)
    if not pilot.touch_actions.get("fire", false) or not pilot.touch_actions.get("aim", false):
        _fail("concurrent fire/aim was not active")
        return

    hud.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    await _frames()
    if _has_stuck_input(pilot, hud):
        _fail("focus loss left movement, shooting, aim or finger active")
        return
    hud.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
    await _frames()
    if _has_stuck_input(pilot, hud):
        _fail("focus return restarted previous input")
        return

    # Android touch cancellation is not guaranteed to include a normal release.
    _touch(3, Vector2(130, 520), true)
    _drag(3, Vector2(130, 430), Vector2(0, -90))
    await _frames()
    if hud._move_finger != 3 or pilot.touch_move.y > -0.8:
        _fail("move finger failed to re-acquire")
        return
    _touch(3, Vector2(130, 430), true, true)
    await _frames()
    if hud._move_finger != -1 or pilot.touch_move.length() > 0.01:
        _fail("canceled touch failed to release movement")
        return

    _touch(4, Vector2(840, 375), true)
    await _frames()
    if hud._look_finger != 4:
        _fail("look finger failed to acquire")
        return
    _touch(4, Vector2(840, 375), true, true)
    await _frames()
    if hud._look_finger != -1:
        _fail("canceled look touch remained captured")
        return

    hud.set_auto_enabled(true)
    await physics_frame
    if not hud._auto_runner.enabled:
        _fail("AUTO could not be enabled before pause")
        return
    hud.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
    await _frames()
    if _has_stuck_input(pilot, hud):
        _fail("OS pause left AUTO or held controls running")
        return

    hud._set_button("fire", true)
    hud.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
    if _has_stuck_input(pilot, hud):
        _fail("window defocus did not clear fire")
        return

    # Resuming requires fresh manual input; no auto-restart or stuck movement.
    hud.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
    hud._set_button("fire", true)
    await physics_frame
    if not pilot.touch_actions.get("fire", false):
        _fail("resumed manual fire did not respond")
        return
    hud._set_button("fire", false)
    await physics_frame
    if _has_stuck_input(pilot, hud):
        _fail("resumed input stayed active after release")
        return

    print("PASS: Godot two-finger focus out, cancel, pause, AUTO release and manual resume")
    print("NOT_TESTED: physical touch, OS background lifecycle, installed APK and device visuals")
    quit(0)


func _fail(reason: String) -> void:
    printerr("FAIL: " + reason)
    quit(1)
