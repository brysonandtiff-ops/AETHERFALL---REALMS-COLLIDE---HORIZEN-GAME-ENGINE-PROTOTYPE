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
	vec3 d = EYEDIR;
	float h = d.y;
	float moon = length(d - normalize(vec3(-0.42, 0.30, -1.0)));
	float horizon = exp(-abs(h - 0.03) * 4.4);
	vec3 air = mix(vec3(0.026, 0.071, 0.21), vec3(0.49, 0.214, 0.584), horizon);
	air += vec3(0.72, 0.41, 0.14) * exp(-abs(h - 0.05) * 13.0);
	air += vec3(0.81, 0.32, 0.31) * exp(-moon * 4.5);
	vec2 stars = vec2(atan(d.x, d.z), asin(clamp(h, -1.0, 1.0))) * 98.0;
	float light = smoothstep(0.958, 1.0, cloud_hash(floor(stars)));
	air += vec3(0.88, 0.84, 1.0) * light * (1.0 - smoothstep(0.03, 0.16, length(fract(stars) - 0.5)));
	if (moon < 0.18) {
		vec2 coord = d.xy * 24.0;
		float dust = cloud_noise(coord) * 0.7 + cloud_noise(coord * 3.5) * 0.3;
		vec3 lunar = mix(vec3(0.93, 0.48, 0.73), vec3(1.35, 1.16, 1.08), dust);
		lunar += 0.4 * smoothstep(0.085, 0.107, moon);
		air = mix(lunar, air, smoothstep(0.106, 0.108, moon));
		air += vec3(0.38, 0.16, 0.3) * (1.0 - smoothstep(0.0, 0.002, abs(moon - 0.126)));
	}
	// Clouds wrap round the sphere without a panorama seam.
	vec2 plume = d.xz * 6.0 / (abs(h) + 0.46) + vec2(h * 9.0, h * 23.0);
	float vapor = cloud_noise(plume) * 0.53 + cloud_noise(plume * 2.12) * 0.28
			+ cloud_noise(plume * 4.4) * 0.13 + cloud_noise(plume * 9.0) * 0.06;
	float cloud = smoothstep(0.44, 0.68, vapor) * exp(-abs(h - 0.16) * 2.4);
	vec3 shade = mix(vec3(0.36, 0.29, 0.56), vec3(0.087, 0.065, 0.27), smoothstep(0.45, 0.69, vapor));
	shade += vec3(0.85, 0.42, 0.16) * horizon * (1.0 - smoothstep(0.52, 0.63, vapor));
	air = mix(air, shade, cloud * (0.29 + 0.71 * smoothstep(0.095, 0.18, moon)));
	// Pearl edges on high clouds, with a cool curtain on the far side of the sky.
	float silver = exp(-abs(vapor-.525)*30.) * exp(-abs(h-.15)*5.);
	air += vec3(.34,.17,.093)*silver;
	float polar = h - .41 - .14*sin(d.x*4.6+2.1*d.z) - .061*vapor;
	float veil = exp(-abs(polar)*10.) * smoothstep(.0,.35,h) * smoothstep(.17,.55,moon);
	air += mix(vec3(.12,.57,.7),vec3(.54,.13,.61),vapor) * veil * (.21+.34*cloud_noise(d.xz*65.));
	float low_cloud = cloud_noise(d.xz * 13.5 + 4.1 * vapor);
	vec3 mist = mix(vec3(0.055, 0.063, 0.20), vec3(0.38, 0.31, 0.60), low_cloud * 0.42 + 0.58 * vapor);
	COLOR = mix(air, mist, smoothstep(0.0, 0.20, -h));
}
