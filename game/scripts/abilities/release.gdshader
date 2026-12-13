shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 pigment : source_color;
uniform float points = 5.;
uniform float speed = 1.;
uniform float progress = 0.;

void fragment() {
	vec2 p = (UV-.5)*2.;
	float r = length(p);
	float a = atan(p.y,p.x+.00001)*points+speed*progress*2.4;
	float target = 0.95-0.58*pow(1.-progress,3.);
	float ray = abs(cos(a*.5));
	float outer = exp(-abs(r-target)*84.) * smoothstep(.13,.28,ray);
	float inner = exp(-abs(r-target*.75)*130.);
	float shard = smoothstep(.88,.99,ray) * smoothstep(.31,.76,r/target) * (1.-smoothstep(.75,.98,r/target));
	float petal = target*(.54+.23*sin(a+progress*2.));
	float lace = exp(-abs(r-petal)*102.) + .36*exp(-abs(r-petal*.87)*72.);
	float mask = min(1.,outer + inner*.56 + shard + .62*lace + .27*exp(-abs(r-target*.79)*9.));
	// Twin tapered filaments just behind the main seal.
	float thread = abs(r-target*(.89+.042*ray));
	float needles = pow(ray,22.)*exp(-abs(r-target*.92)*15.);
	mask = min(1.,mask + .58*exp(-thread*95.) + .43*needles);
	ALBEDO = mix(pigment.rgb,vec3(1.,.96,.86),mask*.62);
	ALPHA = mask * (1.-smoothstep(.25,1.,progress));
}
