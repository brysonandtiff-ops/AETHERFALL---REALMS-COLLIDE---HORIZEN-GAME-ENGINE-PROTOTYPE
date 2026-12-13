extends SceneTree

const Shutdown := preload("res://tests/capture_audio_shutdown.gd")
## Exact-source Godot viewport evidence. All controller/menu actions are scripted.
## This recording is not a device screenshot or physical joypad session.

func _initialize() -> void:
	call_deferred("run")

func button(level: Node, token: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 37
	e.button_index = token
	e.pressed = down
	level._unhandled_input(e)

func trigger(level: Node, token: JoyAxis, amount: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 37
	e.axis = token
	e.axis_value = amount
	level._unhandled_input(e)

func fail(message: String) -> void:
	push_error("UNIFIED_CAPTURE_FAILED: " + message)
	await Shutdown.finish(self, 1)

func run() -> void:
	var output := OS.get_environment("AF_UNIFIED_CAPTURE_DIR")
	if output.is_empty() or not DirAccess.dir_exists_absolute(output) or DisplayServer.get_name() == "headless":
		await fail("Genuine display and existing AF_UNIFIED_CAPTURE_DIR are required")
		return
	root.size = Vector2i(960,540)
	var packed := load("res://scenes/bootstrap/main.tscn") as PackedScene
	if packed == null:
		await fail("Title scene missing")
		return
	var title := packed.instantiate()
	root.add_child(title)
	current_scene = title
	await process_frame
	var launch := title.get_node_or_null("%EnterRange") as Button
	if launch == null: await fail("No startup button"); return
	var level: Node = null
	var visited: Array[String] = []
	var portal_hops: Array[String] = []
	var shot_hit := false
	var did_aim := false
	var did_dash := false
	var did_escort := false
	var saw_settings := false
	var returned := false
	var touch_layout_clear := false
	for i in range(240):
		match i:
			29: launch.pressed.emit()
			43:
				level = current_scene
				if level == null or not level.has_method("activate_pedestal"): await fail("Startup did not enter unified scene"); return
				level.pad.defaults()
				visited.append("HUB")
			54: touch_layout_clear = level.touch_ui.visible and not level.control_hint.visible and not level.portal_hint.visible
			59:
				level.activate_pedestal(0)
				level.camera.look_at(level.brawlers[0].global_position, Vector3.UP)
				visited.append(str(level.current_drill))
			65: trigger(level,JOY_AXIS_TRIGGER_LEFT,0.8)
			72: did_aim = level.camera.fov < 75.0
			74: trigger(level,JOY_AXIS_TRIGGER_RIGHT,0.9)
			78: trigger(level,JOY_AXIS_TRIGGER_RIGHT,0.0)
			85:
				shot_hit = level.shots > 0 and level.hits > 0
				trigger(level,JOY_AXIS_TRIGGER_LEFT,0.0)
				button(level,JOY_BUTTON_B,true)
			89:
				did_dash = level.dash_cooldown > 0
				button(level,JOY_BUTTON_B,false)
			98:
				level.activate_pedestal(1)
				visited.append(str(level.current_drill))
				level.player.position = level.courier.position+Vector3(0,-1.2,1.0)
			105: button(level,JOY_BUTTON_X,true)
			126:
				did_escort = level.shield_ring.visible
				button(level,JOY_BUTTON_X,false)
			130:
				level.activate_pedestal(2)
				visited.append(str(level.current_drill))
			137: button(level,JOY_BUTTON_X,true)
			140:
				button(level,JOY_BUTTON_X,false)
				if level.player.position.distance_to(level.stops.Rescue) < 2.0: portal_hops.append("Rescue")
			147: button(level,JOY_BUTTON_X,true)
			150:
				button(level,JOY_BUTTON_X,false)
				if level.player.position.distance_to(level.HUB_ARRIVAL) < 2.0: portal_hops.append("Hub")
			156: button(level,JOY_BUTTON_X,true)
			159:
				button(level,JOY_BUTTON_X,false)
				if level.player.position.distance_to(level.stops.Arena) < 2.0: portal_hops.append("Arena")
			161:
				level.return_to_hub()
				visited.append(str(level.current_drill))
			164: button(level,JOY_BUTTON_START,true)
			166: button(level,JOY_BUTTON_START,false)
			169: button(level,JOY_BUTTON_DPAD_DOWN,true)
			170: button(level,JOY_BUTTON_DPAD_DOWN,false)
			175: saw_settings = level.pad.menu and level.settings_panel.visible
			187: button(level,JOY_BUTTON_B,true)
			189: button(level,JOY_BUTTON_B,false)
			# View changes the scene immediately; the old level must not receive a release packet.
			207: button(level,JOY_BUTTON_BACK,true)
			223: returned = current_scene != null and current_scene.scene_file_path == "res://scenes/bootstrap/main.tscn"
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		if img == null or img.is_empty() or img.save_png(output.path_join("frame-%03d.png" % i)) != OK:
			await fail("Missing rendered viewport frame %d" % i)
			return
		match i:
			17: img.save_png(output.get_base_dir().path_join("01-title.png"))
			51: img.save_png(output.get_base_dir().path_join("02-hub.png"))
			81: img.save_png(output.get_base_dir().path_join("03-target.png"))
			117: img.save_png(output.get_base_dir().path_join("04-warden.png"))
			144: img.save_png(output.get_base_dir().path_join("05-portal.png"))
			176: img.save_png(output.get_base_dir().path_join("06-controls.png"))
			230: img.save_png(output.get_base_dir().path_join("07-return.png"))
	if visited != ["HUB","TARGET","ESCORT","PORTAL","HUB"] or portal_hops != ["Rescue","Hub","Arena"] or not shot_hit or not did_aim or not did_dash or not did_escort or not saw_settings or not returned or not touch_layout_clear:
		await fail("Route=%s portals=%s hit=%s aim=%s dash=%s escort=%s settings=%s return=%s touch-ui=%s" % [visited,portal_hops,shot_hit,did_aim,did_dash,did_escort,saw_settings,returned,touch_layout_clear])
		return
	if not (await Shutdown.drain(self)):
		await fail("Audio playback did not drain before capture shutdown")
		return
	print("AETHERFALL_UNIFIED_VISUAL_PASS: 240 real Godot viewport frames; title, hub, target/ADS/fire/dash, Warden guard, Arena -> Rescue -> Hub -> Arena, remapping settings, title return; software-controlled joypad, renderer=", RenderingServer.get_video_adapter_name())
	await Shutdown.finish(self, 0)
