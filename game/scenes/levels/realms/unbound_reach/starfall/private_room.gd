extends RefCounted
## Two peers on a trusted LAN. Only the host advances the rules. The guest sends
## movement intent and actions, never hit reports, health, positions or scores.
const Kits := preload("kits.gd")
const PORT := 25460
const VERSION := 601
const MAX_PENDING_ACTIONS := 64 # At most one pump's packet budget.
const STATS := ["hp","barrier","life","charge","immunity","silence","slow","marks","boost","regen","haste","kills","deaths","assists","damage","healing","objective","mitigated","captures","flash"]
const CLOCK := ["remaining","points","owner","challenger","progress","contested","overtime","winner"]
var peer: ENetMultiplayerPeer
var host := false
var connected := 0
var partner := -1
var side := 0
var ready := false
var in_game := false
var status := ""
var address := ""
var remote
var game
var round_id := 0
var seq := 0
var received := -1
var received_action := -1
var elapsed := 0.
var idle := 0.
var move := Vector3.ZERO
var facing := Vector3.FORWARD
var running := false
var focus := false
var held := false
var pending_actions: Array[Array] = []
var target_positions := {}
var correction := Vector3.ZERO
var peak_packet := 0
var last_guest_killer := ""
var last_recap := ""
var started := 0
var lost := false

func guest() -> bool:
	return peer!=null and not host

func _change(note: String) -> void:
	status = note
	if game and game.phase==game.Phase.LOBBY: game.menu.room_state()

func close() -> void:
	if peer:
		if connected and not lost and peer.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
			_send(["bye"])
			peer.poll()
		peer.close()
		peer = null
	connected = 0
	host = false
	in_game = false
	partner = -1
	ready = false
	remote = null
	lost = false
	status = ""
	side = 0
	seq = 0
	received = -1
	received_action = -1
	reset_intent()

func open(world, server: bool, ip := "") -> void:
	close()
	game = world
	host = server
	if not host and (not ip.is_valid_ip_address() or ip.contains(":")):
		_change("Enter the host’s local IPv4 address.")
		return
	peer = ENetMultiplayerPeer.new()
	peer.peer_connected.connect(_joined)
	peer.peer_disconnected.connect(_left)
	var err := peer.create_server(PORT,1) if host else peer.create_client(ip,PORT)
	if err!=OK:
		close()
		_change("Cannot open LAN connection. Check the address and UDP port 25460.")
		return
	started = Time.get_ticks_msec()
	address = ip
	if host:
		var ips := []
		for addr in IP.get_local_addresses():
			if not addr.contains(":") and not addr.begins_with("127."): ips.append(addr)
		address = ", ".join(ips) if ips.size()>0 else "127.0.0.1"
	_change("Hosting  ·  "+address+"  ·  Waiting for guest" if host else "Joining "+address+"…")

func _joined(id: int) -> void:
	connected = id
	_send(["hello",VERSION,game.selection,side,game.arena])
	_change("Connected  ·  Choose your hero")

func _left(_id: int) -> void:
	lost = true

func _disconnect() -> void:
	var server := host
	var live := in_game
	var actor = remote
	connected = 0
	close()
	if not live:
		_change("Disconnected. Host or join again.")
	elif server:
		if actor:
			actor.route_index = actor.route.size() if actor.position.length()<10. else actor.route_index
			actor.steering = Vector3.ZERO
			actor.think = 0.
		game.notify("Guest left  ·  Bot took over",3.)
		if game.phase==game.Phase.RESULT: game.menu.summary(true)
	elif game.is_inside_tree():
		game.menu.home.call_deferred()

func _send(data: Array, reliable := true) -> void:
	if not peer or not connected: return
	peer.set_target_peer(connected)
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
	var bytes := var_to_bytes(data)
	if not reliable: peak_packet = maxi(peak_packet,bytes.size())
	peer.put_packet(bytes)

func conflict() -> bool:
	if partner<0: return true
	return partner==game.selection or (side==0 and Kits.ALL[partner].role==Kits.ALL[game.selection].role)

func choose() -> void:
	if not peer: return
	ready = false
	_send(["pick",game.selection,side])
	refresh()

func refresh() -> void:
	if partner<0 or in_game: return
	var tag := "Ally" if side==0 else "Opponent"
	var name: String = Kits.ALL[partner].name
	var msg := "Ready" if ready else ("Waiting for guest" if host else "Confirm when ready")
	if conflict(): msg = "Choose different heroes" if side==1 else "Teammates need different roles"
	_change("%s  ·  %s  ·  %s" % [tag,name,msg])

func confirm() -> void:
	if not peer:
		game.deploy()
	elif not conflict():
		if host:
			if ready:
				game.picks = Kits.lineup(game.selection,partner,side,2*game.arena)
				game.deploy()
		else:
			ready = not ready
			_send(["ready",game.selection,side,ready])
			refresh()

func begin() -> void:
	if not peer: return
	in_game = true
	peer.refuse_new_connections = true
	ready = false
	received = -1
	received_action = -1
	seq = 0
	elapsed = 0.
	idle = 0.
	reset_intent()
	last_guest_killer = ""
	last_recap = ""
	correction = Vector3.ZERO
	target_positions.clear()
	for unit in game.fighters:
		if unit.slot==partner: remote = unit
	if host:
		round_id += 1
		_send(["start",round_id,game.picks,game.difficulty,game.arena])

func rematch() -> void:
	if not peer or (host and ready):
		game.begin()
	elif not host:
		_send(["again",round_id])
		game.menu.confirm.disabled = true
		game.menu.confirm.text = "Waiting for host"

func pump() -> void:
	if not peer: return
	peer.poll()
	if lost or peer.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED or (guest() and not connected and Time.get_ticks_msec()-started>8000):
		_disconnect()
		return
	for k in mini(64,peer.get_available_packet_count()):
		var id := peer.get_packet_peer()
		var bytes := peer.get_packet()
		if id!=connected or bytes.size()>(256 if host else 12000): continue
		var msg = bytes_to_var(bytes)
		if msg is Array and not msg.is_empty() and msg[0] is String: receive(msg)
		if not peer: return

func receive(m: Array) -> void:
	if m[0]=="bye":
		lost = true
		return
	if not in_game and m[0]=="hello" and m.size()==5:
		if m[1]!=VERSION or m[4]!=game.arena:
			close()
			_change("Use the same version and arena on both machines.")
			return
		_set_pick(m[2],m[3])
	elif not in_game and m[0]=="pick" and m.size()==3:
		_set_pick(m[1],m[2])
	elif host:
		if m[0]=="ready" and not in_game and m.size()==4 and m[1]==partner and side==m[2] and m[3] is bool:
			ready = m[3] and not conflict()
			refresh()
		elif m[0]=="again" and m.size()==2 and m[1]==round_id and game.phase==game.Phase.RESULT:
			ready = true
			game.menu.confirm.disabled = false
			game.menu.confirm.text = "Rematch"
		elif m[0]=="intent" and in_game and m.size()==10 and m[1]==round_id and game.phase==game.Phase.LIVE:
			_intent(m)
		elif m[0]=="call" and in_game and m.size()==3 and m[1]==round_id and game.phase==game.Phase.LIVE:
			_call(m[2])
	elif m[0]=="start" and m.size()==5 and m[1] is int and m[1]>round_id and m[4]==game.arena:
		if partner<0 or conflict() or m[2]!=Kits.lineup(partner,game.selection,side,2*game.arena): return
		round_id = m[1]
		game.picks.assign(m[2])
		game.difficulty = clampi(int(m[3]),0,2)
		if game.phase==game.Phase.LOBBY: game.deploy()
		elif game.phase==game.Phase.RESULT: game.begin()
	elif in_game and m.size()>1 and m[1]==round_id:
		if m[0]=="frame" and m.size()==11: _apply(m)
		elif m[0]=="cast" and m.size()==6: _perform(m)
		elif m[0]=="hit" and m.size()==7: _hit(m)
		elif m[0]=="order" and m.size()==3 and m[2] is int and m[2]>=0 and m[2]<6: game.order(game.player.team,game.fighters[m[2]])

# The guest asks, the host decides. Reach, sight and team are checked again here.
func call_target(target) -> void:
	_send(["call",round_id,game.fighters.find(target)])

func _call(index) -> void:
	if not index is int or index<0 or index>=6 or not remote or remote.hp<=0.: return
	var target = game.fighters[index]
	if target.team==remote.team or game.order_left[remote.team]>game.ORDER_SECONDS-.4: return
	if game.available(remote,target,40.): game.order(remote.team,target)

# Opponents are never told about each other's calls.
func order_event(team: int, target) -> void:
	if in_game and host and remote and remote.team==team: _send(["order",round_id,game.fighters.find(target)])

func _set_pick(id, team) -> void:
	if not id is int or id<0 or id>=Kits.ALL.size() or not team is int or team not in [0,1]: return
	partner = id
	if host: side = team
	ready = false
	refresh()

func reset_intent(clear_actions := true) -> void:
	move = Vector3.ZERO
	held = false
	running = false
	focus = false
	if clear_actions:
		pending_actions.clear()
		# An explicit reset also closes the gap behind already observed state,
		# so delayed actions from before an elimination cannot cross that reset.
		received_action = maxi(received_action,received)

func input(walk: Vector3, aim: Vector3, sprint: bool, zoom: bool, fire: bool, slot: int, up: bool) -> void:
	elapsed += 1.
	if elapsed<2. and slot<0 and not up: return
	elapsed = 0.
	seq += 1
	_send(["intent",round_id,seq,walk,aim,sprint,zoom,fire,slot,up],slot>=0 or up)

func _intent(m: Array) -> void:
	if not m[2] is int or m[2]<0: return
	if not m[3] is Vector3 or not m[3].is_finite() or not m[4] is Vector3 or not m[4].is_finite(): return
	if not m[5] is bool or not m[6] is bool or not m[7] is bool or not m[9] is bool: return
	if not m[8] is int or m[8]<-1 or m[8]>4 or not is_equal_approx(m[4].length(),1.): return
	var discrete: bool = m[8]>=0 or m[9]
	if m[2]<=received and (not discrete or m[2]<=received_action): return
	if remote.hp<=0.:
		received = maxi(received,m[2])
		if discrete: received_action = maxi(received_action,m[2])
		reset_intent()
		return
	var walking: Vector3 = Vector3(m[3].x,0.,m[3].z).limit_length()
	# Reliable actions and unreliable movement use separately ordered ENet
	# streams. A newer movement snapshot must not cancel an earlier action.
	if m[2]>received:
		received = m[2]
		idle = 0.
		move = walking
		facing = m[4]
		focus = m[6]
		held = m[7]
		running = m[5] and not held and not focus
	if discrete and m[2]>received_action:
		received_action = m[2]
		if pending_actions.size()<MAX_PENDING_ACTIONS:
			pending_actions.append([m[8],m[4],walking,m[9]])

func drive(delta: float) -> void:
	if remote.hp<=0.:
		reset_intent()
		return
	idle += delta
	if idle>.28: reset_intent(false)
	remote.rotation.y = atan2(-facing.x,-facing.z)
	var cast_requested := false
	for command in pending_actions:
		if command[3]: remote.jump_buffer = .15
		if command[0]>=0:
			cast_requested = true
			game.cast(remote,command[0],command[1],command[2])
	pending_actions.clear()
	if held and not cast_requested: game.cast(remote,0,facing,move)
	remote.drive(move*(.71 if focus else 1.),running,delta)

func broadcast(force := false) -> void:
	if not in_game or not host: return
	# A killed guest is skipped by the simulation; discard commands before a
	# later respawn instead of letting the queue survive that missing drive.
	if remote and remote.hp<=0.: reset_intent()
	seq += 1
	if not force and seq%3: return
	var frames := []
	for f in game.fighters:
		var data := PackedFloat32Array([f.position.x,f.position.y,f.position.z,f.velocity.x,f.velocity.y,f.velocity.z,f.rotation.y])
		for value in f.cooldown: data.append(value)
		for key in STATS: data.append(f.get(key))
		frames.append(data)
	var control := []
	for key in CLOCK: control.append(game.clock.get(key))
	_send(["frame",round_id,seq,game.match_time,game.countdown,control,frames,game.feed,game.feed_time,last_guest_killer,last_recap],force)

func _apply(m: Array) -> void:
	if m[2]<=received or game.finished: return
	if not m[5] is Array or m[5].size()!=CLOCK.size() or not m[6] is Array or m[6].size()!=6: return
	for state in m[6]:
		if not state is PackedFloat32Array or state.size()!=12+STATS.size(): return
	received = m[2]
	game.match_time = m[3]
	game.countdown = m[4]
	for i in CLOCK.size(): game.clock.set(CLOCK[i],m[5][i])
	game.paint_ward(game.clock.owner)
	if m[7] is String and m[7] and (m[7]!=game.feed or m[8]>game.feed_time): game.feed_from(m[7])
	game.feed = m[7]
	game.feed_time = m[8]
	game.killer = m[9]
	game.recap = m[10]
	for i in 6:
		var f = game.fighters[i]
		var data: PackedFloat32Array = m[6][i]
		var pos := Vector3(data[0],data[1],data[2])
		var was_dead: bool = f.hp<=0.
		for j in STATS.size():
			if typeof(f.get(STATS[j]))==TYPE_INT: f.set(STATS[j],int(data[j+12]))
			else: f.set(STATS[j],data[j+12])
		for j in 5: f.cooldown[j] = data[7+j]
		f.collision_layer = 2 if f.hp>0. else 0
		if f.hp>0.: f.show()
		elif not was_dead: f.defeat_left = f.defeat_seconds()
		if was_dead or f.position.distance_to(pos)>2.:
			f.position = pos
			if f.human:
				correction = Vector3.ZERO
				if was_dead and f.hp>0.:
					game.yaw = PI if f.team else 0.
					game.pitch = 0.
					game._reset_input()
		if f.human:
			correction = pos-f.position
			f.velocity.y = data[4]
		else:
			f.velocity = Vector3(data[3],data[4],data[5])
			target_positions[i] = [pos,data[6]]
	if game.countdown<=0. and game.phase==game.Phase.READY:
		game.phase = game.Phase.LIVE
		game.fly_in = false
	if game.clock.winner>=0:
		game.finished = true
		game._finish()

func interpolate(delta: float) -> void:
	var alpha := 1.-exp(-delta*22.)
	for i in target_positions:
		var f = game.fighters[i]
		var state: Array = target_positions[i]
		f.position = f.position.lerp(state[0],alpha)
		f.rotation.y = lerp_angle(f.rotation.y,state[1],alpha)
		if f.hp<=0.: f.drop(delta,f.Display.reduced)
		else: f.movement(f.velocity.length())
	game.player.position += correction*alpha
	correction *= 1.-alpha

func cast_event(f, index: int, aim: Vector3, end: Vector3) -> void:
	if in_game and host: _send(["cast",round_id,game.fighters.find(f),index,aim,end])

func _perform(m: Array) -> void:
	if not m[2] is int or m[2]<0 or m[2]>=6 or not m[3] is int or m[3]<0 or m[3]>4: return
	var f = game.fighters[m[2]]
	f.cast_motion(m[3])
	if m[3]==4: game.announce(f)
	var hue: Color = Kits.ALL[f.slot].hue
	if f.human:
		game.view.kick(m[3]==0,hue)
		game.sound(game.voice_of(f,m[3]))
	else: game.nearby(f,game.voice_of(f,m[3]),1.)
	if m[3]==0 and f.REACH[f.slot]>6.: game.fx.ray(f.eye(),m[5],hue,.043,f.slot)
	else: game.fx.pulse(f.position,6. if m[3]==4 else 1.65,hue,f.slot,m[3]==4)

func hit_event(source, target, value: float, heal: bool, critical := false) -> void:
	if in_game and host: _send(["hit",round_id,game.fighters.find(source),game.fighters.find(target),value,heal,critical])

func _hit(m: Array) -> void:
	if not m[2] is int or not m[3] is int or m[2]<0 or m[3]<0 or m[2]>=6 or m[3]>=6: return
	var source = game.fighters[m[2]]
	var target = game.fighters[m[3]]
	if source.human: game.mark_hit(m[4],m[5],m[6])
	if target.human:
		if m[5]: game.heal_time = .5
		else:
			game.damage_dir = source.position-target.position
			game.damage_time = .43
