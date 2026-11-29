extends "res://demo.gd"
## ThornDell provisional LOCAL gameplay test, NOT the locked production hero kit.
## Reuses exact imported owner Meshy source; no mesh alteration or invented animations.
const WALK_SPEED := 3.5
const RUN_SPEED := 5.0
const GUARD_REDUCTION := 0.60
const DOT_PER_SECOND := 12.0
var controlled: CharacterBody3D
var target: StaticBody3D
var wall_collider: CollisionShape3D
var target_hp := 100.0
var player_hp := 100.0
var venom_left := 0.0
var wall_left := 0.0
var guard_left := 0.0
var root_cd := 0.0
var venom_cd := 0.0
var guard_cd := 0.0
var trial_auto := true
var trial_clock := 0.0
var count_wall := 0
var count_poison := 0
var count_guard := 0
var target_hit_count := 0
var trial_hud: Label
var last_position := Vector3.ZERO
var jump_was_down := false
var preview_label: Label
var controls: Control
var buttons := {}

func add_action(action: String, code: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var k := InputEventKey.new()
	k.physical_keycode = code
	InputMap.action_add_event(action, k)

func _ready() -> void:
	super._ready()
	# Existing native source visual is repositioned without altering its mesh, textures or hash.
	var visual := get_node("ThornDell_Meshy_Original_19a785") as Node3D
	controlled = CharacterBody3D.new()
	controlled.name = "ThornDellController"
	controlled.position = Vector3(0, 1.90, 0)
	controlled.collision_layer = 2
	controlled.collision_mask = 1
	controlled.floor_snap_length = 0.18
	var collider := CollisionShape3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.57
	body.height = 3.75
	collider.shape = body
	controlled.add_child(collider)
	add_child(controlled)
	visual.reparent(controlled, true)
	# Existing scene's rendered podium now has a real grounded collision surface.
	var floor := StaticBody3D.new()
	floor.name = "TrialArenaFloor"
	floor.collision_layer = 1
	add_child(floor)
	floor.position = Vector3(0,-0.10,0)
	var floor_collision := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(10,0.20,10)
	floor_collision.shape = floor_box
	floor.add_child(floor_collision)
	# A real enemy collision body and measurable HP.
	target = StaticBody3D.new()
	target.name = "PracticeTarget"
	target.position = Vector3(0,1.20,-3.6)
	target.collision_layer = 1
	add_child(target)
	var target_collision := CollisionShape3D.new()
	var enemy_box := BoxShape3D.new()
	enemy_box.size = Vector3(0.8,2.0,0.8)
	target_collision.shape = enemy_box
	target.add_child(target_collision)
	var target_mesh := MeshInstance3D.new()
	var enemy_visual := BoxMesh.new()
	enemy_visual.size = Vector3(0.85,2.05,0.85)
	target_mesh.mesh = enemy_visual
	target_mesh.material_override = material(Color(0.30,0.20,0.42))
	target.add_child(target_mesh)
	var target_text := Label3D.new()
	target_text.text = "TARGET | 100 HP"
	target_text.font_size = 52
	target_text.pixel_size = 0.004
	target_text.position.y = 1.8
	target.add_child(target_text)
	# Collision is enforced by Godot, not inferred from the decorative box wall.
	var wall_body := StaticBody3D.new()
	wall_body.name = "RootWallCollision"
	wall_body.collision_layer = 1
	shield.add_child(wall_body)
	wall_collider = CollisionShape3D.new()
	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(2.95,1.85,0.5)
	wall_collider.position.y = 0.96
	wall_collider.shape = wall_box
	wall_body.add_child(wall_collider)
	wall_collider.disabled = true
	_set_mode(0)
	for config in [["af_forward",KEY_W],["af_back",KEY_S],["af_left",KEY_A],["af_right",KEY_D],
		["af_jump",KEY_SPACE],["af_root",KEY_Q],["af_venom",KEY_E],["af_guard",KEY_F],
		["af_auto",KEY_0],["af_attack",KEY_R]]:
		add_action(str(config[0]),config[1])
	controls = Control.new()
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in get_children():
		if child is CanvasLayer:
			child.add_child(controls)
			break
	trial_hud = label(controls,"",Vector2(800,120),17,Color(0.72,0.95,0.72))
	trial_hud.size = Vector2(335,146)
	preview_label = label(controls,"PROTOTYPE: Move WASD | Q Root | E Venom | F Guard | R Attack | 0 Auto",Vector2(24,512),14,Color(0.93,0.82,1))
	preview_label.size = Vector2(1070,30)
	for parent in get_children():
		if parent is CanvasLayer:
			for child in parent.get_children():
				if child is Control:
					for line in child.get_children():
						if line is Label:
							if line.text.begins_with("NATIVE GODOT 4.7"):
								line.text = "NATIVE GODOT 4.7 • ORIGINAL MESHY GLB • PHYSICS PROTOTYPE"
							elif line.text.begins_with("Static visual demo"):
								line.text = "Unrigged source • synthetic input tested • no real-time FPS certification"
	# Actual Control buttons trigger the same mechanics as keyboard, rather than images of buttons.
	var names = ["ROOT","VENOM","GUARD","ATTACK","AUTO"]
	for i in names.size():
		var b := Button.new()
		b.text = names[i]
		b.name = "Trial"+names[i].capitalize()
		b.position = Vector2(550+i*113,608)
		b.size = Vector2(108,37)
		controls.add_child(b)
		buttons[names[i]] = b
		match names[i]:
			"ROOT": b.pressed.connect(cast_root)
			"VENOM": b.pressed.connect(cast_venom)
			"GUARD": b.pressed.connect(cast_guard)
			"ATTACK": b.pressed.connect(attack)
			"AUTO": b.pressed.connect(toggle_auto)
	print("THORNDELL_FUNCTIONAL_TRIAL_READY: exact highpoly visual + collision+movement+timed prototypes")

func toggle_auto() -> void:
	trial_auto = not trial_auto
	print("THORNDELL_AUTO_MODE: ",trial_auto)

func cast_root() -> bool:
	if root_cd > 0.0:
		return false
	root_cd = 4.0
	wall_left = 2.5
	shield.position = controlled.position + Vector3(0,-1.85,0) + (-controlled.global_basis.z) * 2.0
	shield.rotation.y = controlled.rotation.y
	wall_collider.disabled = false
	shield.show()
	count_wall += 1
	print("THORNDELL_ROOT_BULWARK_CAST: physics collision active")
	return true

func cast_venom() -> bool:
	if venom_cd > 0.0:
		return false
	venom_cd = 5.0
	venom_left = 3.5
	poison.position = controlled.position + Vector3(0,-1.90,0) + (-controlled.global_basis.z) * 3.5
	poison.show()
	count_poison += 1
	print("THORNDELL_VENOM_CAST: damage field active")
	return true

func cast_guard() -> bool:
	if guard_cd > 0.0:
		return false
	guard_cd = 5.0
	guard_left = 2.0
	aura.position = controlled.position - Vector3(0,1.90,0)
	aura.show()
	count_guard += 1
	print("THORNDELL_GUARD_ACTIVATED: temporary damage mitigation")
	return true

func receive_damage(amount: float) -> float:
	var actual := amount * (1.0-GUARD_REDUCTION if guard_left>0.0 else 1.0)
	player_hp = maxf(0.0,player_hp-actual)
	return actual

func attack() -> bool:
	var direction := (target.global_position - controlled.global_position)
	if direction.length() > 4.0 or direction.length() < 0.1 or target_hp <= 0.0:
		return false
	var query := PhysicsRayQueryParameters3D.create(
			controlled.global_position + Vector3(0,0.4,0),
			target.global_position + Vector3(0,0.3,0))
	query.exclude = [controlled.get_rid()]
	var collision := get_world_3d().direct_space_state.intersect_ray(query)
	if collision.is_empty() or collision["collider"] != target:
		return false
	target_hp = maxf(0.0,target_hp-25.0)
	target_hit_count += 1
	return true

func _set_mode(i: int) -> void:
	# Retain the source visual and active gameplay effects, not the original cinematic-only auto.
	mode = i
	if is_instance_valid(state_label):
		state_label.text = MODES[i]

func _physics_process(delta: float) -> void:
	trial_clock += delta
	root_cd = maxf(0.0,root_cd-delta)
	venom_cd = maxf(0.0,venom_cd-delta)
	guard_cd = maxf(0.0,guard_cd-delta)
	var old_wall := wall_left
	wall_left = maxf(0.0,wall_left-delta)
	venom_left = maxf(0.0,venom_left-delta)
	guard_left = maxf(0.0,guard_left-delta)
	if old_wall > 0.0 and wall_left <= 0.0:
		wall_collider.set_deferred("disabled",true)
		shield.hide()
	if venom_left <= 0.0:
		poison.hide()
	if guard_left <= 0.0:
		aura.hide()
	if trial_auto:
		if trial_clock < 0.55:
			controlled.velocity.x = 0.0
			controlled.velocity.z = -WALK_SPEED * 0.7
		else:
			controlled.velocity.x = 0.0
			controlled.velocity.z = 0.0
		if trial_clock > 0.56 and count_wall == 0:
			cast_root()
		if trial_clock > 1.32 and count_poison == 0:
			cast_venom()
		if trial_clock > 2.04 and count_guard == 0:
			cast_guard()
	else:
		var vec := Input.get_vector("af_left","af_right","af_forward","af_back")
		var speed := RUN_SPEED if Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED
		var direction := controlled.basis * Vector3(vec.x,0,vec.y)
		controlled.velocity.x = direction.x * speed
		controlled.velocity.z = direction.z * speed
		if Input.is_action_just_pressed("af_root"):
			cast_root()
		if Input.is_action_just_pressed("af_venom"):
			cast_venom()
		if Input.is_action_just_pressed("af_guard"):
			cast_guard()
		if Input.is_action_just_pressed("af_attack"):
			attack()
	var jump_down := Input.is_action_pressed("af_jump")
	if not controlled.is_on_floor():
		controlled.velocity.y -= 19.6*delta
	elif jump_down and not jump_was_down and not trial_auto:
		controlled.velocity.y = 7.0
	jump_was_down = jump_down
	controlled.move_and_slide()
	# Real deterministic local damage checks. VFX geometry is not the authority.
	if venom_left>0.0 and poison.global_position.distance_to(target.global_position)<2.0:
		target_hp = maxf(0.0,target_hp-DOT_PER_SECOND*delta)
	(target.get_child(2) as Label3D).text = "TARGET | %d HP" % ceili(target_hp)
	if trial_hud:
		trial_hud.text = "THORNDELL PHYSICS TRIAL\nHP %d / 100  TARGET %d / 100\nROOT %s | VENOM %s\nGUARD %s" % [
			ceili(player_hp),ceili(target_hp),
			"ACTIVE" if wall_left>0 else "READY",
			"ACTIVE" if venom_left>0 else "READY",
			"ACTIVE" if guard_left>0 else "READY"]
	# Camera follows actual controlled CharacterBody3D; visual has no skeleton and glides.
	if is_instance_valid(camera):
		camera.position = controlled.position + Vector3(5.5,3.7,9.3)
		camera.look_at(controlled.position + Vector3(0,0.1,0))

func _process(delta: float) -> void:
	elapsed += delta
	# Do not drive scripted VFX from old showcase presentation.
	if state_label:
		state_label.text = "THORNDELL • COLLISION / MOVEMENT / DEFENCE TRIAL"

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_0:
		toggle_auto()
