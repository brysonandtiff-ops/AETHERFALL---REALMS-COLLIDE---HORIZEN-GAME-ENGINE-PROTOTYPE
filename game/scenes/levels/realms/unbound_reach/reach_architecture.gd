extends Node3D
## Fixed district reliefs are baked offline. Only effects and attachments move in play.
const Display := preload("res://scripts/ui/reach_display.gd")
const Parts := preload("reach_parts.gd")
const RELIEFS := preload("res://assets/worlds/realms/Reliefs.glb")
const LAYOUT := preload("res://assets/worlds/realms/ReliefLayout.json")
const SENTRY := preload("res://assets/worlds/realms/Sentry.glb")

func build(w) -> void:
	var library := RELIEFS.instantiate()
	var finishes := {"Carving":_finish(false),"Glass":_finish(true)}
	for piece in library.find_children("*","MeshInstance3D",true,false):
		for slot in piece.mesh.get_surface_count():
			var name_key: String = piece.mesh.surface_get_material(slot).resource_name
			piece.set_surface_override_material(slot,finishes[name_key])
		match String(piece.name):
			"RecoveryCradle","WatchFrame","CourierCage","ShieldSigil":
				if w.has_method("_build_training_actors"):
					_attach(piece,w)
			_:
				piece.owner = null
				piece.reparent(self,false)
	library.free()
	if w.has_method("_build_training_actors"):
		for bot in w.brawlers:
			var suit := SENTRY.instantiate()
			suit.name = "DrillArmor"
			bot.add_child(suit)
	preload("reach_clusters.gd").place(self,"Basalt",Parts.mesh("Basalt"),w.cliffs,
			w.surface_material(Color("484262"),w.Surface.CLIFF),32.,false)
	_instances("Cascades",Parts.mesh("Falls"),w.falls,_animated(preload("reach_cascade.gdshader")))
	_instances("Banners",Parts.mesh("Drape"),_layout("Banners"),_animated(preload("reach_brocade.gdshader")))
	var gems := _animated(preload("reach_motes.gdshader"))
	gems.set_shader_parameter("pigment",Color("ac82ff"))
	_instances("SuspendedCrystals",Parts.mesh("Moonstone"),_layout("SuspendedCrystals",Vector3(.68,.93,.68)),gems)
	if not Display.reduced and Display.graphics != Display.Graphics.PERFORMANCE:
		_instances("Pollen",Parts.mesh("Mote"),_layout("Pollen"),_animated(preload("reach_motes.gdshader")))
	var city := preload("reach_citadel.gd").new()
	city.name = "Citadel"
	add_child(city)
	city.furnish(w)

func _attach(part: MeshInstance3D, w) -> void:
	var targets: Array
	match String(part.name):
		"RecoveryCradle": targets = w.pods
		"WatchFrame": targets = w.sentries
		"CourierCage": targets = [w.courier_core]
		"ShieldSigil": targets = [w.shield_ring]
	for target: Node3D in targets:
		var mount := part.duplicate() as MeshInstance3D
		mount.scale = Vector3.ONE / target.scale
		target.add_child(mount)

func _layout(key: String, size := Vector3.ONE) -> Array[Transform3D]:
	var placements: Array[Transform3D] = []
	for row in LAYOUT.data[key]:
		var axes := Basis(Vector3.UP,row[6]).scaled_local(Vector3(row[3],row[4],row[5])*size)
		placements.append(Transform3D(axes,Vector3(row[0],row[1],row[2])))
	return placements

func _finish(luminous: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("reach_relief.gdshader")
	mat.set_shader_parameter("luminous",luminous)
	mat.set_shader_parameter("hammer",preload("res://assets/textures/Reach/filigree_color.png"))
	mat.set_shader_parameter("profile",preload("res://assets/textures/Reach/filigree_normal.png"))
	mat.set_shader_parameter("patina",preload("res://assets/textures/Reach/filigree_orm.png"))
	return mat

func _instances(label: String, mesh: Mesh, transforms: Array, mat: Material) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for i in transforms.size():
		batch.set_instance_transform(i,transforms[i])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = batch
	node.material_override = mat
	if label != "Banners" or Display.graphics == Display.Graphics.PERFORMANCE:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 0.8
	add_child(node)

func _animated(shader: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("motion",0.0 if Display.reduced else 1.0)
	return mat
