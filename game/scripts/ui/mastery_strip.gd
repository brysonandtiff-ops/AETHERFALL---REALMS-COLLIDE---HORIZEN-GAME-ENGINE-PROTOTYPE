extends Control
## Three earned seals stay in the same order on the gallery and result screens.
const Runes := preload("res://scripts/ui/runes.gd")
const Hall := preload("res://scripts/ui/hall_style.gd")
const Journal := preload("res://scripts/characters/trial_journal.gd")
const GOLD := Color("ffda8f")
const ICE := Color("94edff")
const MUTED := Color("c3b1dc")
const TITLES := ["Actions","Victory","Sentry fire"]
const MOTIFS := ["crystal","crown","target"]
var info: Dictionary
var heading := ""
var new_best := false
var note := ""
var earned := [false,false,false]

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 92
	size_flags_horizontal = SIZE_EXPAND_FILL
	resized.connect(queue_redraw)

func update_record(stats: Dictionary, title := "MASTERY", message := "", gained: Array = []) -> void:
	info = stats
	heading = title
	note = message
	if not gained.is_empty():
		earned = gained
	if note.is_empty():
		if info.known==0 and not info.seals[1]:
			note = "Use every action · Win · Win with fire on"
		elif not info.next.is_empty():
			note = "Try " + info.next.capitalize() + " in the Reach"
		elif not info.seals[1]:
			note = "Defeat the sentry to earn Victory"
		elif not info.seals[2]:
			note = "Win with sentry fire on from the start"
		else:
			note = "All seals earned"
	if info.unsaved:
		note = "Save unavailable · Session only"
	accessibility_name = "%s · %d of 3 seals · %d of %d actions · %s" % [
			heading,info.count,info.known,info.total,note]
	for i in 3:
		accessibility_name += " · " + TITLES[i] + (" earned" if info.seals[i] else " open")
	if info.best > 0:
		accessibility_name += " · Best " + Journal.clock(info.best)
	queue_redraw()

func _seal(point: Vector2, i: int) -> void:
	var lit: bool = info.seals[i]
	var tint := GOLD if lit else MUTED
	var fill := Color("6d3440") if lit else Color("2d1b46")
	for r in [17.,13.]:
		var path := PackedVector2Array()
		for k in 8:
			var radius: float = r if k%2==0 else r*.79
			path.append(point + Vector2.from_angle(TAU*k/8.)*radius)
		draw_colored_polygon(path,fill if r>15 else Color("160e28"))
		path.append(path[0])
		draw_polyline(path,Color(tint,1. if lit else .48),1.3,true)
	draw_texture_rect(Runes.icon(MOTIFS[i]),Rect2(point-Vector2.ONE*9,Vector2.ONE*18),false,
			Color.WHITE if lit else Color("c9b7ddae"))
	if lit:
		var p := point+Vector2(10.,10.)
		draw_circle(p,6.,Color("15303d"))
		draw_polyline([p+Vector2(-3,0),p+Vector2(-1,2),p+Vector2(3,-3)],ICE,2.,true)

func _draw() -> void:
	if info.is_empty():
		return
	draw_style_box(Hall.panel("ink"),Rect2(Vector2.ZERO,size))
	var font := Hall.body()
	var w := size.x-22.
	var compact := w < 335
	var text_size := 13 if compact else 15
	var best := "Best " + Journal.clock(info.best) if info.best > 0 else "No timed win"
	if new_best:
		best = "New best " + Journal.clock(info.best)
	var summary := "%s   %d / 3" % [heading,info.count]
	draw_string(font,Vector2(11,20),summary,HORIZONTAL_ALIGNMENT_LEFT,w*.58,text_size,GOLD)
	draw_string(font,Vector2(11,20),best,HORIZONTAL_ALIGNMENT_RIGHT,w,text_size,ICE)
	var labels := ["%d / %d" % [info.known,info.total],"Win","Fire on"] if compact else [
		"Actions %d/%d" % [info.known,info.total],"Victory","Sentry fire"]
	for i in 3:
		var x := 11.+i*w/3.
		_seal(Vector2(x+17,45),i)
		var tint := GOLD if info.seals[i] else MUTED
		draw_string(font,Vector2(x+38,50),labels[i],HORIZONTAL_ALIGNMENT_LEFT,w/3.-38,text_size,
				ICE if earned[i] else tint)
		if i<2:
			draw_line(Vector2(x+w/3.-3,35),Vector2(x+w/3.-3,55),Color("947ab973"),1.)
	draw_line(Vector2(15,66),Vector2(size.x-15,66),Color("99639977"))
	draw_string(font,Vector2(11,83),note,HORIZONTAL_ALIGNMENT_CENTER,w,text_size,Color("ffe0bb") if info.unsaved else Color("f2eaff"))
