shader_type canvas_item;
render_mode unshaded;
uniform sampler2D vista : source_color, filter_linear_mipmap;
uniform float aspect = 1.7778;
uniform float overlay = 0.0;
uniform float motion = 1.0;

void fragment() {
	vec2 p = UV;
	vec2 scale = vec2(max(1.7778/aspect,1.),max(aspect/1.7778,1.));
	vec3 mist = texture(vista,(p-.5)/scale+.5).rgb;
	float side = smoothstep(.04,.82,p.x);
	float horizon = smoothstep(.06,.29,p.y)*(1.-smoothstep(.58,.91,p.y));
	float exposure = horizon*(.054+.82*side);
	if (aspect < 1.) {
		exposure = .69*horizon*smoothstep(.36,.65,p.y);
	}
	float pulse = .9+.1*cos(TIME*.71*motion);
	float aurora = pow(max(0.,1.-distance(p,vec2(.68,.43))*1.91),1.75);
	vec3 glass = mix(vec3(.024,.022,.062),mist*vec3(.52,.28,.61),horizon*.74);
	glass += vec3(.33,.048,.39)*aurora*pulse;
	glass += vec3(.01,.025,.083)*pow(side,2.)*horizon;
	COLOR = vec4(glass,1.-exposure*(1.-overlay));
}
