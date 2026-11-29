extends Node3D
# AF-RANGE-VIS-005: cliff strata + batched distant scenery; collision-free dressing.
# No hero assets, network textures or source map collisions changed.
var quality := "low"
var triangles := 0
var instances := 0
var draw_nodes := 0
var noise := FastNoiseLite.new()

func get_stats() -> Dictionary:
    return {
        "quality": quality,
        "triangles": triangles,
        "instances": instances,
        "draw_nodes": draw_nodes,
        "visual_only": true
    }

func terrain_height(x: float,z: float) -> float:
    var t: float = clampf((absf(x)-7.8)/14.0,0.0,1.0)
    return -6.15+5.0*t+(0.16+0.34*t)*noise.get_noise_2d(x*1.3,z*1.3)

func vertex(side: float, band: int, band_count: int, row: int, row_count: int) -> Vector3:
    var ratio: float = float(band)/float(band_count)
    var x: float = float(side)*(7.8+14.0*ratio)
    var z: float = -13.5+24.0*float(row)/float(row_count)
    var y: float = terrain_height(x,z)
    return Vector3(x,y,z)

func cliff(name: String, side: float, bands: int, rows: int) -> void:
    var builder := SurfaceTool.new()
    builder.begin(Mesh.PRIMITIVE_TRIANGLES)
    var tint := Color("77718b")
    var cave := Color("353b55")
    for z in range(rows):
        for b in range(bands):
            var a: Vector3 = vertex(side,b,bands,z,rows)
            var c: Vector3 = vertex(side,b+1,bands,z,rows)
            var d: Vector3 = vertex(side,b,bands,z+1,rows)
            var e: Vector3 = vertex(side,b+1,bands,z+1,rows)
            var slab_tint: Color = tint.lerp(cave,0.12+0.25*noise.get_noise_2d(float(b)*3.0,float(z)*2.0))
            if (b+z)%5==0:
                slab_tint = slab_tint.lerp(Color("9b7b91"),0.18)
            var order: Array = [a,d,c,c,d,e] if side>0.0 else [a,c,d,c,e,d]
            for point in order:
                builder.set_color(slab_tint)
                builder.add_vertex(point)
    builder.generate_normals()
    var mesh_data: ArrayMesh = builder.commit()
    var mat := StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo = true
    mat.roughness = 0.94
    mat.metallic = 0.01
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    var view := MeshInstance3D.new()
    view.name = name
    view.mesh = mesh_data
    view.material_override = mat
    view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(view)
    triangles += bands*rows*2
    draw_nodes += 1

func multi(name: String, mesh_data: Mesh,mat: StandardMaterial3D,transforms: Array[Transform3D]) -> void:
    var set := MultiMesh.new()
    set.transform_format = MultiMesh.TRANSFORM_3D
    set.mesh = mesh_data
    set.instance_count = transforms.size()
    for i in range(transforms.size()):
        set.set_instance_transform(i,transforms[i])
    var view := MultiMeshInstance3D.new()
    view.name = name
    view.multimesh = set
    view.material_override = mat
    view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(view)
    instances += transforms.size()
    draw_nodes += 1

func build(tier: String) -> void:
    quality = tier
    noise.seed = 24819
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.frequency = 0.16
    var bands: int = 6 if quality=="low" else 10
    var rows: int = 20 if quality=="low" else 48
    cliff("CliffWest",-1.0,bands,rows)
    cliff("CliffEast",1.0,bands,rows)
    var rng := RandomNumberGenerator.new()
    rng.seed = 779133
    var float_shapes: Array[Transform3D] = []
    var crags: int = 3 if quality=="low" else 4
    for i in range(crags):
        var direction: float = 1.0 if i%2==0 else -1.0
        var pos := Vector3(direction*(17.5+float(i)*3.4),8.4+float(i)*1.3,-40.0-float(i)*2.4)
        var basis := Basis(Vector3.UP,float(i)*0.73)
        basis = basis.scaled(Vector3(1.0+0.15*float(i),0.55,0.85+0.10*float(i)))
        float_shapes.append(Transform3D(basis,pos))
    var floating := CylinderMesh.new()
    floating.radial_segments = 5
    floating.height = 2.4
    floating.top_radius = 2.1
    floating.bottom_radius = 1.0
    var stone := StandardMaterial3D.new()
    stone.albedo_color = Color("5c6179")
    stone.roughness = 0.91
    stone.metallic = 0.02
    multi("FloatingCrags",floating,stone,float_shapes)
    var plant_shapes: Array[Transform3D] = []
    var plants: int = 28 if quality=="low" else 64
    for i in range(plants):
        var side: float = 1.0 if i%2==0 else -1.0
        var x: float = side*rng.randf_range(12.0,21.5)
        var z: float = rng.randf_range(-13.2,9.8)
        var y: float = terrain_height(x,z)+0.40
        var basis := Basis(Vector3.UP,rng.randf_range(0.0,TAU))
        var scale: float = rng.randf_range(0.45,0.95)
        basis = basis.scaled(Vector3(scale,scale*0.75,scale))
        plant_shapes.append(Transform3D(basis,Vector3(x,y,z)))
    var sprig := SphereMesh.new()
    sprig.radius = 0.42
    sprig.height = 0.92
    sprig.radial_segments = 6
    sprig.rings = 3
    var lavender := StandardMaterial3D.new()
    lavender.albedo_color = Color("746088")
    lavender.roughness = 0.88
    lavender.metallic = 0.03
    multi("ShrubClusters",sprig,lavender,plant_shapes)
    print("AF_TERRAIN_DEPTH ",JSON.stringify(get_stats()))
