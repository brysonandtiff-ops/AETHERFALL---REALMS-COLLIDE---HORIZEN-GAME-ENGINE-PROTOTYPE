shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;

uniform float motion = 1.0;

void fragment() {
	float stream = sin(UV.x * 32.0) * 0.45 + sin(UV.x * 74.0) * 0.22;
	float foam = sin(UV.y * 25.0 - TIME * motion * 3.6 + stream * 2.4);
	vec3 deep = vec3(0.046, 0.33, 0.53);
	vec3 bright = vec3(0.58, 0.96, 1.0);
	ALBEDO = mix(deep, bright, clamp(0.42 + stream * 0.43 + foam * 0.15 + exp(-UV.y * 16.0), 0.0, 1.0));
	float edge = min(UV.x, 1.0 - UV.x);
	ALPHA = (0.76 + 0.16 * stream) * smoothstep(0.0, 0.12, edge) * (1.0 - smoothstep(0.34, 1.0, UV.y));
}
