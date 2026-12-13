extends SubViewportContainer
## Presentation transforms live in the isolated model viewport.

const Display := preload("res://scripts/ui/reach_display.gd")
const MAX_LOOK_SWAY := Vector2(0.027, 0.019)
const FOLLOW_RATE := 13.0

@onready var model_camera: Camera3D = $ArmViewport/Camera
@onready var rim: DirectionalLight3D = $ArmViewport/Rim
@onready var resting_color := rim.light_color
@onready var resting_energy := rim.light_energy
var cast_color := Color.WHITE
var cast_light := 0.
var arms: Node3D
var rig_bounds := AABB()
var resting_pose := Transform3D.IDENTITY
var turn_sway := Vector2.ZERO
var local_motion := Vector2.ZERO
var cast_kick := 0.0
var stride := 0.0
var pace := 0.0

func _ready() -> void:
	resized.connect(fit_camera)

func mount(model: PackedScene) -> AnimationPlayer:
	arms = model.instantiate() as Node3D
	arms.name = "Arms"
	$ArmViewport.add_child(arms)
	$ArmViewport.msaa_3d = Display.antialiasing()
	preload("res://scripts/characters/hero_finish.gd").apply(arms)
	resting_pose = arms.transform
	rig_bounds = preload("res://scripts/characters/model_bounds.gd").of(arms)
	fit_camera()
	return arms.find_child("AnimationPlayer", true, false) as AnimationPlayer

func fit_camera() -> void:
	if size.y <= 0. or size.x <= 0. or not rig_bounds.has_volume():
		return
	# Frame the resting rig inside the width of the screen. Lift it above
	# the action bar without rotating or moving the world camera.
	var center := rig_bounds.get_center()
	var slope := tan(deg_to_rad(model_camera.fov * .5))
	var depth := maxf(-center.z, rig_bounds.size.x / (1.84 * slope * size.aspect()))
	# Taller rigs need room for the top of the pose during a cast.
	depth = maxf(depth, rig_bounds.size.y / (1.24 * slope))
	var clearance := clampf(120. / size.y, .15, .28)
	var below_center := minf(.205, .43 - clearance)
	model_camera.position = Vector3(0., center.y + depth * slope * 2. * below_center,
			center.z + depth)

func turn(delta: Vector2) -> void:
	turn_sway = (turn_sway - delta * 0.32).clamp(-MAX_LOOK_SWAY, MAX_LOOK_SWAY)

# Reuse the isolated viewport's rim. No additional per-pixel light or
# exposure change in the playfield, and the glint tracks the cast colour.
func kick(primary: bool, pigment := Color("79dfff")) -> void:
	if Display.reduced: return
	if Display.bloom:
		cast_color = pigment
		cast_light = .68 if primary else 1.
	cast_kick = maxf(cast_kick, 0.057 if primary else 0.034)

func clear_motion() -> void:
	turn_sway = Vector2.ZERO
	local_motion = Vector2.ZERO
	cast_kick = 0.0
	cast_light = 0.
	rim.light_color = resting_color
	rim.light_energy = resting_energy
	stride = 0.0
	pace = 0.0
	arms.transform = resting_pose

func _process(delta: float) -> void:
	if arms == null or not is_visible_in_tree():
		return
	if Display.reduced:
		clear_motion()
		return
	if cast_light>0.:
		cast_light = maxf(0.,cast_light-delta*3.35)
		rim.light_color = resting_color.lerp(cast_color,sqrt(cast_light))
		rim.light_energy = resting_energy+3.8*cast_light*cast_light
	var blend := 1.0 - exp(-FOLLOW_RATE * delta)
	turn_sway *= exp(-8.0 * delta)
	cast_kick *= exp(-10.0 * delta)
	var offsets := Vector3(turn_sway.x - local_motion.x * 0.021,
			-turn_sway.y - absf(local_motion.y) * 0.012, cast_kick + local_motion.y * 0.016)
	var pose := resting_pose
	# Gait follows actual travel. Ease out at a wall or on stick release.
	pace = lerpf(pace,local_motion.length(),blend)
	stride = fmod(stride + delta * 9.5 * pace,TAU)
	offsets.x += sin(stride) * .011 * pace
	offsets.y += cos(stride * 2.) * .008 * pace
	pose.origin += offsets
	pose.basis = pose.basis.rotated(Vector3.BACK, 0.50 * turn_sway.x - 0.023 * local_motion.x)
	arms.transform = arms.transform.interpolate_with(pose, blend)
