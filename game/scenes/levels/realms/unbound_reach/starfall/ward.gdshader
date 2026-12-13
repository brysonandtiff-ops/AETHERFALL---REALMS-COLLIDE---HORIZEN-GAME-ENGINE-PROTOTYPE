shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

uniform vec4 holder : source_color;
uniform vec4 challenger : source_color;
uniform float progress;
uniform bool contested;
uniform float age;
uniform float change;
uniform bool detail;
varying vec2 point;

void vertex() {
	point = VERTEX.xz;
}

// Distances in fractions of the playable seal. Filter etching at shallow angles.
float etch(float d, float thickness, float aa) {
	return 1.0-smoothstep(thickness,thickness+aa,abs(d));
}

void fragment() {
	float r = length(point);
	float a = atan(point.x,-point.y+.00001);
	float turn = a/TAU+.5;
	float aa = clamp(fwidth(r),.002,.032);
	float petals = cos(a*8.);
	float arch = .79+.084*petals;
	float line = etch(r-.965,.006,aa)+.52*etch(r-.911,.002,aa);
	float ticks = step(.52,cos(a*48.))*etch(r-.936,.017,aa);
	float pulse = .78+.22*cos(age*2.1);
	float bands = exp(-abs(r-.94)*18.)*.32;
	float tracery = etch(r-arch,.003,aa)+etch(r-(1.58-arch),.002,aa);
	float heart = etch(r-.24-.066*petals,.005,aa)+etch(r-.33,.002,aa);
	float ornament = .15*heart+.27*tracery;
	if (detail) {
		float orbit = a*4.+age*.56;
		float spark = pow(.5+.5*cos(orbit*2.),18.);
		ornament += exp(-abs(r-arch)*32.)*spark*.48;
		float facet = abs(fract(turn*16.+.5)-.5)+abs(r-.55)*1.56;
		ornament += etch(facet-.25,.01,aa)*.25*(1.-smoothstep(.009,.026,aa));
	}
	vec3 base = holder.rgb;
	if (contested) {
		float stripe = smoothstep(-.11,.11,sin(a*8.));
		base = mix(vec3(.026,.62,1.),vec3(1.,.06,.16),stripe);
		ticks = etch(r-.923-.026*petals,.006,aa);
	}
	float front = step(.0001,progress)*(1.-smoothstep(progress,progress+.002,turn));
	float fill = front*etch(r-.863,.028,aa);
	float crest = step(.0001,progress)*exp(-abs(progress-turn)*148.)*etch(r-.875,.07,aa);
	float swell = exp(-abs(r-change)*32.)*(1.-smoothstep(.66,1.,change));
	vec3 glow = (1.-.73*fill)*base*(line*.61+ticks*.58+bands+ornament*pulse+swell*.94);
	glow += challenger.rgb*fill*1.25 + vec3(1.,.9,.67)*(crest+.17*line+.19*swell);
	ALBEDO = min(vec3(1.),glow);
	ALPHA = .86;
}
