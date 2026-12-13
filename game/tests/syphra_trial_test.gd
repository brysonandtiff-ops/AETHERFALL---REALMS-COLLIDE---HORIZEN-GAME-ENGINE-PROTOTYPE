extends SceneTree

const Shutdown := preload("res://tests/capture_audio_shutdown.gd")

const HOME := "res://scenes/bootstrap/main.tscn"
const REACH := "res://scenes/levels/realms/unbound_reach/unbound_reach.tscn"
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)

func ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func key(code: Key) -> void:
	var press := InputEventKey.new()
	press.keycode = code
	press.physical_keycode = code
	press.pressed = true
	root.push_input(press)
	press.pressed = false
	root.push_input(press)

func tether() -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.position = Vector2(350, 200)
	press.pressed = true
	root.push_input(press)

func capture(name: String) -> void:
	var target := OS.get_environment("AF_SYPHRA_CAPTURE_DIR")
	if target.is_empty():
		return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(target.path_join(name + ".png")) == OK, "Capture " + name)

func open_from_partner(capture_profile := true) -> Node:
	change_scene_to_file(HOME)
	await scene_changed
	var home := current_scene
	home.get_node("%HeroRoster").pressed.emit()
	await process_frame
	var roster: Control = home.roster
	var partner := roster.get_node("%Partner") as Button
	check(partner.visible and partner.text == "Partner · Syphra", "K.R.A.I.T.O.R.’s profile links to Syphra")
	partner.pressed.emit()
	check(roster.current_role == "Damage" and roster.selected.id == "CHR_Syphra" and
			partner.visible and "K.R.A.I.T.O.R" in partner.text, "Syphra is a Damage hero who links back to her partner")
	partner.pressed.emit()
	check(roster.current_role == "Tank" and roster.selected.id == "CHR_KRAIT", "The link returns to K.R.A.I.T.O.R.’s Tank profile")
	partner.pressed.emit()
	await process_frame
	if capture_profile:
		await capture("Syphra_Profile")
	check(roster.play.visible and "Play trial" in roster.play.text and roster.model_pivot.get_child_count() == 1,
			"Syphra’s V4 model is visible in the gallery and has a playable trial")
	check(String(roster.selected.mesh) == "Syphra_V4.glb", "The gallery selects the V4 export")
	roster.play.pressed.emit()
	await scene_changed
	await ticks(9)
	if current_scene.scene_file_path != REACH:
		check(false, "Syphra opens in The Unbound Reach")
		return null
	return current_scene.hero_practice.trial

func test_model(trial: Node) -> void:
	check(trial.hero_scene.resource_path.ends_with("/Syphra_V4.glb"), "The trial loads the V4 export")
	var rig := trial.hero.find_child("Skeleton3D", true, false) as Skeleton3D
	check(rig != null and rig.get_bone_count() == 20, "The runtime character has the exported twenty-joint skeleton")
	check(trial.motion != null and trial.motion.current_animation == &"Idle", "The runtime model plays its idle clip")
	if rig == null or trial.motion == null:
		return
	for clip in [&"Idle", &"Stride", &"Glide", &"Perch", &"CrossSlash"]:
		check(trial.motion.has_animation(clip), "Imported clip " + clip)
	var membrane_texture: Texture2D
	var membrane_normal: Texture2D
	for instance in trial.hero_meshes:
		for surface in range(instance.mesh.get_surface_count()):
			var coat := instance.get_active_material(surface) as StandardMaterial3D
			if coat and coat.resource_name == "Eclipse silk":
				membrane_texture = coat.albedo_texture
				if coat.normal_enabled:
					membrane_normal = coat.normal_texture
	check(membrane_texture != null and membrane_texture.get_size() == Vector2(512, 512),
			"The patterned wing pigment is embedded and loads from the runtime GLB")
	check(membrane_normal != null and membrane_normal.get_size() == Vector2(512, 512),
			"The relief normal map loads alongside the pigment")
	var wing := rig.find_bone("WingTip.L")
	var other_wing := rig.find_bone("WingTip.R")
	var folded := rig.get_bone_global_pose(wing).origin.distance_to(rig.get_bone_global_pose(other_wing).origin)
	var first := rig.get_bone_pose_rotation(wing)
	trial.motion.play(&"Glide")
	trial.motion.advance(0.25)
	var spread := rig.get_bone_global_pose(wing).origin.distance_to(rig.get_bone_global_pose(other_wing).origin)
	check(first.angle_to(rig.get_bone_pose_rotation(wing)) > 0.06, "The live wing-tip joint moves in Glide")
	check(spread > folded + 0.10, "Glide spreads the wings wider than the folded idle pose")
	trial.reset_trial()
	trial.touch_move = Vector2(0, -0.75)
	await ticks(8)
	check(trial.motion.current_animation == &"Stride", "Moving triggers the stride animation")
	trial.reset_trial()

func test_sonar(trial: Node) -> void:
	var start: Vector3 = trial.player.position
	trial.touch_move = Vector2(0.0, -0.7)
	key(KEY_Q)
	await ticks(4)
	trial.touch_move = Vector2.ZERO
	check(trial.lock_left > 3.0 and trial.enemy_shield == 0.0 and trial.shield == 28.0,
			"Hijack silences the sentry and transfers its exact shield amount")
	check(trial.player.position.z < start.z - 0.07, "Sonar casts while moving")
	check(trial.rig_left > 0.0 and trial.supply_label.text == "RIGGED HEALTH NODE", "Sonar primes the visible health node")
	trial.until_shot = 0.01
	await ticks(5)
	check(trial.player_hp == trial.max_hp and trial.shield == 28.0, "A silenced sentry can't shoot")
	trial.player_hp = trial.max_hp - 32.0
	trial.player.position = trial.supply_node.position
	await ticks(6)
	check(trial.player_hp == trial.max_hp - 6.0 and not trial.supply_node.visible and trial.rig_left == 0.0,
			"Rigged node provides one stronger heal")
	trial.reset_trial()
	trial.sentry_hp = 49.0
	var screen := trial.box("SonarTestCover", Vector3(0, 1.2, -0.3), Vector3(2.0, 2.4, 0.4), Color.BLACK) as StaticBody3D
	await ticks(6)
	var marker: Label3D = trial.marked_targets[trial.sentry]
	check(marker.visible and marker.no_depth_test and trial._aimed_enemy(9.5) != trial.sentry,
			"Blood Sonar marks a below-half-health sentry through solid cover")
	trial.sentry_hp = 50.0
	await ticks(3)
	check(not marker.visible, "Blood Sonar clears at half health")
	var prior: Vector3 = trial.sentry.position
	tether()
	await ticks(4)
	check(trial.sentry.position == prior and trial.cooldowns[trial.Action.TETHER] == 0.0,
			"Rip-Tether respects occluding cover")
	screen.queue_free()
	await ticks(4)

func test_mobility(trial: Node) -> void:
	await test_perch(trial)
	await test_beacon_return(trial)
	await test_beacon_expiry(trial)

func test_perch(trial: Node) -> void:
	trial.reset_trial()
	await ticks(5)
	var start: Vector3 = trial.player.position
	trial.buttons[trial.Action.GLIDE].pressed.emit()
	await ticks(16)
	check(trial.cloak_left > 0.0 and trial.player.position.z < start.z - 1.9 and trial.player.position.y > start.y + 0.2,
			"Wing-Cloak glides forward above the floor")
	check(trial.motion.current_animation == &"Glide" and trial.hero_meshes[0].material_override == trial.cloak_material,
			"Wing-Cloak spreads the rigged wings and activates the visible cloak material")
	trial.until_shot = 0.01
	await ticks(3)
	check(trial.player_hp == trial.max_hp and "lost Syphra" in trial.last_event, "Cloak breaks sentry tracking")
	trial.reset_trial()
	trial.player.position = Vector3(-4.25, 0.10, 0.6)
	await ticks(8)
	key(KEY_E)
	await ticks(6)
	check(trial.perch_left > 0.0 and trial.player.position.y > 0.8, "Glide connects to the solid ceiling perch")
	check(trial.motion.current_animation == &"Perch", "A real ceiling perch plays the perch clip")
	var perch_y: float = trial.player.position.y
	await ticks(20)
	check(is_equal_approx(trial.player.position.y, perch_y), "Ceiling perch holds Syphra in place")
	var rig := trial.hero.find_child("Skeleton3D", true, false) as Skeleton3D
	var head := rig.find_bone("Head")
	var foot := rig.find_bone("Foot.L")
	var ledge_bottom: float = trial.perch_ledge.global_position.y - .15
	var ankle_height := rig.to_global(rig.get_bone_global_pose(foot).origin).y
	var head_height := rig.to_global(rig.get_bone_global_pose(head).origin).y
	check(ankle_height > head_height + 1.2 and ledge_bottom - ankle_height > 0.0 and
			ledge_bottom - ankle_height < 0.28, "The inverted perch hangs with the boots just under the ledge")
	await capture("Syphra_Perch")
	await ticks(124)
	check(trial.player.is_on_floor() and trial.cloak_left == 0.0, "Perch expires and drops back to the deck")
	check(rig.get_bone_global_pose(head).origin.y > rig.get_bone_global_pose(foot).origin.y + 1.2,
			"After landing the animation restores the upright skeleton")

func test_beacon_return(trial: Node) -> void:
	trial.reset_trial()
	await ticks(6)
	var start: Vector3 = trial.player.position
	key(KEY_SHIFT)
	await ticks(17)
	var point: Vector3 = trial.beacon_marker.position
	check(trial.beacon_marker.visible and trial.beacon_phase == trial.Beacon.PLANTED, "Shift throws the Scarab-Bat Beacon")
	var blocker := trial.box("BeaconTestCover", point + Vector3.UP * 0.85, Vector3(1.2, 1.7, 1.1), Color.BLACK) as StaticBody3D
	await ticks(5)
	key(KEY_SHIFT)
	await ticks(4)
	check(trial.beacon_phase == trial.Beacon.PLANTED and trial.player.position.distance_to(start) < 0.1,
			"An occupied landing prevents the blink")
	blocker.queue_free()
	await ticks(4)
	key(KEY_SHIFT)
	await ticks(17)
	check(trial.player.position.distance_to(point) < 0.12 and trial.beacon_phase == trial.Beacon.REWIND and trial.beacon_left < 3.0,
			"Second cast blinks and starts the three-second return window")
	key(KEY_F)
	await ticks(4)
	check(trial.player.position.distance_to(start) < 0.12 and not trial.beacon_marker.visible and
			trial.cooldowns[trial.Action.BEACON] > 5.0, "Rewind returns to the departure point and consumes the beacon")

func test_beacon_expiry(trial: Node) -> void:
	trial.reset_trial()
	await ticks(6)
	key(KEY_SHIFT)
	await ticks(17)
	key(KEY_SHIFT)
	await ticks(189)
	check(trial.beacon_phase == trial.Beacon.STOWED and not trial.beacon_marker.visible and
			trial.cooldowns[trial.Action.BEACON] > 5.0, "An unused rewind expires and puts the beacon on cooldown")

func test_combat(trial: Node) -> void:
	trial.reset_trial()
	await ticks(6)
	var old_position: Vector3 = trial.sentry.position
	tether()
	await ticks(4)
	check(trial.sentry.position.z > old_position.z + 1.5 and trial.enemy_shield == 10.0,
			"Right click pulls the sentry and hits its shield")

	trial.reset_trial()
	trial.player.position = Vector3(0, 0.10, -1.8)
	await ticks(8)
	key(KEY_R)
	await ticks(4)
	check(trial.enemy_shield == 8.0 and trial.sentry_hp == 100.0, "Twin Khopesh applies both ten-point cuts")
	check(trial.motion.current_animation == &"CrossSlash", "A saber cast animates both rigged blades")
	trial.reset_trial()
	trial.player.position = Vector3(0, 0.10, 2.0)
	await ticks(6)
	key(KEY_Q)
	await ticks(4)
	key(KEY_E)
	await ticks(28)
	key(KEY_R)
	await ticks(5)
	check(trial.cloak_left == 0.0 and trial.sentry_hp == 72.0, "A cloaked cross-slash deals bonus damage and breaks cloak")
	trial.reset_trial()
	trial.player.position = Vector3(0, 0.10, -1.8)
	await ticks(8)
	trial.cooldowns[trial.Action.GLIDE] = 4.0
	key(KEY_G)
	await ticks(4)
	check(trial.enemy_shield == 0.0 and trial.dome.visible and trial.cooldowns[trial.Action.GLIDE] == 0.0,
			"Dominion shatters the sentry shield and refreshes Glide")
	trial.until_shot = 0.01
	await ticks(4)
	check(trial.player_hp == trial.max_hp and "silenced" in trial.last_event, "The dome stops the sentry from firing")
	await capture("Syphra_Dominion")
	trial.cooldowns[trial.Action.GLIDE] = 3.0
	key(KEY_R)
	await ticks(5)
	check(trial.sentry_hp == 80.0 and trial.cooldowns[trial.Action.GLIDE] == 0.0, "First saber hit on a target in the dome refreshes Glide")
	await ticks(40)
	trial.cooldowns[trial.Action.GLIDE] = 3.0
	key(KEY_R)
	await ticks(5)
	check(trial.sentry_hp == 60.0 and trial.cooldowns[trial.Action.GLIDE] > 2.0, "The same target cannot reset Glide twice")
	trial.reset_trial()
	check(trial.enemy_shield == 28.0 and trial.sentry_hp == 100.0 and trial.supply_node.visible and
			not trial.beacon_marker.visible and not trial.dome.visible and trial.cooldowns.count(0.0) == 6,
			"Retry restores the whole encounter and every action")

func run() -> void:
	var phase := OS.get_environment("AF_SECONDARY_CAPTURE_PHASE")
	if phase not in ["", "model_sonar", "perch", "beacon_return", "beacon_expiry", "combat"]:
		check(false, "Unknown Syphra capture phase: " + phase)
		await Shutdown.finish(self, 1)
		return
	var trial := await open_from_partner(phase in ["", "model_sonar"])
	if trial == null:
		await Shutdown.finish(self, 1)
		return
	check(trial.character_name == "Syphra" and trial.hero_scene != null and trial.player.is_on_floor() and
			trial.buttons.size() == 6, "Syphra starts grounded with all six actions")
	if phase in ["", "model_sonar"]:
		await test_model(trial)
		await test_sonar(trial)
	if phase.is_empty():
		await test_mobility(trial)
	elif phase == "perch":
		await test_perch(trial)
	elif phase == "beacon_return":
		await test_beacon_return(trial)
	elif phase == "beacon_expiry":
		await test_beacon_expiry(trial)
	if phase in ["", "combat"]:
		await test_combat(trial)
	if failures == 0:
		if phase.is_empty():
			print("SYPHRA_TRIAL_PASS: V4 wing relief, five clips, inverted ceiling perch and landing, partner profiles and all abilities")
		else:
			print("SYPHRA_TRIAL_PHASE_PASS: phase=" + phase)
	await Shutdown.finish(self, 0 if failures == 0 else 1)
