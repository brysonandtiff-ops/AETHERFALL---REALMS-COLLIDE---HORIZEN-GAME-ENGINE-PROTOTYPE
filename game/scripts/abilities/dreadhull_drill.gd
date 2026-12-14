extends "res://scripts/abilities/hero_arena_trial.gd"
## Dreadhull's salvage kit against a single practice sentry.

enum Action { SNARE, RECALL, BULWARK, DRAG, FORGE }

const DEBRIS_STARTS := [Vector3(-1.65, 0, 1.3), Vector3(2.35, 0, 1.75),
		Vector3(-3.8, 0, -0.9), Vector3(3.8, 0, -2.1), Vector3(1.6, 0, -3.65)]
const COVER_SIZE := Vector3(2.45, 1.9, 0.38)
const AURA_RADIUS := 3.45
const FORGE_RADIUS := 4.0
const MAX_ARMOR := 45.0
const MAX_CHARGE := 40.0
const GOLD_SCRAP := Color("af8950")
const BRINE := Color("51e6d8")

var debris: Array[Node3D] = []
var salvage := 0
var armor := 0.0
var charge := 0.0
var bulwark: StaticBody3D
var barrier_integrity := 0.0
var barrier_time := 0.0
var forge: Node3D
var forge_time := 0.0
var forge_reclaim := 0.0
var forge_cover: Array[StaticBody3D] = []
var stride := 0.0

func _setup_kit() -> void:
	primary_range = 9.
	var halo := ring(Vector3(0, 0.065, 0), 0.96, 0.038, BRINE)
	halo.reparent(hero, false)
	for pad in DEBRIS_STARTS:
		var pile := Node3D.new()
		pile.name = "Salvage"
		add_child(pile, true)
		var chunk := box("Wreckage", Vector3(0.0, 0.24, 0), Vector3(0.57, 0.48, 0.54), GOLD_SCRAP, false)
		chunk.rotation.y = 0.42
		chunk.reparent(pile, false)
		var light := shard(Vector3(0, 0.37, 0), 0.16, 0.3, BRINE, true)
		light.reparent(pile, false)
		pile.position = pad
		debris.append(pile)
	forge = ring(Vector3.ZERO, FORGE_RADIUS, 0.075, BRINE)
	forge.name = "GraveyardForge"

func _reset_kit() -> void:
	stride = 0.0
	hero.position.y = 0.0
	hero.rotation.z = 0.0
	sentry.position = SENTRY_POSITION
	salvage = 0
	armor = 0.0
	charge = 0.0
	for i in range(debris.size()):
		debris[i].position = DEBRIS_STARTS[i]
		debris[i].show()
	_clear_bulwark()
	_clear_forge()

func _cast(action: int) -> bool:
	match action:
		Action.SNARE:
			return _snare()
		Action.RECALL:
			var count := _reclaim(player.position, 3.2)
			last_event = "Reclaimed %d wreckage" % count if count else "Move near the marked wreckage"
			return count > 0
		Action.BULWARK:
			return _reforge()
		Action.DRAG:
			if not _pull_sentry(15.0, 2.2):
				last_event = "Wreckline needs a clear target ahead"
				return false
			until_shot = minf(until_shot + 0.85, SENTRY_PERIOD + 0.85)
			for pile in debris:
				if pile.visible and pile.position.distance_to(sentry.position) < 3.0:
					_draw_debris(pile)
			last_event = "Wreckline disrupted the sentry"
		Action.FORGE:
			return _raise_forge()
	return true

func _snare() -> bool:
	if _pull_sentry(18.0, 1.6):
		last_event = "Dredge Snare hit and pulled the sentry"
		return true
	for pile in debris:
		var target: Vector3 = pile.global_position + Vector3.UP * 0.5
		if pile.visible and _in_dredge_cone(target, 8.5) and _ray(_dredge_origin(), target).is_empty():
			_draw_debris(pile)
			last_event = "Dredge Snare pulled wreckage"
			return true
	last_event = "Dredge Snare needs a clear target ahead"
	return false

func _dredge_origin() -> Vector3:
	return player.global_position + Vector3.UP * shot_height

func _in_dredge_cone(target: Vector3, reach: float) -> bool:
	var offset := target - _dredge_origin()
	return offset.length() <= reach and offset.normalized().dot(_aim_direction()) >= 0.68

func _pull_sentry(damage: float, distance: float) -> bool:
	var target := sentry.global_position
	var origin := _dredge_origin()
	if not _in_dredge_cone(target, primary_range) or _ray(origin, target).get("collider") != sentry:
		return false
	var offset := Vector3(origin.x - target.x, 0.0, origin.z - target.z)
	var pull := offset.normalized() * clampf(offset.length() - 1.8, 0.0, distance)
	var collision := KinematicCollision3D.new()
	if sentry.test_move(sentry.global_transform, pull, collision):
		pull = collision.get_travel()
	# The drill keeps the sentry on the arena deck.
	if Vector2(target.x + pull.x, target.z + pull.z).length() < 7.0:
		sentry.global_position += pull
	sentry_hp = maxf(0.0, sentry_hp - damage)
	_show_trace(origin, target, BRINE)
	return true

func _draw_debris(pile: Node3D) -> void:
	var candidate := pile.position.move_toward(Vector3(player.position.x, 0, player.position.z), 2.0)
	if _ray(pile.position + Vector3.UP * 0.6, candidate + Vector3.UP * 0.6).is_empty():
		_show_trace(_dredge_origin(), pile.position + Vector3.UP * 0.45, BRINE)
		pile.position = candidate

func _reclaim(center: Vector3, radius: float) -> int:
	var count := 0
	for pile in debris:
		if pile.visible and center.distance_to(pile.position) <= radius \
				and _ray(center + Vector3.UP, pile.position + Vector3.UP).is_empty():
			pile.hide()
			count += 1
	salvage += count
	armor = minf(MAX_ARMOR, armor + 9.0 * count)
	player_hp = minf(max_hp, player_hp + 6.0 * count)
	return count

func _reforge() -> bool:
	if salvage == 0:
		last_event = "Recall wreckage to build the Bulwark"
		return false
	var placement := _cover_placement(player.position - player.global_basis.z * 1.75, COVER_SIZE)
	if not placement.is_finite():
		last_event = "Bulwark needs clear, level ground ahead"
		return false
	_clear_bulwark()
	salvage -= 1
	var empowered := _spend_charge()
	barrier_integrity = 42.0 + empowered * 28.0
	barrier_time = 4.0 + empowered * 2.0
	bulwark = _spawn_cover("ReforgedBulwark", placement, COVER_SIZE)
	last_event = "Sunken Claim empowered the Bulwark" if empowered else "Bulwark reforged"
	return true

func _raise_forge() -> bool:
	if not player.is_on_floor():
		last_event = "Graveyard Forge needs solid ground"
		return false
	_clear_forge()
	forge.position = player.position + Vector3.UP * 0.09
	forge_time = 6.0 + _spend_charge() * 2.0
	forge.show()
	var wreck_size := Vector3(1.25, 1.5, 0.64)
	for side in [-1.0, 1.0]:
		var ahead := player.position + player.global_basis * Vector3(side * 2.0, 0.0, -1.9)
		var placement := _cover_placement(ahead, wreck_size)
		if placement.is_finite():
			forge_cover.append(_spawn_cover("ForgeWreckage", placement, wreck_size))
	last_event = "Graveyard Forge active · fight inside the ring"
	return true

func _cover_placement(ahead: Vector3, size: Vector3) -> Vector3:
	var state := get_world_3d().direct_space_state
	var floor_ray := PhysicsRayQueryParameters3D.create(ahead + Vector3.UP, ahead - Vector3.UP * 0.75, 1)
	var ground := state.intersect_ray(floor_ray)
	if ground.is_empty() or ground.normal.y < 0.75 or absf(ground.position.y - player.position.y) > 0.4:
		return Vector3.INF
	var placement: Vector3 = ground.position + Vector3.UP * (size.y / 2.0 + 0.05)
	var clearance := PhysicsShapeQueryParameters3D.new()
	var volume := BoxShape3D.new()
	volume.size = size
	clearance.shape = volume
	clearance.transform = Transform3D(player.global_basis, placement)
	clearance.collision_mask = SHOT_LAYERS | player.collision_layer
	return placement if state.intersect_shape(clearance, 1).is_empty() else Vector3.INF

func _spawn_cover(label: String, placement: Vector3, size: Vector3) -> StaticBody3D:
	var wall := box(label, placement, size, Color("566f6b")) as StaticBody3D
	wall.rotation.y = player.rotation.y
	wall.collision_layer = ROOT_LAYER | 1
	var band := box("BrineBand", Vector3(0, size.y * 0.25, 0), Vector3(size.x * 0.9, 0.13, size.z + 0.02), BRINE, false, true)
	band.reparent(wall, false)
	return wall

func _spend_charge() -> float:
	if charge < MAX_CHARGE:
		return 0.0
	charge = 0.0
	return 1.0

func _clear_bulwark() -> void:
	if is_instance_valid(bulwark):
		bulwark.collision_layer = 0
		bulwark.queue_free()
	bulwark = null
	barrier_integrity = 0.0
	barrier_time = 0.0

func _clear_forge() -> void:
	for wall in forge_cover:
		wall.collision_layer = 0
		wall.queue_free()
	forge_cover.clear()
	forge_time = 0.0
	forge_reclaim = 0.0
	forge.hide()

func _cover_message(collider: Object) -> String:
	if bulwark == null or collider != bulwark:
		return super._cover_message(collider)
	charge = minf(MAX_CHARGE, charge + minf(barrier_integrity, SENTRY_DAMAGE))
	barrier_integrity -= SENTRY_DAMAGE
	if barrier_integrity <= 0.0:
		_clear_bulwark()
		return "Bulwark broke after absorbing the shot"
	return "Bulwark absorbed the shot and stored charge"

func _incoming_damage(damage: float) -> float:
	var defended := forge.visible and player.position.distance_to(forge.position) < FORGE_RADIUS
	defended = defended or (bulwark != null and player.position.distance_to(bulwark.position) < AURA_RADIUS)
	var before_armor := damage * 0.70 if defended else damage
	var absorbed := minf(armor, before_armor)
	armor -= absorbed
	charge = minf(MAX_CHARGE, charge + damage - before_armor + absorbed)
	return before_armor - absorbed

func _tick_kit(delta: float) -> void:
	if bulwark != null:
		barrier_time -= delta
		if barrier_time <= 0.0:
			_clear_bulwark()
	if forge_time > 0.0:
		forge_time = maxf(0.0, forge_time - delta)
		if forge_time <= 0.0:
			_clear_forge()
			return
		forge_reclaim -= delta
		if forge_reclaim <= 0.0:
			_reclaim(forge.position, FORGE_RADIUS)
			forge_reclaim = 0.75

func _finish(won: bool) -> void:
	_clear_bulwark()
	_clear_forge()
	hero.position.y = 0.0
	hero.rotation.z = 0.0
	super._finish(won)

func _animate_movement(speed_ratio: float, delta: float) -> void:
	var speed := clampf(speed_ratio, 0.0, 1.0)
	stride = fmod(stride + speed * delta * 9.0, TAU)
	var step := sin(stride) * speed
	hero.position.y = move_toward(hero.position.y, absf(step) * 0.045, 0.5 * delta)
	hero.rotation.z = move_toward(hero.rotation.z, step * 0.034, 0.45 * delta)

func _update_hud() -> void:
	super._update_hud()
	hud.reserve_hp = armor
	hud.protection = "Armor %d" % ceili(armor)
	if barrier_time > 0:
		hud.protection += " · Wall %d" % ceili(barrier_integrity)
	hud.resource = "Sunken Claim %d/%d" % [roundi(charge),MAX_CHARGE]
	status.text += "\nSalvage %d" % salvage
	if forge_time > 0:
		status.text += " · Forge %.1fs" % forge_time
