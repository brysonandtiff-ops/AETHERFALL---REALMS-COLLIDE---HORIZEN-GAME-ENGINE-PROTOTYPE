extends "res://tests/starfall_match_test.gd"

func run() -> void:
	var w = await launch(2)
	w.set_physics_process(false)
	w.phase = w.Phase.LIVE
	var hero = w.player
	var ally = w.fighters[0]
	var near = w.fighters[3]
	var far = w.fighters[4]
	for f in w.fighters: f.immunity = 0.
	hero.position = Vector3(0,.1,9)
	ally.position = Vector3(2,.1,8)
	near.position = Vector3(3,.1,3)
	far.position = Vector3(0,.1,-3)
	w.fighters[5].position = Vector3(0,.1,-30)
	await physics_frame
	# A focus call steers allied bots only, then expires.
	check(w._pick_enemy(ally)==near,"Bots prefer the nearest opponent")
	var aim: Vector3 = (far.chest()-hero.eye()).normalized()
	check(w.call_focus(aim) and w.focused(far),"Call marks the aimed opponent")
	check(w._pick_enemy(ally)==far,"Allied bot follows the call")
	check(not w.ordered(1,near) and w._pick_enemy(near)!=null and w._pick_enemy(near).team==0,"Opponents ignore the call")
	check(not w.call_focus(Vector3.UP),"Empty aim is refused")
	w.age_feedback(6.5)
	check(not w.focused(far) and w._pick_enemy(ally)==near,"Call expires")
	# Bindings reach the same action.
	w.yaw = atan2(-aim.x,-aim.z)
	w.pitch = asin(aim.y)
	hold(KEY_C,true)
	hold(KEY_C,false)
	check(w.focused(far),"Keyboard call")
	check(w.controls.has("Call"),"Controller call is bound")
	# Streaks count quick eliminations and reset after the window.
	w.match_time = 20.
	w.push_feed(hero,near)
	check(w.elim_kill and w.elim_text.begins_with("ELIMINATED"),"First elimination")
	w.match_time = 22.
	w.push_feed(hero,far)
	check(w.elim_text.begins_with("DOUBLE"),"Double elimination")
	w.match_time = 40.
	w.push_feed(hero,near)
	check(w.elim_text.begins_with("ELIMINATED"),"Streak resets")
	# The return rush applies after a defeat, equally to both teams.
	for f in [hero,near]:
		f.deaths = 0
		w.spawn(f)
		check(f.haste==0.,"No rush on the opening spawn")
		f.deaths = 1
		w.spawn(f)
		check(is_equal_approx(f.haste,w.RUSH[w.arena]),"Equal return rush")
	# View shake fades out, never survives a rematch and respects reduced motion.
	w.stage.reset()
	w.stage.jolt(.8)
	w.stage.advance(.1)
	check(w.stage.offset().length()<.05 and w.stage.trauma>0.,"Shake is bounded")
	w.stage.advance(1.)
	check(w.stage.trauma==0.,"Shake fades")
	Display.reduced = true
	w.stage.jolt(1.)
	check(w.stage.trauma==0.,"Reduced motion disables shake")
	Display.reduced = false
	var bank = root.get_node("ReachDisplay")
	for kit in w.Fighter.IDS:
		var id: String = kit.trim_prefix("CHR_")
		check(id in bank.VOICES,"Hero has a voice: "+id)
		for kind in ["Hero_","Ult_"]: check(ResourceLoader.exists("res://audio/sfx/heroes/"+kind+id+".wav"),"Sound exists: "+kind+id)
	w.begin()
	check(not w.focused(far) and w.streak==0,"Rematch clears calls and streaks")
	w.queue_free()
	await ticks(3)
	if not failures: print("STARFALL_TEAMPLAY_PASS")
	quit(int(failures>0))
