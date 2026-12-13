extends SceneTree
## Bake a height-aware contact mask for stationary supports from the live layout.
## A single lookup darkens the foot of each support on the deck below it.
const RES := 1024
const SPAN := 100.0
var field := Image.create(RES,RES*2,false,Image.FORMAT_RGB8)

func _initialize() -> void:
	bake.call_deferred()

func stamp(p: Vector3, half_extent: Vector2, turn: float) -> void:
	var mid := Vector2(p.x+50.,p.z+125.)*RES/SPAN
	var distance_px := ceili((half_extent.length()+2.)*RES/SPAN)
	var origin := Vector2i(mid)
	for y in range(maxi(0,origin.y-distance_px),mini(RES*2,origin.y+distance_px)):
		for x in range(maxi(0,origin.x-distance_px),mini(RES,origin.x+distance_px)):
			var local := ((Vector2(x+.5,y+.5)-mid)*(SPAN/RES)).rotated(turn)
			var d := (local.abs()-half_extent*.91).max(Vector2.ZERO).length()
			var occlusion := .66*exp(-6.3*d)+.34*exp(-1.7*d)
			if occlusion > field.get_pixel(x,y).r:
				field.set_pixel(x,y,Color(occlusion,(p.y+8.)/48.,0.))

func bake() -> void:
	change_scene_to_file("res://scenes/levels/realms/unbound_reach/unbound_reach.tscn")
	await scene_changed
	for i in 4: await process_frame
	var level = current_scene
	for node in level.find_children("*","StaticBody3D",false,false):
		var shape: Shape3D = node.get_child(0).shape
		if shape is BoxShape3D and shape.size.y > .35 and shape.size.y > minf(shape.size.x,shape.size.z)*.5:
			stamp(node.position-Vector3.UP*shape.size.y*.5,Vector2(shape.size.x,shape.size.z)*.5,node.rotation.y)
		elif node in level.pods:
			stamp(node.position-Vector3.UP,Vector2.ONE*.65,0)
	var lamps: MultiMesh = level.get_node("ReachArchitecture/Citadel/Reliquary").multimesh
	for i in lamps.instance_count:
		var t := lamps.get_instance_transform(i)
		stamp(t.origin,Vector2.ONE*.45*t.basis.x.length(),0.)
	var out := OS.get_environment("AF_CONTACT_OUTPUT")
	if not out.is_absolute_path():
		push_error("Set AF_CONTACT_OUTPUT to the destination PNG.")
		quit(1)
		return
	var error := field.save_png(out)
	print("Footing map ",field.get_size()," ",error)
	quit(error)
