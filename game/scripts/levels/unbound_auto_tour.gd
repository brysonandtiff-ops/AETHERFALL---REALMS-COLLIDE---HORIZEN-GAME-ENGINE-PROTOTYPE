extends Node
## Owner-controlled, repeatable viewport inspection tour. This is a scripted demo,
## never proof that an AI or a human physically played each mechanic.
signal state_changed(is_running: bool)

const STAGES := [
	{"id":"HUB", "name":"HERO HUB / HOLOGRAPHIC CONSOLES", "seconds":7.0},
	{"id":"TARGET", "name":"TARGET AIM / FIRE / DASH", "seconds":8.0},
	{"id":"DRONES", "name":"MOVING DRONE TRACKS", "seconds":6.0},
	{"id":"ESCORT", "name":"WARDEN ESCORT / SHIELD", "seconds":8.0},
	{"id":"PORTAL_A", "name":"PORTAL / ARENA", "seconds":5.0},
	{"id":"PORTAL_B", "name":"PORTAL / RESCUE DECK", "seconds":5.0},
	{"id":"SUPPORT", "name":"SUPPORT / REVIVE & HEAL", "seconds":7.0},
	{"id":"TOUCH", "name":"PHONE / TABLET TOUCH HUD", "seconds":7.0},
	{"id":"SNIPER_A", "name":"LONG RANGE PERCH A", "seconds":5.0},
	{"id":"SNIPER_B", "name":"LONG RANGE PERCH B", "seconds":5.0},
	{"id":"SNIPER_C", "name":"LONG RANGE PERCH C", "seconds":5.0},
	{"id":"SNIPER_D", "name":"LONG RANGE PERCH D", "seconds":5.0},
	{"id":"ARCH", "name":"ARCH / FLANK ROUTE", "seconds":5.0},
	{"id":"SETTINGS", "name":"XBOX / CONTROLLER SETTINGS", "seconds":8.0},
	{"id":"RETURN", "name":"RETURN / HERO HUB", "seconds":5.0}
]
var level: Node3D
var running := false
var preview_touch_ui := false
var index := -1
var elapsed := 0.0
var loops := 0
var actions := {}
var opened_settings := false

func bind_level(game_level: Node3D) -> void:
	level = game_level

func title() -> String:
	if index < 0 or index >= STAGES.size(): return "READY FOR INSPECTION"
	return str(STAGES[index]["name"])

func remaining() -> int:
	if index < 0 or index >= STAGES.size(): return 0
	return ceili(maxf(0.0,float(STAGES[index]["seconds"])-elapsed))

func start() -> void:
	if running or not is_instance_valid(level): return
	if level.pad.menu: level.pad.cancel_menu()
	level._clear_touch_controls()
	level.pad_reset()
	level.cinematic_mode = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	running = true
	preview_touch_ui = false
	index = -1
	loops = 0
	advance()
	state_changed.emit(true)

func stop() -> void:
	if not running: return
	running = false
	preview_touch_ui = false
	if is_instance_valid(level):
		if opened_settings and level.pad.menu: level.pad.cancel_menu()
		opened_settings = false
		level.cinematic_mode = false
		level._clear_touch_controls()
		level.holding_use = false
		level.fire_requested = false
		level.use_requested = false
		level.jump_requested = false
		level.dash_left = 0.0
		level.player.velocity = Vector3.ZERO
		level.pad_reset()
		# Continue manually from the current inspection location, not a new spawn.
		var forward: Vector3 = -level.camera.global_basis.z
		level.player.rotation.y = atan2(-forward.x,-forward.z)
		level.camera.rotation.y = 0.0
		level.camera.rotation.z = 0.0
		level.pitch = clampf(level.camera.rotation.x,-1.42,1.42)
	state_changed.emit(false)

func advance() -> void:
	if not running or not is_instance_valid(level): return
	if opened_settings:
		if level.pad.menu: level.pad.cancel_menu()
		opened_settings = false
	level.holding_use = false
	level.touch_actions.clear()
	preview_touch_ui = false
	index += 1
	if index >= STAGES.size():
		index = 0
		loops += 1
	elapsed = 0.0
	actions.clear()
	enter_stage(str(STAGES[index]["id"]))
	state_changed.emit(true)

func _once(key: String, seconds: float) -> bool:
	if elapsed < seconds or actions.has(key): return false
	actions[key] = true
	return true

func enter_stage(id: String) -> void:
	match id:
		"HUB","RETURN":
			level.return_to_hub()
		"TARGET":
			level.activate_pedestal(0)
			level.player.position = Vector3(0.0,0.12,6.0)
		"DRONES":
			level.warp("A")
		"ESCORT":
			level.activate_pedestal(1)
			level.player.position = level.courier.position+Vector3(0.0,-1.0,2.2)
			level.holding_use = true
		"PORTAL_A":
			level.portal_index = 0
			level.activate_pedestal(2)
		"PORTAL_B":
			level.activate_pedestal(2)
		"SUPPORT":
			level.warp("Rescue")
			var pod: Node3D = level.pods[0]
			level.player.position = pod.position+Vector3(0.0,-1.0,2.0)
			level.holding_use = true
		"TOUCH":
			level.return_to_hub()
			preview_touch_ui = true
		"SNIPER_A": level.warp("A")
		"SNIPER_B": level.warp("B")
		"SNIPER_C": level.warp("C")
		"SNIPER_D": level.warp("D")
		"ARCH": level.warp("Arch")
		"SETTINGS":
			level.return_to_hub()
			level.pad.snapshot = {
				"binds":level.pad.binds.duplicate(),
				"settings":level.pad.settings.duplicate(),
				"preset":level.pad.preset
			}
			level.pad.set_menu(true)
			opened_settings = true

func _look_at(world_point: Vector3, subtle_pan: float = 0.5) -> void:
	if not is_instance_valid(level.camera): return
	var aim := world_point + Vector3(sinf(elapsed*0.42)*subtle_pan,sinf(elapsed*0.28)*0.19,0.0)
	if level.camera.global_position.distance_squared_to(aim) < 0.35: return
	level.camera.look_at(aim,Vector3.UP)
	level.pitch = clampf(level.camera.rotation.x,-1.42,1.42)

func _physics_process(delta: float) -> void:
	if not running or not is_instance_valid(level): return
	elapsed += delta
	if elapsed >= float(STAGES[index]["seconds"]):
		advance()
		return
	match str(STAGES[index]["id"]):
		"HUB","RETURN","TOUCH":
			_look_at(Vector3(0.0,29.9,55.0),0.9)
		"TARGET":
			var dummy: Node3D = level.brawlers[0]
			_look_at(dummy.global_position,0.0)
			if _once("fire",1.7): level.shoot()
			if _once("dash",3.1): level._request_dash()
			if _once("second_fire",5.0): level.shoot()
			if elapsed > 0.8 and elapsed < 3.0: level.camera.fov = 58.0
		"DRONES":
			var drone: Node3D = level.drones[0]
			_look_at(drone.global_position,0.0)
		"ESCORT":
			_look_at(level.courier.global_position+Vector3.UP*0.65,0.3)
		"PORTAL_A":
			_look_at(Vector3(0.0,10.0,-85.0),1.0)
		"PORTAL_B":
			_look_at(Vector3(30.0,7.0,-4.0),1.3)
		"SUPPORT":
			var pod: Node3D = level.pods[0]
			_look_at(pod.global_position+Vector3.UP*0.55,0.0)
		"SNIPER_A","SNIPER_B","SNIPER_C","SNIPER_D","ARCH":
			_look_at(Vector3(0.0,2.8,0.0),2.3)
		"SETTINGS":
			pass
