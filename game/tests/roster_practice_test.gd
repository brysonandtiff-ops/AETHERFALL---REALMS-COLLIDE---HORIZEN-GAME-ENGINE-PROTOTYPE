extends SceneTree

const Shutdown := preload("res://tests/capture_audio_shutdown.gd")

const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const Kits := preload("res://scripts/characters/roster_kits.gd")
const Practice := preload("res://scenes/characters/heroes/RosterTrial.tscn")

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

func open_trial(id: String) -> Node:
	for role in Catalog.GROUPS:
		for entry in Catalog.GROUPS[role]:
			if entry.id == id:
				var trial := Practice.instantiate()
				trial.configure(entry, Kits.KITS[id], Catalog.model_path(entry), role)
				var error := change_scene_to_node(trial)
				check(error == OK, "Open configured scene for " + id)
				await process_frame
				await process_frame
				await ticks(8)
				return current_scene
	return null

func press(level: Node, slot: int, delay := 4) -> void:
	level.buttons[slot].pressed.emit()
	await ticks(delay)

func capture(level: Node3D, name: String) -> void:
	var out := OS.get_environment("AF_ROSTER_CAPTURE_DIR")
	if out.is_empty():
		return
	if not DirAccess.dir_exists_absolute(out) or DisplayServer.get_name() == "headless":
		check(false, "Practice capture requires a graphical viewport and output directory")
		return
	level.set_physics_process(false)
	level.camera.position = level.player.position + Vector3(4.3, 2.9, -5.8)
	level.camera.look_at(level.player.position + Vector3(0, 1.1, -0.6))
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	check(not frame.is_empty() and frame.save_png(out.path_join(name)) == OK, "Save " + name)
	level.set_physics_process(true)

func test_all_casts() -> void:
	for id in Kits.KITS:
		var level := await open_trial(id)
		if level == null:
			check(false, "Missing roster profile " + id)
			continue
		check(level.hero_id == id and level.player.is_on_floor() and level.buttons.size() == Kits.KITS[id].actions.size(),
				id + " spawns grounded with the authored controls")
		for slot in range(level.buttons.size()):
			level.reset_trial()
			var action: Dictionary = Kits.KITS[id].actions[slot]
			var space := 0.0 if action.steps.any(func(step): return step.kind == "deploy") else -1.35
			level.player.position = Vector3(0, 0.08, space)
			await ticks(8)
			await press(level, slot)
			check(level.cooldowns[slot] > 0.0, id + " casts " + Kits.KITS[id].actions[slot].name)
		level.reset_trial()
		check(level.sentry_hp == 100.0 and level.player_hp == level.max_hp and level.fields.is_empty()
				and level.fixture == null and level.cooldowns.count(0.0) == level.buttons.size(),
				id + " Retry clears effects and restores the round")

func test_frontline() -> void:
	var tide := await open_trial("CHR_Tidebreaker")
	var start: Vector3 = tide.sentry.position
	await press(tide, 2)
	check(tide.sentry.position.z > start.z + 1.7 and tide.shield > 0.0 and tide.sentry_hp == 87.0,
			"Tidebreaker repositions the sentry and gains Tidal Carapace")
	await press(tide, 4, 44)
	check(not tide.fields.is_empty() and tide.sentry_hp < 87.0, "Maelstrom Bastion damages targets in the marked zone")
	await capture(tide, "Tidebreaker_Practice.png")

	var murk := await open_trial("CHR_Murkfin")
	murk.player.position = Vector3(0, 0.08, 0.0)
	var block = murk.box("DashTestCover", Vector3(0, 1.1, -1.65), Vector3(2.4, 2.2, 0.32), Color.WHITE)
	await ticks(8)
	await press(murk, 3, 30)
	check(murk.player.position.z > -1.1 and murk.sentry_hp == 100.0, "Terror Lunge stops on solid cover")
	block.queue_free()

	var nyx := await open_trial("CHR_Nyxara")
	await press(nyx, 1)
	nyx.volley = 2
	nyx.until_shot = 0.01
	await ticks(6)
	check(nyx.player_hp == nyx.max_hp and nyx.fixture_hp == 34.0, "Umbra Screen absorbs the shot before it reaches Nyxara")

func test_damage() -> void:
	var voltex := await open_trial("CHR_Voltex")
	await press(voltex, 0)
	check(voltex.sentry_hp == 81.0 and voltex.echo_hp.values().any(func(hp): return hp < 55.0),
			"Coil Bolt chains to a visible second target")

	var bomb := await open_trial("CHR_Bombuckle")
	await press(bomb, 0)
	check(bomb.sentry_hp == 100.0 and not bomb.fields.is_empty(), "Spark Lob starts with a visible warning")
	await ticks(36)
	check(bomb.sentry_hp < 100.0, "Spark Lob detonates after the warning")

	var hex := await open_trial("CHR_Hexmire")
	await press(hex, 1)
	hex.until_shot = 0.01
	await ticks(5)
	check(hex.sentry_hp == 73.0 and not hex.marks.has(hex.sentry), "Swamp Hex triggers once when the marked sentry fires")

func test_support() -> void:
	var time := await open_trial("CHR_Temporis")
	check(FileAccess.get_sha256(Catalog.model_path({"id": "CHR_Temporis", "mesh": "CHR_Temporis_Blockout_v01.glb"})) ==
			"a92b63d27d1e620852d13226347dbe4316976166fcb50ab4b0683653ac883b58",
			"Temporis uses the recovered blockout with its original checksum")
	time.until_shot = 0.01
	await ticks(5)
	check(time.allies[0].hp == 36.0, "Sentry wounds an actual practice ally")
	await press(time, 2)
	check(time.allies[0].hp == 56.0 and time.allies[0].wounds.is_empty(),
			"Phase Rewind restores eligible damage and consumes it")
	time.allies[1].hp = 12.0
	await press(time, 1)
	time.until_shot = 0.01
	await ticks(5)
	check(time.allies[1].hp > 0.0 and time.allies[1].anchor_left <= 0.0, "Time Anchor saves a lethal shot once")
	await ticks(120)
	check(time.sentry_hp < 100.0, "Surviving practice allies can win the fight for a support hero")
	await capture(time, "Temporis_Practice.png")

	var sym := await open_trial("CHR_Symbion")
	check(FileAccess.get_sha256(Catalog.model_path({"id": "CHR_Symbion", "mesh": "CHR_Symbion_Blockout_v01.glb"})) ==
			"75ea9e31980f0aaccd61d268b7bfbed79febe29190b9175adc5737d284dfc809",
			"Symbion uses the recovered blockout with its original checksum")
	await press(sym, 1)
	sym.until_shot = 0.01
	await ticks(5)
	check(sym.player_hp < sym.max_hp and sym.allies[0].hp > 36.0 and sym.link_budget < 30.0,
			"Shared Vitality transfers bounded sentry damage to Symbion")

	var cupcake := await open_trial("CHR_Cupcake")
	cupcake.until_shot = 9.0
	await press(cupcake, 0)
	await press(cupcake, 1)
	var delay: int = ceili(cupcake.cooldowns[0] * 60.0) + 3
	await ticks(delay)
	await press(cupcake, 0)
	await ticks(45)
	check(cupcake.last_event == "Pocket Oven baked Pinball Tart" and cupcake.haste_left > 0.0,
			"Cupcake bakes a deterministic treat from two actual practice ally actions")
	await press(cupcake, 4)
	await capture(cupcake, "Cupcake_Practice.png")

func run() -> void:
	check(Kits.KITS.size() == 27, "All 27 proposed practice kits are present")
	var out := OS.get_environment("AF_ROSTER_CAPTURE_DIR")
	if out.is_empty():
		await test_all_casts()
	await test_frontline()
	await test_damage()
	await test_support()
	if failures == 0:
		var scope := "27 kits and combat interactions" if out.is_empty() else "graphical combat interactions"
		print("ROSTER_PRACTICE_PASS: " + scope + ", including fields, cover, chain damage, ally rewind, shared damage and recipes")
	await Shutdown.finish(self, 0 if failures == 0 else 1)
