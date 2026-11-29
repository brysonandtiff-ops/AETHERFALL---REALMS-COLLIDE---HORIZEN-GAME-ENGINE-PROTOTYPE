extends Node3D
## AF-RANGE-005 — decorative distant citadel, deliberately zero gameplay collision.
## Replaces the central cone silhouette without changing island positions or player routes.
const CENTER := Vector3(0.0, 1.0, -105.0)
var part_count := 0
var replaced_cones := 0
var palette := {}

func _ready() -> void:
	call_deferred("build")

func _mat(color: Color, luminous: bool = false) -> StandardMaterial3D:
	var key := color.to_html() + str(luminous)
	if palette.has(key):
		return palette[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.62
	mat.metallic = 0.23
	if luminous:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.15
	palette[key] = mat
	return mat

func _add(label: String, shape: Mesh, location: Vector3, tint: Color, luminous: bool = false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = shape
	node.material_override = _mat(tint, luminous)
	node.position = location
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node, true)
	part_count += 1
	return node

func _column(label: String, p: Vector3, radius: float, height: float, tint: Color, sides: int = 10) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius * 1.10
	cylinder.height = height
	cylinder.radial_segments = sides
	_add(label, cylinder, p + Vector3.UP * height * 0.5, tint)

func _rim(label: String, p: Vector3, radius: float, height: float, tint: Color) -> void:
	_column(label, p, radius, height, tint, 12)

func _spire(p: Vector3, base_r: float, height: float, index: int) -> void:
	var marble := Color("d8d1ba")
	var shadow := Color("8b9d9e")
	var gold := Color("b99a58")
	var aqua := Color("48d7f4")
	_column("CitadelMarbleTower", p, base_r, height * 0.70, marble)
	_rim("CitadelGoldLowerCrown", p + Vector3.UP * height * 0.37, base_r * 1.19, 0.65, gold)
	_column("CitadelUpperTier", p + Vector3.UP * height * 0.72, base_r * 0.67, height * 0.27, shadow)
	_rim("CitadelGoldUpperCrown", p + Vector3.UP * height * 0.86, base_r * 0.94, 0.43, gold)
	var roof := CylinderMesh.new()
	roof.top_radius = 0.08
	roof.bottom_radius = base_r * 0.86
	roof.height = height * 0.30
	roof.radial_segments = 10
	_add("CitadelFacetedRoof", roof, p + Vector3.UP * (height * 1.07), marble)
	# A single strong cyan conduit defines each tower from the Hub viewpoint.
	var channel := BoxMesh.new()
	channel.size = Vector3(maxf(0.22,base_r * 0.22),height * 0.76,0.12)
	_add("CitadelEnergyChannel", channel, p + Vector3(0,height * 0.40,base_r * 1.06),aqua,true)
	if index % 2 == 0:
		var cap := SphereMesh.new()
		cap.radius = maxf(0.22, base_r * 0.27)
		cap.height = cap.radius * 2.0
		cap.radial_segments = 6
		cap.rings = 3
		_add("CitadelBeacon",cap,p + Vector3.UP * height * 1.23,aqua,true)

func build() -> void:
	var level := get_parent()
	# The earlier distant spike meshes are visual-only. Hide only those at the
	# remote centre island; preserve every violet training-zone crystal.
	for node in level.get_children():
		if node is MeshInstance3D and str(node.name).begins_with("Shard"):
			var pos := (node as MeshInstance3D).position
			if pos.distance_to(CENTER) < 32.0:
				(node as MeshInstance3D).visible = false
				replaced_cones += 1
	# The new central spire and six satellite towers occupy the existing vista
	# island. Their silhouettes use tiered marble, gold caps and emissive conduits.
	_spire(CENTER + Vector3(0,0,0),4.6,38.0,0)
	for index in range(6):
		var angle := TAU * float(index) / 6.0
		var point := CENTER + Vector3(cos(angle)*9.7,0,sin(angle)*9.7)
		_spire(point,2.1,19.0 + float(index%3)*2.8,index+1)
	# Long vertical framing bars make the centre read as an ornate citadel from
	# the overlook, rather than as the previous featureless white cones.
	for side in [-1.0,1.0]:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.36,20.0,0.50)
		_add("CitadelButtress",mesh,CENTER + Vector3(side*5.2,12.0,0),Color("b9aa88"))
