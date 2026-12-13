extends "bots.gd"

const Front := preload("match_menu.gd")
const HUD := preload("match_hud.gd")
const View := preload("res://scenes/characters/heroes/TrialViewmodel.tscn")
const Pad := preload("../range_pad.gd")
const KEYS := {KEY_R:0,KEY_Q:1,KEY_E:2,KEY_F:3,KEY_G:4}
const PAD_SKILLS := {JOY_BUTTON_LEFT_SHOULDER:1,JOY_BUTTON_RIGHT_SHOULDER:2,JOY_BUTTON_B:3,JOY_BUTTON_DPAD_UP:4}
enum Phase { LOBBY, READY, LIVE, PAUSE, RESULT }
var phase := Phase.LOBBY
var previous := Phase.LOBBY
var camera := Camera3D.new()
var overlay := CanvasLayer.new()
var menu: Front
var hud: HUD
var view
var pad := Pad.new()
var selection := 2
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
	pad.load_profile()
	rng.randomize()
	build_crossing()
	add_child(camera)
	camera.far = 380.
	camera.make_current()
	add_child(overlay)
	overlay.layer = 4
	menu = Front.new()
	overlay.add_child(menu)
	menu.setup(self)
	_preview(0.)

func _preview(delta: float) -> void:
	if not Display.reduced: intro += delta
	camera.position = Vector3(-11.+sin(intro*.17)*3.2,24.,33.)
	var aside := 1. if get_viewport().get_visible_rect().size.x>690. else 0.
	camera.look_at(Vector3(-16.*aside,2.,-3.))
	camera.fov = 62.

func _reset_input() -> void:
	skill = -1
	fire = false
	zoom = false
	sprint = false
	fingers.clear()
	keys.clear()
	touch_move = Vector2.ZERO
	pad.reset_device()
	if player: player.jump_buffer = 0.

func deploy() -> void:
	if phase != Phase.LOBBY: return
	menu.hide()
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
	clock = ControlClock.new()
	paint_ward(2)
	finished = false
	match_time = 0.
	message_time = 0.
	hit_time = 0.
	damage_time = 0.
	heal_time = 0.
	feed_time = 0.
	for f in fighters:
		f.kills = 0
		f.deaths = 0
		f.charge = 0.
		f.healing = 0.
		f.damage = 0.
		f.objective = 0.
		spawn(f)
	yaw = 0.
	pitch = 0.
	step = 0.
	kick = 0.
	camera.fov = 74.
	view.clear_motion()
	countdown = 3.
	phase = Phase.READY
	menu.hide()
	hud.show()
	_take_focus()
	_update_camera(0.)
	update_ward(clock,0.)
	sound("Ward")

func _take_focus() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if touch else Input.MOUSE_MODE_CAPTURED
	var focus := get_viewport().gui_get_focus_owner()
	if focus: focus.release_focus()

func pause_play() -> void:
	if phase not in [Phase.READY,Phase.LIVE]: return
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
	phase = Phase.RESULT
	fx.reset()
	for f in fighters: f.burst.clear()
	_reset_input()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.hide()
	view.hide()
	player.body.show()
	sound("Victory" if clock.winner==0 else "Defeat")
	_preview(0.)
	menu.summary(true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		pause_play()

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func request(i: int) -> void:
	if phase == Phase.LIVE and player.hp>0.:
		skill = i
		buffer = .145

func turn(v: Vector2) -> void:
	if player.hp<=0.: return
	var change := v*(.57 if zoom else 1.)
	yaw = wrapf(yaw-change.x,-PI,PI)
	pitch = clampf(pitch-change.y,-1.34,1.34)
	view.turn(change)

func _input(event: InputEvent) -> void:
	var cancel := event.is_action_pressed("ui_cancel")
	var start: bool = event is InputEventJoypadButton and event.button_index==JOY_BUTTON_START and event.pressed
	if phase in [Phase.LOBBY,Phase.RESULT,Phase.PAUSE]:
		if cancel or start:
			get_viewport().set_input_as_handled()
			if phase==Phase.PAUSE: resume_play()
			elif cancel: menu.home()
			elif phase==Phase.LOBBY: deploy()
		return
	if start or (event is InputEventKey and cancel):
		pause_play()
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		_touch_input(event)
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		pad_hints = true
		pad.packet(event)
		if event is InputEventJoypadButton and event.pressed:
			if PAD_SKILLS.has(event.button_index): request(PAD_SKILLS[event.button_index])
			if event.button_index==JOY_BUTTON_A: player.jump_buffer = .15
			if event.button_index==JOY_BUTTON_RIGHT_STICK: first_person = not first_person
	elif event is InputEventKey and not event.echo:
		pad_hints = false
		var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
		if event.pressed:
			if KEYS.has(key): request(KEYS[key])
			elif key==KEY_SPACE: player.jump_buffer = .15
			elif key==KEY_V: first_person = not first_person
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
			first_person = not first_person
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

func _pilot(delta: float) -> void:
	var look := pad.look()
	if look.length()>0.:
		turn(look*Vector2(deg_to_rad(pad.settings["Horizontal speed"]),deg_to_rad(pad.settings["Vertical speed"]))*delta)
	player.rotation.y = yaw
	var move := Vector2(float(keys.get(KEY_D,false))-float(keys.get(KEY_A,false)),
		float(keys.get(KEY_S,false))-float(keys.get(KEY_W,false)))
	move = (move+pad.move()+touch_move).limit_length()
	var walking := player.basis*Vector3(move.x,0,move.y)
	var holding: bool = fire or fingers.values().has("fire") or pad.held.get("RT",false) or keys.get(KEY_R,false)
	var slot := skill if skill>=0 else (0 if holding else -1)
	var focus: bool = zoom or pad.held.get("LT",false)
	var running: bool = (sprint or pad.held.get("LS",false) or touch_move.length()>.91) and not focus and not holding
	if slot>=0:
		var ray := direction()
		if not first_person:
			_update_camera(0.)
			var from := camera.position
			var result := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,from+ray*42.,3,[player.get_rid()]))
			var aim_at: Vector3 = result.get("position",from+ray*22.)
			ray = (aim_at-player.eye()).normalized()
		if cast(player,slot,ray,walking):
			kick = .016 if slot==0 else .024
			view.kick(slot==0,SpellLight.HUES[player.slot])
			skill = -1
		elif player.cooldown[slot] <= 0.:
			if slot==4 and player.charge<100.: notify("Ultimate  %d%%" % player.charge,.76)
			skill = -1
	buffer -= delta
	if buffer<=0.: skill = -1
	player.drive(walking*(.71 if focus else 1.),running,delta)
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
			camera.rotation.x += kick
			if player.is_on_floor(): camera.position.y += cos(step)*.023*view.local_motion.length()
	else:
		var target := camera.position+camera.basis*Vector3(.84,.82,3.85)
		var ray := PhysicsRayQueryParameters3D.create(camera.position,target,1)
		var obstacle := get_world_3d().direct_space_state.intersect_ray(ray)
		if obstacle: target = obstacle.position.lerp(camera.position,.12)
		camera.position = target
		player.body.visible = camera.position.distance_to(player.eye())>1.28

func _physics_process(delta: float) -> void:
	if phase==Phase.LOBBY:
		_preview(delta)
		return
	if phase==Phase.READY:
		countdown = maxf(0.,countdown-delta)
		if countdown<=0.:
			phase = Phase.LIVE
			notify("Capture the central ward",1.85)
			sound("Rush")
	elif phase==Phase.LIVE:
		var dead := player.hp<=0.
		simulate(delta,_pilot)
		if dead and player.hp>0.:
			yaw = 0.
			pitch = 0.
			_reset_input()
			notify("Back in play")
		if finished:
			update_ward(clock,delta)
			_finish()
			return
	else: return
	_update_camera(delta)
	update_ward(clock,delta)
	hud.refresh()
