extends SubViewportContainer
## Presentation transforms live in the isolated model viewport.

const Display := preload("res://scripts/ui/reach_display.gd")
const MAX_LOOK_SWAY := Vector2(0.027, 0.019)
const FOLLOW_RATE := 13.0

@onready var model_camera: Camera3D = $ArmViewport/Camera
var arms: Node3D
var resting_pose := Transform3D.IDENTITY
var turn_sway := Vector2.ZERO
var local_motion := Vector2.ZERO
var cast_kick := 0.0

func _ready() -> void:
	resized.connect(fit_camera)

func mount(model: PackedScene) -> AnimationPlayer:
	arms = model.instantiate() as Node3D
	arms.name = "Arms"
	$ArmViewport.add_child(arms)
	resting_pose = arms.transform
	fit_camera()
	return arms.find_child("AnimationPlayer", true, false) as AnimationPlayer

func fit_camera() -> void:
	if size.y <= 0.0:
		return
	# Back the lens away in portrait to clear the two-row action bar.
	var framing := clampf(size.aspect() / 1.47, 0.41, 1.0)
	model_camera.position = Vector3(0.0, 0.29 * (1.0 - framing) - .052 * framing, 0.58 * (1.0 / framing - 1.0))

func turn(delta: Vector2) -> void:
	turn_sway = (turn_sway - delta * 0.32).clamp(-MAX_LOOK_SWAY, MAX_LOOK_SWAY)

func kick(primary: bool) -> void:
	cast_kick = maxf(cast_kick, 0.057 if primary else 0.034)

func clear_motion() -> void:
	turn_sway = Vector2.ZERO
	local_motion = Vector2.ZERO
	cast_kick = 0.0
	arms.transform = resting_pose

func _process(delta: float) -> void:
	if not visible or arms == null:
		return
	if Display.reduced:
		clear_motion()
		return
	var blend := 1.0 - exp(-FOLLOW_RATE * delta)
	turn_sway *= exp(-8.0 * delta)
	cast_kick *= exp(-10.0 * delta)
	var offsets := Vector3(turn_sway.x - local_motion.x * 0.021,
			-turn_sway.y - absf(local_motion.y) * 0.012, cast_kick + local_motion.y * 0.016)
	var pose := resting_pose
	pose.origin += offsets
	pose.basis = pose.basis.rotated(Vector3.BACK, 0.50 * turn_sway.x - 0.023 * local_motion.x)
	arms.transform = arms.transform.interpolate_with(pose, blend)
