extends RefCounted
## Animates rigid parts of the archived ThornDell blockout, in its original +Z-forward space.

const LEG_PARTS := ["Foot_", "Heel_", "Shin_", "Knee_", "Leg_"]
const HEAD_PARTS := ["Head_", "Brow_", "Nose_", "Jaw_", "Eye_", "Eyebrow_", "Cheek_", "Ear_", "Beard_", "Antler_"]
const ARM_PARTS := ["Deltoid_", "Pauldron_", "Shoulder_", "UpperArm_", "Arm_ResinVein_"]
const FOREARM_PARTS := ["ElbowRock_", "Forearm_", "Gauntlet_", "Fist_", "Finger_", "Fingertip_"]
const HIP_PARTS := ["Pelvis_", "Waist_", "Belt_", "BattleTabard_", "Tabard_", "Vial_"]
const LEG_JOINTS := [&"ThighL", &"ThighR", &"ShinL", &"ShinR"]
const GESTURE_JOINTS := [&"Torso", &"Head", &"ArmL", &"ArmR", &"ForearmL", &"ForearmR"]

var gait: AnimationPlayer
var gesture: AnimationPlayer
var joints: Dictionary[StringName, Node3D] = {}
var model: Node3D

func _init(imported_model: Node3D) -> void:
	model = imported_model
	_mount_parts()
	gait = _animation_player("Gait")
	gesture = _animation_player("Gesture")
	gesture.animation_finished.connect(_return_to_ready)
	_add_gait()
	_add_gestures()

func _mount_parts() -> void:
	var original_parts := model.find_children("*", "MeshInstance3D", true, false)
	var motion_root := _pivot(model, &"MotionRoot", Vector3.ZERO)
	var torso := _pivot(motion_root, &"Torso", Vector3(0.0, 1.52, -0.03))
	_pivot(torso, &"Head", Vector3(0.0, 1.19, 0.07))
	for side in [-1.0, 1.0]:
		var suffix := "L" if side < 0.0 else "R"
		var thigh := _pivot(motion_root, StringName("Thigh" + suffix), Vector3(side * 0.42, 1.45, -0.04))
		_pivot(thigh, StringName("Shin" + suffix), Vector3(side * 0.07, -0.53, 0.20))
		var arm := _pivot(torso, StringName("Arm" + suffix), Vector3(side * 0.76, 0.98, 0.0))
		_pivot(arm, StringName("Forearm" + suffix), Vector3(side * 0.36, -0.59, 0.16))
	var model_space := model.global_transform.affine_inverse()
	for item in original_parts:
		var mesh := item as MeshInstance3D
		var center := model_space * (mesh.global_transform * mesh.get_aabb().get_center())
		var joint := _joint_for_part(str(mesh.name).trim_prefix("GEO_"), center.x)
		mesh.reparent(joints[joint], true)

func _pivot(parent: Node3D, joint: StringName, position: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = joint
	pivot.position = position
	parent.add_child(pivot)
	joints[joint] = pivot
	return pivot

func _matches_prefix(part: String, prefixes: Array) -> bool:
	for prefix in prefixes:
		if part.begins_with(prefix):
			return true
	return false

func _joint_for_part(part: String, x: float) -> StringName:
	var side := "L" if x < 0.0 else "R"
	if part.begins_with("Thigh_"):
		return StringName("Thigh" + side)
	if _matches_prefix(part, LEG_PARTS):
		return StringName("Shin" + side)
	if _matches_prefix(part, HEAD_PARTS):
		return &"Head"
	if _matches_prefix(part, FOREARM_PARTS):
		return StringName("Forearm" + side)
	if _matches_prefix(part, ARM_PARTS) or (absf(x) > 0.62 and _matches_prefix(part, ["Moss_", "Fungus_"])):
		return StringName("Arm" + side)
	if _matches_prefix(part, HIP_PARTS):
		return &"MotionRoot"
	return &"Torso"

func _animation_player(label: String) -> AnimationPlayer:
	var animation := AnimationPlayer.new()
	animation.name = label
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	model.add_child(animation)
	animation.add_animation_library(&"", AnimationLibrary.new())
	return animation

func _clip(player: AnimationPlayer, label: StringName, targets: Array, frames: Array, loop := false) -> void:
	var animation := Animation.new()
	animation.length = frames.back()[0]
	animation.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for target in targets:
		var track := animation.add_track(Animation.TYPE_VALUE)
		var joint: Node3D = joints[target]
		var property := "position" if target == &"MotionRoot" else "rotation_degrees"
		animation.track_set_path(track, NodePath(str(model.get_path_to(joint)) + ":" + property))
		animation.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC if loop else Animation.INTERPOLATION_LINEAR)
		for frame in frames:
			animation.track_insert_key(track, frame[0], frame[1].get(target, Vector3.ZERO))
	player.get_animation_library(&"").add_animation(label, animation)

func _add_gait() -> void:
	var targets := LEG_JOINTS + [&"MotionRoot"]
	_clip(gait, &"idle", targets, [[0.0, {}], [2.2, {}]], true)
	var planted := {&"ThighL": Vector3(-22, 0, 0), &"ThighR": Vector3(19, 0, 0),
			&"ShinL": Vector3(5, 0, 0), &"ShinR": Vector3(12, 0, 0)}
	_clip(gait, &"walk", targets, [
		[0.0, planted],
		[0.26, {&"ThighL": Vector3(2, 0, 0), &"ThighR": Vector3(-7, 0, 0),
				&"ShinL": Vector3(2, 0, 0), &"ShinR": Vector3(35, 0, 0), &"MotionRoot": Vector3(0, 0.03, 0)}],
		[0.52, {&"ThighL": Vector3(19, 0, 0), &"ThighR": Vector3(-22, 0, 0),
				&"ShinL": Vector3(12, 0, 0), &"ShinR": Vector3(5, 0, 0)}],
		[0.78, {&"ThighL": Vector3(-7, 0, 0), &"ThighR": Vector3(2, 0, 0),
				&"ShinL": Vector3(35, 0, 0), &"ShinR": Vector3(2, 0, 0), &"MotionRoot": Vector3(0, 0.03, 0)}],
		[1.04, planted],
	], true)

func _add_gestures() -> void:
	_clip(gesture, &"ready", GESTURE_JOINTS, [
		[0.0, {}], [1.1, {&"Torso": Vector3(2, 0, 0), &"Head": Vector3(-2, 2, 0)}], [2.2, {}],
	], true)
	_clip(gesture, &"attack", GESTURE_JOINTS, [
		[0.0, {}],
		[0.13, {&"Torso": Vector3(5, 10, -3), &"ArmR": Vector3(-76, -8, -16), &"ForearmR": Vector3(-22, 0, 0)}],
		[0.29, {&"Torso": Vector3(3, 3, 0), &"ArmR": Vector3(-33, 0, -8), &"ForearmR": Vector3(-18, 0, 0)}],
		[0.52, {}],
	])
	_clip(gesture, &"root", GESTURE_JOINTS, [
		[0.0, {}],
		[0.18, {&"Torso": Vector3(9, -9, 5), &"Head": Vector3(-6, 0, 0), &"ArmL": Vector3(-71, 4, 19),
				&"ForearmL": Vector3(-37, 0, 0), &"ArmR": Vector3(-30, 0, -8)}],
		[0.42, {&"Torso": Vector3(5, -4, 2), &"ArmL": Vector3(-48, 2, 13), &"ForearmL": Vector3(-23, 0, 0)}],
		[0.70, {}],
	])
	_clip(gesture, &"venom", GESTURE_JOINTS, [
		[0.0, {}],
		[0.16, {&"Torso": Vector3(-6, 10, -6), &"ArmR": Vector3(-102, -14, -7), &"ForearmR": Vector3(-35, 0, 0)}],
		[0.34, {&"Torso": Vector3(7, 3, 0), &"ArmR": Vector3(-57, -3, -11), &"ForearmR": Vector3(-8, 0, 0)}],
		[0.68, {}],
	])
	var brace := {&"Torso": Vector3(7, 0, 0), &"Head": Vector3(-4, 0, 0), &"ArmL": Vector3(-54, 0, 24),
			&"ArmR": Vector3(-54, 0, -24), &"ForearmL": Vector3(-38, 0, 10), &"ForearmR": Vector3(-38, 0, -10)}
	_clip(gesture, &"guard", GESTURE_JOINTS, [[0.0, {}], [0.23, brace], [1.8, brace], [2.0, {}]])

func reset() -> void:
	gait.stop()
	gesture.stop()
	gait.speed_scale = 1.0
	gait.play(&"idle", 0.0)
	gesture.play(&"ready", 0.0)
	gait.advance(0.0)
	gesture.advance(0.0)

func set_move_ratio(ratio: float) -> void:
	var clip := &"walk" if ratio > 0.04 else &"idle"
	gait.speed_scale = clampf(ratio, 0.26, 1.0) if clip == &"walk" else 1.0
	if gait.current_animation != clip:
		gait.play(clip, 0.16)

func play_gesture(clip: StringName) -> void:
	gesture.play(clip, 0.08)

func _return_to_ready(_clip_name: StringName) -> void:
	gesture.play(&"ready", 0.12)
