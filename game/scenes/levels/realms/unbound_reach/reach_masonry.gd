extends RefCounted
## Offline relief authoring only. A district has two surfaces regardless
## of the number of stone mouldings, lead lines and pieces of coloured glass.
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const GOLD := Color("c78a45")
const LIGHT := Color("ffcf76")
const INK := Color("221c39")
const SLATE := Color("433856")
const IVORY := Color("bdafaa")
const VIOLET := Color("bb69fc")
const AQUA := Color("73e8ff")
var stone := SurfaceTool.new()
var glass := SurfaceTool.new()
var faces := [0, 0]

func _init() -> void:
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)

func face(a: Vector3, b: Vector3, c: Vector3, tint: Color, lit := false) -> void:
	var tool := glass if lit else stone
	var normal := (c - a).cross(b - a)
	if normal.length_squared() < 1e-16:
		return
	normal = normal.normalized()
	tool.set_color(tint)
	tool.set_normal(normal)
	for point in [a,b,c]:
		tool.set_uv(Vector2(point.x+point.z,point.y+point.z*.72)*.34)
		tool.add_vertex(point)
	faces[int(lit)] += 1

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, lit := false) -> void:
	face(a, b, c, tint, lit)
	face(c, d, a, tint, lit)

func rod(a: Vector3, b: Vector3, r: float, tint: Color, top := -1.0, sides := 6, lit := false) -> void:
	var axis := a.direction_to(b)
	var u := axis.cross(X if absf(axis.x) < 0.9 else Z).normalized()
	var v := axis.cross(u)
	if top < 0.0:
		top = r
	var prev := u
	for i in range(1, sides + 1):
		var theta := TAU * i / sides
		var ray := cos(theta) * u + sin(theta) * v
		var color := tint.darkened(0.10 * (i % 2)) if lit else tint
		face(a + prev*r, b + prev*top, a + ray*r, color, lit)
		if top > 0.0:
			face(a + ray*r, b + prev*top, b + ray*top, color, lit)
			if sides > 6:
				face(b, b + ray*top, b + prev*top, color, lit)
		prev = ray

func line(a: Vector3, b: Vector3, r: float, tint: Color, lit := false) -> void:
	rod(a, b, r, tint, r, 6, lit)

func gem(p: Vector3, axis: Vector3, r: float, tint: Color) -> void:
	rod(p, p + axis, r, tint, 0.0, 5, true)
	rod(p, p - axis * 0.78, r, tint.darkened(0.27), 0.0, 5, true)
	rod(p + axis * 0.06, p + axis * 0.94, r * 0.98, tint.lightened(0.38), 0.0, 4, true)

func band(p: Vector3, r: float, width: float, tint: Color, u := X, v := Z, segments := 64, lit := true) -> void:
	var prev := u
	for i in range(1, segments + 1):
		var angle := TAU * i / segments
		var ray := u * cos(angle) + v * sin(angle)
		quad(p + prev*r, p + ray*r, p + ray*(r+width), p + prev*(r+width), tint, lit)
		prev = ray

func lancet(base: Vector3, axis: Vector3, half: float, h: float, r: float, tint: Color, pane := Color.TRANSPARENT) -> void:
	# Two quadratic arcs meet in a pointed crown.
	for side: int in [-1, 1]:
		var edge := axis * half * side
		var last := base + edge
		for i in range(1, 13):
			var t := i / 12.0
			var point := base + edge * (1.0 - t*t) + UP * h * t * (1.4 - t * 0.4)
			line(last, point, r, tint)
			if pane.a > 0.0:
				face(base, last, point, pane.darkened(0.16 * (i % 2)), true)
			last = point

func compass(p: Vector3, r: float, tint: Color) -> void:
	# Inlaid double spiral. Crown the carved deck with fine round wire.
	for scale_by: float in [.27,.9,.945,1.]:
		band(p,r*scale_by,.018,tint,X,Z,96,false)
	for i in 8:
		var d := Vector3(cos(TAU*i/8),0,sin(TAU*i/8))
		var last := p+d*r*.032
		for j in range(1,11):
			var a := j*PI/10
			var tip := p+d*r*(.03+.22*sin(a))+d.cross(UP)*r*.034*sin(a*2)
			line(last,tip,.013,LIGHT,true)
			last = tip
	band(p,.24*r,.024,LIGHT)
	band(p,.92*r,.025,GOLD)
	for index in 12:
		var start := TAU*index/12
		for side: float in [-1.,1.]:
			var last := p + Vector3(cos(start),0,sin(start))*r*.27
			for j in range(1,21):
				var t := j/20.
				var a := start + .28*t + side*.17*sin(t*PI)
				var next := p + Vector3(cos(a),0,sin(a))*r*(.27+.63*t)
				rod(last,next,.021,LIGHT if side<0 else GOLD,.021,6,true)
				last = next

func finish(parent: Node, label: String, materials: Array) -> void:
	var mesh := ArrayMesh.new()
	for i in 2:
		if faces[i] == 0:
			continue
		var tool := stone if i == 0 else glass
		tool.set_material(materials[i])
		tool.index()
		tool.commit(mesh)
	if mesh.get_surface_count():
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.name = label
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(part)
