shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform float presence = 1.0;
uniform vec4 pigment : source_color;
uniform float progress = 0.;
uniform int form = 0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

// Match the embroidered edges to their projected width.
float stroke(float d, float width) {
	float aa = clamp(fwidth(d), .002, .043);
	return 1.-smoothstep(width,width+aa,abs(d));
}

void fragment() {
	vec3 p = normalize(local);
	float y = p.y;
	float a = atan(p.x,-p.z+.00001);
	float t = progress;
	float edge = 0.;
	float mist = 0.;
	float facing = abs(dot(normalize(NORMAL), VIEW));
	if (form == 0) {
		// Pulse. A pitched, travelling iris with an open sight line.
		float ring = y-.52-.14*sin(6.*a+5.*t);
		edge = stroke(ring,.018) + .6*stroke(ring-.095,.008);
		mist = .26*exp(-abs(ring)*11.);
	} else if (form == 1) {
		// Sweep. Two staggered cuts travel along the forward half of the shell.
		float front = smoothstep(-.15,.56,-p.z);
		float lead = smoothstep(-.25,.24,t*3.4-.45-p.x);
		float cross_cut = smoothstep(-.25,.24,t*3.4-.93+p.x);
		float first = y-.53-.39*p.x;
		float second = y-.52+.4*p.x;
		edge = front*(lead*stroke(first,.037)+cross_cut*stroke(second,.025));
		mist = front*.66*(lead*exp(-abs(first+.047)*12.)+cross_cut*exp(-abs(second+.038)*13.));
	} else if (form == 2) {
		// Rush. Stretched vanes at the point of departure.
		float feather = sin(7.*a+y*2.+t*4.);
		edge = stroke(feather,.052)*smoothstep(.05,.28,y)*(1.-smoothstep(.5,1.,y));
		mist = smoothstep(.6,1.,feather)*.33*(1.-y);
	} else if (form == 3) {
		// Ward. A rising rim reveals a lattice of interlocking scales.
		float rim = y-.9*t;
		float lattice = cos(a*10.) + sin(y*26.);
		edge = stroke(rim,.018) + .36*stroke(lattice,.058)*step(rim,0.);
		mist = (.075+.45*pow(1.-min(facing,1.),3.))*(1.-smoothstep(.0,.22,rim));
	} else if (form == 4) {
		// Restore. Lift two strands up from the ground.
		float vine = sin(a+y*5.-t*6.);
		float lift = 1.-smoothstep(.11,.57,abs(y-t));
		edge = lift*(stroke(vine,.075)+.52*stroke(vine-.32,.018));
		mist = lift*.35*exp(-abs(vine)*3.);
	} else {
		// Nova. A crown travels out along the floor with a second shock front.
		float crown = pow(.5+.5*cos(a*12.),3.);
		float shock = y-.19-.36*crown*(1.-t);
		edge = stroke(shock,.029)+.64*stroke(shock-.17,.017);
		mist = .36*exp(-abs(shock)*5.);
	}
	// A second rim follows the live shell, never a screen-space flash.
	float fresnel = pow(1.-clamp(facing,0.,1.),3.);
	float glint = pow(max(0.,cos(9.*a+5.*t-3.*y)),6.);
	mist += (.28+.45*glint)*fresnel*smoothstep(.03,.48,mist+edge);
	if (form==5) {
		float rise = .17+.8*t;
		float crest = exp(-abs(y-rise)*26.);
		mist += .42*crest+.34*glint*exp(-abs(y-rise+.15)*5.);
	}
	float strength = clamp(edge+mist,0.,1.) * (1.-smoothstep(.34,1.,t));
	strength *= smoothstep(.3,.77,length(VERTEX));
	ALBEDO = mix(pigment.rgb,vec3(1.,.94,.79),.32*min(1.,edge));
	ALPHA = (strength * (form == 5 ? .51 : .71)) * presence;
}
