extends "res://scripts/levels/starfall_greybox.gd"
## Isolated V2 visual integration. V1 repaired physics retained for this checkpoint.
## Imported static and moving collision are NOT enabled yet.
const V2_VISUAL = preload("res://assets/maps/starfall/v2e/Starfall_Arena_Greybox_V2e.glb")
var v2_visual: Node3D

func make_arena() -> void:
	super.make_arena()
	# Hide only the procedural arena meshes; keep original collision and objective markers.
	for child in get_children():
		if child is StaticBody3D or child.name.begins_with("ObservatoryEnvelope"):
			for part in child.get_children():
				if part is MeshInstance3D:
					part.hide()
	v2_visual = V2_VISUAL.instantiate() as Node3D
	v2_visual.name = "V2ImportedVisual"
	add_child(v2_visual)
	freeze_animation(v2_visual)

func freeze_animation(node: Node) -> void:
	if node is AnimationPlayer:
		node.stop()
		node.active = false
	for child in node.get_children():
		freeze_animation(child)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	status.text = status.text.replace("GREYBOX V1", "V2 VISUAL / V1 PHYSICS")
