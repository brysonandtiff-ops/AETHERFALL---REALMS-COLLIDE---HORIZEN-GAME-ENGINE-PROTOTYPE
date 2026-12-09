extends SceneTree
# AF-RANGE-VIS-003. Real Godot scene test, no generated screenshots used as proof.
var errors: Array[String] = []
func check(ok: bool, label: String) -> void:
    print("AF_ART_TEST ", "PASS " if ok else "FAIL ", label)
    if not ok: errors.append(label)
func count_collisions(node: Node) -> int:
    var total := 1 if node is CollisionObject3D or node is CollisionShape3D else 0
    for child in node.get_children(): total += count_collisions(child)
    return total
func _initialize() -> void:
    call_deferred("exercise")
func exercise() -> void:
    var packed = load("res://scenes/levels/arenas/unbound_reach.tscn")
    if not packed is PackedScene:
        check(false,"range scene loads")
        quit(1)
        return
    var world = packed.instantiate()
    root.add_child(world)
    for i in range(25): await physics_frame
    var art = world.get_node_or_null("ArcaneArtPass")
    check(art != null,"visual upgrade is in the real playable scene")
    if art != null:
        for name in ["BridgeGoldwork","MysticGate","HolographicBeacons","CliffIllumination"]:
            check(art.get_node_or_null(name) != null,"has named environment layer " + name)
        check(count_collisions(art) == 0,"visual layers cannot change collisions or create obstacles")
        check(art.has_method("get_budget"),"art exposes runtime quality budget")
        if art.has_method("get_budget"):
            var info: Dictionary = art.get_budget()
            var quality: String = "low" if OS.get_environment("AF_VISUAL_QUALITY").to_lower() == "low" else "high"
            check(info.get("quality") == quality,"expected render quality " + quality)
            check(info.get("details",0) >= (20 if quality == "low" else 40),"visible art details and legible paths")
            check(info.get("draw_nodes",999) <= (95 if quality == "low" else 155),"bounded visual nodes for quality tier")
            check(info.get("lights",999) <= (1 if quality == "low" else 3),"light count bounded for mobiles")
    check(world.valley.get_node_or_null("BridgeDeck") != null or world.pilot.is_on_floor(),"original playable bridge preserved")
    print("AF_ART_RESULT ", "PASS" if errors.is_empty() else str(errors))
    quit(0 if errors.is_empty() else 1)
