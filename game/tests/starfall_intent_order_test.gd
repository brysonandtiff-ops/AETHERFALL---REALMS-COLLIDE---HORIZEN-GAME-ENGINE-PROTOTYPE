extends SceneTree
## Native packet-order regression. The real room receives messages and drives a
## minimal match fixture; this does not claim socket, rendering or device proof.
const Room := preload("res://scenes/levels/realms/unbound_reach/starfall/private_room.gd")

class FighterFixture extends RefCounted:
	var hp := 100.
	var slot := 3
	var rotation := Vector3.ZERO
	var jump_buffer := 0.
	var last_walk := Vector3.ZERO
	var jumps := 0
	func drive(walk: Vector3, _sprint: bool, _delta: float) -> void:
		last_walk = walk
		if jump_buffer>0.: jumps += 1
		jump_buffer = 0.

class MatchFixture extends RefCounted:
	enum Phase { LOBBY, READY, LIVE, PAUSE, RESULT }
	var phase := Phase.LIVE
	var fighters := []
	var picks := [0,2,4,1,3,5]
	var difficulty := 1
	var arena := 0
	var casts := []
	func cast(_fighter, slot: int, aim: Vector3, walk: Vector3) -> bool:
		casts.append([slot,aim,walk])
		return true

var failures := 0
var checks := 0

func _init() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if ok: print("PASS ",label)
	else:
		failures += 1
		print("FAIL ",label)

func fixture():
	var room := Room.new()
	room.host = true
	room.in_game = true
	room.round_id = 7
	room.partner = 3
	room.remote = FighterFixture.new()
	room.game = MatchFixture.new()
	room.game.fighters = [room.remote]
	return room

func message(room, sequence: int, slot := -1, up := false, walk := Vector3.RIGHT, aim := Vector3.FORWARD) -> Array:
	return ["intent",room.round_id,sequence,walk,aim,false,false,false,slot,up]

func tick(room) -> void:
	room.drive(1./60.)

func run() -> void:
	# ENet orders each transfer mode separately. A movement update can therefore
	# overtake a reliable action even when both use the default channel.
	var room = fixture()
	room.receive(message(room,2,-1,false,Vector3.RIGHT,Vector3.RIGHT))
	room.receive(message(room,1,2,true,Vector3.FORWARD,Vector3.FORWARD))
	tick(room)
	check(room.game.casts.size()==1 and room.game.casts[0][0]==2,"Overtaken reliable cast executes")
	check(room.remote.jumps==1,"Overtaken reliable jump executes")
	check(room.remote.last_walk==Vector3.RIGHT,"Delayed action cannot rewind movement")
	check(room.game.casts.size()==1 and room.game.casts[0][1]==Vector3.FORWARD and room.game.casts[0][2]==Vector3.FORWARD,"Cast keeps its input-time aim and movement")
	room.receive(message(room,1,2,true,Vector3.FORWARD,Vector3.FORWARD))
	tick(room)
	check(room.game.casts.size()==1 and room.remote.jumps==1,"Duplicate reliable event executes only once")

	room = fixture()
	room.receive(message(room,1,1,false,Vector3.FORWARD,Vector3.FORWARD))
	room.receive(message(room,2,2,false,Vector3.RIGHT,Vector3.RIGHT))
	tick(room)
	check(room.game.casts.size()==2 and room.game.casts[0][0]==1 and room.game.casts[1][0]==2,"Two reliable casts in one pump retain order")
	check(room.game.casts.size()==2 and room.game.casts[0][1]==Vector3.FORWARD and room.game.casts[1][1]==Vector3.RIGHT,"Queued casts retain separate aim snapshots")
	tick(room)
	check(room.game.casts.size()==2,"Drained commands do not repeat next tick")

	room = fixture()
	room.receive(message(room,4,-1,false,Vector3.RIGHT))
	room.receive(message(room,3,-1,false,Vector3.FORWARD))
	tick(room)
	check(room.remote.last_walk==Vector3.RIGHT,"Stale movement is still rejected")
	var invalid := message(room,5,2,true)
	invalid[3] = Vector3.INF
	room.receive(invalid)
	room.receive(message(room,5,2,true))
	tick(room)
	check(room.game.casts.size()==1 and room.remote.jumps==1,"Malformed input cannot consume valid sequence")
	var old_round := message(room,6,3,true)
	old_round[1] = room.round_id-1
	room.receive(old_round)
	tick(room)
	check(room.game.casts.size()==1 and room.remote.jumps==1,"Previous-round commands remain rejected")

	room = fixture()
	room.receive(message(room,1,-1,false,Vector3.RIGHT))
	room.idle = .3
	room.receive(message(room,0,2,true,Vector3.FORWARD))
	tick(room)
	check(room.remote.last_walk==Vector3.ZERO,"Movement timeout still stops the remote player")
	check(room.game.casts.size()==1 and room.remote.jumps==1,"Movement timeout does not erase a delayed discrete event")

	room = fixture()
	room.receive(message(room,20,2,true))
	room.peer = ENetMultiplayerPeer.new() # No socket is created or opened.
	room.begin()
	room.receive(message(room,1,3,false))
	tick(room)
	check(room.game.casts.size()==1 and room.game.casts[0][0]==3 and room.remote.jumps==0,"New round clears queued events and accepts fresh sequence")
	room.close()

	room = fixture()
	room.receive(message(room,1,2,true))
	var fighter = room.remote
	room.close()
	room.remote = fighter
	tick(room)
	check(room.game.casts.is_empty() and fighter.jumps==0 and fighter.last_walk==Vector3.ZERO,"Connection teardown clears pending input")

	room = fixture()
	room.receive(message(room,1,2,true))
	room.remote.hp = 0.
	room.broadcast()
	room.remote.hp = 100.
	tick(room)
	check(room.game.casts.is_empty() and room.remote.jumps==0,"Elimination discards queued commands before respawn")
	room = fixture()
	room.receive(message(room,5))
	room.remote.hp = 0.
	room.broadcast()
	room.remote.hp = 100.
	room.receive(message(room,4,3,true))
	tick(room)
	check(room.game.casts.is_empty() and room.remote.jumps==0,"Late pre-elimination actions cannot cross observed reset state")
	room.receive(message(room,6,2,true))
	tick(room)
	room.receive(message(room,6,2,true))
	tick(room)
	check(room.game.casts.size()==1 and room.game.casts[0][0]==2 and room.remote.jumps==1,"Fresh post-respawn action executes exactly once")

	room = fixture()
	for sequence in range(1,65): room.receive(message(room,sequence,sequence%5))
	tick(room)
	check(room.game.casts.size()==64,"A full packet pump preserves every discrete command")

	print("STARFALL_INTENT_ORDER_RESULT checks=",checks," failures=",failures)
	if failures==0: print("STARFALL_INTENT_ORDER_PASS")
	quit(int(failures>0))
