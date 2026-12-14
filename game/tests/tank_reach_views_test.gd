extends "res://tests/reach_hero_playtest_test.gd"

const ModelBounds := preload("res://scripts/characters/model_bounds.gd")

const WORLD_CLIPS := {
	"CHR_KRAIT": [&"RiftKnuckles", &"VaultDrive", &"GuardianIntercept", &"Breakthrough", &"Rescue"],
	"CHR_Nyxara": [&"EclipseCrescent", &"UmbraScreen", &"Moonward", &"TotalEclipse", &"VoidGrasp"],
}

var frame := 0
var casts := 0
var frame_dir := ""
var title: Label
var capture_hero := ""
var capture_expected_casts := 0

func configure_capture_shard(role: String) -> bool:
	capture_hero = OS.get_environment("AF_REACH_CAPTURE_HERO")
	if capture_hero.is_empty():
		return true
	var cases: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/reach_capture_cases.json"))
	if not cases is Dictionary or not cases.has(role) or not cases[role] is Dictionary or not cases[role].has(capture_hero):
		check(false, "Unknown capture shard: " + role + "/" + capture_hero)
		await Shutdown.finish(self, 1)
		return false
	capture_expected_casts = int(cases[role][capture_hero])
	if capture_expected_casts <= 0:
		check(false, "Capture shard must require positive action coverage")
		await Shutdown.finish(self, 1)
		return false
	print("REACH_CAPTURE_PROGRESS: role=%s hero=%s expected_casts=%d" % [role, capture_hero, capture_expected_casts])
	return true

func selected_capture_hero(id: String) -> bool:
	return capture_hero.is_empty() or capture_hero == id

func warm_up(trial: Node3D, id: String, slot: int) -> void:
	trial.reset_trial()
	match id:
		"CHR_Dreadhull":
			if slot == 2:
				await ticks(6)
				trial.buttons[1].pressed.emit()
		"CHR_Kumbralo":
			if slot == 0:
				trial.player.position.z = -2.0
			elif slot == 3:
				await ticks(6)
				trial.buttons[2].pressed.emit()
		"CHR_KRAIT", "CHR_Nyxara":
			if slot == 0:
				trial.player.position.z = -1.85
		"CHR_ThornDell":
			pass
		_:
			var steps: Array = trial.kit.actions[slot].steps
			var deploys := steps.any(func(step): return step.kind == "deploy")
			trial.player.position.z = 0.0 if deploys else -1.35
			if id == "CHR_Vellaris_Bloodshield" and slot == 3:
				trial.player.position.z = 2.9
	await ticks(8)

func record_cast(clip: String) -> void:
	if frame_dir.is_empty():
		return
	title.text = clip
	for sample in range(14):
		await process_frame
		await RenderingServer.frame_post_draw
		var file := frame_dir.path_join("frame-%03d.png" % frame)
		check(root.get_texture().get_image().save_png(file) == OK, "Save native tank clip frame")
		frame += 1
	print("REACH_CAPTURE_PROGRESS: %s saved_frames=%d" % [clip, frame])

func world_action_clips(trial: Node3D, id: String) -> Array:
	return WORLD_CLIPS.get(id, trial.viewmodel_actions)

func world_walk_clip(id: String) -> StringName:
	return &"Stride" if id == "CHR_Nyxara" else &"March"

func test_views(trial: Node3D, id: String) -> void:
	var third: AnimationPlayer = trial.hero.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var first: AnimationPlayer = trial.viewmodel_motion
	var rig := trial.hero.find_child("Skeleton3D", true, false) as Skeleton3D
	var arms := trial.viewmodel.get_node("ArmViewport/Arms") as Node3D
	var rig_1p := arms.find_child("Skeleton3D", true, false) as Skeleton3D
	check(rig != null and rig.get_bone_count() > 2 and third != null, id + " imports a rigged third-person model")
	var bounds := ModelBounds.of(trial.hero)
	check(bounds.has_volume() and bounds.position.y > -0.10, id + " grounds its world mesh at the player's feet")
	check(rig_1p != null and rig_1p.get_bone_count() == 2 and first != null, id + " imports a separate first-person rig")
	check(trial.viewmodel.get_node("ArmViewport").find_world_3d() != trial.get_world_3d(),
			id + " uses a separate lighting and depth pass for the first-person model")
	for mesh in arms.find_children("*", "MeshInstance3D", true, false):
		check(mesh.skin != null and mesh.skin.get_bind_count() > 0, id + " viewmodel mesh uses animated skin weights")
	if third == null or first == null:
		return
	check(not trial.first_person and trial.hero.visible, id + " enters the Reach in third person")
	if title:
		title.text = ""
	if not capture_dir.is_empty():
		trial.set_physics_process(false)
		var focus: Vector3 = trial.player.global_position + Vector3(0, 1.4, -.10)
		trial.camera.position = focus + Vector3(2.3, 1.25, -4.6)
		trial.camera.look_at(focus)
		await capture(id + "-third-person")
		trial.set_physics_process(true)
	press_key(KEY_V)
	check(trial.first_person and trial.viewmodel.visible and trial.reticle.visible and not trial.hero.visible
			and trial.camera.global_position.is_equal_approx(trial._eye()), id + " V switches to the aiming camera")
	if not capture_dir.is_empty():
		await ticks(5)
		var arm_view := trial.viewmodel.get_node("ArmViewport") as SubViewport
		var pixels := arm_view.get_texture().get_image()
		check(pixels.get_used_rect().has_area(), id + " renders visible viewmodel pixels")
		await capture(id + "-first-person")
	var world_clips := world_action_clips(trial, id)
	check(first.has_animation(&"Idle") and first.has_animation(&"March"), id + " imports first-person idle and movement")
	check(third.has_animation(&"Idle") and third.has_animation(world_walk_clip(id)),
			id + " imports third-person idle and movement")

	for slot in range(trial.buttons.size()):
		if not frame_dir.is_empty():
			RenderingServer.render_loop_enabled = false
		await warm_up(trial, id, slot)
		if not frame_dir.is_empty():
			RenderingServer.render_loop_enabled = true
		var first_clip: StringName = trial.viewmodel_actions[slot]
		var world_clip: StringName = world_clips[slot]
		check(first.has_animation(first_clip) and third.has_animation(world_clip), id + " imports both action clips")
		trial.buttons[slot].pressed.emit()
		await ticks(3)
		check(trial.cooldowns[slot] > 0.0 and first.current_animation == first_clip
				and third.current_animation == world_clip, "%s action %d plays in both rigs: %s" %
				[id, slot + 1, trial.last_event])
		check(trial.reticle.primary_ready == (trial.cooldowns[0] <= 0.0),
				"%s slot %d keeps the reticle in sync with the primary cooldown" % [id, slot + 1])
		check(trial.camera.global_position.is_equal_approx(trial._eye()) and
				(-trial.camera.global_basis.z).is_equal_approx(trial._aim_direction()),
				"%s slot %d keeps the camera on the aim ray" % [id, slot + 1])
		casts += 1
		var label: String = trial.character_name + "  ·  " + trial.action_labels[slot]
		await record_cast(label)
		if id == "CHR_Vellaris_Bloodshield" and slot == 1 and trial.kit.get("passive", {}).get("event") == "royal_ichor":
			trial.player_hp -= 10.0
			var health: float = trial.player_hp
			trial.volley = 2
			trial._sentry_fire()
			check(trial.shield > 0.0 and trial.player_hp > health, "Blood Barrier absorbs fire and Royal Ichor restores health")
	trial.reset_trial()
	await ticks(3)
	check(trial.first_person and first.current_animation == &"Idle" and third.current_animation == &"Idle",
			id + " Retry clears the cast and keeps the selected view")
	trial.touch_move = Vector2(0.65, 0)
	await ticks(10)
	check(trial.viewmodel.local_motion.x > 0.0, id + " strafe drives model motion")
	check(first.current_animation == &"March", id + " movement plays the first-person walk animation")
	trial.set_picker_paused(true)
	check(trial.viewmodel.local_motion.is_zero_approx() and trial.viewmodel.turn_sway.is_zero_approx()
			and trial.reticle.hit_left == 0 and trial.pending.is_empty(), id + " picker clears motion and feedback")
	check(is_zero_approx(first.speed_scale) and is_zero_approx(third.speed_scale), id + " picker pauses both rigs")
	trial.set_picker_paused(false)
	press_pad(JOY_BUTTON_RIGHT_STICK)
	check(not trial.first_person and trial.hero.visible and not trial.viewmodel.visible,
			id + " controller switches back to the full model")

func run() -> void:
	capture_dir = OS.get_environment("AF_TANK_CAPTURE_DIR")
	frame_dir = OS.get_environment("AF_TANK_FRAME_DIR")
	if not (await configure_capture_shard("Tank")):
		return
	if not capture_dir.is_empty():
		root.content_scale_size = root.size
	change_scene_to_file("res://scenes/bootstrap/main.tscn")
	await scene_changed
	current_scene.get_node("%EnterRange").pressed.emit()
	await scene_changed
	var reach := current_scene as Node3D
	var practice: Node = reach.hero_practice
	press_key(KEY_F2)
	await process_frame
	if not frame_dir.is_empty():
		var overlay := CanvasLayer.new()
		overlay.layer = 7
		root.add_child(overlay)
		title = Label.new()
		title.position = Vector2(16, 61)
		title.add_theme_font_size_override("font_size", 18)
		title.add_theme_constant_override("outline_size", 5)
		overlay.add_child(title)
	for entry in Catalog.GROUPS.Tank:
		if not selected_capture_hero(entry.id):
			continue
		var trial := await choose(practice, "Tank", entry.id)
		if trial == null or trial.viewmodel == null:
			check(false, entry.name + " launches with first-person support")
			await Shutdown.finish(self, 1)
			return
		trial._set_sentry_fire(false)
		await test_views(trial, entry.id)
		nav(trial, "Heroes").pressed.emit()
		await process_frame
	if selected_capture_hero("CHR_Vellaris_Bloodshield"):
		var picker: Control = practice.picker
		picker.role_tabs.Damage.pressed.emit()
		var index: int = picker.current_group.find_custom(func(entry: Dictionary): return entry.id == "CHR_Vellaris_Bloodshield")
		picker.heroes.select(index)
		picker.heroes.item_selected.emit(index)
		var bloodshield := picker.get_node("%BloodshieldTrial") as Button
		check(bloodshield.visible, "Vellaris exposes a Bloodshield trial beside her Damage trial")
		bloodshield.pressed.emit()
		await ticks(8)
		var vellaris: Node3D = practice.trial
		check(vellaris.kit.has("passive") and vellaris.kit.passive.name == "Royal Ichor",
				"The alternate button selects Vellaris's Tank kit")
		await test_views(vellaris, "CHR_Vellaris_Bloodshield")
	check(casts == (52 if capture_hero.is_empty() else capture_expected_casts), "Required Tank action slots executed")
	if not frame_dir.is_empty():
		check(frame == casts * 14, "Captured every live Tank cast")
	if failures == 0:
		if capture_hero.is_empty():
			print("TANK_REACH_VIEWS_PASS: 10 roster tanks and Vellaris, 52 live casts synchronized across both rigs, %d rendered frames" % frame)
		else:
			print("TANK_REACH_VIEWS_SHARD_PASS: hero=%s casts=%d rendered_frames=%d" % [capture_hero, casts, frame])
	await Shutdown.finish(self, 0 if failures == 0 else 1)
