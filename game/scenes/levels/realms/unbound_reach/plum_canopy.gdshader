shader_type spatial;

uniform float wind = 1.;
varying vec3 world;
varying float exposure;
varying float blush;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float phase = dot(world.xz,vec2(.5,.32));
	float sway = sin(phase+TIME*1.45)*.74 + sin(phase*2.6+TIME*2.33)*.26;
	VERTEX.x += sway*wind*smoothstep(-.47,.46,VERTEX.y)*.048;
	float sun = (MODEL_NORMAL_MATRIX*NORMAL).y;
	exposure = smoothstep(-.46,.52,VERTEX.y+sun*.12);
	blush = sin(dot(origin.xz,vec2(.92,1.37)))*.5+.5;
}

void fragment() {
	// Small dappled patches melt into the mass of the crown at a distance.
	vec2 uv = world.xz+vec2(.87,.46)*world.y;
	float detail = 1.-smoothstep(.04,.17,max(length(dFdx(uv)),length(dFdy(uv))));
	float bloom = sin(uv.x*9.+sin(uv.y*7.))*cos(uv.y*13.+sin(uv.x*6.));
	float petals = smoothstep(.23,.86,bloom)*detail;
	vec3 dark = vec3(.155,.038,.114);
	vec3 light = mix(vec3(.72,.16,.30),vec3(.98,.51,.41),blush);
	ALBEDO = mix(dark,light,clamp(exposure*.86+petals*.31,0.,1.));
	ROUGHNESS = .76;
	SPECULAR = .23;
	BACKLIGHT = light * (.09+.28*exposure);
}
