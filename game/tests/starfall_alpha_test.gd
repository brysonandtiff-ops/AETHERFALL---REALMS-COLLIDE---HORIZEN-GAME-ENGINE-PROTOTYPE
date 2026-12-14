extends "res://tests/starfall_match_test.gd"
const Journal := preload("res://scenes/levels/realms/unbound_reach/starfall/record.gd")

func run() -> void:
	change_scene_to_file("res://scenes/levels/realms/unbound_reach/starfall/starfall.tscn")
	await scene_changed
	current_scene.menu.choose(9)
	current_scene.menu.level(2)
	current_scene.menu.arena_button.pressed.emit()
	await scene_changed
	var w = current_scene
	check(w.arena==1 and w.selection==9 and w.difficulty==2,"Map picker keeps hero and difficulty")
	w.deploy()
	w.set_physics_process(false)
	await ticks(4)
	var f = w.player
	var a = w.fighters[3]
	var b = w.fighters[4]
	f.position = Vector3(0,0,1)
	a.position = Vector3(0,0,-2)
	b.position = Vector3(2,0,-2)
	a.immunity = 0.
	b.immunity = 0.
	w.attack(f,a,Vector3.FORWARD)
	check(a.hp<a.HEALTH[a.slot] and b.hp<b.HEALTH[b.slot],"Voltex chains once")
	var record := Journal.new()
	var path := "user://test-record-%s.cfg" % OS.get_process_id()
	record.open(path)
	f.objective = 12.
	record.result(f,true)
	record.result(f,true)
	var again := Journal.new()
	again.open(path)
	check(again.value(f.kit,"matches")==1 and again.value(f.kit,"mastery")==3,"One match, one record, saved across sessions")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	w.queue_free()
	await ticks(4)
	if not failures: print("STARFALL_ALPHA_PASS")
	quit(int(failures>0))
