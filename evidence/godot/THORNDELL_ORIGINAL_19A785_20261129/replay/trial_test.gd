extends SceneTree
## Native scripted input test of a functional prototype, not device touch/gameplay approval.
var failed := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failed += 1
		push_error("THORNDELL_TRIAL_FAIL: "+label)
	else:
		print("THORNDELL_TRIAL_PASS: ",label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var p := load("res://training.tscn") as PackedScene
	check(p != null,"scene source load")
	if p == null:
		quit(2)
		return
	var level = p.instantiate()
	root.add_child(level)
	await process_frame
	level.trial_auto = false
	check(level.controlled is CharacterBody3D and level.target is StaticBody3D,"real CharacterBody3D and damageable target")
	check(level.controlled.get_child(1).name == "ThornDell_Meshy_Original_19a785", "approved original mesh attached to controlled body")
	var start_pos: Vector3 = level.controlled.position
	Input.action_press("af_forward")
	for i in range(35):
		await physics_frame
	Input.action_release("af_forward")
	check(level.controlled.position.z < start_pos.z - 0.7,"physics-driven forward motion across colliding floor")
	check(level.controlled.is_on_floor(),"capsule constrained to ground")
	Input.action_press("af_jump")
	await physics_frame
	Input.action_release("af_jump")
	check(level.controlled.velocity.y > 0.0,"real physics jump velocity triggered by input action")
	level.controlled.position = Vector3(0,1.90,0)
	level.controlled.velocity = Vector3.ZERO
	for i in range(5):
		await physics_frame
	check(level.cast_root(),"root ability cast accepts first activation")
	await physics_frame
	check(level.wall_left > 0.0 and not level.wall_collider.disabled,"root wall creates real physical collision")
	check(not level.cast_root(),"cooldown prevents duplicate root ability")
	var guarded_attack: bool = level.attack()
	check(not guarded_attack,"root wall blocks ray-based attack on target")
	level.wall_left = 0.0
	level.wall_collider.set_deferred("disabled",true)
	level.shield.hide()
	for i in range(3):
		await physics_frame
	check(level.attack(),"unobstructed attack ray reaches real target")
	check(level.target_hit_count == 1 and level.target_hp <= 75.0,"attack reduces target HP once")
	var old_hp: float = level.target_hp
	check(level.cast_venom(),"first venom field cast succeeds")
	for i in range(28):
		await physics_frame
	check(level.target_hp < old_hp,"venom field deals timed damage to a nearby target")
	check(not level.cast_venom(),"venom cooldown prevents immediate repeat")
	level.guard_left = 0.0
	var full: float = level.receive_damage(20.0)
	check(is_equal_approx(full,20.0),"incoming hit applies full damage without guard")
	check(level.cast_guard(),"guard activation succeeds")
	var reduced: float = level.receive_damage(20.0)
	check(is_equal_approx(reduced,8.0),"guard mitigates actual player damage by 60 percent")
	check(not level.cast_guard(),"guard cooldown prevents duplicate activation")
	check(level.buttons.has("ROOT") and level.buttons.has("VENOM") and level.buttons.has("GUARD"),"interactive ability buttons connected")
	level.root_cd = 0.0
	var roots_before: int = level.count_wall
	level.buttons["ROOT"].pressed.emit()
	check(level.count_wall == roots_before+1,"root button signal triggers gameplay action")
	level.venom_cd = 0.0
	var venom_before: int = level.count_poison
	level.buttons["VENOM"].pressed.emit()
	check(level.count_poison == venom_before+1,"venom button signal triggers gameplay action")
	level.guard_cd = 0.0
	var guards_before: int = level.count_guard
	level.buttons["GUARD"].pressed.emit()
	check(level.count_guard == guards_before+1,"guard button signal triggers gameplay action")
	level.buttons["AUTO"].pressed.emit()
	check(level.trial_auto,"auto button signal toggles automated inspection mode")
	if failed == 0:
		print("THORNDELL_FUNCTIONAL_GODOT_PASS: real movement collision ground, ray hit/cover, venom DoT, guard reduction, cooldowns and control UI; no rig or game release claim")
	quit(0 if failed == 0 else 1)
