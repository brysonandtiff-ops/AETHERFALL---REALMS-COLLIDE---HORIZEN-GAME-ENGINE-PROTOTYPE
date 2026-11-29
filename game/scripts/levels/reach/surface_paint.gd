extends RefCounted
# AF-RANGE-VIS-004: deterministic tileable masonry. Generated once, shared across world meshes.
# Both textures are real Godot ImageTexture resources; no network or unlicensed image inputs.
var albedo_texture: ImageTexture
var normal_texture: ImageTexture
var normal_enabled := false
var texture_width := 0

func _init(low_quality := false) -> void:
    texture_width = 128 if low_quality else 256
    normal_enabled = not low_quality
    var noise := FastNoiseLite.new()
    noise.seed = 171104
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.frequency = 0.027
    noise.fractal_type = FastNoiseLite.FRACTAL_FBM
    noise.fractal_octaves = 3
    var pores := FastNoiseLite.new()
    pores.seed = 71103
    pores.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    pores.frequency = 0.22
    var image := Image.create(texture_width,texture_width,false,Image.FORMAT_RGBA8)
    var heights := PackedFloat32Array()
    heights.resize(texture_width*texture_width)
    for y in range(texture_width):
        var row: int = int(floor(float(y)*8.0/float(texture_width)))
        for x in range(texture_width):
            var column := float(x)*6.0/float(texture_width)+float(row%2)*0.5
            var xx := fposmod(column,1.0)
            var yy := fposmod(float(y)*8.0/float(texture_width),1.0)
            var mortar := xx<0.028 or xx>0.975 or yy<0.033 or yy>0.968
            var n := noise.get_noise_2d(float(x),float(y))
            var fine := pores.get_noise_2d(float(x),float(y))
            var grain: float = clampf(0.80+0.11*n+0.055*fine,0.53,0.98)
            if mortar: grain *= 0.50
            var index: int = y*texture_width+x
            heights[index] = grain
            image.set_pixel(x,y,Color(grain,grain*0.978,grain*0.935,1.0))
    image.generate_mipmaps()
    albedo_texture = ImageTexture.create_from_image(image)
    if normal_enabled:
        var normals := Image.create(texture_width,texture_width,false,Image.FORMAT_RGBA8)
        for y in range(texture_width):
            var up: int = posmod(y-1,texture_width)
            var down: int = (y+1)%texture_width
            for x in range(texture_width):
                var left: int = posmod(x-1,texture_width)
                var right: int = (x+1)%texture_width
                var dx: float = heights[y*texture_width+left]-heights[y*texture_width+right]
                var dy: float = heights[up*texture_width+x]-heights[down*texture_width+x]
                var n := Vector3(dx*2.4,dy*2.4,1.0).normalized()
                normals.set_pixel(x,y,Color(0.5+0.5*n.x,0.5+0.5*n.y,0.5+0.5*n.z,1.0))
        normals.generate_mipmaps()
        normal_texture = ImageTexture.create_from_image(normals)

func apply(surface: StandardMaterial3D) -> void:
    surface.albedo_texture = albedo_texture
    surface.uv1_triplanar = true
    surface.uv1_scale = Vector3(0.26,0.26,0.26)
    surface.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    surface.roughness = 0.86
    surface.metallic = 0.015
    if normal_enabled:
        surface.normal_enabled = true
        surface.normal_texture = normal_texture
        surface.normal_scale = 0.45
