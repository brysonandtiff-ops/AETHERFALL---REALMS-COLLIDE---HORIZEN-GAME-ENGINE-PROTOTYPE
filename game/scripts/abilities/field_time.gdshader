shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, fog_disabled;
uniform vec4 pigment : source_color;
uniform float remaining = 1.;
uniform float pulse = 0.;
uniform bool dome = false;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float a = atan(local.x, -local.z+.00001);
	float clock = fract(a/TAU+1.);
	float seconds = 1.-smoothstep(remaining-.005,remaining+.005,clock);
	float scallop = .5+.5*cos(8.*a);
	float light;
	if (dome) {
		// Eclipse Dominion. The scalloped edge follows the actual hemisphere.
		float y = local.y;
		float rim = .11+.085*sqrt(scallop)+.045*sin(16.*a);
		float scan = abs(y-pulse*.92);
		float crown = exp(-abs(y-rim)*75.);
		light = .048+.20*exp(-y*5.)+.58*crown+.30*exp(-scan*46.);
		light += seconds*exp(-abs(y-.067)*180.);
	} else {
		// Show the remaining lifetime on the perimeter and the next tick on
		// the inner ring. The existing physical radius stays legible throughout.
		float radius = length(local.xz);
		float tick = .72+.14*pulse;
		float lace = .73+.11*scallop;
		float line = exp(-abs(radius-.899)*126.);
		float arc = exp(-abs(radius-lace)*104.);
		float swell = exp(-abs(radius-tick)*25.)*pulse;
		float border = 1.-smoothstep(.006,.013+min(.014,fwidth(radius)),abs(radius-.98));
		light = border*.86+line*(.21+.79*seconds)+arc*.33+swell*.41+.12*smoothstep(.51,.95,radius);
	}
	ALBEDO = mix(pigment.rgb,vec3(.86,.98,1.),.65*smoothstep(.3,1.,light));
	ALPHA = clamp(light,0.,1.);
}
