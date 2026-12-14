extends Control

const HIT_DURATION := 0.19
const OUTLINE := Color("121124")
const DETAIL := Color("ece5f5")
const TARGET := Color("ffd390")

var gap_tenths := 0
var aimed := false
var primary_ready := true
var hit_left := 0.0

func update_sight(target_visible: bool, ready: bool, gap := 0) -> void:
	if aimed == target_visible and primary_ready == ready and gap_tenths == gap:
		return
	gap_tenths = gap
	aimed = target_visible
	primary_ready = ready
	queue_redraw()

func confirm_hit() -> void:
	hit_left = HIT_DURATION
	queue_redraw()

func reset_sight() -> void:
	hit_left = 0.0
	update_sight(false, true)
	queue_redraw()

func _process(delta: float) -> void:
	if hit_left > 0.0:
		hit_left = maxf(0.0, hit_left - delta)
		queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var color := TARGET if aimed else DETAIL
	for i in 4:
		var start := i*PI*.5+.39
		draw_arc(center,14,start,start+.79,10,OUTLINE,2.8,true)
		draw_arc(center,14,start,start+.79,10,TARGET if aimed else Color("8ae9ff"),1.1,true)
	for direction in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var inner: Vector2 = center + direction * 5.0
		var outer: Vector2 = center + direction * 9.0
		draw_line(inner, outer, OUTLINE, 3.4, true)
		draw_line(inner, outer, color, 1.4, true)
	draw_circle(center, 2.6, OUTLINE, true, -1.0, true)
	draw_circle(center, 1.3, color if primary_ready else Color("a38a9e"), true, -1.0, true)
	if gap_tenths > 0:
		var face := preload("res://scripts/ui/hall_style.gd").body()
		var caption := "MOVE %.1f m CLOSER" % (gap_tenths*.1)
		var start := center + Vector2(-64,34)
		draw_string_outline(face,start,caption,HORIZONTAL_ALIGNMENT_CENTER,128,14,4,OUTLINE)
		draw_string(face,start,caption,HORIZONTAL_ALIGNMENT_CENTER,128,14,TARGET)
	elif aimed:
		draw_arc(center,12,0,TAU,36,TARGET,1.4,true)
	if hit_left <= 0.0:
		return
	var fade := clampf(hit_left / 0.095, 0.0, 1.0)
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var inner: Vector2 = center + corner * 7.0
		var outer: Vector2 = center + corner * 14.0
		draw_line(inner, outer, Color(OUTLINE, fade), 4.4, true)
		draw_line(inner, outer, Color(TARGET, fade), 2.3, true)
