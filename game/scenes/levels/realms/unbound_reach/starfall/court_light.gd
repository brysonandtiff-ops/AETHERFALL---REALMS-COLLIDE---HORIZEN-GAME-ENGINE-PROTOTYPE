extends MeshInstance3D
## The clock owns the objective. Lighting only reads it. All motion advances
## in simulation time so pausing and rematching are deterministic.
const Parts := preload("../reach_parts.gd")
const Display := preload("res://scripts/ui/reach_display.gd")
const Clock := preload("control.gd")
const SIDE := 512
const SCALE := SIDE / 80.
var ink := ShaderMaterial.new()
var crystal := ShaderMaterial.new()
var age := 0.
var change := 1.
var held_by := Clock.NEUTRAL
var floor_materials: Array[ShaderMaterial] = []
var feet := PackedVector4Array()

func setup(world) -> void:
	name = "WardFiligree"
	mesh = Parts.mesh("Sigil")
	scale = Vector3(world.WARD_RADIUS,1.,world.WARD_RADIUS)
	position.y = .029
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.shader = preload("ward.gdshader")
	crystal.shader = preload("keystone.gdshader")
	world.beacon.material_override = crystal
	ink.set_shader_parameter("detail",Display.graphics != Display.Graphics.PERFORMANCE)
	material_override = ink
	feet.resize(6)
	# The practice map's baked footings do not match these nine islands.
	# Build a small, shared RG mask from the actual pillars and parapets.
	var contacts := Image.create(SIDE,SIDE,false,Image.FORMAT_RG8)
	for child in world.get_children():
		if not child is StaticBody3D: continue
		if not (child.name.begins_with("GildedCover") or child.name.begins_with("PierShaft")): continue
		var shape := child.get_child(0).shape as BoxShape3D
		if shape: _stamp(contacts,child,shape.size*.5)
	var map := ImageTexture.create_from_image(contacts)
	for surface: ShaderMaterial in world.surface_materials.values():
		if surface.get_shader_parameter("surface_kind") in [0,2,5,6,7]:
			surface.set_shader_parameter("crossing",true)
			surface.set_shader_parameter("footings",map)
			floor_materials.append(surface)
	refresh(world,world.clock,0.)

func _stamp(image: Image, body: Node3D, half_size: Vector3) -> void:
	var pos := Vector2(body.position.x,body.position.z)
	var pixel := Vector2i(pos*SCALE+Vector2.ONE*SIDE*.5)
	var reach := ceili((half_size.length()+1.)*SCALE)
	var base := (body.position.y-half_size.y+8.)/48.
	for y in range(maxi(0,pixel.y-reach),mini(SIDE,pixel.y+reach)):
		for x in range(maxi(0,pixel.x-reach),mini(SIDE,pixel.x+reach)):
			var offset := (Vector2(x+.5,y+.5)-Vector2.ONE*SIDE*.5)/SCALE-pos
			var outside := offset.rotated(body.rotation.y).abs()-Vector2(half_size.x,half_size.z)
			var d := outside.max(Vector2.ZERO).length()
			var amount := .48*(1.-smoothstep(.01,.92,d))+.46*(1.-smoothstep(.0,.26,d))
			if amount>image.get_pixel(x,y).r: image.set_pixel(x,y,Color(amount,base,0.))

func refresh(world, clock: Clock, delta: float) -> void:
	if clock.owner == Clock.NEUTRAL and delta == 0.:
		age = 0.
		change = 1.
	if held_by != clock.owner:
		held_by = clock.owner
		change = 1. if Display.reduced or held_by == Clock.NEUTRAL else 0.
	if not Display.reduced:
		age += delta
		change = minf(1.,change+delta*1.25)
	ink.set_shader_parameter("age",age)
	crystal.set_shader_parameter("age",age)
	crystal.set_shader_parameter("hue",world.AURAS[held_by])
	crystal.set_shader_parameter("takeover",1.-change)
	ink.set_shader_parameter("change",change)
	ink.set_shader_parameter("holder",world.AURAS[held_by])
	ink.set_shader_parameter("challenger",world.AURAS[clock.challenger])
	ink.set_shader_parameter("progress",clock.progress)
	ink.set_shader_parameter("contested",clock.contested)
	world.lamp.light_energy = 2.3+clock.progress*.72+2.8*(1.-change)
	world.beacon.rotation.y = age*.35
	world.beacon.position.y = 5.15+.12*sin(age*1.58)
	if Display.graphics == Display.Graphics.PERFORMANCE or world.fighters.is_empty(): return
	for i in world.fighters.size():
		var actor = world.fighters[i]
		var p: Vector3 = actor.position
		feet[i] = Vector4(p.x,p.y,p.z,1. if actor.hp>0. else 0.)
	for surface in floor_materials:
		surface.set_shader_parameter("foot_shadows",true)
		surface.set_shader_parameter("feet",feet)
