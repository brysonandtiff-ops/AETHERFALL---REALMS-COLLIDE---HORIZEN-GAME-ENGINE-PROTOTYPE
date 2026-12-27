extends CharacterBody3D
## Both sides use the same imported rigs, movement, cooldown and health rules.
const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const Bounds := preload("res://scripts/characters/model_bounds.gd")
const Finish := preload("res://scripts/characters/hero_finish.gd")
const Burst := preload("res://scripts/abilities/contact_burst.gd")
const Kits := preload("kits.gd")
const Display := preload("res://scripts/ui/reach_display.gd")
static var IDS := Kits.column("id")
static var NAMES := Kits.column("name")
static var ROLES := Kits.column("role")
static var HEALTH := Kits.column("hp")
static var REACH := Kits.column("reach")
static var POWER := Kits.column("power")
static var SPELLS := Kits.column("spells")
static var TIPS := Kits.column("tips")
static var COOLDOWNS := Kits.column("cooldowns")
const KRAIT := ["RiftKnuckles","VaultDrive","GuardianIntercept","Breakthrough","Rescue"]
const NYXARA := ["EclipseCrescent","UmbraScreen","Moonward","VoidGrasp","TotalEclipse"]
const SYPHRA := ["CrossSlash","Reach/Hijack","Glide","Reach/Tether","Reach/Dominion"]
const SyphraPoses := preload("res://scripts/abilities/syphra_poses.gd")
var role: String
var kit: String
var impact := 0.
var struck := {}
var bleed := 0.
var bleeder: int = -1
var defeat_left := 0.
var rest_transform: Transform3D

var team: int
var slot: int
var human := false
var hp := 0.
var barrier := 0.
var ward_left := 0.
var life := 0.
var immunity := 0.
var charge := 0.
var marks := 0.
var slow := 0.
var silence := 0.
var haste := 0.
var boost := 0.
var regen := 0.
var recoil := Vector3.ZERO
var dash := Vector3.ZERO
var dash_left := 0.
var grace := 0.
var jump_buffer := 0.
var combo := 0
var quiet := 0.
var cooldown := [0.,0.,0.,0.,0.]
var incoming := {}
var assist_until := {}
var mitigated := 0.
var assists := 0
var protected_by := -1
var captures := 0
var obstruction := 0.
var recoveries := 0
var kills := 0
var deaths := 0
var damage := 0.
var healing := 0.
var objective := 0.
var route: Array[Vector3] = []
var route_index := 0
var think := 0.
var reaction := 0.
var focus_id := 0
var steering := Vector3.ZERO
var body: Node3D
var motion: AnimationPlayer
var arms: AnimationPlayer
var burst := Burst.new()
var blocked := 0.
var evasive := 0.
var flash := 0.
const Outline := preload("foe_outline.gdshader")
var rim: ShaderMaterial

static func entry(id: int) -> Dictionary:
	for hero in Catalog.GROUPS[ROLES[id]]:
		if hero.id == IDS[id]: return hero
	return {}

static func view_model(id: int) -> PackedScene:
	var file: String = entry(id).get("viewmodel","Reach_FirstPerson.glb")
	if id == 0: file = "Kraitor_V5_Viewmodel.glb"
	if id == 3: file = "Damage_FirstPerson.glb"
	return load(Catalog.MODELS.path_join(IDS[id]).path_join(file))

func setup(id: int, side: int, local: bool, local_side := 0) -> void:
	slot = id
	role = ROLES[id]
	kit = IDS[id]
	team = side
	human = local
	name = NAMES[id].replace(".","")
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = .48
	floor_max_angle = deg_to_rad(48)
	floor_constant_speed = true
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .44
	capsule.height = 1.94
	shape.shape = capsule
	shape.position.y = .97
	add_child(shape)
	body = load(Catalog.model_path(entry(slot))).instantiate()
	add_child(body)
	Finish.apply(body)
	if team==local_side and not human: _fade_near_camera()
	elif team!=local_side: _outline()
	var bounds := Bounds.of(body,body.transform.affine_inverse())
	var factor := (2.48 if role=="Tank" else 2.1)/maxf(bounds.size.y,.1)
	body.rotation.y = PI
	body.scale = Vector3.ONE*factor
	var center := bounds.get_center()
	body.position = -(body.basis*Vector3(center.x,bounds.position.y,center.z))
	motion = body.find_child("AnimationPlayer",true,false)
	rest_transform = body.transform
	if kit=="CHR_Syphra": SyphraPoses.install(body,motion)
	add_child(burst)

# Teammates can cross the camera in either view. Dissolve only their
# nearest fragments, preserving depth, target markers and the original GLBs.
func _fade_near_camera() -> void:
	if DisplayServer.get_name()=="headless": return
	var variants := {}
	for part: MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		if not part.mesh or part.material_override: continue
		for i in part.mesh.get_surface_count():
			var source := part.get_active_material(i) as BaseMaterial3D
			if not source: continue
			if not variants.has(source):
				var fade := source.duplicate() as BaseMaterial3D
				fade.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
				fade.distance_fade_min_distance = 1.75
				fade.distance_fade_max_distance = 3.35
				variants[source] = fade
			part.set_surface_override_material(i,variants[source])

# Opponents carry a thin rim so they separate from a busy violet court.
func _outline() -> void:
	if DisplayServer.get_name()=="headless": return
	rim = ShaderMaterial.new()
	rim.shader = Outline
	rim.set_shader_parameter("tint",Display.FOE_TINTS.values()[Display.foe_tint])
	for part: MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		if part.mesh: part.material_overlay = rim

func respawn(at: Vector3, path: Array[Vector3]) -> void:
	collision_layer = 2
	impact = 0.
	bleed = 0.
	bleeder = -1
	struck.clear()
	defeat_left = 0.
	body.transform = rest_transform
	motion.stop()
	if arms: arms.stop()
	incoming.clear()
	assist_until.clear()
	protected_by = -1
	obstruction = 0.
	blocked = 0.
	evasive = 0.
	position = at+Vector3.UP*.08
	velocity = Vector3.ZERO
	rotation.y = 0. if team == 0 else PI
	hp = HEALTH[slot]
	life = 0.
	quiet = 0.
	immunity = 2.25
	for key in ["barrier","ward_left","slow","marks","silence","haste","boost","regen","dash_left","grace","jump_buffer","flash","reaction"]:
		set(key,0.)
	recoil = Vector3.ZERO
	combo = 0
	cooldown.fill(0.)
	route = path
	route_index = 0
	steering = Vector3.ZERO
	think = slot*.022
	focus_id = 0
	burst.clear()
	show()
	movement(0.)

func eye() -> Vector3:
	return position+Vector3.UP*1.58

func chest() -> Vector3:
	return position+Vector3.UP*1.18

func health_ratio() -> float:
	return hp/HEALTH[slot]

func charge_by(amount: float) -> void:
	charge = minf(100.,charge+amount)

func loop_motion(anim: AnimationPlayer, speed: float) -> void:
	if not anim: return
	if anim.is_playing() and anim.current_animation not in ["Idle","Stride","March"]: return
	var clip := "Idle" if speed < .35 else ("Stride" if anim.has_animation("Stride") else "March")
	if anim.current_animation != clip:
		anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		anim.play(clip,.14)
	anim.speed_scale = 1. if speed < .35 else clampf(speed/5.,.78,1.55)

func movement(speed: float) -> void:
	if body.visible: loop_motion(motion,speed)
	if arms and not body.visible: loop_motion(arms,speed)

func cast_motion(index: int) -> void:
	var arm := "Cast%d" % (int(Kits.ALL[slot].finisher) if index==4 else index+1)
	var world := arm
	match kit:
		"CHR_KRAIT":
			world = KRAIT[index]
			arm = world
		"CHR_Nyxara":
			world = NYXARA[index]
			arm = "Cast%d" % [1,2,3,5,4][index]
		"CHR_Syphra":
			world = SYPHRA[index]
			arm = "Cast%d" % [1,2,3,6,5][index]
	for anim in [motion,arms]:
		if not anim: continue
		var clip := world if anim == motion else arm
		anim.speed_scale = 1.03 if index==4 else (1.32 if index==0 else 1.16)
		anim.play(clip,.075 if index>0 else .035)
		anim.seek(0.,true)

# Everyone gives way, falls back from the hit and settles. Five match heroes
# also play their authored slump on the way down.
const FALL_SECONDS := .95

func defeat_seconds() -> float:
	return FALL_SECONDS

func flinch() -> void:
	if motion.has_animation("Flinch") and motion.current_animation=="Idle": motion.play("Flinch",.05)

func celebrate() -> void:
	if motion.has_animation("Victory"): motion.play("Victory",.2)

func drop(delta: float, reduced: bool) -> void:
	if reduced or defeat_left<=0.:
		hide()
		return
	defeat_left = maxf(0.,defeat_left-delta)
	if motion.has_animation("Defeat") and motion.assigned_animation!="Defeat":
		motion.play("Defeat",.06,1.9)
	var t := 1.-defeat_left/FALL_SECONDS
	var topple := smoothstep(.06,.62,t)
	topple *= topple
	var bounce := sin(clampf((t-.6)/.2,0.,1.)*PI)*.05
	var angle := topple*1.42-bounce
	var side := .16 if slot%2 else -.16
	var fallen := Basis.from_euler(Vector3(angle,0.,side*topple))
	body.transform = Transform3D(fallen,Vector3.UP*(.16*topple-.5*smoothstep(.82,1.,t)))*rest_transform
	if defeat_left==0.: hide()

func tick(delta: float) -> void:
	for i in 5: cooldown[i] = maxf(0.,cooldown[i]-delta)
	for key in ["immunity","ward_left","marks","slow","silence","haste","boost","regen","flash"]:
		if get(key)>0.: set(key,maxf(0.,get(key)-delta))
	if ward_left <= 0.: barrier = 0.
	quiet += delta
	if quiet > 2.: combo = 0
	if quiet > 5. or regen > 0.:
		hp = minf(HEALTH[slot],hp+delta*(16. if regen>0. else 10.))
	charge_by(delta*1.85)

func drive(direction: Vector3, sprint: bool, delta: float) -> void:
	# The same acceleration and floor snap work on the flat court and both ramps.
	var speed := 5.65 if role!="Tank" else 5.15
	if sprint: speed *= 1.34
	if slow > 0.: speed *= .51
	if haste > 0.: speed *= 1.32
	var grounded := is_on_floor()
	grace = .115 if grounded else maxf(0.,grace-delta)
	var planar := Vector3(velocity.x,0,velocity.z)
	var reversing := planar.dot(direction) < -.01
	var accel := (79. if direction.is_zero_approx() or reversing else 58.) if grounded else 19.
	planar = planar.move_toward(direction.limit_length()*speed,accel*delta)
	if dash_left > 0.:
		planar = dash*minf(1.,dash_left/delta)
		dash_left = maxf(0.,dash_left-delta)
	velocity.x = planar.x + recoil.x
	velocity.z = planar.z + recoil.z
	if jump_buffer > 0. and grace > 0.:
		velocity.y = 7.6
		jump_buffer = 0.
		grace = 0.
	else:
		velocity.y = maxf(-38.,velocity.y-22.*delta)
	jump_buffer = maxf(0.,jump_buffer-delta)
	move_and_slide()
	velocity.x -= recoil.x
	velocity.z -= recoil.z
	recoil = recoil.move_toward(Vector3.ZERO,delta*59.)
	if dash_left <= 0.:
		var limited := Vector2(velocity.x,velocity.z).limit_length(speed)
		velocity.x = limited.x
		velocity.z = limited.y
	movement(Vector2(get_real_velocity().x,get_real_velocity().z).length())
