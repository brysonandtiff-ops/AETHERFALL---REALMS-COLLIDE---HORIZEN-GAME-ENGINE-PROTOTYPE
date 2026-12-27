extends "crossing.gd"
## Shared match rules. The input source supplies intent, never a damage result.
const Fighter := preload("fighter.gd")
const Burst := preload("res://scripts/abilities/contact_burst.gd")
const ControlClock := preload("control.gd")
const MINT := Color("6dffc8")
var room := preload("private_room.gd").new()
var fighters: Array[Fighter] = []
var player: Fighter
var clock := ControlClock.new()
var difficulty := 1
var finished := false
var match_time := 0.
var rng := RandomNumberGenerator.new()
var hit_time := 0.
var hit_value := ""
var damage_time := 0.
var heal_time := 0.
var damage_dir := Vector3.ZERO
var message := ""
var message_time := 0.
var feed := ""
var feed_time := 0.
var killer := ""
# Presentation only. The HUD reads these. None of them feeds back into a rule.
const FEED_SECONDS := 5.
var feed_log: Array[Dictionary] = []
var elim_text := ""
var elim_time := 0.
var elim_kill := false
var streak := 0
var streak_until := 0.
const STREAKS := ["ELIMINATED","DOUBLE ELIMINATION","TRIPLE ELIMINATION"]
# A focus call lasts a few seconds. Allied bots weigh it, they are not forced.
const ORDER_SECONDS := 6.
# One order per side, so LAN opponents each direct their own bots.
var order_target: Array[Fighter] = [null,null]
var order_left := [0.,0.]
var stage := preload("soundstage.gd").new()

func call_focus(aim: Vector3) -> bool:
	var target := aim_target(player,aim,40.)
	if not target:
		notify("Aim at a visible enemy",.7)
		return false
	if room.guest(): room.call_target(target)
	else: order(player.team,target)
	return true

func order(team: int, target: Fighter) -> void:
	order_target[team] = target
	order_left[team] = ORDER_SECONDS
	room.order_event(team,target)
	if team!=player.team: return
	alert_team = team
	alert_text = "FOCUS   ·   "+Fighter.NAMES[target.slot]
	alert_time = 1.4
	sound("Ward",1.75)

func ordered(team: int, f: Fighter) -> bool:
	return order_left[team]>0. and order_target[team]==f and f.hp>0.

func focused(f: Fighter) -> bool:
	return ordered(player.team,f)

# Every hero has its own attack and ultimate voice. Other skills keep the
# shared movement cue, so the sound still says what kind of action it was.
func voice_of(f: Fighter, action: int) -> String:
	if action in [0,4]:
		var own := ("Hero_" if action==0 else "Ult_")+f.kit.trim_prefix("CHR_")
		if get_node("/root/ReachDisplay").clips.has(own): return own
	return "Nova" if action==4 else ("Rush" if action>0 else "Pulse")
var hit_critical := false
var alert_text := ""
var alert_team := 0
var alert_time := 0.

func clear_feedback() -> void:
	feed_log.clear()
	elim_time = 0.
	alert_time = 0.
	hit_critical = false
	streak = 0
	streak_until = 0.
	order_target.fill(null)
	order_left.fill(0.)
	stage.reset()

func age_feedback(delta: float) -> void:
	elim_time -= delta
	alert_time -= delta
	for team in 2: order_left[team] -= delta
	stage.advance(delta)
	for i in range(feed_log.size()-1,-1,-1):
		feed_log[i].left -= delta
		if feed_log[i].left<=0.: feed_log.remove_at(i)

func push_feed(source: Fighter, target: Fighter) -> void:
	feed_log.append({"source":source,"target":target,"left":FEED_SECONDS})
	if feed_log.size()>4: feed_log.pop_front()
	if source: stage.speak(source,"kill")
	if source and source.human:
		streak = streak+1 if match_time<streak_until else 1
		streak_until = match_time+4.5
		elim_kill = true
		elim_text = STREAKS[mini(streak,3)-1]+"   "+Fighter.NAMES[target.slot]
		elim_time = 1.6
		sound("Elim",[1.,1.12,1.26][mini(streak,3)-1])

# A guest receives the existing feed line, so the match protocol is unchanged.
func feed_from(line: String) -> void:
	var names := line.split("   ›   ")
	var source: Fighter
	var target: Fighter
	for f in fighters:
		var label: String = Fighter.NAMES[f.slot]
		if names.size()==2 and names[0]==label: source = f
		if (names.size()==2 and names[1]==label) or line==label+" fell from the crossing": target = f
	if target: push_feed(source,target)

func announce(f: Fighter) -> void:
	if player.hp>0. and f.position.distance_to(player.position)<13.: stage.jolt(.42)
	stage.speak(f,"ult")
	if f.human: return
	alert_team = f.team
	alert_text = ("" if f.team==player.team else "ENEMY  ")+Fighter.NAMES[f.slot]+"   ·   "+Fighter.SPELLS[f.slot][4]
	alert_time = 2.1
	sound("Alert",1. if f.team!=player.team else 1.5)

# Respawns favour whoever has to retake the ward, and shorten as a deficit
# grows. Health, damage and scoring stay identical for both sides.
func respawn_time(f: Fighter) -> float:
	var wait := 3.6 if clock.owner==1-f.team else 5.
	return wait-clampf((clock.points[1-f.team]-clock.points[f.team])/100.,-1.,1.)*1.6
var recap := ""
var spatial_voices: Array[AudioStreamPlayer3D] = []
var voice := 0

func nearby(f: Fighter, clip: String, pitch: float) -> void:
	var bank := get_node("/root/ReachDisplay")
	if not Display.sound or not bank.clips.has(clip): return
	if spatial_voices.size()<10:
		var sample := AudioStreamPlayer3D.new()
		sample.unit_size = 4.
		sample.max_distance = 26.
		sample.volume_db = -19.
		add_child(sample)
		spatial_voices.append(sample)
	var cue := spatial_voices[voice]
	voice = (voice+1)%10
	cue.position = f.chest()
	cue.stream = bank.clips[clip]
	cue.pitch_scale = pitch
	cue.volume_db = -19.+Display.gain("effects")
	cue.play()

const SpellLight := preload("spell_light.gd")
var fx: SpellLight

func notify(text: String, seconds := 1.45) -> void:
	message = text
	message_time = seconds

func sound(clip: String, pitch := 1.) -> void:
	get_node("/root/ReachDisplay").cue(clip,-16.,pitch)

var fields: Array[Dictionary] = []
var picks: Array[int] = []

const RUSH := [2.6,5.2]

func spawn(f: Fighter) -> void:
	var flank := 0
	if f.role=="Damage" and f.deaths%3==0 and not clock.overtime:
		flank = 1 if f.team == 0 else -1
	var lane := -1 if f.role=="Tank" else 1
	var column := Fighter.Kits.ROLES.find(f.role)-1
	if f.human and not room.peer: column = -1
	elif not room.peer and player.human and f.team==player.team and column<Fighter.Kits.ROLES.find(player.role)-1:
		column += 1
	f.respawn(home(f.team)+Vector3(2.1*column,0,0),route(f.team,flank,lane))
	# Get back to the fight quickly. Vesper's approach is longer, so is its rush.
	if f.deaths>0: f.haste = RUSH[arena]

func build_teams(selection: int) -> void:
	fx = SpellLight.new()
	add_child(fx)
	stage.game = self
	add_child(stage)
	if picks.is_empty(): picks = Fighter.Kits.lineup(selection,-1,0,2*arena)
	for i in picks.size():
		var f := Fighter.new()
		f.setup(picks[i],int(i/3),picks[i]==selection,int(picks.find(selection)/3))
		add_child(f)
		fighters.append(f)
		if f.human: player = f

func clear_line(a: Vector3, b: Vector3) -> bool:
	if a.is_equal_approx(b): return true
	var ray := PhysicsRayQueryParameters3D.create(a,b,1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func available(f: Fighter, target: Fighter, reach: float) -> bool:
	return target.hp > 0. and f.position.distance_squared_to(target.position) < reach*reach \
		and clear_line(f.eye(),target.chest())

func aim_target(f: Fighter, aim: Vector3, reach: float, friendly := false) -> Fighter:
	var closest: Fighter
	var best := INF
	for other in fighters:
		if other == f or other.hp <= 0.: continue
		if f.team == other.team and (not friendly or other.health_ratio() >= 1.): continue
		var offset := other.chest()-f.eye()
		var along := offset.dot(aim)
		if along <= 0. or along > reach: continue
		var miss := (offset-aim*along)*Vector3(1,.56,1)
		var width := .56 + minf(.27,along*.013)
		if reach < 6.: width = 1.24
		var score := miss.length()/width+along*.006
		if score < best and miss.length()<width and clear_line(f.eye(),other.chest()):
			closest = other
			best = score
	return closest

func aid_target(f: Fighter, include_self := true) -> Fighter:
	var best: Fighter
	for ally in fighters:
		if ally.team != f.team or ally == f or not available(f,ally,20.): continue
		if not best or ally.health_ratio() < best.health_ratio(): best = ally
	if include_self and (not best or f.health_ratio()+.16 < best.health_ratio()): return f
	return best

func mark_hit(value: float, heal: bool, critical := false) -> void:
	hit_value = ("+" if heal else "") + str(maxi(1,roundi(value))) + ("  CRIT" if critical else "")
	hit_time = .32
	hit_critical = critical
	sound("Restore" if heal else ("Crit" if critical else "Hit"))

func fall(f: Fighter, source: Fighter = null) -> void:
	if f.life > 0.: return
	f.hp = 0.
	# Regroup teammates who fell together, which avoids a string of isolated
	# respawns. A teammate about to return never shortens a fresh defeat.
	f.life = respawn_time(f)
	f.collision_layer = 0
	for ally in fighters:
		if ally != f and ally.team==f.team and ally.life >= 3.:
			f.life = minf(f.life,ally.life)
	f.deaths += 1
	f.defeat_left = f.defeat_seconds()
	f.drop(0.,Display.reduced)
	f.burst.clear()
	if source:
		source.kills += 1
		for ally in fighters:
			if ally.team==source.team and ally!=source and f.assist_until.get(ally.slot,-1.)>=match_time:
				ally.assists += 1
				if ally.human:
					elim_kill = false
					elim_text = "ASSIST   "+Fighter.NAMES[f.slot]
					elim_time = 1.1
		feed = Fighter.NAMES[source.slot]+"   ›   "+Fighter.NAMES[f.slot]
	else:
		feed = Fighter.NAMES[f.slot]+" fell from the crossing"
	feed_time = 2.7
	push_feed(source,f)
	if f==room.remote:
		room.last_guest_killer = "Eliminated by "+Fighter.NAMES[source.slot] if source else "Fell from the crossing"
		room.last_recap = recap_for(f,source)
	if f.human:
		recap = recap_for(f,source)
		killer = "Eliminated by "+Fighter.NAMES[source.slot] if source else "Fell from the crossing"

func recap_for(f: Fighter, source: Fighter) -> String:
	if not source: return "Lost footing  ·  Return via the bridge"
	var total := 0.
	for value in f.incoming.values(): total += value
	return "%d from %s   /   %d taken this life" % [roundi(f.incoming.get(source.slot,0.)),Fighter.NAMES[source.slot],roundi(total)]

func harm(f: Fighter, target: Fighter, amount: float, critical := false) -> void:
	if target.hp <= 0. or target.team == f.team or target.immunity > 0.: return
	amount *= (1.28 if f.boost>0. else 1.)*(1.25 if target.marks>0. else 1.)
	if critical: amount *= 1.45
	amount = minf(amount,target.hp+target.barrier)
	var absorbed := minf(amount,target.barrier)
	target.barrier -= absorbed
	target.assist_until[f.slot] = match_time+6.
	if absorbed>0.:
		for protector in fighters:
			if protector.slot==target.protected_by: protector.mitigated += absorbed
	target.hp = maxf(0.,target.hp-amount+absorbed)
	target.quiet = 0.
	target.incoming[f.slot] = target.incoming.get(f.slot,0.)+amount
	f.damage += amount
	f.charge_by(amount*.105)
	target.flash = .14
	target.burst.trigger(Burst.Kind.SHIELD if absorbed else Burst.Kind.HIT,amount,f.position)
	target.burst.position = Vector3.UP*1.25
	room.hit_event(f,target,amount,false,critical)
	if f.human: mark_hit(amount,false,critical)
	if target.human:
		damage_dir = f.position-target.position
		damage_time = .43
		sound("Hit",.72)
	if target.hp <= .0001: fall(target,f)

func restore(f: Fighter, ally: Fighter, power: float) -> void:
	if ally.hp <= 0. or ally.team != f.team: return
	var recovered := minf(Fighter.HEALTH[ally.slot]-ally.hp,power)
	ally.hp += recovered
	if ally.human and recovered>=1.: heal_time = .5
	f.healing += recovered
	if ally != f: f.charge_by(recovered*.15)
	ally.burst.trigger(Burst.Kind.HEAL,power,f.position)
	ally.burst.position = Vector3.UP*1.15
	if recovered>0.: room.hit_event(f,ally,recovered,true)
	if f.human and recovered>0.: mark_hit(recovered,true)

func shield(caster: Fighter, ally: Fighter, power: float) -> void:
	if power>=ally.barrier: ally.protected_by = caster.slot
	ally.ward_left = 4.
	ally.barrier = maxf(power,ally.barrier)
	ally.burst.trigger(Burst.Kind.SHIELD,power,ally.position)
	ally.burst.position = Vector3.UP*1.3

func attack(f: Fighter, target: Fighter, aim: Vector3) -> void:
	var length: float = Fighter.REACH[f.slot]
	var hue: Color = AURAS[f.team].lerp(SpellLight.HUES[f.slot],.39)
	var start := f.eye()+f.basis.x*.33-Vector3.UP*.28
	var end := f.eye()+aim*length
	if target:
		end = target.chest()
		if target.team == f.team:
			restore(f,target,25.)
			hue = MINT
		else:
			f.combo += 1
			var power: float = Fighter.POWER[f.slot]
			if f.slot == 0 and f.combo%3 == 0: power *= 1.6
			var height := f.eye().y+aim.y*target.chest().distance_to(f.eye())
			var critical := length>6. and height-target.position.y>1.74
			harm(f,target,power,critical)
			if f.kit=="CHR_Voltex":
				for rival in fighters:
					if rival==target or rival.team==f.team or not available(target,rival,6.): continue
					fx.ray(target.chest(),rival.chest(),SpellLight.HUES[f.slot],.06,f.slot)
					harm(f,rival,12.)
					break
	else:
		var ray := PhysicsRayQueryParameters3D.create(f.eye(),end,1)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if hit: end = hit.position
	if length<6.:
		if f.human and not target:
			var beyond := aim_target(f,aim,20.)
			if beyond: notify("Close to %.1f m" % length,.55)
		fx.pulse(f.position,1.47,hue,f.slot,false)
		fx.shell(f,hue,1,1.84)
	else:
		fx.ray(start,end,hue,.043,f.slot)

func _area(f: Fighter, center: Fighter, radius: float, action: int) -> void:
	var ultimate := action == 4
	var tone: Color = MINT if f.role=="Support" else AURAS[f.team]
	tone = tone.lerp(SpellLight.HUES[f.slot],.54 if ultimate else .26)
	fx.pulse(center.position,radius,tone,f.slot,ultimate)
	if ultimate: fx.shell(center,SpellLight.HUES[f.slot],5,3.86)
	# The blast and caster must both see their recipient. Cover protects both sides.
	for other in fighters:
		if not available(center,other,radius) or not clear_line(f.eye(),other.chest()): continue
		if other.team == f.team:
			match f.slot:
				0:
					if ultimate:
						restore(f,other,90.)
						shield(f,other,72.)
				1: shield(f,other,68.)
				4:
					restore(f,other,83. if ultimate else 43.)
					other.slow = 0.
					other.silence = 0.
					other.marks = 0.
					if ultimate: other.boost = 6.
				5:
					if ultimate:
						restore(f,other,114.)
						for i in range(1,4): other.cooldown[i] = 0.
		elif other.immunity <= 0.:
			match f.slot:
				0:
					if not ultimate:
						harm(f,other,42.)
						other.recoil = ((other.position-f.position)*Vector3(1,0,1)).normalized()*15.
				1:
					other.slow = 3.
					harm(f,other,52.)
				2: harm(f,other,84. if ultimate else 29.)
				3:
					other.barrier = 0.
					other.silence = 3.
					harm(f,other,64.)
				5:
					if not ultimate:
						other.slow = 3.6
						harm(f,other,24.)

func cast(f: Fighter, i: int, aim: Vector3, move := Vector3.ZERO) -> bool:
	if f.hp<=0. or finished or f.cooldown[i]>0. or (i>0 and f.silence>0.): return false
	if i==4 and f.charge<100.: return false
	var id := f.slot
	var enemy: Fighter
	var targeted := (i==2 and f.kit in ["CHR_Murkfin","CHR_Tidebreaker","CHR_Lockjaw"]) or (i==3 and id in [1,2,3,5]) or (i==1 and id==3) or (i in [2,4] and id==2)
	if (f.kit=="CHR_Voltex" and i in [2,3,4]) or (f.kit=="CHR_Noxis" and i==1): targeted = true
	if targeted:
		var reach := 32. if f.kit in ["CHR_Solsera","CHR_Voltex"] else (6. if f.kit=="CHR_Lockjaw" else 18.)
		enemy = aim_target(f,aim,reach)
		if not enemy or enemy.immunity>0.:
			if f.human: notify("Aim at a visible enemy",.7)
			return false
	var ally := aid_target(f)
	f.immunity = 0.
	f.cooldown[i] = Fighter.COOLDOWNS[id][i]
	if i == 4: f.charge = 0.
	f.cast_motion(i)
	if i == 0:
		enemy = aim_target(f,aim,Fighter.REACH[id],f.role=="Support")
		attack(f,enemy,aim)
	elif f.kit in ["CHR_Voltex","CHR_Orion","CHR_Noxis"]:
		arcana(f,i,aim,move,enemy,ally)
	elif f.kit in ["CHR_Murkfin","CHR_Tidebreaker","CHR_Lockjaw"]:
		current_skill(f,i,aim,move,enemy)
	elif (i==1 and id in [0,2]) or (i==2 and id==3):
		var flat := move if move.length()>.1 else aim*Vector3(1,0,1)
		f.dash = flat.normalized()*(24. if id==3 else 19.)
		f.dash_left = .26
		if id==2: f.haste = 1.2
		if id==3:
			f.velocity.y = 3.
			shield(f,f,32.)
		fx.wake(f,SpellLight.HUES[id])
		fx.pulse(f.position,1.5,AURAS[f.team],id,false)
	elif i==4 or (id==0 and i==3) or (id in [2,4] and i==2) or (id==5 and i==3):
		var center := enemy if enemy else f
		_area(f,center,10. if i==4 and id!=2 else 6.,i)
		if enemy: fx.ray(f.eye()-Vector3.UP*.28,enemy.chest(),GOLD,.092,id)
	elif enemy:
		fx.ray(f.eye()-Vector3.UP*.28,enemy.chest(),AURAS[f.team].lerp(SpellLight.HUES[id],.52),.094,id)
		if i==3 and id in [1,3]:
			enemy.recoil = ((f.position-enemy.position)*Vector3(1,0,1)).normalized()*24.
			enemy.slow = 1.35
		elif id==2: enemy.marks = 4.5
		else:
			f.protected_by = f.slot
			f.barrier = minf(72.,f.barrier+enemy.barrier+24.)
			f.ward_left = 4.
			enemy.barrier = 0.
			enemy.silence = 2.
		harm(f,enemy,9. if id==2 else (28. if id==3 else 18.))
	else:
		match id:
			0:
				shield(f,f,52.)
				shield(f,ally,52.)
			1:
				if i==1: ally = f
				shield(f,ally,91. if i==1 else 61.)
			4:
				if i==1:
					ally.regen = 4.
					restore(f,ally,23.)
				else:
					ally.boost = 4.
					shield(f,ally,48.)
			5:
				if i==1:
					ally.haste = 3.5
					shield(f,ally,58.)
				else:
					restore(f,ally,54.)
					for j in range(1,4): ally.cooldown[j] = maxf(0.,ally.cooldown[j]-2.)
		if ally != f: fx.ray(f.eye()-Vector3.UP*.28,ally.chest(),MINT,.085,id)
		var heal := (id==4 and i==1) or (id==5 and i==2)
		var color := MINT if heal else Color("77cfff")
		fx.shell(ally,color,4 if heal else 3,1.42)
		fx.pulse(ally.position,1.7,color,id,false)
	if i==4:
		announce(f)
		nearby(f,"Ward",.68+.065*float(f.slot))
		fx.pulse(f.position,3.2+f.slot*.26,SpellLight.HUES[id],id,true)
	room.cast_event(f,i,aim,enemy.chest() if enemy else f.eye()+aim*Fighter.REACH[id])
	if not f.human and f.position.distance_to(player.position)<16.:
		nearby(f,voice_of(f,i),1. if i in [0,4] else (.84 if f.team else 1.2))
	if f.human:
		sound(voice_of(f,i))
		if i: notify(Fighter.SPELLS[id][i],.65)
	return true

func launch(f: Fighter, forward: Vector3, speed: float, impact := 0.) -> void:
	f.dash = (forward*Vector3(1,0,1)).normalized()*speed
	f.dash_left = .25
	f.impact = impact
	f.struck.clear()
	fx.wake(f,SpellLight.HUES[f.slot])

func current_skill(f: Fighter, i: int, aim: Vector3, move: Vector3, enemy: Fighter) -> void:
	var hue: Color = SpellLight.HUES[f.slot]
	var lockjaw := f.kit=="CHR_Lockjaw"
	var tide := f.kit=="CHR_Tidebreaker"
	match i:
		1:
			if tide: shield(f,f,94.)
			elif lockjaw:
				launch(f,aim,22.,38.)
				f.velocity.y = 2.4
			else:
				shield(f,f,49.)
				launch(f,move if move.length()>.1 else aim,17.)
		2:
			if lockjaw:
				enemy.bleed = 3.
				enemy.bleeder = fighters.find(f)
			else:
				enemy.recoil = ((f.position-enemy.position)*Vector3(1,0,1)).normalized()*23.
				if tide: enemy.slow = 1.9
			harm(f,enemy,20.)
			fx.ray(f.eye(),enemy.chest(),hue,.075,f.slot)
		3:
			if lockjaw: launch(f,-aim,19.)
			else: launch(f,aim,20.,35. if tide else 42.)
		4:
			if lockjaw: f.haste = 4.5
			field(f,f.position,6.,1 if lockjaw else 4)
	fx.shell(f,hue,5 if i==4 else 1,2.8 if i==4 else 1.8)
	fx.pulse(f.position,1.85,hue,f.slot,false)

func contact(f: Fighter, delta: float) -> void:
	if f.bleed>0.:
		var before := ceili(f.bleed)
		f.bleed = maxf(0.,f.bleed-delta)
		if ceili(f.bleed)<before: harm(fighters[f.bleeder],f,12.)
	if f.impact<=0. or f.hp<=0.: return
	for target in fighters:
		if target.team==f.team or f.struck.has(target.slot) or target.immunity>0.: continue
		if available(f,target,2.6):
			f.struck[target.slot] = true
			harm(f,target,f.impact)
			if f.kit=="CHR_Tidebreaker": target.recoil = f.dash*.78
	if f.dash_left<=0.: f.impact = 0.

func field(f: Fighter, at: Vector3, radius: float, pulses: int, action := 4) -> void:
	fields.append({"source":f,"at":at,"radius":radius,"remaining":pulses,"wait":0.,"action":action})

func advance_fields(delta: float) -> void:
	for i in range(fields.size()-1,-1,-1):
		var area := fields[i]
		area.wait -= delta
		if area.wait>0.: continue
		area.wait += .78
		area.remaining -= 1
		var f: Fighter = area.source
		fx.pulse(area.at,area.radius,SpellLight.HUES[f.slot],f.slot,area.action==4)
		if f.kit=="CHR_Orion" and area.action==1:
			for rival in fighters:
				if rival.team==f.team or rival.hp<=0. or rival.position.distance_to(area.at)>area.radius: continue
				if not clear_line(area.at+Vector3.UP,rival.chest()): continue
				fx.ray(area.at+Vector3.UP,rival.chest(),SpellLight.HUES[f.slot],.05,f.slot)
				harm(f,rival,15.)
				break
			if area.remaining==0: fields.remove_at(i)
			continue
		for other in fighters:
			if other.hp<=0. or other.position.distance_to(area.at)>area.radius: continue
			if not clear_line(area.at+Vector3.UP,other.chest()): continue
			if other.team==f.team:
				if f.kit=="CHR_Tidebreaker": shield(f,other,48.)
				elif f.kit=="CHR_Orion":
					shield(f,other,64. if area.action==4 else 27.)
					if area.action==3: restore(f,other,14.)
				elif f.kit=="CHR_Noxis" and area.action>=3:
					restore(f,other,24. if area.action==4 else 15.)
					if area.action==4:
						other.silence = 0.
						other.marks = 0.
						other.slow = 0.
						other.bleed = 0.
			elif other.immunity<=0.:
				match f.kit:
					"CHR_Murkfin":
						other.slow = 1.
						harm(f,other,24.)
					"CHR_Tidebreaker":
						other.recoil = (other.position-area.at).normalized()*11.
						harm(f,other,15.)
					"CHR_Lockjaw": harm(f,other,72.)
					"CHR_Voltex":
						other.slow = 1.12
						harm(f,other,29. if area.action==4 else 10.)
					"CHR_Orion":
						if area.action==4: harm(f,other,17.)
					"CHR_Noxis": harm(f,other,19. if area.action==4 else 11.)
		if area.remaining==0: fields.remove_at(i)

func arcana(f: Fighter, i: int, aim: Vector3, move: Vector3, enemy: Fighter, ally: Fighter) -> void:
	var hue: Color = SpellLight.HUES[f.slot]
	if enemy: fx.ray(f.eye(),enemy.chest(),hue,.082,f.slot)
	match f.kit:
		"CHR_Voltex":
			if i==1: launch(f,move if move.length()>.1 else aim,20.)
			elif i==2:
				enemy.marks = 3.8
				harm(f,enemy,14.)
			else: field(f,enemy.position,6.,4 if i==4 else 3,i)
		"CHR_Orion":
			if i==1: field(f,f.position,11.,4,i)
			elif i==2: restore(f,ally,62.)
			else: field(f,f.position,8.,4 if i==4 else 3,i)
		"CHR_Noxis":
			if i==1: field(f,enemy.position,4.6,3,i)
			elif i==2:
				shield(f,ally,59.)
				ally.regen = 2.5
			else: field(f,f.position,8. if i==4 else 5.5,4,i)
	if i==2 and f.role=="Support":
		fx.ray(f.eye(),ally.chest(),MINT,.07,f.slot)
		fx.shell(ally,MINT,4,1.8)
	else: fx.pulse(f.position,2.,hue,f.slot,false)
