shader_type canvas_item;
render_mode unshaded;

uniform sampler2D vista : source_color, filter_linear_mipmap;
uniform float aspect = 1.7778;

void fragment() {
	vec2 point = UV;
	vec2 centered = point - vec2(0.5);
	float zoom = max(aspect / 1.7778, 1.0);
	vec2 image_uv = centered / vec2(max(1.7778 / aspect, 1.0), zoom) + vec2(0.5);
	vec3 original = texture(vista, image_uv).rgb;
	vec3 grade = original * vec3(0.50, 0.30, 0.75) + vec3(0.025, 0.008, 0.055);
	float vignette = clamp(1.2 - length(centered * vec2(1.1, 1.9)), 0.0, 0.9);
	float shade = 0.30 + 0.70 * smoothstep(0.33, 0.75, point.x);
	float horizon = sin(3.14159 * smoothstep(0.06, 0.90, point.y));
	vec3 ember = vec3(0.20, 0.04, 0.34) * exp(-13.0 * distance(point, vec2(0.67, 0.41)));
	COLOR = vec4(mix(vec3(0.025, 0.012, 0.045), grade, vignette * shade * horizon) + ember, 1.0);
}
