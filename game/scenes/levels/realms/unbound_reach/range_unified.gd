extends "res://scenes/levels/realms/unbound_reach/range.gd"
## AF-RANGE-002: one loaded range with drill stations and hero trials.
## Integrates behaviour from the mobile mechanics lab and Warden field lab without copying their scenes.
const CYAN_GLASS := Color(0.19,0.82,1.0,0.46)
const DRILL_TARGET := "TARGET"
const DRILL_ESCORT := "ESCORT"
const DRILL_PORTAL := "PORTAL"
const PORTAL_STOPS := ["Arena", "Rescue", "Hub"]
const HUB_ARRIVAL := Vector3(0,28.1,68)
const PORTAL_USE_DISTANCE := 6.0
const HERO_STATION := 3
var current_drill := "HUB"
var dash_cooldown := 0.0
var dash_left := 0.0
var fire_cooldown := 0.0
var escort_progress := 0.0
var courier_hp := 100
var blocked := 0
var courier: Node3D
var courier_core: Node3D
var shield_ring: Node3D
var tether: Node3D
var sentries: Array[Node3D] = []
var attack_timers := [1.25,1.85]
var show_hints := false
var holding_use := false
var revive_progress := 0.0
# Independent multitouch fingers: moving and looking must never steal one another.
const TOUCH_STICK_RADIUS := 68.0
var touch_move := Vector2.ZERO
var move_finger := -1
var look_finger := -1
var move_origin := Vector2.ZERO
var touch_ui: Control
var touch_buttons: Dictionary = {}
var touch_pad: Panel
var touch_thumb: Panel
var last_touch_view := Vector2.ZERO
var touch_actions := {}
var touch_layer: CanvasLayer
var hub_cards: Array[Node3D] = []
const TrialResult := preload("res://scripts/ui/trial_result.gd")
const Runes := preload("res://scripts/ui/runes.gd")
var result: TrialResult
var touch_layout := false
var touch_use_was_down := false
const CUFF := preload("res://assets/worlds/realms/Bracer.glb")
var wrist: Node3D
var stride_phase := 0.0
var release_kick := 0.0
var initial_tour := false
var tour_music_position := 0.
var initial_station := -1
var initial_hero: Dictionary = {}
var initial_role := ""
@onready var hero_practice = $ReachHeroPractice

func _ready() -> void:
	var sun := $Sun as DirectionalLight3D
	if Display.graphics == Display.Graphics.BALANCED:
		sun.directional_shadow_max_distance = 30.
	elif Display.graphics == Display.Graphics.PERFORMANCE:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 18.
	super._ready()
	_rebuild_hub()
	_build_training_actors()
	_build_interface()
	warp("Hub")
	_set_mode("HUB")
	if initial_tour:
		var tour := preload("reach_tour.gd").new()
		tour.name = "ReachTour"
		add_child(tour)
	elif not initial_hero.is_empty():
		hero_practice.start_trial(initial_hero, initial_role)
	elif initial_station >= 0:
		activate_pedestal(initial_station)

func _rebuild_hub() -> void:
	# Hide obsolete upright debug panels without removing the original physical pedestals.
	for child in get_children():
		if child is MeshInstance3D and str(child.name).begins_with("HoloGlass"): child.hide()
		if child is Label3D and (str(child.text).begins_with("PRACTICE MODE") or str(child.text).begins_with("CUSTOM DRILLS") or str(child.text).begins_with("QUICK PORTALS")): child.hide()
	var steel := Color("17132d")
	var edge := Color("ad763e")
	terminals.append(box("HeroTrialsConsole", Vector3.ZERO, Vector3(1.55,1.14,0.92), DARK))
	for i in range(terminals.size()):
		var c: Node3D = terminals[i]
		var z := 55.0
		var x := (i-1)*3.45
		c.position = Vector3(x,28.66,z)
		var plate := box("InlaidTerminal",Vector3(x,29.38,z-0.18),Vector3(1.7,0.13,0.95),steel,false)
		var glass := box("HoloCard",Vector3(x,30.45,z-0.47),Vector3(2.62,1.48,0.07),Color("0e0921"),true,true)
		glass.rotation_degrees.x = -11.0
		hub_cards.append(glass)
		var l := Label3D.new()
		l.name = ["PracticeMode","CustomDrills","QuickPortals","HeroTrialsSign"][i]
		# Keep each diegetic legend within its own 2.62 m wide glass card.
		l.text = ["PRACTICE\nAIM / DASH","CUSTOM\nESCORT","PORTALS\nHUB / MAP","HERO\nTRIALS"][i]
		l.font = Hall.body()
		l.font_size = 48
		l.pixel_size = 0.010
		l.outline_size = 4
		# Pale lettering stays clear on dark glass from the arrival point.
		l.modulate = Color("ffe2a5")
		l.position = glass.position + Vector3(0,0,0.085)
		l.rotation_degrees.x = -11.0
		add_child(l)
		for side in [-1.0,1.0]:
			box("PedestalCheek",Vector3(x+side*0.78,29.23,z),Vector3(0.12,0.55,1.12),edge,false)
	# Framed canopy and side ribs are freestanding, not a wall across the vista.
	for side in [-1.0,1.0]:
		for z in [55.0,64.0,69.0]:
			box("ArcaneBayRib",Vector3(side*10.25,30.55,z),Vector3(0.36,5.1,0.72),steel,false)
		box("CeilingFlank",Vector3(side*9.5,33.15,61.8),Vector3(2.3,0.4,15.2),steel,false)
		box("GlowingFlank",Vector3(side*8.15,32.94,61.8),Vector3(0.09,0.07,14.5),Color("a85ae8"),false,true)

func _build_training_actors() -> void:
	# The armour is attached separately so only the original collision body takes hits.
	for bot in brawlers:
		(bot.get_child(1) as MeshInstance3D).visible = false
	for pod in pods:
		# Keep the health-driven material on the original mesh as it changes colour.
		var core := pod.get_child(1) as MeshInstance3D
		core.scale = Vector3.ONE*.87
		core.material_override = material(GREEN)
		core.position.y = 0.46
	courier = Node3D.new()
	courier.name = "CrystalCourier"
	add_child(courier)
	courier_core = shard(Vector3.ZERO,0.62,1.45,GREEN,true)
	courier_core.reparent(courier)
	courier_core.position = Vector3.ZERO
	shield_ring = ring(Vector3.ZERO,1.75,0.11,CYAN)
	shield_ring.reparent(courier)
	shield_ring.visible = false
	tether = ring(Vector3.ZERO,7.0,0.045,GREEN)
	tether.reparent(courier)
	tether.visible = false
	for i in range(2):
		var base := box("WardenSentry",Vector3(-11+i*21,3,-5),Vector3(1.1,1.8,0.7),Color("60203e"),true)
		sentries.append(base)
		shard(base.position+Vector3(0,0.95,0),0.24,0.63,RED,true)
	wrist = CUFF.instantiate()
	wrist.name = "ForearmTool"
	camera.add_child(wrist)
	wrist.position = Vector3(.375,-.33,-.72)
	wrist.rotation = Vector3(-PI*.5,.17,0)
	for mesh in wrist.find_children("*","MeshInstance3D",true,false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	courier.visible = false

func _build_interface() -> void:
	hud.text = ""
	hud.position = Vector2(18,14)
	hud.add_theme_font_size_override("font_size",15)
	var heroes := Button.new()
	heroes.name = "HeroTrials"
	heroes.text = "HERO TRIALS"
	heroes.focus_mode = Control.FOCUS_NONE
	normal_hud.add_child(heroes)
	Display.style_button(heroes,Runes.icon("crown"),20)
	heroes.add_theme_stylebox_override("normal",Hall.panel("focus" if Display.contrast else "wine",5))
	heroes.add_theme_color_override("font_color",Color("ffdf9f"))
	heroes.add_theme_font_size_override("font_size",13)
	heroes.pressed.connect(hero_practice.open_picker)
	for line in [hud,portal_hint,control_hint,action_hint]:
		var plate := line.get_parent() as PanelContainer
		plate.set_anchors_preset(Control.PRESET_TOP_LEFT)
		line.clip_text = line != action_hint
		line.size_flags_vertical = Control.SIZE_EXPAND_FILL
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.add_theme_color_override("font_color",Color("ffdf9f"))
	action_hint.add_theme_color_override("font_color",Color("95edff"))
	action_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	touch_layer = CanvasLayer.new()
	touch_layer.name = "TouchActions"
	add_child(touch_layer)
	touch_ui = Control.new()
	touch_ui.name = "TouchLayout"
	touch_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_layer.add_child(touch_ui)
	touch_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in ["FIRE","AIM","JUMP","DASH","USE","RETURN","HINTS","TITLE"]:
		var action: String = key
		var button := Button.new()
		button.name = action
		button.text = action
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.custom_minimum_size = Vector2(78,48)
		Display.style_button(button)
		button.add_theme_font_size_override("font_size",14)
		touch_ui.add_child(button)
		touch_buttons[action] = button
		if action=="RETURN": button.pressed.connect(return_to_hub)
		elif action=="TITLE": button.pressed.connect(back_to_title)
		elif action=="HINTS": button.pressed.connect(func(): show_hints = not show_hints)
		else:
			button.button_down.connect(_press_touch.bind(action))
			button.button_up.connect(func(): touch_actions[action] = false)
	# Draw a non-intercepting pad: all finger IDs are handled by the range.
	touch_pad = Panel.new()
	touch_pad.name = "MovePad"
	touch_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_ui.add_child(touch_pad)
	var pad_style := StyleBoxFlat.new()
	pad_style.bg_color = Color("1b0c38a1")
	pad_style.border_color = Color("ca92ffcd")
	pad_style.set_border_width_all(2)
	pad_style.set_corner_radius_all(70)
	touch_pad.add_theme_stylebox_override("panel",pad_style)
	touch_thumb = Panel.new()
	touch_thumb.name = "MoveThumb"
	touch_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_ui.add_child(touch_thumb)
	var thumb_style := StyleBoxFlat.new()
	thumb_style.bg_color = Color(0.55,0.9,0.95,0.72)
	thumb_style.set_corner_radius_all(26)
	touch_thumb.add_theme_stylebox_override("panel",thumb_style)
	touch_ui.visible = DisplayServer.is_touchscreen_available() or OS.get_environment("AF_FORCE_TOUCH_UI")=="1"
	_layout_interface(get_viewport().get_visible_rect().size)

func _place(item: Control, x: float, y: float, w: float, h: float) -> void:
	item.size = Vector2(w,h)
	item.position = Vector2(x,y)

func _layout_interface(view: Vector2) -> void:
	if view.x < 320 or view.y < 320:
		return
	last_touch_view = view
	touch_layout = touch_ui.visible
	var safe := Display.inset + Vector4.ONE*10
	var w := view.x-safe.x-safe.z
	var h := view.y-safe.y-safe.w
	var right := safe.x+w
	var bottom := safe.y+h
	var narrow := w < 690
	var heroes := normal_hud.get_node("HeroTrials") as Button
	for line in [hud,portal_hint,control_hint,action_hint]:
		line.add_theme_font_size_override("font_size",13 if narrow or h < 480 else 16)
	var top := safe.y + (55 if touch_layout and narrow else 0)
	var stats_w := minf(w-139,230 if touch_layout and w < 900 else 312)
	_place(hud.get_parent(),safe.x,top,stats_w,62)
	_place(heroes,right-133,top if narrow or not touch_layout else top+57,133,48)
	if touch_layout:
		_layout_touch_controls(view)
		var context_y := top+68 if narrow else safe.y
		var context_w := w if narrow else minf(380,w-stats_w-264)
		_place(action_hint.get_parent(),safe.x if narrow else safe.x+stats_w+5,context_y,context_w,62)
		_place(control_hint.get_parent(),safe.x,context_y+68,minf(w,305),62)
	elif narrow:
		_place(action_hint.get_parent(),safe.x,top+68,w,62)
		_place(control_hint.get_parent(),safe.x,bottom-62,w,62)
		_place(portal_hint.get_parent(),safe.x,bottom-130,w,62)
	else:
		var side := minf(271,w*0.29)
		var prompt := minf(412,w-2*side-14)
		_place(action_hint.get_parent(),safe.x+(w-prompt)*.5,bottom-60,prompt,52)
		_place(control_hint.get_parent(),right-side,bottom-70,side,70)
		_place(portal_hint.get_parent(),safe.x,bottom-70,side,70)

func _layout_touch_controls(view: Vector2) -> void:
	var safe := Display.inset + Vector4.ONE*10
	var right := view.x-safe.z
	var bottom := view.y-safe.w
	var tiny := right-safe.x < 430
	for i in 3:
		_place(touch_buttons[["RETURN","HINTS","TITLE"][i]],right-78-i*84,safe.y,78,48)
	for i in 5:
		var cols := 2 if tiny else 3
		var id: String = ["FIRE","DASH","USE","JUMP","AIM"][i]
		_place(touch_buttons[id],right-78-84*(i%cols),bottom-50-56*floorf(float(i)/cols),78,50)
	_place(touch_pad,safe.x,bottom-140,140,140)
	touch_thumb.size = Vector2(40,40)
	_update_touch_thumb()

func _press_touch(action: String) -> void:
	if pad.menu or not is_physics_processing():
		return
	touch_actions[action] = true
	if action == "JUMP":
		jump_requested = true
	elif action == "DASH":
		_request_dash()
	elif action == "FIRE" and fire_cooldown <= 0.:
		fire_requested = true
		fire_cooldown = .18

func _update_touch_thumb() -> void:
	if touch_pad == null or touch_thumb == null: return
	touch_thumb.position = touch_pad.position + Vector2(50,50) + touch_move*44.0

func _clear_touch_controls() -> void:
	touch_move = Vector2.ZERO
	touch_move_axis = Vector2.ZERO
	move_finger = -1
	look_finger = -1
	_clear_movement_intent()
	dash_left = 0.
	fire_requested = false
	use_requested = false
	touch_use_was_down = false
	holding_use = false
	touch_actions.clear()
	if is_instance_valid(shield_ring): shield_ring.visible = false
	_update_touch_thumb()

func pad_reset() -> void:
	super.pad_reset()
	# Disconnect and focus loss must also release the Reach's held interactions.
	_clear_touch_controls()
	revive_progress = 0.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_clear_touch_controls()

func _process(_delta: float) -> void:
	var view := get_viewport().get_visible_rect().size
	if view != last_touch_view or touch_ui.visible != touch_layout:
		_layout_interface(view)

func _use_label() -> String:
	if is_instance_valid(touch_ui) and touch_ui.visible:
		return "USE"
	return super._use_label()

func _dash_label() -> String:
	if touch_ui.visible:
		return "DASH"
	return pad.glyph("Dash") if pad.active else "Q"

func _set_mode(mode: String) -> void:
	current_drill = mode
	courier.visible = mode == DRILL_ESCORT
	tether.visible = mode == DRILL_ESCORT
	shield_ring.visible = false
	if mode == DRILL_ESCORT:
		escort_progress = 0.0
		courier_hp = 100
		blocked = 0
		attack_timers = [1.25,1.85]
		courier.position = Vector3(-32,3.2,0)
		message("Stay within 7 m of the courier.")
	elif mode == DRILL_TARGET:
		message("Aim and fire between dashes.")

func activate_pedestal(index: int) -> void:
	match index:
		0:
			warp("Arena")
			_set_mode(DRILL_TARGET)
		1:
			warp("Arch")
			_set_mode(DRILL_ESCORT)
		2:
			_set_mode(DRILL_PORTAL)
			warp(PORTAL_STOPS[0])
		HERO_STATION:
			hero_practice.open_picker()

func terminal_prompt(index: int) -> String:
	return "Open Hero Trials" if index == HERO_STATION else super.terminal_prompt(index)

func set_roster_modal(open: bool) -> void:
	set_physics_process(not open)
	set_process_unhandled_input(not open)
	_clear_touch_controls()
	pad.reset_device()
	normal_hud.visible = not open
	settings_panel.hide()
	touch_ui.hide()
	if not open:
		camera.make_current()

func set_arena_occupied(occupied: bool) -> void:
	player.collision_layer = 0 if occupied else 1
	player.visible = not occupied
	for target in brawlers:
		(target as StaticBody3D).collision_layer = 0 if occupied else 1
		target.visible = not occupied
	if occupied:
		courier.hide()
		tether.hide()

func return_to_hub() -> void:
	_clear_touch_controls()
	_set_mode("HUB")
	warp("Hub")

func back_to_title() -> void:
	_clear_touch_controls()
	pad_reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/bootstrap/main.tscn")

func warp(zone: String) -> void:
	dash_left = 0.
	super.warp(zone)
	# Re-centre the player on the back of the deck to see all cards and the valley.
	if zone == "Hub":
		player.position = HUB_ARRIVAL
		player.rotation.y = 0.0
		pitch = -0.19
		camera.rotation.x = pitch

func _portal_destination() -> String:
	if current_drill != DRILL_PORTAL:
		return ""
	for i in range(PORTAL_STOPS.size()):
		var stop: String = PORTAL_STOPS[i]
		var arrival: Vector3 = HUB_ARRIVAL if stop == "Hub" else stops[stop]
		if player.position.distance_to(arrival) < PORTAL_USE_DISTANCE:
			# Nearby terminals and revive holds take priority over the portal.
			if nearest(terminals,3.4) < 0 and nearest(pods,3.0) < 0:
				return PORTAL_STOPS[(i+1)%PORTAL_STOPS.size()]
			return ""
	return ""

func interact() -> void:
	var index := nearest(terminals,3.4)
	if index >= 0:
		activate_pedestal(index)
		return
	var next_stop := _portal_destination()
	if not next_stop.is_empty():
		warp(next_stop)
		return
	super.interact()

func _click_pedestal(screen_pos: Vector2) -> bool:
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE: return false
	var start := camera.project_ray_origin(screen_pos)
	var ray := PhysicsRayQueryParameters3D.create(start,start+camera.project_ray_normal(screen_pos)*35.0)
	ray.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty(): return false
	var index := terminals.find(hit["collider"])
	if index < 0: index = hub_cards.find(hit["collider"])
	if index < 0: return false
	activate_pedestal(index)
	return true

func _aiming() -> bool:
	return super._aiming() or (not pad.menu and bool(touch_actions.get("AIM",false)))

func _input(event: InputEvent) -> void:
	# The GUI may consume releases when a drag ends over another control.
	if event is InputEventScreenTouch and (not event.pressed or event.canceled):
		if event.index == move_finger or event.index == look_finger:
			_release_finger(event.index)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed:
		mouse_aim = false

func _release_finger(index: int) -> void:
	if index == move_finger:
		move_finger = -1
		touch_move = Vector2.ZERO
		touch_move_axis = Vector2.ZERO
		_update_touch_thumb()
	if index == look_finger:
		look_finger = -1

func _unhandled_input(e: InputEvent) -> void:
	# Godot logical Xbox packets go through the shared remapping adapter.
	# The UI consumes its own navigation; no world action may leak from settings.
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		var was_menu: bool = pad.menu
		super._unhandled_input(e)
		# A rejected pad must not bypass the adapter through these extra actions.
		if e.device != pad.device:
			return
		if pad.menu:
			_clear_touch_controls()
			return
		if was_menu: return
		if e is InputEventJoypadButton:
			var token: String = str(pad.BUTTONS.get(e.button_index,""))
			if e.pressed and token == pad.glyph("Dash"): _request_dash()
			if e.pressed and token == pad.glyph("Hub"): return_to_hub()
			if e.pressed and token == pad.glyph("Title"): back_to_title()
		# X can be held to shield the Warden or revive allies, even if remapped.
		holding_use = bool(pad.held.get(pad.glyph("Interact"),false))
		if holding_use and (current_drill == DRILL_ESCORT or nearest(pods,3.0)>=0):
			use_requested = false
		return
	if pad.menu:
		if e is InputEventKey: super._unhandled_input(e)
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_F2:
			get_viewport().set_input_as_handled()
			hero_practice.open_picker()
			return
		match e.physical_keycode:
			KEY_K: return_to_hub(); return
			KEY_F10: back_to_title(); return
			KEY_F1: show_hints = not show_hints; return
			KEY_Q: _request_dash(); return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if _click_pedestal(e.position): return
	if e is InputEventKey and e.physical_keycode==KEY_E:
		holding_use = e.pressed
		if current_drill==DRILL_ESCORT or nearest(pods,3.0)>=0: return
	if e is InputEventScreenTouch:
		var view := get_viewport().get_visible_rect().size
		if e.pressed:
			if e.position.x < view.x*0.44 and e.position.y > view.y*0.32 and move_finger < 0:
				move_finger = e.index
				move_origin = e.position
				touch_move = Vector2.ZERO
				touch_move_axis = Vector2.ZERO
			elif e.position.x >= view.x*0.44 and look_finger < 0:
				look_finger = e.index
		else:
			_release_finger(e.index)
		return
	if e is InputEventScreenDrag:
		if e.index == move_finger:
			touch_move = ((e.position-move_origin)/TOUCH_STICK_RADIUS).limit_length(1.0)
			touch_move_axis = touch_move
			_update_touch_thumb()
		elif e.index == look_finger:
			_pointer_look(e,.0038)
		return
	super._unhandled_input(e)

func _request_dash() -> void:
	if current_drill != DRILL_TARGET or dash_cooldown>0.0: return
	dash_left = 0.23
	dash_cooldown = 2.0
	message("DASH")

func _escort_tick(dt: float) -> void:
	var nearby := player.position.distance_to(courier.position)<7.0
	if nearby: escort_progress = minf(1.0,escort_progress+dt/29.0)
	var points := [Vector3(-32,3.2,0),Vector3(-19,2,0),Vector3(0,1.3,0),Vector3(17,3,0),Vector3(33,7.2,0)]
	var f := escort_progress*4.0
	var seg := mini(int(f),3)
	courier.position = points[seg].lerp(points[seg+1],f-seg)+Vector3(0,sin(clock*2.0)*0.13,0)
	# The camera and courier share the arch at spawn. Avoid drawing through the lens.
	courier_core.visible = camera.global_position.distance_to(courier.global_position) > 1.05
	if not Display.reduced:
		courier_core.rotation.y += dt
	nearby = player.position.distance_to(courier.position)<7.0
	var defending := nearby and (holding_use or bool(touch_actions.get("USE",false)))
	shield_ring.visible = defending
	for i in range(attack_timers.size()):
		attack_timers[i] -= dt
		if attack_timers[i] <= 0.0:
			attack_timers[i] += 1.9+i*0.25
			if defending: blocked += 1
			else: courier_hp = maxi(0,courier_hp-9)
	if courier_hp <= 0 or escort_progress >= 1.0:
		_end_escort(courier_hp > 0)

func _end_escort(won: bool) -> void:
	_set_mode("ESCORT_COMPLETE" if won else "ESCORT_LOST")
	set_roster_modal(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.velocity = Vector3.ZERO
	dash_left = 0.0
	result = TrialResult.new()
	touch_layer.add_child(result)
	var summary := "Courier %d HP   ·   %d%%   ·   %d blocked" % [courier_hp,int(escort_progress*100),blocked]
	result.present(won,"Warden Escort",summary,Runes.icon("Tank"),{
		"Retry": _close_result.bind(true), "Hub": _close_result.bind(false)
	})

func _close_result(retry: bool) -> void:
	result.hide()
	result.queue_free()
	result = null
	set_roster_modal(false)
	if retry:
		activate_pedestal(1)
	else:
		return_to_hub()

func _physics_process(delta: float) -> void:
	dash_cooldown = maxf(0.0,dash_cooldown-delta)
	fire_cooldown = maxf(0.0,fire_cooldown-delta)
	var menu_open: bool = pad.menu
	if menu_open:
		dash_left = 0.
		if not touch_actions.is_empty():
			_clear_touch_controls()
	var use_down := bool(touch_actions.get("USE",false)) if not menu_open else false
	if use_down and not touch_use_was_down and current_drill != DRILL_ESCORT and nearest(pods,3.0)<0:
		use_requested = true
	touch_use_was_down = use_down
	if not menu_open and bool(touch_actions.get("FIRE",false)) and fire_cooldown<=0.0:
		fire_requested = true
		fire_cooldown = 0.18
	var prior := shots
	super._physics_process(delta)
	if shots > prior:
		release_kick = 0.065
		get_node("/root/ReachDisplay").cue("Pulse",-21.0)
	if not menu_open: _footfall(delta)
	if not Display.reduced:
		var speed := minf(1., Vector2(player.velocity.x,player.velocity.z).length()*.2)
		stride_phase += delta*(1.46+speed*8.1)
		release_kick = move_toward(release_kick,0.,delta*.39)
		wrist.position = Vector3(.375+sin(stride_phase)*speed*.019,
				-.33+cos(stride_phase*2.)*(.003+speed*.008),-.72+release_kick)
		wrist.rotation.x = -PI*.5+release_kick
	if is_instance_valid(touch_ui):
		var forced_touch := OS.get_environment("AF_FORCE_TOUCH_UI")=="1"
		touch_ui.visible = (forced_touch or (DisplayServer.is_touchscreen_available() and not pad.active)) and not pad.menu
	if dash_left > 0 and not menu_open:
		dash_left = maxf(0.0,dash_left-delta)
		var movement := Vector3(player.velocity.x,0,player.velocity.z)
		if movement.length_squared()<0.25: movement = -player.global_basis.z
		player.move_and_collide(movement.normalized()*17.0*delta)
	if current_drill == DRILL_ESCORT and not menu_open:
		_escort_tick(delta)
		if result:
			return
	var pod_id := nearest(pods,3.0)
	var use_held := holding_use or bool(touch_actions.get("USE",false))
	if pod_id>=0 and current_drill != DRILL_ESCORT and int(pods[pod_id].get_meta("health",0))<2 and use_held:
		revive_progress += delta
		if revive_progress >= 1.2:
			revive_progress = 0.0
			super.interact()
	else: revive_progress = 0.0
	if not menu_open:
		_update_drill_prompts(pod_id)

var stride_left := 2.2
var airborne := false
func _footfall(delta: float) -> void:
	var bank := get_node("/root/ReachDisplay")
	var grounded := player.is_on_floor()
	if grounded and airborne: bank.cue("StepHeavyA",-25.)
	airborne = not grounded
	if not grounded: return
	stride_left -= Vector2(player.velocity.x,player.velocity.z).length()*delta
	if stride_left<=0.:
		stride_left = 2.2
		bank.cue("StepLightA" if randf()<.5 else "StepLightB",-28.,randf_range(.94,1.06))

func _update_drill_prompts(pod_id: int) -> void:
	var touch := touch_ui.visible
	var use_label := _use_label()
	if current_drill == DRILL_ESCORT:
		hud.text = "WARDEN   ·   %d HP\n%d%% escorted   ·   %d blocked" % [courier_hp,int(escort_progress*100),blocked]
		action_hint.text = "Stay within 7 m   ·   Hold %s to shield" % use_label
		if shield_ring.visible:
			action_hint.text = "Shield active   ·   Keep holding " + use_label
	elif revive_progress > 0:
		action_hint.text = "REVIVING  %d%%" % int(100.0*revive_progress/1.2)
	elif pod_id >= 0 and int(pods[pod_id].get_meta("health",0)) < 2:
		action_hint.text = "Hold %s to revive or heal" % use_label
	elif current_drill == DRILL_PORTAL:
		var next_stop := _portal_destination()
		portal_hint.text = "PORTAL HOP\nARENA / RESCUE / HUB"
		if not next_stop.is_empty():
			action_hint.text = "%s   Portal to %s" % [use_label,next_stop]
	elif current_drill == DRILL_TARGET:
		var timer := "Ready" if dash_cooldown <= 0 else "%.1fs" % dash_cooldown
		hud.text = "AIM & DASH   ·   %s\nHits %d / %d    ·    Dash %s" % [_dash_label(),hits,shots,timer]
		if clock >= notice_until:
			action_hint.text = "Dash with %s between shots" % _dash_label()
	elif touch and action_hint.text == "USE  •  INTERACT":
		action_hint.text = "Approach a station and tap USE"
	var show_controls := not touch or show_hints
	control_hint.visible = show_controls
	control_hint.get_parent().visible = show_controls
	portal_hint.visible = not touch and normal_hud.size.x > 700
	portal_hint.get_parent().visible = portal_hint.visible
	if touch and show_hints:
		control_hint.text = "Drag left to move   ·   Right to look\nHold USE to shield or revive"
	elif show_hints:
		var hub := pad.glyph("Hub") if pad.active else "K"
		control_hint.text = "%s DASH    %s HOLD\n%s HUB    F1 HINTS" % [_dash_label(),use_label,hub]

func update_hud() -> void:
	super.update_hud()
