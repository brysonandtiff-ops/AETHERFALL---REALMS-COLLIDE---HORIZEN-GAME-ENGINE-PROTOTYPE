extends SceneTree
## Real Reach scene with synthetic controller events and connection signals.
## This does not establish Bluetooth, physical-device or rendered acceptance.
const REACH := "res://scenes/levels/realms/unbound_reach/unbound_reach.tscn"
const HOME := "res://scenes/bootstrap/main.tscn"
const Display := preload("res://scripts/ui/reach_display.gd")
const OWNER := 41
const FOREIGN := 42
const REJOIN := 73
const STEP := 1.0 / 60.0
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, description: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("Reach controller: " + description)

func motion(device: int, axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	root.push_input(event)

func button(device: int, code: JoyButton, down := true) -> void:
	var event := InputEventJoypadButton.new()
	event.device = device
	event.button_index = code
	event.pressed = down
	root.push_input(event)

func launch():
	check(change_scene_to_file(REACH) == OK, "native Reach scene loads")
	await scene_changed
	var reach = current_scene
	reach.set_physics_process(false)
	reach.pad_reset()
	reach.pad.file_path = "user://reach_controller_ownership_test.cfg"
	reach.pad.defaults()
	var focus := root.gui_get_focus_owner()
	if focus:
		focus.release_focus()
	motion(OWNER, JOY_AXIS_LEFT_X, .6)
	motion(OWNER, JOY_AXIS_LEFT_X, 0.)
	check(reach.pad.device == OWNER, "first active controller owns the Reach")
	return reach

func derived_actions() -> void:
	var reach = await launch()
	reach.activate_pedestal(0)
	var position: Vector3 = reach.player.position
	button(FOREIGN, JOY_BUTTON_B)
	check(reach.dash_left == 0. and reach.dash_cooldown == 0., "foreign controller cannot dash")
	check(reach.current_drill == reach.DRILL_TARGET and reach.player.position == position, "foreign dash keeps the active drill and actor")
	# Reset the drill fixture so one failure cannot conceal the next defect.
	reach.dash_left = 0.
	reach.dash_cooldown = 0.
	button(FOREIGN, JOY_BUTTON_Y)
	check(reach.current_drill == reach.DRILL_TARGET and reach.player.position == position, "foreign controller cannot return the player to the hub")
	reach.activate_pedestal(0)
	reach.pad.rebind("Dash", "LB")
	button(FOREIGN, JOY_BUTTON_LEFT_SHOULDER)
	check(reach.dash_left == 0., "foreign controller cannot invoke a remapped dash")
	reach.dash_left = 0.
	reach.dash_cooldown = 0.
	button(OWNER, JOY_BUTTON_LEFT_SHOULDER)
	check(reach.dash_left > 0. and reach.dash_cooldown > 0., "owner retains the remapped dash")
	Input.joy_connection_changed.emit(FOREIGN, false)
	check(reach.pad.device == OWNER and reach.dash_left > 0., "unrelated disconnect preserves the owner's dash")
	Input.joy_connection_changed.emit(OWNER, false)
	check(reach.pad.device == -1 and reach.dash_left == 0., "owner disconnect stops the active dash")
	check(reach.pad.glyph("Dash") == "LB", "disconnect preserves the chosen dash binding")
	motion(REJOIN, JOY_AXIS_LEFT_X, .6)
	motion(REJOIN, JOY_AXIS_LEFT_X, 0.)
	check(reach.pad.device == REJOIN, "a changed controller ID can reclaim the player")
	button(REJOIN, JOY_BUTTON_Y)
	check(reach.current_drill == "HUB" and reach.player.position == reach.HUB_ARRIVAL, "rejoined owner retains the hub action")

func escort_disconnect() -> void:
	var reach = await launch()
	reach.pad.rebind("Interact", "RB")
	check(reach.pad.save_profile() == OK, "isolated remapped controller profile saves")
	var saved := FileAccess.get_file_as_bytes(reach.pad.file_path)
	reach.activate_pedestal(1)
	reach.player.position = reach.courier.position + Vector3.RIGHT
	button(OWNER, JOY_BUTTON_RIGHT_SHOULDER)
	reach._escort_tick(STEP)
	check(reach.holding_use and reach.shield_ring.visible, "owner's remapped interact shields the courier")
	Input.joy_connection_changed.emit(FOREIGN, false)
	check(reach.holding_use and reach.shield_ring.visible and reach.pad.device == OWNER, "unrelated disconnect preserves the active shield")
	Input.joy_connection_changed.emit(OWNER, false)
	check(reach.pad.device == -1 and reach.pad.held.is_empty(), "disconnect releases the claimed adapter")
	check(not reach.holding_use and not reach.shield_ring.visible, "disconnect clears held use and the visible shield")
	check(not reach.fire_requested and not reach.use_requested and reach.pad.move().is_zero_approx(), "disconnect clears pending actions and movement")
	var health: int = reach.courier_hp
	reach.attack_timers = [0., 100.]
	reach._escort_tick(STEP)
	check(reach.courier_hp == health - 9 and not reach.shield_ring.visible, "an unplugged controller cannot keep blocking courier damage")
	check(FileAccess.get_file_as_bytes(reach.pad.file_path) == saved, "disconnect never rewrites the saved profile")
	motion(REJOIN, JOY_AXIS_LEFT_X, .6)
	motion(REJOIN, JOY_AXIS_LEFT_X, 0.)
	reach._escort_tick(STEP)
	check(reach.pad.device == REJOIN and not reach.shield_ring.visible, "rejoining does not restore a stale held shield")
	button(REJOIN, JOY_BUTTON_RIGHT_SHOULDER)
	reach._escort_tick(STEP)
	check(reach.holding_use and reach.shield_ring.visible, "new interact press restores the rejoined player's shield")
	button(REJOIN, JOY_BUTTON_RIGHT_SHOULDER, false)
	reach._escort_tick(STEP)
	check(not reach.holding_use and not reach.shield_ring.visible, "new controller release clears the shield normally")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(reach.pad.file_path))

func title_ownership() -> void:
	await launch()
	button(FOREIGN, JOY_BUTTON_BACK)
	for i in 3:
		await process_frame
	var retained := current_scene != null and current_scene.scene_file_path == REACH
	check(retained, "foreign controller cannot leave the Reach for the title screen")
	if retained:
		button(OWNER, JOY_BUTTON_BACK)
		for i in 3:
			await process_frame
		check(current_scene != null and current_scene.scene_file_path == HOME, "owning controller can still return to the title screen")

func run() -> void:
	Display.music = false
	Display.sound = false
	Display.reduced = true
	await derived_actions()
	await escort_disconnect()
	await title_ownership()
	if failures == 0:
		print("REACH_CONTROLLER_OWNERSHIP_PASS: ", checks, " checks; native Reach with synthetic controller ownership, remapped actions, disconnect recovery and changed-ID reconnect. No physical-device claim.")
	else:
		print("REACH_CONTROLLER_OWNERSHIP_FAIL: ", failures, " of ", checks, " checks failed")
	quit(int(failures > 0))
