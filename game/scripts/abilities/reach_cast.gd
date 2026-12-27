extends Node3D
## Short-lived release cue. Hit confirmation, fields, barriers and ranges belong to the kit.
const Parts := preload("res://scenes/levels/realms/unbound_reach/reach_parts.gd")
const Runes := preload("res://scripts/ui/runes.gd")
const Display := preload("res://scripts/ui/reach_display.gd")
const SIGIL := preload("res://scripts/abilities/release.gdshader")
const VOLUME := preload("res://scripts/abilities/cast_volume.gdshader")
const FORMS := ["Pulse","Sweep","Rush","Ward","Restore","Nova"]
# Dedicated trials use custom logic instead of declarative kit steps.
const SPECIAL := {"KHOPESH":"Sweep", "GLIDE":"Rush", "BASH":"Sweep", "BITE":"Sweep",
	"POUNCE":"Rush", "REND":"Sweep", "BACKSTEP":"Rush", "CARRY":"Rush", "RELEASE":"Rush",
	"BARRIER":"Ward", "BULWARK":"Ward", "ROOT":"Ward", "GUARD":"Ward", "VENOM":"Nova"}
var shell := ShaderMaterial.new()
var volume: MeshInstance3D
var ink := ShaderMaterial.new()
var elapsed := 0.0
var duration := 0.51
var flavor := "Pulse"
var glow: OmniLight3D
var palette := Color.WHITE
var sparks_ink := ShaderMaterial.new()

static func signature(key: String, steps: Array, ultimate: bool) -> String:
	if ultimate:
		return "Nova"
	for step in steps:
		match step.kind:
			"shot":
				return "Sweep" if step.get("reach",12.) <= 4.5 else "Pulse"
			"dash","speed":
				return "Rush"
			"deploy","guard","plant":
				return "Ward"
			"heal":
				return "Restore"
			"ally":
				return "Ward" if step.get("type","heal") in ["guard","link","anchor","forge"] else "Restore"
			"field":
				return "Restore" if step.has("heal") else "Nova"
	return SPECIAL.get(key,"Pulse")

func release(trial: Node3D, action: int) -> void:
	var id: String = trial.hud.hero_id
	var key: String = trial.action_labels[action]
	var kit: Dictionary = trial.kit
	var steps: Array = kit.actions[action].get("steps",[]) if not kit.is_empty() else []
	flavor = signature(key,steps,action == trial.hud.ultimate_slot)
	var color := Color(kit.get("color",Runes.COLORS[action%Runes.COLORS.size()]))
	palette = color.lerp(Color(Runes.COLORS[action%Runes.COLORS.size()]),.24)
	var bank := get_node("/root/ReachDisplay")
	var own := ("Ult_" if action == trial.hud.ultimate_slot else "Hero_")+id.trim_prefix("CHR_")
	if (action == 0 or action == trial.hud.ultimate_slot) and bank.clips.has(own): bank.cue(own,-16.0)
	else: bank.cue("Rush" if flavor == "Sweep" else flavor,-16.0,.90+.047*action+.01*(absi(id.hash())%7))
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
	volume = MeshInstance3D.new()
	volume.name = "CastVolume"
	volume.mesh = Parts.mesh("Dome")
	volume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.shader = VOLUME
	shell.set_shader_parameter("pigment",palette)
	shell.set_shader_parameter("form",FORMS.find(flavor))
	volume.material_override = shell
	add_child(volume)
	if flavor in ["Rush","Pulse"]:
		volume.rotation.x = PI*.5 if flavor == "Rush" else -PI*.5
		volume.position.y = trial.shot_height-.08
	_update_shell(0.)
	var sparks := MultiMeshInstance3D.new()
	sparks.name = "Sparks"
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = Parts.mesh("Spark")
	batch.instance_count = 18 if flavor == "Nova" else 10
	sparks_ink.shader = preload("spark_light.gdshader")
	sparks_ink.set_shader_parameter("pigment",palette)
	sparks.material_override = sparks_ink
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.multimesh = batch
	add_child(sparks)
	_update_sparks(0)

func _update_shell(t: float) -> void:
	var rise := 1.-pow(1.-t,3.)
	shell.set_shader_parameter("progress",t)
	match flavor:
		"Sweep":
			volume.scale = Vector3(1.8,2.05,1.28)*(.73+.34*rise)
			volume.position.z = -.3-.58*rise
		"Rush":
			volume.scale = Vector3(.84,1.3+rise*1.85,.91)
		"Ward":
			volume.scale = Vector3(1.5,2.6,1.5)*(.86+.14*rise)
		"Restore":
			volume.scale = Vector3(1.13,2.68,1.13)
		"Nova":
			var spread := .96+2.04*rise
			volume.scale = Vector3(spread,1.93,spread)
		_:
			volume.position.z = -.86-.91*rise
			volume.scale = Vector3(.79,.46,.79)*(.53+.57*rise)

func _update_sparks(t: float) -> void:
	sparks_ink.set_shader_parameter("phase",t)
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
	_update_shell(elapsed/duration)
	_update_sparks(elapsed/duration)
