shader_type spatial;
render_mode cull_disabled, unshaded;

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cross_section = world_position.xz;
	float line = sin(dot(cross_section, vec2(35.1, 51.3)));
	float pulse = sin(world_position.y * 2.2 + TIME * 3.8 + line * 1.7);
	float sheet = 0.25 + 0.75 * smoothstep(0.08, 0.96, line);
	vec3 deep = vec3(0.015, 0.16, 0.24);
	vec3 bright = vec3(0.19, 0.72, 0.83);
	ALBEDO = mix(deep, bright, clamp(sheet * 0.65 + pulse * 0.15, 0.0, 1.0));
}
