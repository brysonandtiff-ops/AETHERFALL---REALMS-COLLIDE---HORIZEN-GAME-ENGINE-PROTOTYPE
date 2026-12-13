shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;

uniform float motion = 1.;

// Narrow threads accelerate away from the lip. Offset each island's fall
// in world space so cascades in the same view don't animate in lockstep.
varying float phase;
void vertex() {
	phase = dot(MODEL_MATRIX[3].xz,vec2(.37,.63));
}
float scatter(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031,.103,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float streak(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(scatter(cell),scatter(cell+vec2(1,0)),f.x),
		mix(scatter(cell+vec2(0,1)),scatter(cell+vec2(1)),f.x),f.y);
}
void fragment() {
	float flow = TIME * motion;
	float fall = sqrt(UV.y+.04)-.2;
	float drift = streak(vec2(UV.x*7.+phase,fall*4.-flow*.67));
	float x = UV.x + (drift-.5)*(.025+.12*UV.y);
	float strands = streak(vec2(x*39.+phase,fall*11.-flow*2.7));
	float fine = streak(vec2(x*113.+phase,fall*21.-flow*4.));
	float threads = mix(strands,fine,.36*(1.-smoothstep(.003,.024,fwidth(x))));
	float veil = .42*threads+.58*drift;
	float foam = smoothstep(.59,.91,threads+.17*drift);
	float crest = exp(-UV.y*32.);
	vec3 blue = mix(vec3(.035,.115,.33),vec3(.06,.64,.81),veil);
	ALBEDO = mix(blue,vec3(.74,1.,1.),clamp(foam*.86+crest*.76,0.,1.));
	ALBEDO += vec3(.3,.17,.33)*smoothstep(.15,.77,UV.y);
	// Light gathers on the lip before splitting into strings of spray.
	float curl = streak(vec2(x*64.,fall*23.-flow*3.8));
	float spray = smoothstep(.74,.97,curl+.15*threads)*(1.-smoothstep(.002,.018,fwidth(x)));
	float sheet = exp(-UV.y*9.)*smoothstep(.22,.83,drift);
	ALBEDO += vec3(.64,.91,1.)*(spray*.94+sheet*.43);
	ALBEDO *= mix(vec3(1.,.9,.96),vec3(.53,.67,.91),smoothstep(.24,.83,UV.y));
	float edge = min(x,1.-x);
	float feather = smoothstep(.015,.12+.08*UV.y,edge);
	ALPHA = (.36+.54*veil+.13*foam)*feather*(1.-smoothstep(.29,.98,UV.y+.24*(.5-drift)));
}
