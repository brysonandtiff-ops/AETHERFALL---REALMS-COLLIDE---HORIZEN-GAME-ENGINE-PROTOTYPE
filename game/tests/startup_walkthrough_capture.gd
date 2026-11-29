extends SceneTree
## Continuous genuine Godot viewport recording: boot -> enter -> drill -> return.
## Button signals and player touch API are scripted, not a human/device session.

const BOOT_SCENE := "res://scenes/bootstrap/main.tscn"
const LAB_SCENE := "res://scenes/levels/arenas/unbound_reach_mechanics_lab.tscn"
const TOTAL_FRAMES := 240

func _initialize() -> void:
    call_deferred("_run")

func _fail(why: String) -> void:
    push_error("STARTUP_DEMO_FAIL: " + why)
    quit(1)

func _press_button(node: Node, label: String) -> bool:
    if node == null:
        return false
    if node is Button and (node as Button).text == label:
        (node as Button).pressed.emit()
        return true
    for child in node.get_children():
        if _press_button(child, label):
            return true
    return false

func _run() -> void:
    var output := OS.get_environment("AF_STARTUP_CAPTURE_DIR")
    if output.is_empty() or not DirAccess.dir_exists_absolute(output):
        _fail("AF_STARTUP_CAPTURE_DIR must be an existing directory")
        return
    if DisplayServer.get_name() == "headless":
        _fail("Graphical display required; headless is not screenshot evidence")
        return

    root.size = Vector2i(960, 540)
    var packed := load(BOOT_SCENE) as PackedScene
    if packed == null:
        _fail("Cannot load the actual startup scene")
        return
    var boot := packed.instantiate()
    root.add_child(boot)
    current_scene = boot
    await process_frame

    var entry: Button = boot.get_node_or_null("BootstrapOverlay/Root/Center/Message/PlayRange") as Button
    if entry == null or entry.text != "ENTER PRACTICE RANGE (TEST BUILD)":
        _fail("Startup entry button absent or unexpectedly changed")
        return

    var player: Node3D = null
    var lab: Node = null
    var first_gameplay := false
    var back_to_start := false
    var fired := false
    var dashed := false
    var moved := false
    var start_pos := Vector3.ZERO

    for frame in range(TOTAL_FRAMES):
        match frame:
            40:
                # Activate the real configured startup button, not a fabricated menu.
                entry.pressed.emit()
            55:
                lab = current_scene
                if lab == null or lab.scene_file_path != LAB_SCENE:
                    _fail("ENTER button did not transition to the actual Practice Lab")
                    return
                player = lab.get_node_or_null("TrainingPlayer") as Node3D
                var hud := lab.get_node_or_null("MobileControls/TouchHUD")
                if player == null or hud == null or hud.player != player:
                    _fail("Gameplay player or touchscreen HUD not wired")
                    return
                start_pos = player.global_position
                first_gameplay = true
            75:
                player.call("set_touch_move", Vector2(0.0, -1.0))
            95:
                player.call("set_touch_move", Vector2.ZERO)
                moved = player.global_position.distance_to(start_pos) > 0.4
            98:
                player.call("set_touch_action", "fire", true)
            114:
                player.call("set_touch_action", "fire", false)
                fired = int(player.get("shots_fired")) > 0 and int(player.get("targets_hit")) > 0
            120:
                player.call("set_touch_action", "aim", true)
            146:
                player.call("set_touch_action", "aim", false)
            153:
                player.call("set_touch_move", Vector2(0.0, -1.0))
            155:
                player.call("set_touch_action", "dash", true)
            157:
                dashed = float(player.get("dash_cooldown")) > 0.0
                player.call("set_touch_action", "dash", false)
            169:
                player.call("set_touch_move", Vector2.ZERO)
            178:
                player.call("set_touch_action", "jump", true)
            180:
                player.call("set_touch_action", "jump", false)
            198:
                var hud = lab.get_node_or_null("MobileControls/TouchHUD")
                if not _press_button(hud, "BACK"):
                    _fail("Real HUD BACK button missing")
                    return
            212:
                back_to_start = current_scene != null and current_scene.scene_file_path == BOOT_SCENE
                if not back_to_start:
                    _fail("BACK did not return to the startup scene")
                    return

        await process_frame
        await RenderingServer.frame_post_draw
        var img := root.get_texture().get_image()
        if img == null or img.is_empty() or img.get_width() < 640 or img.get_height() < 360:
            _fail("Rendered viewport missing at frame %d" % frame)
            return
        if img.save_png(output.path_join("frame-%03d.png" % frame)) != OK:
            _fail("Cannot write genuine viewport frame %d" % frame)
            return
        match frame:
            24:
                img.save_png(output.get_base_dir().path_join("01-startup.png"))
            118:
                img.save_png(output.get_base_dir().path_join("02-firing.png"))
            135:
                img.save_png(output.get_base_dir().path_join("03-aim.png"))
            166:
                img.save_png(output.get_base_dir().path_join("04-dash.png"))
            225:
                img.save_png(output.get_base_dir().path_join("05-return.png"))

    if not first_gameplay or not moved or not fired or not dashed or not back_to_start:
        _fail("Proof gate: entered=%s moved=%s fired/hit=%s dash=%s returned=%s" %
            [first_gameplay, moved, fired, dashed, back_to_start])
        return
    print("AETHERFALL_STARTUP_DEMO_PASS: real Godot viewport, 240 frames; startup -> Enter button -> analog movement -> target fire/hit -> precision aim -> dash -> jump -> Back to startup; scripted touch/button signals; renderer=", RenderingServer.get_video_adapter_name())
    quit(0)
