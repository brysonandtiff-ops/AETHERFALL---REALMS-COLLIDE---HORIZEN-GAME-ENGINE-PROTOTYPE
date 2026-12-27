extends "battle.gd"
## Route following is independent of target selection. Bots can cover a teammate
## while rotating to a new angle without ever steering across empty air.
var next_ultimate := [0.,0.]

func _urgent(f: Fighter) -> bool:
	return clock.overtime or clock.remaining<12. or clock.points[1-f.team]>=94.

# Wait for a wave only at home, never abandon a live contest.
func _regroup(f: Fighter) -> bool:
	if _urgent(f) or f.position.distance_to(home(f.team))>5.: return false
	for ally in fighters:
		if ally.team==f.team and ally!=f and ally.life>0. and ally.life<1.55: return true
	return false

func _objective_move(f: Fighter, enemy: Fighter) -> Vector3:
	if _regroup(f): return Vector3.ZERO
	var p := f.position*Vector3(1,0,1)
	while f.route_index < f.route.size():
		var dest := f.route[f.route_index]
		var offset := dest*Vector3(1,0,1)-p
		if offset.length() > 1.15:
			return offset.normalized()
		f.route_index += 1
	var z := 1. if f.team==0 else -1.
	var goal := Vector3(0,0,z)
	var phase := match_time*1.12+f.slot
	if f.role=="Support":
		goal = Vector3(sin(phase)*2.75,0,3.15*z)
	elif f.slot in [1,2]:
		goal = Vector3(cos(phase)*3.65,0,sin(phase*.75)*1.92)
	elif enemy:
		var threat := enemy.position*Vector3(1,0,1)
		goal = (threat+Vector3(sin(phase)*1.1,0,z*1.45)).limit_length(4.25)
	var escort := aid_target(f,false)
	if escort and f.role=="Tank" and escort.health_ratio()<.55 and enemy:
		# Interpose the tank while keeping a foot on the objective.
		goal = (escort.position.lerp(enemy.position,.42)*Vector3(1,0,1)).limit_length(4.6)
	elif f.role=="Support" and escort and escort.health_ratio()<.8:
		goal = (escort.position*Vector3(1,0,1)+Vector3(sin(phase)*1.6,0,z*3.4)).limit_length(5.1)
	elif f.role=="Damage" and f.health_ratio()<.33 and not _urgent(f):
		goal = Vector3(3.4*signf(p.x),0,z*3.48)
	if p.length()>9.: goal = Vector3.ZERO
	# Leave room to see and aim in the scrum. Never steer away from a
	# teammate on the narrow spans where a sidestep can cause a fall.
	if p.length()<6.:
		for ally in fighters:
			if ally==f or ally.team!=f.team or ally.hp<=0.: continue
			var offset := p-ally.position*Vector3(1,0,1)
			var space := 2.15 if ally.human else 1.55
			if offset.length_squared() < space*space:
				var away := offset.normalized() if offset.length_squared()>.001 else Vector3.RIGHT
				goal += away*(space-offset.length())*1.65
		goal = goal.limit_length(5.15)
	return ((goal-p)*1.35).limit_length()

func _pick_enemy(f: Fighter) -> Fighter:
	var best: Fighter
	var score := INF
	for other in fighters:
		if f.team == other.team or other.immunity > 0. or not available(f,other,34.): continue
		var cost := f.position.distance_to(other.position)+other.health_ratio()*4.
		if other.position.length()<WARD_RADIUS: cost -= 2.
		if other.get_instance_id() == f.focus_id: cost -= 2.5
		if f.role=="Tank":
			for ally in fighters:
				if ally.team==f.team and ally.role=="Support" and ally.hp>0. and other.position.distance_squared_to(ally.position)<25.: cost -= 4.
		if f.role=="Damage" and other.health_ratio()<.33: cost -= 4.
		if f.team==player.team and focused(other): cost -= 14.
		if cost < score:
			best = other
			score = cost
	return best

func _bot_skill(f: Fighter, enemy: Fighter, aim: Vector3, distance: float) -> bool:
	var weak := aid_target(f)
	var needs_help := weak.health_ratio() < .66
	var id := f.slot
	if f.charge>=100. and (match_time>=next_ultimate[f.team] or _urgent(f)):
		if (f.kit=="CHR_Voltex" and distance<31.) or (f.kit in ["CHR_Noxis","CHR_Orion"] and (needs_help or distance<6.)) or (f.kit in ["CHR_Murkfin","CHR_Tidebreaker","CHR_Lockjaw"] and distance<6.) or (id in [1,3] and distance < 8.) or (id==2 and distance<30.) or (id in [0,4,5] and needs_help):
			if cast(f,4,aim):
				next_ultimate[f.team] = match_time+1.4
				return true
	if f.kit=="CHR_Voltex":
		if distance<29. and cast(f,2,aim): return true
		if distance<25. and cast(f,3,aim): return true
		return distance<3. and f.position.length()<4. and cast(f,1,aim,-aim*Vector3(1,0,1))
	if f.kit in ["CHR_Orion","CHR_Noxis"]:
		if needs_help and cast(f,2,aim): return true
		if distance<14. and cast(f,1,aim): return true
		return (needs_help or distance<5.) and cast(f,3,aim)
	if f.kit in ["CHR_Murkfin","CHR_Tidebreaker","CHR_Lockjaw"]:
		if f.kit=="CHR_Lockjaw":
			if distance<4. and cast(f,2,aim): return true
			if f.position.length()<6. and f.health_ratio()<.28 and distance<4. and cast(f,3,aim): return true
			return f.position.length()<10. and distance>4. and distance<9. and cast(f,1,aim)
		if distance>5. and distance<16. and cast(f,2,aim): return true
		if f.position.length()<9. and distance<7. and cast(f,3,aim): return true
		return f.position.length()<8. and distance<7. and f.health_ratio()<.76 and cast(f,1,aim)
	if id==3 and distance<17. and cast(f,1,aim): return true
	if id in [0,3] and distance>4.5 and distance<11.5 and f.position.length()<10.:
		if cast(f,1 if id==0 else 2,aim):
			f.route_index = f.route.size()
			return true
	match id:
		0:
			if distance<5.5 and cast(f,3,aim): return true
			if needs_help and cast(f,2,aim): return true
		1:
			if f.health_ratio()<.72 and cast(f,1,aim): return true
			if needs_help and cast(f,2,aim): return true
			if distance>4. and distance<16. and cast(f,3,aim): return true
		2:
			if distance<28. and cast(f,3,aim): return true
			if distance<26. and cast(f,2,aim): return true
			if distance<3. and f.position.length()<4. and cast(f,1,aim,-aim*Vector3(1,0,1)): return true
		3:
			if distance>3.8 and distance<17. and cast(f,3,aim): return true
		4,5:
			if needs_help and cast(f,1,aim): return true
			if needs_help and cast(f,2,aim): return true
			if enemy and distance<15. and cast(f,3,aim): return true
	return false

func _decide(f: Fighter) -> void:
	var enemy := _pick_enemy(f)
	f.steering = _objective_move(f,enemy)
	var was := f.focus_id
	f.focus_id = enemy.get_instance_id() if enemy else 0
	# Higher difficulty shortens hesitation and tightens aim without changing HP or damage.
	var level := 1 if f.team==0 and not room.peer else difficulty
	if was != f.focus_id:
		f.reaction = [.58,.32,.17][level]
	var aim := (enemy.chest()-f.eye()).normalized() if enemy else f.steering
	var distance := f.position.distance_to(enemy.position) if enemy else INF
	if aim.length()>.01: f.rotation.y = atan2(-aim.x,-aim.z)
	if f.reaction > 0.: return
	if _bot_skill(f,enemy,aim,distance):
		f.reaction = .23
		return
	var wounded := aid_target(f,false) if f.role=="Support" else null
	if wounded and wounded.health_ratio()<.77:
		aim = (wounded.chest()-f.eye()).normalized()
		f.rotation.y = atan2(-aim.x,-aim.z)
	elif not enemy or distance>Fighter.REACH[f.slot]: return
	elif rng.randf() < [.43,.23,.085][level]:
		aim = aim.rotated(Vector3.UP,rng.randf_range(.23,.48)*(-1. if rng.randi()%2 else 1.))
	cast(f,0,aim)

func bot_turn(f: Fighter, delta: float) -> void:
	f.think -= delta
	f.reaction -= delta
	if f.think <= 0.:
		f.think = rng.randf_range(.105,.16)
		_decide(f)
	# Recover from displacement into one of the parapets. Only sidestep on a
	# broad deck, otherwise keep the narrow bridge path and jump a low lip.
	var direction := f.steering
	if f.get_real_velocity().length()<.54 and direction.length()>.48:
		f.obstruction += delta
		if f.obstruction>1.6:
			# Reacquire the closest forward waypoint after a pull or knockback.
			var best := INF
			for i in range(f.route_index,f.route.size()):
				var distance := f.position.distance_squared_to(f.route[i])
				if distance<best:
					best = distance
					f.route_index = i
			f.obstruction = 0.
			f.recoveries += 1
		f.blocked += delta
		if f.blocked>.43:
			f.jump_buffer = .12
			f.evasive = .45
			f.blocked = 0.
	else:
		f.blocked = 0.
		f.obstruction = maxf(0.,f.obstruction-delta)
	if f.evasive>0.:
		f.evasive -= delta
		if f.position.distance_to(home(f.team))<8.3:
			direction = (direction*.35+Vector3(1. if f.position.x>=0. else -1.,0,0)).normalized()
		elif f.position.length() < 10.:
			var tangent := direction.cross(Vector3.UP)
			if tangent.dot(f.position)>0.: tangent = -tangent
			direction = (tangent+direction*.22).normalized()
	f.drive(direction,f.route_index<f.route.size(),delta)

func simulate(delta: float, pilot: Callable) -> void:
	match_time += delta
	fx.advance(delta)
	advance_fields(delta)
	hit_time -= delta
	damage_time -= delta
	heal_time -= delta
	feed_time -= delta
	message_time -= delta
	age_feedback(delta)
	var counts := [0,0]
	# Rotate update priority so a simultaneous trade favours neither spawn.
	var first := Engine.get_physics_frames()%fighters.size()
	for i in fighters.size():
		var f := fighters[(i+first)%fighters.size()]
		if f.hp<=0.:
			f.drop(delta,Display.reduced)
			f.life -= delta
			if f.life<=0.: spawn(f)
			continue
		f.tick(delta)
		if f.human: pilot.call(delta)
		elif f==room.remote: room.drive(delta)
		else: bot_turn(f,delta)
		contact(f,delta)
		if f.position.y < -4.:
			fall(f)
	for f in fighters:
		var flat := Vector2(f.position.x,f.position.z)
		if f.hp>0. and absf(f.position.y)<2.3 and flat.length() <= WARD_RADIUS:
			counts[f.team] += 1
			f.objective += delta
			f.charge_by(delta*.74)
	var old := clock.owner
	clock.tick(delta,counts[0],counts[1])
	if clock.owner != old:
		for member in fighters:
			if member.team==clock.owner and member.hp>0. and absf(member.position.y)<2.3 and Vector2(member.position.x,member.position.z).length()<=WARD_RADIUS:
				member.captures += 1
		paint_ward(clock.owner)
		notify("Ward secured" if clock.owner==0 else "Ward lost",1.8)
		sound("Ward",1.12 if clock.owner==0 else .82)
	finished = clock.winner >= 0
