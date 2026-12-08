extends "res://scripts/abilities/roster_trial.gd"

const Kits := preload("res://scripts/characters/roster_kits.gd")
const ACTION_MOTION: Array[StringName] = [&"RiftKnuckles", &"VaultDrive", &"GuardianIntercept", &"Breakthrough", &"Rescue"]
const MOVEMENT_MOTION: Array[StringName] = [&"Idle", &"March"]

var motion: AnimationPlayer

func _ready() -> void:
	configure({"id": "CHR_KRAIT", "name": "K.R.A.I.T.O.R"}, Kits.KITS.CHR_KRAIT, "", "Tank")
	super._ready()

func _setup_kit() -> void:
	super._setup_kit()
	motion = hero.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if motion:
		for clip in MOVEMENT_MOTION:
			if motion.has_animation(clip):
				motion.get_animation(clip).loop_mode = Animation.LOOP_LINEAR

func _reset_kit() -> void:
	super._reset_kit()
	if motion:
		motion.stop()
		motion.play(&"Idle")

func set_picker_paused(paused: bool) -> void:
	super.set_picker_paused(paused)
	if motion:
		motion.speed_scale = 0.0 if paused else 1.0

func _cast(action: int) -> bool:
	if not super._cast(action):
		return false
	if motion:
		var clip := ACTION_MOTION[action]
		if motion.current_animation == clip:
			motion.seek(0.0, true)
		else:
			motion.play(clip, 0.08)
	return true

func _animate_movement(speed: float, delta: float) -> void:
	if motion == null:
		super._animate_movement(speed, delta)
	elif not motion.is_playing() or motion.current_animation in MOVEMENT_MOTION:
		var clip := &"March" if speed > 0.13 else &"Idle"
		if motion.current_animation != clip:
			motion.play(clip, 0.13)
