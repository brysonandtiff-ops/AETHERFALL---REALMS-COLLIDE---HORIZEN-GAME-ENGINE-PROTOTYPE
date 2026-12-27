extends "res://tests/starfall_match_test.gd"

func run() -> void:
	var w = await launch(2)
	w.set_physics_process(false)
	w.phase = w.Phase.LIVE
	var hero = w.player
	var foe = w.fighters[3]
	for f in w.fighters: f.immunity = 0.
	# Host-side validation of a guest call, using the real room parser.
	var guest = w.fighters[4]
	var room = w.room
	room.remote = guest
	guest.position = Vector3(0,.1,-6)
	hero.position = Vector3(0,.1,0)
	w.fighters[0].position = Vector3(0,.1,40)
	await physics_frame
	w.fighters[1].hp = 50.
	room._call(w.fighters.find(foe))
	check(not w.ordered(1,foe),"A guest cannot call a teammate")
	for bad in [-1,6,"2",null,2.5]: room._call(bad)
	check(w.order_left[1]<=0.,"Malformed calls are ignored")
	room._call(w.fighters.find(w.fighters[0]))
	check(w.order_left[1]<=0.,"Out of reach calls are refused")
	room._call(w.fighters.find(hero))
	check(w.ordered(1,hero) and not w.focused(hero) and w.alert_time<=0.,"Opponent call is private to its side")
	var left: float = w.order_left[1]
	room._call(w.fighters.find(hero))
	check(w.order_left[1]==left,"Repeated calls are limited")
	guest.hp = 0.
	w.order_left[1] = 0.
	room._call(w.fighters.find(hero))
	check(w.order_left[1]<=0.,"Eliminated guest cannot call")
	room.remote = null
	# Touch has a reachable call button that overlaps no other control.
	w.touch = true
	w.hud.mobile = true
	for area in [Vector2(844,390),Vector2(1280,720),Vector2(740,390)]:
		w.hud.size = area
		w.hud._layout()
		var rects: Array[Rect2] = [w.hud.jump_rect,w.hud.pause_rect,w.hud.view_rect,w.hud.vitals]
		for skill in w.hud.skills: rects.append(Rect2(skill.position,skill.size))
		check(Rect2(Vector2.ZERO,area).encloses(w.hud.call_rect),"Call button is on screen")
		for rect in rects: check(not rect.intersects(w.hud.call_rect),"Call button is clear")
	w.touch = false
	# Hero lines: complete, limited and captioned.
	for id in w.Fighter.IDS:
		var short: String = id.trim_prefix("CHR_")
		for event in ["ult","kill","back"]:
			check(w.stage.Lines.LINES[short].has(event) and ResourceLoader.exists(w.stage.Lines.path(short,event)),"Line exists: "+short+" "+event)
	w.stage.reset()
	w.stage.speak(hero,"kill")
	check(w.stage.caption.begins_with("Solsera"),"Caption names the speaker")
	w.stage.speak(foe,"kill")
	check(w.stage.caption.begins_with("Solsera"),"Lines do not overlap")
	w.stage.speak(foe,"ult")
	check(w.stage.caption.begins_with(foe.NAMES[foe.slot]),"Ultimates take priority")
	# Body motion settles back to the authored pose and never moves collision.
	w.stage.reset()
	hero.position = Vector3.ZERO
	w.stage.last[hero] = Vector3.ZERO
	var spot: Vector3 = hero.position
	w.stage._pose(hero,Vector3(0,0,-7.5),.1)
	check(not hero.body.transform.is_equal_approx(hero.rest_transform) and hero.position==spot,"Lean moves the model only")
	for i in 120: w.stage._pose(hero,Vector3.ZERO,.05)
	check(hero.body.transform.is_equal_approx(hero.rest_transform),"Pose settles")
	Display.reduced = true
	w.stage._pose(hero,Vector3(0,0,-7.5),.1)
	check(hero.body.transform.is_equal_approx(hero.rest_transform),"Reduced motion skips the pose layer")
	Display.reduced = false
	# Authored defeats finish and hide well before the shortest respawn.
	for f in w.fighters: check(f.defeat_seconds()<1.2,"Defeat is short")
	check(Display.gain("effects")==0. and Display.volume.size()==3,"Default levels are unchanged")
	w.queue_free()
	await ticks(3)
	if not failures: print("STARFALL_GAP_PASS")
	quit(int(failures>0))
