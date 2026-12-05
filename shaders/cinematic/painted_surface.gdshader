shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D painting : source_color, filter_nearest, repeat_disable;
uniform sampler2D relief_map : hint_normal, filter_nearest, repeat_disable;
uniform vec4 uv_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 painted_door = vec4(-1.0);
uniform vec4 lit_window = vec4(-1.0);
uniform vec4 amber : source_color = vec4(1.0, 0.65, 0.28, 1.0);
uniform vec4 rim_color : source_color = vec4(0.24, 0.38, 0.48, 1.0);
uniform float lamp_core = 0.0;
uniform float warm_emissive_strength = 1.35;
uniform float normal_strength = 0.38;
uniform float auto_bump = 0.0;
uniform float flip_normal_x = 0.0;
uniform float pom_depth = 0.0;
uniform float rim_strength = 0.0;
uniform float carving_strength = 0.0;
uniform float sway_amount = 0.0;
uniform float sway_root = 1.0;
uniform float visual_time = 0.0;
uniform float gray = 0.0;
uniform float roughness = 0.85;
uniform vec4 depth_haze_color : source_color = vec4(0.16, 0.24, 0.34, 1.0);
uniform float depth_haze_amount = 0.0;

varying float tree_phase;

void vertex() {
	tree_phase = MODEL_MATRIX[3].x * 0.45 + MODEL_MATRIX[3].z * 0.27;
	if (sway_amount > 0.001) {
		float h = clamp((sway_root - UV.y) / max(sway_root, 0.01), 0.0, 1.0);
		float w = h * h;
		float wave = sin(visual_time * 1.25 + tree_phase + UV.y * 3.8) * 0.7
			+ sin(visual_time * 2.15 - tree_phase + UV.x * 4.5) * 0.3;
		VERTEX.x += wave * sway_amount * w;
	}
}

float inside_rect(vec2 at, vec4 rect) {
	vec2 a = step(rect.xy, at) * step(at, rect.zw);
	return a.x * a.y;
}

float luma_of(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

float height_at(vec2 at) {
	vec4 s = texture(painting, at);
	if (s.a < 0.45) {
		return 0.0;
	}
	float h = clamp(luma_of(s.rgb) * 1.35, 0.12, 1.0);
	// Painted doorways and lit windows sit physically recessed behind timber frames.
	float in_door = inside_rect(at, painted_door);
	float in_win = inside_rect(at, lit_window);
	h = mix(h, 0.04, in_door * 0.92);
	h = mix(h, 0.28, in_win * 0.65);
	return h;
}

void fragment() {
	vec2 tex_size = vec2(textureSize(painting, 0));
	vec2 texel = 1.0 / tex_size;
	vec2 uv_min = uv_rect.xy;
	vec2 uv_max = uv_rect.xy + uv_rect.zw;
	vec2 base_uv = vec2(mix(UV.x, 1.0 - UV.x, flip_normal_x), UV.y);
	vec2 at = uv_min + base_uv * uv_rect.zw;

	// Pixel-snapped Parallax Occlusion Mapping (POM) gives recessed doorways, window grilles,
	// and timber/stone courses true view-dependent depth during camera movement.
	if (pom_depth > 0.001 && gray < 0.5) {
		vec3 view_ts = normalize(vec3(
			dot(VIEW, TANGENT),
			dot(VIEW, BINORMAL),
			max(abs(dot(VIEW, NORMAL)), 0.25)
		));
		vec2 max_shift = (view_ts.xy / view_ts.z) * pom_depth * uv_rect.zw;
		const int STEPS = 6;
		float layer_step = 1.0 / float(STEPS);
		vec2 delta_uv = max_shift * layer_step;
		vec2 cur_uv = at;
		float cur_layer = 1.0;
		float cur_h = height_at(cur_uv);
		for (int i = 0; i < STEPS; i++) {
			if (cur_layer <= cur_h) {
				break;
			}
			cur_uv = clamp(cur_uv - delta_uv, uv_min + texel * 0.5, uv_max - texel * 0.5);
			cur_layer -= layer_step;
			cur_h = height_at(cur_uv);
		}
		// Keep final POM sample locked to the crisp Codixel pixel grid (never blurry!).
		at = clamp((floor(cur_uv * tex_size) + vec2(0.5)) / tex_size, uv_min, uv_max);
	}

	vec4 art = texture(painting, at);
	ALPHA = art.a;
	ALPHA_SCISSOR_THRESHOLD = 0.47;

	vec3 base_col = art.rgb * tint.rgb;

	if (rim_strength > 0.001) {
		float nb_a = texture(painting, clamp(at + vec2(texel.x * 1.5, -texel.y * 1.5), vec2(0.0), vec2(1.0))).a;
		float edge = clamp(art.a - nb_a, 0.0, 1.0);
		float fresnel = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.4);
		base_col = mix(base_col, rim_color.rgb, clamp(edge * rim_strength + fresnel * rim_strength * 0.55, 0.0, 0.65));
	}

	// Subtle Ground Contact AO anchors buildings and props cleanly onto the street surface.
	float contact_ao = mix(0.68, 1.0, smoothstep(0.0, 0.10, 1.0 - UV.y));
	base_col *= mix(1.0, contact_ao, 1.0 - gray);

	// Z-depth atmospheric aerial perspective (separates L2 hero street from L3/L4/L5 background layers).
	if (depth_haze_amount > 0.001 && gray < 0.5) {
		base_col = mix(base_col, depth_haze_color.rgb, clamp(depth_haze_amount, 0.0, 0.72));
	}

	ALBEDO = mix(base_col, vec3(0.337), gray);

	float upward_catch = 0.0;
	float edge_bevel = 0.0;
	if (normal_strength > 0.001) {
		vec3 nm = texture(relief_map, at).rgb;
		if (auto_bump > 0.001) {
			float tl = luma_of(texture(painting, clamp(at + vec2(-texel.x, -texel.y), vec2(0.0), vec2(1.0))).rgb);
			float tc = luma_of(texture(painting, clamp(at + vec2(0.0, -texel.y), vec2(0.0), vec2(1.0))).rgb);
			float tr = luma_of(texture(painting, clamp(at + vec2(texel.x, -texel.y), vec2(0.0), vec2(1.0))).rgb);
			float ml = luma_of(texture(painting, clamp(at + vec2(-texel.x, 0.0), vec2(0.0), vec2(1.0))).rgb);
			float mr = luma_of(texture(painting, clamp(at + vec2(texel.x, 0.0), vec2(0.0), vec2(1.0))).rgb);
			float bl = luma_of(texture(painting, clamp(at + vec2(-texel.x, texel.y), vec2(0.0), vec2(1.0))).rgb);
			float bc = luma_of(texture(painting, clamp(at + vec2(0.0, texel.y), vec2(0.0), vec2(1.0))).rgb);
			float br = luma_of(texture(painting, clamp(at + vec2(texel.x, texel.y), vec2(0.0), vec2(1.0))).rgb);
			float gx = -tl + tr - 2.0 * ml + 2.0 * mr - bl + br;
			float gy = -tl - 2.0 * tc - tr + bl + 2.0 * bc + br;
			// Godot QuadMesh UV.y goes downward -> upward slope needs +gy (G < 0.5)
			vec3 micro = vec3(-gx, gy, 0.0) * auto_bump * 0.36;
			vec3 base_n = nm * 2.0 - vec3(1.0);
			nm = normalize(base_n + micro) * 0.5 + vec3(0.5);
		}
		if (flip_normal_x > 0.5) {
			nm.r = 1.0 - nm.r;
		}
		NORMAL_MAP = nm;
		NORMAL_MAP_DEPTH = normal_strength * (1.0 - gray);
		upward_catch = smoothstep(0.48, 0.20, nm.g) * (1.0 - gray);
		edge_bevel = clamp(length(nm.rg * 2.0 - vec2(1.0)) * 1.4, 0.0, 1.0) * (1.0 - gray);
	} else if (auto_bump > 0.001) {
		float tl = luma_of(texture(painting, clamp(at + vec2(-texel.x, -texel.y), vec2(0.0), vec2(1.0))).rgb);
		float tc = luma_of(texture(painting, clamp(at + vec2(0.0, -texel.y), vec2(0.0), vec2(1.0))).rgb);
		float tr = luma_of(texture(painting, clamp(at + vec2(texel.x, -texel.y), vec2(0.0), vec2(1.0))).rgb);
		float ml = luma_of(texture(painting, clamp(at + vec2(-texel.x, 0.0), vec2(0.0), vec2(1.0))).rgb);
		float mr = luma_of(texture(painting, clamp(at + vec2(texel.x, 0.0), vec2(0.0), vec2(1.0))).rgb);
		float bl = luma_of(texture(painting, clamp(at + vec2(-texel.x, texel.y), vec2(0.0), vec2(1.0))).rgb);
		float bc = luma_of(texture(painting, clamp(at + vec2(0.0, texel.y), vec2(0.0), vec2(1.0))).rgb);
		float br = luma_of(texture(painting, clamp(at + vec2(texel.x, texel.y), vec2(0.0), vec2(1.0))).rgb);
		float gx = -tl + tr - 2.0 * ml + 2.0 * mr - bl + br;
		float gy = -tl - 2.0 * tc - tr + bl + 2.0 * bc + br;
		vec3 n = normalize(vec3(-gx * 1.35, gy * 1.35, 1.0));
		if (flip_normal_x > 0.5) {
			n.x = -n.x;
		}
		vec3 nm = n * 0.5 + vec3(0.5);
		NORMAL_MAP = nm;
		NORMAL_MAP_DEPTH = auto_bump * (1.0 - gray);
		upward_catch = smoothstep(0.48, 0.22, nm.g) * (1.0 - gray);
		edge_bevel = clamp(length(n.xy) * 1.3, 0.0, 1.0) * (1.0 - gray);
	}

	// Material-aware roughness: cool slate/stone/metal/tiles catch sharper specular than warm plaster/wood
	float cool_mat = smoothstep(-0.04, 0.08, art.b - art.r);
	float gloss_catch = max(upward_catch, edge_bevel * 0.65);
	ROUGHNESS = clamp(roughness - gloss_catch * 0.30 - cool_mat * 0.12, 0.28, 0.94);
	SPECULAR = mix(0.30, 0.72, max(gloss_catch, cool_mat * 0.5));
	float art_luma = luma_of(art.rgb);
	float paper = smoothstep(0.065, 0.26, art_luma);
	// Auto-detect painted warm glowing windows/lanterns so they cross HDR > 1.0 for physical Soft Bloom.
	float warmth = smoothstep(0.46, 0.72, art.r) * smoothstep(1.28, 1.78, art.r / max(art.b, 0.08)) * smoothstep(0.28, 0.52, art_luma);
	float explicit_emit = 1.85 * inside_rect(at, lit_window) + lamp_core * 2.25;
	EMISSION = (amber.rgb * explicit_emit * paper + art.rgb * amber.rgb * warmth * warm_emissive_strength) * (1.0 - gray);

	if (carving_strength > 0.001 && gray < 0.5) {
		float lc = luma_of(art.rgb);
		float l_r = luma_of(texture(painting, clamp(at + vec2(texel.x, 0.0), vec2(0.0), vec2(1.0))).rgb);
		float l_d = luma_of(texture(painting, clamp(at + vec2(0.0, texel.y), vec2(0.0), vec2(1.0))).rgb);
		float seam = smoothstep(0.08, 0.26, abs(lc - l_r) + abs(lc - l_d)) * smoothstep(0.45, 0.12, lc);
		EMISSION += amber.rgb * seam * carving_strength * 0.18;
	}

	vec2 doorway = (at - painted_door.xy) / max(painted_door.zw - painted_door.xy, vec2(0.001));
	vec2 pixel = floor(doorway * vec2(85.0, 170.0)) / vec2(85.0, 170.0);
	float edge = smoothstep(0.53, 1.0, pixel.x) * (1.0 - smoothstep(0.3, 0.86, abs(pixel.y - 0.64)));
	float sill = smoothstep(0.81, 0.995, pixel.y) * smoothstep(0.15, 0.63, pixel.x);
	float dark_pigment = 1.0 - smoothstep(0.020, 0.105, max(art.r, max(art.g, art.b)));
	EMISSION += amber.rgb * (0.065 * edge + 0.032 * sill) * dark_pigment
		* inside_rect(at, painted_door) * (1.0 - gray);
}
