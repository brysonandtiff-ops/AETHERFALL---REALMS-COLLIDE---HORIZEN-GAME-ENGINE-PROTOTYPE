extends Node3D
const TerrainDepth = preload("res://scripts/levels/reach/terrain_depth.gd")
# AF-RANGE-VIS-003 — provisional environment dressing, not approved canonical map art.
# Deliberately visual-only. The original valley owns every gameplay collision.
const GILT := Color("ad936b")
const SILVER := Color("847e91")
const STONE := Color("4d4b60")
const CYAN := Color("4bc7dc")
const AZURE := Color("317fa7")
const PURPLE := Color("985dc5")
const BLUE := Color("475b85")
var quality := "high"
var details := 0
var draw_nodes := 0
var lights := 0
var material_cache: Dictionary = {}

func get_budget() -> Dictionary:
    return {
        "quality": quality,
        "details": details,
        "draw_nodes": draw_nodes,
        "lights": lights,
        "visual_only": true
    }

func material(tint: Color, metallic := false, glow := false) -> StandardMaterial3D:
    var key := "%s:%s:%s" % [tint.to_html(),str(metallic),str(glow)]
    if material_cache.has(key):
        return material_cache[key]
    var m := StandardMaterial3D.new()
    m.albedo_color = tint
    m.metallic = 0.68 if metallic else 0.08
    m.roughness = 0.29 if metallic else 0.72
    if glow:
        m.emission_enabled = true
        m.emission = tint
        m.emission_energy_multiplier = 1.2 if quality == "high" else 0.55
    material_cache[key] = m
    return m

func layer(title: String) -> Node3D:
    var group := Node3D.new()
    group.name = title
    add_child(group)
    return group

func mesh(parent: Node3D,title: String,shape: Mesh,at: Vector3,tint: Color,
        metallic := false,glow := false) -> MeshInstance3D:
    var object := MeshInstance3D.new()
    object.name = title
    object.mesh = shape
    object.position = at
    object.material_override = material(tint,metallic,glow)
    object.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(object)
    draw_nodes += 1
    details += 1
    return object

func slab(parent: Node3D,title: String,at: Vector3,size: Vector3,
        tint: Color,metallic := false,glow := false) -> MeshInstance3D:
    var shape := BoxMesh.new()
    shape.size = size
    return mesh(parent,title,shape,at,tint,metallic,glow)

func spindle(parent: Node3D,title: String,at: Vector3,height: float,radius: float,
        tint: Color,glow := false,segments := 6) -> MeshInstance3D:
    var shape := CylinderMesh.new()
    shape.height = height
    shape.bottom_radius = radius
    shape.top_radius = 0.0 if glow else radius * 0.78
    shape.radial_segments = segments
    return mesh(parent,title,shape,at,tint,false,glow)

func halo(parent: Node3D,title: String,at: Vector3,radius: float,tint: Color) -> void:
    var shape := TorusMesh.new()
    shape.inner_radius = radius * 0.91
    shape.outer_radius = radius
    shape.rings = 20 if quality == "low" else 36
    shape.ring_segments = 5
    var item := mesh(parent,title,shape,at,tint,true,true)
    item.rotation.x = PI*0.5

func repeated(parent: Node3D,title: String,at: Array[Vector3],size: Vector3,
        tint: Color,glow := false) -> void:
    var geometry := BoxMesh.new()
    geometry.size = size
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = geometry
    multi.instance_count = at.size()
    for i in range(at.size()):
        multi.set_instance_transform(i,Transform3D(Basis(),at[i]))
    var item := MultiMeshInstance3D.new()
    item.name = title
    item.multimesh = multi
    item.material_override = material(tint,true,glow)
    item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    item.extra_cull_margin = 15
    parent.add_child(item)
    details += at.size()
    draw_nodes += 1

func build(_valley: Node3D) -> void:
    var preference := OS.get_environment("AF_VISUAL_QUALITY").to_lower()
    quality = "low" if preference == "low" or (
            preference != "high" and (
            DisplayServer.is_touchscreen_available() or
            OS.get_environment("AF_FORCE_TOUCH_UI") == "1")) else "high"
    var trim := layer("BridgeGoldwork")
    var seams: Array[Vector3] = []
    var guides: Array[Vector3] = []
    var center: Array[Vector3] = []
    var spacing := 1.7 if quality == "low" else 0.85
    var steps := 12 if quality == "low" else 24
    for i in range(steps):
        var z := -11.15+float(i)*spacing
        for side in [-1.0,1.0]:
            guides.append(Vector3(side*2.72,0.068,z))
            seams.append(Vector3(side*2.42,0.073,z))
        if i % 2 == 0:
            center.append(Vector3(0.0,0.075,z))
    repeated(trim,"AetherWalkway",guides,Vector3(0.10,0.024,spacing*0.78),CYAN,true)
    repeated(trim,"AntiqueBridgeInlay",seams,Vector3(0.065,0.019,spacing*0.83),GILT)
    repeated(trim,"CompassSteps",center,Vector3(0.26,0.019,0.08),SILVER)
    for side in [-1.0,1.0]:
        var x: float = float(side)*3.33
        slab(trim,"BridgeRim",Vector3(x,0.14,-1.9),
            Vector3(0.18,0.23,21.2),STONE,true)
        slab(trim,"BronzeBridgeCap",Vector3(x,0.29,-1.9),
            Vector3(0.22,0.06,21.2),GILT,true)
    var gate := layer("MysticGate")
    for side in [-1.0,1.0]:
        var x: float = float(side)*4.65
        slab(gate,"GatewayBase",Vector3(x,0.45,-15.8),
            Vector3(2.4,0.90,2.35),STONE,true)
        slab(gate,"GatePillar",Vector3(x,3.55,-15.8),
            Vector3(1.05,5.7,1.0),STONE,true)
        slab(gate,"GoldenPillarFace",Vector3(x,3.5,-15.26),
            Vector3(0.095,5.5,0.075),GILT,true)
        slab(gate,"GatePillarCrown",Vector3(x,6.65,-15.8),
            Vector3(1.8,0.38,1.75),GILT,true)
        spindle(gate,"SkyShard",Vector3(x,7.5,-15.8),1.45,0.55,
            CYAN,true,5)
    # Arc spans the route WITHOUT a floor-to-ceiling collision barrier.
    var count := 9 if quality == "low" else 19
    for i in range(count):
        var angle := PI*float(i)/float(count-1)
        var x := 3.95*cos(angle)
        var y := 6.85+3.2*sin(angle)
        var wedge := slab(gate,"AstralArch",Vector3(x,y,-15.8),
            Vector3(0.73,0.42,0.76),GILT,true)
        wedge.rotation.z = angle-PI*0.5
    halo(gate,"OpenPortalSigil",Vector3(0,9.85,-15.9),
        0.66,CYAN)
    var beacons := layer("HolographicBeacons")
    for n in range(4):
        var side := -1.0 if n % 2 == 0 else 1.0
        var z := 7.15 if n < 2 else -7.4
        var x := side*5.15
        slab(beacons,"SocketPedestal",Vector3(x,0.43,z),
            Vector3(1.45,0.86,1.5),STONE,true)
        slab(beacons,"OctagonalHoloPlatform",Vector3(x,0.90,z),
            Vector3(1.06,0.12,1.16),GILT,true)
        spindle(beacons,"CyanPrism",Vector3(x,1.66,z),
            1.42,0.48,CYAN,true,5)
        if quality == "high":
            halo(beacons,"BeaconOrbit",Vector3(x,1.72,z),
                0.72,BLUE)
    var cliffs := layer("CliffIllumination")
    var stations := 5 if quality == "low" else 12
    var glints: Array[Vector3] = []
    for i in range(stations):
        var z := -15.0+float(i)*(30.0/float(stations))
        for side in [-1.0,1.0]:
            var x: float = float(side)*(15.0+3.8*sin(float(i)*1.7))
            spindle(cliffs,"RiftAmethyst",Vector3(x,1.15,z),
                2.3,0.54,PURPLE,true,5)
            glints.append(Vector3(x,0.068,z))
    repeated(cliffs,"CliffEnergyRifts",glints,
        Vector3(0.11,0.05,0.95),CYAN,true)
    # Distant vertical falls: no transparent screen-filling shaders on phones.
    for n in range(2 if quality == "low" else 5):
        var x := (1.0 if n % 2 == 0 else -1.0)*(14.0+2.8*n)
        slab(cliffs,"FarWaterfall",Vector3(x,-2.15,-13.0),
            Vector3(0.75,6.0,0.08),AZURE,false,true)
    if quality == "high":
        for side in [-1.0,1.0]:
            var lamp := OmniLight3D.new()
            lamp.name = "GateGlow"
            lamp.position = Vector3(side*4.65,6.5,-15.7)
            lamp.light_color = CYAN
            lamp.light_energy = 0.35
            lamp.omni_range = 6.0
            lamp.shadow_enabled = false
            gate.add_child(lamp)
            lights += 1
    # Art-only carved fenestration and inlaid path. No StaticBody3D / collision.
    var relief := layer("ArchitecturalRelief")
    var glass := Color("315a79")
    var warm := Color("b99765")
    for tower in [-10.0,10.0]:
        var x: float = float(tower)
        for z in [-23.56]:
            slab(relief,"ArchedWindowGlass",Vector3(x,4.4,z),
                Vector3(1.36,3.25,0.09),glass,false,true)
            slab(relief,"GildedLintel",Vector3(x,6.03,z+0.10),
                Vector3(1.70,0.16,0.19),warm,true)
            for side in [-1.0,1.0]:
                slab(relief,"WindowTracery",Vector3(x+float(side)*0.68,4.42,z+0.12),
                    Vector3(0.13,3.32,0.12),warm,true)
            spindle(relief,"OculusCrown",Vector3(x,6.32,z+0.20),
                0.71,0.39,CYAN,true,5)
        if quality == "high":
            # A second thin window frame sits behind the first in 3D.
            slab(relief,"InnerTracery",Vector3(x,4.32,-23.32),
                Vector3(0.11,2.9,0.10),warm,true)
            halo(relief,"TowerOculus",Vector3(x,7.66,-23.9),0.59,PURPLE)
    for side in [-1.0,1.0]:
        var x: float = float(side)*3.7
        for z in [5.8,-1.9,-9.0]:
            slab(relief,"CarvedParapet",Vector3(x,1.18,z),
                Vector3(0.21,0.36,1.36),STONE,true)
            slab(relief,"EmbossedLeaf",Vector3(x,1.42,z),
                Vector3(0.07,0.08,0.70),warm,true)
    for z in [3.4,-7.2]:
        var runic := TorusMesh.new()
        runic.inner_radius = 1.36
        runic.outer_radius = 1.40
        runic.rings = 24
        runic.ring_segments = 5
        mesh(relief,"StoneCompassSeal",runic,Vector3(0,0.097,z),warm,true)
        slab(relief,"CompassNeedle",Vector3(0,0.107,z),
            Vector3(0.08,0.015,2.32),CYAN,false,true)
    if quality == "high":
        for z in [-29.0,-32.0]:
            halo(relief,"SkyRefractor",Vector3(0,15.0,z),
                2.5 if z < -30 else 1.6,BLUE)
        for tower in [-10.0,10.0]:
            var side: float = 1.0 if tower>0 else -1.0
            slab(relief,"HangingPennant",Vector3(tower+side*1.3,7.8,-23.8),
                Vector3(0.65,2.1,0.06),Color("744a79"))

    var terrain := TerrainDepth.new()
    terrain.name = "TerrainDepth"
    add_child(terrain)
    terrain.build(quality)
    var stats: Dictionary = terrain.get_stats()
    details += stats.get("instances",0)
    draw_nodes += stats.get("draw_nodes",0)
    print("AF_VISUAL_PASS ",JSON.stringify(get_budget()))
