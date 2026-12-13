extends CanvasLayer
## Optional flyover in the live arena. The player's camera and transform stay in the Hub.
const Display := preload("res://scripts/ui/reach_display.gd")
const Hall := preload("res://scripts/ui/hall_style.gd")
const DURATION := 4.2
# Location, start and end of the dolly, point of interest, vertical field of view.
const SHOTS := [
	["The Unbound Reach", Vector3(7,33,48), Vector3(-5,26,41), Vector3(0,14,-27), 76.],
	["Western Arch", Vector3(-20,8,6), Vector3(-23,5.1,1.2), Vector3(-33,6.6,0), 66.],
	["Crystal Overlook", Vector3(-25,20,-26), Vector3(-30,18,-29), Vector3(-36,19,-34), 68.],
	["Rescue Gardens", Vector3(26,9.6,-1.55), Vector3(32,7.8,1.25), Vector3(38,8.1,4.85), 67.],
	["The Arena", Vector3(1,6.1,24), Vector3(-1,2.1,12), Vector3(0,3,-14), 62.],
	["Northern Citadel", Vector3(-13,14,-40), Vector3(0,19,-47), Vector3(0,28,-105), 68.],
]
var score: AudioStreamPlayer
var lens := Camera3D.new()
var shade := ColorRect.new()
var caption := Label.new()
var counter := Label.new()
var controls := HBoxContainer.new()
var pause_button := Button.new()
var next_button := Button.new()
var enter_button := Button.new()
var shot := 0
var elapsed := 0.
var stopped := false
@onready var reach = get_parent()

func _ready() -> void:
	layer = 8
	reach.set_roster_modal(true)
	reach.player.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	lens.far = 420.
	lens.set_cull_mask_value(2,false)
	add_child(lens)
	lens.make_current()
	stopped = Display.reduced
	_overlay()
	_frame()
	if Display.music and DisplayServer.get_name() != "headless":
		score = AudioStreamPlayer.new()
		score.stream = preload("res://audio/music/Hall.wav")
		score.volume_db = -17.
		add_child(score)
		score.finished.connect(score.play)
		score.play(reach.tour_music_position)

func _overlay() -> void:
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([Color("10071c00"), Color("090619ff")])
	gradient.fill_from = Vector2(.5,0)
	gradient.fill_to = Vector2(.5,1)
	var fade := TextureRect.new()
	fade.texture = gradient
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	var strip := BoxContainer.new()
	add_child(strip)
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var labels := VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.add_theme_constant_override("separation",-3)
	strip.add_child(labels)
	labels.add_child(counter)
	labels.add_child(caption)
	Hall.heading(caption)
	counter.add_theme_font_override("font",Hall.body())
	counter.add_theme_font_size_override("font_size",16)
	counter.add_theme_color_override("font_color",Color("f6e3ff"))
	counter.add_theme_constant_override("outline_size",4)
	counter.add_theme_color_override("font_outline_color",Color("10071c"))
	strip.add_child(controls)
	controls.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	controls.add_theme_constant_override("separation",8)
	enter_button.theme_type_variation = &"AccentButton"
	enter_button.text = "Enter hub"
	pause_button.text = "Pause"
	pause_button.visible = not Display.reduced
	for button in [pause_button,next_button,enter_button]:
		Display.style_button(button)
		button.custom_minimum_size = Vector2(88,46)
		button.add_theme_font_size_override("font_size",18)
		controls.add_child(button)
	pause_button.pressed.connect(_toggle)
	next_button.pressed.connect(_next)
	enter_button.pressed.connect(_finish)
	var layout := func():
		var width := get_viewport().get_visible_rect().size.x - Display.inset.x - Display.inset.z
		var narrow := width < 750.
		strip.vertical = narrow
		var margin := 14 if narrow else 38
		strip.offset_left = margin + Display.inset.x
		strip.offset_right = -margin - Display.inset.z
		strip.offset_bottom = -margin - Display.inset.w
		strip.offset_top = strip.offset_bottom - (114 if narrow else 75)
		caption.add_theme_font_size_override("font_size",22 if narrow else 32)
		controls.alignment = BoxContainer.ALIGNMENT_BEGIN if narrow else BoxContainer.ALIGNMENT_END
		fade.offset_top = strip.offset_top - (35 if Display.contrast else 80)
	get_viewport().size_changed.connect(layout)
	get_viewport().size_changed.connect(_frame)
	layout.call()
	if Display.reduced:
		next_button.grab_focus()
	else:
		pause_button.grab_focus()

func _process(delta: float) -> void:
	if stopped:
		return
	elapsed += delta
	if elapsed >= DURATION:
		_next()
	else:
		_frame()

func _frame() -> void:
	var pose: Array = SHOTS[shot]
	var t := .5 if Display.reduced else elapsed / DURATION
	var glide := lerpf(t,smoothstep(0.,1.,t),.45)
	var start: Vector3 = pose[1]
	lens.position = start.lerp(pose[2],glide)
	# Preserve the skyline and the moon together when turning a phone upright.
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var portrait := 1.-smoothstep(.45,.94,aspect)
	var focus: Vector3 = pose[3]
	if shot == 0 or shot == SHOTS.size()-1:
		focus.x = lerpf(focus.x,lens.position.x-.18*(lens.position.z-focus.z),portrait)
	lens.look_at(focus)
	lens.fov = pose[4] - 4.*glide + 11.*portrait
	if score and shot == SHOTS.size()-1:
		score.volume_db = -17.-35.*smoothstep(.66,1.,t)
	var edge := minf(t,1.-t)
	var dip := 0. if stopped else 1.-smoothstep(0.,.083,edge)
	shade.color = Color(.025,.014,.054,dip)
	caption.modulate.a = 1.-dip
	if caption.text != pose[0]:
		caption.text = pose[0]
		counter.text = "REALM TOUR     /     %02d   OF   %02d" % [shot+1, SHOTS.size()]
		next_button.text = "Finish" if shot == SHOTS.size()-1 else "Next"

func _next() -> void:
	if shot == SHOTS.size()-1:
		_finish()
		return
	shot += 1
	elapsed = 0.
	_frame()

func _toggle() -> void:
	if Display.reduced:
		return
	stopped = not stopped
	pause_button.text = "Resume" if stopped else "Pause"
	_frame()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START):
		get_viewport().set_input_as_handled()
		_finish()
	elif not Display.reduced and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		_toggle()

func _finish() -> void:
	stopped = true
	reach.player.show()
	reach.set_roster_modal(false)
	queue_free()
