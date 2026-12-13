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
	vec3 air = mix(vec3(0.016, 0.044, 0.158), vec3(0.365, 0.21, 0.57), horizon);
	air += vec3(0.82, 0.47, 0.195) * exp(-abs(h - 0.05) * 13.0);
	air += vec3(0.81, 0.32, 0.31) * exp(-moon * 4.5);
	vec2 stars = vec2(atan(d.x, d.z), asin(clamp(h, -1.0, 1.0))) * 98.0;
	float light = smoothstep(0.958, 1.0, cloud_hash(floor(stars)));
	air += vec3(0.88, 0.84, 1.0) * light * (1.0 - smoothstep(0.03, 0.16, length(fract(stars) - 0.5)));
	if (moon < 0.18) {
		vec2 coord = d.xy * 24.0;
		float dust = cloud_noise(coord) * .52 + cloud_noise(coord * 3.5) * .26
			+ cloud_noise(coord * 7.2) * .14 + cloud_noise(coord * 16.3) * .08;
		float maria = smoothstep(.32,.71,dust);
		vec3 lunar = mix(vec3(.51,.22,.46), vec3(1.19,.86,.79), maria);
		float limb = smoothstep(.084, .106, moon);
		lunar += vec3(.78,.55,.36) * limb * limb;
		lunar += vec3(.24,.115,.09) * smoothstep(.0, .086, dot(d - normalize(vec3(-.42,.30,-1.)),vec3(.8,.6,0.)));
		air = mix(lunar, air, smoothstep(0.106, 0.108, moon));
		air += vec3(0.38, 0.16, 0.3) * (1.0 - smoothstep(0.0, 0.002, abs(moon - 0.126)));
	}
	// Clouds wrap round the sphere without a panorama seam.
	// Domain-warped cloud shelves. Gradual density changes break up the
	// regular horizontal bands when the player looks across the valley.
	vec2 plume = d.xz * 4.25 / (abs(h)+.55) + h*mix(vec2(5.,8.),vec2(3.,.85),smoothstep(-.2,.58,d.z));
	vec2 warp = vec2(cloud_noise(plume*.83),cloud_noise(plume*.97+7.3));
	plume += warp*.92;
	float vapor = cloud_noise(plume)*.50 + cloud_noise(plume*2.19)*.27
		+ cloud_noise(plume*4.7)*.14 + cloud_noise(plume*9.3)*.064 + cloud_noise(plume*21.)*.026;
	float cloud = smoothstep(.375,.68,vapor)*exp(-abs(h-.23)*1.45);
	vec3 shade = mix(vec3(.50,.32,.57), vec3(.065,.073,.234),smoothstep(.43,.71,vapor));
	shade += vec3(.92,.49,.255)*horizon*(1.-smoothstep(.48,.67,vapor));
	float clear = smoothstep(.098,.19,moon);
	air = mix(air,shade,cloud*(.12+.86*clear));
	float silver = exp(-abs(vapor-.49)*19.)*(.14+.93*exp(-moon*2.8));
	air += vec3(.44,.205,.12)*silver*clear;
	float polar = h - .48 - .15*sin(d.x*5.8+2.5*d.z) - .084*warp.y;
	float veil = exp(-abs(polar)*12.)*smoothstep(.1,.45,h)*smoothstep(.17,.55,moon);
	float filament = cloud_noise(d.xz*75.+warp)*.4 + cloud_noise(d.xz*19.)*.6;
	air += mix(vec3(.045,.63,.74),vec3(.57,.12,.69),vapor)*veil*(.32+filament)*.79;
	float low_cloud = cloud_noise(d.xz * 13.5 + 4.1 * vapor);
	vec3 mist = mix(vec3(0.055, 0.063, 0.20), vec3(0.38, 0.31, 0.60), low_cloud * 0.42 + 0.58 * vapor);
	// Sky and far valley share a continuous horizon, including below the
	// islands when the depth-based cloud deck is disabled.
	float limb_light = exp(-abs(h-.012)*14.);
	air = mix(air,vec3(1.04,.535,.325),limb_light*.28);
	mist += vec3(.13,.158,.28) * (.43+low_cloud);
	mist += vec3(.47,.25,.18)*exp(-abs(h)*4.);
	COLOR = mix(air, mist, smoothstep(.0,.17,-h));
}
