shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, cull_back;
uniform vec4 pigment : source_color;
uniform float phase;
varying float tip;
void vertex() {
	tip = clamp(VERTEX.y*4.4+.5,0.,1.);
}
void fragment() {
	ALBEDO = mix(pigment.rgb,vec3(1.,.97,.83),tip*(1.-phase*.6));
	ALPHA = (.32+.68*tip)*(1.-smoothstep(.48,1.,phase))*smoothstep(.46,1.,length(VERTEX));
}
