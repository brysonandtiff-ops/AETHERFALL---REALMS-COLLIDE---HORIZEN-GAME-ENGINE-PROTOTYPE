extends "res://tests/reach_hero_playtest_test.gd"
## Headless controls and combat regression. No external clients or real devices.
const Rules := preload("res://scenes/levels/realms/unbound_reach/starfall/control.gd")
const Display := preload("res://scripts/ui/reach_display.gd")
const HOME := "res://scenes/bootstrap/main.tscn"

func control_rules() -> void:
	var round := Rules.new()
	round.tick(1.,2,0)
	check(round.owner==2 and round.progress>0.,"A touch cannot instantly claim the ward")
	var held := round.progress
	round.tick(1.,3,1)
	check(round.progress==held and round.contested,"Presence on both sides freezes capture")
	round.tick(1.4,1,0)
	check(round.owner==0,"Uncontested capture")
	var points: float = round.points[0]
	round.tick(.6,0,1)
	round.tick(.9,1,1)
	check(round.points[0]==points,"An attacking team stops the previous owner's score")
	round.remaining = .2
	round.tick(.25,0,1)
	check(round.overtime and round.winner<0,"Trailing team can finish a retake")
	round.tick(2.,0,1)
	check(round.owner==1 and round.winner==1,"Overtime reverses a lead")
	round = Rules.new()
	round.points[0] = 99.
	round.owner = 0
	round.tick(1.,0,0)
	round.tick(3.,0,1)
	check(round.winner==0 and round.points[0]==100. and round.owner==0,"Terminal result stays fixed")

func hold(code: Key,down: bool) -> void:
	var event := InputEventKey.new()
	event.pressed = down
	event.keycode = code
	event.physical_keycode = code
	root.push_input(event)

func touch(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = down
	event.position = at
	root.push_input(event,true)

func launch(slot: int):
	change_scene_to_file(HOME)
	await scene_changed
	current_scene.get_node("%BotMatch").grab_focus()
	press_key(KEY_ENTER)
	await scene_changed
	var game = current_scene
	game.menu.faces[slot].pressed.emit()
	game.menu.levels[2].pressed.emit()
	game.menu.confirm.pressed.emit()
	await ticks(3)
	check(game.phase==game.Phase.READY and game.difficulty==2,"Lobby opens the selected mode")
	check(game.fighters.size()==6 and game.player.slot==slot,"Player choice and both teams")
	for f in game.fighters:
		for other in game.fighters:
			if f!=other and f.team==other.team:
				check(f.position.distance_to(other.position)>2.,"Distinct spawns for every role")
	return game

func control_inputs(game) -> void:
	await ticks(184)
	hold(KEY_W,true)
	hold(KEY_SHIFT,true)
	await ticks(40)
	hold(KEY_W,false)
	hold(KEY_SHIFT,false)
	check(game.player.position.z<23.,"Keyboard sprint")
	press_key(KEY_SPACE)
	await ticks(9)
	check(game.player.position.y>.5,"Jump leaves the floor")
	press_pad(JOY_BUTTON_RIGHT_STICK)
	await ticks(3)
	check(not game.view.visible and game.player.body.visible,"Controller chase view")
	press_key(KEY_V)
	press_key(KEY_ESCAPE)
	var now: float = game.match_time
	await ticks(7)
	check(game.match_time==now and game.phase==game.Phase.PAUSE,"Pause suspends play")
	game.menu.confirm.pressed.emit()
	await ticks(5)
	check(game.view.visible and game.phase==game.Phase.LIVE,"Resume restores arms")
	var at: Vector2 = game.hud.skills[0].get_rect().get_center()
	touch(0,Vector2(100,245),true)
	touch(1,at,true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(100,190)
	root.push_input(drag,true)
	await ticks(4)
	check(game.touch_move.y<-.9 and game.player.cooldown[0]>0.,"Move and fire with separate fingers")
	touch(1,at,false)
	check(game.touch_move.y<-.9 and game.fingers.size()==1,"Releasing a shot preserves movement")
	touch(0,Vector2(100,190),false)
	game.fall(game.player,game.fighters[3])
	await ticks(310)
	check(game.player.hp>0. and game.player.immunity>0. and game.player.deaths==1,"Respawn and temporary protection")

func arena_actions(game) -> void:
	game.set_physics_process(false)
	var p = game.player
	var enemy = game.fighters[3]
	var ally = game.fighters[0] if p!=game.fighters[0] else game.fighters[1]
	for f in game.fighters:
		f.position = Vector3(20,2,0)
		f.immunity = 0.
	p.position = Vector3(0,0,17.5)
	enemy.position = Vector3(0,0,13.)
	check(not game.clear_line(p.eye(),enemy.chest()),"Centre parapet breaks sight")
	check(game.aim_target(p,Vector3.FORWARD,20.)==null,"No targeting through cover")
	p.position = Vector3(0,0,1.)
	enemy.position = Vector3(0,0,-1.)
	ally.position = Vector3(2,0,1.)
	ally.hp = 20.
	var aim: Vector3 = (enemy.chest()-p.eye()).normalized()
	p.cooldown.fill(0.)
	p.silence = 0.
	p.charge = 0.
	check(not game.cast(p,4,aim),"Ultimate gated by earned charge")
	for i in 5:
		enemy.hp = 220.
		enemy.immunity = 0.
		if i==4: p.charge = 100.
		check(game.cast(p,i,aim),"Hero %d action %d" % [p.slot,i])
		check(not game.cast(p,i,aim),"Cooldown or charge spent")
		check(p.arms.is_playing() and p.motion.is_playing(),"World and arm animation")
	check(p.damage>0.,"Primary dealt damage")
	game.advance_fields(.016)
	if p.role=="Support":
		check(p.healing>0.,"Support restored a teammate")
	enemy.hp = 1.
	game.harm(p,enemy,15.)
	check(enemy.life>0. and p.kills>0 and enemy.collision_layer==0,"Elimination and disabled hitbox")
	game.clock.points[1] = 99.
	game.clock.owner = 1
	game.clock.tick(1.,0,0)
	game.finished = true
	game._finish()
	check(game.menu.heading.text=="Defeat","Defeat summary")
	game.menu.confirm.pressed.emit()
	check(game.clock.points==[0.,0.] and p.kills==0 and enemy.hp>0. and not game.finished,"Rematch resets all six")
	game.clock.winner = 0
	game._finish()
	check(game.menu.heading.text=="Victory","Victory summary")

func run() -> void:
	Display.music = false
	Display.sound = false
	control_rules()
	var total := preload("res://scenes/levels/realms/unbound_reach/starfall/kits.gd").ALL.size()
	for slot in total:
		var game = await launch(slot)
		if slot==2: await control_inputs(game)
		arena_actions(game)
		game.queue_free()
		await ticks(4)
	if not failures: print("STARFALL_MATCH_PASS: ",total," heroes, ",total*5," match actions, charge, cover, pause, input, respawn, overtime, results and rematch")
	quit(int(failures>0))
