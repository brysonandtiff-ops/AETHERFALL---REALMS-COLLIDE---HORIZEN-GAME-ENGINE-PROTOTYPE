extends SceneTree
## Real Godot Compatibility-renderer snapshots of the unified mobile HUD.
## Linux software rendering is NOT physical Android GUI/touch proof.
func _initialize() -> void:
    call_deferred("run")

func fail(label: String) -> void:
    push_error("AF_UNIFIED_SAFE_HUD_CAPTURE_FAIL: "+label)
    quit(1)

func run() -> void:
    var directory := OS.get_environment("AF_SAFE_HUD_CAPTURE_DIR")
    var label := OS.get_environment("AF_SAFE_HUD_CAPTURE_VIEW")
    if directory.is_empty() or not DirAccess.dir_exists_absolute(directory) or DisplayServer.get_name() == "headless":
        fail("Capture requires genuine viewport renderer and output directory")
        return
    if label not in ["landscape","portrait"]:
        fail("Expected landscape or portrait capture view")
        return
    root.size = Vector2i(844,390) if label == "landscape" else Vector2i(390,844)
    if root.content_scale_aspect != Window.CONTENT_SCALE_ASPECT_EXPAND:
        fail("Viewport stretch aspect is not EXPAND; phone letterboxing remains")
        return
    var packed := load("res://scenes/levels/realms/unbound_reach/unbound_reach.tscn") as PackedScene
    if packed == null:
        fail("Actual Hub scene could not be loaded")
        return
    var level = packed.instantiate()
    root.add_child(level)
    current_scene = level
    await process_frame
    for n in range(24):
        await physics_frame
    var view: Vector2 = root.get_visible_rect().size
    level.return_to_hub()
    level.touch_overlay_allowed = true
    level.touch_ui.visible = true
    level._layout_touch_controls(view)
    level._layout_auto_ui(view)
    # Collect a genuine completed viewport frame, never an image composition.
    await RenderingServer.frame_post_draw
    var frame = root.get_texture().get_image()
    if frame == null or frame.is_empty():
        fail("RenderingServer returned no pixels")
        return
    if frame.get_width() != root.size.x or frame.get_height() != root.size.y:
        fail("Actual viewport %dx%d did not fill requested %dx%d mobile screen" % [frame.get_width(),frame.get_height(),root.size.x,root.size.y])
        return
    var output := directory.path_join("safe-touch-"+label+".png")
    if frame.save_png(output) != OK:
        fail("Could not save actual viewport: "+output)
        return
    print("AF_UNIFIED_SAFE_HUD_CAPTURE_PASS ",label," ",frame.get_width(),"x",frame.get_height()," renderer=",RenderingServer.get_video_adapter_name())
    quit(0)
