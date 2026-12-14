extends "res://tests/starfall_match_test.gd"
## Native receive-path and controller-signal regressions, not hardware/Wi-Fi proof.
const Room := preload("res://scenes/levels/realms/unbound_reach/starfall/private_room.gd")
var assertions := 0

func check(ok: bool, description: String) -> void:
	assertions += 1
	super.check(ok, description)

func intent(round_id: int, sequence: int, walk: Vector3, slot := -1, up := false) -> Array:
	return ["intent",round_id,sequence,walk,Vector3.FORWARD,false,false,false,slot,up]

func receive_order(game) -> void:
	var room := Room.new()
	room.game = game
	room.remote = game.player
	room.host = true
	room.in_game = true
	room.round_id = 7
	var hero = game.player
	hero.cooldown.fill(0.)
	# Exercise a legal jump during coyote time; the fresh spawn is not settled yet.
	hero.grace = .115
	room.receive(intent(7,11,Vector3.RIGHT))
	room.receive(intent(7,10,Vector3.LEFT,2,true))
	check(room.move==Vector3.RIGHT,"A delayed action must not rewind newer movement")
	check(room.pending_actions.size()==1 and room.pending_actions[0][0]==2 and room.pending_actions[0][3],"Reliable skill and jump survive newer movement arriving first")
	room.drive(1./60.)
	check(hero.cooldown[2]>0.,"Recovered action reaches actual host combat code")
	check(hero.velocity.y>0.,"Recovered jump reaches actual character movement")
	room.receive(intent(7,10,Vector3.LEFT,2,true))
	check(room.pending_actions.is_empty(),"Duplicate reliable action is not replayed")
	room.receive(intent(7,9,Vector3.LEFT,3,true))
	check(room.pending_actions.is_empty() and room.move==Vector3.RIGHT,"Older action and movement remain stale")
	room.receive(intent(7,13,Vector3.FORWARD))
	room.receive(intent(7,12,Vector3.LEFT,1))
	check(room.pending_actions.size()==1 and room.pending_actions[0][0]==1 and room.move==Vector3.FORWARD,"A later action survives another reordered movement update")
	room.drive(1./60.)
	check(hero.cooldown[1]>0.,"Second recovered action reaches host combat")
	room.receive(intent(7,1000000,Vector3.INF,3,true))
	check(room.pending_actions.is_empty(),"Malformed future input cannot queue an action")
	room.receive(intent(7,14,Vector3.BACK,3))
	check(room.pending_actions.size()==1 and room.pending_actions[0][0]==3 and room.move==Vector3.BACK,"Malformed future input cannot poison valid sequence progress")
	room.drive(1./60.)
	room.receive(intent(6,1000001,Vector3.LEFT,4,true))
	check(room.pending_actions.is_empty() and room.move==Vector3.BACK,"Previous-round packets cannot affect current input")
	hero.hp = 0.
	room.receive(intent(7,15,Vector3.LEFT,4,true))
	hero.hp = hero.HEALTH[hero.slot]
	room.receive(intent(7,15,Vector3.LEFT,4,true))
	check(room.pending_actions.is_empty(),"An action received while dead cannot replay after revival")
	room.drive(.4)
	check(room.move==Vector3.ZERO and not room.held,"Movement still times out when guest input stops")
	room.receive(intent(7,17,Vector3.RIGHT))
	room.drive(.27)
	room.receive(intent(7,16,Vector3.LEFT,2))
	check(room.move==Vector3.RIGHT and room.pending_actions.size()==1 and room.pending_actions[0][0]==2,"Late action is queued without rewinding movement before expiry")
	hero.cooldown[2] = 0.
	room.drive(.02)
	check(room.move==Vector3.ZERO and not room.held and not room.running and not room.focus,"Late action cannot extend the movement freshness deadline")
	check(hero.cooldown[2]>0.,"Queued late action survives the movement expiry boundary")
	room.receive(intent(7,19,Vector3.RIGHT))
	room.drive(.4)
	room.receive(intent(7,18,Vector3.LEFT,3))
	check(room.move==Vector3.ZERO and room.pending_actions.size()==1 and room.pending_actions[0][0]==3,"A delayed action does not restore expired movement")
	hero.cooldown[3] = 0.
	room.drive(1./60.)
	check(hero.cooldown[3]>0.,"A valid delayed action survives the movement timeout")
	room.peer = ENetMultiplayerPeer.new()
	room.partner = hero.slot
	room.begin()
	room.receive(intent(room.round_id,1,Vector3.LEFT,2))
	check(room.move==Vector3.LEFT and room.pending_actions.size()==1 and room.pending_actions[0][0]==2,"Rematch accepts actions after sequence numbers restart")
	room.receive(intent(room.round_id-1,1000002,Vector3.RIGHT,3,true))
	check(room.move==Vector3.LEFT and room.pending_actions.size()==1 and room.pending_actions[0][0]==2 and not room.pending_actions[0][3],"Rematch rejects the previous round even with a newer sequence")
	room.close()

func axis(game, device: int, code: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = code
	event.axis_value = value
	game._input(event)

func disconnect_input(game) -> void:
	game._reset_input()
	game.pad.rebind("Jump","LB")
	game.pad.settings["Horizontal speed"] = 210.
	game.configure_pad()
	var binds: Dictionary = game.pad.binds.duplicate(true)
	var settings: Dictionary = game.pad.settings.duplicate(true)
	game.keys[KEY_W] = true
	axis(game,7,JOY_AXIS_LEFT_X,.8)
	axis(game,7,JOY_AXIS_RIGHT_Y,.7)
	axis(game,7,JOY_AXIS_TRIGGER_RIGHT,.9)
	check(game.pad.device==7 and game.pad.move().length()>0. and game.pad.held.get("RT",false),"Controller events establish active cached movement and fire")
	Input.joy_connection_changed.emit(8,false)
	check(game.pad.device==7 and game.pad.move().length()>0.,"Other controller disconnect preserves the active player input")
	Input.joy_connection_changed.emit(7,true)
	check(game.pad.device==7 and game.pad.held.get("RT",false),"Connection notification does not clear active input")
	game.player.jump_buffer = .15
	Input.joy_connection_changed.emit(7,false)
	check(game.pad.device==-1 and not game.pad.active,"Disconnect releases active controller ownership")
	check(game.pad.move()==Vector2.ZERO and game.pad.look()==Vector2.ZERO and game.pad.held.is_empty(),"Disconnect clears cached sticks and held buttons")
	check(game.skill==-1 and game.buffer==0. and game.player.jump_buffer==0.,"Disconnect cancels queued one-shot actions")
	check(game.keys.get(KEY_W,false),"Keyboard movement remains available during controller replacement")
	check(game.pad.binds==binds and game.pad.settings==settings,"Disconnect preserves controller bindings and settings")
	axis(game,12,JOY_AXIS_LEFT_X,-.75)
	check(game.pad.device==12 and game.pad.move().x<0.,"Replacement controller can claim input without restarting")
	Input.joy_connection_changed.emit(7,false)
	check(game.pad.device==12 and game.pad.move().x<0.,"Late old-device signal cannot clear the replacement")
	game.pause_play()
	game.resume_play()
	axis(game,12,JOY_AXIS_LEFT_X,.6)
	Input.joy_connection_changed.emit(12,false)
	check(game.pad.device==-1 and game.pad.move()==Vector2.ZERO,"Disconnect cleanup survives pause and resume")

func run() -> void:
	var game = await launch(0)
	game.set_physics_process(false)
	game.phase = game.Phase.LIVE
	game.fly_in = false
	await ticks(2)
	if not OS.get_cmdline_user_args().has("controller-only"):
		receive_order(game)
	if not OS.get_cmdline_user_args().has("network-only"):
		disconnect_input(game)
	current_scene.queue_free()
	await ticks(4)
	print("STARFALL_INPUT_RECOVERY_RESULT assertions=",assertions," failures=",failures)
	if not failures: print("STARFALL_INPUT_RECOVERY_PASS: assertions=",assertions)
	quit(int(failures>0))
