shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, fog_disabled, depth_draw_never;
uniform vec4 pigment : source_color;
uniform float phase;
uniform float seed;
uniform bool wake;
varying vec2 track;

void vertex() {
	// Extrude the GLB veil along the cast in camera space. Project the width
	// normal to the line of sight so its profile holds from both cameras.
	float u = UV.x;
	vec3 axis = -MODELVIEW_MATRIX[2].xyz;
	vec3 origin = MODELVIEW_MATRIX[3].xyz;
	vec3 right = cross(axis,origin);
	if (dot(right,right)<.00001) right = MODELVIEW_MATRIX[0].xyz;
	float width = length(MODEL_MATRIX[0].xyz);
	track = vec2(u,UV.y*2.-1.);
	vec3 v = origin + axis*(u-.5)+normalize(right)*width*track.y;
	POSITION = PROJECTION_MATRIX*vec4(v,1.);
}
void fragment() {
	float u = track.x;
	float y = track.y;
	float knot = sin(u*TAU*2.+seed-phase*6.28);
	float separation = sin(u*PI)*(.23+.19*phase);
	float twist = abs(y-knot*separation);
	float head = exp(-abs(u-phase*1.4)*11.);
	float taper = smoothstep(.0,.09,u)*(1.-smoothstep(.87,1.,u));
	float strand = exp(-twist*32.)+.64*exp(-abs(y+knot*separation)*39.);
	float core = exp(-abs(y)*31.);
	float haze = exp(-abs(y)*4.8)*(.57+head);
	float light = core + haze + strand*.48;
	if (wake) light = .56*strand+.23*exp(-twist*6.)+.14*haze;
	ALBEDO = mix(pigment.rgb,vec3(1.,.96,.87),clamp(core+.41*strand+head*.36,0.,.89));
	ALPHA = min(1.,light)*taper*(1.-smoothstep(.18,1.,phase))*smoothstep(.32,.88,length(VERTEX));
}
