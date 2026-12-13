shader_type spatial;
render_mode cull_disabled, unshaded;
uniform float motion = 1.0;
void vertex() {
	float phase = TIME * motion * 0.92 + float(INSTANCE_ID) * 7.17;
	VERTEX += vec3(sin(phase), sin(phase * 0.65), cos(phase)) * vec3(0.24,0.51,0.24);
}
void fragment() {
	ALBEDO = COLOR.rgb;
}
