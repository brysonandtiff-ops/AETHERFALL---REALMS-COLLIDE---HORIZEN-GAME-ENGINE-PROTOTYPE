extends "res://scenes/levels/realms/unbound_reach/range.gd"
## AF-RANGE-002: one loaded range, three independently restartable drills.
## Integrates behaviour from the mobile mechanics lab and Warden field lab without copying their scenes.
const CYAN_GLASS := Color(0.19,0.82,1.0,0.46)
const HubCards = preload("res://scenes/levels/realms/unbound_reach/hub_cards.gd")
const DRILL_TARGET := "TARGET"
const DRILL_ESCORT := "ESCORT"
const DRILL_PORTAL := "PORTAL"
const STARFALL_SCENE := "res://scenes/levels/arenas/starfall_objective_match.tscn"
var starfall_button: Button
var scene_transition_pending := false
var current_drill := "HUB"
var portal_index := 0
var portal_nodes := ["Arena","Rescue","Hub"]
var dash_cooldown := 0.0
var dash_left := 0.0
var fire_cooldown := 0.0
var escort_progress := 0.0
var courier_hp := 100
var blocked := 0
var courier: Node3D
var courier_core: Node3D
var shield_ring: Node3D
var tether: Node3D
var sentries: Array[Node3D] = []
var attack_timers := [1.25,1.85]
var show_hints := false
var holding_use := false
var revive_progress := 0.0
# Independent multitouch fingers: moving and looking must never steal one another.
const TOUCH_STICK_RADIUS := 68.0
const HUB_TAP_SLOP := 15.0
# One short, independent touch can activate a world-space Hub hologram.
# Any drag or second finger rejects the candidate, preserving aim/joystick.
var hub_tap_finger := -1
var hub_tap_start := Vector2.ZERO
var hub_tap_cancelled := false
var touch_move := Vector2.ZERO
var move_finger := -1
var look_finger := -1
var move_origin := Vector2.ZERO
var touch_ui: Control
var touch_buttons: Dictionary = {}
var touch_pad: Panel
var touch_thumb: Panel
var last_touch_view := Vector2.ZERO
var last_touch_safe := Rect2()
var touch_actions := {}
var touch_layer: CanvasLayer
var rig: Node3D
var hub_cards: Array[Node3D] = []
var holographic_ui
var revive_bar: ProgressBar
var target_model: Node3D
var ally_model: Node3D
var hit_marker: Label
var hit_flash_left := 0.0
var touch_overlay_allowed := true
var overlay_status: Label
var overlay_context: Label
var touch_jump_was_down := false
var touch_dash_was_down := false
var touch_use_was_down := false
var auto_tour
var auto_root: Control
var auto_toggle: Button
var auto_status_panel: Panel
var auto_status: Label
var auto_last_size := Vector2.ZERO
var last_auto_safe := Rect2()
var auto_layout_menu := false

func _ready() -> void:
	super._ready()
	_rebuild_hub()
	_build_training_actors()
	_build_interface()
	_build_lighting()
	warp("Hub")
	_set_mode("HUB")
	_build_auto_tour_ui()
	if get_tree().has_meta("af_auto_tour_on_launch"):
		get_tree().remove_meta("af_auto_tour_on_launch")
		auto_tour.start()

func _build_auto_tour_ui() -> void:
	auto_tour = preload("res://scripts/levels/unbound_auto_tour.gd").new()
	auto_tour.name = "AutoTourController"
	add_child(auto_tour)
	auto_tour.bind_level(self)
	auto_tour.state_changed.connect(_auto_tour_changed)
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.name = "InspectionOverlay"
	add_child(layer)
	auto_root = Control.new()
	auto_root.name = "InspectionControls"
	auto_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(auto_root)
	auto_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	auto_toggle = Button.new()
	auto_toggle.name = "AutoTourToggle"
	auto_toggle.text = "AUTO: OFF"
	auto_toggle.focus_mode = Control.FOCUS_NONE
	auto_toggle.mouse_filter = Control.MOUSE_FILTER_STOP
	auto_toggle.custom_minimum_size = Vector2(108,49)
	auto_toggle.add_theme_font_size_override("font_size",16)
	var button_style := StyleBoxFlat.new()
	button_style.bg_color = Color("29213c")
	button_style.border_color = Color("ca93ef")
	button_style.set_border_width_all(2)
	button_style.set_corner_radius_all(8)
	auto_toggle.add_theme_stylebox_override("normal",button_style)
	auto_root.add_child(auto_toggle)
	auto_toggle.pressed.connect(_toggle_auto_tour)
	# Reuse the existing inspection button styling; no new art assets.
	starfall_button = Button.new()
	starfall_button.name = "EnterStarfall"
	starfall_button.text = "STARFALL"
	starfall_button.tooltip_text = "Open the local objective challenge (F8)"
	starfall_button.focus_mode = Control.FOCUS_NONE
	starfall_button.mouse_filter = Control.MOUSE_FILTER_STOP
	starfall_button.custom_minimum_size = Vector2(108,49)
	starfall_button.add_theme_font_size_override("font_size",16)
	starfall_button.add_theme_stylebox_override("normal",button_style)
	auto_root.add_child(starfall_button)
	starfall_button.pressed.connect(open_starfall)
	# Dark noninteractive plate: tour text must remain legible over bright sky.
	auto_status_panel = Panel.new()
	auto_status_panel.name = "AutoTourProgressPlate"
	auto_status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var progress_style := StyleBoxFlat.new()
	progress_style.bg_color = Color(0.07,0.10,0.17,0.88)
	progress_style.border_color = Color(0.65,0.45,0.82,0.85)
	progress_style.set_border_width_all(2)
	progress_style.set_corner_radius_all(8)
	auto_status_panel.add_theme_stylebox_override("panel", progress_style)
	auto_root.add_child(auto_status_panel)
	auto_status_panel.hide()
	auto_status = Label.new()
	auto_status.name = "AutoTourProgress"
	auto_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	auto_status.add_theme_font_size_override("font_size",17)
	auto_status.add_theme_color_override("font_color",Color("eee7ff"))
	auto_status.add_theme_constant_override("outline_size",7)
	auto_status.add_theme_color_override("font_outline_color",Color("21162f"))
	auto_root.add_child(auto_status)
	auto_status.hide()
	_layout_auto_ui(get_viewport().get_visible_rect().size)

# DisplayServer safe bounds are physical display pixels. On Android/iOS
# translate them into viewport coordinates; never mix pixel and UI units.
# The optional viewport-local override is for synthetic Godot layout tests.
func _viewport_safe_area(view: Vector2, safe_override: Rect2 = Rect2()) -> Rect2:
	var full := Rect2(Vector2.ZERO, view)
	if safe_override.has_area(): return full.intersection(safe_override)
	if DisplayServer.get_name() not in ["Android","iOS"]: return full
	var screen: Vector2i = DisplayServer.screen_get_size()
	var safe_pixels: Rect2i = DisplayServer.get_display_safe_area()
	if screen.x <= 0 or screen.y <= 0 or safe_pixels.size.x <= 0 or safe_pixels.size.y <= 0: return full
	var area := Rect2(
		Vector2(float(safe_pixels.position.x)/float(screen.x)*view.x, float(safe_pixels.position.y)/float(screen.y)*view.y),
		Vector2(float(safe_pixels.size.x)/float(screen.x)*view.x, float(safe_pixels.size.y)/float(screen.y)*view.y)
	).intersection(full)
	return area if area.has_area() else full

func _layout_auto_ui(view: Vector2, safe_override: Rect2 = Rect2()) -> void:
	if auto_toggle == null: return
	var safe: Rect2 = _viewport_safe_area(view,safe_override)
	auto_last_size = view
	last_auto_safe = safe
	auto_layout_menu = pad.menu
	# Keep AUTO on a second row beneath the 3 touch navigation buttons.
	# It remains reachable above the Xbox settings modal on small displays.
	auto_toggle.position = Vector2(safe.end.x-118.0,safe.position.y+70.0)
	auto_toggle.size = Vector2(108,49)
	if is_instance_valid(starfall_button):
		starfall_button.position = Vector2(safe.end.x-118.0,safe.position.y+126.0)
		starfall_button.size = Vector2(108,49)
		_refresh_starfall_entry(safe)
	var narrow := safe.size.x < 500.0
	var show_progress := true
	if pad.menu:
		# The legacy controller modal is 570px wide in the viewport center.
		var free_left := view.x*0.5-285.0-safe.position.x-24.0
		if free_left >= 165.0:
			auto_status_panel.position = Vector2(safe.position.x+12.0,maxf(84.0,safe.position.y+70.0))
			auto_status_panel.size = Vector2(minf(220.0,free_left-12.0),104)
		else:
			show_progress = false
	else:
		# Avoid the top-left player HUD, notch and the Auto ON/OFF switch.
		var y := maxf(120.0,safe.position.y+(134.0 if narrow else 100.0))
		auto_status_panel.position = Vector2(safe.position.x+12.0,y)
		auto_status_panel.size = Vector2(minf(470.0,safe.size.x-24.0),98.0 if narrow else 68.0)
		if auto_status_panel.position.y+auto_status_panel.size.y > safe.end.y-10.0:
			show_progress = false
	auto_status.position = auto_status_panel.position + Vector2(12,9)
	auto_status.size = auto_status_panel.size - Vector2(24,14)
	auto_status.add_theme_font_size_override("font_size",13 if pad.menu or narrow else 17)
	auto_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	auto_status_panel.visible = auto_tour != null and auto_tour.running and show_progress
	auto_status.visible = auto_status_panel.visible

func _refresh_starfall_entry(safe: Rect2) -> void:
	if not is_instance_valid(starfall_button): return
	# Leave short/narrow layouts and the eight existing touch controls intact.
	# The startup menu provides an alternative entry on compact screens.
	var min_height := 362.0 if safe.size.x < 660.0 else 300.0
	starfall_button.visible = current_drill == "HUB" and not pad.menu and not scene_transition_pending and (auto_tour == null or not auto_tour.running) and safe.size.x >= 240.0 and safe.size.y >= min_height

func open_starfall() -> void:
	if scene_transition_pending or current_drill != "HUB" or pad.menu or (auto_tour != null and auto_tour.running): return
	scene_transition_pending = true
	_clear_touch_controls()
	pad_reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var error := get_tree().change_scene_to_file(STARFALL_SCENE)
	if error != OK:
		scene_transition_pending = false
		message("Starfall unavailable. Please try again.")
		push_error("Starfall scene transition failed: %s" % error)

func _toggle_auto_tour() -> void:
	if auto_tour == null: return
	if auto_tour.running: auto_tour.stop()
	else: auto_tour.start()

func _auto_tour_changed(active: bool) -> void:
	if auto_toggle != null: auto_toggle.text = "AUTO: ON" if active else "AUTO: OFF"
	# Keep the progress plate hidden over narrow Xbox menus even at tour start.
	_layout_auto_ui(get_viewport().get_visible_rect().size)
	if not active and auto_status != null: auto_status.hide()
	# Touch buttons shown during the preview are noninteractive without greying.
	for button in touch_buttons.values():
		(button as Button).mouse_filter = Control.MOUSE_FILTER_IGNORE if active else Control.MOUSE_FILTER_STOP

func _build_lighting() -> void:
	var env := ($ValleyAtmosphere as WorldEnvironment).environment
	env.ambient_light_energy = 0.32
	env.fog_density = 0.0042
	env.fog_light_color = Color("b4afad")
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.32
	# Compatibility renderer cannot produce volumetric fog: retain distance fog on mobile.
	var sun := $Sun as DirectionalLight3D
	sun.light_color = Color("ffcd8c")
	sun.light_energy = 1.25
	sun.rotation_degrees = Vector3(-39,-34,0)
	sun.directional_shadow_max_distance = 75.0

func _rebuild_hub() -> void:
	for child in get_children():
		if child is MeshInstance3D and str(child.name).begins_with("HoloGlass"): child.hide()
		if child is Label3D and (str(child.text).begins_with("PRACTICE MODE") or str(child.text).begins_with("CUSTOM DRILLS") or str(child.text).begins_with("QUICK PORTALS")): child.hide()
	var steel := Color("182d3d")
	var edge := Color("52798c")
	holographic_ui = HubCards.new()
	holographic_ui.name = "HubHolographicCards"
	add_child(holographic_ui)
	holographic_ui.create_cards()
	for body in holographic_ui.colliders: hub_cards.append(body)
	# Preserve existing scene's public legacy label IDs for older game tests,
	# while the visible titles belong to the new bounded hologram components.
	for i in range(3):
		var legend := Label3D.new()
		legend.name = ["PracticeMode","CustomDrills","QuickPortals"][i]
		legend.text = ["PRACTICE\nMODE","CUSTOM\nDRILLS","QUICK\nPORTALS"][i]
		add_child(legend)
		legend.hide()
	for i in range(3):
		var x: float = float(i-1)*2.4
		var z := 55.0
		terminals[i].position = Vector3(x,34.66,z)
		box("InlaidTerminal",Vector3(x,35.12,z),Vector3(1.55,0.12,0.86),steel,false)
		box("OverlookPedestalColumn",Vector3(x,31.5,z),Vector3(0.46,6.8,0.54),steel,false)
		for side in [-1.0,1.0]:
			box("PedestalCheek",Vector3(x+side*0.73,35.16,z),Vector3(0.10,0.46,0.83),edge,false)
	# Raised but compact real observation terrace. The lower Hub island remains
	# below it: from the new eye height the sightline clears the old rim.
	box("HeroObservationDeck",Vector3(0,34.49,62),Vector3(13.3,1.02,5.45),steel,true)
	var access := box("ObservationRamp",Vector3(0,31.5,69.0),Vector3(5.0,0.46,10.6),steel,true)
	access.rotation.x = 0.72
	for side in [-1.0,1.0]:
		for z in [60.4,64.3]:
			box("ObservationStrut",Vector3(side*6.2,31.5,z),Vector3(0.52,6.2,0.52),steel,false)
	for i in range(3):
		ring(Vector3(0,35.04,62),1.7+i*1.6,0.035,Color("3aa6d1"))
	for i in range(5):
		ring(Vector3(0,28.032,62),2.0+i*1.65,0.026,Color("3aa6d1"))
	for i in range(12):
		var a := TAU*float(i)/12.0
		var start := Vector3(cos(a)*10.6,28.03,sin(a)*10.6+62)
		var stop := Vector3(cos(a)*8.2,28.03,sin(a)*8.2+62)
		var metal := box("FloorSeam",(start+stop)/2,Vector3(0.05,0.04,start.distance_to(stop)),edge,false)
		metal.look_at(stop)
	for side in [-1.0,1.0]:
		for z in [55.0,64.0,69.0]:
			box("ArcaneBayRib",Vector3(side*10.25,30.55,z),Vector3(0.36,5.1,0.72),steel,false)
		box("CeilingFlank",Vector3(side*9.5,33.15,61.8),Vector3(2.3,0.4,15.2),steel,false)
		box("GlowingFlank",Vector3(side*8.15,32.94,61.8),Vector3(0.09,0.07,14.5),CYAN,false,true)
		box("CanopyGothicFinial",Vector3(side*8.4,34.7,55.2),Vector3(0.52,1.8,0.62),steel,false)
		box("ParapetEnergyRail",Vector3(side*11.1,29.52,57.4),Vector3(0.10,0.14,13.4),CYAN,false,true)

func get_hub_layout() -> Array:
	return holographic_ui.get_layout() if holographic_ui != null else []

func get_hub_focus() -> int:
	if current_drill!="HUB" or pad.menu: return -1
	var start := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(start,start-camera.global_transform.basis.z*35.0)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():return -1
	return hub_cards.find(hit.get("collider"))

func get_hub_overlay() -> Dictionary:
	return {"status_panel":hud.get_parent(),"notice_panel":portal_hint.get_parent(),"revive_bar":revive_bar}

func get_training_silhouettes() -> Dictionary:
	return {"target":target_model,"ally":ally_model}

func _build_training_actors() -> void:
	# Replace cylinder appearances but retain their original tested collision bodies.
	for bot in brawlers:
		(bot.get_child(1) as MeshInstance3D).visible = false
		var torso := box("TargetChest",bot.position,Vector3(0.78,1.22,0.42),Color("1c2630"),false)
		if target_model == null: target_model = torso
		box("Weakpoint",bot.position+Vector3(0,0.16,0.28),Vector3(0.44,0.38,0.09),Color("ff724b"),false,true)
		for side in [-1.0,1.0]:
			box("TargetArm",bot.position+Vector3(side*0.59,0.07,0),Vector3(0.20,0.98,0.32),Color("202936"),false)
			box("TargetLeg",bot.position+Vector3(side*0.24,-0.93,0),Vector3(0.24,0.85,0.30),Color("192634"),false)
		var head := shard(bot.position+Vector3(0,0.91,0),0.25,0.54,Color("ff6344"),true)
	for pod in pods:
		(pod.get_child(1) as MeshInstance3D).visible = false
		var ally_chest := box("AllyChest",pod.position+Vector3(0,-0.3,0),Vector3(0.56,1.05,0.42),Color("315565"),false)
		ally_chest.rotation.z = -0.87
		if ally_model == null: ally_model = ally_chest
		box("AllyBeacon",pod.position+Vector3(0,2.5,0),Vector3(0.055,4.5,0.055),CYAN,false,true)
		shard(pod.position+Vector3(0.43,0.16,0),0.20,0.40,GREEN,true)
	courier = Node3D.new()
	courier.name = "CrystalCourier"
	add_child(courier)
	courier_core = shard(Vector3.ZERO,0.62,1.45,GREEN,true)
	courier_core.reparent(courier)
	courier_core.position = Vector3.ZERO
	shield_ring = ring(Vector3.ZERO,1.75,0.11,CYAN)
	shield_ring.reparent(courier)
	shield_ring.visible = false
	tether = ring(Vector3.ZERO,7.0,0.045,GREEN)
	tether.reparent(courier)
	tether.visible = false
	for i in range(2):
		var base := box("WardenSentry",Vector3(-11+i*21,3,-5),Vector3(1.1,1.8,0.7),RED,true)
		sentries.append(base)
		shard(base.position+Vector3(0,1.35,0),0.35,0.7,RED,true)
	var arm := box("ForearmTool",Vector3(0.31,-0.25,-0.67),Vector3(0.18,0.19,0.65),Color("263b4d"),false)
	arm.reparent(camera)
	arm.position = Vector3(0.41,-0.38,-0.77)
	arm.material_override = material(Color("192734"))
	var taper := CylinderMesh.new()
	taper.top_radius = 0.09
	taper.bottom_radius = 0.20
	taper.height = 0.65
	taper.radial_segments = 9
	(arm as MeshInstance3D).mesh = taper
	arm.rotation.x = PI/2.0
	rig = arm
	var tip := box("Emitter",Vector3.ZERO,Vector3(0.12,0.12,0.24),CYAN,false,true)
	tip.reparent(camera)
	tip.position = Vector3(0.41,-0.34,-1.10)
	courier.visible = false

func _build_interface() -> void:
	hud.text = ""
	hud.position = Vector2(18,14)
	hud.add_theme_font_size_override("font_size",15)
	overlay_status = Label.new()
	overlay_context = Label.new()
	var ui := CanvasLayer.new()
	ui.name = "UnifiedPlayHUD"
	add_child(ui)
	ui.add_child(overlay_status)
	ui.add_child(overlay_context)
	revive_bar = ProgressBar.new()
	revive_bar.name = "AllyRecoveryProgress"
	revive_bar.max_value = 1.2
	revive_bar.show_percentage = false
	revive_bar.custom_minimum_size = Vector2(260,16)
	revive_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	revive_bar.offset_left = -130
	revive_bar.offset_right = 130
	revive_bar.offset_top = -116
	revive_bar.offset_bottom = -100
	revive_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("69dbed")
	fill.set_corner_radius_all(5)
	revive_bar.add_theme_stylebox_override("fill",fill)
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color(0.03,0.10,0.17,0.89)
	backing.set_corner_radius_all(5)
	revive_bar.add_theme_stylebox_override("background",backing)
	ui.add_child(revive_bar)
	revive_bar.hide()
	hit_marker = Label.new()
	hit_marker.name = "TargetHitFeedback"
	hit_marker.text = "+ HIT"
	hit_marker.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	hit_marker.offset_left = 18
	hit_marker.offset_top = -40
	hit_marker.add_theme_font_size_override("font_size",20)
	hit_marker.add_theme_color_override("font_color",Color("ff9673"))
	hit_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hit_marker)
	hit_marker.hide()
	overlay_status.position = Vector2(18,48)
	overlay_context.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	overlay_context.position = Vector2(20,620)
	for label in [overlay_status,overlay_context]:
		label.add_theme_color_override("font_color",Color("c3eaf5"))
		label.add_theme_constant_override("outline_size",5)
		label.add_theme_color_override("font_outline_color",Color("0a1823"))
	touch_layer = CanvasLayer.new()
	touch_layer.name = "TouchActions"
	add_child(touch_layer)
	touch_ui = Control.new()
	touch_ui.name = "TouchLayout"
	touch_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_layer.add_child(touch_ui)
	touch_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for key in ["FIRE","AIM","JUMP","DASH","USE","RETURN","HINTS","TITLE"]:
		var action: String = key
		var button := Button.new()
		button.name = action
		button.text = action
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.custom_minimum_size = Vector2(78,52)
		touch_ui.add_child(button)
		touch_buttons[action] = button
		if action=="RETURN": button.pressed.connect(return_to_hub)
		elif action=="TITLE": button.pressed.connect(back_to_title)
		elif action=="HINTS": button.pressed.connect(func(): show_hints = not show_hints)
		else:
			button.button_down.connect(func(): touch_actions[action] = true)
			button.button_up.connect(func(): touch_actions[action] = false)
	# Draw a non-intercepting pad: all finger IDs are handled by the range.
	touch_pad = Panel.new()
	touch_pad.name = "MovePad"
	touch_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_ui.add_child(touch_pad)
	var pad_style := StyleBoxFlat.new()
	pad_style.bg_color = Color(0.05,0.15,0.24,0.42)
	pad_style.border_color = Color(0.46,0.86,0.93,0.80)
	pad_style.set_border_width_all(2)
	pad_style.set_corner_radius_all(70)
	touch_pad.add_theme_stylebox_override("panel",pad_style)
	touch_thumb = Panel.new()
	touch_thumb.name = "MoveThumb"
	touch_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_ui.add_child(touch_thumb)
	var thumb_style := StyleBoxFlat.new()
	thumb_style.bg_color = Color(0.55,0.9,0.95,0.72)
	thumb_style.set_corner_radius_all(26)
	touch_thumb.add_theme_stylebox_override("panel",thumb_style)
	touch_ui.visible = DisplayServer.is_touchscreen_available() or OS.get_environment("AF_FORCE_TOUCH_UI")=="1"
	if touch_ui.visible: _layout_touch_controls(get_viewport().get_visible_rect().size)

func _layout_touch_controls(view: Vector2, safe_override: Rect2 = Rect2()) -> void:
	if view.x < 320 or view.y < 320: return
	var safe: Rect2 = _viewport_safe_area(view,safe_override)
	last_touch_view = view
	last_touch_safe = safe
	# Three top actions, independent lower-right battle actions and left pad.
	# Positions are local UI units, not physical screen pixels.
	var width: float = minf(78.0,maxf(48.0,(safe.size.x-48.0)/3.0))
	var gap := 8.0
	var right := safe.end.x-width-10.0
	var middle := right-width-gap
	var third := middle-width-gap
	var upper := safe.position.y+10.0
	var bottom := safe.end.y-62.0
	if safe.size.x < 660.0:
		touch_buttons["FIRE"].position = Vector2(right,bottom)
		touch_buttons["DASH"].position = Vector2(middle,bottom)
		touch_buttons["USE"].position = Vector2(right,bottom-62.0)
		touch_buttons["JUMP"].position = Vector2(right,bottom-124.0)
		touch_buttons["AIM"].position = Vector2(middle,bottom-62.0)
	else:
		touch_buttons["FIRE"].position = Vector2(right,bottom)
		touch_buttons["DASH"].position = Vector2(middle,bottom)
		touch_buttons["USE"].position = Vector2(third,bottom)
		touch_buttons["JUMP"].position = Vector2(right,bottom-62.0)
		touch_buttons["AIM"].position = Vector2(middle,bottom-62.0)
	touch_buttons["TITLE"].position = Vector2(third,upper)
	touch_buttons["RETURN"].position = Vector2(right,upper)
	touch_buttons["HINTS"].position = Vector2(middle,upper)
	for button in touch_buttons.values():
		(button as Button).size = Vector2(width,52)
	var pad_width := minf(140.0,maxf(112.0,safe.size.x*0.34))
	touch_pad.position = Vector2(safe.position.x+12.0,safe.end.y-pad_width-12.0)
	touch_pad.size = Vector2(pad_width,pad_width)
	touch_thumb.size = Vector2(40,40)
	_update_touch_thumb()
	overlay_status.position = Vector2(safe.position.x+12.0, maxf(77.0,safe.position.y+63.0))
	overlay_context.position = Vector2(safe.position.x+12.0,maxf(130.0,safe.end.y-180.0))

func _update_touch_thumb() -> void:
	if touch_pad == null or touch_thumb == null: return
	var room := touch_pad.size-touch_thumb.size
	touch_thumb.position = touch_pad.position+room*0.5+touch_move*(room.x*0.45)

func _clear_touch_controls() -> void:
	hub_tap_finger = -1
	hub_tap_start = Vector2.ZERO
	hub_tap_cancelled = false
	touch_move = Vector2.ZERO
	touch_move_axis = Vector2.ZERO
	move_finger = -1
	look_finger = -1
	jump_requested = false
	fire_requested = false
	use_requested = false
	touch_jump_was_down = false
	touch_dash_was_down = false
	touch_use_was_down = false
	holding_use = false
	touch_actions.clear()
	if is_instance_valid(shield_ring): shield_ring.visible = false
	_update_touch_thumb()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_clear_touch_controls()
		if auto_tour != null and auto_tour.running: auto_tour.stop()

func _process(_delta: float) -> void:
	var view := get_viewport().get_visible_rect().size
	var safe := _viewport_safe_area(view)
	_refresh_starfall_entry(safe)
	if auto_root != null and (view != auto_last_size or pad.menu != auto_layout_menu or safe != last_auto_safe): _layout_auto_ui(view)
	if touch_ui != null and touch_ui.visible and (view != last_touch_view or safe != last_touch_safe): _layout_touch_controls(view)
	if auto_tour != null and auto_tour.running:
		auto_status.visible = auto_status_panel.visible
		if pad.menu:
			auto_status.text = "TOUR %d/%d  ·  %ds\nXBOX / SETTINGS" % [
				auto_tour.index+1,auto_tour.STAGES.size(),auto_tour.remaining()
			]
		else:
			auto_status.text = "SCRIPTED INSPECTION %d/%d  ·  %ds\n%s" % [
				auto_tour.index+1,auto_tour.STAGES.size(),auto_tour.remaining(),auto_tour.title()
			]

func _set_mode(mode: String) -> void:
	current_drill = mode
	courier.visible = mode == DRILL_ESCORT
	tether.visible = mode == DRILL_ESCORT
	shield_ring.visible = false
	if mode == DRILL_ESCORT:
		escort_progress = 0.0
		courier_hp = 100
		blocked = 0
		attack_timers = [1.25,1.85]
		courier.position = Vector3(-32,3.2,0)
		message("WARDEN / 01: Stay within 7 m. Hold E to shield the courier.")
	elif mode == DRILL_TARGET:
		message("TARGET / DASH: Move, dash with Q, aim and fire.")
	elif mode == DRILL_PORTAL:
		message("PORTAL HOP: E near a pad, K to return.")

func activate_pedestal(index: int) -> void:
	match index:
		0:
			warp("Arena")
			_set_mode(DRILL_TARGET)
		1:
			warp("Arch")
			_set_mode(DRILL_ESCORT)
		2:
			_set_mode(DRILL_PORTAL)
			warp(portal_nodes[portal_index])
			portal_index=(portal_index+1)%portal_nodes.size()

func return_to_hub() -> void:
	_clear_touch_controls()
	_set_mode("HUB")
	warp("Hub")

func back_to_title() -> void:
	if auto_tour != null and auto_tour.running: auto_tour.stop()
	_clear_touch_controls()
	pad_reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/bootstrap/main.tscn")

func warp(zone: String) -> void:
	super.warp(zone)
	# Re-centre the player on the back of the deck to see all cards and the valley.
	if zone == "Hub":
		player.position = Vector3(0,35.1,62)
		player.rotation.y = 0.0
		pitch = -0.35
		camera.rotation.x = pitch

func interact() -> void:
	var index := get_hub_focus()
	if index < 0: index = nearest(terminals,3.4)
	if index >= 0:
		activate_pedestal(index)
		return
	if current_drill==DRILL_PORTAL and player.position.distance_to(stops.get("Arena",Vector3.ZERO)) < 6.0:
		portal_index = (portal_index+1)%portal_nodes.size()
		warp(portal_nodes[portal_index])
		return
	super.interact()

func _activate_hub_screen_tap(screen_pos: Vector2) -> bool:
	# Hit the actual physical hologram collider: do not use decorative
	# rectangles or fake 2D buttons as a substitute for a 3D tap.
	if current_drill != "HUB" or pad.menu or (auto_tour != null and auto_tour.running): return false
	var start := camera.project_ray_origin(screen_pos)
	var ray := PhysicsRayQueryParameters3D.create(start,start+camera.project_ray_normal(screen_pos)*35.0)
	ray.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty(): return false
	var index := hub_cards.find(hit["collider"])
	if index < 0: index = terminals.find(hit["collider"])
	if index < 0: return false
	activate_pedestal(index)
	return true

func _click_pedestal(screen_pos: Vector2) -> bool:
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE: return false
	return _activate_hub_screen_tap(screen_pos)

func _unhandled_input(e: InputEvent) -> void:
	if scene_transition_pending: return
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F9:
		_toggle_auto_tour()
		return
	# Tour ON: only the AUTO button or Escape/F9 can end scripted input.
	if auto_tour != null and auto_tour.running:
		if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE: auto_tour.stop()
		return
	# Godot logical Xbox packets go through the shared remapping adapter.
	# The UI consumes its own navigation; no world action may leak from settings.
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		var was_menu: bool = pad.menu
		super._unhandled_input(e)
		if pad.menu:
			_clear_touch_controls()
			return
		if was_menu: return
		if e is InputEventJoypadButton:
			var token: String = str(pad.BUTTONS.get(e.button_index,""))
			if e.pressed and token == pad.glyph("Dash"): _request_dash()
			if e.pressed and token == pad.glyph("Hub"): return_to_hub()
			if e.pressed and token == pad.glyph("Title"): back_to_title()
		# X can be held to shield the Warden or revive allies, even if remapped.
		holding_use = bool(pad.held.get(pad.glyph("Interact"),false))
		if holding_use and (current_drill == DRILL_ESCORT or nearest(pods,3.0)>=0):
			use_requested = false
		return
	if pad.menu:
		if e is InputEventKey: super._unhandled_input(e)
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_K: return_to_hub(); return
			KEY_F8: open_starfall(); return
			KEY_F10: back_to_title(); return
			KEY_F1: show_hints = not show_hints; return
			KEY_F2: touch_overlay_allowed = not touch_overlay_allowed; return
			KEY_Q: _request_dash(); return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if _click_pedestal(e.position): return
	if e is InputEventKey and e.physical_keycode==KEY_E:
		holding_use = e.pressed
		if current_drill==DRILL_ESCORT or nearest(pods,3.0)>=0: return
	if e is InputEventScreenTouch:
		var view := get_viewport().get_visible_rect().size
		if e.pressed:
			if current_drill == "HUB":
				if hub_tap_finger < 0:
					hub_tap_finger = e.index
					hub_tap_start = e.position
					hub_tap_cancelled = false
				else:
					hub_tap_cancelled = true
			if e.position.x < view.x*0.44 and e.position.y > view.y*0.32 and move_finger < 0:
				move_finger = e.index
				move_origin = e.position
				touch_move = Vector2.ZERO
				touch_move_axis = Vector2.ZERO
			elif e.position.x >= view.x*0.44 and look_finger < 0:
				look_finger = e.index
		else:
			var short_tap: bool = e.index == hub_tap_finger and not hub_tap_cancelled and e.position.distance_to(hub_tap_start) <= HUB_TAP_SLOP
			if e.index == hub_tap_finger:
				hub_tap_finger = -1
				hub_tap_cancelled = false
			if e.index == move_finger:
				move_finger = -1
				touch_move = Vector2.ZERO
				touch_move_axis = Vector2.ZERO
				_update_touch_thumb()
			if e.index == look_finger: look_finger = -1
			if short_tap and _activate_hub_screen_tap(e.position): return
		return
	if e is InputEventScreenDrag:
		if e.index == hub_tap_finger and e.position.distance_to(hub_tap_start) > HUB_TAP_SLOP:
			hub_tap_cancelled = true
		if e.index == move_finger:
			touch_move = ((e.position-move_origin)/TOUCH_STICK_RADIUS).limit_length(1.0)
			touch_move_axis = touch_move
			_update_touch_thumb()
		elif e.index == look_finger:
			player.rotate_y(-e.relative.x*0.0038)
			pitch = clampf(pitch-e.relative.y*0.0038,-1.42,1.42)
			camera.rotation.x = pitch
		return
	super._unhandled_input(e)

func _request_dash() -> void:
	if current_drill != DRILL_TARGET or dash_cooldown>0.0: return
	dash_left = 0.23
	dash_cooldown = 2.0
	message("DASH")

func _escort_tick(dt: float) -> void:
	var nearby := player.position.distance_to(courier.position)<7.0
	if nearby: escort_progress = minf(1.0,escort_progress+dt/29.0)
	var points := [Vector3(-32,3.2,0),Vector3(-19,2,0),Vector3(0,1.3,0),Vector3(17,3,0),Vector3(33,7.2,0)]
	var f := escort_progress*4.0
	var seg := mini(int(f),3)
	courier.position = points[seg].lerp(points[seg+1],f-seg)+Vector3(0,sin(clock*2.0)*0.13,0)
	courier_core.rotation.y += dt
	nearby = player.position.distance_to(courier.position)<7.0
	var defending := nearby and (holding_use or bool(touch_actions.get("USE",false)))
	shield_ring.visible = defending
	for i in range(attack_timers.size()):
		attack_timers[i] -= dt
		if attack_timers[i] <= 0.0:
			attack_timers[i] += 1.9+i*0.25
			if defending: blocked += 1
			else: courier_hp = maxi(0,courier_hp-9)
	if courier_hp <= 0:
		message("WARDEN LOST — press K to restart from the hub.")
		_set_mode("ESCORT_LOST")
	elif escort_progress >= 1.0:
		_set_mode("ESCORT_COMPLETE")
		message("RESCUE / 01 COMPLETE  ·  K returns to Hub")

func _physics_process(delta: float) -> void:
	dash_cooldown = maxf(0.0,dash_cooldown-delta)
	fire_cooldown = maxf(0.0,fire_cooldown-delta)
	var menu_open: bool = pad.menu
	var touring: bool = auto_tour != null and auto_tour.running
	if (menu_open or touring) and not touch_actions.is_empty(): _clear_touch_controls()
	var dash_down := bool(touch_actions.get("DASH",false)) if not menu_open and not touring else false
	if dash_down and not touch_dash_was_down: _request_dash()
	touch_dash_was_down = dash_down
	var jump_down := bool(touch_actions.get("JUMP",false)) if not menu_open and not touring else false
	if jump_down and not touch_jump_was_down: jump_requested = true
	touch_jump_was_down = jump_down
	var use_down := bool(touch_actions.get("USE",false)) if not menu_open and not touring else false
	if use_down and not touch_use_was_down and current_drill != DRILL_ESCORT and nearest(pods,3.0)<0:
		use_requested = true
	touch_use_was_down = use_down
	if not menu_open and not touring and bool(touch_actions.get("FIRE",false)) and fire_cooldown<=0.0:
		fire_requested = true
		fire_cooldown = 0.18
	super._physics_process(delta)
	if bool(touch_actions.get("AIM",false)) and not menu_open and not touring:
		camera.fov = move_toward(camera.fov,58.0,160.0*delta)
	if is_instance_valid(touch_ui):
		var forced_touch := OS.get_environment("AF_FORCE_TOUCH_UI")=="1"
		touch_ui.visible = (auto_tour.preview_touch_ui if touring else (forced_touch or (DisplayServer.is_touchscreen_available() and not pad.active))) and not pad.menu and touch_overlay_allowed
	if dash_left > 0:
		dash_left = maxf(0.0,dash_left-delta)
		var movement := Vector3(player.velocity.x,0,player.velocity.z)
		if movement.length_squared()<0.25: movement = -player.global_basis.z
		player.move_and_collide(movement.normalized()*17.0*delta)
	if current_drill == DRILL_ESCORT: _escort_tick(delta)
	var pod_id := nearest(pods,3.0)
	var use_held := holding_use or bool(touch_actions.get("USE",false))
	if pod_id>=0 and current_drill != DRILL_ESCORT and int(pods[pod_id].get_meta("health",0))<2 and use_held:
		revive_progress += delta
		if revive_progress >= 1.2:
			revive_progress = 0.0
			super.interact()
	else: revive_progress = 0.0
	overlay_status.text = "%s  ·  SHOTS %d  HITS %d  DASH %s" % [current_drill,shots,hits,("READY" if dash_cooldown<=0 else "%.1fs"%dash_cooldown)]
	var hovered := get_hub_focus()
	if is_instance_valid(holographic_ui):
		holographic_ui.set_focus(hovered)
	revive_bar.value = revive_progress
	revive_bar.visible = revive_progress>0.0 and not pad.menu
	hit_flash_left = maxf(0.0,hit_flash_left-delta)
	hit_marker.visible = hit_flash_left>0.0 and not pad.menu
	if is_instance_valid(rig):
		rig.position.z = move_toward(rig.position.z,-0.77,delta*3.2)
	var context: String = ("WARDEN HP %d  ·  BLOCKED %d  ·  ESCORT %d%%" % [courier_hp,blocked,int(escort_progress*100)]) if current_drill==DRILL_ESCORT else (("HOLD %s TO REVIVE" % (pad.glyph("Interact") if pad.active else "E")) if revive_progress>0 else notice)
	if is_instance_valid(action_hint) and not pad.menu and not context.is_empty(): action_hint.text = context
	if current_drill=="HUB" and hovered>=0 and not pad.menu:
		action_hint.text = "[%s] LAUNCH · %s" % [pad.glyph("Interact") if pad.active else "E",["Target & Dash","Warden Escort","Arena · Rescue · Hub"][hovered]]
	overlay_context.hide()
	# Keep separate drill status off the main player statistics at wider sizes.
	var view_width := get_viewport().get_visible_rect().size.x
	var touch_mode := is_instance_valid(touch_ui) and touch_ui.visible
	# Never put keyboard hint plates under phone thumb controls or fire buttons.
	if is_instance_valid(control_hint): control_hint.visible = not touch_mode and not pad.menu
	if is_instance_valid(portal_hint): portal_hint.visible = not touch_mode and not pad.menu
	overlay_status.visible = false # The main dark HUD plate already contains these statistics.
	overlay_status.position = Vector2(view_width-490,18)
	if is_instance_valid(control_hint) and show_hints and not pad.menu:
		control_hint.text = "Q / B DASH   E / X HOLD\nK / Y HUB   F1 HINTS"

func shoot() -> void:
	var old_hits := hits
	super.shoot()
	if hits>old_hits:
		hit_flash_left = 0.42
		if is_instance_valid(rig): rig.position.z += 0.075

func update_hud() -> void:
	super.update_hud()
	if not pad.menu:
		hud.text = "AETHERFALL // THE UNBOUND REACH\n%s  ·  SHOTS %d  HITS %d  DASH %s" % [current_drill,shots,hits,("READY" if dash_cooldown<=0 else "%.1fs"%dash_cooldown)]
		if current_drill == "HUB":
			portal_hint.text = "HERO HUB\n%s" % (notice if not notice.is_empty() else "Choose a station")
