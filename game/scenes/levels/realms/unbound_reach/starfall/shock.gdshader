shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform vec4 pigment : source_color;
uniform float phase;
uniform float seed;
uniform bool charged;
uniform float presence = 1.0;
varying vec2 point;
void vertex() {
	point = VERTEX.xz;
}
void fragment() {
	float t = phase;
	float r = length(point);
	float a = atan(point.x,point.y+.00001);
	float petals = 5.+seed;
	float curve = cos(petals*a+2.4*t);
	float outer = .15+.81*(1.-pow(1.-t,3.));
	float gap = outer-r;
	float aa = clamp(fwidth(gap),.002,.024);
	float leading = 1.-smoothstep(.004,.009+aa,abs(gap));
	float inner = exp(-abs(gap-.086-.033*curve)*118.);
	float foam = exp(-abs(gap)*23.)*.34;
	float lace = exp(-abs(r-outer*(.61+.15*curve))*88.);
	float spokes = pow(.5+.5*cos(a*petals*2.-t*2.),12.)*smoothstep(.08,.34,r)
		*(1.-smoothstep(outer-.14,outer,r));
	float strength = leading + .66*inner + foam + .48*lace;
	if (charged) strength += .62*spokes + exp(-abs(r-.41*outer)*81.)*.68;
	ALBEDO = mix(pigment.rgb,vec3(1.,.95,.72),leading*.42+.07*inner);
	ALPHA = min(strength,.93)*(1.-smoothstep(.49,1.,t))*(charged ? .72 : .66)*presence;
}
