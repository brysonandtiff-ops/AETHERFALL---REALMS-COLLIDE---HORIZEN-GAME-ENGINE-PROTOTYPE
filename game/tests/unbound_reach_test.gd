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
	var scene := load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene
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
	var foliage_node := level.get_node_or_null("RangeEnvironmentDetail") as Node
	check(foliage_node != null,"Decorative cliffside dressing is mounted")
	if foliage_node != null:
		var foliage_batches := 0
		var foliage_total := 0
		for node in foliage_node.get_children():
			if node is MultiMeshInstance3D and str(node.name).begins_with("CliffFoliageBatch_"):
				foliage_batches += 1
				foliage_total += node.multimesh.instance_count
				check(node.multimesh.mesh != null,"Each foliage batch has renderable leaf geometry")
		check(foliage_batches==2 and foliage_total==96,"96 original rim foliage tufts are retained in two batched draw nodes")

	var vista := level.get_node_or_null("CitadelVista") as Node3D
	check(vista != null,"Distant citadel is mounted in the real range scene")
	if vista != null:
		check(vista.get("part_count") >= 40,"Tiered citadel uses marble columns and crowns instead of single cones")
		check(vista.get("replaced_cones") > 0,"Legacy distant cone silhouettes are hidden")
		var collision_found := false
		var rendered_batches := 0
		for n in vista.get_children():
			if n is MeshInstance3D and str(n.name).begins_with("CitadelBatch_"):
				rendered_batches += 1
				check(n.mesh != null and n.mesh.get_surface_count()>0,"Each citadel batch has a real renderable surface")
			if n is CollisionObject3D or n is CollisionShape3D: collision_found = true
		check(vista.get("batch_count") == rendered_batches and rendered_batches <= 7 and rendered_batches > 0,"Citadel materials are joined into at most seven actual draw surfaces")
		check(vista.get("part_count") >= 40 and rendered_batches < vista.get("part_count"),"Citadel preserves component geometry while reducing render nodes")
		check(not collision_found,"The visual citadel adds no collision or invisible gameplay obstacles")

	for title in ["PracticeMode","CustomDrills","QuickPortals"]:
		var legend := level.get_node_or_null(title) as Label3D
		var fits := legend != null
		if fits:
			var rows := legend.text.split("\n")
			fits = rows.size() == 2
			for row in rows:
				if row.length() > 10: fits = false
		check(fits,"Hub legend exists and uses short readable lines: "+title)
	check(level.hub_cards.size()==3,"Three separately targetable physical holograms")
	for pane in level.hub_cards:
		var surface := pane.get_child(1) as MeshInstance3D
		var mat := surface.material_override as StandardMaterial3D
		check(mat!=null and mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA and mat.albedo_color.a<0.4,"Holo card allows unobstructed valley context")
		check(pane is StaticBody3D and pane.get_child(0) is CollisionShape3D,"Holo click ray keeps solid hit target")
	var dark_panels := 0
	for child in level.get_children():
		if str(child.name).begins_with("DeckAlloyPanel_"): dark_panels += 1
	check(dark_panels==6,"Six small metallic deck panels are present, without replacing original floor collision")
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
	# Finish state is two-stage: courier reaching Rescue is not an automatic win.
	level.escort_progress = 0.999
	level.courier.position = level.RESCUE_GATE_POSITION
	level.player.position = Vector3(33,6.1,0)
	level.attack_timers = [1000.0,1000.0]
	await ticks(12)
	check(level.current_drill=="ESCORT" and level.escort_progress>=1.0 and level.gate_progress==0.0,"Rescue arrival waits for deliberate E hold")
	level.holding_use = true
	await ticks(85)
	check(level.current_drill=="ESCORT_COMPLETE" and level.gate_progress>=1.0,"Sustained close-range guard finishes RESCUE / 01")
	level.holding_use = false
	level.return_to_hub()
	level.activate_pedestal(1)
	check(level.current_drill=="ESCORT" and level.gate_progress==0.0 and level.escort_progress==0.0 and level.courier_hp==100,"Hub re-entry resets the completed Warden drill")
	level.courier_hp = 9
	level.attack_timers = [0.0,1000.0]
	level.player.position = Vector3(0,0.1,0)
	await ticks(3)
	check(level.current_drill=="ESCORT_LOST" and level.courier_hp==0,"Unshielded sentry damage ends the courier trial")
	level.return_to_hub()
	level.activate_pedestal(1)
	check(level.current_drill=="ESCORT" and level.courier_hp==100 and level.escort_progress==0.0,"Failed Warden trial restarts cleanly without scene reload")
	level.return_to_hub()
	level.activate_pedestal(2)
	check(level.current_drill=="PORTAL" and level.player.position.distance_to(level.stops.Arena)<2.0,"Quick portal starts arena destination")
	level.interact()
	check(level.player.position.distance_to(level.stops.Rescue)<2.0,"E portal hop travels from Arena to Rescue")
	level.interact()
	check(level.player.position.distance_to(level.stops.Hub)<2.0,"E portal hop travels from Rescue to Hub")
	level.interact()
	check(level.player.position.distance_to(level.stops.Arena)<2.0,"E portal hop travels from Hub back to Arena")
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
		print("UNBOUND_REACH_NATIVE_PASS: unified hub, dash, Warden shield, portal, walked ledge D, rescue, courier gate win/loss/reset, mobile two-finger move/look/fire, screen layout, focus safety")
	quit(0 if failures.is_empty() else 1)
