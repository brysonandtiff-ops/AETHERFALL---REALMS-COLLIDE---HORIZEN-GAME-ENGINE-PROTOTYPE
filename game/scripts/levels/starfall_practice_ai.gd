extends "res://scripts/levels/starfall_practice_combat.gd"
## Local deck-limited training AI. No navmesh, final hero or multiplayer.
const HOME := Vector3(0, 4.5, 0)
const BOT_SPEED := 4.0
var bot_body: CharacterBody3D
var bot_mode := "GUARD"

func _ready() -> void:
	super._ready()
	bot_body = CharacterBody3D.new()
	bot_body.name = "TrainingBotBody"
	var collider := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 1.2
	shape.height = 3.0
	collider.shape = shape
	bot_body.add_child(collider)
	add_child(bot_body)
	bot_body.position = HOME
	opponent.reparent(bot_body)
	opponent.position = Vector3.ZERO

func in_range() -> bool:
	if pilot.global_position.distance_to(opponent.global_position) > ATTACK_RANGE:
		return false
	var query := PhysicsRayQueryParameters3D.create(pilot.global_position + Vector3.UP * 1.5, opponent.global_position)
	query.exclude = [pilot.get_rid(), bot_body.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _physics_process(delta: float) -> void:
	var was_alive: bool = opponent_state.alive()
	super._physics_process(delta)
	if not opponent_state.alive():
		bot_mode = "DOWN"
		bot_body.velocity = Vector3.ZERO
		bot_body.collision_layer = 0
		bot_body.collision_mask = 0
		return
	if not was_alive:
		bot_body.position = HOME
		bot_body.collision_layer = 1
		bot_body.collision_mask = 1
	var offset := pilot.position - bot_body.position
	offset.y = 0.0
	var distance := offset.length()
	var direction := Vector3.ZERO
	bot_mode = "GUARD"
	if player_state.alive() and distance < 24.0 and absf(pilot.position.y - 3.0) < 1.5:
		if opponent_state.health <= 25:
			bot_mode = "RETREAT"
			direction = -offset.normalized()
		elif distance > 7.0:
			bot_mode = "PURSUE"
			direction = offset.normalized()
		else:
			bot_mode = "ATTACK"
	var next := bot_body.position + direction * BOT_SPEED * delta
	# Conservative central-deck leash: no unsupported cross-map navigation.
	if absf(next.x) > 7.0 or absf(next.z) > 7.0:
		direction = Vector3.ZERO
	bot_body.velocity = Vector3(direction.x * BOT_SPEED, -0.1 if bot_body.is_on_floor() else bot_body.velocity.y - 24.0 * delta, direction.z * BOT_SPEED)
	bot_body.move_and_slide()
	if bot_body.position.y < 1.0:
		bot_body.position = HOME
		bot_body.velocity = Vector3.ZERO
	status.text += "\nBot: " + bot_mode
