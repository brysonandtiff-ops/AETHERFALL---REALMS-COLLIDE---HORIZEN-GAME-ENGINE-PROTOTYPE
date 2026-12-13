extends Node3D
## Fixed budgets per effect so a busy team fight cannot spawn unbounded nodes,
## materials, lights or tweens. Simulation ticks own playback and pausing.
const Display := preload("res://scripts/ui/reach_display.gd")
const Parts := preload("../reach_parts.gd")
const Fighter := preload("fighter.gd")
const RIBBON := preload("ribbon.gdshader")
const SHOCK := preload("shock.gdshader")
const SHELL := preload("res://scripts/abilities/cast_volume.gdshader")
const FLARE := preload("res://scripts/abilities/star_flare.gdshader")
const HUES := [Color("86eaff"),Color("c19bff"),Color("ffb548"),Color("ff62e7"),Color("53ffb4"),Color("7dcdff")]

class Trace extends MeshInstance3D:
	var age := 0.
	var life := 0.
	var ink := ShaderMaterial.new()
	var follow: CharacterBody3D
	var start := Vector3.ZERO
	var radius := 0.
	var volume := false

	func span(a: Vector3, b: Vector3, width: float) -> void:
		position = (a+b)*.5
		var axis := (b-a).normalized()
		if axis.is_zero_approx(): return
		basis = Basis.looking_at(axis,Vector3.RIGHT if absf(axis.y)>.99 else Vector3.UP)
		scale = Vector3(width,width,maxf(.01,a.distance_to(b)))

	func update() -> void:
		var t := minf(1.,age/life)
		ink.set_shader_parameter("progress" if volume else "phase",t)
		if follow:
			# Sample actual movement, including a dash stopped by a wall.
			if age<=.26: span(start,follow.position+Vector3.UP*.93,.89)
		if volume:
			var size := radius*(.65+.35*(1.-pow(1.-t,3.)))
			scale.x = size
			scale.z = size

var pools := {}
var running: Array[Trace] = []
var low := Display.graphics == Display.Graphics.PERFORMANCE
var flash: OmniLight3D
var light_left := 0.

func _ready() -> void:
	name = "SpellLight"
	if Display.bloom and not low and not Display.reduced:
		flash = OmniLight3D.new()
		flash.omni_range = 6.
		flash.omni_attenuation = 1.5
		add_child(flash)
		flash.hide()

func _take(shader: Shader, part: String, limit: int, life: float, color: Color) -> Trace:
	if not pools.has(shader): pools[shader] = []
	var group: Array = pools[shader]
	var effect: Trace
	for item: Trace in group:
		if not item.visible:
			effect = item
			break
	if not effect:
		if group.size() >= limit:
			effect = group.pop_front()
			running.erase(effect)
		else:
			effect = Trace.new()
			effect.mesh = Parts.mesh(part)
			effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			effect.ink.shader = shader
			effect.ink.render_priority = 2
			effect.material_override = effect.ink
			effect.extra_cull_margin = 1.6
			add_child(effect)
		group.append(effect)
	effect.life = life
	effect.age = 0.
	effect.transform = Transform3D.IDENTITY
	effect.volume = shader == SHELL
	effect.follow = null
	effect.ink.set_shader_parameter("pigment",color)
	effect.ink.set_shader_parameter("progress" if effect.volume else "phase",0.)
	effect.show()
	running.append(effect)
	return effect

func ray(a: Vector3, b: Vector3, color: Color, width: float, slot: int) -> void:
	if a.distance_squared_to(b)<.008: return
	var trace := _take(RIBBON,"Veil",6 if low else 12,.12 if Display.reduced else .24,color)
	trace.span(a,b,width*5.1)
	trace.ink.set_shader_parameter("wake",false)
	trace.ink.set_shader_parameter("seed",float(slot))
	if low or Display.reduced: return
	var tip := _take(FLARE,"Veil",8,.19,color)
	tip.position = b
	tip.scale = Vector3.ONE*clampf(width*29.,1.3,2.6)
	tip.ink.set_shader_parameter("kind",0)

func wake(actor: Fighter, color: Color) -> void:
	if Display.reduced or low: return
	var trail := _take(RIBBON,"Veil",12,.47,color)
	trail.start = actor.position+Vector3.UP*.93
	trail.follow = actor
	trail.span(trail.start,trail.start+actor.dash*.002,.89)
	trail.ink.set_shader_parameter("wake",true)
	trail.ink.set_shader_parameter("seed",float(actor.slot))

func pulse(at: Vector3, radius: float, color: Color, slot: int, charged: bool) -> void:
	var trace := _take(SHOCK,"Sigil",5 if low else 10,.79 if charged else .44,color)
	trace.position = at+Vector3.UP*.075
	trace.scale = Vector3(radius,1.,radius)
	trace.ink.set_shader_parameter("seed",float(slot))
	trace.ink.set_shader_parameter("charged",charged)
	if Display.reduced:
		trace.life = .21
		trace.ink.set_shader_parameter("phase",.58)
	if charged and flash:
		flash.position = at+Vector3.UP*1.6
		flash.light_color = color
		light_left = .52
		flash.light_energy = 2.45
		flash.show()

func shell(actor: Fighter, color: Color, form: int, radius: float) -> void:
	if Display.reduced or (low and form!=5): return
	var trace := _take(SHELL,"Dome",3 if low else 8,[.3,.32,.35,.64,.68,.76][form],color)
	trace.radius = radius
	trace.position = actor.position
	trace.basis = actor.basis
	trace.scale = Vector3(radius,3.65 if form==5 else 2.54,radius)
	trace.ink.set_shader_parameter("form",form)
	trace.update()

func advance(delta: float) -> void:
	if light_left>0.:
		light_left = maxf(0.,light_left-delta)
		flash.light_energy = 2.45*pow(light_left/.52,2.)
		flash.visible = light_left>0.
	for index in range(running.size()-1,-1,-1):
		var effect := running[index]
		effect.age += delta
		if effect.age >= effect.life:
			effect.hide()
			effect.follow = null
			running.remove_at(index)
		elif not Display.reduced:
			effect.update()

func reset() -> void:
	for effect in running:
		effect.hide()
		effect.follow = null
	running.clear()
	light_left = 0.
	if flash: flash.hide()
