extends Node3D
## Geometry only. Y is up, -Z is north. All walk surfaces have matching physics.
const Parts := preload("reach_parts.gd")
const SAND := Color("707a99")
const STONE := Color("525b79")
const LIMESTONE := Color("9694ae")
const DARK := Color("303953")
const MOSS := Color("587576")
const GOLD := Color("be9359")
const RED := Color("fa513c")
const VIOLET := Color("b366ec")
const GREEN := Color("56e38e")
const CYAN := Color("55daf5")
const STOPS := {"Hub": Vector3(0,28,62), "Arena": Vector3(0,0,0), "Arch": Vector3(-32,2,0), "Rescue": Vector3(33,6,0), "A": Vector3(-36,14,-32), "B": Vector3(36,12,-32), "C": Vector3(-36,8,32), "D": Vector3(36,10,32)}
const SURFACE_SHADER := preload("res://scenes/levels/realms/unbound_reach/reach_stone.gdshader")
enum Surface { MASONRY, CLIFF, GROUND, ALLOY, ARMOR, MARBLE, OBSIDIAN, BRIDGE }
const LOOKOUT_COLORS := {"A": Color("ff609f"), "B": Color("56d5ff"), "C": Color("ffb237"), "D": Color("46f5b1")}
var spans: Array[Dictionary] = []
var cliffs: Array[Transform3D] = []
var rims: Array[Vector4] = []
var falls: Array[Transform3D] = []
var materials := {}
var surface_materials := {}
var arena_stone: ShaderMaterial
var scenery := RandomNumberGenerator.new()

func material(c: Color, glow: bool = false) -> StandardMaterial3D:
	var key := c.to_html() + str(glow)
	if materials.has(key): return materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.27
	m.metallic = 0.28
	if glow:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.74
	materials[key] = m
	return m

const FINISHES := ["ashlar", "ashlar", "moss", "verdigris", "filigree", "marble", "onyx", "marble"]

func surface_material(tint: Color, kind: Surface) -> ShaderMaterial:
	var key := str(kind) + tint.to_html()
	if not surface_materials.has(key):
		var surface := ShaderMaterial.new()
		surface.shader = SURFACE_SHADER
		const Options := preload("res://scripts/ui/reach_display.gd")
		var wind := 0. if Options.reduced or Options.graphics == Options.Graphics.PERFORMANCE else 1.
		surface.set_shader_parameter("drift",wind)
		surface.set_shader_parameter("stone", tint)
		surface.set_shader_parameter("footings",preload("res://assets/textures/Reach/footings.png"))
		surface.set_shader_parameter("surface_kind", kind)
		for channel in ["color", "normal", "orm"]:
			var file := "res://assets/textures/Reach/%s_%s.png" % [FINISHES[kind],channel]
			surface.set_shader_parameter("detail_"+channel,load(file))
		surface_materials[key] = surface
	return surface_materials[key]

func piece(label: String, mesh: Mesh, pos: Vector3, col: Color, shape: Shape3D = null,
		glow: bool = false, dimensions := Vector3.ONE) -> Node3D:
	var view := MeshInstance3D.new()
	view.mesh = mesh
	view.scale = dimensions
	# Slender trim is already grounded by the supporting structure and baked
	# contact map. Avoid replaying subpixel inlays into the sun cascades.
	if label in ["CorniceTrim","PerchMarker","GlowingFlank","ObservationGlass",
			"InlaidTerminal","ArcCap","PedestalCheek","Beacon","HoloGlass","HorizonIsle"]:
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Keep the authored metalwork when applying metre-scale stone maps or a team colour.
	for slot in mesh.get_surface_count():
		var finish := mesh.surface_get_material(slot).resource_name
		if finish == "Moon limestone":
			var finish_kind := Surface.BRIDGE if label == "Causeway" else Surface.MASONRY
			view.set_surface_override_material(slot,surface_material(col,finish_kind))
		elif finish == "Aether" and glow:
			view.set_surface_override_material(slot,material(col,true))
	if not shape:
		view.name = label
		add_child(view, true)
		view.position = pos
		return view
	var body := StaticBody3D.new()
	body.name = label
	add_child(body, true)
	body.position = pos
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	body.add_child(view)
	return body

func box(label: String, p: Vector3, size: Vector3, c: Color, solid: bool = true, glow: bool = false) -> Node3D:
	var shape: BoxShape3D
	if solid:
		shape = BoxShape3D.new()
		shape.size = size
	var part := "Bastion"
	match label:
		"MedicalScreen": part = "Medical"
		"Causeway","ArchLintel","CeilingFlank","OverlookRoofWing","OverlookRearLintel": part = "Viaduct"
		"PierShaft","SanctumPier","ArcaneBayRib","Frame","PedestalCheek": part = "Pilaster"
		"Console","HeroTrialsConsole","WardenSentry": part = "Pulpit"
		"HoloCard": part = "Cartouche"
		"PierCornice","PierFoot","ArcCap","InlaidTerminal","CorniceTrim","ObservationSill": part = "Frieze"
		"PerchLedge","PerchMarker","HoloGlass": part = "Dais"
		"ShotTrace","GlowingFlank","Emitter","BrineBand": part = "Comet"
		"ObservationGlass": part = "Veil"
		"Beacon","Facing","Wreckage": part = "Moonstone"
	var body := piece(label,Parts.mesh(part),p,c,shape,glow,Vector3.ONE if part=="Medical" else size)
	if part == "Medical":
		body.get_child(1).material_override = surface_material(c,Surface.ALLOY)
	elif label == "PerchMarker":
		body.material_override = material(c,true)
	return body

func drum(label: String, p: Vector3, rad: float, height: float, c: Color, solid: bool = false) -> Node3D:
	var shape: CylinderShape3D
	if solid:
		shape = CylinderShape3D.new()
		shape.radius = rad
		shape.height = height
	var size := Vector3(rad*2,height,rad*2)
	var part := "Familiar"
	match label:
		"Deck":
			part = "Terrace"
			size = Vector3(rad,height,rad)
		"Drone": part = "Firefly"
		"RootPost": part = "Wildwood"
		"RescuePad": part = "Dais"
		"AllyPod": part = "Moonstone"
	return piece(label,Parts.mesh(part),p,c,shape,false,size)

func shard(p: Vector3, r: float, h: float, c: Color, glow: bool = false) -> Node3D:
	return piece("Shard",Parts.mesh("Moonstone"),p+Vector3.UP*h/2,c,null,glow,Vector3(2*r,h,2*r))

func ring(p: Vector3, radius: float, thickness: float, c: Color, upright: bool = false) -> Node3D:
	var part := "Gate" if thickness/radius > .021 else "Seal"
	var n := piece("Inlay",Parts.mesh(part),p,c,null,true,Vector3.ONE*radius)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if upright: n.rotation.x = PI/2
	return n

func label3(p: Vector3, words: String, c: Color, pixels: float = 0.016) -> void:
	var t := Label3D.new()
	t.text = words
	t.layers = 2 # Navigation labels are for free exploration.
	t.font_size = 42
	t.pixel_size = pixels
	t.modulate = c.lightened(0.31)
	t.outline_size = 12
	t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	t.no_depth_test = false
	add_child(t)
	t.position = p

func bridge_segment(a: Vector3,b: Vector3,w: float,solid: bool) -> void:
	var basis3 := Basis.looking_at((b-a).normalized(),Vector3.UP)
	var mid := (a+b)/2 - basis3.y*0.25
	var body := box("Causeway",mid,Vector3(w,0.5,a.distance_to(b)+0.10),SAND,solid)
	body.basis = basis3.scaled_local(body.scale)
	spans.append({"frame": Transform3D(basis3, mid), "width": w, "length": a.distance_to(b)})

func bridge(a: Vector3, b: Vector3, w: float) -> void:
	if is_equal_approx(a.y,b.y):
		bridge_segment(a,b,w,true)
		return
	var low := a if a.y<b.y else b
	var high := b if a.y<b.y else a
	var forward := Vector3(high.x-low.x,0,high.z-low.z).normalized()
	var side := forward.cross(Vector3.UP).normalized()*w*0.5
	# Reach full height before the capsule meets the vertical wall of the circular deck.
	var crest := high-forward*clampf(Vector2(high.x-low.x,high.z-low.z).length()*0.10,0.65,1.5)
	var end := high+forward*0.75
	bridge_segment(low,crest,w,false)
	bridge_segment(crest,end,w,false)
	var points := PackedVector3Array()
	for offset in [-side,side]:
		for station in [low,crest,end]: points.append(station+offset)
		points.append(low+offset-Vector3.UP*0.50)
		points.append(Vector3(end.x,low.y-0.50,end.z)+offset)
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var body := StaticBody3D.new()
	body.name = "SlopeAndLanding"
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body,true)

func island(p: Vector3, radius: float, depth: float, top: Color, kind := Surface.GROUND) -> void:
	var deck := drum("Deck",p-Vector3.UP*0.5,radius,1,top,true)
	deck.get_child(1).material_override = surface_material(top, kind)
	if kind == Surface.MARBLE:
		arena_stone = deck.get_child(1).material_override
	rims.append(Vector4(p.x,p.y,p.z,radius))
	for i in range(15):
		var a := TAU*i/15
		var d := scenery.randf_range(0.65,1.0)*depth
		var r := radius*scenery.randf_range(0.22,0.35)
		var size := Vector3(r,d,r*scenery.randf_range(0.85,1.1))
		var at := p+Vector3(cos(a)*radius*0.73,-0.85-d/2,sin(a)*radius*0.73)
		var lean := Basis(Vector3(-sin(a),0,cos(a)), -0.085)
		cliffs.append(Transform3D(lean * Basis(Vector3.UP,a).scaled_local(size), at))
		# A shorter, broader shelf breaks the repeated taper below each island.
		if i%2 == 0:
			var shelf := p+Vector3(cos(a+0.16)*radius*0.62,-0.78-d*0.21,sin(a+0.16)*radius*0.62)
			cliffs.append(Transform3D(Basis(Vector3.UP,a).scaled_local(Vector3(r*1.36,d*0.42,r*1.2)),shelf))
	for i in range(3):
		var a := 0.55 + i*2.15
		var out := Vector3(cos(a),0,sin(a))
		var drop := depth * (1.55 if p.z < -90.0 else 0.75 + 0.17*i)
		var size := Vector3(radius*0.16,drop,1)
		falls.append(Transform3D(Basis.looking_at(-out).scaled_local(size),p+out*(radius-0.24)))

func world_effects() -> void:
	# Standalone trials share this entry point. The embedded ones use the range layer.
	const Settings := preload("res://scripts/ui/reach_display.gd")
	if Settings.graphics != Settings.Graphics.PERFORMANCE:
		add_child(preload("valley_air.gd").new())
		if Settings.bloom and not Settings.reduced: _dress_rims.call_deferred()
	if Settings.bloom:
		var finish := CanvasLayer.new()
		finish.name = "WorldLight"
		finish.layer = -1
		add_child(finish)
		var screen := ColorRect.new()
		screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var grade := ShaderMaterial.new()
		grade.shader = preload("reach_grade.gdshader")
		screen.material = grade
		finish.add_child(screen)
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func make_world() -> void:
	scenery.seed = 775103
	world_effects()
	island(Vector3.ZERO,15,25,Color("635b77"),Surface.MARBLE)
	ring(Vector3(0,0.045,0),4.7,0.038,Color("af492a"))
	ring(Vector3(0,0.045,0),14.4,0.05,Color("996737"))
	for i in range(8):
		var a := TAU*(i+0.5)/8
		var p := Vector3(cos(a)*10.4,0,sin(a)*10.4)
		var pillar := box("RadialCover",p+Vector3.UP*1.35,Vector3(2.1,2.7,1.2),SAND.darkened(0.18))
		pillar.rotation.y = -a
		box("Beacon",p+Vector3.UP*2.75,Vector3(0.25,0.12,0.25),RED,false,true)
	for key in ["A","B","C","D"]:
		var p: Vector3 = STOPS[key]
		island(p,7.0,19.0,Color("707590"),Surface.MASONRY)
		var hue: Color = LOOKOUT_COLORS[key]
		ring(p+Vector3.UP*0.05,4.9,0.045,hue.darkened(0.37))
		label3(p+Vector3.UP*4.6,"SNIPER  /  " + key,hue)
	var east: Vector3 = STOPS.Rescue
	island(east,12,20,Color("46816f"))
	ring(east+Vector3.UP*0.05,10.8,0.11,GREEN)
	for s in [-1,1]:
		box("MedicalScreen",east+Vector3(6,1.4,s*3.6),Vector3(1,2.8,4.2),Color("56777a"))
	var west: Vector3 = STOPS.Arch
	island(west,8,20,Color("7a886a"))
	for s in [-1,1]:
		box("ArchPier",west+Vector3(0,2,s*5.5),Vector3(4,4,1),LIMESTONE)
	box("ArchLintel",west+Vector3(0,4.4,0),Vector3(4,0.8,12),SAND)
	box("ShelteredWall",west+Vector3(-3,1.9,-3.9),Vector3(7.5,3.8,1.1),LIMESTONE.darkened(0.10))
	ring(west+Vector3(-4,2.15,1),2.05,0.064,CYAN,true).rotate_y(PI/2)
	for z in [-1,1]:
		var junction := Vector3(0,0,31*z)
		island(junction,5,13,STONE,Surface.MASONRY)
		bridge(Vector3(0,0,14*z),junction,5)
		for x in [-1,1]:
			var key := ("A" if x<0 else "B") if z<0 else ("C" if x<0 else "D")
			var ledge: Vector3 = STOPS[key]
			bridge(junction+Vector3(3.5*x,0,0),ledge-Vector3(x*6.8,0,0),4.6)
			var deck := west if x<0 else east
			bridge(deck+Vector3(0,0,z*(7.8 if x<0 else 11.8)),ledge-Vector3(0,0,z*6.8),4.2)
	bridge(Vector3(14,0,0),east-Vector3(11.8,0,0),5)
	bridge(Vector3(-14,0,0),west+Vector3(7.8,0,0),5)
	var hub: Vector3 = STOPS.Hub
	island(hub,12.5,24,Color("201d38"),Surface.OBSIDIAN)
	ring(hub+Vector3.UP*0.05,11.6,0.038,Color("95632e"))
	for i in range(12):
		var a := -PI+PI*(float(i)+0.5)/12
		var p := hub+Vector3(cos(a)*11.9,0,sin(a)*11.9)
		var rail := box("ObservationSill",p+Vector3.UP*0.35,Vector3(3.2,0.7,0.32),STONE)
		rail.rotation.y = -a-PI/2
		var glass := box("ObservationGlass",p+Vector3.UP*1.13,Vector3(3.15,0.87,0.10),CYAN,false)
		glass.rotation.y = rail.rotation.y
		var gm := StandardMaterial3D.new()
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		gm.albedo_color = Color(0.45,0.86,0.98,0.16)
		(glass as MeshInstance3D).material_override = gm
		if i%3==0: box("Frame",p+Vector3.UP*2.6,Vector3(0.23,5.2,0.26),DARK)
	island(Vector3(0,1,-105),16,31,MOSS)
	for i in range(7):
		var a := TAU*i/7
		var pos := Vector3(cos(a)*6.8,1,sin(a)*6.8-105)
		box("SanctumPier",pos+Vector3.UP*7,Vector3(2.4,14,2.7),SAND)

	for i in range(18):
		var a := TAU*i/18
		var p := Vector3(cos(a)*scenery.randf_range(105,146),scenery.randf_range(-17,12),sin(a)*108)
		var r := scenery.randf_range(2,5)
		var rock := piece("HorizonIsle",Parts.mesh("Basalt"),p,STONE,null,false,Vector3(r,r*2.3,r))
		rock.material_override = surface_material(STONE,Surface.CLIFF)

# A single, camera-facing batch for the whole map. Use a separate sequence
# so visual density never changes island shapes, routes or bot decisions.
func _dress_rims() -> void:
	if rims.is_empty() or is_queued_for_deletion(): return
	const Options := preload("res://scripts/ui/reach_display.gd")
	var count := 26 if Options.graphics==Options.Graphics.QUALITY else 14
	var fire := MultiMeshInstance3D.new()
	fire.name = "Embers"
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire.extra_cull_margin = 2.
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = Parts.mesh("Veil")
	batch.instance_count = rims.size()*count
	var rng := RandomNumberGenerator.new()
	rng.seed = 4107
	var index := 0
	for island_rim in rims:
		var center := Vector3(island_rim.x,island_rim.y,island_rim.z)
		for i in count:
			var a := TAU*i/count+rng.randf_range(-.1,.1)
			var pos := center+Vector3(cos(a),0,sin(a))*island_rim.w*rng.randf_range(.56,1.04)
			pos.y += rng.randf_range(.9,4.8)
			var axes := Basis.IDENTITY.scaled(Vector3.ONE*rng.randf_range(.3,.77))
			batch.set_instance_transform(index,Transform3D(axes,pos))
			index += 1
	fire.multimesh = batch
	var glow := ShaderMaterial.new()
	glow.shader = preload("embers.gdshader")
	fire.material_override = glow
	add_child(fire)
