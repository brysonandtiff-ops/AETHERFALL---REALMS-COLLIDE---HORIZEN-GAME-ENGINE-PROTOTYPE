extends "res://scripts/levels/starfall_v2_fixed.gd"
## Optional stationary practice opponent, not a final hero or multiplayer match.
const Combat = preload("res://scripts/combat/local_combat_state.gd")
const ATTACK_RANGE := 12.0
const ATTACK_DAMAGE := 25
var player_state = Combat.new(0, 100)
var opponent_state = Combat.new(1, 100)
var opponent: MeshInstance3D
var attack_delay := 0.0
var opponent_delay := 0.0
var respawn_delay := 0.0
var opponent_respawn := 0.0

func _ready() -> void:
	super._ready()
	opponent = MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 1.2
	mesh.height = 3.0
	opponent.mesh = mesh
	opponent.material_override = material(Color(0.85, 0.22, 0.18))
	add_child(opponent)
	opponent.position = Vector3(0, 4.5, 0)
	var layer := CanvasLayer.new()
	add_child(layer)
	var attack := Button.new()
	attack.text = "ATTACK (F)"
	layer.add_child(attack)
	attack.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	attack.offset_left = -180
	attack.offset_right = -16
	attack.offset_top = -80
	attack.offset_bottom = -16
	attack.pressed.connect(try_attack)

func in_range() -> bool:
	if pilot.global_position.distance_to(opponent.global_position) > ATTACK_RANGE:
		return false
	var query := PhysicsRayQueryParameters3D.create(pilot.global_position + Vector3.UP * 1.5, opponent.global_position)
	query.exclude = [pilot.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func try_attack() -> void:
	if attack_delay > 0.0 or not player_state.alive() or not opponent_state.alive() or not in_range():
		return
	attack_delay = 0.5
	player_state.hit(opponent_state, ATTACK_DAMAGE)
	if not opponent_state.alive():
		opponent.hide()
		opponent_respawn = 4.0

func _unhandled_key_input(event: InputEvent) -> void:
	super._unhandled_key_input(event)
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F:
		try_attack()

func swap_team() -> void:
	super.swap_team()
	player_state.team = team
	opponent_state.team = 1 - team

func _physics_process(delta: float) -> void:
	attack_delay = maxf(0.0, attack_delay - delta)
	opponent_delay = maxf(0.0, opponent_delay - delta)
	if not opponent_state.alive():
		opponent_respawn -= delta
		if opponent_respawn <= 0.0:
			opponent_state.respawn()
			opponent.show()
	if player_state.alive():
		super._physics_process(delta)
		if opponent_state.alive() and opponent_delay <= 0.0 and in_range():
			opponent_delay = 1.0
			opponent_state.hit(player_state, 10)
			if not player_state.alive():
				respawn_delay = 3.0
				hold = 0.0
	else:
		respawn_delay -= delta
		if respawn_delay <= 0.0:
			player_state.respawn()
			reset_pilot()
	status.text = "STARFALL PRACTICE / PROXY COMBAT\nHP %d | Opponent %d | Eliminations %d | Deaths %d\nBlue %d | Red %d | %s\nF / ATTACK | WASD / touch" % [player_state.health, opponent_state.health, player_state.eliminations, player_state.deaths, scores[0], scores[1], POINT_NAMES[active_point]]
