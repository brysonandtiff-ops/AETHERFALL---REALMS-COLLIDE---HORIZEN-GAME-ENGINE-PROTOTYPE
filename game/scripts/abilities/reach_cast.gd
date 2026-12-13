extends Node3D
## Short-lived release cue. Hit confirmation, fields, barriers and ranges belong to the kit.
const Parts := preload("res://scenes/levels/realms/unbound_reach/reach_parts.gd")
const Runes := preload("res://scripts/ui/runes.gd")
const Display := preload("res://scripts/ui/reach_display.gd")
const Kits := preload("res://scripts/characters/roster_kits.gd")
const SIGIL := preload("res://scripts/abilities/release.gdshader")
const WAVE := {"heart":"Restore", "potion":"Restore", "bloom":"Restore", "hour":"Restore",
	"shield":"Ward", "snare":"Ward", "portal":"Ward", "Tank":"Ward", "moon":"Ward",
	"dash":"Rush", "wing":"Rush", "claw":"Rush", "Damage":"Rush", "bat":"Rush",
	"blast":"Nova", "sun":"Nova", "flame":"Nova"}
var ink := ShaderMaterial.new()
var elapsed := 0.0
var duration := 0.51
var flavor := "Pulse"
var glow: OmniLight3D

func release(trial: Node3D, action: int) -> void:
	var key: String = trial.action_labels[action]
	var id: String = trial.hud.hero_id
	var motif := ""
	for group in Runes.MOTIFS:
		if key in Runes.MOTIFS[group].split(" "):
			motif = group
			break
	flavor = WAVE.get(motif,"Pulse")
	if action == trial.hud.ultimate_slot:
		flavor = "Nova"
	var color := Color(Kits.KITS.get(id,{}).get("color",Runes.COLORS[action%Runes.COLORS.size()]))
	var palette := color.lerp(Color(Runes.COLORS[action%Runes.COLORS.size()]),.24)
	get_node("/root/ReachDisplay").cue(flavor,-16.0,.90+.047*action+.01*(absi(id.hash())%7))
	if Display.reduced:
		queue_free()
		return
	global_transform = trial.player.global_transform
	position.y += .077
	var radius := 1.02
	match flavor:
		"Nova":
			radius = 1.94
			duration = .85
		"Rush":
			duration = .32
		"Ward","Restore":
			radius = 1.31
			duration = .72
		_:
			duration = .36
	if Display.bloom:
		glow = OmniLight3D.new()
		glow.position = Vector3.UP*.78
		glow.light_color = palette
		glow.light_energy = 1.75
		glow.omni_range = 2.2+radius
		glow.omni_attenuation = 1.4
		add_child(glow)
	ink.shader = SIGIL
	ink.set_shader_parameter("pigment",palette)
	ink.set_shader_parameter("points",float(4+action))
	ink.set_shader_parameter("speed",1.0 if action%2 == 0 else -1.0)
	var medallion := MeshInstance3D.new()
	medallion.mesh = Parts.mesh("Sigil")
	medallion.scale = Vector3.ONE*radius
	medallion.material_override = ink
	medallion.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(medallion)
	var sparks := MultiMeshInstance3D.new()
	sparks.name = "Sparks"
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = Parts.mesh("Spark")
	batch.instance_count = 18 if flavor == "Nova" else 10
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = palette.lightened(.3)
	sparks.material_override = light
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.multimesh = batch
	add_child(sparks)
	_update_sparks(0)

func _update_sparks(t: float) -> void:
	var batch: MultiMesh = $Sparks.multimesh
	for i in batch.instance_count:
		var a := TAU*i/batch.instance_count
		var dir := Vector3(cos(a),0,sin(a))
		var lift := Vector3.UP*(.96+.42*sin(i*4.23))
		var point := dir*(.45+t)+lift*t
		var axis := Vector3.UP.cross(dir)
		var angle := .88*t
		match flavor:
			"Rush":
				point = dir*.73+lift*.36+Vector3.BACK*t*2.36
				angle = PI*.5
				axis = Vector3.RIGHT
			"Restore":
				point = dir.rotated(Vector3.UP,t*1.72)*(.96-.21*t)+lift*t*1.81
				angle = .16
			"Ward":
				point = dir.rotated(Vector3.UP,-t)*.96+lift*t
				angle = -.34
			"Nova":
				point = dir*(.47+t*1.86)+lift*sin(PI*t)
		var scale_by := maxf(.001,1.-t*t)
		batch.set_instance_transform(i,Transform3D(Basis(axis.normalized(),angle).scaled(Vector3.ONE*scale_by),point))

func _physics_process(delta: float) -> void:
	if not get_parent().is_physics_processing() or is_queued_for_deletion():
		return
	elapsed += delta
	if elapsed >= duration or get_parent().finished:
		queue_free()
		return
	if glow:
		glow.light_energy = 1.75*pow(1.-elapsed/duration,2.)
	ink.set_shader_parameter("progress",elapsed/duration)
	_update_sparks(elapsed/duration)
