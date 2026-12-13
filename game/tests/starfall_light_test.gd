extends "res://tests/reach_hero_playtest_test.gd"
## Test visual state and budgets. Pixel quality is reviewed in the native run.
const Display := preload("res://scripts/ui/reach_display.gd")
const MAP := "res://scenes/levels/realms/unbound_reach/starfall/starfall.tscn"

func exercise(preset: int, still: bool) -> void:
	Display.graphics = preset
	Display.reduced = still
	Display.bloom = preset != Display.Graphics.PERFORMANCE
	change_scene_to_file(MAP)
	await scene_changed
	var w = current_scene
	w.deploy()
	await ticks(3)
	var fx = w.fx
	var p = w.player
	var light = w.court_light
	var clock = w.clock
	var limited := preset == Display.Graphics.PERFORMANCE
	check(w.has_node("Embers")== (not still and not limited),"Atmosphere budget")
	check(light.floor_materials.size()>=3,"Starfall footing mask")
	check((fx.flash!=null)==(not still and not limited),"One optional light")
	clock.tick(1.125,1,0)
	w.update_ward(clock,.1)
	check(is_equal_approx(light.ink.get_shader_parameter("progress"),.5),"Half-way capture")
	clock.tick(.4,1,1)
	w.update_ward(clock,.1)
	check(light.ink.get_shader_parameter("contested") and is_equal_approx(clock.progress,.5),"Contest holds fill")
	clock.tick(1.25,1,0)
	w.paint_ward(clock.owner)
	w.update_ward(clock,.1)
	check(light.held_by==0 and light.crystal.get_shader_parameter("hue")==w.AURAS[0],"Possession drives crystal")
	check((light.change==1.)==still,"Reduced motion skips takeover wave")
	var origin: Vector3 = p.position
	for i in 48:
		var slot := i%6
		fx.pulse(origin,3.,Color.GOLD,slot,true)
		fx.ray(origin,origin+Vector3.FORWARD*5.,Color.BLUE,.08,slot)
		fx.shell(p,Color.RED,5,2.)
	check(fx.running.size()<= (14 if limited else 38),"Batch budget on simultaneous casts")
	check(fx.running.size()==fx.get_child_count()-int(fx.flash!=null),"Pool has no duplicates")
	for item in fx.running:
		check(".glb::" in item.mesh.resource_path,"Every spell uses imported meshes")
	fx.advance(1.)
	check(fx.running.is_empty() and (not fx.flash or not fx.flash.visible),"Effects expire")
	var count: int = fx.get_child_count()
	fx.pulse(origin,3.,Color.GOLD,2,true)
	check(fx.get_child_count()==count,"Repeat cast reuses storage")
	p.burst.trigger(p.burst.Kind.HEAL,24.,origin)
	check(p.burst.visible!=still,"Contact visibility follows motion preference")
	w.pause_play()
	var elapsed: float = p.burst.elapsed
	await ticks(8)
	check(is_equal_approx(fx.running.front().age,0.) and p.burst.elapsed==elapsed,"Pause freezes cast and contact")
	w.resume_play()
	w.phase = w.Phase.LIVE
	w.request(0)
	await ticks(2)
	check(fx.running.front().age>0.,"Simulation resumes")
	w.clock.winner = 0
	w._finish()
	check(fx.running.is_empty() and not p.burst.visible,"Results clear effects")
	w.begin()
	check(light.change==1. and light.held_by==2 and light.age==0.,"Rematch clears possession")
	check(w.view.cast_light==0. and w.view.rim.light_color==w.view.resting_color,"Reset arm lighting")
	w.queue_free()
	await ticks(4)

func run() -> void:
	Display.sound = false
	Display.music = false
	for mode in Display.Graphics.values():
		await exercise(mode,false)
	await exercise(Display.Graphics.QUALITY,true)
	if not failures: print("STARFALL_LIGHT_PASS: capture, contest, pause, bounded pools, GLBs, rematch, reduced motion and all three presets")
	quit(int(failures>0))
