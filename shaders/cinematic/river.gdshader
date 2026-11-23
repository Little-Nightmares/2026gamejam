shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D mirror_frame : filter_nearest, repeat_disable;
uniform float visual_time = 0.0;
uniform float sky_sheen = 1.0;
uniform float memory_echo = 0.0;
uniform float quay_edge = 4.12;
uniform vec4 deep : source_color = vec4(0.055, 0.115, 0.155, 1.0);
uniform vec4 far_deep : source_color = vec4(0.025, 0.052, 0.082, 1.0);

varying vec3 position_world;
void vertex() {
	position_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	vec3 v = fract(p.xyx * 0.1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}

void fragment() {
	// Align water pixels to the 186x69 Codixel street scale (~12.2 pixels per meter).
	vec2 cell_id = floor(position_world.xz * vec2(12.5, 11.0));
	vec2 p = cell_id / vec2(12.5, 11.0);
	float z_from_edge = max(position_world.z - quay_edge, 0.0);
	float row_idx = floor(z_from_edge * 11.0);
	float depth_t = clamp(z_from_edge / 6.5, 0.0, 1.0);

	// 2D organic wave field: alternating calm mirror patches and lively ripple patches.
	float calm_mask = smoothstep(0.24, 0.80, noise(cell_id * vec2(0.04, 0.09) + vec2(visual_time * 0.14, -visual_time * 0.08)));
	float n1 = noise(cell_id * vec2(0.085, 0.24) + vec2(-visual_time * 0.65, visual_time * 0.52)) - 0.5;
	float n2 = noise(cell_id * vec2(0.21, 0.48) + vec2(visual_time * 0.92, -visual_time * 0.72)) - 0.5;
	float wave_shift = round((n1 * 2.5 + n2 * 1.3) * mix(0.6, 2.6, depth_t) * mix(0.45, 1.3, calm_mask));

	// Snap mirror UV onto a crisp pixel grid matching the 960x480 Codixel viewport (3px virtual pixel).
	vec2 screen_grid = vec2(320.0, 160.0);
	vec2 snapped_screen = (floor(SCREEN_UV * screen_grid) + vec2(0.5)) / screen_grid;
	vec2 at = vec2(snapped_screen.x, 1.0 - snapped_screen.y);
	at.x = clamp(at.x + (wave_shift / screen_grid.x), 0.002, 0.998);
	at.y = clamp(at.y + (round(n2 * 1.2) / screen_grid.y), 0.002, 0.998);

	vec3 reflected = texture(mirror_frame, at).rgb;
	vec3 ref_l = texture(mirror_frame, vec2(clamp(at.x - 2.0 / screen_grid.x, 0.002, 0.998), at.y)).rgb;
	vec3 ref_r = texture(mirror_frame, vec2(clamp(at.x + 2.0 / screen_grid.x, 0.002, 0.998), at.y)).rgb;
	vec3 bright_src = max(reflected, max(ref_l, ref_r) * 0.92);

	// Base water tint with subtle horizontal pixel current bands.
	float current_band = noise(cell_id * vec2(0.035, 0.34) + vec2(-visual_time * 0.18, 0.0));
	vec3 water_base = mix(deep.rgb, far_deep.rgb, smoothstep(0.12, 0.95, depth_t));
	water_base *= mix(0.88, 1.12, step(0.56, current_band));

	float edge_fade = smoothstep(0.001, 0.035, min(at.x, 1.0 - at.x));
	float ref_strength = mix(0.76, 0.34, depth_t) * edge_fade * sky_sheen;
	vec3 water = mix(water_base, reflected * 0.92, ref_strength);

	// Crisp horizontal pixel specular dashes (warm lantern & window glints with soft_add anti-clipping).
	float dash_len = mix(2.0, 5.0, hash(vec2(row_idx, 11.3)));
	float dash_id = floor(cell_id.x / dash_len);
	float glint_n = noise(vec2(dash_id * 0.72 + visual_time * 0.85, row_idx * 0.92 - visual_time * 0.62));
	float crest_n = noise(vec2(cell_id.x * 0.16 - visual_time * 0.70, row_idx * 0.60 + visual_time * 0.44));

	float luma = dot(bright_src, vec3(0.299, 0.587, 0.114));
	float warmth = max(bright_src.r - bright_src.b, 0.0);
	float warm_zone = smoothstep(0.22, 0.64, luma + warmth * 0.55);
	float warm_glint = step(mix(0.64, 0.40, warm_zone), glint_n * 0.60 + crest_n * 0.40) * warm_zone * sky_sheen;
	vec3 warm_sparkle = mix(bright_src, vec3(1.0, 0.78, 0.42), 0.50) * 0.56 * (1.0 - depth_t * 0.45);
	// Soft-add prevents specular glints from blowing out to chalky white.
	water += warm_sparkle * warm_glint * (vec3(0.92) - water);

	// Sparse cool moonlit pixel glints across dark water crests.
	float cool_glint = step(0.83, glint_n * 0.55 + crest_n * 0.45) * (1.0 - warm_zone * 0.75) * sky_sheen;
	water += vec3(0.11, 0.17, 0.22) * cool_glint * mix(0.85, 0.35, depth_t);

	// Split-Time Water Mirror: faint warm golden cross-era lantern echoes when gazing.
	if (memory_echo > 0.01) {
		float echo_band = smoothstep(0.15, 0.38, depth_t) * smoothstep(0.96, 0.50, depth_t);
		float col_phase = sin(cell_id.x * 0.055 + sin(row_idx * 0.14 - visual_time * 0.55) * 0.85);
		float lantern_col = smoothstep(0.78, 0.98, col_phase);
		float echo_spark = step(0.52, noise(vec2(cell_id.x * 0.18 + visual_time * 0.35, row_idx * 0.48 - visual_time * 0.65)));
		vec3 echo_col = vec3(0.95, 0.66, 0.28) * lantern_col * echo_band * mix(0.12, 0.36, echo_spark) * memory_echo;
		water += echo_col * (vec3(0.90) - water);
	}

	// Quantized pixel shoreline undercut and broken bright water-edge rim.
	float undercut = 1.0 - step(1.0, row_idx);
	water *= mix(1.0, 0.58, undercut);
	float rim_row = step(1.0, row_idx) * (1.0 - step(2.2, row_idx));
	float rim_break = step(0.38, noise(vec2(cell_id.x * 0.22 + visual_time * 0.38, 3.7)));
	water += vec3(0.14, 0.20, 0.24) * rim_row * rim_break * sky_sheen;

	ALBEDO = clamp(water, vec3(0.0), vec3(0.92));
}
