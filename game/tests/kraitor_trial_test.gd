extends SceneTree

const Shutdown := preload("res://tests/capture_audio_shutdown.gd")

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

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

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

func exercise_first_person(trial: Node) -> void:
	var arms: Node3D = trial.viewmodel.get_node("ArmViewport/Arms")
	var arm_rig := arms.find_child("Skeleton3D", true, false) as Skeleton3D
	if arm_rig == null or arm_rig.get_bone_count() != 2:
		check(false, "The viewport imports exactly the two animated forearm joints")
		return
	var forearm := arm_rig.find_bone("Forearm.R")
	for mesh in arms.find_children("*", "MeshInstance3D", true, false):
		check(mesh.skin != null and mesh.skin.get_bind_count() == 2, "Each gauntlet binds to the animated forearm rig")
	trial.reset_trial()
	await ticks(8)
	check(not trial.first_person and trial.hero.visible and not trial.viewmodel.visible, "New trials open in third person")
	key(KEY_V)
	check(trial.first_person and not trial.hero.visible and trial.viewmodel.visible and trial.reticle.visible,
			"V switches to the gauntlets and aiming reticle")
	check(trial.camera.global_position.is_equal_approx(trial._eye()), "The first-person camera shares the aiming origin")
	check(trial.viewmodel.get_node("ArmViewport").find_world_3d() != trial.get_world_3d(),
			"Gauntlets render in their own 3D world")

	await ticks(3)
	check(trial.reticle.aimed and trial.reticle.primary_ready, "Center ray detects the visible sentry")
	trial._turn_view(Vector2(0.0, -0.9))
	await ticks(2)
	check(not trial.reticle.aimed, "Looking above the target clears the gold sight")
	trial.reset_trial()
	var rt := InputEventJoypadMotion.new()
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = 0.95
	root.push_input(rt)
	await ticks(3)
	check(trial.cooldowns[0] == 0 and trial.reticle.primary_ready and trial.reticle.hit_left == 0,
			"Out-of-range RT attempts keep Knuckles ready without a hit marker")
	rt.axis_value = trial.trial_pad.settings["RT threshold"] * 0.8
	root.push_input(rt)
	rt.axis_value = 1.0
	root.push_input(rt)
	check(trial.pending.is_empty(), "Trigger jitter does not repeat a cast")
	rt.axis_value = 0.0
	root.push_input(rt)
	rt.axis_value = 1.0
	root.push_input(rt)
	check(trial.pending.has(0), "A released trigger can fire again")
	trial.player.position.z = -1.8
	await ticks(3)
	check(trial.cooldowns[0] > 0 and not trial.reticle.primary_ready and trial.reticle.hit_left > 0,
			"Close-range RT confirms a hit and dims the reticle")
	trial.reset_trial()
	var touch := InputEventScreenTouch.new()
	touch.index = 2
	touch.position = root.get_visible_rect().size * Vector2(.76, .55)
	touch.pressed = true
	root.push_input(touch)
	var left := InputEventScreenTouch.new()
	left.position = root.get_visible_rect().size * Vector2(.24, .55)
	left.index = 1
	left.pressed = true
	root.push_input(left, true)
	check(trial.touch_index == 1, "Move finger can join an active look drag")
	left.pressed = false
	root.push_input(left, true)
	check(trial.touch_index == -1 and trial.look_finger == 2, "Move release keeps look active")
	var drag := InputEventScreenDrag.new()
	drag.index = touch.index
	drag.position = touch.position
	drag.relative = Vector2(28, -16)
	drag.screen_relative = drag.relative
	root.push_input(drag)
	await ticks(2)
	var yaw: float = trial.player.rotation.y
	check(is_equal_approx(yaw, -0.14) and trial._aim_direction().y > 0.05, "Right-side touch drags aim in yaw and pitch")
	var before: Vector3 = trial.player.position
	var right: Vector3 = trial.player.global_basis.x
	trial.touch_move = Vector2(.8, 0.0)
	await ticks(10)
	trial.touch_move = Vector2.ZERO
	check((trial.player.position - before).dot(right) > 0.2 and is_equal_approx(yaw, trial.player.rotation.y),
			"First-person strafing preserves facing")
	left.pressed = true
	root.push_input(left, true)
	touch.pressed = false
	root.push_input(touch)
	check(trial.touch_index == 1, "Releasing aim leaves movement active")
	left.pressed = false
	root.push_input(left, true)
	check(trial.look_finger == -1, "Releasing the right-side look drag clears capture")
	if DisplayServer.get_name() != "headless":
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = root.get_visible_rect().size * 0.5
		click.pressed = true
		root.push_input(click, true)
		click.pressed = false
		root.push_input(click, true)
		check(trial.owns_pointer and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Clicking the arena captures the mouse")
		key(KEY_ESCAPE)
		check(trial.first_person and not trial.owns_pointer and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,
				"Escape releases mouse capture while keeping the first-person view")

	for action in range(CLIPS.size()):
		trial.reset_trial()
		if action == 0:
			trial.player.position = Vector3(0.0, 0.10, -1.8)
		await ticks(8)
		var resting_hand := arm_rig.get_bone_pose_position(forearm)
		trial.buttons[action].pressed.emit()
		await ticks(3)
		if action == 0:
			check(trial.reticle.hit_left > 0 and trial.viewmodel.cast_kick > 0, "A damaging punch confirms impact and kicks the model")
			check(trial.camera.global_position.is_equal_approx(trial._eye()), "Kick leaves the aiming camera steady")
		await ticks(7)
		check(trial.cooldowns[action] > 0.0 and trial.viewmodel_motion.current_animation == CLIPS[action],
				"First-person ability triggers " + CLIPS[action])
		if action == 0:
			await ticks(8)
			check(arm_rig.get_bone_pose_position(forearm).distance_to(resting_hand) > 0.10,
					"Rift Knuckles translates the bound gauntlet joint")
		if action == 2:
			check(trial.allies.any(func(ally): return ally.shield > 0), "First-person Intercept grants the ally shield")
			await screenshot("Kraitor_V5_First_Person")
			if not OS.get_environment("AF_KRAITOR_CAPTURE_DIR").is_empty():
				var desktop := root.size
				root.size = Vector2i(390, 844)
				await process_frame
				await process_frame
				check(trial.viewmodel.size.aspect() < 1.0 and arms.scale.is_equal_approx(trial.viewmodel.resting_pose.basis.get_scale())
						and trial.viewmodel.model_camera.position.z > 0.0,
						"First-person arms fit the portrait viewport")
				await screenshot("Kraitor_V5_Portrait")
				root.size = desktop
				await process_frame

	var remaining: float = trial.cooldowns[4]
	var playback: float = trial.viewmodel_motion.current_animation_position
	trial.view_button.toggled.emit(false)
	check(not trial.first_person and trial.hero.visible and not trial.viewmodel.visible and
			trial.cooldowns[4] == remaining and trial.viewmodel_motion.current_animation_position == playback,
			"The camera button changes the view without resetting the active ability")
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_RIGHT_STICK
	pad.pressed = true
	root.push_input(pad)
	pad.pressed = false
	root.push_input(pad)
	check(trial.first_person, "Right-stick click opens first person")
	trial.set_picker_paused(true)
	check(trial.viewmodel_motion.speed_scale == 0.0, "The picker pauses first-person motion")
	trial.set_picker_paused(false)
	check(trial.viewmodel_motion.speed_scale == 1.0, "Returning to the trial restores first-person motion")

func record_motion(trial: Node, directory: String) -> void:
	trial.reset_trial()
	trial._set_first_person(true)
	trial.set_physics_process(false)
	trial.controls_layer.get_node("TrialHUD").hide()
	for ally in trial.allies:
		ally.body.hide()
	var motion: AnimationPlayer = trial.viewmodel_motion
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
		label.text = "K.R.A.I.T.O.R. V5  ·  " + titles[clip_index]
		motion.stop()
		motion.play(clip)
		motion.advance(0.0)
		if clip_index == 0:
			# The motion-only phase has just shown a WHEN_VISIBLE SubViewport.
			# Finish its first draws before saving frame zero; manual playback
			# keeps the first pose unchanged throughout this readiness wait.
			for ready_frame in range(2):
				await process_frame
				await RenderingServer.frame_post_draw
			var arm_viewport: SubViewport = trial.viewmodel.get_node("ArmViewport")
			var initial_arms: Image = arm_viewport.get_texture().get_image()
			check(arm_viewport.transparent_bg and initial_arms != null and not initial_arms.is_empty()
					and initial_arms.get_used_rect().has_area(),
					"The gauntlets render before the first saved motion frame")
			check(motion.current_animation == clip and is_zero_approx(motion.current_animation_position),
					"Capture readiness holds the first clip at time zero")
			if failures > 0:
				return
		var first_punch_frame: PackedByteArray
		for i in range(ceili(motion.get_animation(clip).length * 24)):
			await process_frame
			await RenderingServer.frame_post_draw
			if clip == &"RiftKnuckles" and i in [0, 7]:
				var pixels: PackedByteArray = trial.viewmodel.get_node("ArmViewport").get_texture().get_image().get_data()
				if i == 0:
					first_punch_frame = pixels
				else:
					check(pixels != first_punch_frame, "The rendered gauntlet moves during Rift Knuckles")
			if root.get_texture().get_image().save_png(directory.path_join("frame-%03d.png" % frame)) != OK:
				check(false, "Save viewport motion frame")
				return
			frame += 1
			motion.advance(1.0 / 24.0)
	print("KRAITOR_V5_MOTION_PASS: %d first-person Godot frames across seven imported clips" % frame)

func run() -> void:
	var phase := OS.get_environment("AF_SECONDARY_CAPTURE_PHASE")
	if phase not in ["", "third_person", "first_person", "motion"]:
		check(false, "Unknown K.R.A.I.T.O.R. capture phase: " + phase)
		await Shutdown.finish(self, 1)
		return
	var directory := OS.get_environment("AF_KRAITOR_MOTION_DIR")
	if phase == "motion" and (directory.is_empty() or not DirAccess.dir_exists_absolute(directory)):
		check(false, "K.R.A.I.T.O.R. motion phase requires an existing AF_KRAITOR_MOTION_DIR")
		await Shutdown.finish(self, 1)
		return
	change_scene_to_file(HOME)
	await scene_changed
	var menu := current_scene
	menu.get_node("%HeroRoster").pressed.emit()
	await process_frame
	var roster: Control = menu.roster
	check(roster.selected.id == "CHR_KRAIT" and roster.selected.mesh == "Kraitor_V4.glb", "Gallery selects K.R.A.I.T.O.R. V4")
	check(roster.model_pivot.get_child_count() == 1 and roster.get_node("%Partner").text == "Partner · Syphra",
			"V4 gallery model and the Syphra partner link are visible")
	if phase in ["", "third_person"]:
		await screenshot("Kraitor_Profile")
	roster.play.pressed.emit()
	await scene_changed
	await ticks(12)
	if current_scene.scene_file_path != REACH:
		check(false, "K.R.A.I.T.O.R. starts on the shared Reach deck")
		await Shutdown.finish(self, 1)
		return
	var trial: Node = current_scene.hero_practice.trial
	check(trial.hero_scene.resource_path.ends_with("/Kraitor_V4.glb"), "The V5 trial uses V4 for its third-person view")
	var rig := trial.hero.find_child("Skeleton3D", true, false) as Skeleton3D
	if rig == null or trial.motion == null:
		check(false, "V4 exposes the live armature and animation player")
		await Shutdown.finish(self, 1)
		return
	check(rig.get_bone_count() == 20 and rig.find_bone("WingFan.L") >= 0 and rig.find_bone("Cape.R") >= 0,
			"V4 imports 20 joints including the wings and split cape")
	for name in [&"Idle", &"March"] + CLIPS:
		check(trial.motion.has_animation(name), "GLB contains " + name)
		check(trial.viewmodel_motion and trial.viewmodel_motion.has_animation(name), "First-person GLB contains " + name)
	if failures == 0:
		if phase in ["", "third_person"]:
			await exercise_kit(trial, rig)
		if phase in ["", "first_person"]:
			await exercise_first_person(trial)
	if failures == 0 and not directory.is_empty() and phase in ["", "motion"]:
		await record_motion(trial, directory)
	if failures == 0:
		if phase.is_empty():
			print("KRAITOR_TRIAL_PASS: V5 dual cameras, aim, strafe, seven synchronized clips and five abilities")
		else:
			print("KRAITOR_TRIAL_PHASE_PASS: phase=" + phase)
	await Shutdown.finish(self, 0 if failures == 0 else 1)
