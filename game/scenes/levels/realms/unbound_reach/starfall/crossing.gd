extends "../terrain.gd"
## Starfall Crossing. The map and the bots share the same route centres.
const Display := preload("res://scripts/ui/reach_display.gd")
const City := preload("../reach_citadel.gd")
const Detail := preload("../reach_architecture.gd")
const AURAS := [Color("36dbff"),Color("ff526e"),Color("ffcd66")]
const WARD_RADIUS := 5.5
const COURT := 11.5
const BASE := 8.5
const GARDEN := 6.
const GALLERY := 7.
@export_enum("Starfall Crossing","Vesper Crown") var arena := 0
const ARENAS := ["Starfall Crossing","Vesper Crown"]
const PATHS := ["res://scenes/levels/realms/unbound_reach/starfall/starfall.tscn",
	"res://scenes/levels/realms/unbound_reach/starfall/vesper.tscn"]
const GATE := 4.6

func gate(team: int) -> Vector3:
	return Vector3(0,0,18.4 if team==0 else -18.4)

var stops := {}
var city := City.new()
var detail := Detail.new()
var halo: Node3D
var lamp := OmniLight3D.new()
var beacon: Node3D
var ward_color := -1
var court_light := preload("court_light.gd").new()

func update_ward(clock_state, delta: float) -> void:
	court_light.refresh(self,clock_state,delta)

func home(team: int) -> Vector3:
	return Vector3(0,0,(33. if arena else 26.)*(1. if team==0 else -1.))

func wing(side: int, team: int) -> Vector3:
	if arena: return Vector3(21.*side,1.65,23.*signf(home(team).z))
	return Vector3(side*17,0,home(team).z/26.*17.)

func gallery(side: int) -> Vector3:
	if arena: return Vector3(27.*side,4.25,0.)
	return Vector3(24*side,3.6 if side < 0 else 1.8,0.)

func route(team: int, flank: int, lane: int) -> Array[Vector3]:
	var z := signf(home(team).z)
	var path: Array[Vector3] = []
	if flank:
		path.append(wing(flank,team))
		path.append(gallery(flank))
		path.append(Vector3(flank*9.6,0,0))
	else:
		if arena: path.append(Vector3(2.12*lane,0,z*25.))
		path.append(Vector3(2.12*lane,0,z*19.))
		path.append(Vector3(2.12*lane,0,z*11.))
		path.append(Vector3(.96*lane,0,z*5.))
	path.append(Vector3(2.5*flank,0,z*2.45))
	return path

func _span(a: Vector3, ar: float, b: Vector3, br: float, width: float) -> void:
	var dir := (b-a)*Vector3(1,0,1)
	dir = dir.normalized()
	# Inset each tread so even the outside edge meets the curved lip.
	# Start sloped spans outside the high lip so the crest clears its
	# vertical collider before the capsule reaches the top.
	var inset_a := .12 if a.y > b.y else 1.28
	var inset_b := .12 if b.y > a.y else 1.28
	bridge(a+dir*(ar-inset_a),b-dir*(br-inset_b),width)

func _cover(at: Vector3, width: float, height: float, turn: float) -> void:
	var p := at + Vector3.UP*height*.5
	var wall := box("GildedCover",p,Vector3(width,height,1.14),STONE)
	wall.rotation.y = turn
	var cap := box("ArcCap",at+Vector3.UP*height,Vector3(width+.13,.16,1.27),GOLD,false)
	cap.rotation.y = turn
	city._place("Reliquary",at+Vector3.UP*(height+.07),.59,turn)

func _sanctuary(team: int) -> void:
	var at := home(team)
	var sign_z := signf(at.z)
	var tint: Color = AURAS[team]
	island(at,BASE,24.,Color("332444"),Surface.OBSIDIAN)
	ring(at+Vector3.UP*.06,4.25,.078,tint)
	ring(at+Vector3.UP*.06,8.15,.08,GOLD)
	city._pool(at+Vector3.UP*2.,tint,8.4)
	if not arena: _cover(Vector3(0,0,sign_z*15.2),2.,2.35,0.)
	for side in [-1,1]:
		for i in 3:
			var p := at+Vector3(side*(7.1-i*1.28),0,sign_z*(.9+i*2.55))
			city._place("Corinth",p,1.3)
			city._place("Nightbloom",p+Vector3(-side*.68,0,0),1.4)
			box("PierShaft",p+Vector3.UP*2.35,Vector3(.8,4.7,.8),STONE)
		city._place("Reliquary",at+Vector3(side*4.6,0,-sign_z*6.2),1.26)
		city._place("Belfry",at+Vector3(side*11,-6,sign_z*15),1.57)
		var p := wing(side,team)
		_span(at,BASE,p,GARDEN,5.4)
		island(p,GARDEN,18.,Color("6e9473"))
		ring(p+Vector3.UP*.06,5.65,.085,tint)
		_cover(p+Vector3(side*3.2,0,sign_z*1.4),3.,1.46,-side*sign_z*.8)
		city._place("Nightbloom",p+Vector3(0,0,sign_z*4.7),1.22)
		_span(p,GARDEN,gallery(side),GALLERY,5.4)
		stops[["A","B","C","D"][team*2+int(side>0)]] = p
	city._place("Rosette",at+Vector3(0,5,sign_z*7.6),1.18)
	_cover(at+Vector3(0,0,sign_z*7.35),6.,2.5,0.)
	if arena: _gatehouse(team,at)
	else: _span(at,BASE,Vector3.ZERO,COURT,7.5)

func _gatehouse(team: int, start: Vector3) -> void:
	# The high cloisters also have lateral ramps into a low staging court.
	var g := gate(team)
	var z := signf(start.z)
	island(g,GATE,22.,Color("66465d"),Surface.MASONRY)
	ring(g+Vector3.UP*.055,GATE-.22,.075,GOLD)
	_span(start,BASE,g,GATE,7.6)
	_span(g,GATE,Vector3.ZERO,COURT,7.)
	_cover(g,1.78,2.16,0.)
	for side in [-1,1]:
		_span(g,GATE,wing(side,team),GARDEN,4.65)
		var guard := start + Vector3(3.65*side,0,-z*5.1)
		_cover(guard,1.8,2.5,.35*side*z)
		city._place("Corinth",guard,1.78)
		city._place("Reliquary",guard+Vector3.UP*8.55,1.4)
		var pier := g+Vector3(side*3.04,0,z*2.47)
		box("PierShaft",pier+Vector3.UP*3.,Vector3(.79,6.,.79),STONE)
		city._place("Corinth",pier,1.43)
		city._place("Belfry",Vector3(side*15.4,-6.,z*13.8),1.57)
	box("ArchLintel",g+Vector3(0,6.46,z*2.47),Vector3(7.75,.6,1.2),STONE,false)
	city._place("Rosette",g+Vector3(0,7.96,z*2.47),.89)
	city._pool(g+Vector3.UP*3.,Color("ffae50"),6.)

func _gallery(side: int) -> void:
	var p := gallery(side)
	island(p,GALLERY,26.,Color("555d87"),Surface.MASONRY)
	ring(p+Vector3.UP*.06,6.46,.08,Color("f0af61"))
	_span(p,GALLERY,Vector3.ZERO,COURT,5.8)
	stops["Arch" if side<0 else "Rescue"] = p
	for z in [-1,1]:
		var tower := p+Vector3(3.84*side,0,z*3.4)
		city._place("Corinth",tower,1.5)
		box("PierShaft",tower+Vector3.UP*2.8,Vector3(.97,5.6,.97),STONE)
		_cover(p+Vector3(-side*3.55,0,z*3.1),2.6,1.35,PI*.5)
	city._place("Rosette",p+Vector3(4.1*side,5.4,0),.83,PI*.5)
	city._pool(p+Vector3(2.*side,1.6,0),Color("d26aff") if side<0 else Color("57ffd3"),8.)

func _court() -> void:
	island(Vector3.ZERO,COURT,26.,Color("615b78"),Surface.MARBLE)
	ring(Vector3.UP*.05,COURT-.3,.09,GOLD)
	for x in [-1,1]:
		for z in [-1,1]:
			if arena: _cover(Vector3(x*6.85,0,z*4.1),3.3,1.56,-x*z*.4)
			else: _cover(Vector3(x*5.17,0,z*5.17),4.1,2.15,-x*z*.7854)
			var corner := Vector3(x*7.34,0,z*7.34)
			city._place("Corinth",corner,1.34)
			city._place("Nightbloom",corner+Vector3(-x*.94,0,0),1.16)
			box("PierShaft",corner+Vector3.UP*2.7,Vector3(.93,5.4,.93),STONE)
			city._pool(corner+Vector3.UP*1.8,Color("ff9c5d"),5.)
	halo = ring(Vector3.UP*.085,WARD_RADIUS,.092,GOLD)
	ring(Vector3.UP*.06,WARD_RADIUS-.29,.09,GOLD)
	ring(Vector3.UP*.05,1.62,.035,GOLD)
	beacon = shard(Vector3.UP*4.3,.6,1.7,GOLD,true)
	for i in 8:
		var a := TAU*i/8.
		shard(Vector3(cos(a)*1.48,5.08,sin(a)*1.48),.105,.52,GOLD,true)
	ring(Vector3.UP*5.34,1.55,.038,GOLD)
	lamp.omni_range = 8.3
	lamp.light_energy = 2.3
	lamp.position = Vector3.UP*3.6
	add_child(lamp)
	paint_ward(2)

func paint_ward(team: int) -> void:
	if team == ward_color: return
	ward_color = team
	lamp.light_color = AURAS[team]
	for node: MeshInstance3D in [halo,beacon]:
		node.material_override = material(AURAS[team],true)

func build_crossing() -> void:
	scenery.seed = 9237
	world_effects()
	add_child(city)
	add_child(detail)
	_court()
	if arena:
		var env: Environment = $ValleyAtmosphere.environment.duplicate()
		env.fog_light_color = Color("e09a83")
		env.fog_density = .0075
		$ValleyAtmosphere.environment = env
		$Sun.light_color = Color("ffe1b5")
		$Sun.rotation_degrees = Vector3(-33.,47.,0.)
		$ValleyFill.light_color = Color("baa0ff")
		# Suspended double corona with inward-facing tracery.
		for level in 2:
			ring(Vector3.UP*(10.6+level*1.3),9.58-level*.5,.125,GOLD)
		for i in 12:
			var angle := i*TAU/12.
			var at := Vector3(sin(angle)*9.25,10.5,cos(angle)*9.25)
			city._place("Corinth",at,.58+.24*(i%2),angle)
			city._place("Rosette",at+Vector3.UP*1.3, .56,angle)
			shard(at+Vector3.UP*(3.7+1.15*(i%2)),.43,1.57,Color("ffbf73"),true)
	for i in 2:
		_sanctuary(i)
	for side in [-1,1]:
		_gallery(side)
		for j in 10:
			var p := Vector3(side*(14+j*5),-6-j%3,-80+cos(j)*6)
			city._place("Belfry",p,1.6+.67*cos(j*1.87))
			city._place("Belfry",Vector3(p.x,-10,78+sin(j)*7),1.36)
		for j in 6:
			city._place("Belfry",Vector3(side*(54+sin(j)*5),-10,j*13-34),1.32+.56*sin(j))
	for span in spans:
		for side in [-1,1]:
			city._place("Reliquary",span.frame*Vector3(side*span.width*.5,.25,0),.61)
	var blossoms := []
	var banners := []
	for team in 2:
		var start := home(team)
		var z := signf(start.z)
		for side in [-1,1]:
			city.scatter_garden(wing(side,team),GARDEN,blossoms)
			var arch := start+Vector3(4.45*side,0,z*6.)
			var frame := Basis(Vector3.UP,0. if team==1 else PI).scaled(Vector3(1.58,3.75,1.))
			banners.append(Transform3D(frame,arch+Vector3(0,5.45,-z*.55)))
			for n in 3:
				var p := start+Vector3(side*(6.2+n*2.1),-4.+n*1.6,z*(11.+n*2.8))
				city._place("Belfry",p,1.+n*.24)
			var flank := Vector3(7.34*side,0,z*7.34)
			city._place("Rosette",flank+Vector3.UP*7.23,.58,atan2(-side,-z))
			var drop := Basis(Vector3.UP,atan2(-side,-z)).scaled(Vector3(1.34,2.8,.98))
			banners.append(Transform3D(drop,flank+Vector3(-side*.55,5.71,-z*.55)))
	city.plant(blossoms)
	detail._instances("Banners",Parts.mesh("Drape"),banners,detail._animated(preload("../reach_brocade.gdshader")))
	city._bake(true)
	add_child(court_light)
	court_light.setup(self)
	preload("../reach_clusters.gd").place(self,"Cliffs",Parts.mesh("Basalt"),cliffs,
		surface_material(Color("484262"),Surface.CLIFF),32.,false)
	detail._instances("Waterfalls",Parts.mesh("Falls"),falls,detail._animated(preload("../reach_cascade.gdshader")))
	$Sun.directional_shadow_max_distance = [48.,32.,19.][Display.graphics]
	if Display.graphics == Display.Graphics.PERFORMANCE:
		$Sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
