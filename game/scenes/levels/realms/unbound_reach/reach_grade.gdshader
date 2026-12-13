shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Sample only the completed world. Text, menus and the reticle draw later.
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear_mipmap;

vec3 spill(vec3 sample_rgb) {
	float peak = max(sample_rgb.r, max(sample_rgb.g, sample_rgb.b));
	return sample_rgb * smoothstep(.60, 1., peak);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 source = textureLod(scene, uv, 0.).rgb;
	vec3 middle = textureLod(scene, uv, 2.).rgb;
	vec3 broad = textureLod(scene, uv, 4.5).rgb;
	vec3 halo = spill(middle)*.14 + spill(broad)*.25;
	float luma = dot(source,vec3(.2126,.7152,.0722));
	vec3 tone = mix(source, smoothstep(vec3(.032),vec3(.99),source),.31);
	tone += vec3(.001,.014,.039)*(1.-smoothstep(.03,.44,luma));
	tone += vec3(.038,.012,-.018)*smoothstep(.53,.92,luma);
	// Preserve soft specular highlights while keeping texture in the midtones.
	tone += clamp(source-middle,vec3(-.085),vec3(.085))*.105;
	tone *= vec3(.988,.985,.976);
	tone += (1.-tone)*halo;
	float corner = smoothstep(.32,.73,length(uv-.5));
	COLOR = vec4(tone*(1.-corner*.27),1.);
}
