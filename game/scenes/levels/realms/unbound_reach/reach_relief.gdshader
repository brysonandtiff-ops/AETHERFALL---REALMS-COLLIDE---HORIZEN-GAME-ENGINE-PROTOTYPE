shader_type spatial;
render_mode cull_disabled;
uniform sampler2D hammer : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D profile : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool luminous = false;
varying vec3 local;
varying float distance_to_eye;

void vertex() {
	local = VERTEX;
	distance_to_eye = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.)).xyz);
}
void fragment() {
	vec3 tone = COLOR.rgb;
	float gilt = smoothstep(.01, .24, tone.r-tone.b);
	vec2 uv = (local.xy + local.z*vec2(.52,-.83)) * (.46+gilt*.43);
	vec3 polish = texture(patina,uv).rgb;
	vec3 hammered = texture(hammer,uv).rgb;
	float edge = pow(1.0-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);
	ALBEDO = tone * (.73 + .5*hammered);
	METALLIC = mix(.18,.73,gilt);
	ROUGHNESS = clamp(polish.g*.76+.21-.23*gilt,.22,.78);
	NORMAL_MAP = texture(profile,uv).rgb;
	NORMAL_MAP_DEPTH = .4;
	AO = polish.r;
	// Cooler lead and aged brass stay legible between the illuminated panes.
	float near_detail = 1. - smoothstep(14., 58., distance_to_eye);
	EMISSION = tone * (.021 + gilt * .055);
	if (luminous) {
		// Fade hot, thin filaments into the haze instead of outlining every
		// distant spiral in white. Broader stained glass keeps its colour.
		float warm = smoothstep(.08, .48, tone.r - tone.b);
		float fire = mix(.62, .31, warm) + edge * .23;
		ALBEDO *= mix(.91, .68, warm);
		EMISSION = tone * fire * (.32 + .68 * near_detail);
		ROUGHNESS = .26 + warm*.09;
		METALLIC = .27 + warm*.22;
	}
}
