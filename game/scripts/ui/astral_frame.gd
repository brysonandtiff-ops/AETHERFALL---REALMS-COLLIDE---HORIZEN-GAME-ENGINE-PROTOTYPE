extends Control
## Non-interactive orbit and illuminated corner details behind the selected model.
const Display := preload("res://scripts/ui/reach_display.gd")
var phase := 0.0
var centered := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(queue_redraw)

func _process(delta: float) -> void:
	if not is_visible_in_tree() or Display.reduced:
		return
	phase += delta * 0.12
	queue_redraw()

func _draw() -> void:
	var middle := size * Vector2(0.5 if centered else 0.71,0.5 if centered else 0.43)
	var radius := minf(size.y*0.44,size.x*0.42)
	var gold := Color("ffda98a5")
	for i in 9:
		draw_circle(middle, radius*(1.26-i*0.103),Color(0.64,0.13,1.0,0.045),true,-1,true)
	for rad in [0.84,0.97,1.00]:
		draw_arc(middle,radius*rad,0,TAU,100,Color("ce8cfd71"),1.0,true)
	for k in 16:
		var angle := k*TAU/16.0 + phase
		var arm := Vector2.from_angle(angle)
		var tangent := arm.orthogonal()
		var p := middle + arm*radius*0.97
		draw_line(p,p-arm*radius*0.08,gold,1.0,true)
		if k % 2 == 0:
			draw_colored_polygon([p+arm*8,p+tangent*3,p-arm*8,p-tangent*3],gold)
			draw_arc(middle,radius*0.93,angle+0.08,angle+0.7,20,gold,1.2,true)
	for j in 32:
		var a := TAU*j/32 + phase
		var dir := Vector2.from_angle(a)
		var point := middle + dir*radius
		var bloom := 0.5 + 0.5*cos(j*4.935+phase*14)
		draw_line(point,point+dir*radius*(.026+.046*bloom),Color(1,.89,.56,bloom),1.4,true)
		if j%4 == 0:
			var tangent := dir.orthogonal()
			draw_polyline([point-tangent*8,point+dir*19,point+tangent*8],gold,1.1,true)
	for j in 41:
		var drift := Vector2(fposmod(j*.618+.009*sin(phase*3+j),1.0),fposmod(j*.33-phase*.22,1.0))
		var opacity := .35+.34*sin(j+phase*8)
		var pos := drift*size
		draw_circle(pos,1.8,Color(1,.81,.46,opacity))
		draw_line(pos-Vector2.UP*4,pos+Vector2.UP*4,Color(1,.78,.58,opacity*.57),.9,true)
	for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
		var d: Vector2 = Vector2.ONE-2*corner
		var origin: Vector2 = size*corner + d*9
		draw_polyline([origin+Vector2(46*d.x,0),origin+Vector2(11*d.x,0),origin+Vector2(0,11*d.y),origin+Vector2(0,46*d.y)],gold,1.6,true)
		draw_circle(origin+d*5,2.5,gold,true)
