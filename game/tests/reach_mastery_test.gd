extends "res://tests/reach_ui_test.gd"
## These checks use a disposable record and real trial actions. Never load the player profile.
const Journal := preload("res://scripts/characters/trial_journal.gd")
const HERO := "CHR_Syphra"
const ALT := "CHR_Vellaris_Bloodshield"

func verify_records() -> void:
	var path := "user://test-mastery-%d.json" % OS.get_process_id()
	var sample := Journal.new()
	sample.open_profile(path)
	check(sample.actions.size()==33 and sample.total_seals()==0,"33 distinct kits start fresh")
	check(not sample.learn(HERO,"UNKNOWN"),"No unregistered token")
	check(sample.learn(HERO,"SONAR") and not sample.learn(HERO,"SONAR"),"First success only")
	check(not sample.win(HERO,0) and sample.summary(HERO).count==1,"Free practice awards just the win")
	check(sample.win(HERO,4200) and not sample.win(HERO,5700),"Keep faster timed run")
	check(sample.win(HERO,3170),"Personal best improves")
	sample.win(Journal.BLOODSHIELD,8000)
	sample = Journal.new()
	sample.open_profile(path)
	check(sample.summary(HERO).best==3170 and sample.summary(HERO).known==1,"Reload time and action")
	check(sample.summary(ALT).count==0 and sample.summary(Journal.BLOODSHIELD).count==2,"Separate Vellaris kits")
	check(Journal.clock(63490)=="1:03.49","Minute rollover")
	check(sample.next_trial(ALT).entry.get("bloodshield_loadout",false),"Cycle includes both Vellaris kits")
	var slots := 0
	for key in sample.actions:
		for token in sample.actions[key]:
			sample.learn(key,token)
			slots += 1
		sample.win(key,2000)
	check(sample.next_trial(HERO).is_empty(),"Stop after completing every loadout")
	check(sample.total_seals()==99 and slots==149,"The complete collection")
	for broken in ['{"version":2,"records":{}}','{"version":1,"records":{"x":{}}}',"damaged"]:
		var output := FileAccess.open(path,FileAccess.WRITE)
		output.store_string(broken)
		output.close()
		sample.open_profile(path)
		sample.learn(HERO,"SONAR")
		check(sample.unsaved and sample.summary(HERO).known==1 and FileAccess.get_file_as_string(path)==broken,
				"Unreadable or newer data survives a session")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func test_all_labels() -> void:
	var keys := {}
	for role in Catalog.GROUPS:
		for hero in Catalog.GROUPS[role]:
			var choices := [hero]
			if hero.id==ALT:
				var tank: Dictionary = hero.duplicate()
				tank.erase("viewmodel")
				tank.merge({"mesh":"Reach_World.glb","reach_rig":true,"bloodshield_loadout":true},true)
				choices.append(tank)
			for entry in choices:
				var trial = Factory.create(entry,"Tank" if entry.get("bloodshield_loadout",false) else role)
				trial.use_reach_arena(func(): pass,func(): pass,false)
				root.add_child(trial)
				await ticks(2)
				var key: String = trial.mastery_key
				check(not keys.has(key) and trial.journal.actions.get(key,[])==trial.action_labels,
						"Registered action tokens for "+key)
				keys[key] = true
				trial.queue_free()
				await process_frame
	check(keys.size()==33,"Distinct loadout keys")

func snapshot(label: String) -> void:
	if not native:
		return
	for i in 4:
		await process_frame
	RenderingServer.force_draw(true)
	await process_frame
	RenderingServer.force_draw(true)
	check(root.get_texture().get_image().save_png(capture_dir.path_join(label+".png"))==OK,label)
	print("Captured ",label)

func play() -> void:
	change_scene_to_file(HOME)
	await scene_changed
	if native:
		# Let textures queued during menu creation reach the renderer before unloading.
		await ticks(3)
		RenderingServer.force_draw(true)
	var menu = current_scene
	menu._show_page("Heroes")
	menu.roster.get_node("%Partner").pressed.emit()
	await ticks(15)
	check(menu.roster.progress.info.count==0,"Gallery starts without invented progress")
	if native:
		RenderingServer.force_draw(true)
	menu.roster.play.pressed.emit()
	await scene_changed
	await ticks(10)
	var practice = current_scene.hero_practice
	var trial = practice.trial
	trial._set_first_person(false)
	check(trial.journal.save_path.is_empty(),"The scripted playtest runs in memory")
	trial.player.rotation.y = PI
	trial.buttons[trial.Action.TETHER].pressed.emit()
	await ticks(3)
	check(trial.cast_count==0 and trial.mastery.known==0,"Rejected casts grant nothing")
	trial.reset_trial()
	trial.buttons[trial.Action.SONAR].pressed.emit()
	await ticks(5)
	trial._queue_action(trial.Action.SONAR)
	await ticks(2)
	check(trial.mastery.known==1 and trial.cast_count==1,"Cooldown blocked a second Sonar")
	practice.open_picker()
	await ticks(4)
	var paused_at: float = trial.elapsed
	await ticks(15)
	check(trial.elapsed==paused_at,"Picker pauses the trial clock")
	practice.picker.dismissed.emit()
	await ticks(5)
	check(trial.elapsed>paused_at,"Resume advances the clock")
	trial._set_sentry_fire(false)
	trial._set_sentry_fire(true)
	check(not trial.timed_run,"Changing fire cannot turn a free run into a record")
	trial._finish(false)
	check(trial.mastery.count==0 and trial.mastery.known==1,"Defeat retains the action only")
	trial.result.retry.pressed.emit()
	await ticks(6)
	check(trial.timed_run and trial.cast_count==0 and trial.buttons[1].practised,"Fresh attempt, saved action")
	for action in [trial.Action.SONAR,trial.Action.TETHER,trial.Action.BEACON]:
		trial.buttons[action].pressed.emit()
		await ticks(5)
	await snapshot("Progress")
	trial.buttons[trial.Action.GLIDE].pressed.emit()
	await ticks(25)
	trial.buttons[trial.Action.DOMINION].pressed.emit()
	await ticks(7)
	await snapshot("Dominion")
	for i in 7:
		if trial.finished:
			break
		trial.buttons[trial.Action.KHOPESH].pressed.emit()
		await ticks(42)
	check(trial.finished and trial.sentry_hp<=0 and trial.mastery.count==3,"Earn all seals through live casts")
	print("Syphra ",trial.mastery," accepted casts ",trial.cast_count," sentry ",trial.sentry_hp)
	if not trial.finished:
		return
	var best: int = trial.mastery.best
	check(best>0 and trial.result.retry.has_focus(),"A timed win and a retry")
	await ticks(20)
	for view in VIEWS:
		if not native and view!=VIEWS[0]:
			continue
		await resize_to(view)
		visible_buttons(trial.result.retry.get_parent().get_children(),"Review "+str(view))
		var strip = trial.result.find_child("TrialReview",true,false)
		check(strip.earned==[true,true,true] and root.get_visible_rect().encloses(strip.get_global_rect()),
				"All three new seals are visible")
		await snapshot("Victory-"+str(view.x))
	await resize_to(VIEWS[0])
	trial.result.retry.pressed.emit()
	await ticks(3)
	trial._set_sentry_fire(false)
	trial._finish(true)
	check(trial.mastery.best==best,"A free run preserves the record")
	var advance = trial.result.retry.get_parent().get_child(3)
	check(advance.text=="Next trial","Victory offers another kit")
	advance.pressed.emit()
	await ticks(8)
	check(practice.trial.mastery_key=="CHR_Raven" and not practice.trial.sentry_enabled,
			"Next trial loads the next unfinished hero and preserves sentry mode")
	nav(practice.trial,"Heroes").pressed.emit()
	await ticks(8)
	practice.picker._select_profile(practice.picker._find_profile(HERO))
	await ticks(4)
	check(practice.picker.progress.info.count==3,"Result returns to the updated gallery")
	await snapshot("Gallery")
	current_scene.back_to_title()
	await scene_changed
	await ticks(20)
	check("3/99" in current_scene.get_node("%GallerySummary").text,"Home shows the earned total")
	await snapshot("Home")
	if native:
		for source in current_scene.find_children("*","AudioStreamPlayer",true,false):
			source.stop()
		await create_timer(.2).timeout
	current_scene.queue_free()
	for i in 4:
		await process_frame
	if native:
		# Keep processing until the audio thread has drained its final buffer.
		RenderingServer.render_loop_enabled = true
		await create_timer(.1).timeout

func run() -> void:
	if native:
		if not DirAccess.dir_exists_absolute(capture_dir):
			quit(1)
			return
		RenderingServer.render_loop_enabled = false
	else:
		verify_records()
		await test_all_labels()
	await play()
	if failures==0:
		print("REACH_MASTERY_PASS: trial progress, timing, results, gallery and home")
	quit(0 if failures==0 else 1)
