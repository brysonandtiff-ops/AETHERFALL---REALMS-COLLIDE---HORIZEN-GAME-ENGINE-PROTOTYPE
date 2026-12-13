extends Node3D
## Visual-only seeded scenery. The static environment owns the only Sky resource.
const Surface := preload("res://scenes/levels/realms/unbound_reach/terrain.gd").Surface
var rng := RandomNumberGenerator.new()
var groups := {}
var meshes := {}

const Clusters := preload("reach_clusters.gd")
const Parts := preload("reach_parts.gd")

func batch(key: String, part: String, color: Color, kind: int = Surface.CLIFF) -> void:
	var mat: Material = get_parent().surface_material(color,kind) if kind >= 0 else null
	meshes[key] = [Parts.mesh(part),mat]
	groups[key] = []

func put(key: String, p: Vector3, size: Vector3, yaw: float = 0.0, lean: float = 0.0) -> void:
	var basis3 := Basis(Vector3.UP,yaw)*Basis(Vector3.FORWARD,lean)*Basis.from_scale(size)
	groups[key].append(Transform3D(basis3,p))

func tree(p: Vector3, s: float) -> void:
	put("Bark",p+Vector3.UP*s*.44,Vector3(s*.79,s*.96,s*.79),s)
	for j in range(3):
		var v := Vector3(cos(j*2.1)*s*.28,s*(0.85+j*.125),sin(j*2.1)*s*.28)
		put("Canopy",p+v,Vector3(s*.93,s*.48,s*.72),2.4*j)

func _ready() -> void:
	call_deferred("build")

func build() -> void:
	var w = get_parent()
	batch("Cliff","Escarpment",Color("515477"))
	batch("Strata","Escarpment",Color("746485"))
	batch("Spur","Ridge",Color("373352"))
	batch("BrokenBed","Escarpment",Color("505c5f"),Surface.GROUND)
	batch("Bark","Wildwood",Color.WHITE,-1)
	batch("Canopy","Blossom",Color.WHITE,-1)
	const Settings := preload("res://scripts/ui/reach_display.gd")
	if Settings.graphics != Settings.Graphics.PERFORMANCE:
		var leaves := ShaderMaterial.new()
		leaves.shader = preload("plum_canopy.gdshader")
		leaves.set_shader_parameter("wind",0. if Settings.reduced else 1.)
		meshes.Canopy[1] = leaves
	batch("Goldstone","Escarpment",Color("716487"))
	batch("Pinnacle","Ridge",Color("757ca4"))
	rng.seed = 240177
	for i in range(18):
		var x := (1.0 if i%2==0 else -1.0)*rng.randf_range(67.0,105.0)
		var p := Vector3(x,rng.randf_range(-7.0,7.0),-101.0+floorf(i/2.0)*17.0)
		var r := rng.randf_range(7.5,16.0)
		for j in range(5):
			var a := j*2.40
			var v := p+Vector3(cos(a)*r*.56,rng.randf_range(-1.,1.),sin(a)*r*.53)
			var depth := rng.randf_range(10.0,25.0)
			put("Cliff",v-Vector3.UP*depth*.5,Vector3(r,depth,r*.8),a)
			put("Strata",v-Vector3.UP*2.2,Vector3(r*1.01,1.2,r*.82),a)
			put("BrokenBed",v+Vector3.UP*.12,Vector3(r*1.02,.95,r*.85),a)
			put("Spur",v-Vector3.UP*(depth*.74),Vector3(r*.4,depth*.56,r*.30),a,.16)
			if j%2==0: tree(v+Vector3.UP*.58,rng.randf_range(1.5,3.6))
		if i%3==0:
			put("Goldstone",p+Vector3.UP*2.5,Vector3(2.2,5.0,2.1),0.3)
			put("Pinnacle",p+Vector3.UP*6.65,Vector3(1.9,3.4,1.8),0.3)
	for key in ["A","B","C","D","Arch","Rescue"]:
		var p: Vector3 = w.stops[key]
		var dir := Vector3(p.x,0,p.z).normalized()
		var side := Vector3(-dir.z,0,dir.x)
		var radius := 10.7 if key=="Rescue" else (7.0 if key=="Arch" else 5.8)
		for k in range(3): tree(p+dir*(radius-.4)+side*(k-1)*1.6,rng.randf_range(1.2,2.2))
	# Two ridgelines, each with broken shoulders. Leave space around the north halo.
	for k in range(40):
		var a := TAU*k/40.0
		var ray := Vector3(cos(a),0,sin(a))
		var height := rng.randf_range(29.0,79.0)
		var base := ray*rng.randf_range(190.0,223.0)-Vector3.UP*37
		for j in range(4):
			var h := height*(1.0 - 0.15*j)
			var center := base+Vector3.UP*h*0.5+ray.cross(Vector3.UP)*j*8.5
			put("Spur",center,Vector3(78-j*13,h,56-j*9),a,rng.randf_range(-0.48,0.48))
		var foothill := ray*147.0-Vector3.UP*19.0
		put("Spur",foothill,Vector3(79.0,height*0.78,62.0),a,-0.16)
	for key: String in groups:
		# One valley-wide AABB used to pull both ridgelines and every tree
		# into the frustum, even when looking straight at a garden wall.
		var trees := key in ["Canopy","Bark"]
		var cell := 58. if key == "Spur" else 36.
		Clusters.place(self,key,meshes[key][0],groups[key],meshes[key][1],cell,trees)
