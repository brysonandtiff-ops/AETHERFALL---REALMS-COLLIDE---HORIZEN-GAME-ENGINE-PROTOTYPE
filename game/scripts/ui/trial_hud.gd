extends Control
## Keep the aim point and both drag zones free of interactive controls.
const Display := preload("res://scripts/ui/reach_display.gd")
const Runes := preload("res://scripts/ui/runes.gd")
const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const GOLD := Color("ffda96")
const CYAN := Color("8eefff")
var hero_id := ""
var portrait: Texture2D
var vitals := Rect2()
var objective := Rect2()
const Trim := preload("res://scripts/ui/reach_trim.gd")
var emblem: Texture2D
var trial: Node
var protection := ""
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
	var text_width := w if narrow else minf(590,w-nav.size.x-12)
	objective = Rect2(pad.x,top,text_width,94 if short else (113 if narrow else 107))
	nav.position = Vector2(pad.x + w-nav.size.x,objective.end.y+6 if narrow else pad.y)
	var font_size := 13 if text_width < 430 or short else 15
	trial.status.add_theme_font_size_override("font_size",font_size)
	trial.controls.add_theme_font_size_override("font_size",11 if text_width < 370 else (12 if text_width < 430 else 14))
	trial.status.position = objective.position+Vector2(10,29)
	trial.status.size = Vector2(text_width-20,objective.size.y-54)
	trial.controls.position = Vector2(pad.x+10,objective.end.y-24)
	trial.controls.size = Vector2(text_width-20,22)
	queue_redraw()

func _draw() -> void:
	if not trial or vitals.size.x <= 0:
		return
	var font := get_theme_default_font()
	Trim.panel(self,objective,Trim.VIOLET)
	Trim.panel(self,vitals,CYAN)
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
	var compact := width < 196
	draw_string(font,origin+Vector2(0,18),trial.character_name,HORIZONTAL_ALIGNMENT_LEFT,width,13 if compact else 15,GOLD)
	var baseline := 35 if face < 60 else 42
	draw_string(font,origin+Vector2(0,baseline),"%d / %d HP" % [maxi(0,ceili(trial.player_hp)),trial.max_hp],HORIZONTAL_ALIGNMENT_LEFT,width,15 if compact else 18)
	var meter := Rect2(origin+Vector2(0,baseline+5),Vector2(width,7))
	Trim.meter(self,meter,hp,health,10)
	draw_string(font,origin+Vector2(0,face+4),protection,HORIZONTAL_ALIGNMENT_LEFT,width,12 if compact else 14,CYAN)
	var target := "SENTRY   %d HP" % maxi(0,ceili(trial.sentry_hp))
	draw_string(font,objective.position+Vector2(10,19),target,HORIZONTAL_ALIGNMENT_LEFT,-1,14,GOLD)
	draw_string(font,objective.position+Vector2(120,19),resource,HORIZONTAL_ALIGNMENT_RIGHT,objective.size.x-130,13,CYAN)
	if ultimate_slot >= 0:
		var left: float = trial.cooldowns[ultimate_slot]
		var state := "READY" if left <= 0 else "%.1fs" % (ceilf(left*10)/10)
		var point := Vector2(trial.action_grid.get_rect().get_center().x,trial.action_grid.position.y-23)
		var banner := Rect2(point-Vector2(105,13),Vector2(210,26))
		Trim.panel(self,banner,GOLD if left<=0.0 else Trim.VIOLET)
		var total: float = trial.action_cooldowns[ultimate_slot]
		Trim.meter(self,Rect2(banner.position+Vector2(12,22),Vector2(186,2)),1.-left/maxf(.01,total),GOLD)
		draw_string(font,banner.position+Vector2(0,18),"ULT   ·   "+ultimate_name+"   ·   "+state,HORIZONTAL_ALIGNMENT_CENTER,210,13,GOLD)
