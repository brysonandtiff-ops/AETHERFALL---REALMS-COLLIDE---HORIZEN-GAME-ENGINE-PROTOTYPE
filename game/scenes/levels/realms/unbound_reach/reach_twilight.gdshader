shader_type sky;

// Long bands of cloud follow the horizon around the fixed moon and valley.
float cloud_hash(vec2 point) {
	vec2 tile = fract(point * vec2(0.1031, 0.11369));
	tile += dot(tile, tile.yx + 19.19);
	return fract(tile.x * tile.y);
}

float cloud_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 remainder = fract(point);
	vec2 weight = remainder * remainder * (3.0 - 2.0 * remainder);
	float near = mix(cloud_hash(cell), cloud_hash(cell + vec2(1, 0)), weight.x);
	float far = mix(cloud_hash(cell + vec2(0, 1)), cloud_hash(cell + vec2(1, 1)), weight.x);
	return mix(near, far, weight.y);
}

void sky() {
	vec3 direction = EYEDIR;
	float altitude = direction.y;
	vec3 moon_direction = normalize(vec3(-0.24, 0.30, -1.0));
	float moon_angle = length(direction - moon_direction);
	float horizon = exp(-abs(altitude) * 4.1);
	float north = pow(max(0.0, -direction.z), 2.0);
	vec3 air = mix(vec3(0.025, 0.036, 0.121), vec3(0.29, 0.115, 0.236), horizon * (0.52 + north * 0.48));
	air += vec3(0.105, 0.037, 0.118) * exp(-moon_angle * 4.3);
	float moon = 1.0 - smoothstep(0.068, 0.072, moon_angle);
	float halo_edge = (moon_angle - 0.087) * 47.0;
	float halo = exp(-halo_edge * halo_edge);
	float crater = cloud_noise(direction.xz * 175.0 + altitude * 43.0);
	air += vec3(0.48, 0.20, 0.34) * halo * 0.36;
	air = mix(air, mix(vec3(0.73, 0.51, 0.65), vec3(1.0, 0.82, 0.77), crater), moon);

	vec2 plume = direction.xz * 7.5 + vec2(altitude * 23.0, altitude * 11.0);
	float bands = 0.66 * cloud_noise(plume) + 0.34 * cloud_noise(plume * 2.4 + 7.0);
	float undercast = smoothstep(-0.008, 0.16, -altitude);
	float cloud = smoothstep(0.45, 0.67, bands) * exp(-abs(altitude - 0.14) * 5.2);
	air = mix(air, vec3(0.105, 0.091, 0.211) + bands * vec3(0.14, 0.07, 0.15), cloud * 0.78);
	air = mix(air, mix(vec3(0.096, 0.092, 0.191), vec3(0.29, 0.219, 0.35), bands), undercast);
	COLOR = air;
}
