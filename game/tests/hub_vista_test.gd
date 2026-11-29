extends SceneTree
# Target tests the exact unified Hub + Auto Tour, not older separate practice branch.
var failures: Array[String] = []
func check(ok: bool,label: String) -> void:
    print("AF_VISTA_TEST ", "PASS " if ok else "FAIL ", label)
    if not ok: failures.append(label)
func _initialize() -> void:
    call_deferred("test")
func tick(count: int) -> void:
    for i in range(count): await physics_frame
func test() -> void:
    var packed = load("res://scenes/levels/realms/unbound_reach/unbound_reach.tscn")
    if not packed is PackedScene:
        check(false,"unified scene loads")
        quit(1)
        return
    var level = packed.instantiate()
    root.add_child(level)
    await tick(5)
    check(level.current_drill == "HUB","unified scene begins in Hero Hub")
    check(level.pad.binds.has("Interact") and level.pad.glyph("Interact") == "X","integrated controller glyphs preserved")
    check(level.auto_tour != null,"Auto Tour branch preserved")
    check(level.has_method("get_hub_layout"),"hub exposes canonical card layout for verification")
    if level.has_method("get_hub_layout"):
        var layout: Array = level.get_hub_layout()
        check(layout.size()==3,"three independent pedestals")
        if layout.size()==3:
            for i in range(3):
                check(absf(float(layout[i]["x"]) - (float(i)-1.0)*2.4)<0.01,"pedestal position "+str(i))
                check(layout[i]["width"]<=2.18,"holographic panel width no overlap "+str(i))
                check(layout[i]["alpha"]>=0.70 and layout[i]["alpha"]<=0.86,"dark readable hologram opacity "+str(i))
                check(layout[i]["angled"] == (i!=1),"side pedestals angled only")
    check(level.player.position.y >= 34.9 and level.pitch <= -0.28,"raised Hub observation platform")
    check(level.player.position.z < 63.0,"Hub spawn near forward overlook edge")
    await tick(30)
    check(level.player.is_on_floor(),"elevated Hub platform has real walkable collision")
    var origin: Vector3 = level.camera.global_position
    var ray := PhysicsRayQueryParameters3D.create(origin,Vector3(0,0,0))
    ray.exclude = [level.player.get_rid()]
    var hit: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(ray)
    check(hit.is_empty() or not str(hit.get("collider",level)).contains("ObservationSill"),"central arena sightline avoids Hub wall")

    check(level.has_method("get_hub_focus"),"look-at selection method exists")
    check(level.hub_cards.size()==3,"original three console interactions retained")
    for i in range(3):
        var aim: Vector3 = level.holographic_ui.centers[i] - level.camera.global_position
        level.player.rotation.y = atan2(-aim.x,-aim.z)
        level.pitch = atan2(aim.y,Vector2(aim.x,aim.z).length())
        level.camera.rotation.x = level.pitch
        await tick(3)
        var ray_start: Vector3 = level.camera.global_position
        var ray_end: Vector3 = ray_start-level.camera.global_transform.basis.z*35.0
        var ray_query := PhysicsRayQueryParameters3D.create(ray_start,ray_end)
        ray_query.exclude = [level.player.get_rid()]
        var ray_hit: Dictionary = level.get_world_3d().direct_space_state.intersect_ray(ray_query)
        print("AF_VISTA_RAY_DIAG ",i," from=",ray_start," to=",ray_end," actual=",ray_hit.get("collider",null)," focus=",level.get_hub_focus()," player=",level.player.position)
        check(level.get_hub_focus()==i,"genuine look-at ray selects hologram "+str(i))
    level.camera.rotation = Vector3(level.pitch,0,0)

    check(not level.overlay_status.visible,"no duplicate loose top-status text")
    var hero_title = level.holographic_ui.get_node_or_null("PracticeHologram/Title")
    check(hero_title is Label3D and hero_title.position.y < -0.10,"hologram title has clear space beneath icon")
    check(level.has_method("get_hub_overlay"),"unified HUD includes contextual radial progress")
    if level.has_method("get_hub_overlay"):
        var overlay: Dictionary=level.get_hub_overlay()
        check(overlay.get("revive_bar",null) is TextureProgressBar or overlay.get("revive_bar",null) is ProgressBar,"revive progress graphical")
        check(overlay.get("status_panel",null) is PanelContainer,"status uses dark backdrop")
        check(overlay.get("notice_panel",null) is PanelContainer,"notifications use dark backdrop")
    check(level.has_method("get_training_silhouettes"),"target and ally silhouettes tracked")
    if level.has_method("get_training_silhouettes"):
        var shapes: Dictionary=level.get_training_silhouettes()
        check(shapes.get("target",null)!=null and shapes.get("ally",null)!=null,"separate humanoid training meshes")
    level.activate_pedestal(0)
    check(level.current_drill=="TARGET","practice mode still works")
    level._request_dash()
    check(level.dash_cooldown>0,"dash intact")
    level.return_to_hub()
    level.activate_pedestal(1)
    check(level.current_drill=="ESCORT","escort drill intact")
    level.return_to_hub()
    level.activate_pedestal(2)
    check(level.current_drill=="PORTAL","portal drill intact")
    print("AF_VISTA_RESULT ","PASS" if failures.is_empty() else str(failures))
    quit(0 if failures.is_empty() else 1)
