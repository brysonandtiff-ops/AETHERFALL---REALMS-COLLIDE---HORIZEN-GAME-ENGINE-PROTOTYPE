extends SceneTree
## Native persistence and input-profile regression. Not physical finger/UI proof.

const PREFS = preload("res://scripts/systems/mobile_input_preferences.gd")


func _initialize() -> void:
    call_deferred("_test")


func _fail(reason: String) -> void:
    printerr("FAIL: " + reason)
    quit(1)


func _test() -> void:
    # Never read or modify the owner's real controls file during tests.
    var test_path := "user://af_controls_test_%d.cfg" % Time.get_ticks_usec()
    var pref = PREFS.new(test_path)
    var did_write := false
    pref.reset_defaults()
    if pref.look_sensitivity != 1.0 or pref.invert_vertical or pref.move_radius != 90.0:
        _fail("Defaults inconsistent")
        return

    pref.set_values(1.75, true, 120.0)
    if pref.save_settings() != OK:
        _fail("Could not save temporary test preferences")
        return
    did_write = true

    # A fresh instance must read persistent bytes, not a shared singleton.
    var reopened = PREFS.new(test_path)
    if not reopened.load_settings():
        _fail("Saved preferences could not be loaded")
        return
    if absf(reopened.look_sensitivity - 1.75) > 0.001:
        _fail("Sensitivity did not persist")
        return
    if not reopened.invert_vertical or absf(reopened.move_radius - 120.0) > 0.001:
        _fail("Y-inversion or virtual-joystick distance did not persist")
        return

    reopened.set_values(100.0, false, 1000.0)
    if reopened.look_sensitivity != 2.5 or reopened.move_radius != 140.0:
        _fail("Upper bounds were not enforced")
        return
    reopened.set_values(-100.0, true, -100.0)
    if reopened.look_sensitivity != 0.5 or reopened.move_radius != 65.0:
        _fail("Lower bounds were not enforced")
        return
    reopened.set_values(NAN, false, INF)
    if reopened.look_sensitivity != 1.0 or reopened.move_radius != 90.0:
        _fail("NaN and infinity were not rejected")
        return

    # Invalid file values are not interpreted as game-control commands.
    var bad := ConfigFile.new()
    bad.set_value("practice_controls", "version", 1)
    bad.set_value("practice_controls", "look_sensitivity", "high")
    bad.set_value("practice_controls", "invert_vertical", "yes")
    bad.set_value("practice_controls", "move_radius", -500.0)
    if bad.save(test_path) != OK:
        _fail("Could not create malformed values in temporary test file")
        return
    var sanitized = PREFS.new(test_path)
    if not sanitized.load_settings():
        _fail("Valid schema with invalid fields should fall back safely")
        return
    if sanitized.look_sensitivity != 1.0 or sanitized.invert_vertical:
        _fail("Invalid sensitivity or inverted-Y field was accepted")
        return
    if sanitized.move_radius != 65.0:
        _fail("Out-of-range joystick radius was not clamped")
        return

    var future := ConfigFile.new()
    future.set_value("practice_controls", "version", 99)
    future.set_value("practice_controls", "look_sensitivity", 2.3)
    if future.save(test_path) != OK:
        _fail("Could not create future-version temporary test file")
        return
    if sanitized.load_settings():
        _fail("Unknown future preference schema was accepted")
        return
    if sanitized.look_sensitivity != 1.0 or sanitized.move_radius != 90.0:
        _fail("Unknown schema did not return safe defaults")
        return

    var scene: PackedScene = load("res://scenes/levels/arenas/unbound_reach_mechanics_lab.tscn")
    if scene == null:
        _fail("Practice range not loadable")
        return
    var lab := scene.instantiate()
    root.add_child(lab)
    current_scene = lab
    await process_frame
    await physics_frame

    var pilot = lab.get_node_or_null("TrainingPlayer")
    var hud = lab.get_node_or_null("MobileControls/TouchHUD")
    if pilot == null or hud == null:
        _fail("No pilot or HUD")
        return

    if hud.update_control_preferences(2.0, true, 130.0, false) != OK:
        _fail("HUD could not apply in-memory control profile")
        return
    if absf(pilot.look_sensitivity - 2.0) > 0.001 or not pilot.invert_vertical:
        _fail("HUD did not propagate look profile to player")
        return

    var initial_yaw: float = pilot.rotation.y
    pilot.apply_look(Vector2(40.0, 30.0))
    if absf(pilot.rotation.y - (initial_yaw - 0.32)) > 0.002:
        _fail("Look sensitivity did not apply to camera")
        return
    var camera = pilot.get_node_or_null("PlayerCamera")
    if camera == null or camera.rotation.x < 0.20:
        _fail("Inverted Y did not change camera pitch")
        return

    hud._move_origin = Vector2(180, 500)
    hud._move_update(Vector2(180, 435))
    if absf(pilot.touch_move.y + 0.5) > 0.01:
        _fail("Saved joystick distance was not applied to touch movement")
        return
    hud.release_input_state()

    hud.update_control_preferences(1.0, false, 90.0, false)
    if absf(pilot.look_sensitivity - 1.0) > 0.001 or pilot.invert_vertical:
        _fail("Default profile could not be restored without writing")
        return

    # Cleanup only the unique test-created file, never the production path.
    if did_write:
        var absolute := ProjectSettings.globalize_path(test_path)
        if DirAccess.remove_absolute(absolute) != OK:
            _fail("Temporary test preferences could not be cleaned up")
            return
    print("PASS: Godot preferences file save/reload, version guard, bounds, look inversion, joystick radius")
    print("NOT_TESTED: physical touch settings UI, actual Android app restart, tablet hardware")
    quit(0)
