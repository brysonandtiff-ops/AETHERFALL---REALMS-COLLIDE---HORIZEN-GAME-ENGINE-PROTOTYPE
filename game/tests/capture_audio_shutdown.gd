extends RefCounted
## Test teardown only: retire active audio before the engine destroys AudioServer.
## All assertions and captured frames finish before this helper is called.

static func drain(tree: SceneTree) -> bool:
	var stopped := 0
	for player in tree.root.find_children("*", "AudioStreamPlayer", true, false):
		if player.stream != null:
			stopped += 1
			player.stop()
	if stopped == 0:
		return true
	# Fixed-FPS process frames can finish before the real-time Dummy mixer runs.
	# Observe two actual mix periods instead of assuming virtual frames drained it.
	var deadline := Time.get_ticks_msec() + 1000
	var since := AudioServer.get_time_since_last_mix()
	var period := since + AudioServer.get_time_to_next_mix()
	# Very fast headless startup may precede the mixer's first real buffer.
	while period <= 0.0:
		await tree.process_frame
		since = AudioServer.get_time_since_last_mix()
		period = since + AudioServer.get_time_to_next_mix()
		if period <= 0.0 and Time.get_ticks_msec() >= deadline:
			push_error("Capture audio teardown could not observe a mixer interval")
			return false
	var last_mix := Time.get_ticks_usec() / 1000000.0 - since
	var goal := last_mix + period * 2.0
	while true:
		await tree.process_frame
		var now_mix := Time.get_ticks_usec() / 1000000.0 - AudioServer.get_time_since_last_mix()
		if now_mix >= goal:
			break
		if Time.get_ticks_msec() >= deadline:
			push_error("Capture audio mixer did not advance after playback stopped")
			return false
	# Give AudioServer's main-thread update a chance to release retired playbacks.
	await tree.process_frame
	print("CAPTURE_AUDIO_DRAIN_PASS: stopped=%d real_mix_period=%.6f" % [stopped, period])
	return true

static func finish(tree: SceneTree, exit_code := 0) -> void:
	# Every capture exit, including failed setup/assertions, awaits real teardown.
	# Preserve the requested code; a cleanup failure can never turn into success.
	var drained := await drain(tree)
	tree.quit(exit_code if drained or exit_code != 0 else 1)
