extends Node
## What the body feels: placed footsteps, low-health heartbeat and view shake.
## It only observes positions and health, so LAN guests get the same cues.
const Display := preload("res://scripts/ui/reach_display.gd")
const LOW := .3
const Lines := preload("voice_lines.gd")
var game
var last := {}
var travelled := {}
var health := -1.
var beat := 0.
var trauma := 0.
var clock := 0.
var steps := 0
var poses := {}
var alive := {}
var hush := 0.
var rest := {}
var caption := ""
var caption_left := 0.
var voices: Array[AudioStreamPlayer3D] = []

func jolt(amount: float) -> void:
	if not Display.reduced: trauma = minf(1.,trauma+amount)

func reset() -> void:
	last.clear()
	travelled.clear()
	poses.clear()
	alive.clear()
	rest.clear()
	hush = 0.
	caption_left = 0.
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
	hush -= delta
	caption_left -= delta
	for f in game.fighters:
		if f.hp>0. and alive.get(f,true)==false: speak(f,"back")
		alive[f] = f.hp>0.
		rest[f] = rest.get(f,0.)-delta
		_pose(f,(f.position-last.get(f,f.position))/delta,delta)
		_walk(f)

# Ultimates always speak. Other lines wait their turn so a fight stays readable.
func speak(f, event: String) -> void:
	var hero: String = f.kit.trim_prefix("CHR_")
	if not Lines.LINES.has(hero): return
	if event!="ult" and (hush>0. or rest.get(f,0.)>0. or (event=="back" and f!=game.player)): return
	if event!="ult" and f!=game.player and f.position.distance_to(game.player.position)>20.: return
	hush = 2.6
	rest[f] = 9.
	caption = f.NAMES[f.slot]+":  "+Lines.LINES[hero][event]
	caption_left = 2.4
	_bank().say(hero,event)

# A light procedural layer on top of the authored clips: lean into movement,
# settle on landing and recoil from hits. Models and clips are not edited.
func _pose(f, speed: Vector3, delta: float) -> void:
	if f.hp<=0. or Display.reduced or speed.length()>60.: return
	var p: Dictionary = poses.get_or_add(f,{"lean":Vector2.ZERO,"fall":0.,"squash":0.,"jolt":0.,"flash":0.})
	var local: Vector3 = f.basis.inverse()*speed
	p.lean = p.lean.lerp(Vector2(clampf(local.z,-9.,9.)*.017,-clampf(local.x,-8.,8.)*.014),1.-exp(-delta*9.))
	if p.fall<-3. and speed.y>-1.: p.squash = clampf(-p.fall*.012,.03,.1)
	p.fall = speed.y
	if f.flash>p.flash+.01:
		p.jolt = .1
		f.flinch()
	p.flash = f.flash
	p.squash = move_toward(p.squash,0.,delta*.45)
	p.jolt = move_toward(p.jolt,0.,delta*.55)
	var tilt := Basis.from_euler(Vector3(p.lean.x+p.jolt,0.,p.lean.y))*Basis.from_scale(Vector3(1.+p.squash*.5,1.-p.squash,1.+p.squash*.5))
	f.body.transform = Transform3D(tilt,Vector3.ZERO)*f.rest_transform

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
	voice.volume_db = (-26. if f.team==game.player.team else -11.)+Display.gain("effects")
	voice.pitch_scale = randf_range(.94,1.06)
	voice.play()

func _bank() -> Node:
	return get_node("/root/ReachDisplay")
