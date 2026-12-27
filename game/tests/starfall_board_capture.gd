extends SceneTree
## Staged engine stills for the Starfall HUD and effect boards. Fighters are
## placed by this script, so these are layout references, not gameplay footage.
## Usage: AF_BOARD_DIR=/existing/dir godot --path game --script res://tests/starfall_board_capture.gd
const Display := preload("res://scripts/ui/reach_display.gd")
var out := OS.get_environment("AF_BOARD_DIR")
var w

func _initialize() -> void: call_deferred("run")

func still(label: String, frames := 2) -> void:
	w._update_camera(0.)
	RenderingServer.render_loop_enabled = true
	for i in frames:
		if w.hud.visible: w.hud.refresh()
		await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(out+"/"+label+".png")
	print("BOARD_STILL ",label," ",result)
	RenderingServer.render_loop_enabled = false

func clean() -> void:
	w.message_time = 0.
	w.hit_time = 0.
	w.damage_time = 0.
	w.heal_time = 0.
	if w.has_method("clear_feedback"): w.clear_feedback()
	for f in w.fighters:
		f.flash = 0.
		f.hp = f.HEALTH[f.slot]
	w.fx.reset()

func size(x: int, y: int) -> void:
	root.size = Vector2i(x,y)
	await process_frame
	await process_frame

func run() -> void:
	if out.is_empty() or not DirAccess.dir_exists_absolute(out) or DisplayServer.get_name()=="headless":
		push_error("AF_BOARD_DIR and a real display are required")
		quit(1)
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	RenderingServer.render_loop_enabled = false
	change_scene_to_file("res://scenes/levels/realms/unbound_reach/starfall/starfall.tscn")
	await scene_changed
	w = current_scene
	await size(1280,720)
	w.selection = 2
	w.deploy()
	w.set_physics_process(false)
	w.set_process(false)
	w.fly_in = false
	w.phase = w.Phase.LIVE
	w.match_time = 31.
	w.countdown = -9.
	w.clock.remaining = 119.
	w.clock.points = [28.,14.]
	w.clock.owner = 0
	# Fighters are ordered azure first, so find each side before staging it.
	for f in w.fighters: f.immunity = 0.
	var foes: Array = w.fighters.filter(func(f): return f.team==1)
	var allies: Array = w.fighters.filter(func(f): return f.team==0 and not f.human)
	w.player.position = Vector3(0,0,11)
	allies[0].position = Vector3(-5.2,0,5)
	allies[1].position = Vector3(5.2,0,5)
	foes[0].position = Vector3(-2.7,0,3.4)
	foes[1].position = Vector3(.6,0,5.2)
	foes[2].position = Vector3(3.2,0,3)
	for f in foes: f.basis = Basis.looking_at((w.player.position-f.position)*Vector3(1,0,1))
	w.yaw = -.04
	w.pitch = -.03
	w.player.charge = 64.
	allies[0].charge = 100.
	for i in 20: await process_frame
	clean()
	await still("fight",4)
	if w.has_method("push_feed"):
		var health: float = foes[1].hp
		foes[1].hp = health*.55
		foes[0].hp *= .3
		allies[1].hp = 0.
		allies[1].life = 2.
		allies[1].body.hide()
		w.push_feed(foes[0],allies[1])
		w.push_feed(w.player,foes[2])
		foes[2].hp = 0.
		foes[2].life = 3.
		foes[2].body.hide()
		w.announce(foes[0])
		w.hit_value = "24"
		w.hit_time = .3
		await still("hud_hero")
		await size(854,480)
		await still("hud_compact")
		OS.set_environment("AF_FORCE_TOUCH_UI","1")
		w.touch = true
		await size(844,390)
		await still("hud_touch")
		w.touch = false
		await size(1280,720)
		w.elim_time = 0.
		w.alert_time = 0.
		Display.contrast = true
		await still("hud_contrast")
		Display.contrast = false
		w.hit_critical = false
		w.hit_time = .3
		await still("mark_hit")
		w.mark_hit(46.,true)
		await still("mark_heal")
		w.mark_hit(46.,false,true)
		await still("mark_crit")
		w.elim_text = "ELIMINATED   "+w.Fighter.NAMES[foes[2].slot]
		w.elim_time = 1.45
		await still("mark_kill")
		w.elim_text = "ASSIST   "+w.Fighter.NAMES[foes[2].slot]
		w.elim_time = 1.
		allies[1].hp = allies[1].HEALTH[allies[1].slot]
		w.announce(allies[1])
		await still("mark_assist")
		foes[2].body.show()
	clean()
	w.hud.hide()
	var gold: Color = Color("ffb548")
	for slot in ["inside","outside"]:
		if slot=="outside":
			w.player.position = Vector3(0,0,14)
		var caster = w.player if slot=="inside" else foes[1]
		for step in [.08,.22,.42,.62]:
			w.fx.reset()
			w.fx.pulse(caster.position,7.,gold if slot=="inside" else Color("ff62e7"),caster.slot,true)
			w.fx.shell(caster,gold if slot=="inside" else Color("ff62e7"),5,7. if slot=="inside" else 3.4)
			w.fx.advance(step)
			await still("%s_%02d" % [slot,int(step*100)],1)
	w.fx.reset()
	print("BOARD_CAPTURE_PASS")
	quit()
