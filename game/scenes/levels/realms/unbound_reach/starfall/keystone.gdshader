shader_type spatial;
render_mode unshaded;
uniform vec4 hue : source_color;
uniform float age;
uniform float takeover;
varying vec3 point;

void vertex() {
	point = VERTEX;
}

void fragment() {
	vec3 p = point*2.;
	float a = atan(p.z,p.x+.00001);
	float rim = pow(1.-clamp(abs(dot(normalize(NORMAL),VIEW)),0.,1.),2.);
	float facets = .5+.5*cos(8.*a);
	float light = .5+.5*dot(normalize(NORMAL),normalize(vec3(.57,.81,.62)));
	float core = exp(-abs(p.y-.05)*3.)*(.48+.32*facets);
	float trace = abs(abs(p.y-.04)-(.19+.22*facets));
	float gilding = 1.-smoothstep(.012,.022+min(.058,fwidth(trace)),trace);
	float gleam = pow(.5+.5*cos(4.*a+age*1.52+p.y*3.),8.);
	vec3 glass = mix(vec3(.032,.025,.104),hue.rgb,.26+.49*light+.23*core);
	glass *= .44+.56*light;
	glass += hue.rgb*(rim+.22*gleam+.34*core+takeover*.48);
	glass += vec3(1.,.79,.45)*(.81*gilding+.25*gleam*rim);
	ALBEDO = glass;
}
