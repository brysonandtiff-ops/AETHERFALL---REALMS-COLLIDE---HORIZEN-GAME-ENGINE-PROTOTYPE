shader_type canvas_item;
render_mode unshaded;
uniform float opacity = .83;
uniform float shade = .15;
void fragment() {
	vec3 vista = texture(TEXTURE,UV).rgb;
	float veil = smoothstep(.03,.93,UV.x);
	float haze = .78+.22*smoothstep(0.,.46,UV.y);
	COLOR = vec4(vista * vec3(.94,.89,1.) * haze, opacity*mix(shade,1.,veil));
}
