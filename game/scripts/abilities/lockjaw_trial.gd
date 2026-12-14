extends "res://scripts/abilities/hero_arena_trial.gd"
## A close-range Damage prototype using the archived skeletal hound sculpt.

enum Action { BITE, POUNCE, REND, BACKSTEP }
const MELEE_REACH := 2.65
const POUNCE_REACH := 2.65
const POUNCE_TIME := 0.35
const POUNCE_SPEED := 14.0
const BACKSTEP_TIME := 0.24
const BACKSTEP_SPEED := 10.0
const BLEED_TIME := 2.4
const BLEED_PER_SECOND := 10.0
const LEG_NAMES := ["FrontL", "RearR", "FrontR", "RearL"]

var dash_left := 0.0
var dash_velocity := Vector2.ZERO
var pouncing := false
var bleed_left := 0.0
var bleed_ring: Node3D
var legs: Array[Node3D] = []
var leg_rest: Array[Vector3] = []
var gait_phase := 0.0

func _setup_kit() -> void:
	primary_range = MELEE_REACH
	if not world_motion:
		for name in LEG_NAMES:
			var leg := hero.find_child(name, true, false) as Node3D
			if leg == null:
				push_error("Lockjaw import is missing leg pivot " + name)
				continue
			legs.append(leg)
			leg_rest.append(leg.rotation)
	bleed_ring = ring(Vector3(0.0, 0.08, 0.0), 0.9, 0.055, Color("e84787"))

func _reset_kit() -> void:
	dash_left = 0.0
	dash_velocity = Vector2.ZERO
	pouncing = false
	bleed_left = 0.0
	bleed_ring.hide()
	gait_phase = 0.0
	hero.position.y = 0.0
	hero.rotation.x = 0.0
	for i in range(legs.size()):
		legs[i].rotation = leg_rest[i]

func _intended_velocity(move: Vector2) -> Vector2:
	if dash_left > 0.0:
		return dash_velocity
	return super._intended_velocity(move)

func _can_reach(distance: float) -> bool:
	var origin := player.global_position + Vector3.UP * shot_height
	var aim := sentry.global_position - origin
	var ahead := _aim_direction()
	return aim.length() <= distance and aim.normalized().dot(ahead) >= 0.68 \
			and _ray(origin, sentry.global_position).get("collider") == sentry

func _cast(action: int) -> bool:
	if action in [Action.POUNCE, Action.BACKSTEP] and (dash_left > 0.0 or not player.is_on_floor()):
		return false
	var facing := -player.global_basis.z
	match action:
		Action.BITE:
			if _can_reach(MELEE_REACH):
				sentry_hp = maxf(0.0, sentry_hp - 25.0)
				last_event = "Bite hit for 25"
				_show_trace(player.global_position + Vector3.UP * shot_height, sentry.global_position, Color("f5cba2"))
			else:
				last_event = "Bite missed · close the gap"
		Action.POUNCE:
			dash_velocity = Vector2(facing.x, facing.z) * POUNCE_SPEED
			dash_left = POUNCE_TIME
			pouncing = true
			last_event = "Pounce"
		Action.REND:
			if _can_reach(MELEE_REACH):
				sentry_hp = maxf(0.0, sentry_hp - 12.0)
				bleed_left = BLEED_TIME
				bleed_ring.position = sentry.position - Vector3.UP * (SENTRY_POSITION.y - 0.08)
				bleed_ring.show()
				last_event = "Rend · sentry bleeding"
			else:
				last_event = "Rend missed · close the gap"
		Action.BACKSTEP:
			dash_velocity = -Vector2(facing.x, facing.z) * BACKSTEP_SPEED
			dash_left = BACKSTEP_TIME
			last_event = "Backstep"
	return true

func _tick_kit(delta: float) -> void:
	if dash_left > 0.0:
		dash_left = maxf(0.0, dash_left - delta)
		if pouncing and _can_reach(POUNCE_REACH):
			sentry_hp = maxf(0.0, sentry_hp - 24.0)
			last_event = "Pounce hit for 24"
			dash_left = 0.0
		elif player.is_on_wall():
			last_event = "Cover stopped the pounce" if pouncing else "Cover stopped the backstep"
			dash_left = 0.0
		if dash_left <= 0.0:
			pouncing = false
	if bleed_left > 0.0:
		sentry_hp = maxf(0.0, sentry_hp - minf(delta, bleed_left) * BLEED_PER_SECOND)
		bleed_left = maxf(0.0, bleed_left - delta)
	bleed_ring.visible = bleed_left > 0.0 and sentry_hp > 0.0

func _animate_movement(speed_ratio: float, delta: float) -> void:
	gait_phase = fmod(gait_phase + delta * 12.0 * clampf(speed_ratio, 0.0, 1.4), TAU)
	var swing := sin(gait_phase) * 0.28 * minf(speed_ratio, 1.0)
	for i in range(legs.size()):
		var angle := swing if i < 2 else -swing
		var pose := leg_rest[i] + Vector3(angle, 0.0, 0.0)
		legs[i].rotation = legs[i].rotation.lerp(pose, minf(delta * 18.0, 1.0))
	var jump_height := sin(PI * dash_left / POUNCE_TIME) * 0.24 if pouncing else 0.0
	hero.position.y = move_toward(hero.position.y, jump_height, delta * 2.8)
	hero.rotation.x = move_toward(hero.rotation.x, -0.15 if pouncing else 0.0, delta * 2.4)
