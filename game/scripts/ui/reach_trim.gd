extends RefCounted
## Paint behind the existing accessible labels. No input or focus targets of our own.
const Display := preload("res://scripts/ui/reach_display.gd")
const Runes := preload("res://scripts/ui/runes.gd")
const GOLD := Color("ffd490")
const VIOLET := Color("c69aff")
const GLACIER := Color("88efff")

static func panel(canvas: Control, area: Rect2, tint: Color) -> void:
	var a := area.position
	var b := area.end
	var cut := minf(11,area.size.y*.31)
	var rim := PackedVector2Array([
		a+Vector2(cut,0),Vector2(b.x-4,a.y),Vector2(b.x,a.y+4),
		b-Vector2(0,cut),b-Vector2(cut,0),Vector2(a.x+4,b.y),
		Vector2(a.x,b.y-4),a+Vector2(0,cut)])
	var ink := Color("090719") if Display.contrast else Color("0b081dea")
	var wine := Color("120928") if Display.contrast else Color("291036e4")
	canvas.draw_polygon(rim,PackedColorArray([wine,ink,ink,ink,wine,ink,ink,wine]))
	rim.append(rim[0])
	canvas.draw_polyline(rim,Color(GOLD,1.0 if Display.contrast else .57),1.4,true)
	var span := minf(area.size.x*.29,88)
	canvas.draw_polyline(PackedVector2Array([a+Vector2(1,cut+4),a+Vector2(cut+4,1),
		a+Vector2(span,1)]),tint,1.8,true)
	canvas.draw_polyline(PackedVector2Array([b-Vector2(1,cut+4),b-Vector2(cut+4,1),
		b-Vector2(span,1)]),tint,1.8,true)

static func meter(canvas: Control, area: Rect2, fraction: float, tint: Color, cuts := 0,
		tail := 0., tail_tint := GLACIER) -> void:
	var start := area.position
	var w := area.size.x
	var h := area.size.y
	var tip := w*clampf(fraction,0.,1.)
	canvas.draw_rect(area,Color("433354"))
	if tail > fraction:
		var span := Vector2(w*clampf(tail,0.,1.)-tip,h)
		canvas.draw_rect(Rect2(start+Vector2(tip,0),span),tail_tint)
		canvas.draw_line(start+Vector2(tip,0),start+Vector2(tip+span.x,0),tail_tint.lightened(.45),1.5)
	if tip > 0.0:
		canvas.draw_rect(Rect2(start,Vector2(tip,h)),tint.darkened(.18))
		canvas.draw_rect(Rect2(start,Vector2(tip,h*.4)),tint.lightened(.29))
		canvas.draw_line(start+Vector2(tip,0),start+Vector2(tip,h),Color.WHITE,1.4)
	for i in range(1,cuts):
		var mark := start+Vector2(w*i/cuts,0)
		canvas.draw_line(mark,mark+Vector2(-h*.35,h),Color("170e25"),1.5,true)

static func decorate(container: PanelContainer, icon: String, tint: Color) -> void:
	var style := StyleBoxEmpty.new()
	style.set_content_margin_all(7)
	container.add_theme_stylebox_override("panel",style)
	container.draw.connect(func():
		panel(container,Rect2(Vector2.ZERO,container.size),tint)
		var has_room := container.size.x >= 268 or (icon=="portal" and container.size.x>=232)
		if has_room:
			var p := Vector2(31,container.size.y*.5)
			container.draw_circle(p,21,Color(tint,.10))
			container.draw_arc(p,20,.13,TAU-.13,44,tint,1.2,true)
			container.draw_texture_rect(Runes.icon(icon),Rect2(p-Vector2.ONE*14,Vector2.ONE*28),false)
	)
	container.resized.connect(func():
		var show_icon := container.size.x >= 268 or (icon=="portal" and container.size.x>=232)
		var left := 54 if show_icon else 7
		if style.content_margin_left != left:
			style.content_margin_left = left
	)
