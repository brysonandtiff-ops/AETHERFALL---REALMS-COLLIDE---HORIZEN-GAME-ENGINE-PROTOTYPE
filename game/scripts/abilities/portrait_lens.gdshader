shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never;

uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float focus = 6.;

void vertex() {
	// Use the existing Veil surface as a screen pass on the results camera.
	POSITION = vec4(VERTEX.xy * 2.5, 1., 1.);
}

void fragment() {
	float z = textureLod(depth, SCREEN_UV, 0.).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.-1., mix(CLIP_SPACE_FAR, 1., z), 1.);
	float behind = -view.z / view.w - focus;
	// Leave the complete figure, its inlay and contact shadow in focus.
	float blur = smoothstep(1.1, 6.6, behind);
	vec3 color = textureLod(scene, SCREEN_UV, 0.).rgb;
	// Compatibility has no spatial screen mip chain. Sample a golden-angle
	// disk with resolution-independent radius, skipping the in-focus pixels.
	if (blur > .01) {
		vec2 offset = vec2(.0018,0.) * blur;
		for (int i = 0; i < 12; i++) {
			offset = mat2(vec2(-.73737,.67549),vec2(-.67549,-.73737)) * offset;
			vec2 sample_uv = SCREEN_UV + offset * sqrt(float(i)+1.) * vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.);
			color += textureLod(scene,sample_uv,0.).rgb;
		}
		color /= 13.;
	}
	ALBEDO = mix(color, color*vec3(.58,.56,.73)+vec3(.047,.022,.056), blur);
}
