extends SceneTree

const Shutdown := preload("res://tests/capture_audio_shutdown.gd")

const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const REACH := "res://scenes/levels/realms/unbound_reach/unbound_reach.tscn"
const CLIPS := {"Idle": "Idle", "Stride": "Stride", "Glide": "Wing-Cloak", "Perch": "Inverted perch pose", "CrossSlash": "Twin Khopesh"}

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var directory := OS.get_environment("AF_SYPHRA_MOTION_DIR")
	if not DirAccess.dir_exists_absolute(directory) or DisplayServer.get_name() == "headless":
		push_error("Syphra capture requires an existing output directory and a graphical viewport")
		await Shutdown.finish(self, 1)
		return
	change_scene_to_file(REACH)
	await scene_changed
	var reach := current_scene
	var roster: Array = Catalog.GROUPS.Damage
	var index := roster.find_custom(func(entry: Dictionary): return entry.id == "CHR_Syphra")
	reach.hero_practice.start_trial(roster[index], "Damage")
	await process_frame
	await process_frame
	var trial: Node3D = reach.hero_practice.trial
	trial.set_physics_process(false)
	trial.controls_layer.hide()
	var motion: AnimationPlayer = trial.motion
	motion.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var credits := CanvasLayer.new()
	trial.add_child(credits)
	var label := Label.new()
	label.position = Vector2(26, 20)
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_constant_override("outline_size", 8)
	credits.add_child(label)
	var frame_index := 0
	for clip in CLIPS:
		if not motion.has_animation(clip):
			push_error("Missing Syphra animation: " + clip)
			await Shutdown.finish(self, 1)
			return
		label.text = "SYPHRA V4  ·  " + CLIPS[clip]
		motion.stop()
		motion.play(clip)
		motion.advance(0.0)
		var count := ceili(motion.get_animation(clip).length * 24)
		for i in range(count):
			var angle := 0.46 + sin(float(frame_index) / 56.0) * 0.19
			if clip == "Perch":
				angle += 2.18
			var focus: Vector3 = trial.player.global_position + Vector3.UP * 0.98
			trial.camera.global_position = focus + Vector3(5.2 * sin(angle), 0.85, -5.2 * cos(angle))
			trial.camera.fov = 40.0
			trial.camera.look_at(focus)
			await process_frame
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			if frame.save_png(directory.path_join("frame-%03d.png" % frame_index)) != OK:
				push_error("Could not save viewport frame")
				await Shutdown.finish(self, 1)
				return
			frame_index += 1
			motion.advance(1.0 / 24.0)
	print("SYPHRA_V4_MOTION_PASS: %d native Godot frames across all five imported animations" % frame_index)
	await Shutdown.finish(self, 0)
