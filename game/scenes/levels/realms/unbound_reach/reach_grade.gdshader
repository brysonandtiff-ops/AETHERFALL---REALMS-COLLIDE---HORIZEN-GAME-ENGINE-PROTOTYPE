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
	vec3 tone = mix(source, smoothstep(vec3(.021),vec3(.996),source),.34);
	tone += vec3(.002,.012,.031)*(1.-smoothstep(.03,.44,luma));
	tone += vec3(.041,.02,-.009)*smoothstep(.53,.92,luma);
	// Preserve soft specular highlights while keeping texture in the midtones.
	tone += clamp(source-middle,vec3(-.085),vec3(.085))*.105;
	// A subtle split between blue shade and honey-coloured highlights.
	tone = mix(vec3(luma),tone,.93);
	tone *= vec3(.991,.995,.984);
	tone += (1.-tone)*halo;
	// Roll off small, brilliant sources with a warm core and a violet
	// fringe. Use the same mip chain, so UI and text stay out of the lens.
	vec3 narrow = textureLod(scene,uv,1.25).rgb;
	float pin = smoothstep(.72,1.,max(narrow.r,max(narrow.g,narrow.b)));
	float soft = smoothstep(.485,.92,max(middle.r,max(middle.g,middle.b)));
	tone += (1.-tone)*(.14*pin*narrow + .15*soft*broad*vec3(1.,.8,1.19));
	tone *= vec3(1.015,1.,.985);
	float corner = smoothstep(.32,.73,length(uv-.5));
	COLOR = vec4(tone*(1.-corner*.27),1.);
}
