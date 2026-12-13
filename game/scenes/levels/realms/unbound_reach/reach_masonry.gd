extends RefCounted
## Small, static, vertex-coloured meshes. A district has two surfaces regardless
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
	var normal := (c - a).cross(b - a).normalized()
	tool.set_color(tint)
	tool.set_normal(normal)
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)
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
			if sides > 4:
				face(b, b + ray*top, b + prev*top, color, lit)
		prev = ray

func line(a: Vector3, b: Vector3, r: float, tint: Color, lit := false) -> void:
	rod(a, b, r, tint, r, 4, lit)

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
		for i in range(1, 7):
			var t := i / 6.0
			var point := base + edge * (1.0 - t*t) + UP * h * t * (1.4 - t * 0.4)
			line(last, point, r, tint)
			if pane.a > 0.0:
				face(base, last, point, pane.darkened(0.16 * (i % 2)), true)
			last = point

func compass(p: Vector3, r: float, color: Color) -> void:
	var brass := Color("ba8243")
	for scale: float in [0.22, 0.67, 0.71, 0.965, 1.0]:
		band(p, r * scale, 0.034, brass, X, Z, 96)
	for i in range(32):
		var a := TAU * i / 32.0
		var ray := Vector3(cos(a), 0, sin(a))
		var side := ray.cross(UP)
		var tip := p + ray*r*0.96
		face(tip, tip - ray*0.24 + side*0.08, tip - ray*0.24 - side*0.08, LIGHT, true)
		if i % 2 == 1:
			continue
		var root := p + ray*r*0.225
		var height := 0.935 if i % 8 == 0 else (0.76 if i % 4 == 0 else 0.54)
		tip = p + ray*r*height
		var elbow := p + ray*r*0.345
		for sign_x: int in [-1, 1]:
			var corner := elbow + side*sign_x*r*0.072
			face(root, corner, tip, color.darkened(0.26 if sign_x < 0 else 0.0), true)
			line(corner, tip, 0.014, brass, true)
			line(corner, root, 0.014, brass, true)
	band(p, r * 0.155, 0.045, LIGHT, X, Z, 8)

func finish(parent: Node, label: String, materials: Array) -> void:
	var mesh := ArrayMesh.new()
	for i in 2:
		if faces[i] == 0:
			continue
		var tool := stone if i == 0 else glass
		tool.set_material(materials[i])
		tool.commit(mesh)
	if mesh.get_surface_count():
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.name = label
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(part)
