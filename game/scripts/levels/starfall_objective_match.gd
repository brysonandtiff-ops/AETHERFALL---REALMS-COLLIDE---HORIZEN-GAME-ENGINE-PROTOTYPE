extends "res://scripts/levels/starfall_practice_ai.gd"
## Local objective challenge versus a training bot; not a competitive team match.
const MATCH_SECONDS := 120.0
const TARGET_SCORE := 3
var match_state := "COUNTDOWN"
var remaining := 3.0
var result_text := ""
var combat_hud: Control

func _ready() -> void:
	super._ready()
	var layer := CanvasLayer.new()
	add_child(layer)
	var restart := Button.new()
	restart.text = "RESTART MATCH"
	layer.add_child(restart)
	restart.position = Vector2(12, 120)
	restart.pressed.connect(restart_match)
	var hud_layer := CanvasLayer.new()
	add_child(hud_layer)
	combat_hud = preload("res://scripts/ui/starfall_combat_hud.gd").new()
	hud_layer.add_child(combat_hud)
	status.get_parent().hide()
	combat_hud.refresh(self, 0.0)

func restart_match() -> void:
	get_tree().reload_current_scene()

func try_attack() -> void:
	if match_state == "ACTIVE":
		super.try_attack()

func _unhandled_key_input(event: InputEvent) -> void:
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
