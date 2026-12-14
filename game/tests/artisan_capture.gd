extends "res://tests/reach_hero_playtest_test.gd"
## Capture a deterministic playtest sequence with Godot's real viewport.
## Use --fixed-fps 24 and set AF_ARTISAN_MOVIE_DIR to a writable directory.
var seq := 0
var path := ""

func record(count: int, label := "") -> void:
	for i in count:
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if not label.is_empty() and i == count/2:
			check(img.save_png(path.path_join(label+".png"))==OK,label)
		check(img.save_jpg(path.path_join("%04d.jpg"%seq),.96)==OK,"Write frame")
		seq += 1

func run() -> void:
	path = OS.get_environment("AF_ARTISAN_MOVIE_DIR")
	if DisplayServer.get_name()=="headless" or not path.is_absolute_path() or not DirAccess.dir_exists_absolute(path):
		quit(1)
		return
	change_scene_to_file("res://scenes/bootstrap/main.tscn")
	await scene_changed
	var menu = current_scene
	await record(38,"Home")
	menu._show_page("Heroes")
	for item in [["Support",0],["Damage",1],["Archive",1]]:
		menu.roster._show_group(item[0],item[1])
		await record(22,menu.roster.selected.id)
	menu.enter_button.pressed.emit()
	await scene_changed
	var reach = current_scene
	await ticks(6)
	await record(26,"Arrival")
	var practice = reach.hero_practice
	practice.open_picker()
	await process_frame
	for item in [["Support","CHR_Temporis",4],["Archive","CHR_Korvex",1],["Damage","CHR_Syphra",4]]:
		RenderingServer.render_loop_enabled = false
		var trial = await choose(practice,item[0],item[1])
		trial._set_sentry_fire(false)
		trial.player.position.z = -1.82 if item[1] == "CHR_Syphra" else -1.35
		await ticks(6)
		RenderingServer.render_loop_enabled = true
		trial.buttons[item[2]].pressed.emit()
		await record(23,item[1]+"-cast")
		check(trial.cooldowns[item[2]]>0.0,"World cast "+item[1])
		trial._set_first_person(true)
		trial.buttons[0].pressed.emit()
		await record(19,item[1]+"-view")
		nav(trial,"Heroes").pressed.emit()
		await process_frame
	print("ARTISAN_FRAMES ",seq," errors ",failures)
	quit(int(failures > 0))
