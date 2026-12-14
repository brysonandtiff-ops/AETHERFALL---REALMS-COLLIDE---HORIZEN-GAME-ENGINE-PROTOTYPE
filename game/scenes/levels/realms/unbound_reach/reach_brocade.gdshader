shader_type spatial;
render_mode cull_disabled;

uniform float motion = 1.0;

void vertex() {
	float phase = UV.x * 6.28 + UV.y * 3.0 + TIME * 1.65 * motion;
	VERTEX.z += UV.y * (0.17 * sin(phase) + 0.1 * sin(phase * 1.75));
}

void fragment() {
	vec2 p = abs(UV - vec2(0.5, 0.42));
	float mark = p.x + 2.25 * p.y;
	float seam = min(abs(p.x - 0.436), abs(p.x - 0.386));
	float crest = min(abs(mark - 0.31), min(abs(mark - 0.21), abs(p.x * 0.72 + p.y * 1.75 - 0.068)));
	float thread = 1.0 - smoothstep(0.009, 0.022, min(crest, seam));
	float weave = cos(190.0*UV.x)*cos(294.0*UV.y);
	vec3 cloth = mix(vec3(0.126, 0.04, 0.27), vec3(0.59, 0.075, 0.64), UV.y);
	vec3 gold = vec3(0.99, 0.67, 0.28);
	ALBEDO = mix(cloth, gold, thread) * (0.72 + 0.18 * cos(UV.x * 21.99) + .052*weave);
	ROUGHNESS = .65 - .38*thread;
	METALLIC = thread*.65;
	EMISSION = .25*gold*thread + .12*cloth;
	RIM = .46;
}
