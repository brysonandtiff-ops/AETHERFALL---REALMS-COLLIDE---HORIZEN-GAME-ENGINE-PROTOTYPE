extends "res://scripts/levels/starfall_practice_ai.gd"
## Local objective challenge versus a training bot; not a competitive team match.
const MATCH_SECONDS := 120.0
const TARGET_SCORE := 3
var match_state := "COUNTDOWN"
var remaining := 3.0
var result_text := ""
var combat_hud: Control
const HERO_HUB_SCENE := "res://scenes/levels/realms/unbound_reach/unbound_reach.tscn"
var return_button: Button
var scene_transition_pending := false

func _ready() -> void:
	super._ready()
	var layer := CanvasLayer.new()
	add_child(layer)
	var restart := Button.new()
	restart.text = "RESTART MATCH"
	layer.add_child(restart)
	restart.position = Vector2(12, 120)
	restart.pressed.connect(restart_match)
	return_button = Button.new()
	return_button.name = "ReturnToHeroHub"
	return_button.text = "HERO HUB (K)"
	layer.add_child(return_button)
	return_button.position = Vector2(12, 160)
	return_button.pressed.connect(return_to_hero_hub)
	var hud_layer := CanvasLayer.new()
	add_child(hud_layer)
	combat_hud = preload("res://scripts/ui/starfall_combat_hud.gd").new()
	hud_layer.add_child(combat_hud)
	status.get_parent().hide()
	combat_hud.refresh(self, 0.0)

## Opt-in lighting pass for this practice scene only. Imported art and physics are untouched.
func make_environment() -> void:
	super.make_environment()
	for child in get_children():
		if child is WorldEnvironment:
			child.environment.ambient_light_energy = 0.35
			child.environment.ambient_light_color = Color(0.62, 0.72, 0.90)
			child.environment.background_color = Color(0.035, 0.045, 0.08)
		elif child is DirectionalLight3D:
			child.light_energy = 0.75
			child.light_color = Color(0.94, 0.91, 0.85)

func refresh_markers() -> void:
	super.refresh_markers()
	# Replace filled overlapping discs with raised rings, leaving collision unchanged.
	for i in range(markers.size()):
		var marker := markers[i]
		if not marker.mesh is TorusMesh:
			var ring_mesh := TorusMesh.new()
			ring_mesh.inner_radius = 4.75
			ring_mesh.outer_radius = 5.0
			marker.mesh = ring_mesh
			marker.position.y = POINTS[i].y + 0.18
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(1.0, 0.65, 0.12) if i == active_point else Color(0.23, 0.32, 0.45)
		glow.emission_enabled = true
		glow.emission = glow.albedo_color
		glow.emission_energy_multiplier = 0.65 if i == active_point else 0.15
		marker.material_override = glow

func restart_match() -> void:
	if scene_transition_pending: return
	scene_transition_pending = true
	var error := get_tree().reload_current_scene()
	if error != OK:
		scene_transition_pending = false
		push_error("Starfall restart failed: %s" % error)

func return_to_hero_hub() -> void:
	if scene_transition_pending: return
	scene_transition_pending = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var error := get_tree().change_scene_to_file(HERO_HUB_SCENE)
	if error != OK:
		scene_transition_pending = false
		push_error("Hero Hub return failed: %s" % error)

func try_attack() -> void:
	if match_state == "ACTIVE":
		super.try_attack()

func _unhandled_key_input(event: InputEvent) -> void:
	if scene_transition_pending: return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_K:
		get_viewport().set_input_as_handled()
		return_to_hero_hub()
		return
	if match_state == "ACTIVE":
		if event is InputEventKey and event.physical_keycode in [KEY_R, KEY_T]:
			return
		super._unhandled_key_input(event)

func swap_team() -> void:
	# Team identity is locked for the duration of this challenge.
	pass

func finish_match(won: bool) -> void:
	match_state = "FINISHED"
	result_text = "VICTORY" if won else "DEFEAT"
	pilot.velocity = Vector3.ZERO
	bot_body.velocity = Vector3.ZERO

func _physics_process(delta: float) -> void:
	advance_match(delta)
	combat_hud.refresh(self, delta)

func advance_match(delta: float) -> void:
	if match_state == "COUNTDOWN":
		remaining = maxf(0.0, remaining - delta)
		status.text = "STARFALL OBJECTIVE CHALLENGE\nStarts in %d" % ceili(remaining)
		if remaining <= 0.0:
			match_state = "ACTIVE"
			remaining = MATCH_SECONDS
		return
	if match_state == "FINISHED":
		status.text = "%s\nObjectives %d / %d | Eliminations %d | Deaths %d\nRestart to play again" % [result_text, scores[0], TARGET_SCORE, player_state.eliminations, player_state.deaths]
		return
	super._physics_process(delta)
	remaining = maxf(0.0, remaining - delta)
	if scores[0] >= TARGET_SCORE:
		finish_match(true)
	elif remaining <= 0.0:
		finish_match(false)
	status.text += "\nTime %ds | Objectives %d / %d" % [ceili(remaining), scores[0], TARGET_SCORE]
