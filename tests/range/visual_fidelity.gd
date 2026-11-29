extends SceneTree
# AF-RANGE-VIS-004 test first: authentic Godot material/geometry inspection.
var failures: Array[String] = []
func check(condition: bool, label: String) -> void:
    print("AF_FIDELITY_TEST ", "PASS " if condition else "FAIL ", label)
    if not condition: failures.append(label)
func collisions(node: Node) -> int:
    var n := 1 if node is CollisionObject3D or node is CollisionShape3D else 0
    for child in node.get_children(): n += collisions(child)
    return n
func _initialize() -> void:
    call_deferred("exercise")
func exercise() -> void:
    var packed = load("res://scenes/levels/arenas/unbound_reach.tscn") as PackedScene
    check(packed != null,"native practice scene loads")
    if packed == null:
        quit(1)
        return
    var world = packed.instantiate()
    root.add_child(world)
    for i in range(24): await physics_frame
    var expected: String = OS.get_environment("AF_VISUAL_QUALITY")
    var valley = world.valley
    var art = world.get_node_or_null("ArcaneArtPass")
    check(art != null,"visual scene loaded")
    var floor_mat = valley.get_node("BridgeDeck").material_override as StandardMaterial3D
    check(floor_mat != null,"real bridge deck has PBR material")
    if floor_mat != null:
        check(floor_mat.albedo_texture != null,"bridge deck uses real repeatable surface texture")
        if floor_mat.albedo_texture != null:
            var image = floor_mat.albedo_texture.get_image()
            check(image.get_width() >= 128 and image.get_height() >= 128,"texture meets quality resolution")
            var first: Color = image.get_pixel(5,5)
            var varied := false
            for x in [17,39,63,93]:
                if absf(image.get_pixel(x,53).r-first.r)>0.05:
                    varied = true
            check(varied,"stone texture has varied real pixel data")
        check(floor_mat.roughness > 0.45,"stone stays rough and does not look like polished plastic")
        check(floor_mat.uv1_triplanar,"stone tiles continue across large floors")
        if expected == "high":
            check(floor_mat.normal_enabled and floor_mat.normal_texture != null,"high mode uses surface bump detail")
    var cliff_mat = valley.get_node("NorthLanding").material_override as StandardMaterial3D
    check(cliff_mat != null and cliff_mat.albedo_texture != null,"cliffs use the surface material system")
    if art != null:
        var relief = art.get_node_or_null("ArchitecturalRelief")
        check(relief != null,"new carved architecture exists inside playable level")
        if relief != null:
            check(relief.get_child_count() >= 4,"separate architectural details are authored")
            check(collisions(relief)==0,"decorative geometry cannot block movement or shots")
        var budget = art.get_budget()
        check(budget.get("draw_nodes",999)<= (100 if expected=="low" else 165),"tier keeps bounded art nodes")
        check(budget.get("lights",999)<= (1 if expected=="low" else 3),"no expensive extra mobile lights")
    check(world.phase == "READY","core encounter still starts ready")
    print("AF_FIDELITY_RESULT ","PASS" if failures.is_empty() else str(failures))
    quit(0 if failures.is_empty() else 1)
