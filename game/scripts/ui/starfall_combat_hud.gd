extends Control
## Provisional runtime HUD, not a replacement for locked final UI artwork.
var heading: Label
var objective: Label
var player_label: Label
var enemy_label: Label
var player_bar: ProgressBar
var enemy_bar: ProgressBar
var result: Label
var feedback: Label
var last_hp := -1
var last_enemy_hp := -1
var feedback_left := 0.0

func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.045, 0.075, 0.94)
	style.border_color = Color(0.35, 0.48, 0.60)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func label(parent: Control, size: int, tint: Color) -> Label:
	var item := Label.new()
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", tint)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

func bar(parent: Control, tint: Color) -> ProgressBar:
	var item := ProgressBar.new()
	item.custom_minimum_size = Vector2(0, 12)
	item.show_percentage = false
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = tint
	fill.set_corner_radius_all(3)
	item.add_theme_stylebox_override("fill", fill)
	parent.add_child(item)
	return item

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.offset_left = -164
	panel.offset_right = 164
	panel.offset_top = 10
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", panel_style())
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading = label(stack, 18, Color(0.9, 0.95, 1.0))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective = label(stack, 14, Color(1.0, 0.85, 0.45))
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	player_label = label(stack, 14, Color(0.45, 0.9, 1.0))
	player_bar = bar(stack, Color(0.15, 0.72, 0.95))
	enemy_label = label(stack, 14, Color(1.0, 0.56, 0.55))
	enemy_bar = bar(stack, Color(0.95, 0.25, 0.30))
	feedback = label(stack, 14, Color(1.0, 0.85, 0.45))
	feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result = label(stack, 24, Color.WHITE)
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.hide()

func refresh(arena: Node, delta: float) -> void:
	var hp: int = arena.player_state.health
	var enemy_hp: int = arena.opponent_state.health
	player_bar.max_value = arena.player_state.max_health
	player_bar.value = hp
	enemy_bar.max_value = arena.opponent_state.max_health
	enemy_bar.value = enemy_hp
	player_label.text = "YOU / BLUE   %d HP" % hp
	enemy_label.text = "TRAINING BOT / RED   %d HP" % enemy_hp
	heading.text = "STARFALL  |  %02d:%02d" % [ceili(arena.remaining) / 60, ceili(arena.remaining) % 60]
	objective.text = "OBJECTIVES %d/%d  |  ELIMS %d  |  DEATHS %d" % [arena.scores[0], arena.TARGET_SCORE, arena.player_state.eliminations, arena.player_state.deaths]
	feedback_left = maxf(0.0, feedback_left - delta)
	if last_enemy_hp >= 0 and enemy_hp < last_enemy_hp:
		feedback.text = "ELIMINATION" if enemy_hp == 0 else "HIT CONFIRMED"
		feedback_left = 1.0
	elif last_hp >= 0 and hp < last_hp:
		feedback.text = "RESPAWNING" if hp == 0 else "DAMAGE TAKEN"
		feedback_left = 1.0
	if feedback_left <= 0.0:
		feedback.text = "F / ATTACK"
	last_hp = hp
	last_enemy_hp = enemy_hp
	result.visible = arena.match_state != "ACTIVE"
	if arena.match_state == "COUNTDOWN":
		result.text = "GET READY %d" % ceili(arena.remaining)
	elif arena.match_state == "FINISHED":
		result.text = arena.result_text
