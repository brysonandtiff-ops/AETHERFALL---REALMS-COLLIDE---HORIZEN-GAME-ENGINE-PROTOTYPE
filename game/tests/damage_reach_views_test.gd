extends "res://tests/tank_reach_views_test.gd"

const SYPHRA_CASTS := [&"CrossSlash", &"Reach/Hijack", &"Glide", &"Reach/Beacon",
	&"Reach/Dominion", &"Reach/Tether"]

func world_action_clips(trial: Node3D, id: String) -> Array:
	return SYPHRA_CASTS if id == "CHR_Syphra" else super.world_action_clips(trial, id)

func world_walk_clip(id: String) -> StringName:
	return &"Stride" if id == "CHR_Syphra" else super.world_walk_clip(id)

func warm_up(trial: Node3D, id: String, slot: int) -> void:
	match id:
		"CHR_Lockjaw":
			trial.reset_trial()
			if slot in [0, 2]:
				trial.player.position.z = -2.25
			await ticks(8)
		"CHR_Syphra":
			trial.reset_trial()
			if slot in [0, 4]:
				trial.player.position.z = -1.82
			await ticks(8)
		_:
			await super.warm_up(trial, id, slot)

func check_live_effects(trial: Node3D, id: String) -> void:
	trial.reset_trial()
	trial.player.position.z = -2.2
	await ticks(6)
	trial.buttons[0].pressed.emit()
	await ticks(5)
	match id:
		"CHR_Lockjaw":
			check(trial.sentry_hp == 75.0, "Lockjaw’s Bite lands while aiming in the first-person camera")
			trial.buttons[2].pressed.emit()
			await ticks(5)
			check(trial.bleed_left > 0.0 and trial.sentry_hp < 63.0, "Rend applies damage and a real bleed")
		"CHR_Syphra":
			check(trial.enemy_shield == 8.0 and trial.reticle.hit_left > 0.0, "Twin Khopesh lands two cuts in first person")
			trial.buttons[1].pressed.emit()
			await ticks(5)
			check(trial.enemy_shield == 0.0 and trial.shield > 0.0 and trial.lock_left > 0.0,
					"Sonar steals the remaining shield and delays the sentry")
		"CHR_Emberlyn":
			check(trial.heat > 0.0 and trial.sentry_hp < 100.0, "Ember Arc builds heat by hitting the sentry")
			var before: float = trial.sentry_hp
			trial.buttons[2].pressed.emit()
			await ticks(5)
			check(before - trial.sentry_hp > 18.0, "Heatweave spends heat to strengthen the next strike")
		"CHR_Vandalisk":
			trial.reset_trial()
			trial.player.position.z = 0.0
			await ticks(6)
			trial.buttons[1].pressed.emit()
			await ticks(5)
			check(trial.fixture_kind == "reflector" and trial.fixture_hp > 0.0, "Vandalisk deploys a damageable reflector")

func run() -> void:
	capture_dir = OS.get_environment("AF_DAMAGE_CAPTURE_DIR")
	frame_dir = OS.get_environment("AF_DAMAGE_FRAME_DIR")
	if not (await configure_capture_shard("Damage")):
		return
	if not capture_dir.is_empty():
		root.content_scale_size = root.size
	change_scene_to_file("res://scenes/bootstrap/main.tscn")
	await scene_changed
	current_scene.get_node("%EnterRange").pressed.emit()
	await scene_changed
	var reach := current_scene as Node3D
	var practice: Node = reach.hero_practice
	check(reach.has_node("ValleyFill") and reach.has_node("ValleyAtmosphere"), "The Reach loads its twilight lighting")
	check(reach.get_node("ValleyAtmosphere").environment.fog_sky_affect == 0.0,
			"The distance fog leaves the moon and clouds readable")
	if capture_hero.is_empty() or capture_hero == "CHR_Lockjaw":
		await capture("Reach_Twilight_Hub")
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
	for entry in Catalog.GROUPS.Damage:
		if not selected_capture_hero(entry.id):
			continue
		var trial := await choose(practice, "Damage", entry.id)
		if trial == null or trial.viewmodel == null:
			check(false, entry.name + " launches with first-person support")
			await Shutdown.finish(self, 1)
			return
		trial._set_sentry_fire(false)
		check(trial.sentry.get_node_or_null("SentryArmor") != null and
				trial.sentry.get_child(0) is CollisionShape3D, "The Reach sentry keeps its collision under the plated shell")
		if entry.id == "CHR_Syphra":
			await capture("Reach_Twilight_Arena")
		await test_views(trial, entry.id)
		if entry.id in ["CHR_Lockjaw", "CHR_Syphra", "CHR_Emberlyn", "CHR_Vandalisk"]:
			trial._set_first_person(true)
			await check_live_effects(trial, entry.id)
		nav(trial, "Heroes").pressed.emit()
		await process_frame
	check(casts == (53 if capture_hero.is_empty() else capture_expected_casts), "Required Damage action slots executed")
	if not frame_dir.is_empty():
		check(frame == casts * 14, "Captured every live Damage cast")
	if failures == 0:
		if capture_hero.is_empty():
			print("DAMAGE_REACH_VIEWS_PASS: 12 heroes, 53 ability slots, both rigs, live hit and utility checks, %d rendered frames" % frame)
		else:
			print("DAMAGE_REACH_VIEWS_SHARD_PASS: hero=%s casts=%d rendered_frames=%d" % [capture_hero, casts, frame])
	await Shutdown.finish(self, 0 if failures == 0 else 1)
