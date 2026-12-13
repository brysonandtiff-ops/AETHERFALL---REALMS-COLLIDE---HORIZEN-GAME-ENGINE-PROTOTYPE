extends ColorRect
## One modal for solo trials, Reach trials and escort. The owner suspends gameplay.
const Display := preload("res://scripts/ui/reach_display.gd")
const Hall := preload("res://scripts/ui/hall_style.gd")
const Runes := preload("res://scripts/ui/runes.gd")
var retry: Button
var actor_anchor := .5

func present(won: bool, title: String, detail: String, portrait: Texture2D, actions: Dictionary, review := {}) -> void:
	name = "TrialResult"
	color = Color("070410c9")
	get_node("/root/ReachDisplay").cue("Victory" if won else "Defeat",-13.0)
	var dial := preload("res://scripts/ui/astral_frame.gd").new()
	dial.centered = true
	add_child(dial)
	dial.modulate = Color("ffe7bb") if won else Color("ff4f7c")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var tint := Color("ffdc89") if won else Color("ff8a9b")
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",Hall.panel("focus" if Display.contrast else ("selected" if won else "loss"),18))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",9)
	panel.add_child(box)
	var crest := TextureRect.new()
	crest.texture = portrait if portrait else Runes.icon("crown" if won else "crystal")
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(crest)
	var heading := Label.new()
	heading.name = "Outcome"
	heading.text = "VICTORY" if won else "DEFEAT"
	Hall.heading(heading,tint)
	box.add_child(heading)
	for line in [title,detail]:
		var label := Label.new()
		label.text = line
		label.add_theme_font_override("font",Hall.body())
		label.add_theme_font_size_override("font_size",18 if box.get_child_count()==2 else 16)
		box.add_child(label)
	for label in [heading,box.get_child(2),box.get_child(3)]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not review.is_empty():
		var strip := preload("res://scripts/ui/mastery_strip.gd").new()
		strip.name = "TrialReview"
		var count: int = review.gained.count(true)
		var header := "MASTERY"
		strip.new_best = review.record
		var mode := "Sentry fire" if review.timed else "Free practice"
		var casts := "%d cast%s" % [review.casts,"s" if review.casts != 1 else ""]
		var caption := "%s   ·   %s   ·   %s" % [mode,review.time,casts]
		if count > 0:
			var award := "%d new seal%s" % [count,"s" if count != 1 else ""]
			caption = "%s   ·   %s   ·   %s" % [award,casts,mode if review.record else review.time]
		strip.update_record(review.summary,header,caption,review.gained)
		box.add_child(strip)
	var row := BoxContainer.new()
	box.add_child(row)
	for caption in actions:
		var button := Button.new()
		button.text = caption
		if not retry:
			button.theme_type_variation = &"AccentButton"
		Display.style_button(button)
		button.add_theme_font_size_override("font_size",15)
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(button)
		button.pressed.connect(actions[caption])
		if not retry:
			retry = button
	var fit := func():
		var short := size.y-Display.inset.y-Display.inset.w < 520
		var narrow := size.x-Display.inset.x-Display.inset.z < 550
		var available := size.x - Display.inset.x - Display.inset.z
		var split: bool = review.get("stage",false) and available >= 800. and available >= size.y*1.19
		var reserve := minf(available*.56,available-518.) if split else 0.
		actor_anchor = (Display.inset.x+reserve*.5)/size.x if split else .5
		dial.visible = not split
		color = Color("0704100a") if split else Color("070410c9")
		center.offset_left = Display.inset.x+reserve
		center.offset_top = Display.inset.y
		center.offset_right = -Display.inset.z
		center.offset_bottom = -Display.inset.w
		row.vertical = narrow and not short
		box.add_theme_constant_override("separation",4 if short else 9)
		crest.visible = not split and (not short or review.is_empty())
		crest.custom_minimum_size.y = 60 if short else 128
		heading.add_theme_font_size_override("font_size",38 if short or narrow else 54)
		panel.custom_minimum_size.x = 310 if narrow else 490
	resized.connect(fit)
	fit.call()
	retry.grab_focus()
	if not Display.reduced:
		modulate.a = 0.0
		create_tween().tween_property(self,"modulate:a",1.0,0.28)
