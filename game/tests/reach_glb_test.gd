extends SceneTree
## Reject both a primitive fallback and a runtime-generated ArrayMesh. The path
## must point back to an imported model, including on the instanced scenery.
const Parts := preload("res://scenes/levels/realms/unbound_reach/reach_parts.gd")
const MAP := preload("res://scenes/levels/realms/unbound_reach/unbound_reach.tscn")
const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const Factory := preload("res://scripts/characters/hero_trial_factory.gd")
var failures := 0
var models := {}
var draws := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)

func inspect(node: Node, mesh: Mesh) -> void:
	check(mesh is ArrayMesh and ".glb::" in mesh.resource_path, "No source GLB for " + str(node.get_path()))
	if mesh:
		models[mesh.resource_path.get_file().get_slice("::",0)] = true
	draws += 1

func audit(branch: Node) -> void:
	for item in branch.find_children("*","MeshInstance3D",true,false):
		inspect(item,item.mesh)
	for batch in branch.find_children("*","MultiMeshInstance3D",true,false):
		inspect(batch,batch.multimesh.mesh)

func run() -> void:
	change_scene_to_packed(MAP)
	await scene_changed
	for i in 4: await process_frame
	audit(current_scene)
	for file in ["Realm.glb","Reliefs.glb","Citadel.glb","Sentry.glb","Bracer.glb"]:
		check(models.has(file),"Missing "+file)
	for fx in ["Spark","Sigil","Tendrils","Veil","Spore","Dome"]:
		check(Parts.mesh(fx).get_aabb().has_volume(),fx+" must have depth")
	check(current_scene.get_node("Sun").shadow_enabled,"Sun shadows")
	var count := 0
	for role in Catalog.GROUPS:
		for hero in Catalog.GROUPS[role]:
			var trial := Factory.create(hero,role)
			trial.use_reach_arena(func(): pass,func(): pass,false)
			root.add_child(trial)
			await physics_frame
			trial._use_action(0)
			audit(trial)
			count += 1
			trial.queue_free()
			await process_frame
	check(count == 32,"Trial roster")
	if not failures:
		print("REACH_GLB_PASS: ",draws," mesh bindings across the live map and ",count," hero trials")
	quit(1 if failures else 0)
