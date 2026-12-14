extends "res://tests/starfall_match_test.gd"

func run() -> void:
	Display.reduced = false
	var w = await launch(2)
	check(w.fly_in and w.camera.position.y>8. and not w.view.visible,"Sanctuary approach")
	var left: float = w.countdown
	press_key(KEY_ENTER)
	await ticks(2)
	check(not w.fly_in and w.view.visible and w.countdown>left-.1,"Skip preserves countdown")
	Display.reduced = true
	w.begin()
	await ticks(2)
	check(not w.fly_in and w.view.visible,"Still start")
	w.queue_free()
	await ticks(4)
	if not failures: print("STARFALL_ARRIVAL_PASS")
	quit(int(failures>0))
