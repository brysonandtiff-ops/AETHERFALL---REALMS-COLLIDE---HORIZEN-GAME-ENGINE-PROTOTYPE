extends Node3D
# S.I.R.E. AF-HUB-CARDS-01: three readable cards, real physics hit areas, no franchise props.
const TITLES := ["PRACTICE\nMODE","CUSTOM\nDRILLS","QUICK\nPORTALS"]
const SUBTITLES := ["Target & Dash","Warden Escort","Arena · Rescue · Hub"]
const WIDTH := 2.08
var colliders: Array[Node3D] = []
var frames: Array[MeshInstance3D] = []
var centers: Array[Vector3] = []
var active_index := -1

func panel_material(color: Color,alpha: float = 1.0,emissive: bool = false) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
    mat.albedo_color = Color(color.r,color.g,color.b,alpha)
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.no_depth_test = false
    if emissive:
        mat.emission_enabled = true
        mat.emission = color
        mat.emission_energy_multiplier = 0.42
    return mat

func box(parent: Node3D,name: String,position: Vector3,size: Vector3,
        color: Color,alpha: float = 1.0,emissive: bool = false) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    visual.name = name
    var mesh := BoxMesh.new()
    mesh.size = size
    visual.mesh = mesh
    visual.position = position
    visual.material_override = panel_material(color,alpha,emissive)
    visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(visual)
    return visual

func icon(parent: Node3D,index: int) -> void:
    var tint := Color("8ceeff")
    var ring_mesh := TorusMesh.new()
    ring_mesh.inner_radius = 0.153
    ring_mesh.outer_radius = 0.177
    ring_mesh.rings = 26
    ring_mesh.ring_segments = 6
    for shift in range(1 if index != 1 else 3):
        var ring := MeshInstance3D.new()
        ring.name = "ReticleOrSquad" if index != 2 else "PortalDelta"
        ring.mesh = ring_mesh
        ring.position = Vector3((shift-1)*0.21 if index==1 else 0.0,0.39,0.071)
        ring.material_override = panel_material(tint,1.0,true)
        parent.add_child(ring)
        if index != 1: break
    if index==0:
        box(parent,"ReticleHorizontal",Vector3(0,0.39,0.078),Vector3(0.48,0.024,0.026),tint)
        box(parent,"ReticleVertical",Vector3(0,0.39,0.078),Vector3(0.024,0.48,0.026),tint)
    elif index==2:
        var prism := box(parent,"PortalSymbol",Vector3(0,0.39,0.09),Vector3(0.19,0.19,0.022),tint)
        prism.rotation.z = PI/4

func text_label(parent: Node3D,name: String,text: String,position: Vector3,
        size: int,pixels: float,color: Color) -> void:
    var label := Label3D.new()
    label.name = name
    label.text = text
    label.font_size = size
    label.pixel_size = pixels
    label.position = position
    label.modulate = color
    label.outline_size = 2
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.no_depth_test = false
    parent.add_child(label)

func create_cards() -> void:
    for i in range(3):
        var x: float = float(i-1)*2.4
        var y := 30.05
        var z := 54.65
        var yaw := 13.5 if i==0 else (-13.5 if i==2 else 0.0)
        var root := Node3D.new()
        root.name = ["PracticeHologram","EscortHologram","PortalsHologram"][i]
        root.position = Vector3(x,y,z)
        root.rotation_degrees.y = yaw
        add_child(root)
        centers.append(root.position)
        var solid := StaticBody3D.new()
        solid.name = "InteractSurface"
        solid.collision_layer = 2
        solid.collision_mask = 0
        root.add_child(solid)
        var col := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = Vector3(WIDTH,1.44,0.1)
        col.shape = shape
        solid.add_child(col)
        colliders.append(solid)
        box(root,"DarkNavyBacking",Vector3.ZERO,Vector3(WIDTH,1.44,0.058),Color("071526"),0.80)
        var border := box(root,"CyanFrameTop",Vector3(0,0.72,0.035),Vector3(WIDTH+0.12,0.045,0.04),Color("35d5e9"),1.0,true)
        frames.append(border)
        box(root,"CyanFrameBottom",Vector3(0,-0.72,0.035),Vector3(WIDTH+0.12,0.035,0.04),Color("2fc1dc"),1.0,true)
        for side in [-1.0,1.0]:
            box(root,"CyanFrameEdge",Vector3(float(side)*1.04,0,0.035),Vector3(0.045,1.44,0.04),Color("35d5e9"),1.0,true)
        for row in range(6):
            box(root,"HologramScanline",Vector3(0,-0.49+float(row)*0.17,0.038),Vector3(1.95,0.007,0.005),Color("45a4c9"),0.25)
        icon(root,i)
        text_label(root,"Title",TITLES[i],Vector3(0,-0.07,0.074),56,0.0052,Color("ecfcff"))
        text_label(root,"Subtitle",SUBTITLES[i],Vector3(0,-0.56,0.075),43,0.0026,Color("7fe1ee"))
    print("AF_HUB_CARDS_READY ",colliders.size())

func get_layout() -> Array:
    var result := []
    for i in range(3):
        result.append({
            "x": centers[i].x,
            "width": WIDTH,
            "alpha": 0.80,
            "angled": i != 1,
            "yaw": 13.5 if i==0 else (-13.5 if i==2 else 0.0)
        })
    return result

func set_focus(index: int) -> void:
    if active_index==index:return
    active_index = index
    for i in range(frames.size()):
        var mat := (frames[i].material_override as StandardMaterial3D)
        mat.emission_energy_multiplier = 1.8 if index==i else 0.42
