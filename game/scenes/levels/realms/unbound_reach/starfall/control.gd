extends RefCounted
## One authoritative control clock, advanced at the simulation tick.
const NEUTRAL := 2
const LIMIT := 150.
const LOCK_TIME := 2.25
const WIN := 100.
const RATE := 2.5
var remaining := LIMIT
var points := [0.,0.]
var carry := [0.,0.]
var owner := NEUTRAL
var challenger := NEUTRAL
var progress := 0.
var contested := false
var overtime := false
var winner := -1

func tick(delta: float, azure: int, rose: int) -> void:
	if winner >= 0: return
	remaining = maxf(0.,remaining-delta)
	contested = azure > 0 and rose > 0
	var here := 0 if azure else (1 if rose else NEUTRAL)
	if not contested:
		if here != NEUTRAL and here != owner:
			if here != challenger:
				progress = 0.
				challenger = here
			progress = minf(1.,progress+delta/LOCK_TIME)
			if progress >= 1.:
				owner = here
				progress = 0.
				challenger = NEUTRAL
		else:
			progress = maxf(0.,progress-delta/LOCK_TIME)
			if progress == 0.: challenger = NEUTRAL
		# A lone challenger stops the clock as soon as they enter the ward.
		if owner != NEUTRAL and (here == NEUTRAL or owner == here):
			carry[owner] += RATE*delta
			var awarded := floori(carry[owner]+.000001)
			carry[owner] -= awarded
			points[owner] = minf(WIN,points[owner]+awarded)
			if points[owner] >= WIN:
				winner = owner
	if remaining == 0. and winner < 0:
		var lead := 0 if points[0] > points[1] else 1
		overtime = contested or is_equal_approx(points[0],points[1]) or (here != NEUTRAL and here != lead)
		if not overtime: winner = lead
