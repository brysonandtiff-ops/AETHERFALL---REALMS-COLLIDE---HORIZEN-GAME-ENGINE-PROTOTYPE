extends Node
## Both stems have the same length and downbeat. Leave them in sync and mix
## the second stem up only during a close fight, contest or overtime.
const Display := preload("res://scripts/ui/reach_display.gd")
var base := AudioStreamPlayer.new()
var drums := AudioStreamPlayer.new()

func _ready() -> void:
	add_child(base)
	add_child(drums)
	if not Display.music or DisplayServer.get_name()=="headless": return
	for voice: AudioStreamPlayer in [base,drums]:
		var original: AudioStreamWAV = preload("res://audio/music/Vesper.wav") if voice==base else preload("res://audio/music/March.wav")
		var clip := original.duplicate() as AudioStreamWAV
		clip.loop_end = roundi(clip.get_length()*clip.mix_rate)
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		voice.stream = clip
		voice.volume_db = -48.
		voice.play()

func _process(delta: float) -> void:
	if not base.stream: return
	var game = get_parent()
	var stopped: bool = game.phase==game.Phase.PAUSE or not Display.music
	var fight: bool = game.phase==game.Phase.LIVE and (game.clock.contested or game.clock.overtime or game.damage_time>0. or game.hit_time>0.)
	# The last push runs slightly faster. Both stems share the rate and stay in step.
	var tempo := 1.06 if game.phase==game.Phase.LIVE and (game.clock.overtime or game.clock.remaining<20.) else 1.
	base.pitch_scale = tempo
	drums.pitch_scale = tempo
	base.volume_db = move_toward(base.volume_db,-54. if stopped else -20.+Display.gain("music"),delta*24.)
	drums.volume_db = move_toward(drums.volume_db,-15.+Display.gain("music") if fight and not stopped else -48.,delta*(26. if fight else 10.))
