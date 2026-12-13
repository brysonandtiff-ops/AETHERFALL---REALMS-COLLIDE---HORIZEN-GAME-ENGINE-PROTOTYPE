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
	// Open the skyline above the copy. Keep a soft pool of shade behind text.
	float skyline = 1.-smoothstep(.10,.34,abs(p.y-.29));
	float shade = 1.-smoothstep(.27,.49,distance(vec2(p.x,p.y*.78),vec2(.16,.37)));
	float exposure = horizon*(.24+.56*side+.20*skyline)*(1.-.54*shade);
	if (aspect < 1.) {
		exposure = horizon*(.13+.62*smoothstep(.37,.65,p.y));
	}
	float pulse = .9+.1*cos(TIME*.71*motion);
	float aurora = pow(max(0.,1.-distance(p,vec2(.68,.43))*1.91),1.75);
	vec3 glass = mix(vec3(.024,.022,.062),mist*vec3(.52,.28,.61),horizon*.74);
	glass += vec3(.24,.036,.31)*aurora*pulse;
	glass += vec3(.01,.025,.083)*pow(side,2.)*horizon;
	float column = p.x+.195*p.y;
	float silk = sin(16.*column+sin(column*14.+.17*TIME*motion)+.14*TIME*motion);
	float folds = .47+.28*silk+.25*sin(37.*column+.21*TIME*motion);
	glass += horizon*side*folds*vec3(.11,.04,.145);
	glass += vec3(.096,.05,.029)*smoothstep(.48,1.,side)*skyline;
	glass *= 1.-.51*overlay;
	COLOR = vec4(glass,1.-exposure*(1.-overlay));
}
