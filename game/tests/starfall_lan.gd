extends "res://tests/reach_hero_playtest_test.gd"
## Run a host followed by a guest in separate Godot processes. Both use real UDP.
const MAP := "res://scenes/levels/realms/unbound_reach/starfall/starfall.tscn"
var host := false

func run() -> void:
	var args := OS.get_cmdline_user_args()
	host = args.has("host")
	change_scene_to_file(MAP.replace("starfall.tscn","vesper.tscn") if args.has("crown") else MAP)
	await scene_changed
	var w = current_scene
	var r = w.room
	var side := int(args.has("opponents"))
	w.menu.choose(0 if host else 3)
	if host: w.menu._host()
	else:
		w.menu.address.text = "127.0.0.1"
		w.menu._join()
	print("OPEN ",host," ",r.status)
	for i in 1200:
		if r.partner>=0: break
		await physics_frame
	if r.partner<0:
		push_error("Lobby failed "+r.status)
		quit(1)
		return
	if not host:
		if side==1: w.menu._side()
		w.menu.confirm.pressed.emit()
	for i in 1200:
		if host and r.ready and w.phase==w.Phase.LOBBY: w.menu.confirm.pressed.emit()
		if w.phase==w.Phase.LIVE: break
		await physics_frame
	check(r.in_game and w.phase==w.Phase.LIVE,"Both players enter match")
	if not r.in_game:
		quit(1)
		return
	print("LIVE ",w.picks," ",w.player.slot," ",w.player.team)
	check(w.fighters.size()==6 and w.player.team==(0 if host else side),"Correct side")
	if not host:
		w.keys[KEY_W] = true
		w.request(1 if w.player.slot==0 else 2)
	for i in 65: await physics_frame
	var guest = r.remote if host else w.player
	print("GUEST ",guest.position," ",guest.cooldown)
	print("PACKET ",r.peak_packet)
	check(r.peak_packet<1392,"Unreliable updates fit the ENet MTU")
	check(absf(guest.position.z)<absf(w.home(guest.team).z)-5. and guest.cooldown[2]>0.,"Host resolves movement and glide")
	if host:
		var pos: Vector3 = guest.position
		r.receive(["intent",r.round_id,999999,Vector3.INF,Vector3.UP,true,false,true,8,false])
		check(guest.position==pos and r.received<999999,"Reject malformed and non-finite input")
		w.pause_play()
		var before: float = w.match_time
		for i in 6: await physics_frame
		check(w.match_time>before,"Local menu never freezes connected peer")
		w.resume_play()
		w.clock.owner = side
		w.clock.points[side] = 99.
	for i in 500:
		if w.finished: break
		await physics_frame
	check(w.finished and w.clock.winner==side and w.clock.points[side]==100.,"Shared result")
	check(w.menu.heading.text==("Victory" if not host or side==0 else "Defeat"),"Local result label")
	if not host: w.menu.confirm.pressed.emit()
	for i in 400:
		if host and r.ready: w.menu.confirm.pressed.emit()
		if w.phase==w.Phase.READY: break
		await physics_frame
	check(w.phase==w.Phase.READY and w.clock.points==[0.,0.],"Synchronized rematch")
	if args.has("crown"):
		if host:
			await ticks(45)
			r.close()
		else:
			for i in 500:
				if current_scene!=w: break
				await physics_frame
			await ticks(4)
			check(current_scene!=null and current_scene.has_node("%BotMatch"),"Lost host returns to Home")
	elif not host:
		r.close()
	else:
		for i in 500:
			if not r.peer: break
			await physics_frame
		check(not r.peer and not guest.human and w.is_inside_tree(),"Bot takes over for missing guest")
	if is_instance_valid(w): w.queue_free()
	await ticks(4)
	if not failures: print("PRIVATE_LAN_PASS ",host," ",side)
	quit(int(failures>0))
