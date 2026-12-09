extends Node3D
## Actual Godot rendering demo with owner ThornDell original mesh. NOT gameplay.
const SOURCE := "res://assets/ThornDell_Original_Meshy_19a785.glb"
var camera: Camera3D
var shield: Node3D
var poison: Node3D
var aura: Node3D
var state_label: Label
var elapsed := 0.0
var mode := -1
var manual := false
const MODES := ["ORIGINAL 4.28M-TRI MODEL", "ROOT BULWARK • VISUAL EFFECT", "VENOM FIELD • VISUAL EFFECT", "GUARD AURA • VISUAL EFFECT"]

func material(c: Color, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.73
	if glow:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.emission_enabled = true
		m.emission = Color(c.r, c.g, c.b)
		m.emission_energy_multiplier = 1.0
	return m

func block(parent: Node3D, pos: Vector3, size: Vector3, col: Color) -> void:
	var n := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	n.mesh = m
	n.material_override = material(col)
	n.position = pos
	parent.add_child(n)

func glowball(parent: Node3D, pos: Vector3, radius: float, col: Color) -> void:
	var n := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2
	sphere.radial_segments = 10
	sphere.rings = 6
	n.mesh = sphere
	n.material_override = material(col, true)
	n.position = pos
	parent.add_child(n)

func loop(parent: Node3D, pos: Vector3, r: float, col: Color) -> void:
	var n := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = r-0.08
	torus.outer_radius = r
	torus.rings = 30
	torus.ring_segments = 7
	n.mesh = torus
	n.material_override = material(col, true)
	n.position = pos
	parent.add_child(n)

func label(ui: Control, text: String, pos: Vector2, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	ui.add_child(l)
	return l

func _ready() -> void:
	var packed = load(SOURCE)
	if not packed is PackedScene:
		push_error("Original ThornDell model not imported")
		get_tree().quit(2)
		return
	var hero: Node3D = (packed as PackedScene).instantiate() as Node3D
	hero.name = "ThornDell_Meshy_Original_19a785"
	hero.position.y = 1.96
	hero.scale = Vector3.ONE * 2.05
	add_child(hero)
	print("THORNDELL_HIGH_POLY_MODEL_LOADED: 4282582 triangles; 0 source animations")
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025,0.027,0.062)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.57,0.69,0.69)
	env.ambient_light_energy = 0.7
	var sky := WorldEnvironment.new()
	sky.environment = env
	add_child(sky)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 43
	add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40,-35,0)
	sun.light_color = Color(0.94,0.98,1)
	sun.light_energy = 1.25
	add_child(sun)
	for i in range(2):
		var light := OmniLight3D.new()
		light.position = Vector3(-3.5 if i==0 else 4.0,4,-2 if i==0 else 2)
		light.light_color = Color(0.48,1,0.42) if i==0 else Color(0.36,0.64,1)
		light.light_energy = 1.5
		light.omni_range = 12
		add_child(light)
	var base := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 5
	disc.bottom_radius = 5.1
	disc.height = 0.48
	base.mesh = disc
	base.position.y = -0.29
	base.material_override = material(Color(0.12,0.13,0.16))
	add_child(base)
	loop(self,Vector3(0,0.02,0),4.5,Color(0.34,0.78,0.40))
	loop(self,Vector3(0,0.03,0),4.1,Color(0.13,0.36,0.44))
	shield = Node3D.new()
	shield.position = Vector3(-2.8,0,0.6)
	add_child(shield)
	for i in range(7):
		var height := 1.0 + float(i%3)*0.2
		var x := (float(i)-3.0)*0.40
		block(shield,Vector3(x,height*0.5,0),Vector3(0.29,height,0.4),Color(0.25,0.21,0.12))
		glowball(shield,Vector3(x,height,0),0.1,Color(0.35,1.0,0.2))
	poison = Node3D.new()
	poison.position = Vector3(2.8,0,-0.5)
	add_child(poison)
	for radius in [1.3,1.0,0.65]:
		loop(poison,Vector3(0,0.08,0),radius,Color(0.29,0.94,0.14))
	for i in range(11):
		var a := float(i)*TAU/11.0
		glowball(poison,Vector3(cos(a)*0.90,0.2,sin(a)*0.90),0.08,Color(0.28,0.96,0.17))
	aura = Node3D.new()
	add_child(aura)
	for i in range(3):
		loop(aura,Vector3(0,0.3+float(i)*0.22,0),2.5+float(i)*0.35,Color(0.2,0.65,0.98))
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var control := Control.new()
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(control)
	var banner := ColorRect.new()
	banner.color = Color(0.016,0.02,0.05,0.88)
	banner.size = Vector2(1152,82)
	control.add_child(banner)
	label(control,"AETHERFALL  •  REALMS COLLIDE  /  HORIZEN ENGINE",Vector2(24,10),22,Color(0.83,0.87,1))
	label(control,"THORNDELL — THE VENOMROOT",Vector2(24,45),20,Color(0.39,1,0.48))
	state_label = label(control,"",Vector2(24,535),19,Color(0.88,0.96,1))
	label(control,"NATIVE GODOT 4.7 • ORIGINAL MESHY GLB • SCRIPTED VFX ONLY",Vector2(24,570),14,Color(0.68,0.79,0.9))
	label(control,"Static visual demo, not playable combat or a phone FPS benchmark",Vector2(24,599),13,Color(0.8,0.70,0.77))
	_set_mode(0)
	print("AETHERFALL_THORNDELL_NATIVE_VISUAL_DEMO_READY")

func _set_mode(i: int) -> void:
	mode = i
	shield.visible = i==1 or i==3
	poison.visible = i==2 or i==3
	aura.visible = i==3
	if state_label: state_label.text = MODES[i]

func _process(delta: float) -> void:
	elapsed += delta
	if not manual:
		var i := int(elapsed/0.66)%4
		if i!=mode: _set_mode(i)
	var a := 0.48+elapsed*0.12
	camera.position = Vector3(sin(a)*8.9,3.7,cos(a)*8.9)
	camera.look_at(Vector3(0,2.05,0))
	if poison: poison.rotation.y = elapsed*0.15
	if aura: aura.scale = Vector3.ONE*(1.0+0.03*sin(elapsed*3.0))

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_1,KEY_2,KEY_3,KEY_4]:
			manual = true
			_set_mode(e.keycode-KEY_1)
		elif e.keycode == KEY_0: manual = false
		elif e.keycode == KEY_ESCAPE: get_tree().quit()
