extends SceneTree
## AF-RANGE-002. The terrain owns all deck and bridge transforms and colliders.
## Export the fixed ornamental work in world space and attachment meshes in local space.
const Masonry := preload("res://scenes/levels/realms/unbound_reach/reach_masonry.gd")
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const GOLD := Masonry.GOLD
const LIGHT := Masonry.LIGHT
const INK := Masonry.INK
const SLATE := Masonry.SLATE
const IVORY := Masonry.IVORY
const VIOLET := Masonry.VIOLET
const AQUA := Masonry.AQUA
const LEAF := Color("25846b")
const MINT := Color("69ffd1")
var materials := []
var m := Masonry.new()
var flags: Array[Transform3D] = []
var motes: Array[Transform3D] = []
var crystals: Array[Transform3D] = []
var rng := RandomNumberGenerator.new()

# Offline compiler. This script is never instantiated by the level.
var shell := Node3D.new()
func _initialize() -> void:
	bake.call_deferred()

func bake() -> void:
	change_scene_to_file("res://scenes/levels/realms/unbound_reach/unbound_reach.tscn")
	await scene_changed
	for i in 4: await process_frame
	var w = current_scene
	shell.name = "Reliefs"
	root.add_child(shell)
	rng.seed = 8402
	for luminous in [false, true]:
		var mat := StandardMaterial3D.new()
		mat.resource_name = "Glass" if luminous else "Carving"
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.63
		if luminous:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		materials.append(mat)
	_hub(w)
	_academy()
	_bridges(w.spans)
	_arch(w.STOPS.Arch)
	_garden(w.STOPS.Rescue)
	for key in w.LOOKOUT_COLORS:
		_lookout(key, w.STOPS[key], w.LOOKOUT_COLORS[key])
	_sanctuary()
	_training()
	_rims(w.rims)
	var layout := {}
	for key in ["Banners","Pollen","SuspendedCrystals"]:
		var rows := []
		var transforms: Array = {"Banners":flags,"Pollen":motes,"SuspendedCrystals":crystals}[key]
		for t: Transform3D in transforms:
			rows.append([t.origin.x,t.origin.y,t.origin.z,t.basis.x.length(),t.basis.y.length(),t.basis.z.length(),t.basis.get_euler().y])
		layout[key] = rows
	var out := OS.get_environment("AF_RELIEF_OUTPUT")
	assert(out.is_absolute_path())
	var file := FileAccess.open(out.path_join("ReliefLayout.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(layout)+"\n")
	file.close()
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var result := doc.append_from_scene(shell,state)
	if result == OK:
		result = doc.write_to_filesystem(state,out.path_join("Reliefs.glb"))
	print("Reliefs ",shell.get_child_count()," result ",result)
	quit(result)

func _finish(label: String) -> void:
	m.finish(shell,label,materials)
	m = Masonry.new()

func _pillar(p: Vector3, h: float, r: float, tint: Color) -> void:
	m.rod(p, p+UP*h, r, tint, r*0.82, 8)
	for level: float in [0.08, 0.21, h-0.28, h-0.13]:
		m.rod(p+UP*level, p+UP*(level+0.12), r*1.21, GOLD if level > 0.12 else SLATE, r*1.25, 8)
	for i in 4:
		var delta := Vector3(cos(i*PI/2), 0, sin(i*PI/2))*r
		m.line(p+delta+UP*0.3, p+delta*0.84+UP*(h-0.2), r*0.063, GOLD)

func _banner(p: Vector3, width: float, height: float) -> void:
	m.line(p-X*width*0.62, p+X*width*0.62, 0.052, GOLD)
	flags.append(Transform3D(Basis.from_scale(Vector3(width, height, 1)), p))

func _rose(p: Vector3, u: Vector3, radius: float, tint: Color) -> void:
	m.band(p, radius, radius*0.054, LIGHT, u, UP, 48)
	m.band(p, radius*0.83, radius*0.023, GOLD, u, UP, 48)
	for i in 12:
		var angle := TAU*i/12
		var ray := u*cos(angle) + UP*sin(angle)
		var side := -u*sin(angle) + UP*cos(angle)
		var petal := p + ray*radius*0.54
		for sign_x: int in [-1,1]:
			var corner := petal + side*radius*0.12*sign_x
			m.face(p+ray*radius*0.24, corner, p+ray*radius*0.84, tint.darkened(0.24 if sign_x < 0 else 0.0), true)
		m.face(p+ray*radius*1.26, p+ray*radius*0.98+side*radius*0.07, p+ray*radius*0.98-side*radius*0.07, LIGHT, true)
	m.band(p, radius*0.23, radius*0.043, LIGHT, u, UP, 16)

func _hub(w) -> void:
	var hub: Vector3 = w.STOPS.Hub
	m.compass(hub + UP*0.023, 5.65, Color("734991"))
	for r: float in [6.85, 7.0, 9.7, 10.35]:
		m.band(hub+UP*0.02, r, 0.044, GOLD)
	for sign_x: int in [-1,1]:
		var side := X * sign_x
		for z: float in [55.0, 62.0, 69.0]:
			var p := Vector3(sign_x*9.9,28,z)
			_spire(p+UP*5.6, 4.7, 0.95, VIOLET)
		for z: float in [58.5,65.5]:
			var foot := Vector3(sign_x*9.9, 28.5, z)
			m.lancet(foot, Z, 3.18, 6.5, 0.22, INK)
			for j: int in [-1,0,1]:
				var center := foot + Z*2.05*j
				m.lancet(center, Z, 0.97, 5.78-absf(j)*1.4, 0.077, GOLD, Color("54246e") if j else Color("26457b"))
				_rose(center-side*0.12+UP*2.2, Z, 0.72, VIOLET if j else AQUA)
		for z: float in [59.0,66.0]:
			_banner(Vector3(sign_x*7.26,33.1,z+0.48),1.32,3.46)
		m.lancet(Vector3(sign_x*7.87,31,62.5), Z, 3.59, 2.6, 0.19, GOLD)
		m.line(Vector3(sign_x*7.0,33.27,55.7),Vector3(sign_x*7.0,33.27,68.6),0.09,GOLD)
	m.lancet(Vector3(0,30.88,66.45), X, 7.29, 5.0, 0.24, INK)
	for i in 4:
		var a := -PI+PI*(i*3+0.5)/12
		var frame := hub+Vector3(cos(a),0,sin(a))*11.9
		_pillar(frame,5.21,0.19,INK)
		m.gem(frame+UP*5.64, UP*0.56, 0.17, VIOLET)
	for x: float in [-6.25, -3.1, 0.0, 3.1, 6.25]:
		var rear := Vector3(x,28,74.8-0.05*x*x)
		_pillar(rear, 6.4, 0.42, INK)
		if x < 6.25:
			m.lancet(rear+UP*3.3+X*1.55, X, 1.55, 3.4, 0.13, GOLD)
		if x != 0:
			_banner(rear+UP*6.22-Z*0.54, 1.6, 4.3)
	if w.has_method("_rebuild_hub"):
		for i in w.hub_cards.size():
			_station(w.hub_cards[i], i)
	_motes(hub, 28, 7.4)
	_finish("ObsidianHall")

func _station(card: Node3D, index: int) -> void:
	var color: Color = [AQUA, Color("ff915c"), VIOLET, Color("fb67c3")][index]
	var p := card.position
	var u := card.basis.y
	var front := card.basis.z
	var crown := p+u*0.75
	m.lancet(crown, X, 1.33, 1.31, 0.073, INK)
	m.lancet(crown+front*0.044, X, 1.26, 1.22, 0.031, GOLD)
	var badge := crown + UP*0.45 + Z*0.16
	m.band(badge,0.332,0.025,GOLD,X,UP,24)
	if index == 0:
		m.band(badge,0.19,0.04,color,X,UP,20)
		m.gem(badge, UP*0.09, 0.052, LIGHT)
	elif index == 1:
		for i: int in [-1,0,1]:
			m.line(badge+X*i*0.13-UP*0.13,badge+X*i*0.13+UP*(0.24-absf(i)*0.11),0.039,color,true)
	elif index == 2:
		for i: int in [-1,1]:
			m.band(badge+X*i*0.083,0.13,0.034,color,X,UP,16)
	else:
		m.gem(badge, UP*0.26, 0.15, color)
	for side: int in [-1,1]:
		var anchor := p+X*.51*side-UP*1.18+Z*.29
		m.line(anchor,p+X*.87*side-UP*.49+Z*.06,.055,GOLD)
		m.line(p+X*1.30*side+UP*.76,p+X*1.25*side+UP*.22,.065,GOLD)
	m.gem(p+Vector3(0,-1.69,0.98),UP*0.44,0.205,color)

func _academy() -> void:
	m.compass(UP*0.018, 4.45, Color("55547c"))
	for radius: float in [5.05,8.4,8.51,12.56,13.18]:
		m.band(UP*0.019, radius, 0.045, Color("9b6936"), X, Z, 96)
	for i in 8:
		var angle := TAU*(i+0.5)/8
		var outward := Vector3(cos(angle),0,sin(angle))
		var side := outward.cross(UP)
		var center := outward*10.4
		# Inset ribs follow the existing 2.1 x 2.7 x 1.2 m cover.
		for scale: int in [-1,1]:
			var base := center+outward*scale*1.047
			m.lancet(base+UP*0.41,side,0.46,2.07,0.047,GOLD,SLATE)
			m.gem(base+UP*1.39+outward*scale*0.047,UP*0.61,0.18,AQUA)
			for height: float in [0.22,2.55]:
				var edge := center+side*scale*0.598+UP*height
				m.line(edge-outward,edge+outward,0.053,GOLD)
			var pier := outward*13.85-side*1.5
			var h := 2.67+i%3*0.6
			m.line(pier+outward*scale*0.36-side*0.36,pier+outward*scale*0.36-side*0.36+UP*h,0.06,GOLD)
			m.line(center+side*scale*0.592-UP*0.01,center+side*scale*0.592+UP*2.63,0.046,GOLD)
		m.rod(center+UP*2.67,center+UP*2.73,0.39,GOLD,0.29,8)
		for s: int in [-1,1]:
			m.line(outward*5.12+side*s*0.089+UP*0.022,outward*8.4+side*s*0.43+UP*0.022,0.017,GOLD,true)
	_finish("CrystalAcademy")

func _bridges(spans: Array) -> void:
	for span in spans:
		var frame: Transform3D = span.frame
		var w: float = span.width * 0.5
		var l: float = span.length * 0.5
		for s: int in [-1,1]:
			for offset: float in [0.13,0.33]:
				var p := Vector3(s*(w-offset),0.26,0)
				m.line(frame*(p-Z*l),frame*(p+Z*l),0.057 if offset<0.2 else 0.022,GOLD,true)
			var base := X*s*(w-0.09)-UP*0.31
			m.line(frame*(base-Z*l),frame*(base+Z*l),0.115,SLATE)
			if l < 2.0:
				continue
			var last := base-Z*l-UP*minf(4.5,l*0.48)
			m.line(frame*last,frame*(base-Z*l),0.16,SLATE)
			for i in range(1,13):
				var u := i/6.0-1.0
				var next := base+Z*l*u-UP*minf(4.5,l*0.48)*u*u
				m.line(frame*last,frame*next,0.15,Color("77708a"))
				if i % 2 == 0 and i != 6:
					m.line(frame*next,frame*(base+Z*l*u),0.096,GOLD)
				last = next
			for j in range(-int(l/2.2),int(l/2.2)+1):
				var p := frame*Vector3(s*(w-0.23),0.29,j*2.2)
				var start := Vector3(s*(w-.36),.259,j*2.2)
				var last_tip := start
				for k in range(1,15):
					var a := PI*k/14
					var tip := start+Vector3(-s*.47*sin(a),.0,.93*sin(a*2.))
					m.line(frame*last_tip,frame*tip,.016,LIGHT,true)
					last_tip = tip
				m.gem(p,frame.basis.z*0.24,0.071,LIGHT)
	for s: int in [-1,1]:
		var joint := Z*31*s+UP*0.025
		m.compass(joint,2.95,SLATE)
	_finish("GildedCrossings")

func _petal(root: Vector3, axis: Vector3, size: float, lift: float, tint: Color, glow: bool) -> void:
	var lateral := axis.cross(UP)
	var left := root
	var right := root
	var spine := root
	for j in range(1,5):
		var t := j/4.
		var w := sin(PI*t)*size*.262
		var tip := root + axis*t*size + UP*size*(lift*t*t + .12*sin(PI*t))
		var l := tip+lateral*w+UP*w*.38
		var r := tip-lateral*w+UP*w*.38
		var color := tint.darkened((1.-t)*.42)
		m.quad(left,l,tip,spine,color,glow)
		m.quad(spine,tip,r,right,color.darkened(.12),glow)
		left = l
		right = r
		spine = tip

func _vine(p: Vector3, length: float) -> void:
	var last := p
	var count := ceili(length*4)
	for i in count:
		var tip := p-UP*length*(i+1)/count + X*sin(i*1.7)*0.095
		m.line(last,tip,0.028,Color("355032"))
		var side := Vector3(cos(i*2.4),0,sin(i*2.4))
		_petal(last,side,.39,-.91,LEAF.lightened(0.08*(i%3)),false)
		if i%5 == 2:
			m.gem(tip+side*0.15,UP*0.071,0.042,LIGHT)
		last = tip

func _bloom(p: Vector3, size: float, tint: Color) -> void:
	for i in 12:
		var ray := Vector3(cos(i*TAU/12),0,sin(i*TAU/12))
		if i%2:
			_petal(p,ray,size,.51,tint,true)
		else:
			_petal(p,ray,size*.58,1.36,tint.lightened(.26),true)
			_petal(p-UP*.04,ray,size*1.24,.17,LEAF,false)
	m.gem(p+UP*size*0.22,UP*size*0.43,size*0.17,LIGHT)

func _arch(p: Vector3) -> void:
	for s: int in [-1,1]:
		var post := p+Z*s*5.5
		for j: int in [-1,1]:
			m.lancet(post+Z*j*0.51, X, 1.75, 3.96, 0.066, GOLD)
			m.lancet(p+X*j*1.96+UP*4.8,Z,5.51,3.91,0.29,SLATE)
			m.lancet(p+X*j*2.0+UP*4.91,Z,5.08,3.28,0.083,GOLD)
		m.rod(post+UP*4.8,post+UP*5.33,1.0,INK,0.62)
		m.gem(post+UP*6.4,UP*1.39,0.43,Color("82e1be"))
		_bloom(post+UP*4.97+X,0.76,MINT)
		for i in 6:
			_vine(post+X*2.05-Z*s*(i*0.4-0.4)+UP*4.83, rng.randf_range(0.7,3.7))
	for s: int in [-1,1]:
		var face := p+X*s*2.013+UP*4.4
		m.line(face-Z*5.6, face+Z*5.6,0.085,GOLD)
		for i in range(-4,5):
			m.gem(face+Z*i*1.04,UP*0.21,0.15,AQUA)
		for z: int in [-1,1]:
			var edge := p+Z*z*4.98+UP*3.84
			m.line(edge-X*2,edge+X*2,0.11,GOLD)
			m.line(edge+X*s*1.36,edge+X*s*1.36-Z*z*0.98,0.089,GOLD)
	_rose(p+UP*6.49, Z, 1.43, AQUA)
	var gate := p+Vector3(-4,2.15,1)
	for radius: float in [2.23,2.37]:
		m.band(gate,radius,0.064,GOLD,Z,UP,48)
	for i in 2:
		var corner := gate+Z*(i*2-1)*2.24-UP*2.15
		_bloom(corner,0.68,MINT)
		_vine(corner+UP*3.8,1.65)
	for i in 16:
		var theta := TAU*i/16
		var ray := Z*cos(theta)+UP*sin(theta)
		m.gem(gate+ray*2.29,ray*0.24,0.115,AQUA)
	for i in 14:
		_bloom(p+Vector3(rng.randf_range(-4.1,1.8),0.07,-3.21),rng.randf_range(0.2,0.52),Color("bc72ff"))
	_motes(gate,19,2.15)
	_finish("IvyGate")

func _garden(p: Vector3) -> void:
	for x: float in [-4.0,4.0]:
		for z: float in [-5.0,5.0]:
			var pad := p+Vector3(x,0.027,z)
			m.band(pad,1.31,0.87,Color("196368"))
			m.band(pad,1.53,0.12,Color("2c9290"))
			m.band(pad,1.82,0.033,MINT)
			m.band(pad,2.18,0.069,GOLD)
			for i in 7:
				var a := i*PI/6
				var out := Vector3(cos(a)*signf(x),0,sin(a)*signf(z))
				_bloom(pad+out*2.23,0.18+0.095*(i%3),MINT if i%2 else Color("ff94c8"))
	for s: int in [-1,1]:
		var screen := p+Vector3(6.51,0,3.6*s)
		for j: int in [-1,1]:
			var side := screen - X*(0.51+0.51*j)
			m.lancet(side+UP*0.19,Z,1.83,2.32,0.048,GOLD)
			_rose(side+UP*1.19,Z,0.88,MINT)
			m.line(screen+Z*j*2.06,screen+Z*j*2.06+UP*2.8,0.08,GOLD)
		for i in 5:
			_vine(screen+UP*2.8+Z*s*(1.93-i*0.31),rng.randf_range(0.46,1.9))
		for j in 6:
			_bloom(p+Vector3(9.6,0.085,s*(j+0.43)),0.48,MINT)
	for j in 3:
		var base := p+X*12.7+Z*(j-1)*3.73
		_pillar(base-UP*4.5,10.4-absf(j-1)*1.4,0.91,Color("355b5f"))
		_bloom(base+UP*(5.93-absf(j-1)*1.4),1.94,Color("45c796"))
		m.gem(base+UP*(7.26-absf(j-1)*1.4),UP*1.85,0.57,MINT)
	for k in 12:
		var a := (k+0.5)*TAU/12
		var ray := Vector3(cos(a),0,sin(a))
		var edge := p+ray*11.57
		for i in 5:
			var base := edge+ray.cross(UP)*(i-2)*0.49
			var length := .46+rng.randf()
			var height := rng.randf_range(.58,1.63)
			_petal(base,ray,length,height/length,LEAF,false)
			if i%2 == 1:
				_bloom(base,0.42,MINT if k%2 else Color("ff80cb"))
		_vine(edge+ray*0.56,2.85)
	_motes(p,45,10.3)
	_finish("RestorationGarden")

func _spire(p: Vector3, height: float, r: float, tint: Color) -> void:
	var crown := p+UP*height*0.58
	m.rod(p,crown,r,SLATE,r*0.9,8)
	m.rod(crown,crown+UP*height*0.035,r*1.2,GOLD,r*1.28,8)
	m.rod(crown+UP*height*0.035,p+UP*height,r*1.22,INK,0.0,8)
	m.gem(p+UP*height, UP*r*0.57, r*0.13, LIGHT)
	for i in 8:
		var a := TAU*i/8
		var ray := Vector3(cos(a),0,sin(a))
		var side := ray.cross(UP)*r*0.175
		var base := p+UP*height*0.19+ray*r
		var sill := base+UP*height*0.283
		m.quad(base-side,base+side,sill+side,sill-side,tint.darkened(0.19*(i%3)),true)
		var last := sill-side
		for j in range(1,9):
			var turn := PI*j/8
			var tip := sill-side*cos(turn)+UP*height*.062*sin(turn)
			m.face(sill,last,tip,tint,true)
			last = tip
		if i%2 == 0:
			m.line(crown+ray*r*1.22+UP*height*0.035,p+UP*height,0.058*r,GOLD)

func _lookout(key: String, p: Vector3, tint: Color) -> void:
	var out := Vector3(signf(p.x),0,signf(p.z)).normalized()
	var side := out.cross(UP)
	var at := p+out*8.65
	m.rod(at-UP*10.5,at,0.38,SLATE,3.62,7)
	m.rod(at,at+UP*0.31,3.65,GOLD,3.57,7)
	match key:
		"A":
			for s: int in [-1,1]:
				_spire(at+side*2.18*s,11.2,1.12,tint)
			_rose(at+UP*7.36,side,2.16,tint)
		"B":
			for i in range(-2,3):
				var ray := UP+side*0.26*i
				m.gem(at+ray*5.6,ray*(7.1-absf(i)*1.92),0.88,tint)
			m.band(at+UP*6.3,3.71,0.11,LIGHT,side,UP)
		"C":
			for s: int in [-1,1]:
				_pillar(at+side*s*2.38,8.1,0.49,SLATE)
			m.lancet(at+UP*8.1,side,2.43,2.85,0.48,GOLD)
			m.rod(at+UP*5.65,at+UP*8.45,1.54,GOLD,0.6,10)
			m.rod(at+UP*5.48,at+UP*5.76,1.78,tint,1.58,10,true)
			m.gem(at+UP*5.31,UP*0.92,0.42,tint)
		"D":
			for i in range(-3,4):
				var ray := UP*cos(i*0.34)+side*sin(i*0.34)
				var end := at+UP*2.8+ray*5.85
				m.rod(at,end,0.35,LEAF,0.087)
				m.gem(end,ray*1.85,0.58,tint)
			_rose(at+UP*4.8-out*0.59,side,2.39,tint)
	for i in 3:
		var post := p+out*(4.0-absf(i-1)*0.2)+side*(i-1)*2.7
		m.gem(post+UP*(4.05+i*1.1),UP*0.78,0.29,tint)
		_bloom(post-out*0.65+UP*0.10,0.55,tint)
	for i in 5:
		var offset := out*11.0+side*(i-2)*3.9
		crystals.append(Transform3D(Basis(UP,i),p+offset+UP*(2.0+(i%3)*3.73)))
	_motes(p+out*3.9,11,2.7)
	_finish("Lookout"+key)

func _sanctuary() -> void:
	var p := Vector3(0,1,-105)
	_spire(p,55,5.65,VIOLET)
	for i in 7:
		var a := TAU*i/7
		var ray := Vector3(cos(a),0,sin(a))
		var foot := p+ray*6.8
		_spire(foot+UP*11.9,16.5+3.7*(i%3),2.36,AQUA if i%2 else VIOLET)
		m.rod(foot+ray*1.91,foot+ray*1.91+UP*14.1,0.76,SLATE,0.58)
	for s: int in [-1,1]:
		for i in 3:
			var at := p+X*(13+9*i)*s+Z*(4-i*5)
			if i > 0:
				m.rod(at-UP*23,at,0.6,SLATE,5.0)
			_spire(at,32-i*6,3.1,VIOLET)
			m.lancet(at-X*s*4.5+UP*4.1,X,4.5,11.5,0.8,INK)
		var gate := p+X*s*4.84+Z*11
		_spire(gate,21.3,1.45,LIGHT)
		_banner(gate+UP*11+Z*1.56,2.45,7.2)
	m.lancet(p+Z*11,X,4.91,13,0.57,GOLD,Color("503697"))
	_rose(p+Z*11.6+UP*7.8,X,3.28,AQUA)
	var halo := p+UP*42-Z*7.2
	_rose(halo,X,16.8,VIOLET)
	m.band(halo,19,0.16,LIGHT,X,UP,96)
	_finish("NorthernSanctuary")

func _training() -> void:
	for i in 6:
		var ray := Vector3(cos(i*TAU/6),0,sin(i*TAU/6))
		var base := ray*0.77-UP*0.81
		m.rod(base,base+UP*1.22-ray*0.21,0.125,GOLD,0.043)
		m.gem(base+UP*1.27-ray*0.21,UP*0.26,0.082,MINT)
	m.rod(-UP*0.85,-UP*0.52,0.8,SLATE,0.56,8)
	m.rod(-UP*0.52,UP*0.022,0.17,Color("287c77"),0.435)
	m.rod(-UP*0.057,UP*0.039,0.456,GOLD,0.456)
	m.band(-UP*0.61,0.78,0.043,MINT,X,Z,24)
	m.band(UP*0.59,0.55,0.06,GOLD,X,Z,16)
	_finish("RecoveryCradle")
	for s: int in [-1,1]:
		m.rod(X*s*0.55-UP*0.84, X*s*0.55+UP,0.18,INK,0.25)
		m.line(X*s*0.55+UP*0.66+Z*0.37,-UP*0.38+Z*0.37,0.086,GOLD)
	m.gem(Z*0.38,UP*0.38,0.19,Color("ff623e"))
	_finish("WatchFrame")
	for i in 2:
		var side := Vector3(cos(i*PI/2),0,sin(i*PI/2))
		m.lancet(-UP*0.53,side,0.71,1.56,0.038,GOLD)
		m.gem(side*0.69,UP*0.23,0.097,AQUA)
	_finish("CourierCage")
	for i in 12:
		var out := Vector3(cos(i*TAU/12),0,sin(i*TAU/12))
		m.gem(out*1.75,UP*0.24,0.071,AQUA)
	m.band(UP*0.24,1.7,0.025,AQUA)
	_finish("ShieldSigil")

func _motes(p: Vector3, count: int, radius: float) -> void:
	for i in count:
		var a := rng.randf_range(0,TAU)
		var at := p+Vector3(cos(a),0,sin(a))*rng.randf_range(0.5,radius)+UP*rng.randf_range(0.44,3.6)
		motes.append(Transform3D(Basis.IDENTITY, at))

func _rims(rims: Array) -> void:
	for rim: Vector4 in rims:
		var p := Vector3(rim.x,rim.y,rim.z)
		var radius := rim.w
		for i in 48:
			var a := TAU*i/48
			var ray := Vector3(cos(a),0,sin(a))
			var end := Vector3(cos(a+TAU/48),0,sin(a+TAU/48))
			var start := p + ray*radius - UP*0.84
			var next := p + end*radius - UP*0.84
			m.quad(start, next, next-UP*0.61, start-UP*0.61, INK)
			m.line(start,next,0.067,GOLD)
			if i%4 == 2:
				m.gem(start-UP*0.61, UP*0.57, 0.17, VIOLET if p.x < 0 else AQUA)
			if i%4 == 1 and absf(p.x) > 20.0:
				_vine(start+UP*0.52,2.3+0.86*(i%3))
	_finish("IslandCornices")
