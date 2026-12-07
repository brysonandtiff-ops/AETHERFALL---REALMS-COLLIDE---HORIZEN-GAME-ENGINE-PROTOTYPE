extends SceneTree

const DRILL := "res://scenes/characters/heroes/DreadhullDrill.tscn"
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func tap(code: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func capture(level: Node3D) -> void:
	var folder := OS.get_environment("AF_ROSTER_CAPTURE_DIR")
	if folder.is_empty():
		return
	if DisplayServer.get_name() == "headless" or not DirAccess.dir_exists_absolute(folder):
		check(false, "Drill capture needs a graphical viewport and output directory")
		return
	level.set_physics_process(false)
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	check(not frame.is_empty() and frame.save_png(folder.path_join("Dreadhull_Drill.png")) == OK,
			"Save Dreadhull ability capture")
	level.set_physics_process(true)

func run() -> void:
	if change_scene_to_file(DRILL) != OK:
		quit(1)
		return
	await process_frame
	await process_frame
	var level := current_scene
	await ticks(8)
	check(level.player.is_on_floor() and level.buttons.size() == 5 and level.hero_scene == null,
			"Drill loads the grounded practice avatar and all five action slots")
	tap(KEY_E)
	await ticks(4)
	check(level.bulwark == null and level.cooldowns[level.Action.BULWARK] == 0.0, "Cover requires salvage")

	var wall = level.box("PracticeCover", Vector3(0, 1.14, 0), Vector3(2.8, 2.28, 0.45), Color.WHITE)
	await ticks(5)
	tap(KEY_R)
	await ticks(4)
	check(level.sentry_hp == 100.0, "Dredge Snare respects the sightline")
	wall.queue_free()
	await ticks(4)
	level.reset_trial()
	await ticks(6)
	var initial_z: float = level.sentry.position.z
	tap(KEY_R)
	await ticks(4)
	check(level.sentry_hp == 82.0 and level.sentry.position.z > initial_z + 1.0, "Dredge Snare damages and pulls the sentry")
	var snared_z: float = level.sentry.position.z
	var shot: float = level.until_shot
	tap(KEY_F)
	await ticks(4)
	check(level.sentry_hp == 67.0 and level.sentry.position.z > snared_z + 1.2 and level.until_shot > shot + 0.5,
			"Wreckline Drag pulls and delays the enemy")

	level.reset_trial()
	await ticks(8)
	level.until_shot = 0.01
	await ticks(4)
	check(level.player_hp == 105.0, "The sentry deals unprotected damage")
	level.buttons[level.Action.RECALL].pressed.emit()
	await ticks(4)
	check(level.salvage == 2 and level.player_hp == 117.0 and level.armor == 18.0,
			"Recall recovers two wreck pieces, health and armor")
	tap(KEY_E)
	await ticks(5)
	check(level.bulwark != null and level.salvage == 1, "Reforge uses salvage to add physical cover")
	for i in range(2):
		level.until_shot = 0.01
		await ticks(4)
	check(level.player_hp == 117.0 and level.charge == 40.0 and level.barrier_integrity == 2.0,
			"Bulwark intercepts real shots and charges Sunken Claim")
	tap(KEY_G)
	await ticks(8)
	check(level.forge.visible and level.forge_time > 7.0 and level.charge == 0.0
			and not level.forge_cover.is_empty(), "Graveyard Forge spends full charge and raises temporary cover")
	await capture(level)
	var old_salvage: int = level.salvage
	level.debris[3].position = level.forge.position + Vector3(1.1, 0.0, 0.1)
	await ticks(55)
	check(level.salvage == old_salvage + 1 and not level.debris[3].visible,
			"Forge continues reclaiming nearby wreckage")
	level.forge_time = 0.03
	await ticks(8)
	check(not level.forge.visible and level.forge_cover.is_empty(), "Forge duration and cover expire")
	tap(KEY_T)
	await ticks(8)
	check(level.salvage == 0 and level.charge == 0.0 and level.armor == 0.0 and level.bulwark == null
			and level.debris.all(func(pile): return pile.visible), "Retry resets the salvage state")
	for pile in level.debris:
		pile.hide()
	tap(KEY_G)
	await ticks(5)
	level.until_shot = 0.01
	await ticks(4)
	check(level.player_hp == 111.0 and level.charge == 6.0,
			"Forge mitigates an exposed shot inside its zone and stores the prevented damage")
	if failures == 0:
		print("DREADHULL_DRILL_PASS: cover-aware pulls, wreckage recovery, bulwark interception, passive charge, forge duration and reset")
	quit(0 if failures == 0 else 1)
