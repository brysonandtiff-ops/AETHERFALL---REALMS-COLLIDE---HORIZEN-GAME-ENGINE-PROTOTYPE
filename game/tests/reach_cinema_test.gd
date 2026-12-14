extends "res://tests/reach_hero_playtest_test.gd"
## Gameplay and timing assertions. Graphical acceptance needs a real renderer.
const Display := preload("res://scripts/ui/reach_display.gd")
const Burst := preload("res://scripts/abilities/contact_burst.gd")
const Cast := preload("res://scripts/abilities/reach_cast.gd")

func last_cast(trial: Node) -> Cast:
	var casts := trial.get_children().filter(func(node): return node is Cast)
	return null if casts.is_empty() else casts.back()

func run() -> void:
	Display.reduced = false
	change_scene_to_file("res://scenes/levels/realms/unbound_reach/unbound_reach.tscn")
	await scene_changed
	await ticks(6)
	var practice = current_scene.hero_practice
	practice.open_picker()
	await process_frame
	var trial = await choose(practice,"Tank","CHR_KRAIT")
	trial._set_sentry_fire(false)
	trial._set_first_person(true)
	await ticks(4)
	check(trial.reticle.aimed and trial.reticle.gap_tenths > 0,"Visible sentry beyond the melee limit")
	trial._use_action(0)
	check(trial.contacts.is_empty() and last_cast(trial) == null,"Rejected action has no hit or release feedback")
	trial._use_action(1)
	check(last_cast(trial).flavor == "Rush","Vault leaves a dash trail")
	await ticks(20)
	trial._use_action(1)
	await ticks(20)
	check(trial.reticle.aimed and trial.reticle.gap_tenths == 0,"The range cue clears on approach")
	var start: Vector3 = trial.sentry.position
	trial._use_action(0)
	await ticks(4)
	var hit = trial.contacts[trial.sentry]
	check(last_cast(trial).flavor == "Sweep" and trial.sentry_hp < 100. and hit.visible,"Close strike hits")
	check(hit.armor.position != Vector3.ZERO and trial.sentry.position == start,"Only the plating moves")
	trial.set_picker_paused(true)
	var time: float = hit.elapsed
	await ticks(6)
	check(hit.elapsed == time,"Picker freezes impact feedback")
	trial.set_picker_paused(false)
	await ticks(22)
	check(not hit.visible and hit.armor.position == Vector3.ZERO,"Sentry returns to rest")
	trial._damage(trial.sentry,1.)
	check(trial.contacts[trial.sentry] == hit and hit.visible,"Reuse the same batch")
	trial.reset_trial()
	check(not hit.visible and hit.armor.position == Vector3.ZERO,"Retry cancels reaction")

	practice.open_picker()
	await process_frame
	trial = await choose(practice,"Support","CHR_Symbion")
	trial._use_action(0)
	var ally = trial.contacts.keys()[0]
	check(trial.contacts[ally].kind == Burst.Kind.HEAL and last_cast(trial).flavor == "Restore","An actual heal reaches the ally")
	trial._use_action(1)
	check(last_cast(trial).flavor == "Ward","Protection uses a ward")
	trial._use_action(2)
	await ticks(9)
	var ink: ShaderMaterial = trial.fields[0].ink
	var life: float = ink.get_shader_parameter("remaining")
	check(life > .8 and life < 1.,"Field time comes from the active effect")
	trial.set_picker_paused(true)
	await ticks(5)
	check(ink.get_shader_parameter("remaining")==life,"Zone indicator pauses with the kit")
	trial.set_picker_paused(false)
	await ticks(230)
	check(trial.fields.is_empty(),"Field expires")

	practice.open_picker()
	await process_frame
	trial = await choose(practice,"Damage","CHR_Syphra")
	trial._set_first_person(true)
	trial._use_action(1)
	check(last_cast(trial).flavor == "Pulse" and trial.contacts[trial.sentry].kind == Burst.Kind.SHIELD,
			"Sonar strips the shield without a health hit")
	trial._use_action(4)
	check(last_cast(trial).flavor == "Nova","Dominion ultimate")
	var pose: Transform3D = trial.hero.transform
	var body: Transform3D = trial.player.transform
	trial._finish(true)
	var lens: Transform3D = trial.camera.transform
	var duration: float = trial.elapsed
	await ticks(35)
	check(trial.hero.visible and not trial.viewmodel.visible and trial.first_person,"Result shows the world rig and remembers first person")
	check(not lens.is_equal_approx(trial.camera.transform) and trial.elapsed == duration and trial.player.transform == body,
			"Only the result camera advances")
	trial.result.retry.pressed.emit()
	await ticks(3)
	check(not trial.stage and trial.camera.h_offset==0. and trial.camera.fov==trial.FIRST_PERSON_FOV and
			trial.hero.transform.is_equal_approx(pose) and not trial.hero.visible and trial.viewmodel.visible,"Retry restores lens and actor")
	Display.reduced = true
	trial._use_action(0)
	trial._damage(trial.sentry,10.)
	await ticks(3)
	check(last_cast(trial)==null and not trial.contacts[trial.sentry].visible,"Reduced motion omits transient bursts")
	trial._finish(false)
	lens = trial.camera.transform
	await ticks(20)
	check(lens.is_equal_approx(trial.camera.transform),"Reduced motion keeps the defeat camera still")
	trial.result.retry.get_parent().get_child(2).pressed.emit()
	await ticks(6)
	check(current_scene.arena_stone.get_shader_parameter("actors").x < -100. and practice.trial == null,"Hub clears both contact shadows")
	await all_results(practice)
	if failures == 0:
		print("REACH_CINEMA_PASS: six releases, range, contacts, field clock, outcomes, pause and restoration")
	quit(int(failures>0))

func all_results(practice: Node) -> void:
	Display.reduced = false
	var reviewed := 0
	for role in Catalog.GROUPS:
		for entry in Catalog.GROUPS[role]:
			practice.start_trial(entry,role)
			await ticks(5)
			var trial = practice.trial
			var tag: String = entry.id
			var first: bool = trial.viewmodel != null
			trial._set_first_person(first)
			trial._finish(false)
			await ticks(3)
			check(trial.stage and trial.stage.bounds.has_volume() and trial.hero.is_visible_in_tree(),tag+" stages the imported model")
			check(trial.camera.position.length() < 8.1 and trial.camera.transform.is_finite(),tag+" frames inside radial cover")
			trial.reset_trial()
			await ticks(2)
			check(trial.sentry.visible and trial.hero.visible != first and trial.camera.h_offset == 0.,
					tag+" resets the staged camera and sentry")
			reviewed += 1
	check(reviewed == 32,"32 roster slots covered")
