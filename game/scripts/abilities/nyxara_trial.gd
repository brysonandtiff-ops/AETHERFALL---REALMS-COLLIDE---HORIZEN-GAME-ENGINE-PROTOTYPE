extends "res://scripts/abilities/roster_trial.gd"

const Kits := preload("res://scripts/characters/roster_kits.gd")
const SCREEN_SHADER := preload("res://assets/characters/heroes/CHR_Nyxara/umbra_screen.gdshader")
const ACTION_CLIPS: Array[StringName] = [&"EclipseCrescent", &"UmbraScreen", &"Moonward", &"TotalEclipse", &"VoidGrasp"]
const MOVEMENT_CLIPS: Array[StringName] = [&"Idle", &"Stride"]
const AMETHYST := Color("b590ff")
const GRASP_TRAIL_TIME := 0.46

var motion: AnimationPlayer
var screen_material: ShaderMaterial
var ally_wards: Array[Node3D] = []
var grasp_path: MeshInstance3D
var grasp_marker: MeshInstance3D
var grasp_material: StandardMaterial3D
var grasp_left := 0.0

func _ready() -> void:
	configure({"id": "CHR_Nyxara", "name": "Nyxara"}, Kits.KITS.CHR_Nyxara, "", "Tank")
	super._ready()

func _setup_kit() -> void:
	super._setup_kit()
	motion = hero.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if motion:
		for clip in MOVEMENT_CLIPS:
			motion.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	screen_material = ShaderMaterial.new()
	screen_material.shader = SCREEN_SHADER
	for ally in allies:
		var ward := ring(Vector3.UP * 0.36, 0.57, 0.026, AMETHYST)
		ward.reparent(ally.body, false)
		ward.hide()
		ally_wards.append(ward)
	grasp_material = StandardMaterial3D.new()
	grasp_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	grasp_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grasp_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	grasp_path = MeshInstance3D.new()
	grasp_path.mesh = ImmediateMesh.new()
	grasp_path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grasp_path)
	grasp_marker = ring(Vector3.ZERO, 0.75, 0.046, AMETHYST) as MeshInstance3D
	grasp_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grasp_marker.material_override = grasp_material

func _reset_kit() -> void:
	super._reset_kit()
	for ward in ally_wards:
		ward.hide()
	_clear_grasp_trail()
	if motion:
		motion.stop()
		motion.play(&"Idle")

func _finish(won: bool) -> void:
	_clear_grasp_trail()
	super._finish(won)

func _clear_grasp_trail() -> void:
	grasp_left = 0.0
	grasp_path.hide()
	grasp_marker.hide()

func set_picker_paused(paused: bool) -> void:
	super.set_picker_paused(paused)
	if motion:
		motion.speed_scale = 0.0 if paused else 1.0

func _cast(action: int) -> bool:
	if not super._cast(action):
		return false
	if motion:
		var clip := ACTION_CLIPS[action]
		if motion.current_animation == clip:
			motion.seek(0.0, true)
		else:
			motion.play(clip, 0.09)
	if action == 1:
		_style_screen()
	elif action == 3:
		var zone: Dictionary = fields.back()
		var orbit := ring(Vector3.UP * 0.035, float(zone.radius) * 0.80, 0.026, AMETHYST)
		orbit.reparent(zone.effect, false)
	return true

func _style_screen() -> void:
	for child in fixture.get_children():
		if child is MeshInstance3D:
			child.hide()
	var panel := QuadMesh.new()
	var shape := fixture.get_child(0).shape as BoxShape3D
	panel.size = Vector2(shape.size.x, shape.size.y)
	var glass := MeshInstance3D.new()
	glass.name = "UmbraWard"
	glass.mesh = panel
	glass.material_override = screen_material
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fixture.add_child(glass)
	screen_material.set_shader_parameter("integrity", 1.0)

func _tick_kit(delta: float) -> void:
	super._tick_kit(delta)
	for i in range(ally_wards.size()):
		ally_wards[i].visible = allies[i].shield > 0.0
	if fixture:
		screen_material.set_shader_parameter("integrity", clampf(fixture_hp / float(kit.actions[1].steps[0].hp), 0.0, 1.0))
	if grasp_left > 0.0:
		grasp_left = maxf(0.0, grasp_left - delta)
		grasp_path.visible = grasp_left > 0.0
		grasp_marker.visible = grasp_path.visible
		grasp_material.albedo_color = Color(AMETHYST, minf(0.92, grasp_left * 3.3))

func _enemy_impulse(target: StaticBody3D, toward: Vector3, distance: float) -> void:
	var start := target.position
	super._enemy_impulse(target, toward, distance)
	var landing := target.position
	if distance <= 0.0 or start.distance_squared_to(landing) < 0.0036:
		return
	# Use the resolved endpoints, so the trail stops at any collision along the pull.
	var height := maxf(player.position.y + 0.14, landing.y - 0.92)
	start.y = height
	landing.y = height
	var travel := landing - start
	var across := travel.normalized().cross(Vector3.UP)
	var mesh := grasp_path.mesh as ImmediateMesh
	mesh.clear_surfaces()
	for side in [-1.0, 1.0]:
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, grasp_material)
		for step in range(13):
			var t := float(step) / 12.0
			var crest := sin(t * PI)
			var curve: Vector3 = start.lerp(landing, t) + across * side * (0.075 + 0.14 * crest) + Vector3.UP * 0.19 * crest
			var half_width := 0.021 + 0.025 * crest
			mesh.surface_add_vertex(curve - across * half_width)
			mesh.surface_add_vertex(curve + across * half_width)
		mesh.surface_end()
	grasp_marker.position = landing
	grasp_left = GRASP_TRAIL_TIME
	grasp_material.albedo_color = Color(AMETHYST, 0.92)
	grasp_path.show()
	grasp_marker.show()

func _cover_message(collider: Object) -> String:
	var is_screen := fixture != null and collider == fixture
	var result := super._cover_message(collider)
	return "Umbra " + result.to_lower() if is_screen else result

func _animate_movement(speed: float, delta: float) -> void:
	if motion == null:
		super._animate_movement(speed, delta)
	elif not motion.is_playing() or motion.current_animation in MOVEMENT_CLIPS:
		var clip := &"Stride" if speed > 0.13 else &"Idle"
		if motion.current_animation != clip:
			motion.play(clip, 0.14)
