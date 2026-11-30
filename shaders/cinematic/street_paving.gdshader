shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 stone : source_color = vec4(0.24, 0.26, 0.25, 1.0);
uniform vec4 seam : source_color = vec4(0.11, 0.13, 0.13, 1.0);
uniform vec4 moss : source_color = vec4(0.16, 0.20, 0.14, 1.0);
uniform sampler2D mirror_frame : source_color, filter_nearest, repeat_disable;
uniform float puddle_reflect = 0.0;
uniform float wetness = 1.0;
uniform vec2 slab_size = vec2(1.04, 0.58);
uniform float laid_finish = 0.0;

varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash(vec2 cell) {
	vec3 p = fract(cell.xyx * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec2 p) {
	vec2 c = floor(p);
	vec2 t = fract(p);
	t = t * t * (3.0 - 2.0 * t);
	return mix(mix(hash(c), hash(c + vec2(1, 0)), t.x), mix(hash(c + vec2(0, 1)), hash(c + 1.0), t.x), t.y);
}

void fragment() {
	// Unified pixel density (~22 px/m) so stone paving harmonizes with 12.15 px/m pixel-art buildings.
	vec2 p = floor(world_xz * 22.0) / 22.0;
	float row = floor(p.y / slab_size.y);
	vec2 slab = vec2(p.x / slab_size.x + hash(vec2(row, 4.0)) * 0.91, p.y / slab_size.y);
	slab.x += (noise(p * vec2(2.7, 11.0)) - 0.5) * mix(0.13, 0.031, laid_finish);
	slab.y += (noise(p * vec2(8.0, 2.2) + 18.0) - 0.5) * mix(0.085, 0.017, laid_finish);
	vec2 cell = floor(slab);
	vec2 uv = fract(slab);
	vec2 border = min(uv, 1.0 - uv);
	float corner = max(0.0, 0.11 - min(border.x, border.y)) * 0.29;
	float joint = min(border.x * slab_size.x, border.y * slab_size.y) - corner * (1.0 - laid_finish);
	float block = smoothstep(0.012, mix(0.036, 0.020, laid_finish), joint);
	float variation = 0.78 + hash(cell + 12.0) * 0.28;
	float structure = noise(p * vec2(11.0, 17.0)) * 0.12 + noise(p * 4.5) * 0.14;
	float grain = floor((structure + variation) * 14.0) / 14.0;
	vec3 color = mix(seam.rgb, stone.rgb * grain, block);
	float overgrowth = smoothstep(0.56, 0.78, noise(p * 2.25));
	color = mix(color, moss.rgb, overgrowth * (0.20 + (1.0 - block) * 0.48) * (1.0 - laid_finish));
	float light_edge = (1.0 - smoothstep(0.032, 0.075, uv.y)) * block;
	color *= 1.0 + light_edge * 0.14;

	// Wall-base Contact AO Shadow (z < -0.85) & Quay-edge Wet Stone Band (z > 3.1) fuse buildings and bank to the ground!
	float wall_ao = mix(0.48, 1.0, smoothstep(-2.1, -0.75, world_xz.y));
	float quay_wet = smoothstep(2.95, 4.05, world_xz.y) * (1.0 - laid_finish * 0.45);
	color *= wall_ao * mix(1.0, 0.74, quay_wet);

	// Rain-slicked wet patches and crisp mirror puddles across the bluestone street.
	float patch = noise(p * vec2(1.25, 3.2) + 31.1);
	float damp = smoothstep(0.42, 0.72, patch) * (0.58 + 0.42 * smoothstep(0.4, 3.8, p.y));
	float puddle_raw = noise(p * vec2(0.85, 2.35) + 25.2) * 0.72 + noise(p * vec2(2.1, 4.8) + 7.4) * 0.28;
	float puddle = smoothstep(0.52, 0.66, puddle_raw) * smoothstep(-1.4, -0.2, p.y);
	puddle *= wetness;
	float wet = max(max(damp * wetness, puddle), quay_wet * 0.65);

	ALBEDO = color * mix(1.0, 0.46, wet);
	ROUGHNESS = mix(0.86, 0.035, wet);
	SPECULAR = mix(0.22, 0.95, wet);

	// Procedural tangent-space normal map for bluestone slab bevels & stone grain (mirror-flat inside puddles).
	float bevel_l = 1.0 - smoothstep(0.018, 0.105, uv.x);
	float bevel_r = 1.0 - smoothstep(0.018, 0.105, 1.0 - uv.x);
	float bevel_u = 1.0 - smoothstep(0.022, 0.125, uv.y);
	float bevel_d = 1.0 - smoothstep(0.022, 0.125, 1.0 - uv.y);
	float eps = 1.0 / 22.0;
	float gr_x = noise((p + vec2(eps, 0.0)) * vec2(11.0, 17.0)) - noise((p - vec2(eps, 0.0)) * vec2(11.0, 17.0));
	float gr_y = noise((p + vec2(0.0, eps)) * vec2(11.0, 17.0)) - noise((p - vec2(0.0, eps)) * vec2(11.0, 17.0));
	vec3 stone_n = normalize(vec3(
		(bevel_r - bevel_l) * 0.52 * block - gr_x * 0.9,
		(bevel_d - bevel_u) * 0.56 * block - gr_y * 0.9,
		1.0
	));
	vec3 final_n = normalize(mix(stone_n, vec3(0.0, 0.0, 1.0), clamp(puddle * 0.95, 0.0, 1.0)));
	NORMAL_MAP = final_n * 0.5 + vec3(0.5);
	NORMAL_MAP_DEPTH = mix(0.82, 0.28, laid_finish);

	// Pixel-quantized wet puddle reflections reusing the existing ReflectionViewport.
	if (puddle_reflect > 0.01 && puddle > 0.04) {
		float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
		float fresnel = mix(0.32, 0.94, pow(1.0 - ndotv, 2.8));
		vec2 refl_uv = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y + 0.036);
		refl_uv.x += (noise(p * 14.0) - 0.5) * 0.004;
		refl_uv.y += (noise(p * 11.0 + 9.2) - 0.5) * 0.008;
		refl_uv = clamp(floor(refl_uv * vec2(320.0, 160.0)) / vec2(320.0, 160.0), vec2(0.002), vec2(0.998));
		vec3 refl = texture(mirror_frame, refl_uv).rgb;
		float refl_luma = dot(refl, vec3(0.299, 0.587, 0.114));
		float refl_boost = smoothstep(0.05, 0.42, refl_luma);
		EMISSION = refl * puddle * fresnel * puddle_reflect * (0.40 + 0.62 * refl_boost);
	}
}
