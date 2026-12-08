extends Node
## Art pass on the existing range, not an alternate map. Decorative pieces stay out of the four ingress lanes.
const Surface := preload("res://scenes/levels/realms/unbound_reach/terrain.gd").Surface
const PALE := Color("9395ae")
const BASE := Color("4b5068")
const BRASS := Color("aa8654")
const MASONRY := ["Causeway", "Pier", "Arch", "RadialCover", "BrokenArc", "ShelteredWall", "SanctumPier"]
const ALLOY := ["MedicalScreen", "ObservationSill", "Console", "InlaidTerminal", "PedestalCheek",
		"ArcaneBayRib", "CeilingFlank", "OverlookRoofWing", "OverlookRearLintel", "CorniceTrim", "ArcCap", "Frame"]
const ARMOR := ["TargetChest", "TargetArm", "AllyChest", "ForearmTool"]
const CASCADE := preload("res://scenes/levels/realms/unbound_reach/reach_cascade.gdshader")
const QUAD_CORNERS := [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]
var w
var chamfered_meshes := {}

func _ready() -> void:
	w = get_parent()
	call_deferred("dress")

func pier(p: Vector3, height: float, width: float) -> void:
	w.box("PierFoot",p+Vector3.UP*0.21,Vector3(width*1.45,0.42,width*1.4),BASE)
	w.box("PierShaft",p+Vector3.UP*(height/2.0+0.2),Vector3(width,height,width),PALE)
	w.box("PierCornice",p+Vector3.UP*(height+0.22),Vector3(width*1.44,0.32,width*1.4),BASE)
	w.box("CorniceTrim",p+Vector3.UP*(height+0.40),Vector3(width*1.34,0.12,width*1.3),BRASS,false)

func dress() -> void:
	# Ruin pairs frame eight short parapets; keep the axial routes open.
	for i in range(8):
		var a := TAU*(i+0.5)/8.0
		var p := Vector3(cos(a)*13.85,0,sin(a)*13.85)
		var t := Vector3(-sin(a),0,cos(a))
		pier(p-t*1.5,2.15+i%3*0.6,0.76)
		var wall: Node3D = w.box("BrokenArc",p+Vector3.UP*0.52,Vector3(2.9,1.04,0.75),PALE)
		wall.rotation.y = -a-PI/2
		var cap: Node3D = w.box("ArcCap",p+Vector3.UP*1.09,Vector3(3.10,0.16,0.91),BRASS,false)
		cap.rotation.y = wall.rotation.y
	# On each corner the remnants rise on the outer rim, not in the intended inward sightline.
	for key in ["A","B","C","D"]:
		var p: Vector3 = w.stops[key]
		var outer := Vector3(signf(p.x),0,signf(p.z)).normalized()
		var side := Vector3(-outer.z,0,outer.x)
		for i in range(3): pier(p+outer*(4.0-absf(i-1)*0.2)+side*(i-1)*2.7,3.0+i*1.1,0.82)
	for side in [-1,1]:
		pier(Vector3(33+side*7.25,6,-6.5),4.25,0.85)
		pier(Vector3(-32,2,side*5.5),4.45,1.07)
	# Obsidian hub: side ribs and roof edges leave the forward view clear.
	for side in [-1,1]:
		pier(Vector3(side*8.5,28,59),5.0,0.55)
		pier(Vector3(side*7.4,28,66),5.0,0.65)
		w.box("OverlookRoofWing",Vector3(side*8.1,33.45,62.15),Vector3(2.1,0.40,12.5),BASE,false)
	w.box("OverlookRearLintel",Vector3(0,33.45,66.7),Vector3(15.5,0.38,1.3),BASE,false)
	# Small hanging foliage clusters on the cliff faces; shared low-poly mesh.
	var leaf := SphereMesh.new()
	leaf.radial_segments = 6; leaf.rings = 3; leaf.radius = 0.72; leaf.height = 1.1
	for k in ["A","B","C","D","Rescue","Arch"]:
		var p: Vector3 = w.stops[k]
		var r := 11.6 if k=="Rescue" else (7.8 if k=="Arch" else 6.8)
		for i in range(8):
			var a := (float(i)+0.4)*TAU/8.0
			for j in range(2):
				var foliage: Node3D = w.piece("Tuft",leaf,p+Vector3(cos(a)*r,-0.25-j*0.76,sin(a)*r),Color("57724c").darkened(j*0.10))
				foliage.scale = Vector3(1.9-j*0.45,0.75+j*0.75,1.4-j*0.35)
	_add_arena_inlays()
	_refine_surfaces()

func _add_arena_inlays() -> void:
	# Broken tangential bands sit outside the duel lane, flush with the deck.
	for index in range(16):
		var angle := TAU * (float(index) + 0.5) / 16.0
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var inlay: Node3D = w.box("DeckBrass", radial * 13.3 + Vector3.UP * 0.022,
				Vector3(3.55, 0.022, 0.055), BRASS, false)
		inlay.rotation.y = -angle - PI / 2.0
	var sanctum := Vector3(0, 25, -104)
	w.ring(sanctum, 9.2, 0.09, Color("9263ce"), true)
	w.ring(sanctum, 8.5, 0.050, Color("835fad"), true)
	for sign_x in [-1.0, 1.0]:
		var jewel: Node3D = w.shard(sanctum + Vector3(sign_x * 8.8, -0.72, 0.0),
				0.38, 1.7, Color("ba8adc"), true)
		jewel.rotation.z = sign_x * 0.22

func _refine_surfaces() -> void:
	# Share material and mesh resources. Role markers and glass retain their existing shaders.
	var waterfall := ShaderMaterial.new()
	waterfall.shader = CASCADE
	for item in w.find_children("*","MeshInstance3D",true,false):
		var mesh := item as MeshInstance3D
		if str(mesh.name).begins_with("Cascade"):
			mesh.material_override = waterfall
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		var src := mesh.material_override as StandardMaterial3D
		if src == null or src.emission_enabled or src.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue
		var label := str(mesh.get_parent().name) if mesh.get_parent() is StaticBody3D else str(mesh.name)
		var kind := _surface_kind(label, src.albedo_color)
		if kind < 0:
			continue
		mesh.material_override = w.surface_material(src.albedo_color, kind)
		if mesh.mesh is BoxMesh and not label.begins_with("Causeway"):
			mesh.mesh = _chamfer_box((mesh.mesh as BoxMesh).size)

func _surface_kind(label: String, tint: Color) -> int:
	if label.begins_with("Basalt") or label.begins_with("HorizonIsle") or (label.begins_with("Shard") and tint == w.STONE):
		return Surface.CLIFF
	if label.begins_with("Deck"):
		if tint.b > tint.r:
			return Surface.ALLOY
		return Surface.GROUND if tint.g > tint.r else Surface.MASONRY
	for prefix in MASONRY:
		if label.begins_with(prefix):
			return Surface.MASONRY
	for prefix in ALLOY:
		if label.begins_with(prefix):
			return Surface.ALLOY
	for prefix in ARMOR:
		if label.begins_with(prefix):
			return Surface.ARMOR
	return -1

func _chamfer_box(size: Vector3) -> ArrayMesh:
	if chamfered_meshes.has(size):
		return chamfered_meshes[size]
	# Preserve the original dimensions and leave the collider attached to its body.
	var half := size * 0.5
	var bevel := minf(0.085, minf(half.x, minf(half.y, half.z)) * 0.21)
	var inner := half - Vector3.ONE * bevel
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis in range(3):
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for side in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = side
			var face := PackedVector3Array()
			for corner in QUAD_CORNERS:
				var point := normal * half[axis]
				point[u] = corner.x * inner[u]
				point[v] = corner.y * inner[v]
				face.append(point)
			_add_face(builder, face, normal)
		for u_side in [-1.0, 1.0]:
			for v_side in [-1.0, 1.0]:
				var normal := Vector3.ZERO
				normal[u] = u_side
				normal[v] = v_side
				var outer_u := Vector3.ZERO
				outer_u[u] = u_side * half[u]
				outer_u[v] = v_side * inner[v]
				var outer_v := Vector3.ZERO
				outer_v[u] = u_side * inner[u]
				outer_v[v] = v_side * half[v]
				var end := Vector3.ZERO
				end[axis] = inner[axis]
				var edge := PackedVector3Array([outer_u - end, outer_u + end, outer_v + end, outer_v - end])
				_add_face(builder, edge, normal.normalized())
	for x in [-1.0, 1.0]:
		for y in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				var direction := Vector3(x, y, z)
				var inset := inner * direction
				var corner := PackedVector3Array([inset + Vector3(x, 0, 0) * bevel,
						inset + Vector3(0, y, 0) * bevel, inset + Vector3(0, 0, z) * bevel])
				_add_face(builder, corner, direction.normalized())
	builder.index()
	var result := builder.commit()
	chamfered_meshes[size] = result
	return result

func _add_face(builder: SurfaceTool, points: PackedVector3Array, normal: Vector3) -> void:
	# Godot draws clockwise triangles; the face normal is independent of winding.
	if (points[1] - points[0]).cross(points[2] - points[0]).dot(normal) > 0.0:
		points.reverse()
	for i in range(1, points.size() - 1):
		for index in [0, i, i + 1]:
			builder.set_normal(normal)
			builder.add_vertex(points[index])
