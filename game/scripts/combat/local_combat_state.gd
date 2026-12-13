extends RefCounted
## Local prototype combat state; no networking or approved hero balance.
var team: int
var max_health: int
var health: int
var eliminations := 0
var deaths := 0

func _init(team_id: int = 0, starting_health: int = 100) -> void:
	team = team_id
	max_health = maxi(1, starting_health)
	health = max_health

func alive() -> bool:
	return health > 0

func hit(target: RefCounted, amount: int) -> int:
	if target == null or target == self or not alive() or not target.alive() or target.team == team or amount <= 0:
		return 0
	var applied: int = mini(amount, target.health)
	target.health -= applied
	if not target.alive():
		target.deaths += 1
		eliminations += 1
	return applied

func heal(amount: int) -> int:
	if not alive() or amount <= 0:
		return 0
	var applied := mini(amount, max_health - health)
	health += applied
	return applied

func respawn() -> bool:
	if alive():
		return false
	health = max_health
	return true
