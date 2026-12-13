extends RefCounted
## The result is filmed on the Reach deck. Move only the existing visual rig,
## never the player body, colliders or targets. No duplicate hero viewport.
const Display := preload("res://scripts/ui/reach_display.gd")
const Bounds := preload("res://scripts/characters/model_bounds.gd")
const MARK := Vector3.ZERO
const DURATION := 2.35
var saved_pose: Transform3D
var hidden: Array[Node3D] = []
var bounds: AABB
var key: OmniLight3D
var lens: MeshInstance3D
var time := 0.0
var victory := false
var last_layout := Vector3.ZERO

func begin(trial: Node3D, won: bool) -> void:
	victory = won
	saved_pose = trial.hero.transform
	bounds = Bounds.of(trial.hero)
	# Turn the actor towards the camera, retaining the model's own facing correction.
	var facing := Basis(Vector3.UP,PI-.22)
	trial.hero.global_transform = trial.global_transform * Transform3D(facing,MARK) * saved_pose
	trial.hero.show()
	if trial.viewmodel:
		trial.viewmodel.hide()
	for node in trial.get_children():
		if node is Node3D and node.visible and node != trial.player and node != trial.camera:
			hidden.append(node)
			node.hide()
	for node in trial.player.get_children():
		if node is Node3D and node != trial.hero and not node is CollisionShape3D and node.visible:
			hidden.append(node)
			node.hide()
	key = OmniLight3D.new()
	key.light_color = Color("fff0cf") if won else Color("c3d4ff")
	key.light_energy = 1.32
	key.omni_range = 5.4
	key.omni_attenuation = 1.25
	key.position = MARK + Vector3(-1.55,bounds.size.y*.94,1.95)
	trial.add_child(key)
	if Display.graphics != Display.Graphics.PERFORMANCE and DisplayServer.get_name() != "headless":
		lens = MeshInstance3D.new()
		lens.mesh = trial.Parts.mesh("Veil")
		lens.material_override = ShaderMaterial.new()
		lens.material_override.shader = preload("res://scripts/abilities/portrait_lens.gdshader")
		lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lens.extra_cull_margin = 32.
		lens.position.z = -.4
		trial.camera.add_child(lens)
	frame(trial,0.)

func frame(trial: Node3D, delta: float) -> void:
	var view: Vector2 = trial.result.size
	if view.y <= 0. or view.x <= 0.:
		return
	var anchor: float = trial.result.actor_anchor
	var layout := Vector3(view.x,view.y,anchor)
	if time >= DURATION and layout == last_layout:
		return
	last_layout = layout
	time = DURATION if Display.reduced else minf(time+delta,DURATION)
	var t := smoothstep(0.,DURATION,time)
	var width := maxf(.35,2.*anchor) * view.aspect()
	var height := maxf(maxf(1.5,bounds.size.y)*1.26,bounds.size.x*1.08/width)
	height *= lerpf(1.16,1.,t) if victory else lerpf(1.,1.14,t)
	var focus := MARK + Vector3.UP * bounds.get_center().y
	var angle := lerpf(-.47,.06,t)
	var offset := Vector3(sin(angle),-.08 if victory else .085,cos(angle))
	var camera: Camera3D = trial.camera
	# Widen the lens on short screens instead of backing into radial cover.
	var distance := minf(height*.5/tan(deg_to_rad(17.)),6.9)
	camera.fov = rad_to_deg(2.*atan(height*.5/distance))
	camera.position = focus + offset.normalized()*distance
	camera.look_at(trial.to_global(focus))
	if lens:
		lens.visible = anchor < .5
		lens.material_override.set_shader_parameter("focus",distance)
	camera.h_offset = height * view.aspect() * (.5-anchor)

func restore(trial: Node3D) -> void:
	trial.hero.transform = saved_pose
	trial.hero.visible = not trial.first_person
	if trial.viewmodel:
		trial.viewmodel.visible = trial.first_person
	for node in hidden:
		if is_instance_valid(node):
			node.show()
	if lens:
		lens.hide()
		lens.queue_free()
	key.hide()
	key.queue_free()
	trial.camera.h_offset = 0.
	trial.camera.fov = trial.FIRST_PERSON_FOV if trial.first_person else trial.third_person_fov
