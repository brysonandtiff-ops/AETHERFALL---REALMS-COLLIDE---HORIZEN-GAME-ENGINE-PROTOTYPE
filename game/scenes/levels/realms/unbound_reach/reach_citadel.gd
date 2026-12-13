extends Node3D
## Visual instances only. Coordinates are in metres from the original navigation deck.
const Parts := preload("reach_parts.gd")
const KIT := preload("res://assets/worlds/realms/Citadel.glb")
const UP := Vector3.UP
var batches := {}
var camera: Camera3D

func _place(part: String, p: Vector3, scale_by := 1.0, turn := 0.0) -> void:
	if not batches.has(part):
		batches[part] = []
	batches[part].append(Transform3D(Basis(UP,turn).scaled(Vector3.ONE*scale_by),p))

func _bake(in_valley := false) -> void:
	var kit := KIT.instantiate()
	for key in batches:
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		if key == "Nightbloom":
			instances.mesh = Parts.mesh("Waterlily")
		else:
			var source := kit.find_child(key,true,false) as MeshInstance3D
			assert(source != null, "Missing Citadel mesh " + key)
			instances.mesh = source.mesh
		# Separate spires on opposite horizons. The menu has only one skyline.
		if in_valley and key in ["Belfry", "Corinth", "Nightbloom"]:
			preload("reach_clusters.gd").place(self,key,instances.mesh,batches[key],null,
					96. if key == "Belfry" else 38.,key == "Corinth")
			continue
		instances.instance_count = batches[key].size()
		for i in instances.instance_count:
			instances.set_instance_transform(i,batches[key][i])
		var batch := MultiMeshInstance3D.new()
		batch.name = key
		batch.multimesh = instances
		if key in ["Belfry","Nightbloom","Rosette"]:
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)
	kit.free()
	batches.clear()

func _pool(point: Vector3, tint: Color, reach: float) -> void:
	var glow := OmniLight3D.new()
	glow.light_color = tint
	glow.light_energy = 2.1
	glow.omni_range = reach
	glow.omni_attenuation = 1.22
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 18.0
	glow.distance_fade_length = 9.0
	add_child(glow)
	glow.position = point

func scatter_garden(anchor: Vector3, radius: float, out: Array) -> void:
	for i in 24:
		var a := (i+.5)*TAU/24.
		# Keep the four bridge entrances clear.
		if minf(absf(cos(a)),absf(sin(a)))<.36: continue
		var pos := anchor+Vector3(cos(a),0,sin(a))*(radius-.53+sin(4.3*i)*.32)
		var frame := Basis(UP,a*7.).scaled(Vector3.ONE*(.68+.21*cos(i*2.2)))
		out.append(Transform3D(frame,pos))

func plant(transforms: Array) -> void:
	const Settings := preload("res://scripts/ui/reach_display.gd")
	if Settings.graphics==Settings.Graphics.PERFORMANCE: return
	var petals := ShaderMaterial.new()
	petals.shader = preload("reach_blossom.gdshader")
	petals.set_shader_parameter("motion",0. if Settings.reduced else 1.)
	preload("reach_clusters.gd").place(self,"RimOrchids",Parts.mesh("Waterlily"),transforms,petals,46.,false)

func furnish(world) -> void:
	for side: int in [-1,1]:
		_pool(Vector3(side*5.9,29.35,62),Color("ff9144"),5.6)
		_pool(Vector3(side*3,30.6,55.9),Color("b657ff"),5.5)
		_pool(Vector3(side*7.6,1.9,0),Color("73ceff"),6.8)
		_pool(world.STOPS.Rescue+Vector3(0,1.7,side*4),Color("57ffce"),5.7)
		for z: int in [55,62,69]:
			_place("Corinth",Vector3(side*9.9,28,z),1.17)
		for z: int in [59,66]:
			_place("Corinth",Vector3(side*(8.5 if z == 59 else 7.4),28,z),1.117)
		for z: float in [57.3,62.0,67.4]:
			_place("Reliquary",Vector3(side*6.64,28,z),1.18)
		for sign_x: int in [-1,1]:
			_place("Corinth",world.STOPS.Arch+Vector3(sign_x*1.76,0,side*5.5))
			_place("Nightbloom",world.STOPS.Arch+Vector3(sign_x*1.28,4.8,side*4.32),1.3)
		_place("Rosette",world.STOPS.Arch+Vector3(side*2.16,6.51,0),.71,PI/2)
		_place("Rosette",Vector3(side*9.72,31.43,62),1.29,PI/2)
		for i in 7:
			_place("Belfry",Vector3(side*(14+6*i),-8-2*(i%2),-111.0+sin(i)*6),1.38+.85*cos(i*2.31))
		for i in 4:
			_place("Belfry",Vector3(side*(20+4*i),4,86+sin(i)*4),1.46+.86*sin(i*2.38))
	for i in 8:
		var angle := TAU*(i+.5)/8
		var radial := Vector3(cos(angle),0,sin(angle))
		var pier := radial*13.85-radial.cross(UP)*1.5
		_place("Reliquary",pier+UP*(2.62+i%3*.6),.9)
		_place("Nightbloom",world.STOPS.Rescue+radial*10.05,1.49,angle)
		_place("Nightbloom",world.STOPS.Rescue+radial*10.21+radial.cross(UP)*1.09,.91,angle)
	var flowers := []
	for key in world.LOOKOUT_COLORS:
		var p: Vector3 = world.STOPS[key]
		scatter_garden(p,5.4,flowers)
		var out := Vector3(signf(p.x),0,signf(p.z)).normalized()
		for side: int in [-1,1]:
			_place("Reliquary",p+out*4.61+out.cross(UP)*side*2.88,1.13)
			_place("Nightbloom",p+out*5.13+out.cross(UP)*side*1.98,.82)
	for span in world.spans:
		if span.length < 5.0:
			continue
		for side: int in [-1,1]:
			_place("Reliquary",span.frame*Vector3(side*(span.width*.5+.032),.16,0),.53)
	plant(flowers)
	_bake(true)

func command_hall() -> void:
	var sky := Sky.new()
	var cloud := ShaderMaterial.new()
	cloud.shader = preload("reach_twilight.gdshader")
	sky.sky_material = cloud
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9784ec")
	env.ambient_light_energy = .72
	env.fog_enabled = true
	env.fog_light_color = Color("724aaf")
	env.fog_density = .018
	env.fog_sky_affect = 0
	var atlas := WorldEnvironment.new()
	atlas.environment = env
	add_child(atlas)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-32,-49,0)
	light.light_color = Color("ffb69b")
	light.light_energy = 1.81
	add_child(light)
	for i in range(-8,9):
		_place("Belfry",Vector3(i*5.1,-22,-39.0+sin(i*4.48)*7.0),1.35+.69*cos(i*2.16))
	for i in range(-4,5):
		_place("Belfry",Vector3(4.38*i+1.62,-14,-21.0+cos(i*4.7)*3),.89+.42*sin(i*2.68))
	for side: int in [-1,1]:
		_place("Corinth",Vector3(side*7,-3,-.7),2.28)
		_place("Reliquary",Vector3(side*5.7,-2,.22),1.65)
		_place("Nightbloom",Vector3(side*4.81,-2.06,1.71),1.5)
	_bake()
	camera = Camera3D.new()
	camera.fov = 57
	camera.position = Vector3(0,1.35,7.6)
	add_child(camera)
	pan(0.0)

func pan(time: float) -> void:
	camera.position.x = sin(time*.108)*1.61
	camera.look_at(Vector3(1.26,.83+sin(time*.17)*.62,-17))
