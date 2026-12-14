extends Button
## The interactive target, binding and cooldown share one rectangle.
const Runes := preload("res://scripts/ui/runes.gd")
const Hall := preload("res://scripts/ui/hall_style.gd")
const Display := preload("res://scripts/ui/reach_display.gd")
const GOLD := Color("ffdb8b")
const CYAN := Color("90f4ff")
const INPUT_WINDOW := .100001
var glyph: Texture2D
var caption := ""
var hint := ""
var remaining := 0.0
var duration := 0.0
var ultimate := false
var practised := false
var highlight := 0.0
var charge_fraction := 1.0:
	set(value):
		if charge_fraction==value: return
		if value>=1. and charge_fraction<1. and not Display.reduced:
			highlight = 1.
			set_process(true)
		charge_fraction = value
		queue_redraw()

func setup(hero: String, token: String, slot: int, seconds: float) -> void:
	name = token.capitalize()
	focus_mode = FOCUS_NONE
	ultimate = Runes.ULTIMATES.get(hero, "") == token
	duration = seconds
	glyph = Runes.icon(token, slot, hero)
	Display.style_button(self)
	add_theme_stylebox_override("disabled", Hall.panel("glass",4))
	if ultimate:
		add_theme_stylebox_override("normal", Hall.panel("focus" if Display.contrast else "wine",4))

func refresh(label: String, binding: String, left: float) -> void:
	var key := "Cooling" if binding == "Ready" and left > 0 else binding
	if caption == label and hint == key and remaining == left:
		return
	caption = label
	hint = key
	accessibility_name = ("Ultimate " if ultimate else "") + label + " " + hint
	if remaining > 0 and left <= 0 and not Display.reduced:
		highlight = 1.
		set_process(true)
	remaining = left
	disabled = left > INPUT_WINDOW
	queue_redraw()

func _process(delta: float) -> void:
	highlight = maxf(0.,highlight-3.*delta)
	if highlight == 0.:
		set_process(false)
	queue_redraw()

func _draw() -> void:
	if not glyph:
		return
	var font := Hall.body()
	var radius := minf((size.y-34)/2.0, size.x/2.0-5)
	var center := Vector2(size.x/2.0, radius+3)
	var tint := GOLD if ultimate else CYAN
	if remaining <= 0:
		if highlight > 0.:
			draw_arc(center,radius+7.-6.*highlight,0,TAU,44,Color(tint,highlight),2.,true)
		draw_circle(center,radius,Color(tint,.22 if ultimate else .14))
		for i in 2:
			draw_arc(center,radius+1,PI*i+.34,PI*(i+1)-.34,24,Color(tint,.55),1.0,true)
	draw_texture_rect(glyph,Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2),false)
	if remaining > 0:
		draw_circle(center,radius,Color("080615c4"))
		draw_arc(center,radius,-PI/2,TAU*clampf(remaining/maxf(duration,0.01),0,1)-PI/2,48,tint,2,true)
		draw_string(font, Vector2(0,center.y+5),"%.1f" % (ceilf(remaining*10)/10), HORIZONTAL_ALIGNMENT_CENTER,size.x,17)
	elif ultimate:
		draw_arc(center,radius,0,TAU,48,Color(GOLD,.34),1.5,true)
		if charge_fraction>0.:
			draw_arc(center,radius,-PI*.5,TAU*charge_fraction-PI*.5,48,GOLD,2.4,true)
		if charge_fraction>=1. and Display.bloom:
			draw_arc(center,radius-1,0,TAU,48,Color(GOLD,.21),5.,true)
			for i in 4:
				draw_circle(center+Vector2.RIGHT.rotated(i*PI*.5)*radius,2.,Color("fffcd9"))
	if practised:
		var p := Vector2(size.x-11,11)
		draw_circle(p,7.,Color("120725"))
		draw_circle(p,7.,Color("c99657"),false,1.,true)
		draw_polyline([p+Vector2(-3,0),p+Vector2(-1,2.4),p+Vector2(3,-3)],GOLD,1.8,true)
	var font_size := 15
	while font_size > 9 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > size.x-4:
		font_size -= 1
	draw_string(font, Vector2(0,size.y-18),caption,HORIZONTAL_ALIGNMENT_CENTER,size.x,font_size)
	var key := ("ULT · " if ultimate and hint != "Cooling" else "") + hint
	draw_string(font, Vector2(0,size.y-4),key,HORIZONTAL_ALIGNMENT_CENTER,size.x,13,tint)
