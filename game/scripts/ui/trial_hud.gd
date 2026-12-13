extends Control
## Keep the aim point and both drag zones free of interactive controls.
const Hall := preload("res://scripts/ui/hall_style.gd")
const Display := preload("res://scripts/ui/reach_display.gd")
const Runes := preload("res://scripts/ui/runes.gd")
const Journal := preload("res://scripts/characters/trial_journal.gd")
const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const GOLD := Color("ffda96")
const CYAN := Color("8eefff")
var hero_id := ""
var portrait: Texture2D
var vitals := Rect2()
var objective := Rect2()
var stacked := false
const Trim := preload("res://scripts/ui/reach_trim.gd")
var emblem: Texture2D
var trial: Node
var protection := ""
var reserve_hp := 0.0
var previous_hp := -1.0
var drawn_sentry := -1.
var drawn_reserve := -1.
var drawn_protection := ""
var drawn_resource := ""
var drawn_ultimate := -1.
var drawn_time := -3
var trailing_hp := 0.0
var impact := 0.0
var resource := ""
var ultimate_slot := -1
var ultimate_name := ""

func setup(source: Node) -> void:
	trial = source
	mouse_filter = MOUSE_FILTER_IGNORE
	name = "TrialHUD"
	for role in Catalog.GROUPS:
		for entry in Catalog.GROUPS[role]:
			if entry.name == trial.character_name:
				hero_id = entry.id
				portrait = Runes.portrait(hero_id,role)
				emblem = Runes.icon(role)
				break
	ultimate_name = Runes.ULTIMATES.get(hero_id,"")
	ultimate_slot = trial.action_labels.find(ultimate_name)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(layout)

func layout() -> void:
	var pad := Display.inset + Vector4.ONE * 10
	var w := floorf(size.x-pad.x-pad.z)
	var h := floorf(size.y-pad.y-pad.w)
	var nav: VBoxContainer = trial.navigation
	var grid: GridContainer = trial.action_grid
	var count := grid.get_child_count()
	var narrow := w < 680
	stacked = narrow
	var short := h < 490
	var cols := count if not narrow or w >= count*80 else ceili(count/2.0)
	var slot := Vector2(clampf(floorf((w-(0 if narrow else 234))/cols)-4,64,92),68 if short else 86)
	for button in grid.get_children():
		button.custom_minimum_size = slot
	grid.columns = cols
	grid.size = Vector2(cols*(slot.x+4)-4,ceili(float(count)/cols)*(slot.y+4)-4)
	grid.position = Vector2(pad.x+(w-grid.size.x)*(0.5 if narrow else 1.0),pad.y+h-grid.size.y)
	var stats_width := w if narrow else minf(330,w-grid.size.x-12)
	vitals = Rect2(pad.x,pad.y if narrow else pad.y+h-slot.y,stats_width,slot.y)
	nav.size = nav.get_combined_minimum_size()
	var top: float = pad.y + (slot.y + 5 if narrow else 0)
	var text_width := w if narrow else minf(465,w-nav.size.x-12)
	objective = Rect2(pad.x,top,text_width,116 if short else (132 if narrow else 129))
	nav.position = Vector2(pad.x + w-nav.size.x,objective.end.y+6 if narrow else pad.y)
	var font_size := 14 if text_width < 430 or short else 16
	for label in [trial.status,trial.controls]:
		label.add_theme_font_override("font",Hall.body())
	trial.status.add_theme_font_size_override("font_size",font_size)
	trial.controls.add_theme_font_size_override("font_size",11 if text_width < 370 else (12 if text_width < 430 else 14))
	trial.status.position = objective.position+Vector2(10,29)
	trial.status.size = Vector2(text_width-20,objective.size.y-76)
	trial.controls.position = Vector2(pad.x+10,objective.end.y-46)
	trial.controls.size = Vector2(text_width-20,22)
	queue_redraw()

func _process(delta: float) -> void:
	if not trial or not is_visible_in_tree():
		return
	# Collapse the unused rows on wide screens. Never move touch controls
	# under the player's finger when a new event arrives.
	if not stacked:
		var lines := clampi(trial.status.get_line_count(),1,3)
		var height: float = 77. + lines*(trial.status.get_line_height()+3.)
		if not is_equal_approx(height,objective.size.y):
			objective.size.y = height
			trial.status.size.y = height-76.
			trial.controls.position.y = objective.end.y-46.
			queue_redraw()
	var hp := clampf(trial.player_hp/trial.max_hp,0.,1.)
	var active := impact > 0 or trailing_hp > hp
	if Display.reduced or hp > previous_hp:
		impact = 0.
		trailing_hp = hp
	elif hp < previous_hp:
		impact = .32
	elif impact > 0:
		impact = maxf(0.,impact-delta)
	else:
		trailing_hp = move_toward(trailing_hp,hp,delta*.78)
	# Subclasses fill the optional fields after the shared HUD update.
	# Compare the completed state once per frame, even after several physics ticks.
	var ultimate: float = trial.cooldowns[ultimate_slot] if ultimate_slot >= 0 else 0.
	# Redraw at the displayed tenth, and on either free-practice status change.
	var clock := -2 if trial.sentry_enabled else -1
	if trial.timed_run:
		clock = floori(roundi(trial.elapsed*1000.)/100.)
	if clock != drawn_time or active or hp != previous_hp or drawn_sentry != trial.sentry_hp or drawn_reserve != reserve_hp \
			or drawn_protection != protection or drawn_resource != resource or drawn_ultimate != ultimate:
		drawn_time = clock
		drawn_sentry = trial.sentry_hp
		drawn_reserve = reserve_hp
		drawn_protection = protection
		drawn_resource = resource
		drawn_ultimate = ultimate
		queue_redraw()
	previous_hp = hp

func _draw_mastery(font: Font) -> void:
	var info: Dictionary = trial.mastery
	if info.is_empty():
		return
	var start := Vector2(objective.position.x+11,objective.end.y-14)
	var width := objective.size.x-22.
	draw_line(start-Vector2(0,10),start+Vector2(width,-10),Color("81599a87"))
	var title := "%d/%d   ·   " % [info.known,info.total]
	if info.unsaved:
		title += "Session only"
	elif not info.next.is_empty():
		title += "Try " + info.next.capitalize()
	elif not info.seals[1]:
		title += "Defeat the sentry"
	elif not info.seals[2]:
		title += "Win with fire on"
	else:
		title += "All seals earned"
	var state := "Free practice"
	if trial.timed_run:
		state = "Timed  " + Journal.clock(roundi(trial.elapsed*1000.)).left(-1)
	elif trial.sentry_enabled:
		state = "Retry to time"
	draw_string(font,start+Vector2(0,5),title,HORIZONTAL_ALIGNMENT_LEFT,width-104,14,GOLD)
	draw_string(font,start+Vector2(0,5),state,HORIZONTAL_ALIGNMENT_RIGHT,width,14,CYAN)

func _draw() -> void:
	if not trial or vitals.size.x <= 0:
		return
	var font := Hall.body()
	if impact > 0:
		var red := Color(1.,.08,.18,impact*1.27)
		var clear := Color(red,0.)
		for side in [0.,1.]:
			var x: float = size.x*side
			var inner: float = lerpf(x,size.x*.5,.17)
			draw_polygon([Vector2(x,0),Vector2(inner,0),Vector2(inner,size.y),Vector2(x,size.y)],
					[red,clear,clear,red])
	Trim.panel(self,objective,Trim.VIOLET)
	Trim.panel(self,vitals,CYAN)
	_draw_mastery(font)
	Trim.meter(self,Rect2(objective.position+Vector2(11,23),Vector2(objective.size.x-22,3)),
			trial.sentry_hp/100.,Color("ff796a"),5)
	var face := vitals.size.y-10
	if portrait:
		var frame := Rect2(vitals.position+Vector2(6,5),Vector2.ONE*face)
		draw_texture_rect(portrait,frame,false)
		draw_rect(frame,GOLD,false,1.2)
		var crest := frame.end-Vector2(9,9)
		draw_circle(crest,13,Color("1b0d2b"))
		draw_circle(crest,13,GOLD,false,1.2,true)
		draw_texture_rect(emblem,Rect2(crest-Vector2.ONE*9,Vector2.ONE*18),false)
	var origin := vitals.position+Vector2(face+16,0)
	var width := vitals.end.x-origin.x-8
	var hp: float = clampf(trial.player_hp/trial.max_hp,0,1)
	var health := Color("ff808b") if hp <= 0.25 else Color("58e1cb")
	var reserve := maxf(0.,reserve_hp/trial.max_hp)
	var capacity := maxf(1.,hp+reserve)
	var compact := width < 196
	draw_string(font,origin+Vector2(0,18),trial.character_name,HORIZONTAL_ALIGNMENT_LEFT,width,15 if compact else 18,GOLD)
	var baseline := 35 if face < 60 else 42
	draw_string(font,origin+Vector2(0,baseline),"%d / %d HP" % [maxi(0,ceili(trial.player_hp)),trial.max_hp],HORIZONTAL_ALIGNMENT_LEFT,width,17 if compact else 21)
	var meter := Rect2(origin+Vector2(0,baseline+5),Vector2(width,7 if face < 60 else 9))
	Trim.meter(self,meter,hp/capacity,health,10, (hp+reserve if reserve>0. else trailing_hp)/capacity,
			Color("57baff") if reserve > 0 else Color("ff954e"))
	draw_string(font,origin+Vector2(0,face+4),protection,HORIZONTAL_ALIGNMENT_LEFT,width,12 if compact else 14,CYAN)
	if protection.is_empty() and hp <= .25:
		draw_string(font,origin+Vector2(0,face+4),"LOW HEALTH",HORIZONTAL_ALIGNMENT_LEFT,width,13,health)
	var target := "SENTRY   %d HP" % maxi(0,ceili(trial.sentry_hp))
	draw_string(font,objective.position+Vector2(10,19),target,HORIZONTAL_ALIGNMENT_LEFT,-1,16,GOLD)
	draw_string(font,objective.position+Vector2(120,19),resource,HORIZONTAL_ALIGNMENT_RIGHT,objective.size.x-130,15,CYAN)
	if ultimate_slot >= 0:
		var left: float = trial.cooldowns[ultimate_slot]
		var state := "READY" if left <= 0 else "%.1fs" % (ceilf(left*10)/10)
		var point := Vector2(trial.action_grid.get_rect().get_center().x,trial.action_grid.position.y-23)
		var banner := Rect2(point-Vector2(105,13),Vector2(210,26))
		Trim.panel(self,banner,GOLD if left<=0.0 else Trim.VIOLET)
		var total: float = trial.action_cooldowns[ultimate_slot]
		Trim.meter(self,Rect2(banner.position+Vector2(12,22),Vector2(186,2)),1.-left/maxf(.01,total),GOLD)
		draw_string(font,banner.position+Vector2(0,18),"ULT   ·   "+ultimate_name+"   ·   "+state,HORIZONTAL_ALIGNMENT_CENTER,210,14,GOLD)
