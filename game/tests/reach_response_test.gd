extends "res://tests/reach_hero_playtest_test.gd"
## Synthetic input through the live range and a hero trial. No profile writes.
const Display := preload("res://scripts/ui/reach_display.gd")
const MAP := "res://scenes/levels/realms/unbound_reach/unbound_reach.tscn"

func run() -> void:
	var initial := [Display.graphics,Display.sensitivity,Display.reduced]
	var settings := root.get_node("ReachDisplay")
	var canvas := root.content_scale_size
	Display.reduced = false
	for preset in Display.Graphics.values():
		Display.graphics = preset
		settings.apply_graphics()
		change_scene_to_file(MAP)
		await scene_changed
		await ticks(3)
		var sun := current_scene.get_node("Sun") as DirectionalLight3D
		check(is_equal_approx(root.scaling_3d_scale,[1.,.86,.72][preset]),"3D scale "+str(preset))
		check(root.content_scale_size == canvas,"The UI keeps its resolution")
		check(sun.shadow_enabled and sun.directional_shadow_max_distance == [46.,30.,18.][preset],
				"Contact shadows and distance "+str(preset))
		var landscape := current_scene.get_node("ValleyLandscape")
		for key in landscape.groups:
			var total := 0
			for batch in landscape.find_children(key+"*","MultiMeshInstance3D",false,false):
				total += batch.multimesh.instance_count
			check(total == landscape.groups[key].size(),"Preserve all "+key+" instances")
		check(landscape.find_children("Spur*","MultiMeshInstance3D",false,false).size() > 1,
				"The horizon is culled in separate groups")
		check(current_scene.has_node("ReachArchitecture/Pollen") == (preset != Display.Graphics.PERFORMANCE),
				"Low-cost profile skips decorative pollen")
	await range_input(current_scene)
	await trial_input(current_scene.hero_practice)
	Display.graphics = initial[0]
	Display.sensitivity = initial[1]
	Display.reduced = initial[2]
	settings.apply_graphics()
	if failures == 0:
		print("REACH_RESPONSE_PASS: 3 graphics profiles, pointer scaling, precision aim, jumps, buffered casts and resets")
	quit(int(failures>0))

func range_input(reach: Node) -> void:
	Display.sensitivity = 150
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.relative = Vector2(70,-28)
	drag.screen_relative = Vector2(20,-5)
	reach.look_finger = 2
	reach._unhandled_input(drag)
	check(is_equal_approx(reach.player.rotation.y,-.114),"Unscaled pointer delta at 150 percent")
	reach.touch_buttons.AIM.button_down.emit()
	await ticks(13)
	check(is_equal_approx(reach.camera.fov,58.) and reach.sight.aimed,"Touch aim converges and holds")
	reach._unhandled_input(drag)
	check(is_equal_approx(reach.player.rotation.y,-.114*1.55),"Fine adjustment while aiming")
	reach.touch_buttons.AIM.button_up.emit()
	await ticks(13)
	check(is_equal_approx(reach.camera.fov,78.) and not reach.sight.aimed,"Release restores normal view")
	reach.warp("Arena")
	await ticks(20)
	# Simulate leaving an edge by moving the body above its snap height.
	reach.player.position.y = .9
	await ticks(3)
	check(not reach.player.is_on_floor(),"Test has left the ground")
	press_key(KEY_SPACE)
	await ticks(2)
	check(reach.player.velocity.y > 6.,"Jump just after leaving the ground")
	press_key(KEY_SPACE)
	await ticks(5)
	check(reach.player.velocity.y < 6.,"No second jump in the air")
	reach.warp("Arena")
	reach.player.position.y = 1.6
	await ticks(20)
	check(not reach.player.is_on_floor() and reach.player.velocity.y < -4.,"Falling toward deck")
	reach.touch_buttons.JUMP.button_down.emit()
	reach.touch_buttons.JUMP.button_up.emit()
	await ticks(8)
	check(reach.player.velocity.y > 4.,"A short tap just before landing launches once")
	reach.jump_buffer_left = .1
	reach.dash_left = .1
	reach.warp("Hub")
	await ticks(16)
	check(reach.player.is_on_floor() and reach.dash_left == 0.,"Portal cancels queued movement")

func trial_input(practice: Node) -> void:
	practice.open_picker()
	await process_frame
	var trial = await choose(practice,"Damage","CHR_Syphra")
	trial._set_first_person(true)
	trial.reset_trial()
	await ticks(15)
	check(trial.hud.drawn_time >= 1,"Timed run advances the HUD between casts")
	trial._set_sentry_fire(false)
	await ticks(3)
	check(trial.hud.drawn_time == -1,"Free practice replaces the timer immediately")
	trial._set_sentry_fire(true)
	await ticks(3)
	check(trial.hud.drawn_time == -2,"Re-enabling sentry fire shows the retry prompt")
	trial._set_sentry_fire(false)
	trial.reset_trial()
	var motion := InputEventMouseMotion.new()
	motion.screen_relative = Vector2(40,0)
	trial.owns_pointer = true
	trial._unhandled_input(motion)
	check(is_equal_approx(trial.player.rotation.y,-.15),"Same sensitivity in first person")
	check((-trial.camera.global_basis.z).is_equal_approx(trial._aim_direction()),"No extra physics tick to aim")
	trial.reset_trial()
	trial.cooldowns[0] = .25
	press_key(KEY_R)
	await ticks(17)
	check(trial.cast_count == 0,"Early input expires")
	trial.cooldowns[0] = .09
	await ticks(2)
	check(not trial.buttons[0].disabled,"Short buffer is also available on the touch bar")
	trial.buttons[0].pressed.emit()
	press_key(KEY_R)
	await ticks(2)
	check(trial.cast_count == 0,"An early press never shortens cooldown")
	await ticks(7)
	check(trial.cast_count == 1 and trial.buffered_action < 0,"One accepted cast across duplicate presses")
	for interruption in ["retry","picker","focus","camera"]:
		trial.reset_trial()
		trial.cooldowns[0] = .07
		press_pad(JOY_BUTTON_X)
		check(trial.buffered_action == 0,"Gamepad can buffer before "+interruption)
		match interruption:
			"retry": trial.reset_trial()
			"picker":
				trial.set_picker_paused(true)
				trial.set_picker_paused(false)
			"focus": trial.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			"camera": trial._set_first_person(false)
		await ticks(8)
		check(trial.cast_count == 0,"Discard pending action on "+interruption)
