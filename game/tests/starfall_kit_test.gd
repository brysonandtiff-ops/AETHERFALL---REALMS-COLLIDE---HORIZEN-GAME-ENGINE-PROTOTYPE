extends "res://tests/starfall_match_test.gd"

func run() -> void:
	var book = preload("res://scenes/levels/realms/unbound_reach/starfall/kits.gd")
	for i in book.ALL.size():
		for other in book.ALL.size():
			if i==other: continue
			for side in 2:
				if side==0 and book.ALL[i].role==book.ALL[other].role: continue
				var picks = book.lineup(i,other,side)
				check(picks.find(i) in [0,1,2] and int(picks.find(other)/3)==side,"Both human seats")
				var seen := {}
				for id in picks: seen[id] = true
				check(seen.size()==6,"No repeated match hero")
	for id in [3,6,7,8]:
		var w = await launch(id)
		w.set_physics_process(false)
		var p = w.player
		var foe = w.fighters[3]
		p.position = Vector3(0,0,1.)
		foe.position = Vector3(0,0,-1.)
		foe.immunity = 0.
		var aim := Vector3.FORWARD
		if id==3:
			for i in [1,3,4]:
				p.charge = 100.
				w.cast(p,i,aim)
				check(p.motion.current_animation==p.SYPHRA[i],"Distinct Syphra release")
		else:
			w.cast(p,1 if id==8 else 3,aim)
			w.contact(p,.016)
			var after: float = foe.hp
			w.contact(p,.016)
			check(p.damage>0 and after==foe.hp,"One contact per dash")
			p.charge = 100.
			w.cast(p,4,aim)
			w.advance_fields(.016)
			check(foe.hp<after,"Wave hits in range")
			w.begin()
			check(w.fields.is_empty(),"No field carries into rematch")
		w.queue_free()
		await ticks(3)
	if not failures: print("STARFALL_KIT_PASS")
	quit(int(failures>0))
