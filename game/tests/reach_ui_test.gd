extends "res://tests/reach_hero_playtest_test.gd"
## A graphical run also checks the actual resized window and saves review frames
## when AF_REACH_HERO_CAPTURE_DIR points to a directory.
const Factory := preload("res://scripts/characters/hero_trial_factory.gd")
const Runes := preload("res://scripts/ui/runes.gd")
const HOME := "res://scenes/bootstrap/main.tscn"
const VIEWS := [Vector2i(1280,720),Vector2i(390,844),Vector2i(844,390),Vector2i(900,820)]
var native := DisplayServer.get_name() != "headless"

func resize_to(view: Vector2i) -> void:
	if native:
		root.size = view
	for i in 4:
		await process_frame

func visible_buttons(items: Array, context: String) -> void:
	var targets: Array[Rect2] = []
	for button in items:
		if not button.is_visible_in_tree():
			continue
		var area: Rect2 = button.get_global_rect()
		var label := "%s / %s %s" % [context,button.name,area]
		check(area.size.y >= 44 and area.size.x >= 44, "Minimum target " + label)
		check(root.get_visible_rect().encloses(area), "Inside view " + label)
		for other in targets:
			check(not area.intersects(other), "Separate targets " + label)
		targets.append(area)

func gallery() -> void:
	change_scene_to_file(HOME)
	await scene_changed
	var menu = current_scene
	for view in VIEWS:
		if not native and view != VIEWS[0]:
			continue
		menu._show_page("Home")
		await resize_to(view)
		visible_buttons(menu.navigation.values()+[menu.enter_button],"Home")
		await capture("Home-"+str(view.x))
		menu._show_page("Heroes")
		var roster = menu.roster
		roster._show_group("Tank",0)
		roster._pick_card(0)
		await ticks(3)
		roster.get_node("%Partner").pressed.emit()
		await ticks(3)
		check(roster.selected.id == "CHR_Syphra" and roster.role_tabs.Damage.button_pressed and
			not roster.role_tabs.Tank.button_pressed,"Partner updates the selected role")
		visible_buttons(roster.role_tabs.values()+[roster.play,roster.get_node("%Partner"),roster.list_button],"Gallery")
		await capture("Syphra-"+str(view.x))
		roster.focus_list()
	await resize_to(VIEWS[0])
	menu._show_page("Home")
	menu.enter_button.pressed.emit()
	await scene_changed
	await ticks(4)

func escort(reach: Node) -> void:
	OS.set_environment("AF_FORCE_TOUCH_UI","1")
	reach.touch_buttons.HINTS.pressed.emit()
	for view in VIEWS:
		if not native and view != VIEWS[0]:
			continue
		await resize_to(view)
		await ticks(3)
		check(reach.control_hint.is_visible_in_tree() and "USE" in reach.control_hint.text,"Touch hints are accessible")
		visible_buttons(reach.touch_buttons.values()+[reach.normal_hud.get_node("HeroTrials")],"Touch hub")
		check(reach.action_hint.get_visible_line_count() >= 1,"Visible context prompt")
		await capture("Hints-"+str(view.x))
	reach.touch_buttons.HINTS.pressed.emit()
	reach.activate_pedestal(1)
	reach.touch_buttons.FIRE.button_down.emit()
	reach.courier_hp = 0
	await ticks(22)
	check(reach.result and not reach.is_physics_processing() and reach.touch_actions.is_empty(),"Defeat suspends escort input")
	check(reach.result.find_child("Outcome",true,false).text == "DEFEAT","Escort loss")
	await capture("Defeat")
	var shots: int = reach.shots
	press_key(KEY_F2)
	await ticks(2)
	check(reach.hero_practice.picker == null and shots == reach.shots,"No gameplay input behind result")
	press_pad(JOY_BUTTON_A)
	await ticks(3)
	check(not reach.result and reach.courier_hp == 100 and reach.is_physics_processing(),"A activates focused Retry")
	if reach.result:
		reach.result.retry.pressed.emit()
	reach.escort_progress = 1.0
	await ticks(4)
	check(reach.result.find_child("Outcome",true,false).text == "VICTORY","Escort victory")
	reach.result.retry.get_parent().get_child(1).pressed.emit()
	await ticks(4)
	check(reach.current_drill == "HUB" and not reach.result,"Hub after escort")
	OS.unset_environment("AF_FORCE_TOUCH_UI")
	await resize_to(VIEWS[0])
	press_pad(JOY_BUTTON_START)
	await ticks(4)
	check(reach.settings_panel.is_visible_in_tree(),"Controller settings open")
	press_pad(JOY_BUTTON_B)
	await ticks(4)
	check(not reach.settings_panel.visible and reach.hud.text.count("\n") == 1,"No stale controller text")

func trial_results(reach: Node) -> void:
	var practice = reach.hero_practice
	practice.open_picker()
	await process_frame
	var trial = await choose(practice,"Damage","CHR_Syphra")
	trial._set_sentry_fire(false)
	trial._set_first_person(true)
	for view in VIEWS:
		if not native and view != VIEWS[0]:
			continue
		await resize_to(view)
		var tag := "Trial "+str(view.x)
		visible_buttons(trial.buttons+trial.navigation.find_children("*","BaseButton",true,false),tag)
		check(not trial.hud.vitals.intersects(trial.action_grid.get_global_rect()),"Clear health " + tag)
		check(not trial.hud.objective.intersects(trial.navigation.get_global_rect()),"Clear objective " + tag)
		check(not trial.action_grid.get_global_rect().has_point(root.get_visible_rect().get_center()),"Clear aim " + tag)
		var old_scale := root.content_scale_size
		trial._set_first_person(false)
		trial._set_first_person(true)
		check(root.content_scale_size == old_scale,"No scale leak " + tag)
		await capture("Trial-"+str(view.x))
	trial.buttons[trial.Action.DOMINION].pressed.emit()
	await ticks(5)
	var ult = trial.buttons[trial.Action.DOMINION]
	check(ult.ultimate and ult.remaining > 0 and ult.disabled,"Dominion shows live cooldown")
	await capture("Dominion")
	trial.sentry_hp = 0
	trial.touch_index = 11
	trial.look_finger = 12
	trial.touch_move = Vector2.UP
	trial.trigger_down = true
	await ticks(22)
	check(trial.result and trial.result.retry.has_focus() and not trial.hud.visible,"Victory focuses Retry")
	check(trial.touch_index == -1 and trial.look_finger == -1 and not trial.trigger_down and trial.touch_move.is_zero_approx(),"Gestures cleared")
	press_key(KEY_C)
	press_key(KEY_V)
	check(trial.pending.is_empty() and trial.first_person and not trial.owns_pointer,"Result blocks casts and camera toggles")
	await capture("Victory")
	press_key(KEY_ENTER)
	await ticks(3)
	check(not trial.result and trial.hud.visible and not ult.disabled and trial.reticle.visible,"Keyboard retry restores HUD")
	trial._finish(false)
	await ticks(3)
	press_pad(JOY_BUTTON_DPAD_RIGHT)
	await ticks(2)
	check(trial.result.retry.get_parent().get_child(1).has_focus(),"D-pad focuses Change Hero")
	press_pad(JOY_BUTTON_A)
	await ticks(3)
	check(practice.picker != null,"A opens Change Hero")
	if practice.picker == null:
		return
	practice._cancel()
	await ticks(4)
	check(trial.result.retry.has_focus(),"Cancel restores result focus")
	press_pad(JOY_BUTTON_Y)
	await ticks(2)
	check(not trial.result and trial.player_hp == trial.max_hp,"Controller retry")
	nav(trial,"Hub").pressed.emit()
	await ticks(4)
	check(practice.trial == null and reach.normal_hud.visible,"Trial exits cleanly")

func roster_huds() -> void:
	var loadouts := 0
	var ultimates := 0
	var slots := 0
	for role in Catalog.GROUPS:
		for entry in Catalog.GROUPS[role]:
			var variants := [entry]
			if entry.id == "CHR_Vellaris_Bloodshield":
				var tank: Dictionary = entry.duplicate()
				tank.erase("viewmodel")
				tank.merge({"mesh":"Reach_World.glb","reach_rig":true,"bloodshield_loadout":true},true)
				variants.append(tank)
			for variant in variants:
				var trial = Factory.create(variant,"Tank" if variant.get("bloodshield_loadout",false) else role)
				trial.use_reach_arena(func(): pass,func(): pass,false)
				root.add_child(trial)
				await ticks(2)
				loadouts += 1
				check(trial.hud.hero_id == entry.id and trial.hud.portrait != null,entry.id+" has a matching portrait or role")
				for button in trial.buttons:
					slots += 1
					check(button.glyph != null and button.caption != "",entry.id+" labeled action icon")
					if button.ultimate:
						ultimates += 1
						check(Runes.ULTIMATES[entry.id] == button.caption,"Only actual ultimates get gold rings")
				if entry.id == "CHR_KRAIT":
					trial._protect(18.0,2.0,false,0.0)
					trial._update_hud()
					check("Shield 18" in trial.hud.protection and "×2" in trial.hud.resource,"Shield and Vault charges")
				if entry.id == "CHR_Dreadhull":
					trial.armor = 12.0
					trial.charge = 17.0
					trial._update_hud()
					check("Armor 12" in trial.hud.protection and "17/40" in trial.hud.resource,"Armor and charge stay separate")
				trial.queue_free()
				await process_frame
	check(loadouts == 33 and ultimates == 5,"All loadouts and five ultimates")
	print("HUD coverage: ",loadouts," loadouts, ",slots," action slots, ",ultimates," ultimates")

func run() -> void:
	if not native:
		await roster_huds()
	await gallery()
	await escort(current_scene)
	await trial_results(current_scene)
	if failures == 0:
		print("REACH_UI_PASS: partner, hints, settings, cooldowns, outcomes and input recovery. Native resize checks: ",native)
	quit(0 if failures == 0 else 1)
