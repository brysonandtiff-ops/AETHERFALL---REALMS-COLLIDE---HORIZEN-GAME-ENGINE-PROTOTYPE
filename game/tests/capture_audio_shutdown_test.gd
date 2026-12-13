extends SceneTree

const Shutdown := preload("res://tests/capture_audio_shutdown.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not (await Shutdown.drain(self)):
		push_error("Empty audio tree must shut down cleanly")
		quit(1)
		return
	# Exercise the graphical title's real WAV/player pattern even under headless.
	var score := AudioStreamPlayer.new()
	score.stream = preload("res://audio/music/Hall.wav")
	score.volume_db = -19.0
	root.add_child(score)
	score.finished.connect(score.play)
	score.play()
	for i in range(8):
		await process_frame
	if not score.playing or not score.stream is AudioStreamWAV:
		push_error("Audio shutdown regression requires real active Hall WAV playback")
		quit(1)
		return
	if not (await Shutdown.drain(self)) or score.playing:
		push_error("Audio shutdown regression did not stop and drain playback")
		quit(1)
		return
	print("CAPTURE_AUDIO_SHUTDOWN_PASS: real title WAV playback stopped and mixer retired before quit")
	quit(0)
