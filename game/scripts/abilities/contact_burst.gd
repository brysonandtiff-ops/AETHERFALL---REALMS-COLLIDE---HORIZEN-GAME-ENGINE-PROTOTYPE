extends MultiMeshInstance3D
## A single reusable batch per recipient. Zero work between contacts.
const Parts := preload("res://scenes/levels/realms/unbound_reach/reach_parts.gd")
const Display := preload("res://scripts/ui/reach_display.gd")
enum Kind { HIT, SHIELD, HEAL }
const COLORS := [Color("ffd785"),Color("86dfff"),Color("85ffce")]
const LIFETIME := .31
var elapsed := 0.
var kind := Kind.HIT
var armor: Node3D
var intensity := 1.
var ink := ShaderMaterial.new()
var flare: MeshInstance3D
var star := ShaderMaterial.new()

func _ready() -> void:
	name = "ContactBurst"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.shader = preload("spark_light.gdshader")
	if Display.bloom and Display.graphics != Display.Graphics.PERFORMANCE:
		flare = MeshInstance3D.new()
		flare.mesh = Parts.mesh("Veil")
		flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flare.extra_cull_margin = 1.
		star.shader = preload("star_flare.gdshader")
		flare.material_override = star
		add_child(flare)
	material_override = ink
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = Parts.mesh("Spark")
	multimesh.instance_count = 8 if Display.graphics == Display.Graphics.PERFORMANCE else 15
	armor = get_parent().get_node_or_null("SentryArmor")
	clear()

func clear() -> void:
	if armor:
		armor.position = Vector3.ZERO
	hide()
	set_physics_process(false)

func trigger(effect: Kind, amount: float, origin: Vector3) -> void:
	# Merge twin strikes and rate-limit ongoing damage to one burst per wave.
	if visible and effect == kind and (elapsed < .07 or amount < 1.):
		return
	kind = effect
	intensity = clampf(.48+amount*.03,.48,1.28)
	if Display.reduced:
		clear()
		return
	ink.set_shader_parameter("pigment",COLORS[kind])
	if flare:
		star.set_shader_parameter("pigment",COLORS[kind])
		star.set_shader_parameter("kind",kind)
	if armor:
		var normal: Vector3 = (origin-get_parent().global_position).normalized()
		position = normal*.60 + Vector3.UP*.14
		basis = Basis.looking_at(normal,Vector3.UP if absf(normal.y)<.99 else Vector3.RIGHT)
	else:
		position = Vector3.UP*.16
	elapsed = 0.
	show()
	set_physics_process(true)
	_animate(0.)

func _physics_process(delta: float) -> void:
	var trial := get_parent().get_parent()
	if not trial.is_physics_processing():
		return
	elapsed += delta
	if elapsed >= LIFETIME or trial.finished or Display.reduced:
		clear()
	else:
		_animate(elapsed/LIFETIME)

func _animate(t: float) -> void:
	var out := 1.-(1.-t)*(1.-t)
	if armor:
		armor.position = basis.z*sin(t*TAU)*.11*(1.-t)*intensity
	ink.set_shader_parameter("phase",t)
	if flare:
		star.set_shader_parameter("phase",t)
		flare.scale = Vector3.ONE*(1.25+1.75*out)*intensity
	var reach := intensity*(.18+out*.8)
	for i in multimesh.instance_count:
		var angle := i*2.4
		var dir := Vector3(cos(angle),sin(angle),-.37)
		var at := dir*(reach*(.58+.42*absf(sin(i*7.)))) - Vector3.UP*t*t*.32
		if not armor:
			match kind:
				Kind.HEAL:
					var turn := angle+out*1.6
					dir = Vector3(-sin(turn)*.43,1.,cos(turn)*.43)
					at = Vector3(cos(turn)*.68,(.91+.6*sin(i*3.))*out-.36,sin(turn)*.68)
				Kind.SHIELD:
					dir = Vector3(cos(angle),sin(i*7.)*.84,sin(angle)).normalized()
					at = dir*(.62+.38*out)
					dir = Vector3.UP.cross(dir)
				_:
					dir = Vector3(cos(angle),sin(i*7.)*.91+.16,sin(angle)).normalized()
					at = dir*(.34+reach)-Vector3.UP*.71*t*t
		var length := Vector3(.94,intensity*1.45,.94) * (1.-t*t)
		var pose := Basis(Quaternion(Vector3.UP,dir.normalized())).scaled_local(length)
		multimesh.set_instance_transform(i,Transform3D(pose,at))
