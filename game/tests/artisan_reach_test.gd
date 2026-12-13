extends "res://tests/tank_reach_views_test.gd"
## Use normal hero selection and cast with live kit prerequisites for the new rigs.
const Display := preload("res://scripts/ui/reach_display.gd")
const Effect := preload("res://scripts/abilities/reach_cast.gd")

func run() -> void:
	Display.reduced = false
	capture_dir = OS.get_environment("AF_ARTISAN_CAPTURE_DIR")
	change_scene_to_file("res://scenes/bootstrap/main.tscn")
	await scene_changed
	check(current_scene.get_node("CommandHall/Belfry").multimesh.instance_count >= 9, "3D hall skyline")
	current_scene.get_node("%EnterRange").pressed.emit()
	await scene_changed
	var reach := current_scene as Node3D
	await ticks(3)
	var city := reach.get_node("ReachArchitecture/Citadel")
	for part in ["Reliquary","Corinth","Rosette","Nightbloom","Belfry"]:
		var source: MultiMesh = city.get_node(part).multimesh
		check(source.instance_count > 0 and source.mesh.get_aabb().has_volume(), part+" GLB loaded")
		var pbr := false
		for index in source.mesh.get_surface_count():
			var mat := source.mesh.surface_get_material(index) as StandardMaterial3D
			if mat and mat.albedo_texture and mat.normal_enabled and mat.normal_texture and mat.roughness_texture:
				pbr = true
		check(pbr,part+" has PBR textures")
	var practice: Node = reach.hero_practice
	press_key(KEY_F2)
	await process_frame
	var count := 0
	for role in ["Support","Archive"]:
		for entry in Catalog.GROUPS[role]:
			if entry.id in ["CHR_Cupcake","CHR_Pipspark"]:
				check(entry.preview and not entry.get("reach_rig",false), "Retain original preview for "+entry.id)
				continue
			var trial := await choose(practice,role,entry.id)
			check(trial.viewmodel != null and trial.world_motion != null,entry.id+" launches both models")
			if not trial.viewmodel or not trial.world_motion:
				quit(1)
				return
			trial._set_sentry_fire(false)
			count += 1
			for clip in [&"Victory",&"Defeat",&"Flinch"]:
				check(trial.world_motion.has_animation(clip),entry.id+" imports "+clip)
			await test_views(trial,entry.id)
			await warm_up(trial,entry.id,0)
			var before := trial.get_children().filter(func(n): return n is Effect).size()
			trial._use_action(0)
			trial._use_action(0)
			var released := trial.get_children().filter(func(n): return n is Effect).size()
			check(released == before+1,entry.id+" cooldown blocks duplicate effects")
			trial._finish(true)
			check(trial.world_motion.current_animation == "Victory","Outcome plays the win clip")
			trial.reset_trial()
			await ticks(2)
			check(trial.get_children().all(func(n): return not n is Effect),"Retry cleared spell visuals")
			nav(trial,"Heroes").pressed.emit()
			await process_frame
	check(count == 8 and casts == 34,"Six Support and two Archive rigs, 34 action slots")
	if failures == 0:
		print("ARTISAN_REACH_PASS: GLB skyline, 5 environment pieces, 8 heroes, 34 dual-rig casts, outcome and reset")
	quit(int(failures > 0))
