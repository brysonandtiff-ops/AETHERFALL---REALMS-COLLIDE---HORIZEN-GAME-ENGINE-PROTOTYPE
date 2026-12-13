extends "res://scripts/abilities/hero_arena_trial.gd"
## Kumbralo prototype. The two practice allies furnish their own opt-in state.

enum Action { BASH, BARRIER, CARRY, RELEASE }
const MIST_RADIUS := 3.35
const MIST_DPS := 7.0
const CARRY_RADIUS := 2.65
const CARRY_CAPACITY := 2
const BARRIER_DURATION := 2.0
const ALLY_RADIUS := 0.42
const ALLY_STARTS := [Vector3(-1.60, 0.0, 3.25), Vector3(1.60, 0.0, 3.25)]
const RELEASE_OFFSETS := [Vector3(1.65, 0, 0), Vector3(-1.65, 0, 0), Vector3(1.44, 0, 1.03),
		Vector3(-1.44, 0, 1.03), Vector3(0, 0, 1.70), Vector3(0, 0, -1.72)]
const SUPPORT_SAMPLES := [Vector3.ZERO, Vector3(0.31, 0, 0), Vector3(-0.31, 0, 0),
		Vector3(0, 0, 0.31), Vector3(0, 0, -0.31)]
const LEGS := ["ForeL", "HindR", "ForeR", "HindL"]

var allies: Array[Node3D] = []
var passengers: Array[Node3D] = []
var legs: Array[Node3D] = []
var rest_angles: Array[Vector3] = []
var mist_ring: Node3D
var mist_spores: Node3D
var barrier: Node3D
var barrier_left := 0.0
var mist_hitting := false
var cargo_lights: Array[Node3D] = []
var stride := 0.0
var arrival_shape := BoxShape3D.new()

func _setup_kit() -> void:
	arrival_shape.size = Vector3(ALLY_RADIUS * 2.0, 1.1, ALLY_RADIUS * 2.0)
	if not world_motion:
		for label in LEGS:
			var leg := hero.find_child(label, true, false) as Node3D
			if leg == null:
				push_error("Missing Kumbralo limb pivot " + label)
				continue
			legs.append(leg)
			rest_angles.append(leg.rotation)
	mist_ring = ring(Vector3.ZERO, MIST_RADIUS, 0.055, Color("b75aac"))
	mist_ring.name = "MushroomMist"
	mist_ring.reparent(player, false)
	mist_ring.position.y = 0.08
	mist_spores = Node3D.new()
	mist_spores.name = "MistSpores"
	player.add_child(mist_spores)
	var mote := SphereMesh.new()
	mote.radius = 0.085
	mote.height = 0.17
	mote.radial_segments = 8
	mote.rings = 4
	var spore_material := StandardMaterial3D.new()
	spore_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spore_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spore_material.albedo_color = Color(0.89, 0.37, 0.80, 0.45)
	for i in range(18):
		var angle := (float(i) / 18.0) * TAU
		var radius := 1.8 + float(i % 4) * 0.38
		var mote_position := Vector3(cos(angle) * radius, 0.25 + float(i % 6) * 0.17, sin(angle) * radius)
		var spore := piece("SporeMote", mote, mote_position, Color.WHITE) as MeshInstance3D
		spore.reparent(mist_spores, false)
		spore.material_override = spore_material
		spore.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	barrier = ring(Vector3.ZERO, 1.72, 0.083, Color("ffcf79"), true)
	barrier.name = "BellyBarrier"
	barrier.reparent(player, false)
	barrier.position = Vector3(0.0, 1.23, -0.52)
	for i in range(ALLY_STARTS.size()):
		var ally := Node3D.new()
		ally.name = "PracticeAlly%d" % (i + 1)
		add_child(ally)
		var torso := drum("AllyBody", Vector3(0, 0.49, 0), 0.31, 0.98, Color("396d72"))
		torso.reparent(ally, false)
		var halo := ring(Vector3(0, 0.10, 0), 0.61, 0.045, CYAN)
		halo.reparent(ally, false)
		var face := shard(Vector3(0, 0.96, 0), 0.20, 0.36, CYAN, true)
		face.reparent(ally, false)
		var label := Label3D.new()
		label.name = "ConsentLabel"
		label.text = "ALLY %d\nREADY TO BOARD" % (i + 1)
		label.position.y = 1.60
		label.font_size = 36
		label.pixel_size = 0.0038
		label.modulate = Color("abe6e0")
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		ally.add_child(label)
		allies.append(ally)
		var marker := shard(Vector3.ZERO, 0.14, 0.27, CYAN, true)
		marker.reparent(player, false)
		marker.position = Vector3(-0.68 + float(i) * 1.36, 3.24, 0.30)
		cargo_lights.append(marker)

func _reset_kit() -> void:
	passengers.clear()
	for i in range(allies.size()):
		var ally := allies[i]
		ally.global_position = ALLY_STARTS[i]
		ally.set_meta("consent_to_ride", true)
		ally.show()
	_update_cargo_lights()
	barrier_left = 0.0
	barrier.hide()
	mist_hitting = false
	mist_ring.show()
	mist_spores.show()
	mist_spores.rotation.y = 0.0
	stride = 0.0
	hero.position.y = 0.0
	for i in range(legs.size()):
		legs[i].rotation = rest_angles[i]

func _cast(action: int) -> bool:
	match action:
		Action.BASH:
			var origin := player.global_position + Vector3.UP * shot_height
			var direction := sentry.global_position - origin
			if direction.length() <= 2.9 and direction.normalized().dot(_aim_direction()) > 0.55 \
					and _ray(origin, sentry.global_position).get("collider") == sentry:
				sentry_hp = maxf(0.0, sentry_hp - 22.0)
				last_event = "Body Bash hit for 22"
				_show_trace(origin, sentry.global_position, Color("eeb3ce"))
			else:
				last_event = "Body Bash missed · move closer"
		Action.BARRIER:
			barrier_left = BARRIER_DURATION
			barrier.show()
			last_event = "Belly Barrier active"
		Action.CARRY:
			return _board_ally()
		Action.RELEASE:
			return _release_allies()
	return true

func _board_ally() -> bool:
	if passengers.size() >= CARRY_CAPACITY:
		last_event = "Both seats occupied"
		return false
	var candidate: Node3D = null
	var nearest := CARRY_RADIUS
	for ally in allies:
		if not ally.visible or not ally.get_meta("consent_to_ride", false):
			continue
		var distance := player.global_position.distance_to(ally.global_position)
		if distance < nearest and _ray(player.global_position + Vector3.UP, ally.global_position + Vector3.UP).is_empty():
			nearest = distance
			candidate = ally
	if candidate == null:
		last_event = "No nearby ally opted in"
		return false
	passengers.append(candidate)
	candidate.hide()
	_update_cargo_lights()
	last_event = "Practice ally boarded"
	return true

func _update_cargo_lights() -> void:
	for i in range(cargo_lights.size()):
		cargo_lights[i].visible = i < passengers.size()

func _clear_arrival(candidate: Vector3) -> Variant:
	var floor_point := Vector3.ZERO
	var state := get_world_3d().direct_space_state
	for i in range(SUPPORT_SAMPLES.size()):
		var origin: Vector3 = candidate + SUPPORT_SAMPLES[i]
		var query := PhysicsRayQueryParameters3D.create(origin + Vector3.UP * 0.72, origin - Vector3.UP * 0.90, 1)
		var hit := state.intersect_ray(query)
		if hit.is_empty() or hit["normal"].y < 0.7:
			return null
		var point: Vector3 = hit["position"]
		if i == 0:
			floor_point = point
		elif absf(point.y - floor_point.y) > 0.25:
			return null
	var clearance := PhysicsShapeQueryParameters3D.new()
	clearance.shape = arrival_shape
	clearance.transform.origin = floor_point + Vector3.UP * 0.62
	clearance.collision_mask = SHOT_LAYERS
	return floor_point if state.intersect_shape(clearance, 1).is_empty() else null

func _has_spacing(point: Vector3, accepted: Array[Vector3]) -> bool:
	for other in accepted:
		if point.distance_to(other) < ALLY_RADIUS * 2.3:
			return false
	for ally in allies:
		if ally.visible and point.distance_to(ally.global_position) < ALLY_RADIUS * 2.3:
			return false
	return true

func _release_allies() -> bool:
	if passengers.is_empty():
		last_event = "No allies aboard"
		return false
	var positions: Array[Vector3] = []
	for offset in RELEASE_OFFSETS:
		var candidate := player.global_position + player.global_basis * Vector3(offset)
		var point: Variant = _clear_arrival(candidate)
		if point != null and _has_spacing(point, positions):
			positions.append(point)
			if positions.size() == passengers.size():
				break
	if positions.size() != passengers.size():
		last_event = "No safe landing · move onto solid ground"
		return false
	for i in range(passengers.size()):
		passengers[i].global_position = positions[i]
		passengers[i].show()
	last_event = "Released %d %s" % [passengers.size(), "ally" if passengers.size() == 1 else "allies"]
	passengers.clear()
	_update_cargo_lights()
	return true

func _finish(won: bool) -> void:
	if not passengers.is_empty() and not _release_allies():
		# The practice pads are fixed safe recovery positions if the round ends over a ledge.
		for i in range(allies.size()):
			allies[i].global_position = ALLY_STARTS[i]
			allies[i].show()
		passengers.clear()
		_update_cargo_lights()
	mist_ring.hide()
	mist_spores.hide()
	barrier.hide()
	super._finish(won)

func _tick_kit(delta: float) -> void:
	barrier_left = maxf(0.0, barrier_left - delta)
	barrier.visible = barrier_left > 0.0
	mist_spores.rotate_y(delta * 0.36)
	var from := player.global_position + Vector3.UP * shot_height
	mist_hitting = from.distance_to(sentry.global_position) <= MIST_RADIUS \
			and _ray(from, sentry.global_position).get("collider") == sentry
	if mist_hitting:
		sentry_hp = maxf(0.0, sentry_hp - MIST_DPS * delta)

func _incoming_damage(damage: float) -> float:
	return damage * 0.5 if barrier_left > 0.0 else damage

func _animate_movement(speed_ratio: float, delta: float) -> void:
	stride = fmod(stride + delta * minf(speed_ratio, 1.0) * 10.0, TAU)
	var flex := sin(stride) * 0.20 * minf(speed_ratio, 1.0)
	for i in range(legs.size()):
		var pitch := flex if i < 2 else -flex
		legs[i].rotation = legs[i].rotation.lerp(rest_angles[i] + Vector3(pitch, 0, 0), minf(delta * 15.0, 1.0))
	hero.position.y = move_toward(hero.position.y, absf(flex) * 0.20, delta * 0.8)

func _update_hud() -> void:
	super._update_hud()
	var mist := " · Mist damaging sentry" if mist_hitting and not finished else ""
	status.text += "\nAllies aboard %d/%d%s" % [passengers.size(), CARRY_CAPACITY, mist]
	if barrier_left > 0:
		hud.protection = "Barrier · %.1fs" % barrier_left
