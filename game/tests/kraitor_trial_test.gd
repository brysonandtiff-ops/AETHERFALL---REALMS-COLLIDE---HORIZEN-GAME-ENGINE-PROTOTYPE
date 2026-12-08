extends SceneTree

const HOME := "res://scenes/bootstrap/main.tscn"
const REACH := "res://scenes/levels/realms/unbound_reach/unbound_reach.tscn"
const CLIPS := [&"RiftKnuckles", &"VaultDrive", &"GuardianIntercept", &"Breakthrough", &"Rescue"]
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
	var directory := OS.get_environment("AF_KRAITOR_CAPTURE_DIR")
	if directory.is_empty():
		return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(directory.path_join(name + ".png")) == OK, "Save " + name)

func exercise_kit(trial: Node, rig: Skeleton3D) -> void:
	var fan := rig.find_bone("WingFan.L")
	var fore_left := rig.find_bone("Forearm.L")
	var fore_right := rig.find_bone("Forearm.R")
	for action in range(CLIPS.size()):
		trial.reset_trial()
		if action == 0:
			trial.player.position = Vector3(0.0, 0.10, -1.8)
		await ticks(8)
		var before: Vector3 = trial.player.position
		var idle := rig.get_bone_pose_rotation(fan)
		var elbow_span := rig.get_bone_global_pose(fore_left).origin.distance_to(rig.get_bone_global_pose(fore_right).origin)
		trial.buttons[action].pressed.emit()
		await ticks(12)
		check(trial.motion.current_animation == CLIPS[action], "Ability triggers " + CLIPS[action])
		match action:
			0:
				check(trial.sentry_hp == 79.0, "Rift Knuckles lands the existing melee damage")
			1:
				check(trial.player.position.distance_to(before) > 1.0 and trial.vault_charges == 1,
						"Vault Drive uses its first charge and travels along the deck")
				check(idle.angle_to(rig.get_bone_pose_rotation(fan)) > 0.05, "Vault articulates the live wing fan")
			2:
				check(trial.allies.any(func(ally): return ally.shield > 0), "Guardian Intercept shields a practice ally")
				var guard_span := rig.get_bone_global_pose(fore_left).origin.distance_to(rig.get_bone_global_pose(fore_right).origin)
				check(guard_span < elbow_span - 0.05, "Guardian Intercept brings both forearms in to brace")
				await screenshot("Kraitor_Intercept")
			3:
				check(trial.player.position.distance_to(before) > 1.0, "Breakthrough advances along the lane")
			4:
				check(trial.link != null and trial.link_left > 0.0, "Not One Left Behind links to a nearby ally")
	trial.reset_trial()
	await ticks(8)
	check(trial.motion.current_animation == &"Idle" and is_zero_approx(trial.dash_left), "Retry restores the idle stance")
	trial.touch_move = Vector2(0, -0.8)
	await ticks(14)
	check(trial.motion.current_animation == &"March", "Normal movement animates the armored legs")
	trial.set_picker_paused(true)
	check(trial.motion.speed_scale == 0.0, "Opening the picker pauses the live rig")
	trial.set_picker_paused(false)
	check(trial.motion.speed_scale == 1.0, "Closing the picker resumes the live rig")

func record_motion(trial: Node, directory: String) -> void:
	trial.reset_trial()
	trial.set_physics_process(false)
	trial.controls_layer.hide()
	for ally in trial.allies:
		ally.body.hide()
	var motion: AnimationPlayer = trial.motion
	motion.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var captions := CanvasLayer.new()
	trial.add_child(captions)
	var label := Label.new()
	label.position = Vector2(26, 20)
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_constant_override("outline_size", 8)
	captions.add_child(label)
	var names := [&"Idle", &"March"] + CLIPS
	var titles := ["Idle", "March", "Rift Knuckles", "Vault Drive", "Guardian Intercept", "Breakthrough", "Not One Left Behind"]
	var frame := 0
	for clip_index in range(names.size()):
		var clip: StringName = names[clip_index]
		label.text = "K.R.A.I.T.O.R. V4  ·  " + titles[clip_index]
		motion.stop()
		motion.play(clip)
		motion.advance(0.0)
		for i in range(ceili(motion.get_animation(clip).length * 24)):
			var angle := lerpf(0.30, 0.81, float(clip_index) / (names.size() - 1)) + 0.07 * sin(i / 16.0)
			var target: Vector3 = trial.player.global_position + Vector3.UP * 1.03
			trial.camera.position = target + Vector3(4.5 * sin(angle), 0.74, -4.5 * cos(angle))
			trial.camera.fov = 43.0
			trial.camera.look_at(target)
			await process_frame
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(directory.path_join("frame-%03d.png" % frame)) != OK:
				check(false, "Save viewport motion frame")
				return
			frame += 1
			motion.advance(1.0 / 24.0)
	print("KRAITOR_V4_MOTION_PASS: %d native Godot frames across seven imported clips" % frame)

func run() -> void:
	change_scene_to_file(HOME)
	await scene_changed
	var menu := current_scene
	menu.get_node("%HeroRoster").pressed.emit()
	await process_frame
	var roster: Control = menu.roster
	check(roster.selected.id == "CHR_KRAIT" and roster.selected.mesh == "Kraitor_V4.glb", "Gallery selects K.R.A.I.T.O.R. V4")
	check(roster.model_pivot.get_child_count() == 1 and roster.get_node("%Partner").text == "Partner · Syphra",
			"V4 gallery model and the Syphra partner link are visible")
	await screenshot("Kraitor_Profile")
	roster.play.pressed.emit()
	await scene_changed
	await ticks(12)
	if current_scene.scene_file_path != REACH:
		check(false, "K.R.A.I.T.O.R. starts on the shared Reach deck")
		quit(1)
		return
	var trial: Node = current_scene.hero_practice.trial
	check(trial.hero_scene.resource_path.ends_with("/Kraitor_V4.glb"), "Reach uses the winged V4 export")
	var rig := trial.hero.find_child("Skeleton3D", true, false) as Skeleton3D
	if rig == null or trial.motion == null:
		check(false, "V4 exposes the live armature and animation player")
		quit(1)
		return
	check(rig.get_bone_count() == 20 and rig.find_bone("WingFan.L") >= 0 and rig.find_bone("Cape.R") >= 0,
			"V4 imports 20 joints including the wings and split cape")
	for name in [&"Idle", &"March"] + CLIPS:
		check(trial.motion.has_animation(name), "GLB contains " + name)
	if failures == 0:
		await exercise_kit(trial, rig)
	var directory := OS.get_environment("AF_KRAITOR_MOTION_DIR")
	if failures == 0 and not directory.is_empty():
		await record_motion(trial, directory)
	if failures == 0:
		print("KRAITOR_TRIAL_PASS: winged V4, Intercept brace, seven clips, five existing actions and Syphra profile link")
	quit(0 if failures == 0 else 1)
