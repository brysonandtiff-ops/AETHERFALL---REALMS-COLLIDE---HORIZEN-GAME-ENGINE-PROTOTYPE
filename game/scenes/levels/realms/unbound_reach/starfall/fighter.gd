extends CharacterBody3D
## Both sides use the same imported rigs, movement, cooldown and health rules.
const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const Bounds := preload("res://scripts/characters/model_bounds.gd")
const Finish := preload("res://scripts/characters/hero_finish.gd")
const Burst := preload("res://scripts/abilities/contact_burst.gd")
const IDS := ["CHR_KRAIT","CHR_Nyxara","CHR_Solsera","CHR_Syphra","CHR_Symbion","CHR_Temporis"]
const NAMES := ["K.R.A.I.T.O.R","Nyxara","Solsera","Syphra","Symbion","Temporis"]
const ROLES := ["Tank","Tank","Damage","Damage","Support","Support"]
const HEALTH := [260.,254.,150.,178.,164.,166.]
const REACH := [4.6,18.,38.,4.2,24.,27.]
const POWER := [30.,26.,23.,27.,19.,19.]
const SPELLS := [
	["KNUCKLES","VAULT","INTERCEPT","BREACH","RESCUE"],
	["CRESCENT","SCREEN","MOONWARD","GRASP","ECLIPSE"],
	["THREAD","STEP","VOLLEY","MARK","DAYBREAK"],
	["KHOPESH","SONAR","GLIDE","TETHER","DOMINION"],
	["LASH","LINK","SPORE","FORGE","FUSION"],
	["BEAM","ANCHOR","REWIND","DILATION","RESET"],
]
const TIPS := [
	["Strike close. Every third hit deals bonus damage.","Dash in your movement direction.","Shield a nearby ally and yourself.","Slam and knock enemies back.","Heal and shield your nearby team."],
	["Fire a crescent at a visible foe.","Raise a strong personal barrier.","Shield the most wounded nearby ally.","Pull a visible enemy towards you.","Slow enemies and ward nearby allies."],
	["Long range shot. Aim high for a critical hit.","Dash and briefly gain speed.","Strike enemies around your target.","Expose a foe to extra damage.","Rain light on a visible group."],
	["Slash enemies at close range.","Drain a foe to gain shield and silence them.","Glide into battle with a brief ward.","Pull a visible foe into melee.","Shatter nearby shields and silence enemies."],
	["Heal a targeted ally or damage a foe.","Regenerate your weakest nearby ally.","Heal and cleanse nearby allies.","Give an ally armor and extra damage.","Heal the team and empower their attacks."],
	["Heal a targeted ally or damage a foe.","Shield a teammate and speed them up.","Restore health and shorten ally cooldowns.","Slow visible enemies around a target.","Restore the team and refresh skills."],
]
const COOLDOWNS := [[.53,3.5,7.,6.,0.],[.61,8.,6.,6.,0.],[.53,4.,6.,6.,0.],
	[.37,6.,3.6,5.,0.],[.59,6.,7.,7.,0.],[.52,6.,7.,6.,0.]]
const KRAIT := ["RiftKnuckles","VaultDrive","GuardianIntercept","Breakthrough","Rescue"]
const NYXARA := ["EclipseCrescent","UmbraScreen","Moonward","VoidGrasp","TotalEclipse"]
const SYPHRA := ["CrossSlash","CrossSlash","Glide","CrossSlash","CrossSlash"]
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

static func entry(id: int) -> Dictionary:
	for hero in Catalog.GROUPS[ROLES[id]]:
		if hero.id == IDS[id]: return hero
	return {}

static func view_model(id: int) -> PackedScene:
	var file: String = entry(id).get("viewmodel","Reach_FirstPerson.glb")
	if id == 0: file = "Kraitor_V5_Viewmodel.glb"
	if id == 3: file = "Damage_FirstPerson.glb"
	return load(Catalog.MODELS.path_join(IDS[id]).path_join(file))

func setup(id: int, side: int, local: bool) -> void:
	slot = id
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
	if team==0 and not human: _fade_near_camera()
	var bounds := Bounds.of(body,body.transform.affine_inverse())
	var factor := (2.48 if slot < 2 else 2.1)/maxf(bounds.size.y,.1)
	body.rotation.y = PI
	body.scale = Vector3.ONE*factor
	var center := bounds.get_center()
	body.position = -(body.basis*Vector3(center.x,bounds.position.y,center.z))
	motion = body.find_child("AnimationPlayer",true,false)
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

func respawn(at: Vector3, path: Array[Vector3]) -> void:
	collision_layer = 2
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
	var arm := "Cast%d" % (index+1)
	var world := arm
	match slot:
		0:
			world = KRAIT[index]
			arm = world
		1:
			world = NYXARA[index]
			arm = "Cast%d" % [1,2,3,5,4][index]
		3:
			world = SYPHRA[index]
			arm = "Cast%d" % [1,2,3,6,5][index]
	for anim in [motion,arms]:
		if not anim: continue
		var clip := world if anim == motion else arm
		anim.speed_scale = 1.18
		anim.play(clip,.045)
		anim.seek(0.,true)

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
	var speed := 5.65 if slot >= 2 else 5.15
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
