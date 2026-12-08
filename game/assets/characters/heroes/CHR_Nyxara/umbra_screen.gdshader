shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform float integrity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec2 panel = UV * 2.0 - 1.0;
	vec2 orbit = panel * vec2(1.47, 1.0);
	float border = smoothstep(0.91, 0.985, max(abs(panel.x), abs(panel.y)));
	float crown = exp(-45.0 * abs(length(orbit) - 0.56));
	float disk = 1.0 - smoothstep(0.46, 0.58, length(orbit - vec2(0.12, 0.03)));
	float shimmer = 0.5 + 0.5 * sin(length(orbit) * 28.0 - TIME * 2.3);
	vec3 violet = mix(vec3(0.20, 0.065, 0.37), vec3(0.51, 0.27, 0.97), 0.42 + 0.35 * shimmer);
	vec3 rim = mix(vec3(0.87, 0.49, 0.76), vec3(0.76, 0.57, 1.0), integrity);
	ALBEDO = mix(violet * (1.0 - 0.75 * disk), rim, max(border, crown * 0.84));
	EMISSION = rim * (0.55 * border + 0.75 * crown);
	ALPHA = min(0.94, 0.26 + 0.38 * border + 0.44 * crown + 0.19 * disk);
}
