extends SceneTree
# AF-RANGE-VIS-005 — real on-engine terrain mesh / collider / low-high quality checks.
var errors: Array[String] = []
func check(ok: bool,title: String) -> void:
    print("AF_TERRAIN_TEST ","PASS " if ok else "FAIL ",title)
    if not ok: errors.append(title)
func count_colliders(n: Node) -> int:
    var found: int = 1 if n is CollisionObject3D or n is CollisionShape3D else 0
    for child in n.get_children(): found += count_colliders(child)
    return found
func _initialize() -> void:
    call_deferred("run")
func run() -> void:
    var scene: PackedScene = load("res://scenes/levels/arenas/unbound_reach.tscn") as PackedScene
    check(scene != null,"practice level can be loaded")
    if scene == null:
        quit(1)
        return
    var level = scene.instantiate()
    root.add_child(level)
    for i in range(25): await physics_frame
    var art = level.get_node_or_null("ArcaneArtPass")
    var depth = art.get_node_or_null("TerrainDepth") if art != null else null
    check(depth != null,"terrain is genuine geometry in playable Godot scene")
    if depth != null:
        check(depth.get_node_or_null("CliffWest") is MeshInstance3D,"west cliff is textured 3D mesh")
        check(depth.get_node_or_null("CliffEast") is MeshInstance3D,"east cliff is textured 3D mesh")
        check(depth.get_node_or_null("FloatingCrags") is MultiMeshInstance3D,"floating crags are instanced")
        check(depth.get_node_or_null("ShrubClusters") is MultiMeshInstance3D,"distant plants are instanced")
        check(count_colliders(depth)==0,"new terrain art cannot alter gameplay collisions")
        var stats: Dictionary = depth.get_stats()
        var quality: String = OS.get_environment("AF_VISUAL_QUALITY")
        check(stats.get("quality") == quality,"quality tier follows selected mode")
        var tris: int = stats.get("triangles",-1)
        check(tris > (1600 if quality=="high" else 350),"new geometry adds varied depth and detail")
        check(tris <= (2400 if quality=="high" else 650),"triangle budget bounded")
        check(stats.get("draw_nodes",999) <= 5,"batched terrain scenes")
        check(stats.get("instances",999) <= (80 if quality=="high" else 40),"instance count scales down for phones")
        for name in ["CliffWest","CliffEast"]:
            var item: MeshInstance3D = depth.get_node(name)
            check(item.mesh is ArrayMesh and item.mesh.get_surface_count() == 1,name+" has real triangle geometry")
            if item.mesh is ArrayMesh:
                var aabb: AABB = item.mesh.get_aabb()
                check(aabb.size.z > 19.0 and aabb.size.y > 2.0,name+" spans rift visibly")
                check((aabb.position.x+aabb.size.x)<-6.5 if name=="CliffWest" else aabb.position.x>6.5,name+" remains outside bridge route")
    var atmosphere: Environment = level.get_world_3d().environment
    check(atmosphere != null,"game uses native Godot world environment")
    if atmosphere != null:
        check(atmosphere.tonemap_exposure >= 1.0,"readable dusk lighting for textured stone")
        check(atmosphere.ambient_light_energy >= 0.55,"cliff detail not lost in black shadows")
        check(atmosphere.fog_density >= 0.004 and atmosphere.fog_density <= 0.006,"gentle depth fog remains bounded")
    check(level.gallery.targets.size()==3 and level.phase=="READY","existing practice game still starts")
    print("AF_TERRAIN_RESULT ","PASS" if errors.is_empty() else str(errors))
    quit(0 if errors.is_empty() else 1)
