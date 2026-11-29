extends SceneTree
## AF-MOBILE-HUB-SAFE-001 | Actual unified game HUD with synthetic notches and insets.
## A passing headless Godot test is NOT physical phone/window inset acceptance.
var failures: Array[String] = []

func check(ok: bool, description: String) -> void:
    print("AF_UNIFIED_SAFE_HUD ", "PASS " if ok else "FAIL ", description)
    if not ok: failures.append(description)

func ticks(n: int) -> void:
    for i in range(n): await physics_frame

func contained(outer: Rect2, inner: Rect2) -> bool:
    return inner.position.x >= outer.position.x and inner.position.y >= outer.position.y and inner.end.x <= outer.end.x and inner.end.y <= outer.end.y

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var packed := load("res://scenes/levels/realms/unbound_reach/unbound_reach.tscn") as PackedScene
    if packed == null:
        check(false, "native unified Hub scene loads")
        quit(1)
        return
    var level = packed.instantiate()
    root.add_child(level)
    await ticks(15)
    check(root.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_EXPAND, "mobile screen content expands to portrait and landscape without 16:9 bars")
    check(level.current_drill == "HUB" and level.touch_buttons.size() == 8, "original eight responsive touch actions preserved")
    check(level.auto_toggle != null and level.auto_tour != null, "existing AUTO ON/OFF preserved")
    var screens := [
        {"size":Vector2(844,390), "safe":Rect2(48,14,748,358)},
        {"size":Vector2(390,844), "safe":Rect2(30,44,330,754)},
        {"size":Vector2(1024,768), "safe":Rect2(22,22,980,720)},
        {"size":Vector2(1280,720), "safe":Rect2(64,0,1152,688)},
        {"size":Vector2(420,915), "safe":Rect2(20,70,380,806)}
    ]
    for screen in screens:
        var view: Vector2 = screen["size"]
        var safe: Rect2 = screen["safe"]
        # The old implementation takes only the view and positions several
        # actions under synthetic notches. The new method additionally uses
        # the injected safe bounds without changing the real device display.
        if level.has_method("_viewport_safe_area"):
            level._layout_touch_controls(view,safe)
            level._layout_auto_ui(view,safe)
        else:
            level._layout_touch_controls(view)
            level._layout_auto_ui(view)
        var fits := true
        var button_areas: Array[Rect2] = []
        for action in level.touch_buttons.values():
            var rect := Rect2(action.position,action.size)
            button_areas.append(rect)
            if not contained(safe,rect): fits = false
        check(fits,"Touch action buttons avoid notch/gesture margins at %dx%d" % [int(view.x),int(view.y)])
        var pad_rect := Rect2(level.touch_pad.position,level.touch_pad.size)
        check(contained(safe,pad_rect),"Analog pad remains in safe touch area")
        check(contained(pad_rect,Rect2(level.touch_thumb.position,level.touch_thumb.size)),"Analog thumb remains inside pad")
        check(contained(safe,Rect2(level.auto_toggle.position,level.auto_toggle.size)),"AUTO ON/OFF remains inside safe area")
        var overlap := false
        for i in range(button_areas.size()):
            if button_areas[i].intersects(pad_rect): overlap = true
            for j in range(i+1,button_areas.size()):
                if button_areas[i].intersects(button_areas[j]): overlap = true
        check(not overlap,"No touch actions overlap one another or joystick")
    level._layout_touch_controls(root.get_visible_rect().size)
    level._layout_auto_ui(root.get_visible_rect().size)
    level.return_to_hub()
    level.activate_pedestal(0)
    await ticks(2)
    check(level.current_drill == "TARGET", "Practice drill still launches after relayout")
    level.auto_tour.start()
    await ticks(2)
    check(level.auto_tour.running and level.auto_toggle.text == "AUTO: ON", "Auto Tour remains operable after safe relayout")
    level.auto_tour.stop()
    check(level.auto_toggle.text == "AUTO: OFF", "AUTO OFF remains reversible")
    print("AF_UNIFIED_SAFE_HUD_RESULT ", "PASS" if failures.is_empty() else str(failures))
    quit(0 if failures.is_empty() else 1)
