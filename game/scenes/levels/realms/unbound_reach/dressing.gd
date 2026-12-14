extends Node
## Art pass on the existing range, not an alternate map. Decorative pieces stay out of the four ingress lanes.
const PALE := Color("9395ae")
const BASE := Color("4b5068")
const BRASS := Color("aa8654")
const Architecture := preload("res://scenes/levels/realms/unbound_reach/reach_architecture.gd")
var w

func _ready() -> void:
	w = get_parent()
	call_deferred("dress")

func pier(p: Vector3, height: float, width: float) -> void:
	w.box("PierFoot",p+Vector3.UP*0.21,Vector3(width*1.45,0.42,width*1.4),BASE)
	w.box("PierShaft",p+Vector3.UP*(height/2.0+0.2),Vector3(width,height,width),PALE)
	w.box("PierCornice",p+Vector3.UP*(height+0.22),Vector3(width*1.44,0.32,width*1.4),BASE)
	w.box("CorniceTrim",p+Vector3.UP*(height+0.40),Vector3(width*1.34,0.12,width*1.3),BRASS,false)

func dress() -> void:
	# Ruin pairs frame eight short parapets; keep the axial routes open.
	for i in range(8):
		var a := TAU*(i+0.5)/8.0
		var p := Vector3(cos(a)*13.85,0,sin(a)*13.85)
		var t := Vector3(-sin(a),0,cos(a))
		pier(p-t*1.5,2.15+i%3*0.6,0.76)
		var wall: Node3D = w.box("BrokenArc",p+Vector3.UP*0.52,Vector3(2.9,1.04,0.75),PALE)
		wall.rotation.y = -a-PI/2
		var cap: Node3D = w.box("ArcCap",p+Vector3.UP*1.09,Vector3(3.10,0.16,0.91),BRASS,false)
		cap.rotation.y = wall.rotation.y
	# On each corner the remnants rise on the outer rim, not in the intended inward sightline.
	for key in ["A","B","C","D"]:
		var p: Vector3 = w.stops[key]
		var outer := Vector3(signf(p.x),0,signf(p.z)).normalized()
		var side := Vector3(-outer.z,0,outer.x)
		for i in range(3): pier(p+outer*(4.0-absf(i-1)*0.2)+side*(i-1)*2.7,3.0+i*1.1,0.82)
	for side in [-1,1]:
		pier(Vector3(33+side*7.25,6,-6.5),4.25,0.85)
		pier(Vector3(-32,2,side*5.5),4.45,1.07)
	# Obsidian hub: side ribs and roof edges leave the forward view clear.
	for side in [-1,1]:
		pier(Vector3(side*8.5,28,59),5.0,0.55)
		pier(Vector3(side*7.4,28,66),5.0,0.65)
		w.box("OverlookRoofWing",Vector3(side*8.1,33.45,62.15),Vector3(2.1,0.40,12.5),BASE,false)
	w.box("OverlookRearLintel",Vector3(0,33.45,66.7),Vector3(15.5,0.38,1.3),BASE,false)
	var architecture := Architecture.new()
	architecture.name = "ReachArchitecture"
	w.add_child(architecture)
	architecture.build(w)
