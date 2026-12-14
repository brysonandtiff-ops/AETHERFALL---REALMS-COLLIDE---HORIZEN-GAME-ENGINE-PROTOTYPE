extends "res://tests/starfall_match_test.gd"

func run() -> void:
	var w = await launch(2)
	w.set_physics_process(false)
	var guard = w.fighters[0]
	var ally = w.player
	var foe = w.fighters[3]
	ally.immunity = 0.
	foe.immunity = 0.
	w.shield(guard,ally,45.)
	w.shield(ally,ally,30.)
	w.harm(foe,ally,55.)
	check(guard.mitigated==45. and ally.mitigated==0.,"Barrier source gets mitigation")
	w.harm(guard,foe,10.)
	w.harm(ally,foe,400.)
	check(guard.assists==1 and ally.kills==1,"Recent damage credits assist exactly once")
	w.spawn(foe)
	foe.immunity = 0.
	w.harm(guard,foe,10.)
	w.match_time += 7.
	w.harm(ally,foe,400.)
	check(guard.assists==1,"Old assist expires")
	w.begin()
	check(guard.mitigated==0. and guard.assists==0 and ally.kills==0,"Rematch clears team contributions")
	w.queue_free()
	await ticks(3)
	if not failures: print("STARFALL_TEAM_PASS")
	quit(int(failures>0))
