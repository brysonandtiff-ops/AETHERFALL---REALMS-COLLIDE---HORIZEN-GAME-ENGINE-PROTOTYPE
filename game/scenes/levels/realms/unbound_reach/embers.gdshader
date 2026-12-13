shader_type spatial;
render_mode blend_add, cull_disabled, unshaded, depth_draw_never, fog_disabled;
varying vec2 point;
varying vec3 tint;
varying float power;

void vertex() {
	float phase = float(INSTANCE_ID)*45.83;
	float t = TIME*(.64+.15*sin(phase)) + phase;
	vec3 p = MODEL_MATRIX[3].xyz;
	p += vec3(.68*sin(t*.5),.72*sin(.79*t),.43*cos(.7*t));
	vec3 eye = (VIEW_MATRIX*vec4(p,1.)).xyz;
	float range = length(eye);
	float fade = smoothstep(1.2,4.6,range)*(1.-smoothstep(19.,42.,range));
	power = fade*(.44+.27*sin(t*1.62)+.25*sin(2.3*t));
	tint = mix(vec3(1.,.47,.09),vec3(.22,.78,1.),step(.64,sin(phase)));
	float extent = length(MODEL_MATRIX[0].xyz)*(.87+power*.38);
	point = VERTEX.xy*2.;
	POSITION = PROJECTION_MATRIX*vec4(eye+vec3(VERTEX.xy*extent,0.),1.);
}

void fragment() {
	float r = length(point);
	float core = 1.-smoothstep(.034,.12+min(.15,fwidth(r)),r);
	float streak = exp(-abs(point.x)*39.-abs(point.y)*4.);
	ALBEDO = mix(tint,vec3(1.,.97,.82),core);
	ALPHA = min(1.,core+.68*exp(-r*5.9)+.51*streak)*power;
}
