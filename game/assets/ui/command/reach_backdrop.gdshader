shader_type canvas_item;
render_mode unshaded;
uniform sampler2D vista : source_color, filter_linear_mipmap;
uniform float aspect = 1.7778;
uniform float overlay = 0.0;
uniform float motion = 1.0;

void fragment() {
	vec2 p = UV;
	float zoom = max(aspect / 1.7778, 1.0);
	vec2 image_uv = (p-.5) / vec2(max(1.7778 / aspect, 1.0), zoom) + .5;
	vec3 mist = texture(vista, image_uv).rgb;
	float side = smoothstep(.09,.66,p.x);
	float horizon = smoothstep(.08,.27,p.y)*(1.-smoothstep(.64,.91,p.y));
	float exposure = horizon*(.12+.75*side);
	if (aspect < 1.0) {
		exposure *= smoothstep(.31,.66,p.y);
	}
	float aurora = pow(max(0.,1.-distance(p,vec2(.69,.45))*1.95),2.);
	float pulse = .85+.15*cos(TIME*.85*motion);
	vec3 glass = mix(vec3(.028,.013,.061),mist*vec3(.35,.18,.44),horizon*.58);
	glass += vec3(.33,.07,.51)*aurora*pulse;
	COLOR = vec4(glass,1.-exposure*(1.-overlay));
}
