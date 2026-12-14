extends Node3D

const Roster := preload("res://scenes/ui/HeroRoster.tscn")
const TrialFactory := preload("res://scripts/characters/hero_trial_factory.gd")

@onready var reach = get_parent()

var trial: Node3D
var picker: Control
var picker_layer: CanvasLayer
var selected_id := ""
var hub_mouse_mode: Input.MouseMode
var transition_queued := false

func open_picker() -> void:
	if picker or transition_queued:
		return
	transition_queued = true
	_show_picker.call_deferred()

func _show_picker() -> void:
	if trial:
		trial.set_picker_paused(true)
	else:
		hub_mouse_mode = Input.mouse_mode
		reach.set_roster_modal(true)
	picker = Roster.instantiate()
	picker.configure_for_reach(selected_id)
	picker.hero_chosen.connect(start_trial)
	picker.dismissed.connect(_cancel)
	picker_layer = CanvasLayer.new()
	picker_layer.layer = 10
	add_child(picker_layer)
	picker_layer.add_child(picker)
	transition_queued = false

func start_trial(entry: Dictionary, role: String) -> void:
	if transition_queued:
		return
	transition_queued = true
	_start_trial.call_deferred(entry, role)

func _start_trial(entry: Dictionary, role: String) -> void:
	var next := TrialFactory.create(entry, role)
	if next:
		var pressure := true
		if trial:
			pressure = trial.sentry_enabled
			_remove_trial()
		else:
			if picker == null:
				reach.set_roster_modal(true)
			reach.set_arena_occupied(true)
		selected_id = entry.id
		next.use_reach_arena(open_picker, _leave, pressure)
		next.arena_stone = reach.arena_stone
		next.advance_trial = start_trial
		trial = next
		add_child(trial)
		if picker:
			_close_picker()
	transition_queued = false

func _cancel() -> void:
	if transition_queued:
		return
	transition_queued = true
	_resume.call_deferred()

func _resume() -> void:
	_close_picker()
	if trial:
		trial.set_picker_paused(false)
	else:
		reach.set_roster_modal(false)
		Input.mouse_mode = hub_mouse_mode
	transition_queued = false

func _leave() -> void:
	if transition_queued:
		return
	transition_queued = true
	_return_to_hub.call_deferred()

func _return_to_hub() -> void:
	_remove_trial()
	reach.set_arena_occupied(false)
	reach.return_to_hub()
	reach.set_roster_modal(false)
	transition_queued = false

func _close_picker() -> void:
	remove_child(picker_layer)
	picker_layer.queue_free()
	picker = null
	picker_layer = null

func _remove_trial() -> void:
	remove_child(trial)
	trial.queue_free()
	trial = null
