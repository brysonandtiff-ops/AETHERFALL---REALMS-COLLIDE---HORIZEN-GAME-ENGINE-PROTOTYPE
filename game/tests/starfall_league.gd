extends SceneTree
## Long-running offline balance probe. Use --fixed-fps 60 -s tests/starfall_league.gd -- <level> <matches>
const MAP := "res://scenes/levels/realms/unbound_reach/starfall/starfall.tscn"
const Display := preload("res://scripts/ui/reach_display.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var level := clampi(int(args[0]),0,2) if args.size()>0 else 1
	var count := maxi(int(args[1]),1) if args.size()>1 else 1
	Display.sound = false
	Display.music = false
	Display.graphics = Display.Graphics.PERFORMANCE
	Display.reduced = true
	change_scene_to_file(MAP)
	await scene_changed
	var w = current_scene
	w.set_physics_process(false)
	w.difficulty = level
	w.deploy()
	w.player.human = false
	var wins := [0,0,0]
	for i in count:
		w.rng.seed = 600000+level*10000+i
		for f in w.fighters: f.team = int(w.fighters.find(f) >= 3) ^ (i%2)
		w.begin()
		for f in w.fighters:
			f.motion.active = false
			f.burst.process_mode = Node.PROCESS_MODE_DISABLED
		while not w.finished and w.match_time<360.:
			await physics_frame
			w.simulate(1./60.,Callable())
		var recoveries := 0
		var deaths := 0
		for f in w.fighters:
			recoveries += f.recoveries
			deaths += f.deaths
		var winner: int = w.clock.winner if w.finished else 2
		wins[winner] += 1
		print("MATCH ",level," ",i," ",winner," ",int(w.match_time)," ",w.clock.points[0]," ",w.clock.points[1]," ",recoveries," ",deaths)
	print("TOTAL ",level," ",wins)
	w.queue_free()
	await process_frame
	quit(int(wins[2]>0))
