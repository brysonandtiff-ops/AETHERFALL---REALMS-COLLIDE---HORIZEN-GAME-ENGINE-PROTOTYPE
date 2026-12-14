shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never;

uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;
uniform bool contact = false;
uniform float motion = 1.;

void vertex() {
	POSITION = vec4(VERTEX.xy*2.5,1.,1.);
}

float distance_z(vec2 uv, vec2 projection) {
	float raw = textureLod(depth, uv, 0.).r;
	return 1. / max(.0001, dot(projection,vec2(raw,1.)));
}

// Opposite taps cancel an even slope. Reject samples on unrelated silhouettes.
float cavity(vec2 uv, vec2 step_uv, vec2 proj, float eye_z, float reach) {
	vec2 gap = (eye_z-vec2(distance_z(uv+step_uv,proj),distance_z(uv-step_uv,proj))) / reach;
	float nearby = 1.-smoothstep(1.25,3.5,max(abs(gap.x),abs(gap.y)));
	return nearby*smoothstep(.06,.91,gap.x+gap.y);
}

float billow(vec2 p) {
	float body = textureLod(weather,p,0.).r;
	float curl = textureLod(weather,p*3.7+vec2(.27,.14),.6).r;
	return body*.76+curl*.24;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 color = textureLod(scene,uv,0.).rgb;
	float raw = textureLod(depth,uv,0.).r;
	vec4 view = INV_PROJECTION_MATRIX * vec4(uv*2.-1.,mix(CLIP_SPACE_FAR,1.,raw),1.);
	vec3 ray = mat3(INV_VIEW_MATRIX)*normalize(view.xyz);
	float eye_z = -view.z/view.w;
	float travel = min(410.,length(view.xyz)/view.w);
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	vec3 light = normalize(vec3(-.42,.30,-1.));
	float facing = max(0.,dot(light,ray));

	if (contact && eye_z < 26. && eye_z > .33) {
		vec2 proj = vec2(INV_PROJECTION_MATRIX[2].w*(1.-CLIP_SPACE_FAR),
			INV_PROJECTION_MATRIX[3].w+CLIP_SPACE_FAR*INV_PROJECTION_MATRIX[2].w);
		float scale = clamp(.095*PROJECTION_MATRIX[1].y/eye_z,.003,.024);
		vec2 size = scale*vec2(VIEWPORT_SIZE.y/VIEWPORT_SIZE.x,1.);
		float reach = scale*2.*eye_z/PROJECTION_MATRIX[1].y;
		float concave = cavity(uv,size*vec2(1,0),proj,eye_z,reach)
			+ cavity(uv,size*vec2(0,1),proj,eye_z,reach)
			+ cavity(uv,size*vec2(.43,.43),proj,eye_z,reach*.61)
			+ cavity(uv,size*vec2(-.43,.43),proj,eye_z,reach*.61);
		color *= 1.-vec3(.105,.096,.073)*concave*(1.-smoothstep(13.,26.,eye_z));
	}

	// Reconstruct the valley in metres. Clouds are anchored to the world,
	// clipped against the scene depth and composited from bottom to top.
	float floor_y = eye.y+ray.y*travel;
	if (ray.y < -.009 && floor_y < -4.) {
		vec2 wind = vec2(1.,-.42)*TIME*.0017*motion;
		vec3 fog = vec3(.28,.26,.46);
		float opacity = 0.;
		for (int i=0; i<7; i++) {
			float h = float(i)/6.;
			float y = mix(-32.,-4.,h);
			float along = (y-eye.y)/ray.y;
			vec2 p = (eye.xz+ray.xz*along)/246.+wind;
			float n = billow(p);
			float density = smoothstep(h*.57+.02,h*.57+.29,n);
			density *= smoothstep(-3.5,2.,y-floor_y);
			float bank = billow(p+vec2(.012,.024));
			float silver = clamp(.42+1.38*(n-bank)+.31*facing,0.,1.);
			vec3 shade = mix(vec3(.112,.113,.266),vec3(.49,.50,.77),h);
			vec3 lit = mix(vec3(.61,.6,.92),vec3(1.,.69,.57),facing*facing);
			vec3 cloud = mix(shade,lit,silver*(.18+.74*h));
			fog = mix(fog,cloud,density);
			opacity = mix(opacity,1.,density);
		}
		color = mix(color,fog,opacity*.94*(1.-smoothstep(160.,390.,travel)*.27));
	}
	// A warm strip of light breaks through the cooler air behind the islands.
	float rim = exp(-abs(ray.y-.046)*5.) * facing*facing;
	float haze = smoothstep(16.,175.,travel)*(.12+.48*rim);
	vec3 tint = mix(vec3(.415,.389,.63),vec3(1.,.62,.45),rim);
	color = mix(color,tint,haze*(1.-smoothstep(290.,350.,travel)));
	// Integrate sky visibility toward the projected moon. Keep the light in
	// distant air, behind nearby characters, even as the camera turns away.
	vec3 source = mat3(VIEW_MATRIX)*light;
	float open_air = smoothstep(5.,48.,travel);
	if (source.z < -.25 && facing > .56 && open_air > 0.) {
		vec4 clip = PROJECTION_MATRIX*vec4(source,0.);
		vec2 moon_uv = clip.xy/clip.w*.5+.5;
		vec2 radial = moon_uv-uv;
		float radius = length(radial*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.));
		float vault = smoothstep(.56,.98,facing)*(1.-smoothstep(.48,1.15,radius));
		float visibility = 0.;
		int steps = contact ? 12 : 6;
		float seed = fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		for (int i=0; i<12; i++) {
			if (i>=steps) break;
			float t = (float(i)+seed)/float(steps);
			vec2 loc = uv + radial*t*.93;
			vec2 side = min(loc,1.-loc);
			float in_frame = smoothstep(0.,.07,min(side.x,side.y));
			float field = textureLod(depth,loc,0.).r;
			visibility += (1.-smoothstep(.00001,.00027,field))*in_frame*(1.-t*.65);
		}
		visibility /= float(steps);
		vec2 shaft = normalize(radial+vec2(.00001));
		float silk = textureLod(weather,shaft*.41+vec2(TIME*motion*.0019,.24),.7).r;
		float scatter = (.042+.41*silk)*visibility*visibility;
		scatter += .071*exp(-radius*4.)*visibility;
		color += (1.-color)*vec3(1.,.64,.39)*scatter*vault*open_air*(1.-.59*smoothstep(.42,.82,color.r));
	}
	ALBEDO = color;
}
