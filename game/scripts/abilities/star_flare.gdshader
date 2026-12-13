shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled;
uniform vec4 pigment : source_color;
uniform float phase;
uniform int kind;
varying vec2 coords;

void vertex() {
	// Face the camera while keeping the world-space hit position and scale.
	vec3 origin = MODELVIEW_MATRIX[3].xyz;
	vec2 extent = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	coords = VERTEX.xy*2.;
	POSITION = PROJECTION_MATRIX*vec4(origin+vec3(VERTEX.xy*extent,0.),1.);
}

void fragment() {
	vec2 p = coords;
	float d = length(p);
	float star = exp(-abs(p.y+p.x*.12)*79.-abs(p.x)*3.6)
		+ .58*exp(-abs(p.x-p.y*.12)*72.-abs(p.y)*5.4);
	float rim = exp(-abs(d-.18-.49*phase)*57.);
	float energy = exp(-d*5.) + .8*star*(1.-phase);
	if (kind==1) energy += rim*.81;
	if (kind==2) energy = .64*energy + .42*exp(-abs(p.x*p.y)*108.-d*3.);
	vec3 tint = mix(pigment.rgb,vec3(1.,.97,.81),smoothstep(.32,1.,energy));
	ALBEDO = tint;
	ALPHA = min(1.,energy)*(1.-smoothstep(.5,.86,d))*(1.-smoothstep(.04,1.,phase))
		*smoothstep(.55,1.18,length(VERTEX));
}
