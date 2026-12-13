extends "res://scripts/abilities/hero_arena_trial.gd"
## ThornDell's archived blockout and trial-only tank kit.

enum Action { ATTACK, ROOT, VENOM, GUARD }
const ThornDellMotion := preload("res://scripts/characters/thorndell_motion.gd")
const FIELD_RADIUS := 2.8
const FIELD_DPS := 12.0
const GUARD_REDUCTION := 0.60
const ACTION_GESTURES := [&"attack", &"root", &"venom", &"guard"]

var motion: ThornDellMotion
var wall: StaticBody3D
var venom: Node3D
var guard: Node3D
var wall_left := 0.0
var venom_left := 0.0
var guard_left := 0.0

func _setup_kit() -> void:
	if not world_motion:
		motion = ThornDellMotion.new(hero)
	wall = StaticBody3D.new()
	wall.name = "RootBulwark"
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.25, 2.65, 0.68)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.size.y * 0.5
	wall.add_child(collider)
	add_child(wall)
	for i in range(7):
		var height := 2.3 + float(i % 3) * 0.23
		var x := (i - 3) * 0.44
		var post := drum("RootPost", Vector3(x, height * 0.5, 0.0), 0.25, height, Color("54412c"))
		post.reparent(wall, false)
		post.rotation.z = (i - 3) * -0.035
		var thorn := shard(Vector3(x, height - 0.17, 0.0), 0.25, 0.41, GREEN, true)
		thorn.reparent(wall, false)
	venom = Node3D.new()
	venom.name = "VenomField"
	add_child(venom)
	for radius in [FIELD_RADIUS, 1.9, 0.9]:
		var ring_view := ring(Vector3(0.0, 0.08, 0.0), radius, 0.045, Color("aadf45"))
		ring_view.reparent(venom, false)
	guard = Node3D.new()
	guard.name = "GuardAura"
	player.add_child(guard)
	for height in [0.15, 0.52, 0.9]:
		var ring_view := ring(Vector3(0.0, height, 0.0), 1.65 - height * 0.25, 0.047, CYAN)
		ring_view.reparent(guard, false)

func _reset_kit() -> void:
	wall_left = 0.0
	venom_left = 0.0
	guard_left = 0.0
	wall.collision_layer = 0
	wall.hide()
	venom.hide()
	guard.hide()
	if motion:
		motion.reset()

func _cast(action: int) -> bool:
	var forward := -player.global_basis.z
	match action:
		Action.ATTACK:
			var origin := _eye()
			var aim := sentry.global_position - origin
			var endpoint := origin + _aim_direction() * 11.0
			if aim.length() < 11.0 and aim.normalized().dot(_aim_direction()) > 0.78:
				endpoint = sentry.global_position
			var hit := _ray(origin, endpoint)
			if hit.get("collider") == sentry:
				sentry_hp = maxf(0.0, sentry_hp - 25.0)
				last_event = "Attack hit"
			else:
				last_event = "Attack missed"
			_show_trace(origin, hit.get("position", endpoint), GREEN)
		Action.ROOT:
			wall.position = player.position + forward * 2.2
			wall.rotation.y = player.rotation.y
			wall.collision_layer = ROOT_LAYER
			wall.show()
			wall_left = 2.5
			last_event = "Root Bulwark raised"
		Action.VENOM:
			venom.position = player.position + forward * 5.0
			venom.show()
			venom_left = 3.5
			last_event = "Venom Field active"
		Action.GUARD:
			guard.show()
			guard_left = 2.0
			last_event = "Guard Aura active"
	if motion:
		motion.play_gesture(ACTION_GESTURES[action])
	return true

func _tick_kit(delta: float) -> void:
	wall_left = maxf(0.0, wall_left - delta)
	guard_left = maxf(0.0, guard_left - delta)
	if wall_left <= 0.0 and wall.visible:
		wall.collision_layer = 0
		wall.hide()
	guard.visible = guard_left > 0.0
	if venom_left > 0.0:
		if venom.position.distance_to(sentry.position - Vector3.UP * SENTRY_POSITION.y) < FIELD_RADIUS:
			sentry_hp = maxf(0.0, sentry_hp - FIELD_DPS * minf(delta, venom_left))
		venom_left = maxf(0.0, venom_left - delta)
		venom.visible = venom_left > 0.0

func _animate_movement(speed_ratio: float, _delta: float) -> void:
	if motion:
		motion.set_move_ratio(speed_ratio)

func _incoming_damage(damage: float) -> float:
	return damage * (1.0 - GUARD_REDUCTION if guard_left > 0.0 else 1.0)

func _cover_message(collider: Object) -> String:
	return "Root Bulwark blocked the shot" if collider == wall else super._cover_message(collider)

func _update_hud() -> void:
	super._update_hud()
	if guard_left > 0:
		hud.protection = "Guard · %.1fs" % guard_left
