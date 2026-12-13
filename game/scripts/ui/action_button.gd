extends Button
## The interactive target, binding and cooldown share one rectangle.
const Runes := preload("res://scripts/ui/runes.gd")
const Display := preload("res://scripts/ui/reach_display.gd")
const GOLD := Color("ffdb8b")
const CYAN := Color("90f4ff")
var glyph: Texture2D
var caption := ""
var hint := ""
var remaining := 0.0
var duration := 0.0
var ultimate := false

func setup(hero: String, token: String, slot: int, seconds: float) -> void:
	name = token.capitalize()
	focus_mode = FOCUS_NONE
	ultimate = Runes.ULTIMATES.get(hero, "") == token
	duration = seconds
	glyph = Runes.icon(token, slot, hero)
	Display.style_button(self)
	add_theme_stylebox_override("disabled", Display.plate(Color("6c5b84"),Color("100c1ef0"),4))
	if ultimate:
		add_theme_stylebox_override("normal", Display.plate(GOLD,Color("492039"),4))

func refresh(label: String, binding: String, left: float) -> void:
	var key := "Cooling" if binding == "Ready" and left > 0 else binding
	if caption == label and hint == key and remaining == left:
		return
	caption = label
	hint = key
	accessibility_name = ("Ultimate " if ultimate else "") + label + " " + hint
	remaining = left
	disabled = left > 0
	queue_redraw()

func _draw() -> void:
	if not glyph:
		return
	var font := get_theme_default_font()
	var radius := minf((size.y-34)/2.0, size.x/2.0-5)
	var center := Vector2(size.x/2.0, radius+3)
	var tint := GOLD if ultimate else CYAN
	if remaining <= 0:
		draw_circle(center,radius,Color(tint,.12 if ultimate else .075))
		for i in 2:
			draw_arc(center,radius+1,PI*i+.34,PI*(i+1)-.34,24,Color(tint,.55),1.0,true)
	draw_texture_rect(glyph,Rect2(center-Vector2.ONE*radius,Vector2.ONE*radius*2),false)
	if remaining > 0:
		draw_circle(center,radius,Color("080615e0"))
		draw_arc(center,radius,-PI/2,TAU*clampf(remaining/maxf(duration,0.01),0,1)-PI/2,48,tint,2,true)
		draw_string(font, Vector2(0,center.y+5),"%.1f" % (ceilf(remaining*10)/10), HORIZONTAL_ALIGNMENT_CENTER,size.x,14)
	elif ultimate:
		draw_arc(center,radius,0,TAU,48,GOLD,1.5,true)
	var font_size := 13
	while font_size > 9 and font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > size.x-4:
		font_size -= 1
	draw_string(font, Vector2(0,size.y-18),caption,HORIZONTAL_ALIGNMENT_CENTER,size.x,font_size)
	var key := ("ULT · " if ultimate and hint != "Cooling" else "") + hint
	draw_string(font, Vector2(0,size.y-4),key,HORIZONTAL_ALIGNMENT_CENTER,size.x,12,tint)
