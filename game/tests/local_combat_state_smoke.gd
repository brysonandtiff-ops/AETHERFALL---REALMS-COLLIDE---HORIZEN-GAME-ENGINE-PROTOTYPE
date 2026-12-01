extends SceneTree
const Combat = preload("res://scripts/combat/local_combat_state.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: " + label)

func _initialize() -> void:
	var a = Combat.new(0, 100)
	var b = Combat.new(1, 100)
	var ally = Combat.new(0, 100)
	check(a.hit(ally, 20) == 0 and ally.health == 100, "friendly fire blocked")
	check(a.hit(a, 20) == 0, "self damage blocked")
	check(a.hit(b, -1) == 0, "negative damage blocked")
	check(a.hit(b, 30) == 30 and b.health == 70, "enemy damage")
	check(b.heal(50) == 30 and b.health == 100, "healing capped")
	check(a.hit(b, 150) == 100 and not b.alive(), "lethal damage clamped")
	check(a.eliminations == 1 and b.deaths == 1, "elimination counted")
	check(a.hit(b, 20) == 0 and a.eliminations == 1, "no duplicate elimination")
	check(b.hit(a, 20) == 0 and b.heal(20) == 0, "dead actor cannot act")
	check(b.respawn() and b.health == 100 and b.deaths == 1, "respawn retains counters")
	check(not b.respawn(), "live actor cannot respawn")
	if failures == 0:
		print("PASS: local combat state")
	quit(0 if failures == 0 else 1)
