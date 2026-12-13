extends "res://tests/starfall_match_test.gd"

func run() -> void:
	var game = await launch(2)
	game.set_physics_process(false)
	game.pad.rebind("Jump","LB")
	game.pad.rebind("Fire","X")
	game.configure_pad()
	check(game.controls.Skill1=="A" and game.controls.Fire=="X","Remap displaced skills")
	var seen := {}
	for button in game.controls.values(): seen[button] = true
	check(seen.size()==game.controls.size(),"No colliding match bindings")
	game.phase = game.Phase.LIVE
	game.fly_in = false
	var hero = game.player
	game.first_person = false
	for f in game.fighters:
		f.position = Vector3(19,0,0)
		f.immunity = 0.
	hero.position = Vector3(0,0,2)
	var enemy = game.fighters[3]
	enemy.position = Vector3(.84,0,-1.)
	await ticks(2)
	game._update_camera(0.)
	var ray: Vector3 = (enemy.chest()-game.camera.position).normalized()
	game.pitch = asin(ray.y)
	game._update_camera(0.)
	game.hud.refresh()
	check(game.hud.marked==enemy,"Shoulder reticle selects visible close target")
	game.request(0)
	game._pilot(.016)
	check(enemy.hp<enemy.HEALTH[enemy.slot],"Cast hits highlighted target")
	game.harm(enemy,hero,40.)
	game.harm(enemy,hero,200.)
	check(game.recap.contains("150 from") and game.killer.contains(enemy.NAMES[enemy.slot]),"Damage recap")
	game.spawn(hero)
	check(hero.incoming.is_empty(),"Fresh damage ledger")
	game.fall(hero)
	check(game.recap.contains("footing"),"Ring out has a separate recap")
	current_scene.queue_free()
	await ticks(4)
	if not failures: print("STARFALL_FEEL_PASS")
	quit(int(failures>0))
