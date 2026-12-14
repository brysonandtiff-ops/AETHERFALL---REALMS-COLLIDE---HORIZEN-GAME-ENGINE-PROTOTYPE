extends Control
const Fighter := preload("fighter.gd")
const Hall := preload("res://scripts/ui/hall_style.gd")
const Runes := preload("res://scripts/ui/runes.gd")
const Display := preload("res://scripts/ui/reach_display.gd")
const LEVELS := ["Relaxed","Standard","Veteran"]
const BINDINGS := ["LMB","Q","E","F","G"]
const GOLD := Color("ffda8d")
const PALE := Color("e4d8f8")
const BLUE := Color("91edff")
const ROSE := Color("ff97b2")
var game
var scroll := ScrollContainer.new()
var column := VBoxContainer.new()
var faces: Array[Button] = []
var levels: Array[Button] = []
var loadout: Array[Label] = []
var hero: Label
var ledger: Label
var tip: Label
var heading: Label
var subtitle: Label
var confirm: Button
var margin := 0.
var width := 0.
var dock: HBoxContainer
var arena_button: Button
var quick_lan: Button
var rule: Label
var room_info: Label
var address := LineEdit.new()
var host_button: Button
var join_button: Button
var side_button: Button
var lan_row: HBoxContainer

func setup(world) -> void:
	game = world
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(scroll)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(column)
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.size_flags_vertical = SIZE_SHRINK_CENTER
	resized.connect(_layout)
	_lobby()

func _layout() -> void:
	var available := size.x-Display.inset.x-Display.inset.z
	margin = 16. if available<720. or size.y<570 else 38.
	width = minf(520.,available-2.*margin)
	scroll.position = Vector2(margin+Display.inset.x,Display.inset.y+12.)
	var height := size.y-Display.inset.y-Display.inset.w
	scroll.size = Vector2(width,height-88.)
	dock.position = Vector2(scroll.position.x,size.y-Display.inset.w-64.)
	dock.size = Vector2(width,48.)
	column.add_theme_constant_override("separation",5 if size.y<760 else 8)
	if heading:
		heading.add_theme_font_size_override("font_size",28 if width<440 or size.y<620 else 41)
	if not faces.is_empty():
		rule.visible = size.y>=585.
		arena_button.add_theme_font_size_override("font_size",17)
		for button in [host_button,join_button,side_button]:
			button.add_theme_font_size_override("font_size",16 if width<450. else 19)
		for button in dock.get_children(): button.add_theme_font_size_override("font_size",17 if width<450. else 20)
	for face in faces:
		face.custom_minimum_size.y = 52 if size.y<490 else (62 if width<450 or size.y<760 else 73)
	for label in loadout:
		label.add_theme_font_size_override("font_size",15 if width<460 or size.y<600 else 17)
	queue_redraw()

func _draw() -> void:
	var side := margin*2+width+Display.inset.x
	var wash := Color("0a0617")
	draw_rect(Rect2(Vector2.ZERO,size),Color(wash,.16))
	draw_rect(Rect2(0,0,side,size.y),Color(wash,.98 if Display.contrast else .89))
	var edge := GOLD if game.phase!=game.Phase.RESULT else (BLUE if game.clock.winner==game.player.team else ROSE)
	if not Display.contrast:
		var corners := PackedVector2Array([Vector2.ZERO,Vector2(side,0),Vector2(side,size.y),Vector2(0,size.y)])
		draw_polygon(corners,PackedColorArray([Color("460d5140"),Color("19398c19"),Color("71205324"),Color("130d3300")]))
	for i in 5:
		var half := float(i*3)
		draw_line(Vector2(side-half,0),Vector2(side-half,size.y),Color(edge,.42 if i==0 else .056),2.)
	for y in [size.y*.15,size.y*.5,size.y*.85]:
		var point := Vector2(side,y)
		draw_colored_polygon([point+Vector2(0,-17),point+Vector2(5,0),point+Vector2(0,17),point-Vector2(5,0)],Color(edge,.8))
		draw_circle(point,2.8,Color("fff1dd"))
	draw_line(Vector2(scroll.position.x,dock.position.y-8),Vector2(side-margin,dock.position.y-8),Color(edge,.35),1.)
	if width+margin*2.>=size.x-.5 and size.y>740.:
		draw_rect(Rect2(0,size.y-100.,size.x,100.),Color(wash,.32))
	if size.x-side>315.:
		var x := size.x-30.-Display.inset.z
		var y := size.y-40.-Display.inset.w
		var text := "THE UNBOUND REACH"
		draw_line(Vector2(x-246,y-35),Vector2(x,y-35),Color(edge,.74),1.4)
		draw_circle(Vector2(x-246,y-35),3.,edge)
		draw_string_outline(Hall.title(),Vector2(x-300,y),text,HORIZONTAL_ALIGNMENT_RIGHT,300,20,6,Color("1a0b29"))
		draw_string(Hall.title(),Vector2(x-300,y),text,HORIZONTAL_ALIGNMENT_RIGHT,300,20,GOLD)

func _dock() -> HBoxContainer:
	dock = HBoxContainer.new()
	add_child(dock)
	dock.add_theme_constant_override("separation",8)
	return dock

func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",6)
	column.add_child(row)
	return row

func _label(parent: Control, text: String, n := 18, color := PALE) -> Label:
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.add_theme_font_override("font",Hall.body())
	label.add_theme_font_size_override("font_size",n)
	label.add_theme_color_override("font_color",color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func _button(parent: Control, text: String, callback: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	if primary: button.theme_type_variation = &"AccentButton"
	Display.style_button(button)
	button.add_theme_font_size_override("font_size",20 if primary else 17)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _title(kicker: String, title: String) -> void:
	subtitle = _label(column,kicker,17,BLUE)
	heading = _label(column,title,38)
	Hall.heading(heading)

func _lobby() -> void:
	_title("3v3    /    CONTROL    /    OFFLINE BOT MATCH",game.ARENAS[game.arena])
	rule = _label(column,"Hold the ward to score. First to 100 wins.",17)
	var tools := _row()
	arena_button = _button(tools,"Map   ›   "+game.ARENAS[1-game.arena],game.swap_arena)
	var row := _row()
	faces.resize(Fighter.IDS.size())
	var order := []
	for role in Fighter.Kits.ROLES: order.append_array(Fighter.Kits.role_slots(role))
	for j in order.size():
		var i: int = order[j]
		if j>0 and j%6==0: row = _row()
		var card := _button(row,"",choose.bind(i))
		card.name = Fighter.IDS[i]
		card.toggle_mode = true
		card.icon = Runes.portrait(Fighter.IDS[i],Fighter.ROLES[i])
		card.add_theme_constant_override("icon_max_width",72)
		card.expand_icon = true
		card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.accessibility_name = Fighter.NAMES[i]+" "+Fighter.ROLES[i]
		card.tooltip_text = card.accessibility_name
		faces[i] = card
	hero = _label(column,"",21,GOLD)
	ledger = _label(column,"",15,BLUE)
	for i in 5:
		loadout.append(_label(column,"",17,BLUE if i==4 else PALE))
	_label(column,"BOT DIFFICULTY",15,GOLD)
	row = _row()
	for i in 3:
		var button := _button(row,LEVELS[i],level.bind(i))
		button.toggle_mode = true
		levels.append(button)
	tip = _label(column,"",16)
	room_info = _label(column,"Private room  ·  Two computers on one trusted LAN",15,BLUE)
	lan_row = _row()
	host_button = _button(lan_row,"Host Match",_host)
	address.placeholder_text = "Host IPv4"
	address.size_flags_horizontal = SIZE_EXPAND_FILL
	address.size_flags_stretch_ratio = 1.15
	address.custom_minimum_size.x = 95.
	address.max_length = 15
	address.add_theme_font_size_override("font_size",16)
	lan_row.add_child(address)
	join_button = _button(lan_row,"Join Match",_join)
	side_button = _button(lan_row,"Teammate",_side)
	side_button.hide()
	row = _dock()
	_button(row,"Home",home)
	quick_lan = _button(row,"LAN",func():
		scroll.ensure_control_visible(lan_row)
		host_button.grab_focus())
	quick_lan.size_flags_stretch_ratio = .74
	confirm = _button(row,"Start match",game.room.confirm,true)
	confirm.size_flags_stretch_ratio = 1.95
	choose(game.selection)
	level(game.difficulty)
	_layout()
	faces[game.selection].grab_focus()

func _host() -> void:
	if game.room.peer:
		game.room.close()
		room_state()
	else: game.room.open(game,true)

func _join() -> void:
	game.room.open(game,false,address.text.strip_edges())

func _side() -> void:
	game.room.side = 1-game.room.side
	game.room.choose()

func room_state() -> void:
	var r = game.room
	var offline: bool = r.peer==null
	arena_button.disabled = not offline
	for b in levels: b.disabled = r.guest()
	host_button.text = "Host Match" if offline else "Leave LAN"
	address.visible = offline
	join_button.visible = offline
	side_button.visible = r.guest()
	side_button.text = "Teammate" if r.side==0 else "Opponent"
	room_info.text = r.status if r.status else "Private room  ·  Two computers on one trusted LAN"
	subtitle.text = "3v3    /    CONTROL    /    "+("OFFLINE BOT MATCH" if offline else "PRIVATE LAN")
	confirm.text = ("Cancel ready" if r.ready else "Ready") if r.guest() else "Start match"
	confirm.disabled = not offline and (r.conflict() or (r.host and not r.ready))
	if not offline: scroll.ensure_control_visible(lan_row)
	quick_lan.text = "LAN" if offline else "Room"

func choose(id: int) -> void:
	game.selection = id
	if game.room.peer: game.room.choose()
	for i in faces.size():
		faces[i].set_pressed_no_signal(id==i)
		faces[i].self_modulate = Color.WHITE if i==id or Display.contrast else Color(.83,.82,.92)
	hero.text = "%s    /    %s    ·    %d HP" % [Fighter.NAMES[id],Fighter.ROLES[id],Fighter.HEALTH[id]]
	ledger.text = game.records.summary(Fighter.IDS[id])
	for i in 5:
		var key: String = "" if game.touch else BINDINGS[i]+"   "
		if not Input.get_connected_joypads().is_empty(): key = game.pad_skill(i)+"   "
		loadout[i].text = key+Fighter.SPELLS[id][i]+"   ·   "+Fighter.TIPS[id][i]

func level(index: int) -> void:
	game.difficulty = index
	for i in 3: levels[i].set_pressed_no_signal(i==index)
	tip.text = ["Slower reactions and looser aim.","Balanced reactions and aim.","Faster reactions and steadier aim."][index]

func home() -> void:
	get_tree().change_scene_to_file("res://scenes/bootstrap/main.tscn")

func _clear() -> void:
	remove_child(dock)
	dock.queue_free()
	scroll.scroll_vertical = 0
	faces.clear()
	levels.clear()
	loadout.clear()
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()

func summary(results: bool) -> void:
	_clear()
	show()
	var win: int = game.clock.winner
	_title(game.ARENAS[game.arena].to_upper()+"     /     CONTROL",("Victory" if win==game.player.team else "Defeat") if results else ("Match continues" if game.room.in_game else "Paused"))
	_label(column,"AZURE   %d     /     %d   ROSE        ·        %d:%02d played" % [
			game.clock.points[0],game.clock.points[1],int(game.match_time/60.),int(game.match_time)%60],20,GOLD)
	for team in 2:
		var row := _row()
		var color := BLUE if team==0 else ROSE
		for label in ["AZURE" if team==0 else "ROSE","K/D/A","DMG","HEAL","HOLD"]:
			var cell := _label(row,label,15,color)
			if row.get_child_count()==1: cell.size_flags_stretch_ratio = 2.18
		for f in game.fighters:
			if f.team!=team: continue
			row = _row()
			var tag: String = Fighter.NAMES[f.slot]
			for text in [tag+(" •" if f.human else ""),"%d/%d/%d" % [f.kills,f.deaths,f.assists],str(roundi(f.damage)),str(roundi(f.healing)),str(int(f.objective))+"s"]:
				var cell := _label(row,text,16,GOLD if f.human else PALE)
				if row.get_child_count()==1: cell.size_flags_stretch_ratio = 2.18
			if f.mitigated>0. or f.captures>0:
				_label(column,"    %d absorbed    ·    %d captures" % [roundi(f.mitigated),f.captures],14,color)
	if results:
		_label(column,game.records.summary(game.player.kit),16,GOLD)
		var hint := "Select Rematch to keep your team or Heroes to change your pick and bot difficulty."
		if game.room.in_game: hint = "Guest requests a rematch first. The host starts the next round. Heroes leaves this room."
		_label(column,hint,17)
	else:
		var help := "WASD move  ·  Shift sprint  ·  Space jump  ·  V camera  ·  Right click focus  ·  Hold left click to attack  ·  Q / E / F / G skills"
		if game.touch: help = "Drag left to run and right to look. Hold the first skill and drag to attack while aiming."
		elif game.pad_hints: help = "Sticks move and look  ·  LS sprint  ·  RS camera  ·  A jump  ·  LT focus  ·  RT attack  ·  LB / RB / B / ↑ skills"
		_label(column,help,17)
	var row := _dock()
	_button(row,"Home",home)
	_button(row,"Heroes",func(): get_tree().reload_current_scene())
	confirm = _button(row,"Rematch" if results else "Resume",game.room.rematch if results else game.resume_play,true)
	if results and game.room.in_game and game.room.host:
		confirm.text = "Wait for guest"
		confirm.disabled = not game.room.ready
	confirm.size_flags_stretch_ratio = 1.45
	_layout()
	confirm.grab_focus()
