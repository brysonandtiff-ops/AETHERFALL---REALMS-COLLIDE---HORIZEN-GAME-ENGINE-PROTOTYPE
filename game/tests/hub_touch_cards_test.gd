extends SceneTree
## AF-HUB-TOUCH-001: synthetic fingertip events against real Godot card colliders.
## Running on Android ARM64 in headless Godot is NOT installed-app/physical-touch proof.
var failures: Array[String] = []

func check(ok: bool, label: String) -> void:
    print("AF_HUB_TOUCH_TEST ", "PASS " if ok else "FAIL ", label)
    if not ok:
        failures.append(label)

func frames(count: int) -> void:
    for i in range(count):
        await physics_frame

func touch(id: int, location: Vector2, down: bool) -> InputEventScreenTouch:
    var e := InputEventScreenTouch.new()
    e.index = id
    e.position = location
    e.pressed = down
    return e

func drag(id: int, location: Vector2, movement: Vector2) -> InputEventScreenDrag:
    var e := InputEventScreenDrag.new()
    e.index = id
    e.position = location
    e.relative = movement
    return e

func aim_at(level: Node3D, target: Vector3) -> Vector2:
    var direction: Vector3 = target - level.camera.global_position
    level.player.rotation.y = atan2(-direction.x, -direction.z)
    level.pitch = atan2(direction.y, Vector2(direction.x,direction.z).length())
    level.camera.rotation.x = level.pitch
    return level.camera.unproject_position(target)

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var packed := load("res://scenes/levels/realms/unbound_reach/unbound_reach.tscn") as PackedScene
    if packed == null:
        check(false, "original unified Hub scene loads")
        quit(1)
        return
    var level = packed.instantiate()
    root.add_child(level)
    await frames(40)
    check(level.current_drill == "HUB", "real Hub and deck ready")
    check(level.holographic_ui.colliders.size() == 3, "three actual hologram raycast targets")
    var labels := ["TARGET","ESCORT","PORTAL"]
    for i in range(3):
        level.return_to_hub()
        await frames(4)
        var point: Vector2 = aim_at(level, level.holographic_ui.centers[i])
        await frames(3)
        check(level.get_hub_focus() == i, "aim ray reaches physical hologram %d" % i)
        check(Rect2(Vector2.ZERO,root.get_visible_rect().size).has_point(point),"card %d projects inside screen" % i)
        level._unhandled_input(touch(30+i,point,true))
        level._unhandled_input(touch(30+i,point,false))
        check(level.current_drill == labels[i], "single finger taps hologram %d to launch %s" % [i,labels[i]])

    level.return_to_hub()
    await frames(4)
    var point := aim_at(level,level.holographic_ui.centers[1])
    await frames(3)
    level._unhandled_input(touch(41,point,true))
    level._unhandled_input(drag(41,point+Vector2(60,8),Vector2(60,8)))
    level._unhandled_input(touch(41,point+Vector2(60,8),false))
    check(level.current_drill == "HUB", "dragging to look never activates a hologram")

    level.return_to_hub()
    await frames(4)
    point = aim_at(level,level.holographic_ui.centers[0])
    await frames(3)
    level._unhandled_input(touch(50,point,true))
    level._unhandled_input(touch(51,point+Vector2(45,70),true))
    level._unhandled_input(touch(50,point,false))
    level._unhandled_input(touch(51,point+Vector2(45,70),false))
    check(level.current_drill == "HUB", "multi-finger gesture never accidentally launches")

    level.return_to_hub()
    await frames(4)
    point = aim_at(level,level.holographic_ui.centers[2])
    await frames(3)
    level._unhandled_input(touch(60,point,true))
    level._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    level._unhandled_input(touch(60,point,false))
    check(level.current_drill == "HUB", "focus loss cancels a pending hologram tap")

    level.return_to_hub()
    await frames(4)
    point = aim_at(level,level.holographic_ui.centers[0])
    await frames(3)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    var click := InputEventMouseButton.new()
    click.position = point
    click.button_index = MOUSE_BUTTON_LEFT
    click.pressed = true
    level._unhandled_input(click)
    check(level.current_drill == "TARGET", "existing mouse hologram click still launches")

    print("AF_HUB_TOUCH_RESULT ", "PASS" if failures.is_empty() else str(failures))
    quit(0 if failures.is_empty() else 1)
