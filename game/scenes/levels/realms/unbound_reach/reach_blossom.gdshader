shader_type spatial;
render_mode cull_disabled;
uniform float motion = 1.;
varying float tip;
varying float offset;
void vertex() {
	offset = dot(MODEL_MATRIX[3].xz, vec2(.75,.56));
	tip = clamp(VERTEX.y*1.1,0.,1.);
	float phase = TIME*motion*1.55 + offset;
	VERTEX.xz += motion*tip*tip*vec2(.093*sin(phase),.049*cos(phase*1.43));
}
void fragment() {
	vec3 petals = mix(vec3(.078,.016,.185),vec3(.70,.085,.38),.5+.5*cos(offset));
	vec3 c = mix(vec3(.016,.117,.117),petals,smoothstep(.28,.82,tip));
	ALBEDO = c;
	ROUGHNESS = .44;
	EMISSION = (c+.09)*pow(tip,5.)*(.78+.22*cos(offset+TIME*motion));
}
