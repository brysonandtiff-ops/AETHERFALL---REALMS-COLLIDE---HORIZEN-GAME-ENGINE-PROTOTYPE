shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
// Readability only. A constant-pixel rim behind opposing fighters, drawn as an
// overlay so the imported meshes and their own materials are never edited.
uniform vec3 tint : source_color = vec3(1.0, 0.2, 0.33);
uniform float width = 2.2;
uniform float flash = 0.0;

void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip = PROJECTION_MATRIX * view;
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	vec2 away = (PROJECTION_MATRIX * vec4(n, 0.0)).xy * VIEWPORT_SIZE;
	away /= max(length(away), 0.0001);
	float px = width * (1.0 + flash) * max(VIEWPORT_SIZE.y / 720.0, 0.75);
	clip.xy += away * px * 2.0 / VIEWPORT_SIZE * clip.w;
	// Sit half a metre behind the body, so only the silhouette shows and creases
	// inside the model stay clean.
	view.z -= 0.5;
	vec4 back = PROJECTION_MATRIX * view;
	clip.z = back.z / back.w * clip.w;
	POSITION = clip;
}

void fragment() {
	ALBEDO = mix(tint, vec3(1.0, 0.93, 0.86), clamp(flash, 0.0, 1.0));
}
