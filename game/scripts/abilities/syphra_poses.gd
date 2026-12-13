extends RefCounted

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

static func install(hero: Node3D, motion: AnimationPlayer) -> void:
	if motion.has_animation_library(&"Reach"): return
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
