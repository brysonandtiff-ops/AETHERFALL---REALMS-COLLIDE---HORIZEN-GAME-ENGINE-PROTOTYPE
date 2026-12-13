extends "res://scripts/abilities/hero_arena_trial.gd"

const FIELD_TIME := preload("res://scripts/abilities/field_time.gdshader")
const ModelBounds := preload("res://scripts/characters/model_bounds.gd")
const ALLY_PADS := [Vector3(-1.9, 0.0, 2.25), Vector3(1.9, 0.0, 2.25)]
const ECHO_PADS := [Vector3(-2.65, 0.9, -4.7), Vector3(2.65, 0.9, -4.7)]
const ALLY_MAX := 80.0
const DECK_RADIUS := 7.6

class PracticeAlly:
	var body: Node3D
	var label: Label3D
	var pad: Vector3
	var hp := 56.0
	var shield := 0.0
	var shield_left := 0.0
	var anchor_left := 0.0
	var anchored_hp := 0.0
	var sprinkles := 0
	var sprinkle_left := 0.0
	var wounds: Array[Vector2] = []

var hero_id := ""
var faces_negative_z := false
var tint := Color("b78be9")
var allies: Array[PracticeAlly] = []
var echoes: Array[StaticBody3D] = []
var echo_hp: Dictionary = {}
var marks: Dictionary = {}
var fields: Array[Dictionary] = []
var fixture: StaticBody3D
var fixture_left := 0.0
var fixture_hp := 0.0
var fixture_kind := ""
var shield_ring: Node3D
var shield := 0.0
var shield_left := 0.0
var shield_arc := false
var shield_counter := 0.0
var dash := Vector3.ZERO
var dash_left := 0.0
var dash_hit: Dictionary = {}
var dash_used: Array[StaticBody3D] = []
var vault_charges := 0
var vault_window := 0.0
var haste := 1.0
var haste_left := 0.0
var stationary_left := 0.0
var link: PracticeAlly
var link_left := 0.0
var link_share := 0.0
var link_budget := 0.0
var empowerment := 0.0
var empower_left := 0.0
var streak := 0
var heat := 0.0
var clock := 0.0
var ally_clock := 1.9
var ally_turn := 0
var volley := 0
var ingredients: Array[String] = []
var recipe_left := 0.0
var stride := 0.0

func configure(entry: Dictionary, definition: Dictionary, model_path: String, group: String) -> void:
	kit = definition
	hero_id = entry.id
	faces_negative_z = entry.get("faces_negative_z", false)
	character_name = entry.name
	max_hp = float(kit.get("hp", 105 if group == "Support" else 95))
	move_speed = float(kit.get("speed", 4.05))
	capsule_radius = 0.61
	capsule_height = 2.15
	shot_height = 1.10
	camera_focus = Vector3(0, 1.25, -1.75)
	camera_offset = Vector3(4.1, 4.2, 7.45)
	mitigation_label = "Protection"
	return_label = "ROSTER"
	tint = Color(kit["color"])
	action_labels.clear()
	action_cooldowns.clear()
	for action in kit["actions"]:
		action_labels.append(action["short"])
		action_cooldowns.append(float(action["cd"]))
	if not model_path.is_empty():
		hero_scene = load(model_path) as PackedScene

func _ready() -> void:
	if kit.is_empty():
		_back_to_title.call_deferred()
		return
	super._ready()

func _setup_kit() -> void:
	if hero_scene:
		if faces_negative_z:
			hero.rotation.y = 0.0
		var bounds := ModelBounds.of(hero, hero.transform.affine_inverse())
		if bounds.has_volume():
			var fit := minf(2.65 / maxf(bounds.size.y, 0.1), 3.10 / maxf(bounds.size.x, bounds.size.z))
			var center := bounds.get_center()
			hero.scale = Vector3.ONE * fit
			hero.position = -(hero.basis * Vector3(center.x, bounds.position.y, center.z))
	else:
		var avatar := piece("PracticeAvatar",Parts.mesh("Familiar"),Vector3(0,.925,0),tint,null,false,Vector3(.9,1.85,.9))
		avatar.reparent(hero, false)
		var facing := box("Facing", Vector3(0, 1.15, 0.45), Vector3(0.24, 0.25, 0.08), Color.WHITE, false, true)
		facing.reparent(hero, false)
	shield_ring = ring(Vector3(0, 1.1, -0.47), 1.22, 0.07, tint, true)
	shield_ring.reparent(player, false)
	if kit.get("allies", false):
		for pad in ALLY_PADS:
			_add_ally(pad)
	for pos in ECHO_PADS:
		var echo := make_trial_sentry("SentryEcho", pos, Vector3(0.86, 1.8, 0.86))
		echoes.append(echo)

func _add_ally(pad: Vector3) -> void:
	var ally := PracticeAlly.new()
	ally.body = Node3D.new()
	ally.body.name = "PracticeAlly"
	add_child(ally.body, true)
	ally.pad = pad
	var hull := drum("AllyBody", Vector3(0, 0.53, 0), 0.32, 1.06, Color("386866"))
	hull.reparent(ally.body, false)
	var head := shard(Vector3(0, 1.01, 0), 0.18, 0.34, CYAN, true)
	head.reparent(ally.body, false)
	var halo := ring(Vector3(0, 0.09, 0), 0.53, 0.04, CYAN)
	halo.reparent(ally.body, false)
	ally.label = Label3D.new()
	ally.label.position.y = 1.47
	ally.label.font_size = 36
	ally.label.pixel_size = 0.0048
	ally.label.modulate = Color("b1f5ea")
	ally.label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ally.body.add_child(ally.label)
	allies.append(ally)

func _reset_kit() -> void:
	sentry.position = SENTRY_POSITION
	for i in range(echoes.size()):
		echoes[i].position = ECHO_PADS[i]
		echo_hp[echoes[i]] = 55.0
		echoes[i].collision_layer = 1
		echoes[i].show()
	for ally in allies:
		ally.body.position = ally.pad
		ally.hp = 56.0
		ally.shield = 0.0
		ally.shield_left = 0.0
		ally.anchor_left = 0.0
		ally.sprinkles = 0
		ally.sprinkle_left = 0.0
		ally.wounds.clear()
		ally.body.show()
	marks.clear()
	_clear_fields()
	_clear_fixture()
	shield_ring.hide()
	shield = 0.0
	shield_left = 0.0
	shield_counter = 0.0
	dash_left = 0.0
	dash_hit.clear()
	dash_used.clear()
	vault_charges = 0
	vault_window = 0.0
	haste_left = 0.0
	stationary_left = 0.0
	link = null
	link_left = 0.0
	empower_left = 0.0
	streak = 0
	heat = 0.0
	clock = 0.0
	ally_clock = 1.9
	ally_turn = 0
	volley = 0
	recipe_left = 0.0
	ingredients.clear()
	stride = 0.0

func _finish(won: bool) -> void:
	_clear_fields()
	_clear_fixture()
	shield_ring.hide()
	super._finish(won)

func _aim_direction() -> Vector3:
	if first_person:
		return super._aim_direction()
	return -player.global_basis.z

func _enemies() -> Array[StaticBody3D]:
	var targets: Array[StaticBody3D] = []
	if sentry_hp > 0.0:
		targets.append(sentry)
	for echo in echoes:
		if echo_hp.get(echo, 0.0) > 0.0:
			targets.append(echo)
	return targets

func _aimed_enemy(reach: float, cone: float = 0.74) -> StaticBody3D:
	var score := -INF
	var nearest: StaticBody3D
	for target in _enemies():
		var offset := target.global_position - _eye()
		var alignment := offset.normalized().dot(_aim_direction())
		if alignment < cone or offset.length() > reach or _ray(_eye(), target.global_position).get("collider") != target:
			continue
		var aim_score := alignment * 20.0 - offset.length() * 0.25
		if aim_score > score:
			nearest = target
			score = aim_score
	return nearest

func _ally_target(reach: float, origin: Vector3) -> PracticeAlly:
	var best: PracticeAlly
	for ally in allies:
		var endpoint := ally.body.position + Vector3.UP
		if ally.hp <= 0.0 or origin.distance_to(endpoint) > reach or not _ray(origin, endpoint).is_empty():
			continue
		if best == null or ally.hp + ally.shield < best.hp + best.shield:
			best = ally
	return best

func _damage(target: StaticBody3D, amount: float, use_mark := true) -> void:
	if amount <= 0.0:
		return
	if use_mark and marks.has(target):
		var marker: Dictionary = marks[target]
		amount += float(marker.get("bonus", 0))
		if not marker.has("curse"):
			marks.erase(target)
	if empower_left > 0.0:
		amount += empowerment
	if target == sentry:
		sentry_hp = maxf(0.0, sentry_hp - amount)
	else:
		_contact(target,Contact.Kind.HIT,amount)
		echo_hp[target] = maxf(0.0, float(echo_hp[target]) - amount)
		if echo_hp[target] <= 0.0:
			target.collision_layer = 0
			target.hide()
	if kit.get("passive", {}).get("event") == "heat":
		heat = minf(40.0, heat + 9.0)

func _enemy_impulse(target: StaticBody3D, toward: Vector3, distance: float) -> void:
	var offset := toward - target.position
	offset.y = 0.0
	var travel := offset.normalized() * signf(distance) * minf(absf(distance), maxf(0.0, offset.length() - 1.6))
	if Vector2(target.position.x + travel.x, target.position.z + travel.z).length() >= DECK_RADIUS:
		return
	var collision := KinematicCollision3D.new()
	if target.test_move(target.global_transform, travel, collision):
		travel = collision.get_travel()
	target.global_position += travel
	if kit.get("passive", {}).get("event") == "carapace":
		_protect(6.0, 1.9, false, 0.0)

func _trace_attack(step: Dictionary) -> bool:
	var reach := float(step.get("reach", 12))
	var cone := float(step.get("cone", 0.76))
	var target := _aimed_enemy(reach, cone)
	if target == null and step.get("reflect", false) and fixture_kind == "reflector":
		return _reflect_shot(step)
	if target == null:
		var aim := _eye() + _aim_direction() * reach
		_show_trace(_eye(), _ray(_eye(), aim).get("position", aim), tint)
		return false
	var amount := float(step["damage"])
	if step.get("combo", false):
		streak += 1
		if streak % 3 == 0:
			_start_dash({"distance": 1.3, "time": 0.18})
			amount += 8.0
	if step.get("heat", false):
		amount += heat * 0.45
		heat = 0.0
	if step.get("planted", false) and player.get_real_velocity().length() < 0.1:
		amount += 9.0
	var chain := int(step.get("chain", 0))
	var hit: Array[StaticBody3D] = [target]
	_damage(target, amount)
	_show_trace(_eye(), target.position, tint)
	var last := target
	for i in range(chain):
		for neighbor in _enemies():
			if neighbor in hit or last.position.distance_to(neighbor.position) > 4.2:
				continue
			var direction := (neighbor.position - last.position).normalized()
			var origin := last.position + direction * 0.77
			if _ray(origin, neighbor.position).get("collider") != neighbor:
				continue
			_damage(neighbor, amount * pow(0.48, i + 1))
			_show_trace(origin, neighbor.position, tint)
			hit.append(neighbor)
			last = neighbor
			break
	return true

func _reflect_shot(step: Dictionary) -> bool:
	var direction := -player.global_basis.z
	var first := _ray(_eye(), _eye() + direction * float(step.get("reach", 12)))
	if first.get("collider") != fixture:
		return false
	var bounce := direction.bounce(first.normal)
	var origin: Vector3 = first.position + bounce * 0.045
	var second := _ray(origin, origin + bounce * 10.0)
	var target = second.get("collider")
	_show_trace(origin, second.get("position", origin + bounce * 10.0), tint)
	if target in _enemies():
		_damage(target, float(step["damage"]) * 0.72)
		return true
	return false

func _floor(point: Vector3) -> Variant:
	if Vector2(point.x, point.z).length() >= DECK_RADIUS:
		return null
	var height := player.position.y
	var column := Vector3(point.x, height, point.z)
	var query := PhysicsRayQueryParameters3D.create(column + Vector3.UP * 0.65, column - Vector3.UP * 0.8, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.position if not hit.is_empty() and hit.normal.y >= 0.75 else null

func _effect_center(step: Dictionary) -> Variant:
	match step.get("where", "ahead"):
		"self":
			return _floor(player.position)
		"target":
			var target := _aimed_enemy(float(step.get("reach", 13.0)), 0.66)
			if target != null:
				return _floor(target.position)
	return _floor(player.position - player.global_basis.z * float(step.get("distance", 3.1)))

func _field(step: Dictionary, label: String) -> bool:
	var center: Variant = _effect_center(step)
	if center == null:
		return false
	var radius := float(step.get("radius", 2.5))
	var effect := MeshInstance3D.new()
	effect.mesh = Parts.mesh("Sigil")
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effect.position = center + Vector3.UP*.075
	effect.scale = Vector3(radius,1.,radius)
	add_child(effect)
	var ink := ShaderMaterial.new()
	ink.shader = FIELD_TIME
	ink.set_shader_parameter("pigment",tint)
	effect.material_override = ink
	fields.append({
		"ink": ink, "effect": effect, "center": center, "radius": radius, "label": label,
		"life": float(step.get("life", 3.0)), "pulse": float(step.get("delay", 0.1)),
		"rule": step
	})
	return true

func _deploy(step: Dictionary) -> bool:
	var center: Variant = _floor(player.position - player.global_basis.z * float(step.get("distance", 1.65)))
	if center == null:
		return false
	var kind: String = step.get("type", "screen")
	var size := Vector3(2.5, 1.7, 0.28) if kind in ["screen", "reflector"] else Vector3(0.64, 1.15, 0.62)
	var origin: Vector3 = center + Vector3.UP * (size.y / 2.0 + 0.055)
	var basis := player.global_basis.rotated(Vector3.UP, 0.55 if kind == "reflector" else 0.0)
	var shape := BoxShape3D.new()
	shape.size = size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(basis, origin)
	query.collision_mask = SHOT_LAYERS | player.collision_layer
	if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		return false
	_clear_fixture()
	fixture = box(kind.capitalize(), origin, size, tint, true, false) as StaticBody3D
	fixture.basis = basis
	fixture.collision_layer = ROOT_LAYER | 1
	var band := box("Emitter", Vector3(0, size.y * 0.24, 0), Vector3(size.x * 0.92, 0.1, size.z + 0.026), tint, false, true)
	band.reparent(fixture, false)
	fixture_kind = kind
	fixture_left = float(step.get("time", 4.0))
	fixture_hp = float(step.get("hp", 40.0))
	return true

func _clear_fixture() -> void:
	if is_instance_valid(fixture):
		fixture.collision_layer = 0
		fixture.hide()
		fixture.queue_free()
	fixture = null
	fixture_kind = ""
	fixture_hp = 0.0

func _clear_fields() -> void:
	for zone in fields:
		zone.effect.hide()
		zone.effect.queue_free()
	fields.clear()

func _protect(amount: float, duration: float, arc: bool, counter: float) -> void:
	shield = minf(80.0, maxf(shield, amount))
	shield_left = maxf(shield_left, duration)
	shield_arc = arc
	shield_counter = counter
	shield_ring.show()

func _heal(target: PracticeAlly, amount: float) -> float:
	if target.hp <= 0.0:
		return 0.0
	var gained := minf(amount, ALLY_MAX - target.hp)
	target.hp += gained
	_contact(target.body,Contact.Kind.HEAL,gained)
	var remaining := gained
	while remaining > 0.0 and not target.wounds.is_empty():
		var wound: Vector2 = target.wounds.back()
		var restored := minf(remaining, wound.y)
		remaining -= restored
		wound.y -= restored
		if wound.y <= 0.0:
			target.wounds.pop_back()
		else:
			target.wounds[target.wounds.size() - 1] = wound
	return gained

func _rewind(ally: PracticeAlly, limit: float) -> float:
	var eligible := 0.0
	for wound in ally.wounds:
		if clock - wound.x <= 3.2:
			eligible += wound.y
	return _heal(ally, minf(eligible, limit))

func _ally_shield(target: PracticeAlly, amount: float, duration: float) -> void:
	_contact(target.body,Contact.Kind.SHIELD,amount-target.shield)
	target.shield = maxf(target.shield, amount)
	target.shield_left = maxf(target.shield_left, duration)

func _start_dash(step: Dictionary) -> bool:
	var axis := -player.global_basis.z
	var distance := float(step.get("distance", 3.2))
	if step.get("back", false):
		axis = -axis
	if step.get("ally", false):
		var target := _ally_target(9.0, _eye())
		if target == null:
			return false
		axis = target.body.position - player.position
		axis.y = 0
		distance = minf(distance, maxf(0.1, axis.length() - 0.9))
		axis = axis.normalized()
	if _floor(player.position + axis * distance) == null:
		return false
	dash_left = float(step.get("time", 0.28))
	dash = axis * (distance / dash_left)
	dash_hit = step.duplicate()
	dash_used.clear()
	if kit.get("passive", {}).get("event") == "dive":
		empowerment = 4.0
		empower_left = 2.2
	return true

func _cast(action: int) -> bool:
	var spell: Dictionary = kit["actions"][action]
	var succeeded := false
	for step in spell["steps"]:
		succeeded = _apply_effect(step, spell["name"]) or succeeded
	last_event = spell["name"] if succeeded else spell["name"] + " · no clear target or safe space"
	return succeeded

func _live_target(body: Object) -> bool:
	return super._live_target(body) or echo_hp.get(body, 0.0) > 0.0

func _enemy_health() -> float:
	var total := sentry_hp
	for target in echo_hp:
		total += float(echo_hp[target])
	return total

func _use_action(action: int) -> void:
	if cooldowns[action] > 0.0:
		return
	var spell: Dictionary = kit["actions"][action]
	if not _cast(action):
		return
	_play_cast_motion(action)
	if spell.get("charges", 1) == 2:
		if vault_charges == 0 and vault_window <= 0.0:
			vault_charges = 1
			vault_window = 1.25
			cooldowns[action] = 0.22
			return
		vault_charges = 0
		vault_window = 0.0
	cooldowns[action] = action_cooldowns[action]

func _apply_effect(step: Dictionary, label: String) -> bool:
	match step["kind"]:
		"shot":
			return _trace_attack(step)
		"dash":
			return _start_dash(step)
		"field":
			return _field(step, label)
		"deploy":
			return _deploy(step)
		"guard":
			_protect(float(step["amount"]), float(step["time"]), step.get("arc", false), float(step.get("counter", 0)))
		"speed":
			haste = float(step["scale"])
			haste_left = float(step["time"])
		"heal":
			player_hp = minf(max_hp, player_hp + float(step["amount"]))
		"plant":
			stationary_left = float(step["time"])
			empowerment = float(step["bonus"])
			empower_left = stationary_left
		"empower":
			empowerment = float(step["amount"])
			empower_left = float(step["time"])
		"mark", "move_enemy":
			var target := _aimed_enemy(float(step.get("reach", 11.0)), 0.68)
			if target == null:
				return false
			_show_trace(_eye(), target.global_position, tint)
			if step.kind == "mark":
				var marker := step.duplicate()
				marker["expires"] = clock + float(step.get("time", 3.0))
				marks[target] = marker
			else:
				_damage(target, float(step.get("damage", 0.0)))
				_enemy_impulse(target, player.position, float(step["force"]))
				until_shot = minf(4.0, until_shot + float(step.get("slow", 0.0)))
		"ally":
			return _support_effect(step)
		_:
			return false
	return true

func _support_effect(step: Dictionary) -> bool:
	var ally := _ally_target(float(step.get("reach", 9.0)), _eye())
	if ally == null:
		return false
	var amount := float(step.get("amount", 0))
	var duration := float(step.get("time", 3.0))
	match step.get("type", "heal"):
		"heal":
			_heal(ally, amount)
			if hero_id == "CHR_Cupcake":
				ally.sprinkles = mini(2, ally.sprinkles + 1)
				ally.sprinkle_left = 5.0
			if kit.get("passive", {}).get("event") == "echo":
				_field({"where": "self", "heal": 4, "life": 1.8, "radius": 4.0, "period": 0.85}, "Temporal Echo")
		"guard":
			_ally_shield(ally, amount, duration)
			_rescue_reward()
		"anchor":
			ally.anchor_left = duration
			ally.anchored_hp = ally.hp
		"rewind":
			if step.get("team", false):
				for friend in allies:
					if friend.hp > 0.0 and _eye().distance_to(friend.body.position) < 8.0 and _ray(_eye(), friend.body.position + Vector3.UP).is_empty():
						_rewind(friend, amount)
			else:
				_rewind(ally, amount)
		"link":
			link = ally
			link_left = duration
			link_share = float(step.get("share", 0.35))
			link_budget = amount
			_rescue_reward()
		"forge":
			var partner := link if link != null and link.hp > 0.0 else ally
			_ally_shield(partner, amount, duration)
			_heal(partner, 9.0)
			empowerment = 5.0
			empower_left = duration
	_show_trace(_eye(), ally.body.position + Vector3.UP, tint)
	return true

func _rescue_reward() -> void:
	var event: String = kit.get("passive", {}).get("event", "")
	if event == "rescue":
		cooldowns[1] = maxf(0.0, cooldowns[1] - 1.4)
		haste = 1.22
		haste_left = maxf(haste_left, 1.9)
	elif event == "relic":
		_protect(minf(18.0, shield + 6.0), 2.8, false, 0.0)

func _intended_velocity(move: Vector2) -> Vector2:
	if dash_left > 0.0:
		return Vector2(dash.x, dash.z)
	if stationary_left > 0.0:
		_walk_velocity(move)
		return Vector2.ZERO
	return _walk_velocity(move) * (haste if haste_left > 0.0 else 1.0)

func _walk_velocity(move: Vector2) -> Vector2:
	return super._intended_velocity(move)

func _tick_kit(delta: float) -> void:
	clock += delta
	shield_left = maxf(0.0, shield_left - delta)
	if shield_left <= 0.0:
		shield = 0.0
	shield_ring.visible = shield > 0.0
	haste_left = maxf(0.0, haste_left - delta)
	stationary_left = maxf(0.0, stationary_left - delta)
	empower_left = maxf(0.0, empower_left - delta)
	link_left = maxf(0.0, link_left - delta)
	heat = maxf(0.0, heat - 2.8 * delta)
	for target in marks.keys():
		if clock >= marks[target]["expires"]:
			marks.erase(target)
	if vault_window > 0.0:
		vault_window -= delta
		if vault_window <= 0.0 and vault_charges > 0:
			vault_charges = 0
			cooldowns[1] = action_cooldowns[1]
	if dash_left > 0.0:
		dash_left = maxf(0.0, dash_left - delta)
		_tick_dash()
	_tick_fields(delta)
	_tick_fixture(delta)
	_tick_allies(delta)

func _tick_dash() -> void:
	var damage := float(dash_hit.get("damage", 0.0))
	if damage <= 0.0:
		return
	for enemy in _enemies():
		if enemy in dash_used or enemy.position.distance_to(_eye()) > float(dash_hit.get("radius", 1.85)):
			continue
		if _ray(_eye(), enemy.position).get("collider") == enemy:
			_damage(enemy, damage)
			_enemy_impulse(enemy, player.position, -float(dash_hit.get("push", 0.0)))
			dash_used.append(enemy)
			_show_trace(_eye(), enemy.position, tint)

func _tick_fields(delta: float) -> void:
	for i in range(fields.size() - 1, -1, -1):
		var zone := fields[i]
		var rule: Dictionary = zone.rule
		zone.life -= delta
		zone.pulse -= delta
		if zone.life <= 0.0:
			zone.effect.queue_free()
			fields.remove_at(i)
			continue
		zone.ink.set_shader_parameter("remaining",zone.life/float(rule.get("life",3.)))
		if not Display.reduced:
			zone.ink.set_shader_parameter("pulse",clampf(1.-zone.pulse/float(rule.get("period",.75)),0.,1.))
		if zone.pulse > 0.0:
			continue
		zone.pulse = float(rule.get("period", 0.75))
		var source: Vector3 = zone.center + Vector3.UP * 0.58
		var hit := false
		for target in _enemies():
			var flat_target := Vector2(target.position.x, target.position.z)
			if flat_target.distance_to(Vector2(source.x, source.z)) > zone.radius:
				continue
			if _ray(source, target.position).get("collider") == target or source.distance_to(target.position) < 0.78:
				_damage(target, float(rule.get("damage", 0.0)))
				if rule.get("pull", 0) > 0:
					_enemy_impulse(target, player.position, float(rule.pull))
				if target == sentry:
					until_shot = minf(3.8, until_shot + float(rule.get("slow", 0.0)))
				if rule.get("once", false) and kit.get("passive", {}).get("event") == "trap":
					marks[target] = {"bonus": 7, "expires": clock + 2.8}
				hit = true
		var heal := float(rule.get("heal", 0.0))
		for ally in allies:
			if ally.hp > 0 and ally.body.position.distance_to(zone.center) <= zone.radius:
				_heal(ally, heal)
				if rule.get("ally_guard", 0) > 0:
					_ally_shield(ally, float(rule.ally_guard), 1.2)
		if rule.get("boost", 0) > 0 and player.position.distance_to(zone.center) <= zone.radius:
			haste = float(rule.boost)
			haste_left = 0.9
		if rule.get("once", false) and hit:
			zone.life = 0.0
			last_event = zone.label + " triggered"
			if kit.get("passive", {}).get("event") == "relic":
				_rescue_reward()

func _tick_fixture(delta: float) -> void:
	if fixture == null:
		return
	var previous := ceili(fixture_left)
	fixture_left -= delta
	if fixture_left <= 0.0:
		_clear_fixture()
		return
	if fixture_kind == "turret" and ceili(fixture_left) < previous:
		var origin := fixture.position + Vector3.UP * 0.67
		for enemy in _enemies():
			if origin.distance_to(enemy.position) < 9.0 and _ray(origin, enemy.position).get("collider") == enemy:
				_damage(enemy, 7.0)
				_show_trace(origin, enemy.position, tint)
				break

func _tick_allies(delta: float) -> void:
	if allies.is_empty():
		return
	ally_clock -= delta
	recipe_left -= delta
	if recipe_left <= 0.0:
		ingredients.clear()
	for ally in allies:
		ally.shield_left -= delta
		if ally.shield_left <= 0.0:
			ally.shield = 0.0
		ally.anchor_left -= delta
		ally.sprinkle_left -= delta
		if ally.sprinkle_left <= 0.0:
			ally.sprinkles = 0
		while not ally.wounds.is_empty() and clock - ally.wounds.front().x > 3.2:
			ally.wounds.pop_front()
	if ally_clock > 0.0:
		return
	ally_clock = 1.65
	if hero_id == "CHR_Cupcake":
		for i in range(allies.size()):
			var ally := allies[i]
			if ally.hp <= 0.0:
				continue
			if i == 0:
				ally.body.position.z = ally.pad.z + (0.38 if ally.body.position.z < ally.pad.z + 0.2 else 0.0)
				_add_ingredient(ally, "POP")
			elif _ally_attack(ally, 6.0):
				_add_ingredient(ally, "SPARK")
		_bake_recipe()
	else:
		for offset in range(allies.size()):
			if _ally_attack(allies[(ally_turn + offset) % allies.size()], 6.0):
				break
		ally_turn += 1
		if hero_id == "CHR_Symbion" and link != null and link_left > 0.0 and link.body.position.distance_to(player.position) < 7.0:
			if _ray(_eye(), link.body.position + Vector3.UP).is_empty():
				_heal(link, 4.0)
				empowerment = 4.0
				empower_left = 1.85

func _ally_attack(ally: PracticeAlly, amount: float) -> bool:
	var origin := ally.body.position + Vector3.UP
	if ally.hp <= 0.0 or sentry_hp <= 0.0 or origin.distance_to(sentry.position) > 10.0:
		return false
	if _ray(origin, sentry.position).get("collider") != sentry:
		return false
	_show_trace(origin, sentry.position, CYAN)
	_damage(sentry, amount, false)
	return true

func _add_ingredient(ally: PracticeAlly, flavor: String) -> void:
	if hero_id != "CHR_Cupcake" or ally.sprinkles <= 0 or flavor in ingredients or ingredients.size() >= 2:
		return
	ally.sprinkles -= 1
	ingredients.append(flavor)
	recipe_left = 5.0

func _bake_recipe() -> void:
	if fixture_kind != "oven" or ingredients.size() < 2:
		return
	if "POP" in ingredients and "MALLOW" in ingredients:
		for ally in allies:
			_heal(ally, 17.0)
			_ally_shield(ally, 12.0, 2.6)
		last_event = "Pocket Oven baked Rescue Puff"
	elif "POP" in ingredients and "SPARK" in ingredients:
		haste = 1.3
		haste_left = 2.8
		empowerment = 4.0
		empower_left = 2.8
		last_event = "Pocket Oven baked Pinball Tart"
	else:
		for ally in allies:
			_ally_shield(ally, 18.0, 2.7)
		empowerment = 6.0
		empower_left = 2.7
		last_event = "Pocket Oven baked Brave Biscuit"
	ingredients.clear()

func _cover_message(collider: Object) -> String:
	if fixture == null or fixture != collider:
		return super._cover_message(collider)
	var label := fixture_kind.capitalize()
	fixture_hp -= SENTRY_DAMAGE
	if fixture_kind == "decoy":
		empowerment = 5.0
		empower_left = 2.4
	if fixture_hp <= 0.0:
		_clear_fixture()
		return label + " broke"
	return label + " took the shot"

func _sentry_fire() -> void:
	if marks.has(sentry) and marks[sentry].get("curse", 0) > 0:
		_damage(sentry, float(marks[sentry].curse), false)
		marks.erase(sentry)
		if sentry_hp <= 0.0:
			return
	volley += 1
	if fixture_kind == "decoy" and _ray(sentry.position, fixture.position, true).get("collider") == fixture:
		_show_trace(sentry.position, fixture.position, RED)
		last_event = _cover_message(fixture)
		return
	if not allies.is_empty() and volley % 3 != 0:
		var ally := allies[(volley - 1) % allies.size()]
		if ally.hp > 0.0:
			_shoot_ally(ally)
			return
	super._sentry_fire()

func _shoot_ally(ally: PracticeAlly) -> void:
	var origin := sentry.position
	var endpoint := ally.body.position + Vector3.UP * 0.8
	var hit := _ray(origin, endpoint, true)
	_show_trace(origin, hit.get("position", endpoint), RED)
	if not hit.is_empty():
		last_event = _cover_message(hit.collider)
		return
	var damage := SENTRY_DAMAGE
	var absorbed := minf(damage, ally.shield)
	ally.shield -= absorbed
	damage -= absorbed
	if link == ally and link_left > 0.0 and link_budget > 0.0 and _eye().distance_to(endpoint) < 7.0 and _ray(_eye(), endpoint).is_empty():
		var shared := minf(damage * link_share, link_budget)
		link_budget -= shared
		damage -= shared
		player_hp = maxf(0.0, player_hp - shared)
	ally.hp = maxf(0.0, ally.hp - damage)
	if damage > 0.0:
		ally.wounds.append(Vector2(clock, damage))
	_add_ingredient(ally, "MALLOW")
	if ally.hp <= 0.0 and ally.anchor_left > 0.0:
		ally.hp = maxf(1.0, ally.anchored_hp - 15.0)
		ally.wounds.clear()
		ally.anchor_left = 0.0
		last_event = "Time Anchor saved an ally"
	elif ally.hp <= 0.0:
		ally.body.hide()
		last_event = "Practice ally down"
	elif absorbed > 0.0:
		_rescue_reward()
		last_event = "Ally protection absorbed %d" % roundi(absorbed)
	else:
		last_event = "Sentry targeted a practice ally"

func _incoming_damage(damage: float) -> float:
	var direction := (sentry.position - _eye()).normalized()
	if shield_left <= 0.0 or shield <= 0.0 or (shield_arc and direction.dot(-player.global_basis.z) < 0.43):
		return damage
	var absorbed := minf(shield, damage)
	shield -= absorbed
	if shield <= 0.0 and kit.get("passive", {}).get("event") == "chitin":
		player_hp = minf(max_hp, player_hp + 7.0)
	if shield_counter > 0.0:
		_damage(sentry, minf(absorbed, shield_counter), false)
		shield_counter = 0.0
	if absorbed > 0.0 and kit.get("passive", {}).get("event") == "royal_ichor":
		player_hp = minf(max_hp, player_hp + minf(6.0, absorbed * 0.25))
	return damage - absorbed

func _animate_movement(speed: float, delta: float) -> void:
	if world_motion:
		return
	stride = fmod(stride + delta * minf(speed, 1.9) * 8.0, TAU)
	hero.rotation.z = move_toward(hero.rotation.z, sin(stride) * minf(speed, 1.0) * 0.045, delta * 0.6)

func _update_hud() -> void:
	super._update_hud()
	var readout: Array[String] = []
	if not hero_scene:
		readout.append("Practice avatar")
	if shield_left > 0 and shield > 0:
		hud.reserve_hp = shield
		hud.protection = "Shield %d · %.1fs" % [ceili(shield),shield_left]
	elif link_left > 0:
		hud.protection = "Linked · %.1fs" % link_left
	if haste_left > 0:
		readout.append("Haste %.1fs" % haste_left)
	if empower_left > 0:
		readout.append("Empowered %.1fs" % empower_left)
	if hero_id == "CHR_KRAIT":
		if vault_charges > 0:
			hud.resource = "Vault ×1 · %.1fs" % vault_window
		elif cooldowns[1] <= 0:
			hud.resource = "Vault ×2"
	if kit.get("passive", {}).get("event") == "heat":
		hud.resource = "Heat %d" % ceili(heat)
	if hero_id == "CHR_Cupcake":
		readout.append("Oven %s" % ("+".join(ingredients) if not ingredients.is_empty() else "ready for sprinkles"))
	for i in range(allies.size()):
		var ally := allies[i]
		var extra := " +%d" % ceili(ally.shield) if ally.shield > 0.0 else ""
		ally.label.text = "ALLY %d · %d HP%s" % [i + 1, ceili(ally.hp), extra]
	if not readout.is_empty():
		status.text += "\n" + " · ".join(readout)
