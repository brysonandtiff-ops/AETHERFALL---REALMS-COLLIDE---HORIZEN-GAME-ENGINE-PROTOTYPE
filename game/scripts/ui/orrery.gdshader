shader_type canvas_item;
render_mode unshaded;

// Local, aspect-correct space behind the selected hero. All scroll and
// rotation come from the menu, including a true still frame for reduced motion.
uniform vec2 center;
uniform float radius;
uniform float phase;
uniform bool filigree;
uniform bool bloom;
varying vec2 local;

void vertex() {
	local = (VERTEX-center)/max(radius,1.);
}

float star(vec2 p) {
	return exp(-length(p)*34.) + .53*exp(-abs(p.x)*128.-abs(p.y)*12.)
		+ .72*exp(-abs(p.y)*193.-abs(p.x)*7.);
}

void fragment() {
	float r = length(local);
	float a = atan(local.y,local.x+.00001);
	float aa = clamp(fwidth(r),.001,.024);
	float arc = cos(8.*a-phase*2.);
	float bloom_radius = abs(r-.895);
	float mist = exp(-bloom_radius*5.);
	float clouds = sin(a*4.-r*8.+phase*4.)+.53*sin(a*11.+r*13.-phase*5.);
	float arch = abs(r-.86-.106*arc);
	float inscription = exp(-arch*37.);
	float inner = abs(r-.76+.089*arc);
	float stars = 0.;
	float rim = (1.-smoothstep(.001,.001+aa,arch))*.6;
	if (filigree) {
		float wave = cos(18.*a+phase*3.+.64*sin(7.*a+phase*4.));
		float thread = abs(r-.925-.047*wave-.029*arc);
		float lace = exp(-thread*126.)*.57+.37*exp(-inner*137.);
		float tick = pow(.5+.5*cos(96.*a+phase*12.),6.);
		rim += lace + tick*.41*(1.-smoothstep(.001,.027,abs(r-.986)));
		vec2 sun = vec2(cos(phase-2.46),sin(phase-2.46))*.94;
		stars = star(local-sun)+star(local+sun)*.84;
		stars += .72*star(local-vec2(sun.y,-sun.x)*.86);
	}
	vec3 tint = mix(vec3(.41,.06,.78),vec3(.07,.61,.95),smoothstep(-.86,.96,-local.y+.26*clouds));
	float rays = pow(max(0.,.5+.5*cos(a*36.+phase*3.)),12.);
	float soft = mist*(.32+.11*clouds+.14*rays)+.34*inscription;
	vec3 aura = tint*soft + vec3(.38,.055,.72)*exp(-r*r*1.47);
	vec3 metal = mix(vec3(1.,.58,.24),vec3(.99,.9,.66),.5+.5*arc);
	float flare = bloom ? min(1.,stars) : 0.;
	vec3 color = aura + metal*rim + vec3(1.,.83,.66)*flare;
	float opacity = clamp(soft+rim+flare+.52*(1.-smoothstep(.39,1.,r)),0.,1.);
	COLOR = vec4(color,opacity*COLOR.a);
}
