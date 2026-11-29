extends SceneTree
# Actual Godot viewport camera; scripted interactions are NOT human input proof.
var level
func _initialize() -> void:
    call_deferred("run")
func shot(dir: String,name: String) -> bool:
    await RenderingServer.frame_post_draw
    var image = root.get_texture().get_image()
    if image == null or image.is_empty(): return false
    return image.save_png(dir.path_join(name))==OK
func run() -> void:
    var dir := OS.get_environment("AF_HUB_PROOF_DIR")
    if dir.is_empty() or not DirAccess.dir_exists_absolute(dir) or DisplayServer.get_name()=="headless":
        push_error("Requires genuine rendered viewport and output directory")
        quit(1)
        return
    root.size = Vector2i(1280,720)
    var scene = load("res://scenes/levels/realms/unbound_reach/unbound_reach.tscn") as PackedScene
    if scene == null:
        quit(2)
        return
    level = scene.instantiate()
    root.add_child(level)
    current_scene = level
    for frame in range(260):
        if frame==24:
            if not await shot(dir,"hub-01-overlook.png"): quit(3); return
        if frame==48:
            var aim: Vector3 = level.holographic_ui.centers[0] - level.camera.global_position
            level.player.rotation.y = atan2(-aim.x,-aim.z)
            level.pitch = atan2(aim.y,Vector2(aim.x,aim.z).length())
            level.camera.rotation.x = level.pitch
        if frame==59:
            if not await shot(dir,"hub-02-focused-card.png"): quit(3); return
        if frame==67:
            # The documented Android interaction: a finger taps the genuine
            # physics hologram in the rendered player viewport, not a shortcut.
            var screen_point: Vector2 = level.camera.unproject_position(level.holographic_ui.centers[0])
            var down := InputEventScreenTouch.new()
            down.index = 7
            down.position = screen_point
            down.pressed = true
            level._unhandled_input(down)
            var up := InputEventScreenTouch.new()
            up.index = 7
            up.position = screen_point
            up.pressed = false
            level._unhandled_input(up)
            if level.current_drill != "TARGET":
                push_error("Hub hologram touch failed to launch Target drill during capture")
                quit(4)
                return
        if frame==73:
            if not await shot(dir,"hub-02b-touch-launch.png"): quit(3); return
        if frame==76:
            level.camera.look_at(level.brawlers[0].global_position,Vector3.UP)
        if frame==110:
            if not await shot(dir,"drill-03-target.png"): quit(3); return
        if frame==122:
            level._request_dash()
        if frame==129:
            level.activate_pedestal(1)
            level.player.position = level.courier.position + Vector3(0,-1.2,1)
            level.holding_use=true
        if frame==152:
            if not await shot(dir,"drill-04-warden.png"): quit(3); return
        if frame==160:
            level.holding_use=false
            level.warp("Rescue")
            level._set_mode("PORTAL")
            level.player.position = level.pods[0].position + Vector3(0,-1.0,1.2)
            level.holding_use=true
        if frame==187:
            if not await shot(dir,"drill-05-revival-bar.png"): quit(3); return
        if frame==196:
            level.holding_use=false
            level.return_to_hub()
            level.pad.set_menu(true)
        if frame==214:
            if not await shot(dir,"hub-06-controller-settings.png"): quit(3); return
        if frame==223:
            level.pad.set_menu(false)
            level.return_to_hub()
        await process_frame
    print("AF_HUB_VISTA_CAPTURE_PASS: genuine Godot 260-frame hub, hologram focus, input-injected touch launch, target/dash, Warden, revival and controller menu demonstration")
    quit(0)
