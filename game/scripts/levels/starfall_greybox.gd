extends Node3D
## MAP_STARFALL: independent, reversible greybox. All dimensions provisional.
## Exact canon: docs/maps/canon/v0.3/; no final art or hero changes.
const RADIUS_OUTER := 54.0
const RADIUS_INNER := 30.0
const DECK_HEIGHT := 3.0
const MAIN_WIDTH := 12.0
const INNER_WIDTH := 10.0
const PROXY_WIDTH := 3.2
const PROXY_HEIGHT := 4.5
const SPEED := 12.0
const HOLD_SECONDS := 2.0
const SPAWN_A := Vector3(-66, 0.15, 0)
const SPAWN_B := Vector3(66, 0.15, 0)
const POINTS := [Vector3(0, 3, 0), Vector3(0, 3, -30), Vector3(0, 3, 30)]
const POINT_NAMES := ["Celestial Dais", "North Terrace", "South Terrace"]
var pilot: CharacterBody3D
var camera: Camera3D
var status: Label
var markers: Array[MeshInstance3D] = []
var buttons: Array[Button] = []
var team := 0
var active_point := 0
var scores := [0, 0]
var hold := 0.0
var overview := false
# Only the explicit test harness uses this. Normal input remains manual.
var test_override := false
var test_direction := Vector2.ZERO
var floor_material: StandardMaterial3D
var terrace_material: StandardMaterial3D
var cover_material: StandardMaterial3D
var gold_material: StandardMaterial3D
var inactive_material: StandardMaterial3D

func _ready() -> void:
	floor_material = material(Color(0.35, 0.38, 0.43))
	terrace_material = material(Color(0.52, 0.54, 0.60))
	cover_material = material(Color(0.22, 0.24, 0.29))
	gold_material = material(Color(1.0, 0.68, 0.10))
	inactive_material = material(Color(0.28, 0.25, 0.36))
	make_environment()
	make_arena()
	make_pilot()
	make_hud()
	refresh_markers()

func material(tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = 0.9
	return m

func box(label: String, center: Vector3, size: Vector3, m: Material, basis := Basis.IDENTITY, solid := true) -> Node3D:
	var holder: Node3D
	if solid:
		var body := StaticBody3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		var collider := CollisionShape3D.new()
		collider.shape = shape
		body.add_child(collider)
		holder = body
	else:
		holder = Node3D.new()
	holder.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = m
	holder.add_child(visual)
	add_child(holder)
	holder.transform = Transform3D(basis, center)
	return holder

func deck(label: String, a: Vector3, b: Vector3, width: float, m: Material) -> void:
	var direction := (b - a).normalized()
	var right := Vector3.UP.cross(direction).normalized()
	var up := direction.cross(right).normalized()
	# A flat-footed proxy catches the vertical lip of an overlapping landing box.
	# Extend the ramp under the landing and lower that landing's exposed leading edge
	# by using one continuous collision surface for the ramp and its flat transition.
	if absf(a.y - b.y) > 0.001:
		var end := b + Vector3(direction.x, 0, direction.z).normalized() * 2.0
		var low := a
		var high := b
		var points := PackedVector3Array()
		for p in [low, high, end]:
			for side in [-1.0, 1.0]:
				points.append(p + right * width * 0.5 * side)
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for indices in [[0, 2, 1], [1, 2, 3], [2, 4, 3], [3, 4, 5]]:
			for index in indices:
				surface.add_vertex(points[index])
		surface.generate_normals()
		var mesh := surface.commit()
		var body := StaticBody3D.new()
		body.name = label
		var visual := MeshInstance3D.new()
		visual.mesh = mesh
		visual.material_override = m
		body.add_child(visual)
		var collider := CollisionShape3D.new()
		var shape := mesh.create_trimesh_shape()
		shape.backface_collision = true
		collider.shape = shape
		body.add_child(collider)
		add_child(body)
		return
	box(label, (a + b) * 0.5 - up * 0.3, Vector3(width, 0.6, a.distance_to(b) + 0.25), m, Basis(right, up, direction))

func ring_point(radius: float, height: float, index: int) -> Vector3:
	var angle := float(index) * TAU / 12.0
	return Vector3(cos(angle) * radius, height, sin(angle) * radius)

func ring(label: String, radius: float, height: float, width: float, m: Material) -> void:
	for i in range(12):
		var a := ring_point(radius, height, i)
		var b := ring_point(radius, height, (i + 1) % 12)
		deck(label + "Segment" + str(i), a, b, width, m)
		box(label + "Junction" + str(i), a - Vector3.UP * 0.3, Vector3(width, 0.6, width), m)

func make_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.09, 0.10, 0.15)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.80, 0.83, 0.94)
	env.ambient_light_energy = 0.65
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -25, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)

func make_arena() -> void:
	ring("OuterOrbit", RADIUS_OUTER, 0, MAIN_WIDTH, floor_material)
	ring("InnerOrbit", RADIUS_INNER, DECK_HEIGHT, INNER_WIDTH, terrace_material)
	box("CelestialDais", Vector3(0, 2.7, 0), Vector3(24, 0.6, 24), terrace_material)
	# Opposed permanent spoke ramps and direct paths; no hero ability required.
	for i in [0, 3, 6, 9]:
		var outer := ring_point(50.0, 0, i)
		var ramp_top := ring_point(36.5, DECK_HEIGHT, i)
		var inner := ring_point(RADIUS_INNER, DECK_HEIGHT, i)
		deck("SpokeRamp" + str(i), outer, ramp_top, MAIN_WIDTH, terrace_material)
		deck("SpokeLanding" + str(i), ramp_top + (inner - ramp_top).normalized() * 2.0, inner, MAIN_WIDTH, terrace_material)
		deck("DaisSpoke" + str(i), inner, Vector3(0, DECK_HEIGHT, 0), INNER_WIDTH, terrace_material)
	# Each protected spawn opens to two separate orbit junctions.
	for side in [-1, 1]:
		var s := float(side)
		var spawn_material := material(Color(0.18, 0.42, 0.80) if side < 0 else Color(0.80, 0.22, 0.25))
		box("SpawnDeck", Vector3(s * 65, -0.3, 0), Vector3(14, 0.6, 28), spawn_material)
		box("SpawnRearWall", Vector3(s * 71.75, 2.5, 0), Vector3(0.5, 5, 28), cover_material)
		for z in [-13.75, 13.75]:
			box("SpawnSideWall", Vector3(s * 68, 2.5, z), Vector3(8, 5, 0.5), cover_material)
		box("SpawnSightScreen", Vector3(s * 58.25, 2.5, 0), Vector3(0.5, 5, 10), cover_material)
		for direction in [-1, 1]:
			var z := float(direction)
			deck("ProtectedExit", Vector3(s * 62, 0, z * 9), Vector3(s * 46.765, 0, z * 27), MAIN_WIDTH, floor_material)
	# Staggered opaque relief bays: leave both axes clear and preserve the ring routes.
	for x in [-8.0, 8.0]:
		for z in [-8.0, 8.0]:
			box("DaisFullCover", Vector3(x, 5.5, z), Vector3(0.5, 5, 5), cover_material)
	for i in [1, 4, 7, 10]:
		var p := ring_point(RADIUS_OUTER - 5.0, 0, i)
		box("RadialCover", p + Vector3(0, 2.5, 0), Vector3(2, 5, 4.5), cover_material, Basis(Vector3.UP, -float(i) * TAU / 12.0))
	# Non-walkable landmark envelopes, not approved architectural art.
	for p in [Vector3(-40, 16, -40), Vector3(40, 16, 40)]:
		box("ObservatoryEnvelope", p, Vector3(4, 32, 4), cover_material, Basis.IDENTITY, false)
	for i in range(POINTS.size()):
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 5.0
		cylinder.bottom_radius = 5.0
		cylinder.height = 0.08
		var marker := MeshInstance3D.new()
		marker.mesh = cylinder
		marker.position = POINTS[i] + Vector3.UP * 0.045
		add_child(marker)
		markers.append(marker)

func make_pilot() -> void:
	pilot = CharacterBody3D.new()
	pilot.name = "AdjustableTankProxy"
	pilot.floor_snap_length = 0.6
	pilot.floor_max_angle = deg_to_rad(30)
	var proxy_size := Vector3(PROXY_WIDTH, PROXY_HEIGHT, PROXY_WIDTH)
	var shape := BoxShape3D.new()
	shape.size = proxy_size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = PROXY_HEIGHT / 2.0
	pilot.add_child(collider)
	var mesh := BoxMesh.new()
	mesh.size = proxy_size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material(Color(0.25, 0.80, 0.85))
	visual.position.y = PROXY_HEIGHT / 2.0
	pilot.add_child(visual)
	add_child(pilot)
	pilot.position = SPAWN_A
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 65.0
	camera.far = 400.0
	add_child(camera)
	update_camera()

func make_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud := Control.new()
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	hud.add_child(panel)
	status = Label.new()
	status.add_theme_font_size_override("font_size", 20)
	panel.add_child(status)
	var actions := HBoxContainer.new()
	hud.add_child(actions)
	actions.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	actions.offset_left = -345
	actions.offset_right = -12
	actions.offset_top = 12
	var swap := Button.new()
	swap.text = "Swap team / reset"
	swap.pressed.connect(swap_team)
	actions.add_child(swap)
	var view := Button.new()
	view.text = "Overview"
	view.pressed.connect(toggle_overview)
	actions.add_child(view)
	var dpad := GridContainer.new()
	dpad.columns = 3
	hud.add_child(dpad)
	dpad.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	dpad.offset_left = 16
	dpad.offset_top = -192
	for title in ["", "UP", "", "LEFT", "DOWN", "RIGHT"]:
		if title.is_empty():
			dpad.add_child(Control.new())
		else:
			var button := Button.new()
			button.text = title
			button.custom_minimum_size = Vector2(76, 76)
			button.focus_mode = Control.FOCUS_NONE
			dpad.add_child(button)
			buttons.append(button)

func swap_team() -> void:
	team = 1 - team
	reset_pilot()

func reset_pilot() -> void:
	pilot.position = SPAWN_A if team == 0 else SPAWN_B
	pilot.velocity = Vector3.ZERO
	hold = 0.0

func toggle_overview() -> void:
	overview = not overview
	update_camera()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			reset_pilot()
		elif event.physical_keycode == KEY_TAB:
			toggle_overview()
		elif event.physical_keycode == KEY_T:
			swap_team()

func movement() -> Vector2:
	if test_override:
		return test_direction.limit_length(1.0)
	var x := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	var z := float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	if buttons.size() == 4:
		x += float(buttons[3].button_pressed) - float(buttons[1].button_pressed)
		z += float(buttons[2].button_pressed) - float(buttons[0].button_pressed)
	return Vector2(x, z).limit_length(1.0)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(pilot):
		return
	var direction := movement()
	pilot.velocity.x = direction.x * SPEED
	pilot.velocity.z = direction.y * SPEED
	pilot.velocity.y = -0.1 if pilot.is_on_floor() else pilot.velocity.y - 24.0 * delta
	pilot.move_and_slide()
	if pilot.position.y < -6.0:
		reset_pilot()
	var point: Vector3 = POINTS[active_point]
	var distance := Vector2(pilot.position.x - point.x, pilot.position.z - point.z).length()
	if distance <= 4.5 and absf(pilot.position.y - point.y) <= 1.0 and pilot.is_on_floor():
		hold += delta
		if hold >= HOLD_SECONDS:
			scores[team] += 1
			active_point = (active_point + 1) % POINTS.size()
			hold = 0.0
			refresh_markers()
	else:
		hold = 0.0
	update_camera()
	status.text = "STARFALL ARENA / GREYBOX V1\nBlue %d  |  Red %d  |  %s\nControl: %s  (%.1f / %.1fs)\nWASD / touch | T team | R reset | TAB view" % [scores[0], scores[1], "BLUE" if team == 0 else "RED", POINT_NAMES[active_point], hold, HOLD_SECONDS]

func refresh_markers() -> void:
	for i in range(markers.size()):
		markers[i].material_override = gold_material if i == active_point else inactive_material

func update_camera() -> void:
	if overview:
		camera.position = Vector3(0, 148, 118)
		camera.look_at(Vector3.ZERO, Vector3.UP)
	else:
		camera.position = pilot.position + Vector3(0, 25, 24)
		camera.look_at(pilot.position + Vector3.UP * 1.6, Vector3.UP)
