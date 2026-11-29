extends SceneTree
## Native Godot automated gameplay-tour smoke (not physical controller or mobile proof).
func _initialize() -> void:
    call_deferred("_run")


func _run() -> void:
    var packed: PackedScene = load("res://scenes/levels/arenas/unbound_reach_mechanics_lab.tscn")
    if packed == null:
        _fail("Cannot load practice lab")
        return

    var lab := packed.instantiate()
    root.add_child(lab)
    current_scene = lab
    await process_frame
    await physics_frame

    var pilot = lab.get_node_or_null("TrainingPlayer")
    var hud = lab.get_node_or_null("MobileControls/TouchHUD")
    if pilot == null or hud == null:
        _fail("Missing scene player or HUD")
        return
    var tour = hud.get_node_or_null("AutoPracticeTour")
    if tour == null:
        _fail("AUTO tour component not attached to HUD")
        return

    if tour.enabled or tour.current_phase() != "OFF" or hud._auto_button.text != "AUTO: OFF":
        _fail("AUTO unexpectedly active on first scene launch")
        return

    hud.set_auto_enabled(true)
    if not tour.enabled or hud._auto_button.text != "AUTO: ON":
        _fail("AUTO button did not switch ON")
        return

    var start: Vector3 = pilot.global_position
    var did_dash := false
    var did_jump := false
    var phase_seen: Dictionary = {}
    for tick in range(480):
        await physics_frame
        phase_seen[tour.current_phase()] = true
        if pilot.dash_cooldown > 0.1:
            did_dash = true
        if pilot.velocity.y > 2.0:
            did_jump = true

    if pilot.shots_fired < 5 or pilot.targets_hit < 1:
        _fail("AUTO cycle did not use real fire/hit logic")
        return
    if not did_dash or not did_jump:
        _fail("AUTO never executed real dash and jump")
        return
    if tour.cycles_completed < 1 or phase_seen.size() != 5:
        _fail("AUTO did not cycle all five implemented mechanics")
        return

    hud.set_auto_enabled(false)
    await physics_frame
    if tour.enabled or hud._auto_button.text != "AUTO: OFF":
        _fail("AUTO did not switch OFF")
        return
    if pilot.touch_move.length() > 0.001:
        _fail("AUTO left movement active when switched OFF")
        return
    for key in ["fire", "aim", "jump", "dash"]:
        if pilot.touch_actions.get(key, false):
            _fail("AUTO left action " + key + " pressed after OFF")
            return

    # Manual input must override the tour immediately rather than fighting it.
    hud.set_auto_enabled(true)
    hud._set_button("fire", true)
    if tour.enabled or not pilot.touch_actions.get("fire", false):
        _fail("Manual fire did not cancel AUTO and take over")
        return
    hud._set_button("fire", false)

    hud.set_auto_enabled(true)
    var press := InputEventScreenTouch.new()
    press.index = 0
    press.position = Vector2(140, 530)
    press.pressed = true
    Input.parse_input_event(press)
    for i in range(4):
        await process_frame
    if tour.enabled:
        _fail("Manual touchscreen press did not cancel AUTO")
        return

    var release := InputEventScreenTouch.new()
    release.index = 0
    release.position = Vector2(140, 530)
    release.pressed = false
    Input.parse_input_event(release)
    for i in range(4):
        await process_frame
    if pilot.touch_move.length() > 0.001 or hud._move_finger != -1:
        _fail("Manual touchscreen release left movement captured")
        return

    print("PASS: native Godot five-phase AUTO, fire/hit, dash, jump, OFF cleanup, manual takeover")
    print("NOT_TESTED: real touch hardware, gamepad, Android APK, tablet and real-device visuals")
    quit(0)


func _fail(reason: String) -> void:
    printerr("FAIL: " + reason)
    quit(1)
