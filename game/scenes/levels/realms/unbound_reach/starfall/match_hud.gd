extends Control

const Trim := preload("res://scripts/ui/reach_trim.gd")
const Fighter := preload("fighter.gd")
const Hall := preload("res://scripts/ui/hall_style.gd")
const Display := preload("res://scripts/ui/reach_display.gd")
const Runes := preload("res://scripts/ui/runes.gd")
const Action := preload("res://scripts/ui/action_button.gd")
const INK := Color("0a0619")
const CREAM := Color("fff1ce")
const AZURE := Color("69e6ff")
const ROSE := Color("ff7696")
const GOLD := Color("ffd582")
const HEALTH := Color("89ffce")
const TEAM := [AZURE,ROSE,GOLD]
var game
var hero: Fighter
var portrait: Texture2D
var skills: Array[Action] = []
var pause_rect := Rect2()
var view_rect := Rect2()
var jump_rect := Rect2()
var vitals := Rect2()
var compass := Rect2()
var marked: Fighter
var sight: Array[Fighter] = []
var tight := false
var mobile := false
var center := Vector2.ZERO
const DANGER := Color("ff3d5c")
var faces := {}
var call_rect := Rect2()
var trail := {}
var charged := false

func setup(world) -> void:
	game = world
	hero = game.player
	portrait = Runes.portrait(Fighter.IDS[hero.slot],Fighter.ROLES[hero.slot])
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for i in 5:
		var button := Action.new()
		var label: String = Fighter.SPELLS[hero.slot][i]
		button.setup(Fighter.IDS[hero.slot],label,i,Fighter.COOLDOWNS[hero.slot][i])
		button.ultimate = i==4
		button.mouse_filter = MOUSE_FILTER_IGNORE
		if i==4: button.add_theme_stylebox_override("normal",Hall.panel("wine"))
		skills.append(button)
		add_child(button)
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var inset := Display.inset
	var w := size.x-inset.x-inset.z
	var h := size.y-inset.y-inset.w
	center = size*.5
	tight = w<765. or h<490.
	mobile = game.touch
	var right := size.x-inset.z-12.
	var bottom := size.y-inset.w-12.
	var top := inset.y+10.
	var bar := minf(366.,w-(122 if mobile else 28))
	compass = Rect2(inset.x+(w-bar)/2.,top,bar,65 if tight else 78)
	var slot := minf(82.,(w-24.)/5.) if w<730. else (64. if tight else 78.)
	var height := 66. if tight else 82.
	var x := right-slot*5.
	for i in 5:
		skills[i].position = Vector2(x+slot*i,bottom-height)
		skills[i].size = Vector2(slot-4.,height)
	var y := bottom-(height+65. if w<730. else 66.)
	vitals = Rect2(inset.x+12.,y,222. if tight else 271.,60.)
	pause_rect = Rect2(right-48.,top,48,46)
	view_rect = Rect2(inset.x+12.,top,48,46)
	jump_rect = Rect2(right-65.,bottom-height-61.,61,52)
	call_rect = Rect2(right-132.,bottom-height-61.,61,52)

func refresh() -> void:
	if mobile != game.touch: _layout()
	var id := hero.slot
	var keys := ["LMB","Q","E","F","G"]
	if game.pad_hints:
		for i in 5: keys[i] = game.pad_skill(i)
	for i in 5:
		var hint := "Ready" if mobile else str(keys[i])
		if i==4 and hero.charge<100.:
			hint = "%d%%" % hero.charge
		if i==4: skills[i].charge_fraction = hero.charge*.01
		skills[i].refresh(Fighter.SPELLS[id][i],hint,hero.cooldown[i])
		skills[i].modulate = Color(.67,.62,.78) if (i==4 and hero.charge<100.) or (i>0 and hero.silence>0.) else Color.WHITE
		skills[i].visible = hero.hp>0. and not game.fly_in
	if hero.charge>=100. and not charged and hero.hp>0.:
		game.notify(Fighter.SPELLS[id][4]+"  READY",1.6)
		game.sound("Ward",1.5)
	charged = hero.charge>=100.
	var delta := get_physics_process_delta_time()
	for f in game.fighters:
		var ratio: float = f.health_ratio()
		var last: float = trail.get(f,ratio)
		trail[f] = ratio if ratio>=last or f.hp<=0. else (last if f.flash>0. else maxf(ratio,last-delta*.75))
		if f.rim:
			f.rim.set_shader_parameter("flash",clampf(f.flash/.14,0.,1.) if f.hp>0. else 0.)
			f.rim.set_shader_parameter("width",(4. if game.focused(f) else 2.2) if f.hp>0. else 0.)
	sight.clear()
	for other in game.fighters:
		if other==hero or other.hp<=0.: continue
		if game.clear_line(game.camera.position,other.chest()): sight.append(other)
	marked = game.aim_target(hero,game.aim_ray(),Fighter.REACH[id],hero.role=="Support") if hero.hp>0. and not game.fly_in else null
	queue_redraw()

func _text(p: Vector2, text: String, px: int, color := CREAM, face := false) -> void:
	var font: Font = Hall.title() if face else Hall.body()
	var x := p.x-font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x*.5
	var at := Vector2(x,p.y+px*.34).round()
	draw_string_outline(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,4,Color(INK,color.a))
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func _strip(rect: Rect2, tone := "glass") -> void:
	draw_style_box(Hall.panel("focus" if Display.contrast else tone,3),rect)

func _score() -> void:
	var box := compass
	var mid := box.get_center()
	var c = game.clock
	var tiny := box.size.x<285.
	Trim.panel(self,box,TEAM[c.owner])
	var half := box.size.x*.5
	for i in 2:
		var tint: Color = TEAM[i]
		var x := box.position.x+10. if i==0 else box.end.x-half+38.
		var width := half-48.
		var label := ("AZURE  " if i==0 else "ROSE  ") if not tiny else ("A  " if i==0 else "R  ")
		_text(Vector2(x+width*.5,box.position.y+17.),label+str(int(c.points[i])),16 if tight else 20,tint)
		draw_rect(Rect2(x,box.position.y+33,width,4),Color(tint,.25))
		var amount: float = c.points[i]*width/100.
		draw_rect(Rect2(x if not i else x+width-amount,box.position.y+33,amount,4),tint)
	var seconds := ceili(c.remaining)
	_text(Vector2(mid.x,box.position.y+19),"OT" if c.overtime else "%d:%02d" % [int(seconds/60.),seconds%60],18,GOLD)
	var title := "WARD OPEN"
	var color: Color = TEAM[c.owner]
	if c.contested:
		title = "CONTESTED"
		color = CREAM
	elif c.challenger!=2 and c.progress>0.:
		title = "SECURING" if c.challenger==hero.team else "LOSING WARD"
		color = TEAM[c.challenger]
	elif c.owner!=2: title = "AZURE HOLDS" if c.owner==0 else "ROSE HOLDS"
	_text(Vector2(mid.x,box.position.y+49+(0 if tight else 5)),title,15 if tight else 18,color)
	if c.progress>0.:
		draw_rect(Rect2(mid.x-(half-18.)*c.progress,box.end.y-6,(box.size.x-36.)*c.progress,3),TEAM[c.challenger])

# Who is alive, at a glance. Ultimate readiness is shown for allies only.
func _roster() -> void:
	var cell := 34. if tight else 39.
	if size.x<compass.size.x+cell*6.+190.: return
	for i in game.fighters.size():
		var f: Fighter = game.fighters[i]
		if not faces.has(f): faces[f] = Runes.portrait(f.kit,f.role)
		var column: int = i%3
		var x: float = compass.position.x-10.-cell*(3-column) if f.team==0 else compass.end.x+14.+cell*column
		var box := Rect2(x,compass.position.y+3.,cell-4.,cell-4.)
		var down := f.hp<=0.
		var tint: Color = TEAM[f.team]
		draw_rect(box.grow(1.5),Color(INK,.86))
		draw_texture_rect(faces[f],box,false,Color(.32,.29,.4) if down else Color.WHITE)
		var ready := f.team==hero.team and f.charge>=100. and not down
		draw_rect(box,GOLD if ready else Color(tint,.35 if down else .95),false,2.5 if ready else 1.5)
		var bar := Rect2(box.position.x,box.end.y+3.,box.size.x,4.)
		draw_rect(bar,INK)
		if down: _text(box.get_center(),str(ceili(f.life)),18,CREAM)
		else: draw_rect(Rect2(bar.position,Vector2(bar.size.x*f.health_ratio(),4.)),tint)

func _feed() -> void:
	var font: Font = Hall.body()
	var px := 14 if tight else 16
	var row := 24. if tight else 28.
	var y := compass.end.y+12.
	for entry in game.feed_log:
		var source: Fighter = entry.source
		var target: Fighter = entry.target
		var a: String = Fighter.NAMES[source.slot] if source else "FELL"
		var b: String = Fighter.NAMES[target.slot]
		var wa := font.get_string_size(a,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		var wb := font.get_string_size(b,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		var alpha := clampf(entry.left/.35,0.,1.)
		var box := Rect2(size.x-Display.inset.z-12.-(wa+wb+52.),y,wa+wb+52.,row-3.)
		var mine: bool = target==hero or source==hero
		draw_rect(box,Color(INK,.8*alpha))
		if mine: draw_rect(box,Color(GOLD if source==hero else DANGER,alpha),false,1.5)
		var base := box.position.y+box.size.y*.5+px*.34
		draw_string(font,Vector2(box.position.x+10.,base),a,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(TEAM[source.team] if source else CREAM,alpha))
		var mid := Vector2(box.position.x+wa+26.,box.get_center().y)
		draw_colored_polygon([mid+Vector2(-5,-5),mid+Vector2(5,0),mid+Vector2(-5,5)],Color(CREAM,alpha))
		draw_string(font,Vector2(box.position.x+wa+42.,base),b,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(TEAM[target.team],alpha))
		y += row

func _callouts() -> void:
	if game.alert_time>0.:
		var tone: Color = TEAM[game.alert_team]
		var at := Vector2(center.x,compass.end.y+(44. if tight else 50.))
		var px := 18 if tight else 23
		var w := Hall.body().get_string_size(game.alert_text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+44.
		var alpha := clampf(game.alert_time/.3,0.,1.)
		draw_rect(Rect2(at-Vector2(w*.5,px*.8),Vector2(w,px*1.6)),Color(INK,.76*alpha))
		for side in [-1.,1.]:
			draw_rect(Rect2(at+Vector2(side*w*.5-1.5,-px*.8),Vector2(3.,px*1.6)),Color(tone,alpha))
		_text(at,game.alert_text,px,Color(tone,alpha))
	if game.elim_time>0.:
		var kill: bool = game.elim_kill
		var px := (18 if kill else 15)+(0 if tight else 4)
		var at := center+Vector2(0,92 if tight else 116)
		var alpha := clampf(game.elim_time/.3,0.,1.)
		var w := Hall.body().get_string_size(game.elim_text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+30.
		draw_rect(Rect2(at-Vector2(w*.5,px*.75),Vector2(w,px*1.5)),Color(INK,.74*alpha))
		draw_rect(Rect2(at+Vector2(-w*.5,px*.75-2.),Vector2(w,2.)),Color(DANGER if kill else GOLD,alpha))
		_text(at,game.elim_text,px,Color(CREAM,alpha))

func _status() -> void:
	var at := vitals.position
	Trim.panel(self,vitals,ROSE if hero.health_ratio()<.30 else AZURE)
	draw_texture_rect(portrait,Rect2(at+Vector2(5,5),Vector2(50,50)),false)
	var hp := hero.health_ratio()
	var tint := ROSE if hp<.3 else AZURE
	var w := vitals.size.x-74.
	var shield := " +%d" % ceili(hero.barrier) if hero.barrier else ""
	var target := at+Vector2(63+w*.5,16)
	_text(target,"%s    %d%s / %d" % [Fighter.NAMES[hero.slot],ceili(hero.hp),shield,Fighter.HEALTH[hero.slot]],14 if tight else 16,tint)
	Trim.meter(self,Rect2(at+Vector2(63,30),Vector2(w,10)),hp,tint,10)
	Trim.meter(self,Rect2(at+Vector2(63,45),Vector2(w,5)),hero.charge/100.,GOLD)
	var state := ""
	if hero.silence>0.: state = "SILENCED"
	elif hero.immunity>0.: state = "SPAWN WARD"
	elif hero.slow>0.: state = "SLOWED"
	elif hero.boost>0.: state = "EMPOWERED"
	elif hero.marks>0.: state = "EXPOSED"
	elif hero.regen>0.: state = "REGENERATING"
	if state: _text(Vector2(vitals.get_center().x,vitals.position.y-15),state,15,GOLD)

func _map() -> void:
	# North is fixed. Teammates share their location, opponents require sight.
	var origin := Vector2(103+Display.inset.x,129+Display.inset.y)
	var factor := 1.68 if game.arena else 2.07
	_strip(Rect2(origin-Vector2(78,74),Vector2(156,148)))
	for span in game.spans:
		var frame: Transform3D = span.frame
		var part: Vector3 = frame.basis.z*span.length*.5
		var a := Vector2(frame.origin.x+part.x,frame.origin.z+part.z)
		var b := Vector2(frame.origin.x-part.x,frame.origin.z-part.z)
		draw_line(origin+a*factor,origin+b*factor,Color("856e95"),span.width*factor,true)
	for rim in game.rims:
		var at := origin+Vector2(rim.x,rim.z)*factor
		draw_circle(at,rim.w*factor,Color("57436e"))
		draw_arc(at,rim.w*factor,0,TAU,32,Color("ae92b2"),1.,true)
	var tone: Color = TEAM[game.clock.owner]
	draw_circle(origin,game.WARD_RADIUS*factor,Color(tone,.36))
	draw_arc(origin,game.WARD_RADIUS*factor,0,TAU,28,tone,1.8,true)
	for f in game.fighters:
		if f.hp<=0 or (f.team!=hero.team and not f in sight): continue
		var at := origin+Vector2(f.position.x,f.position.z)*factor
		if f==hero:
			var dir := Vector2.UP.rotated(-game.yaw)
			draw_colored_polygon(PackedVector2Array([at+dir*8.,at+dir.rotated(2.43)*6.,at-dir*2.,at+dir.rotated(-2.43)*6.]),CREAM)
		else:
			draw_circle(at,4.3,INK)
			draw_circle(at,3.3,TEAM[f.team])

func _actors() -> void:
	var used: Array[Rect2] = [Rect2(center-Vector2(69,48),Vector2(138,96))]
	var camera: Camera3D = game.camera
	for other in sight:
		var point := other.position+Vector3.UP*(2.75 if other.role=="Tank" else 2.41)
		if camera.is_position_behind(point): continue
		var pos := camera.unproject_position(point)
		if pos.y < compass.end.y+16. or pos.y>size.y-76. or absf(pos.x-center.x)>center.x-35.: continue
		var plate := Rect2(pos-Vector2(57,24),Vector2(114,35))
		for attempt in used.size()+1:
			var prev := plate.position.y
			for region in used:
				if region.intersects(plate): plate.position.y = region.position.y-plate.size.y
			if prev==plate.position.y: break
		if plate.position.y < compass.end.y+(72. if game.alert_time>0. else 0.): continue
		used.append(plate)
		pos.y = plate.position.y+24.
		var ink: Color = Color.WHITE if other.flash>0. else TEAM[other.team]
		var w := 72. if tight else 91.
		var prefix := "+ " if other.team==hero.team else ""
		var focus := marked==other
		var tag: String = prefix+Fighter.NAMES[other.slot]
		if focus: tag += "  %d" % ceili(other.hp)
		# Distant opponents keep only a bar, so names never bury the fight.
		if focus or other.team==hero.team or other.position.distance_to(hero.position)<13.:
			_text(pos-Vector2(0,12),tag,14 if tight else 16,ink)
		draw_rect(Rect2(pos.x-w*.5-2,pos.y-2,w+4,10),INK)
		draw_rect(Rect2(pos.x-w*.5,pos.y,w*trail.get(other,0.),6),Color("fff3d6"))
		draw_rect(Rect2(pos.x-w*.5,pos.y,w*other.health_ratio(),6),ink)
		# One notch per 25 health makes remaining hits countable.
		var notch: float = w*25./Fighter.HEALTH[other.slot]
		var tick: float = notch
		while tick<w-1.:
			draw_rect(Rect2(pos.x-w*.5+tick,pos.y,1.,6),Color(INK,.8))
			tick += notch
		if other.barrier: draw_rect(Rect2(pos.x-w*.5,pos.y+6,w*other.barrier/100.,3),GOLD)
	var distance := hero.position.length()
	if distance>6.:
		var objective := Vector3.UP*3.92
		var local := camera.to_local(objective)
		var marker := camera.unproject_position(objective) if local.z<-.1 else Vector2(-1,0)
		var outside := local.z>=-.1 or marker.x<28 or marker.x>size.x-28
		if outside: marker = Vector2(54 if local.x<0. else size.x-54,center.y)
		marker.y = clampf(marker.y,compass.end.y+25.,size.y-145.)
		var arrow := ("‹  " if local.x<0 else "  ›") if outside else ""
		_text(marker,arrow+"◆  %dm" % ceili(distance),17,TEAM[game.clock.owner])

func _reticle() -> void:
	var tone := CREAM
	if marked: tone = HEALTH if marked.team==hero.team else TEAM[marked.team]
	var gap: float = 6. if Display.reduced else 6.+game.kick*240.
	var killed: bool = game.elim_time>1.25 and game.elim_kill
	var confirm := HEALTH if game.hit_value.begins_with("+") else (DANGER if killed else (GOLD if game.hit_critical else CREAM))
	var weight := 1.5 if killed or game.hit_critical else 1.
	if killed:
		var grow: float = 0. if Display.reduced else (1.6-game.elim_time)/.35
		draw_arc(center,19.+grow*9.,0,TAU,32,Color(DANGER,1.-grow*.8),2.4,true)
	var travel := 0. if Display.reduced else clampf(1.-game.hit_time/.32,0.,1.)
	for i in 4:
		var axis := Vector2.RIGHT.rotated(i*PI/2.)
		draw_line(center+axis*gap,center+axis*(gap+6),INK,4.,true)
		draw_line(center+axis*gap,center+axis*(gap+6),tone,2.,true)
		if game.hit_time>0.:
			axis = axis.rotated(PI/4.)
			var start := center+axis*(7.+travel*5.)
			var end := start+axis*9.*weight
			draw_line(start,end,INK,4.2*weight,true)
			draw_line(start,end,confirm,2.4*weight,true)
	draw_circle(center,2.3,tone)
	if game.hit_time>0.: _text(center+Vector2(0,32+travel*9.),game.hit_value,18,confirm)
	if game.damage_time>0.:
		var dir: Vector3 = hero.basis.inverse()*game.damage_dir
		var a := Vector2(dir.x,dir.z).angle()
		draw_arc(center,55.,a-.49,a+.49,24,ROSE,5.,true)
		if not Display.reduced:
			draw_arc(center,60.,a-.6,a+.6,24,Color(ROSE,.84*game.damage_time),4.,true)

func _edge_light() -> void:
	if hero.hp<=0.: return
	var hurt: float = clampf(game.damage_time/.43,0.,1.)
	var restored: float = clampf(game.heal_time/.5,0.,1.)
	var danger := hero.health_ratio()<.3
	var energy := maxf(hurt*.44,maxf(.27 if danger else 0.,restored*.25))
	if energy<=0.: return
	var tint := ROSE if danger or hurt>0. else HEALTH
	if Display.reduced or Display.contrast:
		draw_rect(Rect2(Vector2.ZERO,size),Color(tint,.76),false,4.)
		return
	var span := minf(size.x,size.y)*.115
	for i in 4:
		var a := Vector2.RIGHT.rotated(i*PI*.5)
		var n := a.orthogonal()
		var start: Vector2 = size*[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN][i]
		var end := start+a*(size.x if i%2==0 else size.y)
		draw_polygon([start,end,end+(n-a)*span,start+(n+a)*span],
			PackedColorArray([Color(tint,energy),Color(tint,energy),Color(tint,0.),Color(tint,0.)]))

func _draw() -> void:
	if not hero: return
	if game.phase==game.Phase.READY and game.fly_in:
		_text(center-Vector2(0,25),game.ARENAS[game.arena].to_upper(),23 if tight else 38,GOLD,true)
		_text(center+Vector2(0,22),"CONTROL     /     "+str(ceili(game.countdown))+"     /     "+("Tap to skip" if mobile else ("A to skip" if game.pad_hints else "Enter to skip")),16)
		return
	_edge_light()
	_actors()
	_score()
	_roster()
	_feed()
	if game.stage.caption_left>0. and Display.captions:
		_text(Vector2(vitals.get_center().x+18.,vitals.position.y-15.) if tight else Vector2(center.x,vitals.position.y-26.),game.stage.caption,15 if tight else 18,Color(CREAM,clampf(game.stage.caption_left/.3,0.,1.)))
	_callouts()
	if mobile:
		for pair in [[pause_rect,"II"],[view_rect,"VIEW"],[jump_rect,"JUMP"],[call_rect,"CALL"]]:
			_strip(pair[0])
			_text(pair[0].get_center(),pair[1],15)
		if game.fingers.values().has("move"):
			draw_circle(game.drag_start,55.,Color(INK,.4))
			draw_circle(game.drag_start+game.touch_move*45.,21.,Color(AZURE,.6))
	elif not tight:
		if size.x>940. and size.y>580.: _map()
		_text(Vector2(size.x-119,32),"START   /   PAUSE" if game.pad_hints else "V   View     ·     Esc   Pause",16)
		_text(Vector2(112,32),game.ARENAS[game.arena].to_upper(),16,GOLD,true)
	if hero.hp<=0.:
		var mid := Vector2(center.x,minf(size.y-82.,center.y+size.y*.18))
		var width := minf(422.,size.x-20.)
		var card := Rect2(mid-Vector2(width*.5,59),Vector2(width,118))
		Trim.panel(self,card,ROSE)
		_text(mid-Vector2(0,33),game.killer,18,ROSE)
		_text(mid-Vector2(0,5),game.recap,14 if tight else 16)
		_text(mid+Vector2(0,28),"Respawn in %.1f" % hero.life,21,GOLD)
		draw_rect(Rect2(card.position+Vector2(11,108),Vector2((width-22.)*clampf(hero.life/5.,0.,1.),3)),GOLD)
		return
	_status()
	_reticle()
	if game.countdown>0.:
		_text(center-Vector2(0,51),"DEPLOY   %d" % ceili(game.countdown),27,GOLD,true)
		if not tight:
			var tip := "WASD move    ·    Shift sprint    ·    Space jump    ·    Hold LMB to attack    ·    MMB or C call target"
			if mobile: tip = "Drag left to move    ·    Drag right to look    ·    Hold your first skill to attack"
			elif game.pad_hints: tip = "Move LS    ·    Look RS    ·    A jump    ·    RT attack    ·    X call target"
			_text(center+Vector2(0,70),tip,18)
	elif game.message_time>0.: _text(Vector2(center.x,compass.end.y+17.),game.message,17,GOLD)
