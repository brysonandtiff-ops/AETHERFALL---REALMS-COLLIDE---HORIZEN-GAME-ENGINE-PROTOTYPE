extends "bots.gd"

const Front := preload("match_menu.gd")
const HUD := preload("match_hud.gd")
const View := preload("res://scenes/characters/heroes/TrialViewmodel.tscn")
const Pad := preload("../range_pad.gd")
const KEYS := {KEY_R:0,KEY_Q:1,KEY_E:2,KEY_F:3,KEY_G:4}
const ACTIONS := ["Fire","Skill1","Skill2","Skill3","Ultimate","Jump","Aim","Sprint","View","Call"]
var controls := {}
var landing := 0.
var shoulder_distance := 1.
var lean := 0.

# Keep shared actions on the user's bindings. A skill displaced by a saved
# binding takes the vacated button, including Bumper Jumper's LB/A swap.
func configure_pad() -> void:
	controls = {"Fire":"RT","Skill1":"LB","Skill2":"RB","Skill3":"B","Ultimate":"D-up","Jump":"A","Aim":"LT","Sprint":"LS","View":"RS","Call":"X"}
	for action in ["Jump","Aim","Sprint","Fire"]:
		var button: String = pad.glyph(action)
		var prior = controls.find_key(button)
		if prior != null: controls[prior] = controls[action]
		controls[action] = button

func pad_skill(i: int) -> String:
	return controls[ACTIONS[i]]

func switch_camera() -> void:
	first_person = not first_person
	shoulder_distance = 1.
	landing = 0.
	kick = 0.
	lean = 0.
	view.clear_motion()

enum Phase { LOBBY, READY, LIVE, PAUSE, RESULT }
var records := preload("record.gd").new()
var local_menu := false
var fly_in := false
var outro := 0.
var phase := Phase.LOBBY
var previous := Phase.LOBBY
var camera := Camera3D.new()
var overlay := CanvasLayer.new()
var menu: Front
var hud: HUD
var view
var pad := Pad.new()
static var next_choice := -1
static var next_level := 1
var selection := 2

func swap_arena() -> void:
	if room.peer or phase!=Phase.LOBBY: return
	next_choice = selection
	next_level = difficulty
	get_tree().change_scene_to_file(PATHS[1-arena])

var countdown := 3.
var yaw := 0.
var pitch := 0.
var first_person := true
var fire := false
var zoom := false
var sprint := false
var pad_hints := false
var skill := -1
var buffer := 0.
var step := 0.
var kick := 0.
var intro := 0.
var keys := {}
var fingers := {}
var drag_start := Vector2.ZERO
var touch_move := Vector2.ZERO
var touch := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	touch = DisplayServer.is_touchscreen_available() or OS.get_environment("AF_FORCE_TOUCH_UI")=="1"
	if next_choice>=0:
		selection = next_choice
		difficulty = next_level
		next_choice = -1
	pad.load_profile()
	configure_pad()
	Input.joy_connection_changed.connect(_pad_connection)
	rng.randomize()
	build_crossing()
	add_child(preload("procession.gd").new())
	add_child(camera)
	camera.far = 380.
	camera.make_current()
	add_child(overlay)
	overlay.layer = 4
	menu = Front.new()
	overlay.add_child(menu)
	if get_tree().get_script()==null: records.open()
	room.game = self
	menu.setup(self)
	_preview(0.)

# The chosen hero stands in front of the lobby camera, lit in the arena itself.
var showcase: Node3D
var showcase_id := -1

func _showcase(delta: float) -> void:
	var view_size := get_viewport().get_visible_rect().size
	if DisplayServer.get_name()=="headless" or view_size.x<900.:
		if showcase: showcase.hide()
		return
	if not showcase:
		showcase = Node3D.new()
		camera.add_child(showcase)
		var glow := OmniLight3D.new()
		glow.position = Vector3(-1.4,2.6,2.4)
		glow.light_color = Color("ffe9d2")
		glow.light_energy = 2.6
		glow.omni_range = 7.
		showcase.add_child(glow)
	showcase.show()
	showcase.position = Vector3(2.35*minf(view_size.aspect()/1.778,1.2),-1.5,-5.2)
	if showcase_id!=selection:
		showcase_id = selection
		if showcase.has_node("Model"): showcase.get_node("Model").free()
		var model: Node3D = load(Fighter.Catalog.model_path(Fighter.entry(selection))).instantiate()
		var holder := Node3D.new()
		holder.name = "Model"
		showcase.add_child(holder)
		holder.add_child(model)
		Fighter.Finish.apply(model)
		var bounds := Fighter.Bounds.of(model,model.transform.affine_inverse())
		model.scale = Vector3.ONE*(2.75/maxf(maxf(bounds.size.y,bounds.size.x*.72),.1))
		var mid := bounds.get_center()
		model.position = -(model.basis*Vector3(mid.x,bounds.position.y,mid.z))
		holder.rotation.y = -.38
		Display.animate_preview(model)
	if not Display.reduced: showcase.get_node("Model").rotation.y = -.38+sin(intro*.55)*.22

func _preview(delta: float) -> void:
	if not Display.reduced: intro += delta
	camera.position = Vector3(-11.+sin(intro*.17)*3.2,29. if arena else 24.,42. if arena else 33.)
	var aside := 1. if get_viewport().get_visible_rect().size.x>690. else 0.
	camera.look_at(Vector3(-16.*aside,2.,-3.))
	camera.fov = 62.
	_showcase(delta)

func _reset_input() -> void:
	skill = -1
	buffer = 0.
	fire = false
	zoom = false
	sprint = false
	fingers.clear()
	keys.clear()
	touch_move = Vector2.ZERO
	pad.reset_device()
	if player: player.jump_buffer = 0.

func _pad_connection(id: int, connected: bool) -> void:
	if connected or id!=pad.device: return
	pad.reset_device()
	pad_hints = false
	skill = -1
	buffer = 0.
	if player: player.jump_buffer = 0.

func deploy() -> void:
	if phase != Phase.LOBBY: return
	menu.hide()
	if showcase:
		showcase.queue_free()
		showcase = null
	build_teams(selection)
	view = View.instantiate()
	overlay.add_child(view)
	player.arms = view.mount(Fighter.view_model(selection))
	hud = HUD.new()
	overlay.add_child(hud)
	hud.setup(self)
	overlay.move_child(menu,-1)
	begin()

func begin() -> void:
	_reset_input()
	fx.reset()
	clear_feedback()
	recap = ""
	killer = ""
	landing = 0.
	lean = 0.
	shoulder_distance = 1.
	clock = ControlClock.new()
	paint_ward(2)
	fields.clear()
	records.saved = false
	finished = false
	next_ultimate.fill(0.)
	match_time = 0.
	message_time = 0.
	hit_time = 0.
	damage_time = 0.
	heal_time = 0.
	feed_time = 0.
	for f in fighters:
		f.kills = 0
		f.mitigated = 0.
		f.assists = 0
		f.captures = 0
		f.recoveries = 0
		f.deaths = 0
		f.charge = 0.
		f.healing = 0.
		f.damage = 0.
		f.objective = 0.
		spawn(f)
	yaw = PI if player.team else 0.
	pitch = 0.
	step = 0.
	kick = 0.
	camera.fov = 74.
	view.clear_motion()
	countdown = 3.
	fly_in = not Display.reduced
	outro = 0.
	phase = Phase.READY
	menu.hide()
	hud.show()
	_take_focus()
	_update_camera(0.)
	update_ward(clock,0.)
	room.begin()
	sound("Ward")

func _take_focus() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if touch else Input.MOUSE_MODE_CAPTURED
	var focus := get_viewport().gui_get_focus_owner()
	if focus: focus.release_focus()

func pause_play() -> void:
	if phase not in [Phase.READY,Phase.LIVE]: return
	if room.in_game:
		local_menu = true
		_reset_input()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.hide()
		menu.summary(false)
		return
	previous = phase
	phase = Phase.PAUSE
	_reset_input()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.hide()
	view.hide()
	for f in fighters:
		f.motion.pause()
		f.burst.process_mode = Node.PROCESS_MODE_DISABLED
	player.arms.pause()
	fx.process_mode = Node.PROCESS_MODE_DISABLED
	menu.summary(false)

func resume_play() -> void:
	if local_menu:
		local_menu = false
		menu.hide()
		hud.show()
		_take_focus()
		return
	if phase!=Phase.PAUSE: return
	phase = previous
	menu.hide()
	hud.show()
	fx.process_mode = Node.PROCESS_MODE_INHERIT
	for f in fighters:
		f.burst.process_mode = Node.PROCESS_MODE_INHERIT
		if f.motion.assigned_animation: f.motion.play()
	if player.arms.assigned_animation: player.arms.play()
	_take_focus()

func _finish() -> void:
	local_menu = false
	phase = Phase.RESULT
	records.result(player,clock.winner==player.team)
	fx.reset()
	for f in fighters:
		f.burst.clear()
		if f.team==clock.winner and f.hp>0.: f.celebrate()
	_reset_input()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.hide()
	view.hide()
	player.body.show()
	sound("Victory" if clock.winner==player.team else "Defeat")
	outro = 0.
	_fanfare(0.)
	menu.summary(true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		pause_play()

func _exit_tree() -> void:
	room.close()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func request(i: int) -> void:
	if phase == Phase.LIVE and player.hp>0.:
		skill = i
		buffer = .145

func _call() -> void:
	if phase==Phase.LIVE and player.hp>0.: call_focus(aim_ray())

func turn(v: Vector2) -> void:
	if player.hp<=0.: return
	var change := v*(.57 if zoom else 1.)
	yaw = wrapf(yaw-change.x,-PI,PI)
	pitch = clampf(pitch-change.y,-1.34,1.34)
	view.turn(change)

func _input(event: InputEvent) -> void:
	var cancel := event.is_action_pressed("ui_cancel")
	var start: bool = event is InputEventJoypadButton and event.button_index==JOY_BUTTON_START and event.pressed
	if local_menu or phase in [Phase.LOBBY,Phase.RESULT,Phase.PAUSE]:
		if cancel or start:
			get_viewport().set_input_as_handled()
			if phase==Phase.PAUSE or local_menu: resume_play()
			elif cancel: menu.home()
			elif phase==Phase.LOBBY: room.confirm()
		return
	if phase==Phase.READY and fly_in and (event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed and not hud.pause_rect.has_point(event.position))):
		fly_in = false
		_update_camera(0.)
		get_viewport().set_input_as_handled()
		return
	if start or (event is InputEventKey and cancel):
		pause_play()
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		_touch_input(event)
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		pad_hints = true
		var button := ""
		if event is InputEventJoypadButton: button = Pad.BUTTONS.get(event.button_index,"")
		elif event.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
			button = "LT" if event.axis==JOY_AXIS_TRIGGER_LEFT else "RT"
		var down: bool = pad.held.get(button,false)
		pad.packet(event)
		if event.device==pad.device and not down and pad.held.get(button,false):
			var action = controls.find_key(button)
			if action=="Jump": player.jump_buffer = .15
			elif action=="View": switch_camera()
			elif action=="Call": _call()
			elif action != null and ACTIONS.find(action)<5: request(ACTIONS.find(action))
	elif event is InputEventKey and not event.echo:
		pad_hints = false
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if event.pressed:
			if KEYS.has(key): request(KEYS[key])
			elif key==KEY_SPACE: player.jump_buffer = .15
			elif key==KEY_V: switch_camera()
			elif key==KEY_C: _call()
		if key in [KEY_W,KEY_S,KEY_A,KEY_D,KEY_R]: keys[key] = event.pressed
		if key==KEY_SHIFT: sprint = event.pressed
	elif event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		pad_hints = false
		turn(Display.look_delta(event,.0024))
	elif event is InputEventMouseButton and event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED and not touch:
				_take_focus()
			else:
				fire = event.pressed
				if fire: request(0)
		if event.button_index == MOUSE_BUTTON_RIGHT: zoom = event.pressed
		if event.button_index == MOUSE_BUTTON_MIDDLE and event.pressed: _call()
	else: return
	get_viewport().set_input_as_handled()

func _touch_input(event: InputEvent) -> void:
	touch = true
	if event is InputEventScreenTouch:
		if not event.pressed or event.canceled:
			if fingers.get(event.index)=="move": touch_move = Vector2.ZERO
			fingers.erase(event.index)
			return
		var p: Vector2 = event.position
		if hud.pause_rect.has_point(p):
			pause_play()
			return
		if hud.view_rect.has_point(p):
			switch_camera()
			return
		if hud.call_rect.has_point(p):
			_call()
			return
		if hud.jump_rect.has_point(p):
			player.jump_buffer = .15
			return
		for i in hud.skills.size():
			if hud.skills[i].get_rect().has_point(p):
				request(i)
				if i==0: fingers[event.index] = "fire"
				return
		if p.x<hud.size.x*.44 and not fingers.values().has("move"):
			drag_start = p
			fingers[event.index] = "move"
		elif not fingers.values().has("look"):
			fingers[event.index] = "look"
	else:
		match fingers.get(event.index,""):
			"move": touch_move = ((event.position-drag_start)/55.).limit_length()
			"look","fire": turn(Display.look_delta(event,.004))

func direction() -> Vector3:
	return -Basis.from_euler(Vector3(pitch,yaw,0)).z

# The HUD and the cast both resolve the shoulder parallax from the eye.
# Final line-of-sight validation always starts at the fighter, even at a corner.
func aim_ray() -> Vector3:
	if first_person: return direction()
	var origin := camera.position
	var forward := -camera.basis.z
	var ray := PhysicsRayQueryParameters3D.create(origin,origin+forward*42.,3,[player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var point: Vector3 = hit.get("position",origin+forward*42.)
	if (point-player.eye()).dot(forward)<=0.: return forward
	return (point-player.eye()).normalized()

func _pilot(delta: float) -> void:
	var look := pad.look()
	if pad.aiming(): look *= float(pad.settings["ADS multiplier"])
	if look.length()>0.:
		turn(look*Vector2(deg_to_rad(pad.settings["Horizontal speed"]),deg_to_rad(pad.settings["Vertical speed"]))*delta)
	player.rotation.y = yaw
	var move := Vector2(float(keys.get(KEY_D,false))-float(keys.get(KEY_A,false)),
		float(keys.get(KEY_S,false))-float(keys.get(KEY_W,false)))
	move = (move+pad.move()+touch_move).limit_length()
	var walking := player.basis*Vector3(move.x,0,move.y)
	var holding: bool = fire or fingers.values().has("fire") or pad.held.get(controls.Fire,false) or keys.get(KEY_R,false)
	var slot := skill if skill>=0 else (0 if holding else -1)
	var focus: bool = zoom or pad.aiming()
	var running: bool = (sprint or pad.running() or touch_move.length()>.91) and not focus and not holding
	if room.guest():
		if not first_person: _update_camera(0.)
		room.input(walking,aim_ray(),running,focus,holding,skill,player.jump_buffer>0. and player.grace>0.)
		skill = -1
	elif slot>=0:
		if not first_person: _update_camera(0.)
		var ray := aim_ray()
		if cast(player,slot,ray,walking):
			kick = .016 if slot==0 else .024
			view.kick(slot==0,SpellLight.HUES[player.slot])
			skill = -1
		elif player.cooldown[slot] <= 0.:
			if slot==4 and player.charge<100.: notify("Ultimate  %d%%" % player.charge,.76)
			skill = -1
	buffer -= delta
	if buffer<=0.: skill = -1
	var impact := -player.velocity.y
	player.drive(walking*(.71 if focus else 1.),running,delta)
	if player.is_on_floor() and impact>3.:
		landing = minf(impact*.009,.105)
		get_node("/root/ReachDisplay").cue("Rush",-29.,.56)
	landing = move_toward(landing,0.,delta*.48)
	lean = lerpf(lean,move.x*(.005 if focus else .015),1.-exp(-delta*12.))
	var pace := Vector2(player.velocity.x,player.velocity.z).length()
	step += delta*pace*1.7
	var local := player.basis.inverse()*player.get_real_velocity()
	view.local_motion = Vector2(local.x,local.z).limit_length(7.)/7.
	var fov := 55. if focus else (81. if running and pace>5. else 74.)
	camera.fov = lerpf(camera.fov,74. if Display.reduced else fov,1.-exp(-delta*11.))

func _update_camera(delta: float) -> void:
	var alive := player.hp>0.
	view.visible = first_person and alive
	player.body.visible = not first_person
	if not alive:
		camera.position = Vector3(-6,12,14)
		camera.look_at(Vector3.ZERO)
		return
	kick = move_toward(kick,0.,delta*.15)
	camera.position = player.eye()
	camera.rotation = Vector3(pitch,yaw,0.)
	if first_person:
		if not Display.reduced:
			camera.rotation += stage.offset()
			camera.rotation.z -= lean
			camera.position.y -= landing
			if player.is_on_floor(): camera.position.y += cos(step)*.023*view.local_motion.length()
	else:
		var target := camera.position+camera.basis*Vector3(.84,.82,3.85)
		var ray := PhysicsRayQueryParameters3D.create(camera.position,target,1)
		var obstacle := get_world_3d().direct_space_state.intersect_ray(ray)
		var safe := 1.
		if obstacle: safe = maxf(0.,camera.position.distance_to(obstacle.position)-.25)/camera.position.distance_to(target)
		shoulder_distance = minf(safe,move_toward(shoulder_distance,1.,delta*3.4))
		camera.position = camera.position.lerp(target,shoulder_distance)
		player.body.visible = camera.position.distance_to(player.eye())>1.28

func _arrival() -> void:
	# Spend only the first two seconds of the existing countdown on the fly-in.
	var t := smoothstep(1.,3.,countdown)
	if t<=0.:
		fly_in = false
		return
	var start := player.eye()
	var side := signf(start.z)
	var sky := Vector3(8.*side,13.,side*13.)
	camera.position = start.lerp(sky,t)+Vector3(0.,sin(t*PI)*2.,0.)
	var face := camera.quaternion
	camera.look_at(Vector3.UP*1.6)
	camera.quaternion = face.slerp(camera.quaternion,t)
	camera.fov = 74.-t*16.
	view.hide()
	player.body.show()

func _fanfare(delta: float) -> void:
	if not Display.reduced: outro += delta
	var a := (1. if clock.winner==player.team else -1.)*(.65+.16*sin(outro*.43))
	camera.position = Vector3(sin(a)*16.,7.7+1.7*exp(-outro),cos(a)*16.)
	camera.look_at(Vector3(-4.,1.2,2.))
	camera.fov = 52.

func _physics_process(delta: float) -> void:
	room.pump()
	if not is_inside_tree(): return
	if phase==Phase.RESULT:
		_fanfare(delta)
		return
	if phase==Phase.LOBBY:
		_preview(delta)
		return
	if room.guest() and room.in_game:
		if phase==Phase.LIVE and player.hp>0.: _pilot(delta)
		room.interpolate(delta)
		fx.advance(delta)
		hit_time -= delta
		damage_time -= delta
		heal_time -= delta
		message_time -= delta
		age_feedback(delta)
	elif phase==Phase.READY:
		countdown = maxf(0.,countdown-delta)
		if countdown<=0.:
			phase = Phase.LIVE
			notify("Capture the central ward",1.85)
			sound("Rush")
	elif phase==Phase.LIVE:
		var dead := player.hp<=0.
		simulate(delta,_pilot)
		if dead and player.hp>0.:
			yaw = PI if player.team else 0.
			pitch = 0.
			_reset_input()
			notify("Back in play")
		if finished:
			update_ward(clock,delta)
			room.broadcast(true)
			_finish()
			return
	else: return
	room.broadcast()
	_update_camera(delta)
	if phase==Phase.READY and fly_in: _arrival()
	update_ward(clock,delta)
	hud.refresh()
