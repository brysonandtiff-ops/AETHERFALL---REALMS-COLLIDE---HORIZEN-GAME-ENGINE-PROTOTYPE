extends "res://tests/reach_hero_playtest_test.gd"
## Test both GPU paths in memory. Never save over the player's preferences.
const Display := preload("res://scripts/ui/reach_display.gd")
const Hall := preload("res://scripts/ui/hall_style.gd")
const Pulse := preload("res://scripts/abilities/reach_cast.gd")
const HOME := "res://scenes/bootstrap/main.tscn"
const REACH := "res://scenes/levels/realms/unbound_reach/unbound_reach.tscn"

func run() -> void:
	var preferences := [Display.bloom,Display.reduced,Display.contrast]
	Display.bloom = false
	Display.reduced = true
	Display.contrast = true
	change_scene_to_file(HOME)
	await scene_changed
	var menu = current_scene
	menu._show_page("Display")
	check(not menu.light_fx.button_pressed and menu.still.button_pressed and menu.high.button_pressed,
			"The options reflect the loaded preferences")
	check(Hall.body() != null and Hall.title().base_font != null,"Both offline fonts load")
	menu._show_page("Practice")
	await ticks(3)
	check(menu.get_node("%Practice").scroll_vertical == 0,"Practice opens at the first card")
	menu._show_page("Heroes")
	var bearing: float = menu.roster.model_pivot.rotation.y
	await ticks(4)
	check(is_equal_approx(menu.roster.model_pivot.rotation.y,bearing),"Reduced motion holds the pose")
	for enabled in [false,true]:
		Display.bloom = enabled
		Display.reduced = false
		Display.contrast = false
		change_scene_to_file(REACH)
		await scene_changed
		await ticks(3)
		var layer := current_scene.get_node_or_null("WorldLight") as CanvasLayer
		check(is_instance_valid(layer) == enabled,"Optional world post-processing")
		if layer:
			check(layer.layer < 0 and layer.get_child(0).mouse_filter == Control.MOUSE_FILTER_IGNORE,
					"Grade stays behind HUD and ignores input")
		var practice = current_scene.hero_practice
		practice.open_picker()
		await process_frame
		var trial = await choose(practice,"Tank","CHR_KRAIT")
		trial._set_sentry_fire(false)
		check(not trial.has_node("WorldLight"),"Embedded trials share the world pass")
		trial._use_action(1)
		await ticks(2)
		var pulses := trial.get_children().filter(func(child): return child is Pulse)
		check(pulses.size() == 1 and is_instance_valid(pulses[0].glow) == enabled,"Light follows quality setting")
		trial.player_hp *= .5
		await ticks(3)
		check(trial.hud.impact > 0 and trial.hud.trailing_hp > .5,"Damage leaves a short visible trail")
		trial._protect(18.,2.,false,0.)
		trial._update_hud()
		check(trial.hud.reserve_hp == 18.,"Reserve segments reflect actual shield points")
		Display.reduced = true
		trial.player_hp *= .5
		await ticks(3)
		check(trial.hud.impact == 0 and is_equal_approx(trial.hud.trailing_hp,.25),"Reduced motion skips impact feedback")
		await ticks(60)
		check(trial.get_children().all(func(child): return child is not Pulse),"The release light expires")
	Display.bloom = preferences[0]
	Display.reduced = preferences[1]
	Display.contrast = preferences[2]
	if failures == 0:
		print("REACH_PRESENTATION_PASS: lighting modes, fonts, focus, motion, reserves and damage cues")
	quit(1 if failures else 0)
