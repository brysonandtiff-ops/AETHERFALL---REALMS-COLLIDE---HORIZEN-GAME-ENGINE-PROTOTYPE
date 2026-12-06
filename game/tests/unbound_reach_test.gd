extends SceneTree
## Native level integration and traversal; synthetic keys drive the normal player physics.
var failures := PackedStringArray()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		push_error(label)

func press(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func touch(index: int, pos: Vector2, down: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = down
	return e

func drag(index: int, pos: Vector2, rel: Vector2) -> InputEventScreenDrag:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	e.relative = rel
	return e

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := load("res://scenes/levels/realms/unbound_reach/unbound_reach.tscn") as PackedScene
	if scene == null:
		quit(1)
		return
	var level = scene.instantiate()
	root.add_child(level)
	await process_frame
	if not level.has_method("warp"):
		push_error("Startup must instantiate The Unbound Reach, not the scaffold.")
		quit(1)
		return
	await ticks(40)
	check(level.player.is_on_floor(), "Hub spawn must settle on collision")
	var screen := level.get_node("MedicalScreen") as StaticBody3D
	var screen_shape := (screen.get_child(0) as CollisionShape3D).shape as BoxShape3D
	var screen_mesh := screen.get_child(1) as MeshInstance3D
	check(screen_shape.size.is_equal_approx(Vector3(1, 2.8, 4.2)), "Medical cover retains its blockout collision")
	check(screen_mesh.mesh is ArrayMesh and screen_mesh.get_aabb().size.is_equal_approx(screen_shape.size),
			"Chamfered medical cover retains the collider's overall dimensions")
	var screen_surface := screen_mesh.material_override as ShaderMaterial
	check(screen_surface != null and screen_surface.get_shader_parameter("surface_kind") == level.Surface.ALLOY,
			"Medical cover uses the alloy surface")
	for title in ["PracticeMode","CustomDrills","QuickPortals"]:
		var legend := level.get_node_or_null(title) as Label3D
		var fits := legend != null
		if fits:
			var rows := legend.text.split("\n")
			fits = rows.size() == 2
			for row in rows:
				if row.length() > 10: fits = false
		check(fits,"Hub legend exists and uses short readable lines: "+title)
	check(absf(level.player.position.y - 28.0) < 0.2, "Hub floor elevation")
	check(level.drones.size() == 12, "Two groups of six drones")
	check(level.pods.size() == 4, "Four rescue pods")
	check(level.brawlers.size() == 4, "Four arena drills")
	var start: Vector3 = level.drones[0].position
	await ticks(10)
	check(start.distance_to(level.drones[0].position) > 0.01, "Drone movement")
	for zone in ["Arena", "Rescue", "Arch", "A", "B", "C", "D", "Hub"]:
		level.warp(zone)
		await ticks(36)
		check(level.player.is_on_floor(), "Land on " + zone)
		check(absf(level.player.position.y - level.stops[zone].y) < 0.22, "Correct deck height: " + zone)
	level.activate_pedestal(0)
	check(level.current_drill == "TARGET" and level.player.position.distance_to(level.stops.Arena)<2.0,"Practice pedestal opens arena in place")
	level._request_dash()
	check(level.dash_cooldown>0.0 and level.dash_left>0.0,"Dash starts cooldown")
	level.return_to_hub()
	check(level.current_drill=="HUB" and level.player.position.distance_to(Vector3(0,28.1,68))<1.0,"K style return restores hub")
	level.activate_pedestal(1)
	check(level.current_drill=="ESCORT" and level.courier.visible and level.courier_hp==100,"Custom drills start Warden escort")
	level.holding_use = true
	level.player.position=level.courier.position+Vector3(0,-1.2,1.0)
	await ticks(120)
	check(level.blocked>0 and level.courier_hp==100,"Warden proximity and shield block damage")
	level.holding_use = false
	level.return_to_hub()
	level.activate_pedestal(2)
	check(level.current_drill=="PORTAL" and level.player.position.distance_to(level.stops.Arena)<2.0,"Quick portal starts arena destination")
	await ticks(3)
	var first_prompt := "USE   Portal to Rescue" if level.touch_ui.visible else "E   Portal to Rescue"
	check(level.action_hint.text == first_prompt,"Arena portal prompt names the next stop")
	press(KEY_E,true)
	await ticks(3)
	press(KEY_E,false)
	check(level.player.position.distance_to(level.stops.Rescue)<2.0,"Keyboard E hops from Arena to Rescue")
	level.pad.rebind("Interact","LB")
	var interact_button := InputEventJoypadButton.new()
	interact_button.device = 42
	interact_button.button_index = JOY_BUTTON_LEFT_SHOULDER
	interact_button.pressed = true
	level._unhandled_input(interact_button)
	await ticks(3)
	interact_button.pressed = false
	level._unhandled_input(interact_button)
	check(level.player.position.distance_to(Vector3(0,28.1,68))<2.0 and level.current_drill=="PORTAL","Remapped controller Interact hops from Rescue to the Hub arrival point")
	var portal_prompt := "USE   Portal to Arena" if level.touch_ui.visible else "LB   Portal to Arena"
	check(level.action_hint.text == portal_prompt,"Hub portal prompt reflects the active input")
	level.pad_reset()
	var forced_touch := OS.get_environment("AF_FORCE_TOUCH_UI")
	OS.set_environment("AF_FORCE_TOUCH_UI","1")
	await ticks(3)
	check(level.action_hint.text == "USE   Portal to Arena","Touch portal prompt names the USE button")
	level.touch_buttons["USE"].button_down.emit()
	await ticks(3)
	level.touch_buttons["USE"].button_up.emit()
	OS.set_environment("AF_FORCE_TOUCH_UI",forced_touch)
	check(level.player.position.distance_to(level.stops.Arena)<2.0,"Touch USE hops from Hub back to Arena")
	level.warp("D")
	press(KEY_E,true)
	await ticks(3)
	press(KEY_E,false)
	check(level.player.position.distance_to(level.stops.D)<2.0,"Interact away from a portal stop does not trigger a hop")
	level.return_to_hub()
	level.activate_pedestal(2)
	check(level.player.position.distance_to(level.stops.Arena)<2.0,"Starting a fresh portal drill always begins at Arena")
	level.return_to_hub()
	level.warp("Arena")
	await ticks(10)
	press(KEY_S, true)
	await ticks(310)
	press(KEY_S, false)
	var junction: Vector3 = level.player.position
	check(junction.distance_to(Vector3(0,0,31)) < 1.4, "Walk through arena breach and across south bridge: %s" % junction)
	press(KEY_D, true)
	await ticks(365)
	press(KEY_D, false)
	await ticks(6)
	var ledge: Vector3 = level.player.position
	check(level.player.is_on_floor() and ledge.distance_to(level.stops.D)<4.0, "Climb onto D without jumping or warping: %s" % ledge)
	print("WALK_TRACE: south junction=",junction,"; southeast ledge=",ledge)
	level.warp("Arena")
	await ticks(4)
	var dummy = level.brawlers[0]
	level.camera.look_at(dummy.global_position, Vector3.UP)
	level.shoot()
	check(level.hits == 1, "Aim ray registers a real collider hit")
	level.warp("Rescue")
	for pod in level.pods:
		level.player.position = pod.position + Vector3(0, -1.0, 1.5)
		for i in range(3):
			level.interact()
		check(pod.get_meta("health",0) == 2, "Revive, heal and clamp at full")
	check(level.rescued == 4, "All four rescue interactions; repeat heals do not double count")
	level.reset_drill()
	check(level.rescued == 0 and level.hits == 0, "Repeatable drill reset")
	level.player.position.y = -50.0
	await ticks(5)
	check(level.player.position.distance_to(level.stops["Hub"]) < 2.0, "Fall recovery")
	# Touch tests use synthetic screen events in native Godot; not physical Android proof.
	for view in [Vector2(844,390),Vector2(390,844),Vector2(1024,768)]:
		level._layout_touch_controls(view)
		var inside := true
		for button in level.touch_buttons.values():
			var area := Rect2(button.position,button.size)
			if area.position.x < 0 or area.position.y < 0 or area.end.x > view.x or area.end.y > view.y:
				inside = false
		var pad := Rect2(level.touch_pad.position,level.touch_pad.size)
		if pad.position.x < 0 or pad.position.y < 0 or pad.end.x > view.x or pad.end.y > view.y: inside = false
		check(inside,"Touch actions and pad fit %dx%d viewport" % [int(view.x),int(view.y)])
	level._layout_touch_controls(root.get_visible_rect().size)
	level.warp("Arena")
	await ticks(6)
	var touch_start: Vector3 = level.player.global_position
	level._unhandled_input(touch(11,Vector2(94,605),true))
	level._unhandled_input(drag(11,Vector2(94,535),Vector2(0,-70)))
	check(level.touch_move_axis.y < -0.9,"Left finger drives virtual forward axis")
	var yaw_before: float = level.player.rotation.y
	level._unhandled_input(touch(12,Vector2(770,410),true))
	level._unhandled_input(drag(12,Vector2(810,410),Vector2(40,0)))
	check(absf(level.player.rotation.y-yaw_before) > 0.1,"Independent right finger moves camera")
	await ticks(16)
	check(level.player.global_position.distance_to(touch_start) > 0.6,"Touch movement drives real character physics")
	level._unhandled_input(touch(11,Vector2(94,535),false))
	check(level.touch_move_axis == Vector2.ZERO,"Touch release stops movement")
	level._unhandled_input(touch(12,Vector2(810,410),false))
	level.touch_buttons["FIRE"].button_down.emit()
	check(bool(level.touch_actions.get("FIRE",false)),"Touch FIRE press is held")
	var before_fire: int = level.shots
	await ticks(2)
	check(level.shots > before_fire,"Touch FIRE reaches existing raycast")
	level.touch_buttons["FIRE"].button_up.emit()
	level._unhandled_input(touch(21,Vector2(95,605),true))
	level._unhandled_input(drag(21,Vector2(160,605),Vector2(65,0)))
	level._unhandled_input(touch(22,Vector2(770,410),true))
	level.touch_actions["USE"] = true
	level.holding_use = true
	level._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(level.touch_move_axis == Vector2.ZERO and level.move_finger == -1 and level.look_finger == -1,"Background clears both touch fingers")
	check(level.touch_actions.is_empty() and not level.holding_use,"Background clears held action and GUARD")
	level._unhandled_input(touch(23,Vector2(95,605),true))
	level._unhandled_input(drag(23,Vector2(145,605),Vector2(50,0)))
	check(level.touch_move_axis.x > 0.4,"Touch movement recovers after foreground")
	level._unhandled_input(touch(23,Vector2(145,605),false))
	if failures.is_empty():
		print("UNBOUND_REACH_NATIVE_PASS: unified hub, dash, Warden shield, portal cycle on keyboard/controller/touch, walked ledge D, rescue, mobile two-finger move/look/fire, screen layout, focus safety")
	quit(0 if failures.is_empty() else 1)
