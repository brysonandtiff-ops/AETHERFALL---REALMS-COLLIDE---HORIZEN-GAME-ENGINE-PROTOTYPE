extends "res://scripts/abilities/roster_trial.gd"

enum Action { KHOPESH, SONAR, GLIDE, BEACON, DOMINION, TETHER }
enum Beacon { STOWED, PLANTED, REWIND }

const SONAR := Color("7ce9ff")
const ECLIPSE := Color("d167ed")
const PERCH := Vector3(-4.25, 3.55, 0.6)
const SUPPLY := Vector3(2.55, 0.08, -2.1)
const DOME_RADIUS := 5.2
const SENTRY_SHIELD := 28.0
const CAST_MOTION: Dictionary[int, StringName] = {
	Action.SONAR: &"Reach/Hijack",
	Action.BEACON: &"Reach/Beacon",
	Action.DOMINION: &"Reach/Dominion",
	Action.TETHER: &"Reach/Tether",
}
const SPELL_POSES := {
	&"Hijack": {"Spine": Vector3(-0.10, 0.15, -0.05), "UpperArm.R": Vector3(-0.50, 0.12, 0.20),
		"Forearm.R": Vector3(-0.51, 0.08, 0.16)},
	&"Beacon": {"Spine": Vector3(-0.05, -0.16, 0.08), "UpperArm.L": Vector3(-0.53, -0.20, -0.24),
		"Forearm.L": Vector3(0.32, -0.08, -0.21)},
	&"Dominion": {"Spine": Vector3(-0.22, 0.0, 0.0), "UpperArm.R": Vector3(-0.42, 0.19, 0.29),
		"UpperArm.L": Vector3(-0.42, -0.19, -0.29), "Forearm.R": Vector3(-0.28, 0.0, 0.19),
		"Forearm.L": Vector3(-0.28, 0.0, -0.19)},
	&"Tether": {"Spine": Vector3(0.02, 0.12, -0.07), "UpperArm.R": Vector3(0.17, 0.12, 0.10),
		"Forearm.R": Vector3(-0.68, 0.17, 0.10)},
}
const KIT := {
	"color": "734fb7", "hp": 94, "speed": 4.3,
	"actions": [
		{"short": "KHOPESH", "cd": 0.65},
		{"short": "SONAR", "cd": 5.2},
		{"short": "GLIDE", "cd": 5.5},
		{"short": "BEACON", "cd": 6.0},
		{"short": "DOMINION", "cd": 13.0},
		{"short": "TETHER", "cd": 4.2},
	]
}

var perch_ledge: StaticBody3D
var supply_node: Node3D
var supply_label: Label3D
var sentry_guard: Node3D
var blade_trail: Node3D
var beacon_marker: Node3D
var dome_ink := ShaderMaterial.new()
var dome: Node3D
var marked_targets: Dictionary = {}
var reset_targets: Array[StaticBody3D] = []
var cloak_left := 0.0
var perch_left := 0.0
var lock_left := 0.0
var rig_left := 0.0
var dome_left := 0.0
var enemy_shield := SENTRY_SHIELD
var beacon_phase := Beacon.STOWED
var beacon_left := 0.0
var motion: AnimationPlayer
var cloak_material: StandardMaterial3D
var hero_meshes: Array[Node] = []

func _ready() -> void:
	configure({"id": "CHR_Syphra", "name": "Syphra"}, KIT, "", "Damage")
	viewmodel_actions.append(&"Cast6")
	mitigation_label = "Stolen shield"
	super._ready()

func _setup_kit() -> void:
	super._setup_kit()
	primary_range = 3.55
	var actors := hero.find_children("*", "AnimationPlayer", true, false)
	if not actors.is_empty():
		motion = actors[0] as AnimationPlayer
		for clip in [&"Idle", &"Stride", &"Glide", &"Perch"]:
			if motion.has_animation(clip):
				motion.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		_install_cast_motion()
	hero_meshes = hero.find_children("*", "MeshInstance3D", true, false)
	cloak_material = StandardMaterial3D.new()
	cloak_material.albedo_color = Color(0.31, 0.36, 0.82, 0.43)
	cloak_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloak_material.emission_enabled = true
	cloak_material.emission = Color("555dc7")
	perch_ledge = box("PerchLedge", PERCH, Vector3(2.42, 0.30, 2.42), Color("352449")) as StaticBody3D
	box("PerchMarker", PERCH - Vector3.UP * 0.16, Vector3(2.00, 0.055, 2.00), ECLIPSE, false, true)
	_billboard("GLIDE TO PERCH", PERCH + Vector3.UP * 0.39, ECLIPSE)
	supply_node = Node3D.new()
	add_child(supply_node)
	supply_node.position = SUPPLY
	shard(Vector3.ZERO, 0.27, 0.78, SONAR, true).reparent(supply_node, false)
	ring(Vector3.UP * 0.04, 0.70, 0.045, SONAR).reparent(supply_node, false)
	supply_label = _billboard("HEALTH NODE", SUPPLY + Vector3.UP * 1.04, SONAR)
	sentry_guard = ring(Vector3(0, 0.23, 0.59), 0.52, 0.045, Color("ffc36e"), true)
	sentry_guard.reparent(sentry, false)
	blade_trail = ring(Vector3.UP * 0.42, 0.93, 0.045, ECLIPSE)
	blade_trail.reparent(player, false)

	beacon_marker = Node3D.new()
	add_child(beacon_marker)
	shard(Vector3.ZERO, 0.24, 0.64, ECLIPSE, true).reparent(beacon_marker, false)
	ring(Vector3.UP * 0.08, 0.57, 0.055, ECLIPSE).reparent(beacon_marker, false)

	dome = ring(Vector3.UP * 0.04, DOME_RADIUS, 0.09, ECLIPSE)
	var edge := MeshInstance3D.new()
	edge.mesh = Parts.mesh("Dome")
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome_ink.shader = FIELD_TIME
	dome_ink.set_shader_parameter("dome",true)
	dome_ink.set_shader_parameter("pigment",ECLIPSE)
	edge.material_override = dome_ink
	dome.add_child(edge)

	for target in [sentry] + echoes:
		var marker := _billboard("BLOOD SONAR", Vector3.ZERO, SONAR)
		marker.no_depth_test = true
		marked_targets[target] = marker

func _install_cast_motion() -> void:
	var skeleton := hero.find_child("Skeleton3D", true, false) as Skeleton3D
	var animation_root := motion.get_node(motion.root_node)
	var skeleton_path := String(animation_root.get_path_to(skeleton))
	var library := AnimationLibrary.new()
	for label: StringName in SPELL_POSES:
		var clip := Animation.new()
		clip.length = 0.59 if label in [&"Beacon", &"Dominion"] else 0.47
		for bone_name: String in SPELL_POSES[label]:
			var bone_index := skeleton.find_bone(bone_name)
			var rest := skeleton.get_bone_rest(bone_index).basis.get_rotation_quaternion()
			var peak := SPELL_POSES[label][bone_name] as Vector3
			var track := clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(track, NodePath(skeleton_path + ":" + bone_name))
			clip.rotation_track_insert_key(track, 0.0, rest)
			clip.rotation_track_insert_key(track, 0.09, rest * Quaternion.from_euler(peak * -0.28))
			clip.rotation_track_insert_key(track, 0.21, rest * Quaternion.from_euler(peak))
			clip.rotation_track_insert_key(track, clip.length, rest)
		library.add_animation(label, clip)
	motion.add_animation_library(&"Reach", library)

func _play_cast_motion(action: int) -> void:
	super._play_cast_motion(action)
	if motion and CAST_MOTION.has(action) and perch_left <= 0.0:
		_play_model(motion, CAST_MOTION[action], true)

func set_picker_paused(paused: bool) -> void:
	super.set_picker_paused(paused)
	if motion:
		motion.speed_scale = 0.0 if paused else 1.0

func _billboard(words: String, point: Vector3, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.position = point
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	label.font_size = 40
	label.pixel_size = 0.0047
	label.outline_size = 8
	add_child(label)
	return label

func _reset_kit() -> void:
	super._reset_kit()
	lock_left = 0.0
	perch_left = 0.0
	rig_left = 0.0
	dome_left = 0.0
	reset_targets.clear()
	enemy_shield = SENTRY_SHIELD
	beacon_phase = Beacon.STOWED
	beacon_left = 0.0
	sentry_guard.show()
	supply_node.show()
	supply_label.show()
	supply_label.text = "HEALTH NODE"
	beacon_marker.hide()
	dome.hide()
	_set_cloak(0.0)
	for marker in marked_targets.values():
		marker.hide()
	if motion:
		motion.stop()
		_play_motion(&"Idle")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_SHIFT, KEY_C]:
			pad_active = false
			_queue_action(Action.BEACON if event.physical_keycode == KEY_SHIFT else Action.TETHER)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		pad_active = false
		_queue_action(Action.TETHER)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_DPAD_RIGHT:
		pad_active = true
		_queue_action(Action.TETHER)
		get_viewport().set_input_as_handled()
		return
	super._unhandled_input(event)

func _action_hint(index: int, touch: bool) -> String:
	if index == Action.TETHER:
		return "→" if pad_active else ("Ready" if touch else "RMB")
	if index == Action.BEACON and not pad_active and not touch:
		return "SHIFT"
	return super._action_hint(index, touch)

func _cast(action: int) -> bool:
	match action:
		Action.KHOPESH: return _twin_khopesh()
		Action.SONAR: return _hijack()
		Action.GLIDE: return _wing_cloak()
		Action.BEACON: return _scarab_beacon()
		Action.DOMINION: return _eclipse_dominion()
		Action.TETHER: return _rip_tether()
	return false

func _enemy_health() -> float:
	return super._enemy_health() + enemy_shield

func _use_action(action: int) -> void:
	if action != Action.BEACON:
		super._use_action(action)
	elif cooldowns[action] <= 0.0 and _cast(action):
		cooldowns[action] = action_cooldowns[action] if beacon_phase == Beacon.STOWED else 0.24
		_play_cast_motion(action)

func _damage(target: StaticBody3D, amount: float, use_mark := true) -> void:
	if target == sentry and enemy_shield > 0.0:
		var absorbed := minf(enemy_shield, amount)
		_contact(target,Contact.Kind.SHIELD,absorbed)
		enemy_shield -= absorbed
		amount -= absorbed
	super._damage(target, amount, use_mark)

func _twin_khopesh() -> bool:
	var target := _aimed_enemy(primary_range, 0.54)
	var ambush := cloak_left > 0.0
	_set_cloak(0.0)
	_play_motion(&"CrossSlash")
	if target == null:
		last_event = "Twin Khopesh missed · close the gap"
		return true
	var cut := 14.0 if ambush else 10.0
	_damage(target, cut)
	_damage(target, cut)
	_show_trace(_eye(), target.global_position, ECLIPSE)
	last_event = "Cloaked cross-slash" if ambush else "Twin Khopesh hit"
	if _inside_dome(target) and target not in reset_targets:
		reset_targets.append(target)
		cooldowns[Action.GLIDE] = 0.0
		last_event += " · Glide reset"
	return true

func _hijack() -> bool:
	var target := _aimed_enemy(9.5, 0.54)
	var can_rig := supply_node.visible and _eye().distance_to(supply_node.position) <= 9.5 \
			and _ray(_eye(), supply_node.position + Vector3.UP * 0.45).is_empty()
	if target == null and not can_rig:
		last_event = "Sonar needs a visible target or health node"
		return false
	if can_rig:
		rig_left = 8.0
		supply_label.text = "RIGGED HEALTH NODE"
	if target == sentry:
		lock_left = 3.25
		var stolen := enemy_shield
		enemy_shield = 0.0
		if stolen > 0.0:
			_contact(sentry,Contact.Kind.SHIELD,stolen)
			_protect(stolen, 4.4, false, 0.0)
		last_event = "Sonar hijacked the sentry · %d shield stolen" % roundi(stolen)
	elif target:
		_damage(target, 10.0)
		last_event = "Sonar scrambled the echo"
	else:
		last_event = "Health node primed"
	if target:
		_show_trace(_eye(), target.global_position, SONAR)
	return true

func _wing_cloak() -> bool:
	if dash_left > 0.0 or perch_left > 0.0:
		return false
	var hit := _ray(_eye(), _eye() + Vector3.UP * 4.0)
	if hit.get("collider") == perch_ledge:
		var lift := float(hit.position.y) - player.position.y - capsule_height - 0.08
		if lift > 0.0 and not player.test_move(player.global_transform, Vector3.UP * lift):
			player.global_position += Vector3.UP * lift
			player.velocity = Vector3.ZERO
			perch_left = 1.7
			_set_cloak(2.1)
			last_event = "Ceiling perch · drop for an ambush"
			return true
	if not _start_dash({"distance": 3.2, "time": 0.33}):
		last_event = "Glide needs a safe lane"
		return false
	player.velocity.y = 4.2
	_set_cloak(1.75)
	last_event = "Eclipse Wing-Cloak"
	return true

func _set_cloak(seconds: float) -> void:
	cloak_left = seconds
	blade_trail.visible = seconds > 0.0
	for mesh in hero_meshes:
		mesh.material_override = cloak_material if seconds > 0.0 else null
	if seconds <= 0.0:
		perch_left = 0.0

func _move_player(delta: float) -> void:
	if perch_left > 0.0:
		_animate_movement(0.0, delta)
		return
	super._move_player(delta)
	if cloak_left > 0.0:
		player.velocity.y = maxf(-1.15, player.velocity.y)

func _animate_movement(speed: float, delta: float) -> void:
	if motion == null:
		super._animate_movement(speed, delta)
	elif not motion.is_playing() or (motion.current_animation != &"CrossSlash"
			and motion.current_animation not in CAST_MOTION.values()):
		if perch_left > 0.0:
			_play_motion(&"Perch")
		elif cloak_left > 0.0:
			_play_motion(&"Glide")
		else:
			_play_motion(&"Stride" if speed > 0.13 else &"Idle")

func _play_motion(clip: StringName) -> void:
	if motion and motion.current_animation != clip and motion.has_animation(clip):
		motion.play(clip, 0.13)

func _landing(point: Vector3) -> Variant:
	if Vector2(point.x, point.z).length() >= DECK_RADIUS:
		return null
	var ray := PhysicsRayQueryParameters3D.create(Vector3(point.x, 0.72, point.z), Vector3(point.x, -0.55, point.z), 1)
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(ray)
	if hit.is_empty() or hit.normal.y < 0.75:
		return null
	var stand: Vector3 = hit.position + Vector3.UP * 0.07
	var capsule := player.get_child(0) as CollisionShape3D
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule.shape
	query.transform = Transform3D(player.global_basis, stand + capsule.position)
	query.collision_mask = player.collision_mask
	query.exclude = [player.get_rid()]
	return stand if space.intersect_shape(query, 1).is_empty() else null

func _scarab_beacon() -> bool:
	if beacon_phase == Beacon.STOWED:
		var spot: Variant = _landing(player.position - player.global_basis.z * 3.35)
		if spot == null or not _ray(_eye(), spot + Vector3.UP * 0.45).is_empty():
			last_event = "Beacon needs a clear landing"
			return false
		beacon_marker.position = spot
		beacon_marker.show()
		beacon_phase = Beacon.PLANTED
		beacon_left = 5.0
		last_event = "Scarab planted · cast again to blink"
		return true
	var destination: Variant = _landing(beacon_marker.position)
	if destination == null:
		last_event = "Beacon landing is blocked"
		return false
	var departure: Variant = _landing(player.position)
	if beacon_phase == Beacon.PLANTED and departure == null:
		last_event = "Blink needs a safe rewind point"
		return false
	player.global_position = destination
	player.velocity = Vector3.ZERO
	dash_left = 0.0
	perch_left = 0.0
	if beacon_phase == Beacon.PLANTED:
		beacon_marker.position = departure
		beacon_phase = Beacon.REWIND
		beacon_left = 3.0
		last_event = "Scarab blink · three seconds to rewind"
	else:
		_stow_beacon()
		last_event = "Scarab rewound"
	_update_view()
	return true

func _stow_beacon() -> void:
	beacon_left = 0.0
	beacon_phase = Beacon.STOWED
	beacon_marker.hide()

func _rip_tether() -> bool:
	var target := _aimed_enemy(8.0, 0.65)
	if target == null:
		last_event = "Rip-Tether needs a clear target"
		return false
	_set_cloak(0.0)
	_show_trace(_eye(), target.global_position, ECLIPSE)
	_enemy_impulse(target, player.global_position, 2.15)
	_damage(target, 18.0)
	last_event = "Khopesh Rip-Tether pulled the target"
	return true

func _eclipse_dominion() -> bool:
	var center: Variant = _floor(player.position)
	if center == null:
		last_event = "Dominion needs you on the deck"
		return false
	dome.position = center + Vector3.UP * 0.085
	dome.show()
	dome_left = 5.0
	_update_dominion()
	reset_targets.clear()
	if _inside_dome(sentry):
		enemy_shield = 0.0
	cooldowns[Action.GLIDE] = 0.0
	last_event = "Eclipse Dominion · nearby sentry silenced"
	return true

func _update_dominion() -> void:
	dome_ink.set_shader_parameter("remaining",dome_left/5.)
	dome_ink.set_shader_parameter("pulse",0. if Display.reduced else fmod(5.-dome_left,1.))

func _inside_dome(target: Node3D) -> bool:
	return dome_left > 0.0 and dome.position.distance_to(target.position) <= DOME_RADIUS

func _tick_kit(delta: float) -> void:
	super._tick_kit(delta)
	perch_left = maxf(0.0, perch_left - delta)
	if cloak_left > 0.0:
		cloak_left -= delta
		if cloak_left <= 0.0:
			_set_cloak(0.0)
	lock_left = maxf(0.0, lock_left - delta)
	rig_left = maxf(0.0, rig_left - delta)
	dome_left = maxf(0.0, dome_left - delta)
	dome.visible = dome_left > 0.0
	if dome.visible:
		_update_dominion()
	if _inside_dome(sentry):
		enemy_shield = 0.0
	sentry_guard.visible = enemy_shield > 0.0
	if beacon_phase != Beacon.STOWED:
		beacon_left -= delta
		if beacon_left <= 0.0:
			_stow_beacon()
			cooldowns[Action.BEACON] = action_cooldowns[Action.BEACON]
			last_event = "Scarab beacon expired"
	_tick_supply()
	for target in marked_targets:
		var hp := sentry_hp if target == sentry else float(echo_hp[target])
		var half := 50.0 if target == sentry else 27.5
		var marker: Label3D = marked_targets[target]
		marker.visible = hp > 0.0 and hp < half and target.position.distance_to(player.position) <= 11.0
		marker.position = target.position + Vector3.UP * 1.48

func _tick_supply() -> void:
	supply_label.text = "RIGGED HEALTH NODE" if rig_left > 0.0 else "HEALTH NODE"
	if not supply_node.visible or player.position.distance_to(supply_node.position) > 0.85 or player_hp >= max_hp:
		return
	player_hp = minf(max_hp, player_hp + (26.0 if rig_left > 0.0 else 18.0))
	if rig_left > 0.0 and supply_node.position.distance_to(sentry.position) < 4.6 \
			and _ray(supply_node.position + Vector3.UP * 0.5, sentry.position).get("collider") == sentry:
		lock_left = maxf(lock_left, 2.0)
	last_event = "Rigged health node recovered" if rig_left > 0.0 else "Health node recovered"
	rig_left = 0.0
	supply_node.hide()
	supply_label.hide()

func _sentry_fire() -> void:
	if cloak_left > 0.0 or lock_left > 0.0 or _inside_dome(sentry):
		last_event = "Sentry lost Syphra in cloak" if cloak_left > 0.0 else "Sentry cannot fire while silenced"
		return
	super._sentry_fire()

func _finish(won: bool) -> void:
	_stow_beacon()
	_set_cloak(0.0)
	lock_left = 0.0
	dome_left = 0.0
	dome.hide()
	for marker in marked_targets.values():
		marker.hide()
	super._finish(won)

func _update_hud() -> void:
	super._update_hud()
	var extra: PackedStringArray = []
	if enemy_shield > 0.0:
		hud.resource = "Sentry shield %d" % ceili(enemy_shield)
	if perch_left > 0.0:
		extra.append("Perched %.1fs" % perch_left)
	elif cloak_left > 0.0:
		extra.append("Cloaked %.1fs" % cloak_left)
	if lock_left > 0.0 or _inside_dome(sentry):
		extra.append("Sentry silenced")
	if beacon_phase != Beacon.STOWED:
		var phase := "Blink" if beacon_phase == Beacon.PLANTED else "Rewind"
		(buttons[Action.BEACON] as ActionButton).refresh(phase.to_upper(),"%.1fs" % beacon_left,0)
	if not extra.is_empty():
		status.text += "\n" + " · ".join(extra)
