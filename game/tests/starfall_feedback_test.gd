extends "res://tests/starfall_match_test.gd"

func run() -> void:
	var w = await launch(2)
	w.set_physics_process(false)
	var hero = w.player
	var tank = w.fighters[0]
	var foe = w.fighters[3]
	for f in w.fighters: f.immunity = 0.
	# Respawn pressure: neutral, holding, contesting and trailing.
	check(is_equal_approx(w.respawn_time(hero),5.),"Neutral respawn")
	w.clock.owner = 1
	check(is_equal_approx(w.respawn_time(hero),3.6) and is_equal_approx(w.respawn_time(foe),5.),"Retaking side returns sooner")
	w.clock.points = [0.,100.]
	check(is_equal_approx(w.respawn_time(hero),2.) and is_equal_approx(w.respawn_time(foe),6.6),"Deficit scales both sides")
	w.clock.points = [0.,0.]
	w.clock.owner = 2
	# Elimination, assist, ring-out and critical feedback.
	w.harm(hero,foe,5.,true)
	check(w.hit_critical and w.feed_log.is_empty(),"Critical is flagged without a feed entry")
	w.harm(hero,foe,900.)
	check(w.feed_log.size()==1 and w.elim_text.begins_with("ELIMINATED") and w.elim_time>1.,"Elimination confirmed")
	var other = w.fighters[4]
	w.harm(hero,other,5.)
	w.harm(tank,other,900.)
	check(w.elim_text.begins_with("ASSIST") and hero.assists==1,"Assist confirmed")
	w.fall(w.fighters[5])
	check(w.feed_log.size()==3 and w.feed_log[2].source==null,"Ring out joins the feed")
	w.hud.refresh()
	w.age_feedback(6.)
	check(w.feed_log.is_empty() and w.elim_time<0.,"Feedback expires")
	# The guest path rebuilds the same entries from the existing feed line.
	w.feed_from(hero.NAMES[hero.slot]+"   ›   "+foe.NAMES[foe.slot])
	w.feed_from(foe.NAMES[foe.slot]+" fell from the crossing")
	w.feed_from("Unknown   ›   Nobody")
	check(w.feed_log.size()==2 and w.feed_log[0].source==hero and w.feed_log[1].source==null,"Guest feed")
	# Only other fighters are announced, with the enemy side named.
	w.alert_time = 0.
	w.announce(hero)
	check(w.alert_time<=0.,"Own ultimate needs no warning")
	w.announce(foe)
	check(w.alert_time>0. and w.alert_text.begins_with("ENEMY") and w.alert_team==1,"Enemy ultimate warning")
	w.announce(tank)
	check(not w.alert_text.begins_with("ENEMY"),"Ally ultimate callout")
	w.begin()
	check(w.feed_log.is_empty() and w.alert_time<=0.,"Rematch clears feedback")
	w.queue_free()
	await ticks(3)
	if not failures: print("STARFALL_FEEDBACK_PASS")
	quit(int(failures>0))
