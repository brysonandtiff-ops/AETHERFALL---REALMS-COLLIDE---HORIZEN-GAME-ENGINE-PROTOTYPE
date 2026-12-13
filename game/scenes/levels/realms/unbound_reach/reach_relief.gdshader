shader_type spatial;
render_mode cull_disabled;
uniform sampler2D hammer : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D profile : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool luminous = false;
varying vec3 local;

void vertex() {
	local = VERTEX;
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
	EMISSION = tone * (luminous ? .73+edge*.78 : .031+gilt*.10);
	if (luminous) {
		ROUGHNESS = .14;
		METALLIC = .21;
	}
}
