shader_type spatial;

uniform vec4 stone : source_color = vec4(0.55, 0.54, 0.48, 1.0);
uniform int surface_kind = 0; // Masonry, cliff, planted ground, alloy, training armor, marble, obsidian, bridge.
// XZ pairs of the hero and sentry. A negative sentinel keeps other courts unchanged.
uniform vec4 actors = vec4(-120.);
uniform bool crossing = false;
uniform bool foot_shadows = false;
uniform vec4 feet[6]; // local world position and visibility
uniform float drift = 0.;
uniform sampler2D footings : repeat_disable, filter_linear;
uniform sampler2D detail_color : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_orm : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world_position;
varying vec3 world_normal;
varying vec3 local_position;
varying vec3 local_normal;

float hash_cell(vec2 cell) {
    vec3 seed = fract(vec3(cell.xyx) * 0.1031);
    seed += dot(seed, seed.yzx + 33.33);
    return fract((seed.x + seed.y) * seed.z);
}

float surface_noise(vec2 point) {
    vec2 tile = floor(point);
    vec2 offset = fract(point);
    vec2 weight = offset * offset * (3.0 - 2.0 * offset);
    float near_edge = mix(hash_cell(tile), hash_cell(tile + vec2(1.0, 0.0)), weight.x);
    float far_edge = mix(hash_cell(tile + vec2(0.0, 1.0)), hash_cell(tile + vec2(1.0)), weight.x);
    return mix(near_edge, far_edge, weight.y);
}

vec2 project_face(vec3 position, vec3 normal) {
    vec3 axis = abs(normal);
    if (axis.y >= max(axis.x, axis.z)) {
        return position.xz;
    }
    return axis.x > axis.z ? position.zy : position.xy;
}

void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    // Break up only the remote ridgeline. No landing or player-facing hull moves.
    if (surface_kind == 1 && length(MODEL_MATRIX[0].xyz) > 30.) {
        float height = surface_noise(world_position.xz*.084) - .5;
        height += .37 * (surface_noise(world_position.xz*.27) - .5);
        VERTEX.y += height * .16;
        world_position = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    }
    world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
    local_position = VERTEX * vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
    local_normal = NORMAL;
}

void fragment() {
    bool armor = surface_kind == 4;
    vec2 uv = armor ? project_face(local_position, local_normal) : project_face(world_position, world_normal);
    float pixel_span = max(length(dFdx(uv)), length(dFdy(uv)));
    float grain_scale = armor ? 280.0 : 17.0;
    float fine_detail = 1.0 - smoothstep(0.32, 0.72, pixel_span * grain_scale);
    float grain = 0.0;
    if (fine_detail > 0.) {
        grain = (surface_noise(uv * grain_scale) - 0.5) * fine_detail;
    }
    float metal_inlay = 0.;
    float pooling = 0.;
    float wear = surface_noise(uv * (armor ? 23.0 : 1.5));
    vec3 color = stone.rgb;
    ROUGHNESS = 0.9;
    SPECULAR = 0.12;

    if (surface_kind == 0) {
        vec2 course = uv / vec2(2.65, 1.46);
        course.x += 0.5 * mod(floor(course.y), 2.0);
        vec2 tile = fract(course);
        vec2 edge = min(tile, 1.0 - tile);
        float joint_distance = min(edge.x * 1.2, edge.y);
        float feather = min(pixel_span, 0.08);
        float face = smoothstep(0.012, 0.027 + feather, joint_distance);
        float shoulder = face * (1.0 - smoothstep(0.035, 0.065 + feather, joint_distance));
        float block_tone = mix(0.84, 1.09, hash_cell(floor(course)));
        float pitting = smoothstep(0.3, 0.57, wear) * 0.13;
        float vein = sin(uv.x * 1.38 + uv.y * 7.8 + 3.1 * wear);
        float shale = smoothstep(0.89, 0.99, vein) * fine_detail * (0.025 + 0.08 * wear);
        color *= mix(0.55, block_tone - pitting + grain * 0.28 - shale, face);
        color += stone.rgb * shoulder * (0.11 - tile.y * 0.08);
        ROUGHNESS = 0.78 + wear * 0.15;
        if (world_normal.y > .76) {
            // A compass rose in the stonework of each of the four high courts.
            vec2 center = vec2(36.,32.);
            vec2 offset = abs(world_position.xz)-center;
            float radius = length(offset);
            if (radius < 5.6) {
                float petal = cos(8.*atan(offset.y,offset.x+.0001));
                float fillet = abs(radius-3.76-.56*petal);
                float scribe = min(abs(radius-4.61),min(abs(radius-2.94),fillet));
                float aa = min(.11,pixel_span*.53);
                metal_inlay = (1.-smoothstep(.016,.037+aa,scribe))*(1.-smoothstep(.03,.18,pixel_span));
                color *= mix(vec3(.53,.55,.73),vec3(.85,.92,1.),smoothstep(.0,.53,fillet));
                color = mix(color,vec3(.96,.59,.25),metal_inlay*(.74+.24*wear));
                pooling = smoothstep(.46,.7,wear+.1*grain)*face;
            }
        }
    } else if (surface_kind == 1) {
        float fault = surface_noise(world_position.xz * 0.23);
        float bed = (world_position.y + fault * 2.6 + wear * 0.23) * 0.53;
        float strata = smoothstep(0.20, 0.55, fract(bed));
        float weathering = surface_noise(uv * vec2(0.26, 0.82));
        color *= 0.48 + strata * 0.10 + weathering * 0.51 + grain * 0.19;
        color = mix(color, color * vec3(1.24, 1.04, 0.80), smoothstep(0.52, 0.82, fault) * 0.52);
    } else if (surface_kind == 2) {
        float cover = smoothstep(0.19, 0.78, surface_noise(uv * 0.50) + wear * 0.20);
        vec3 clay = color * vec3(0.63, 0.61, 0.46);
        vec3 moss = color * vec3(0.80, 0.91, 0.69);
        float flecks = smoothstep(0.08, 0.39, grain) * (0.46 + 0.54 * wear);
        color = mix(clay, moss, cover) * (0.80 + wear * 0.24 + grain * 0.25);
        color += vec3(0.095, 0.079, 0.042) * flecks;
        vec2 path = abs(local_position.xz);
        float centerline = min(path.x, path.y);
        vec2 tile = uv / vec2(1.36, 0.82);
        tile.x += 0.5 * mod(floor(tile.y), 2.0);
        vec2 edge = abs(fract(tile + 0.5) - 0.5);
        float joint = min(edge.x, edge.y);
        float broken = hash_cell(floor(tile));
        float paving = 1.0 - smoothstep(1.25, 2.3, centerline + 0.86 * broken + 0.23 * wear);
        paving *= smoothstep(0.012, 0.055 + 0.076 * wear, joint);
        vec3 block = mix(vec3(0.23, 0.25, 0.32), vec3(0.43, 0.44, 0.54), broken);
        color = mix(color, block * (0.87 + wear * 0.12 + grain * 0.13), paving);
        // Wet flagstones catch the sky. Lichen settles between the pavers,
        // away from the centre of the footpath.
        float rain = surface_noise(uv*.72+wear*.21);
        float shore = smoothstep(.36,.8,rain+.24*grain);
        float lichen = (1.-paving)*cover*shore;
        color = mix(color,vec3(.33,.39,.16),lichen*.48);
        color += grain*vec3(.18,.13,.07)*(1.-paving);
        pooling = smoothstep(.55,.66,rain+.15*wear) * (.38+.62*paving);
        ROUGHNESS = .97;
    } else if (surface_kind == 7) {
        // Bookmatched blue marble with a scalloped, brass-edged runner. Work in
        // span metres so the pattern follows the grade as well as the heading.
        float x = abs(local_position.x);
        float z = local_position.z;
        float edge = 1.28 + .085*cos(z*2.86);
        float border = min(abs(x-edge),abs(x-edge-.093));
        float line = 1.-smoothstep(.013,.024+pixel_span*.41,border);
        float arch = abs(fract((z+.51*cos(x*1.46))*.455+.5)-.5);
        float seam = 1.-smoothstep(.003,.012+.19*pixel_span,arch);
        float vein = smoothstep(.89,1.,sin(z*3.1+wear*4.3+cos(x*4.7)));
        vec3 marble = mix(vec3(.09,.115,.23),vec3(.34,.38,.56),wear);
        color = mix(marble,vec3(.047,.032,.109),smoothstep(edge,edge+.11,x));
        color *= 1.+.36*vein-.43*seam;
        metal_inlay = line * (1.-smoothstep(.05,.24,pixel_span));
        color = mix(color,vec3(.87,.52,.18),metal_inlay);
        ROUGHNESS = .27+.22*wear;
        SPECULAR = .36;
    } else if (surface_kind >= 5) {
        // Concentric courses with alternating radial joints around the local deck origin.
        vec2 point = local_position.xz;
        float radius = length(point);
        float ring = floor(radius / 1.65);
        float arc = atan(point.y, point.x + 0.00001) / 6.2831853;
        float blocks = max(1.0, ring * 4.0);
        vec2 cell = vec2(arc * blocks + 0.5 * mod(ring, 2.0), radius / 1.65);
        vec2 distance_to_edge = abs(fract(cell + 0.5) - 0.5);
        float seam = min(ring < 1.0 ? 1.0 : distance_to_edge.x, distance_to_edge.y);
        float aa = clamp(pixel_span * 0.4, 0.001, 0.065);
        float grout = 1.0 - smoothstep(0.003, 0.012 + aa, seam);
        float edge = 1.0 - smoothstep(0.017, 0.027 + aa, seam);
        float marble = surface_noise(uv * 0.48 + 0.42 * wear);
        // Fine gilding follows each radial joint, including the curved lip.
        float scroll = sin(arc*6.2831853*24. + .34*sin(arc*6.2831853*48.));
        float engraving = abs(radius-(surface_kind==5 ? 6.62 : 7.91) - scroll*.16);
        float gilt = 1. - smoothstep(.006,.019+aa,engraving);
        float lip = 1. - smoothstep(.002,.009+aa,abs(fract(radius/1.65)-.972));
        float vein = 1.0 - smoothstep(0.005, 0.055, abs(marble - 0.42));
        float variation = hash_cell(floor(cell));
        color *= 0.81 + 0.14 * variation + grain * 0.08 + marble * 0.17;
        color *= 1.0 - vein * 0.13;
        if (surface_kind == 6) {
            color += vec3(0.18, 0.087, 0.29) * (vein * 0.42 + marble * 0.30);
            color += vec3(0.14, 0.06, 0.22) * exp(-abs(radius - 6.8) * 1.05);
        }
        color = mix(color + (edge - grout) * 0.048, color * 0.39, grout);
        // Match the width of the thin brass work to its projected footprint.
        metal_inlay = (gilt*.86 + lip*.38) * (1.-smoothstep(.034,.17,pixel_span));
        color += vec3(.82,.44,.115)*metal_inlay;
        ROUGHNESS = 0.60 + 0.19 * wear;
        SPECULAR = 0.14;
    } else {
        vec2 size = armor ? vec2(0.16, 0.105) : vec2(2.40, 1.24);
        vec2 panel = uv / size;
        vec2 tile = fract(panel);
        vec2 edge = min(tile, 1.0 - tile);
        float gap = min(edge.x, edge.y);
        float feather = min(pixel_span / min(size.x, size.y), 0.1);
        float face = smoothstep(0.012, 0.032 + feather, gap);
        float rim = face * (1.0 - smoothstep(0.042, 0.085 + feather, gap));
        float bracket = 1.0 - smoothstep(0.025, 0.04 + feather, length(edge - vec2(0.118)));
        float brushed = surface_noise(uv * (armor ? vec2(44.0, 260.0) : vec2(2.0, 34.0)));
        color *= mix(0.36, 0.87 + wear * 0.20 + brushed * fine_detail * 0.14 + grain * 0.12, face);
        color += stone.rgb * (rim * 0.24 + bracket * 0.36);
        ROUGHNESS = 0.48 + wear * 0.20;
        SPECULAR = 0.3;
    }
    vec2 surface_uv = uv * (armor ? 2.7 : (surface_kind == 1 ? 0.124 : 0.247));
    vec3 relief = texture(detail_normal, surface_uv).rgb * 2.0 - 1.0;
    vec3 finish = texture(detail_orm, surface_uv).rgb;
    vec3 pigment = texture(detail_color, surface_uv).rgb;
    // Derive the tangent frame from the same projection as the grout, including sloped spans.
    vec3 dp1 = dFdx(VERTEX);
    vec3 dp2 = dFdy(VERTEX);
    vec3 p = cross(dp2, NORMAL);
    vec3 q = cross(NORMAL, dp1);
    vec3 t = p * dFdx(surface_uv.x) + q * dFdy(surface_uv.x);
    vec3 b = p * dFdx(surface_uv.y) + q * dFdy(surface_uv.y);
    float strength = inversesqrt(max(1e-12, max(dot(t,t),dot(b,b))));
    NORMAL = normalize(NORMAL + strength * (relief.x*t + relief.y*b) * 0.72);
    float amount = armor ? 0.23 : (surface_kind == 7 ? .26 : (surface_kind >= 5 ? 0.52 : 0.42));
    ALBEDO = mix(color, pigment * (0.34 + 1.35*color), amount);
    METALLIC = finish.b * (armor ? 0.42 : 0.76);
    SPECULAR = mix(SPECULAR, 0.51, 0.64);
    ROUGHNESS = mix(ROUGHNESS,finish.g,0.85);
    AO = finish.r;
    if (surface_kind == 0 || surface_kind == 2) {
        float damp = pooling*smoothstep(.73,.95,world_normal.y);
        ROUGHNESS = mix(ROUGHNESS,.21,damp);
        ALBEDO *= 1.-.26*damp;
        SPECULAR = mix(SPECULAR,.61,damp);
        METALLIC = mix(METALLIC,.81,metal_inlay);
        ROUGHNESS = mix(ROUGHNESS,.29,metal_inlay);
        EMISSION = vec3(.21,.115,.04)*metal_inlay;
    }
    if (surface_kind == 5) {
        // Keep the training figures readable when the key reflects off marble.
        ALBEDO *= vec3(.68,.68,.72);
        ROUGHNESS = max(.49,ROUGHNESS);
        SPECULAR *= .60;
    }
    if (surface_kind >= 5) {
        float polish = smoothstep(.26,.8,wear) * smoothstep(.78,.98,world_normal.y);
        ROUGHNESS = mix(ROUGHNESS, .29, polish * .57);
        METALLIC = mix(METALLIC, .89, metal_inlay);
        ROUGHNESS = mix(ROUGHNESS, .23, metal_inlay);
        EMISSION = vec3(.27,.128,.034) * metal_inlay;
    }
    if (surface_kind == 1) {
        // Cold damp faces, lighter on the shelves facing the sky.
        vec3 up = vec3(.35,.47,.55);
        float slope = smoothstep(.33,.86,world_normal.y);
        float wet = surface_noise(uv*vec2(1.6,.065)+wear*.28);
        ALBEDO *= mix(vec3(.62,.75,.86),vec3(1.),wet);
        ALBEDO = mix(ALBEDO,up,slope*max(wet-.33,0.)*.42);
        // Fractured strata under wind-worn ridges. Suppress the smallest
        // channels as they recede and reserve pale mineral caps for high peaks.
        float rock = surface_noise(uv * .23 + wear*.14);
        float fold = abs(fract(world_position.y*.19+rock*1.54+.15*wet)-.5);
        float fissure = (1.-smoothstep(.0,.06+min(.16,pixel_span),fold)) * (1.-smoothstep(.6,1.6,pixel_span));
        ALBEDO *= (.63+.59*rock)*(1.-.39*fissure);
        float cap = smoothstep(8.,27.,world_position.y+rock*9.-4.);
        cap *= smoothstep(.23,.81,world_normal.y+rock*.43-.24);
        ALBEDO = mix(ALBEDO,vec3(.52,.58,.82),.83*cap);
        ROUGHNESS = mix(.42,.85,max(wet,slope));
    }
    bool pavement = surface_kind == 0 || surface_kind == 2 || surface_kind >= 5;
    if (pavement && world_normal.y > .6) {
        // A desaturated water line collects in low seams. Exposed inlay
        // catches a tighter amber edge. Reuse the sampled wear and ORM.
        float oxide = smoothstep(.54,.84,wear + .13*grain) * (1.-metal_inlay);
        ALBEDO *= mix(vec3(1.),vec3(.73,.90,.87),oxide*.65);
        float burnish = metal_inlay * (.84 + .15*grain);
        ROUGHNESS = mix(ROUGHNESS,.19,burnish);
        EMISSION += vec3(.16,.065,.012)*burnish;
        AO *= 1.-.14*oxide*(1.-finish.r);
        // Pearl streaks on polished stone follow the reflected sky direction.
        // Pooling breaks up the reflection and brings back the dry stone grain.
        vec3 mirror = mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
        vec2 pos = world_position.xz;
        float water = smoothstep(.49,.73,surface_noise(pos*.48+wear*.19)+.19*wear);
        water *= smoothstep(.74,.98,world_normal.y)*(1.-metal_inlay);
        float fresnel = pow(clamp(1.-dot(NORMAL,VIEW),0.,1.),3.);
        float moon = max(0.,dot(mirror,normalize(vec3(-.42,.30,-1.))));
        float sheen = pow(moon,55.)*.24 + pow(moon,360.)*.58;
        ROUGHNESS = mix(ROUGHNESS,.155,water*.74);
        ALBEDO *= 1.-.2*water;
        EMISSION += (water+.13)*(vec3(1.,.67,.47)*sheen+vec3(.08,.126,.22)*fresnel);
        // Soft travelling cloud shadow. Fixed in world space in still mode.
        float light = surface_noise(pos*.091+vec2(.009,.014)*TIME*drift);
        ALBEDO *= mix(vec3(.71,.78,.92),vec3(1.09,1.06,1.),smoothstep(.25,.73,light));
        if (crossing && foot_shadows) {
            float shade = 0.;
            for (int i=0; i<6; i++) {
                vec3 delta = world_position - feet[i].xyz;
                float d = dot(delta.xz,delta.xz);
                float foot = .47*(1.-smoothstep(.02,.25,d)) + .42*(1.-smoothstep(.02,1.38,d));
                shade = max(shade,feet[i].w*foot*(1.-smoothstep(.1,1.3,abs(delta.y))));
            }
            ALBEDO *= 1.-vec3(.85,.86,.65)*shade;
            SPECULAR *= 1.-shade;
            EMISSION *= 1.-shade;
        }
    }
    if (world_normal.y > .6 && pavement && (crossing || surface_kind != 7)) {
        vec2 mask_uv = (world_position.xz+vec2(50.,125.))/vec2(100.,200.);
        if (crossing) mask_uv = world_position.xz/80.+.5;
        vec2 sample_rg = texture(footings,mask_uv).rg;
        float contact = sample_rg.r*(1.-smoothstep(.16,.62,abs(world_position.y-(sample_rg.g*48.-8.))));
        if (surface_kind == 5 && actors.x > -100.) {
            vec2 trial_feet = (world_position.xz - actors.xy) * vec2(1., 1.48);
            vec2 base = (world_position.xz - actors.zw) * vec2(1., 1.12);
            float r2 = min(dot(trial_feet,trial_feet),dot(base,base));
            // A tight contact core and a much softer ambient skirt.
            float shadow = .48*(1.-smoothstep(.0,.27,r2)) + .46*(1.-smoothstep(.0,1.7,r2));
            contact = max(contact,shadow);
        }
        ALBEDO *= mix(vec3(1.),vec3(.22,.21,.38),contact);
        AO *= 1.-contact*.68;
        SPECULAR *= 1.-contact*.91;
        ROUGHNESS = min(1.,ROUGHNESS+contact*.36);
    }
}
