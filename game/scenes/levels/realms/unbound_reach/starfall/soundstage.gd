extends Node
## What the body feels: placed footsteps, low-health heartbeat and view shake.
## It only observes positions and health, so LAN guests get the same cues.
const Display := preload("res://scripts/ui/reach_display.gd")
const LOW := .3
var game
var last := {}
var travelled := {}
var health := -1.
var beat := 0.
var trauma := 0.
var clock := 0.
var steps := 0
var voices: Array[AudioStreamPlayer3D] = []

func jolt(amount: float) -> void:
	if not Display.reduced: trauma = minf(1.,trauma+amount)

func reset() -> void:
	last.clear()
	travelled.clear()
	health = -1.
	beat = 0.
	trauma = 0.

# Rotation only. Aim is read from yaw and pitch, so shake never moves a shot.
func offset() -> Vector3:
	var power := trauma*trauma*.022
	return Vector3(sin(clock*47.)*power,sin(clock*39.+1.7)*power,sin(clock*31.+.6)*power*1.4)

func advance(delta: float) -> void:
	clock += delta
	trauma = maxf(0.,trauma-delta*1.9)
	var hero = game.player
	if health>0. and hero.hp<health-.5: jolt(clampf((health-hero.hp)/70.,.12,.7))
	health = hero.hp
	beat -= delta
	if hero.hp>0. and hero.health_ratio()<LOW and beat<=0.:
		beat = lerpf(.62,1.02,hero.health_ratio()/LOW)
		_bank().cue("Heart",-19.)
	for f in game.fighters: _walk(f)

func _walk(f) -> void:
	var from: Vector3 = last.get(f,f.position)
	last[f] = f.position
	var move: Vector3 = f.position-from
	var span := Vector2(move.x,move.z).length()
	# Ignore respawn jumps, falls and air time.
	if f.hp<=0. or span>1.4 or absf(move.y)>span*1.2+.02: return
	var stride := 2.75 if f.role=="Tank" else 2.2
	travelled[f] = travelled.get(f,0.)+span
	if travelled[f]<stride: return
	travelled[f] = 0.
	steps += 1
	var clip := ("StepHeavy" if f.role=="Tank" else "StepLight")+("A" if steps%2 else "B")
	if f.human: _bank().cue(clip,-31.,randf_range(.95,1.05))
	else: _place(f,clip)

func _place(f, clip: String) -> void:
	if not Display.sound or not _bank().clips.has(clip): return
	if f.position.distance_squared_to(game.player.position)>784.: return
	if voices.size()<8:
		var voice := AudioStreamPlayer3D.new()
		voice.unit_size = 5.
		voice.max_distance = 28.
		add_child(voice)
		voices.append(voice)
	var voice := voices[steps%voices.size()]
	voice.position = f.position
	voice.stream = _bank().clips[clip]
	# An approaching opponent must be heard over your own team.
	voice.volume_db = -26. if f.team==game.player.team else -11.
	voice.pitch_scale = randf_range(.94,1.06)
	voice.play()

func _bank() -> Node:
	return get_node("/root/ReachDisplay")
