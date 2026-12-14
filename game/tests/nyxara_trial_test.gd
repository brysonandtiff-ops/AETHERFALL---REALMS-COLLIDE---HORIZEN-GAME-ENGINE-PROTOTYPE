extends SceneTree

const Shutdown := preload("res://tests/capture_audio_shutdown.gd")

const HOME := "res://scenes/bootstrap/main.tscn"
const REACH := "res://scenes/levels/realms/unbound_reach/unbound_reach.tscn"
const CLIPS := [&"EclipseCrescent", &"UmbraScreen", &"Moonward", &"TotalEclipse", &"VoidGrasp"]
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func screenshot(name: String) -> void:
	var directory := OS.get_environment("AF_NYXARA_CAPTURE_DIR")
	if directory.is_empty():
		return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(directory.path_join(name + ".png")) == OK, "Save " + name)

func open_trial(capture_profile := true) -> Node:
	change_scene_to_file(HOME)
	await scene_changed
	current_scene.get_node("%HeroRoster").pressed.emit()
	await process_frame
	var roster: Control = current_scene.roster
	var index: int = roster.current_group.find_custom(func(entry: Dictionary): return entry.id == "CHR_Nyxara")
	if index < 0:
		return null
	var cards: ItemList = roster.heroes
	cards.select(index)
	cards.item_selected.emit(index)
	await process_frame
	check(roster.selected.mesh == "Nyxara_V4.glb" and roster.model_pivot.get_child_count() == 1,
			"Nyxara’s V4 model appears in the Tank gallery")
	if capture_profile:
		await screenshot("Nyxara_Profile")
	roster.play.pressed.emit()
	await scene_changed
	await ticks(12)
	return current_scene.hero_practice.trial if current_scene.scene_file_path == REACH else null

func ready_action(trial: Node, action: int) -> void:
	trial.reset_trial()
	if action == 3:
		trial.player.position = Vector3(0.0, 0.10, -0.8)
		trial.allies[0].hp = 37.0
	await ticks(8)
	trial.until_shot = 1.0

func test_combat(trial: Node, rig: Skeleton3D) -> void:
	await ready_action(trial, 0)
	trial.buttons[0].pressed.emit()
	await ticks(8)
	check(trial.sentry_hp == 82.0 and trial.motion.current_animation == CLIPS[0], "Eclipse Crescent damages a visible target and animates the cast")

	await ready_action(trial, 1)
	var shield := rig.find_bone("Shield")
	var idle := rig.get_bone_pose_rotation(shield)
	trial.buttons[1].pressed.emit()
	await ticks(13)
	check(trial.fixture_kind == "screen" and trial.fixture.get_node_or_null("UmbraWard") != null and
			trial.motion.current_animation == CLIPS[1], "Umbra Screen projects its eclipse panel and plays the shield clip")
	check(idle.angle_to(rig.get_bone_pose_rotation(shield)) > 0.06, "Nyxara articulates her held shield")
	trial.volley = 2
	trial.until_shot = 0.01
	await ticks(4)
	check(trial.player_hp == trial.max_hp and trial.fixture_hp == 34.0 and trial.last_event == "Umbra screen took the shot",
			"The live sentry hits Umbra Screen instead of the player")
	await screenshot("Nyxara_Umbra_Screen")
	for hit in range(2):
		trial.volley = 2
		trial.until_shot = 0.01
		await ticks(4)
	check(trial.fixture == null and trial.last_event == "Umbra screen broke", "Three live shots break the screen")

	await ready_action(trial, 2)
	trial.buttons[2].pressed.emit()
	await ticks(7)
	check(trial.allies[0].shield == 30.0 and trial.ally_wards[0].visible and trial.motion.current_animation == CLIPS[2],
			"Moonward visibly shields the nearby practice ally")
	trial.volley = 0
	trial.until_shot = 0.01
	await ticks(4)
	check(trial.allies[0].hp == 56.0 and trial.allies[0].shield == 10.0, "Moonward absorbs a live ally shot")

	await ready_action(trial, 3)
	trial.buttons[3].pressed.emit()
	await ticks(13)
	check(trial.fields.size() == 1 and trial.fields[0].effect.get_child_count() == 1 and trial.motion.current_animation == CLIPS[3],
			"Total Eclipse opens its two-ring field and triggers the matching clip")
	check(trial.allies[0].hp == 40.0 and trial.allies[0].shield == 14.0 and trial.until_shot > 1.1,
			"Total Eclipse heals and wards an ally while delaying sentry fire")
	await screenshot("Nyxara_Total_Eclipse")
	trial.fields[0].life = 0.01
	await ticks(3)
	check(trial.fields.is_empty(), "An expired eclipse field is removed")

	await ready_action(trial, 4)
	var cover := trial.box("GraspTestCover", Vector3(0, 1.32, -0.48), Vector3(7.0, 2.6, 0.38), Color.BLACK) as StaticBody3D
	await ticks(4)
	var start: Vector3 = trial.sentry.position
	trial.buttons[4].pressed.emit()
	await ticks(5)
	check(trial.sentry.position == start and trial.cooldowns[4] == 0.0 and not trial.grasp_path.visible,
			"Cover blocks Void Grasp and its displacement trail")
	cover.queue_free()
	await ticks(5)
	trial.buttons[4].pressed.emit()
	await ticks(8)
	check(trial.sentry.position.z > start.z + 1.9 and trial.sentry_hp == 91.0 and trial.motion.current_animation == CLIPS[4],
			"Void Grasp pulls an exposed sentry and plays the grasp clip")
	check(trial.grasp_path.visible and trial.grasp_path.mesh.get_surface_count() == 2 and trial.grasp_marker.visible and
			is_equal_approx(trial.grasp_marker.position.z, trial.sentry.position.z),
			"The two pull trails point to the sentry’s actual landing position")
	await screenshot("Nyxara_Void_Grasp")
	await ticks(30)
	check(not trial.grasp_path.visible and not trial.grasp_marker.visible, "The Void Grasp trail fades away")
	trial.reset_trial()
	await ticks(5)
	check(trial.sentry.position == start and trial.sentry_hp == 100.0 and trial.motion.current_animation == &"Idle" and
			trial.fields.is_empty() and trial.cooldowns.count(0.0) == 5, "Retry resets the sentry, hazards and action cooldowns")
	trial.touch_move = Vector2(0.0, -0.8)
	await ticks(12)
	check(trial.motion.current_animation == &"Stride", "Movement selects the stride clip")
	trial.set_picker_paused(true)
	check(trial.motion.speed_scale == 0.0, "The picker pauses Nyxara’s rig")
	trial.set_picker_paused(false)

func record_trial(trial: Node, directory: String) -> void:
	var names := ["Eclipse Crescent", "Umbra Screen", "Moonward", "Total Eclipse", "Void Grasp"]
	var title := Label.new()
	title.position = Vector2(26, 20)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_constant_override("outline_size", 8)
	var overlay := CanvasLayer.new()
	trial.add_child(overlay)
	overlay.add_child(title)
	var frame := 0
	for action in range(names.size()):
		await ready_action(trial, action)
		trial.until_shot = 8.0
		trial.controls_layer.get_node("TrialHUD").hide()
		title.text = "NYXARA V4  ·  " + names[action]
		trial.buttons[action].pressed.emit()
		for sample in range(30):
			await process_frame
			var focus: Vector3 = trial.player.global_position + Vector3(0, 0.97, -1.0)
			var offset := Vector3(3.1, 2.55, 4.65) if action > 0 else Vector3(3.2, 1.10, -4.95)
			trial.camera.position = focus + offset
			trial.camera.fov = 49.0
			trial.camera.look_at(focus)
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(directory.path_join("frame-%03d.png" % frame)) != OK:
				check(false, "Save Nyxara gameplay frame")
				return
			frame += 1
		check(trial.cooldowns[action] > 0.0, "Captured the actual " + names[action] + " cast")
	print("NYXARA_V4_MOTION_PASS: %d native Reach frames across five live ability casts" % frame)

func run() -> void:
	var phase := OS.get_environment("AF_SECONDARY_CAPTURE_PHASE")
	if phase not in ["", "combat", "motion"]:
		check(false, "Unknown Nyxara capture phase: " + phase)
		await Shutdown.finish(self, 1)
		return
	var directory := OS.get_environment("AF_NYXARA_MOTION_DIR")
	if phase == "motion" and (directory.is_empty() or not DirAccess.dir_exists_absolute(directory)):
		check(false, "Nyxara motion phase requires an existing AF_NYXARA_MOTION_DIR")
		await Shutdown.finish(self, 1)
		return
	var trial := await open_trial(phase in ["", "combat"])
	if trial == null:
		check(false, "Nyxara opens from the Tank gallery into the shared Reach")
		await Shutdown.finish(self, 1)
		return
	check(trial.hero_scene.resource_path.ends_with("/Nyxara_V4.glb") and trial.buttons.size() == 5,
			"The Reach uses Nyxara V4 and exposes five action buttons")
	var rig := trial.hero.find_child("Skeleton3D", true, false) as Skeleton3D
	if rig == null or rig.get_bone_count() != 20 or rig.find_bone("Shield") < 0 or trial.motion == null:
		check(false, "Nyxara imports the twenty-joint rig and separate shield joint")
		await Shutdown.finish(self, 1)
		return
	for clip in [&"Idle", &"Stride"] + CLIPS:
		check(trial.motion.has_animation(clip), "V4 contains " + clip)
	if phase in ["", "combat"]:
		await test_combat(trial, rig)
	if failures == 0 and not directory.is_empty() and phase in ["", "motion"]:
		await record_trial(trial, directory)
	if failures == 0:
		if phase.is_empty():
			print("NYXARA_TRIAL_PASS: V4 eclipse rig, five live abilities, projectile interception, ally warding, cover-limited pull and retry")
		else:
			print("NYXARA_TRIAL_PHASE_PASS: phase=" + phase)
	await Shutdown.finish(self, 0 if failures == 0 else 1)
