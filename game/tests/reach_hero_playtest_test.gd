extends SceneTree

const Shutdown := preload("res://tests/capture_audio_shutdown.gd")

const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const Kits := preload("res://scripts/characters/roster_kits.gd")

var failures := 0
var hero_count := 0
var model_count := 0
var action_count := 0
var capture_dir := OS.get_environment("AF_REACH_HERO_CAPTURE_DIR")

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)

func ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func press_key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

func press_pad(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

func capture(name: String) -> void:
	if capture_dir.is_empty():
		return
	if DisplayServer.get_name() == "headless":
		check(false, "Capture needs a graphical viewport")
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	check(frame.save_png(capture_dir.path_join(name + ".png")) == OK, "Capture " + name)

func choose(practice: Node, role: String, id: String) -> Node3D:
	var picker: Control = practice.picker
	picker.role_tabs[role].pressed.emit()
	var index: int = picker.current_group.find_custom(func(entry: Dictionary): return entry.id == id)
	var list: ItemList = picker.heroes
	list.select(index)
	list.item_selected.emit(index)
	check(picker.play.visible, "Hero is available in the picker: " + id)
	picker.play.pressed.emit()
	await ticks(8)
	return practice.trial

func nav(trial: Node3D, button: String) -> BaseButton:
	return trial.controls_layer.find_child(button, true, false) as BaseButton

func test_roster(reach: Node3D, roles: Array = []) -> void:
	for role in Catalog.GROUPS:
		if not roles.is_empty() and role not in roles:
			continue
		for entry in Catalog.GROUPS[role]:
			await test_roster_entry(reach, role, entry)

func test_roster_entry(reach: Node3D, role: String, entry: Dictionary, capture_images := true) -> void:
	var practice: Node = reach.hero_practice
	var previous: Node3D = practice.trial
	if previous:
		nav(previous, "Heroes").pressed.emit()
		await process_frame
	var trial := await choose(practice, role, entry.id)
	check(current_scene == reach and trial.get_world_3d() == reach.get_world_3d() and
			trial.player.is_on_floor() and root.get_camera_3d() == trial.camera,
			entry.name + " uses the original Reach map and deck collision")
	check(not is_instance_valid(previous) and trial.character_name == entry.name and
			trial.get_node_or_null("ValleyAtmosphere") == null and practice.picker == null,
			entry.name + " has one active session without duplicate scenery")
	check(reach.player.collision_layer == 0 and not reach.is_physics_processing() and
			not reach.brawlers[0].visible, "Only the hero session drives the arena")
	hero_count += 1
	if trial.hero_scene:
		model_count += 1
	else:
		check(trial.hero.has_node("PracticeAvatar"), entry.name + " gets a practice avatar")
	if not Kits.KITS.has(entry.id):
		check(trial.scene_file_path == Catalog.trial_path(entry), entry.name + " retains the authored kit")
	elif capture_dir.is_empty():
		check(trial.buttons.size() == Kits.KITS[entry.id].actions.size(), entry.name + " shows every ability slot")
		for slot in range(trial.buttons.size()):
			var action: Dictionary = Kits.KITS[entry.id].actions[slot]
			trial.reset_trial()
			var can_deploy: bool = action.steps.any(func(step): return step.kind == "deploy")
			trial.player.position = Vector3(0, 0.08, 0.0 if can_deploy else -1.35)
			await ticks(8)
			trial.buttons[slot].pressed.emit()
			await ticks(4)
			check(trial.cooldowns[slot] > 0.0, entry.name + ": " + action.name + " casts in the Reach")
			action_count += 1
	if capture_images and entry.id == "CHR_Lockjaw":
		await capture("Reach_050_Lockjaw")
	if entry.id == "CHR_Cupcake":
		trial.reset_trial()
		if capture_images:
			await capture("Reach_050_Cupcake")

func open_hub_and_picker(capture_images := true) -> Node3D:
	change_scene_to_file("res://scenes/bootstrap/main.tscn")
	await scene_changed
	current_scene.get_node("%EnterRange").pressed.emit()
	await scene_changed
	var reach := current_scene as Node3D
	var practice: Node = reach.hero_practice
	await ticks(8)
	if capture_images:
		await capture("Reach_050_Hub")
	press_key(KEY_F2)
	await process_frame
	check(practice.picker != null and current_scene == reach and not reach.normal_hud.visible,
			"F2 opens the roster from the original hub")
	var hub_clock: float = reach.clock
	await ticks(4)
	check(reach.clock == hub_clock, "Hub pauses while choosing a hero")
	press_key(KEY_ESCAPE)
	await process_frame
	check(practice.picker == null and reach.is_physics_processing() and reach.normal_hud.visible,
			"Escape cancels without leaving or resetting the hub")
	reach.player.position = reach.terminals[3].position + Vector3(0, -0.55, 1.75)
	await ticks(4)
	press_key(KEY_E)
	await ticks(4)
	check(practice.picker != null, "Interact at the Hero Trials station opens the roster")
	if practice.picker == null:
		await Shutdown.finish(self, 1)
		return null
	press_pad(JOY_BUTTON_RIGHT_SHOULDER)
	check(practice.picker.current_role == "Damage", "Controller can switch roster role")
	if capture_images:
		await capture("Reach_050_Hero_Trials")
	return reach

func test_controls(reach: Node3D) -> void:
	var practice: Node = reach.hero_practice
	press_pad(JOY_BUTTON_BACK)
	await process_frame
	check(practice.picker.selected.id == practice.selected_id, "View reopens the last selected roster row")
	var thorn := await choose(practice, "Tank", "CHR_ThornDell")
	press_key(KEY_Q)
	await ticks(3)
	thorn.until_shot = 0.01
	await ticks(4)
	check(thorn.wall.visible and thorn.last_event == "Root Bulwark blocked the shot", "ThornDell's authored cover blocks a live shot in the shared arena")
	await capture("Reach_050_ThornDell_Root")
	press_key(KEY_F2)
	await process_frame
	var wall_left: float = thorn.wall_left
	var shot_timer: float = thorn.until_shot
	await ticks(10)
	check(thorn.wall_left == wall_left and thorn.until_shot == shot_timer, "The picker pauses ability duration and incoming fire")
	practice.picker.get_node("%Title").pressed.emit()
	await ticks(4)
	check(practice.trial == thorn and thorn.wall_left < wall_left, "Back resumes the same trial and cooldowns")
	var pressure := nav(thorn, "SentryFire")
	pressure.button_pressed = false
	nav(thorn, "Retry").pressed.emit()
	await ticks(124)
	check(thorn.player_hp == thorn.max_hp and thorn.until_shot == 2.0 and not thorn.wall.visible and
			thorn.cooldowns.count(0.0) == thorn.buttons.size(), "Retry clears effects and sentry fire stays off")
	nav(thorn, "Heroes").pressed.emit()
	await process_frame
	var tide := await choose(practice, "Tank", "CHR_Tidebreaker")
	check(not tide.sentry_enabled and not nav(tide, "SentryFire").button_pressed, "Sentry fire preference survives a hero switch")
	press_key(KEY_E)
	await ticks(4)
	check(tide.sentry_hp == 87.0 and tide.shield > 0.0, "Tidebreaker pulls and damages the target and gains a shell")
	press_pad(JOY_BUTTON_START)
	await ticks(4)
	check(practice.trial == null and current_scene == reach and reach.current_drill == "HUB" and
			root.get_camera_3d() == reach.camera and reach.brawlers[0].visible and reach.player.collision_layer == 1,
			"Controller Menu returns to the hub and restores the original body and targets")
	reach.activate_pedestal(0)
	await ticks(8)
	check(reach.current_drill == "TARGET" and reach.player.is_on_floor(), "Original target drill can still launch after roster testing")

func run() -> void:
	var phase := OS.get_environment("AF_SECONDARY_CAPTURE_PHASE")
	if phase not in ["", "hub", "roster_tank_damage", "roster_support_archive", "controls"]:
		check(false, "Unknown Reach hero-playtest capture phase: " + phase)
		await Shutdown.finish(self, 1)
		return
	var reach := await open_hub_and_picker(phase in ["", "hub"])
	if reach == null:
		return
	var seed_counts := [0, 0, 0]
	if phase.is_empty():
		await test_roster(reach)
		check(hero_count == 32 and model_count == 32, "All 32 slots and 32 models accounted for")
		if capture_dir.is_empty():
			check(action_count == 121, "All 121 prototype actions exercised")
		await test_controls(reach)
	elif phase == "roster_tank_damage":
		await test_roster(reach, ["Tank", "Damage"])
		check(hero_count == 22 and model_count == 22, "Tank and Damage phase accounts for all 22 slots and models")
		if capture_dir.is_empty():
			check(action_count == 77, "Tank and Damage phase exercises all 77 prototype actions")
	elif phase == "roster_support_archive":
		var predecessor: Dictionary = Catalog.GROUPS.Damage[-1]
		check(predecessor.id == "CHR_BonewheelRider", "Support phase starts after the original last Damage entry")
		await test_roster_entry(reach, "Damage", predecessor, false)
		seed_counts = [hero_count, model_count, action_count]
		hero_count = 0
		model_count = 0
		action_count = 0
		await test_roster(reach, ["Support", "Archive"])
		check(hero_count == 10 and model_count == 10, "Support and Archive phase accounts for all 10 slots and models")
		if capture_dir.is_empty():
			check(action_count == 44, "Support and Archive phase exercises all 44 prototype actions")
	elif phase == "controls":
		var predecessor: Dictionary = Catalog.GROUPS.Archive[-1]
		check(predecessor.id == "CHR_Morrigan", "Controls phase starts with the original final roster entry")
		await test_roster_entry(reach, "Archive", predecessor, false)
		seed_counts = [hero_count, model_count, action_count]
		hero_count = 0
		model_count = 0
		action_count = 0
		await test_controls(reach)
	if failures == 0:
		if phase.is_empty():
			print("REACH_HERO_PLAYTEST_PASS: %d roster slots, %d models, %d prototype casts, live authored cover, retry, switching and hub return" % [hero_count, model_count, action_count])
		else:
			print("REACH_HERO_PLAYTEST_PHASE_PASS: phase=%s roster_slots=%d models=%d prototype_casts=%d seed_slots=%d seed_models=%d seed_casts=%d" % [phase, hero_count, model_count, action_count, seed_counts[0], seed_counts[1], seed_counts[2]])
	await Shutdown.finish(self, 0 if failures == 0 else 1)
