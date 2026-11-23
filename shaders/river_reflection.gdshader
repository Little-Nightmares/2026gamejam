shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 water_tint : source_color;
uniform float map_width = 1800.0;
uniform float water_depth = 112.0;
uniform float memory_echo : hint_range(0.0, 1.0, 0.01) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	// Quantize BOTH X and Y onto the exact pixel grid (1.5 design units per water pixel cell).
	float cell_size = 1.5;
	float cols = floor(map_width / cell_size);
	float rows = floor(water_depth / cell_size);
	float col_idx = floor(UV.x * cols);
	float row_idx = floor(UV.y * rows);
	float depth = row_idx / max(rows, 1.0);
	float row = row_idx * cell_size;

	// Convert one design unit to screen UV cleanly at 720p / 1080p / 1440p.
	float pixel_x = SCREEN_PIXEL_SIZE.x / (abs(dFdx(UV.x)) * map_width);
	float pixel_y = SCREEN_PIXEL_SIZE.y / (abs(dFdy(UV.y)) * water_depth);

	// Snap current screen X to the same pixel grid so the water reads as genuine pixel art.
	float snapped_u_offset = ((col_idx + 0.5) / cols - UV.x) * map_width * pixel_x;
	float snapped_v_offset = ((row_idx + 0.5) / rows - UV.y) * water_depth * pixel_y;
	vec2 snapped_screen_uv = SCREEN_UV + vec2(snapped_u_offset, snapped_v_offset);

	// 2D irregular organic wave field (calm patches + lively ripple patches, no 1D accordion).
	vec2 wave_uv = vec2(col_idx * 0.045, row_idx * 0.14);
	float calm_mask = smoothstep(0.22, 0.82, value_noise(vec2(col_idx * 0.018 + TIME * 0.08, row_idx * 0.055 - TIME * 0.05)));
	float n1 = value_noise(wave_uv + vec2(TIME * 0.55, -TIME * 0.42)) - 0.5;
	float n2 = value_noise(wave_uv * 2.4 + vec2(-TIME * 0.85, TIME * 0.60)) - 0.5;
	float wave_cells = round((n1 * 2.6 + n2 * 1.4) * mix(0.65, 2.35, depth) * mix(0.45, 1.25, calm_mask));

	// Reflection starts right at the shoreline and compresses subtly into the distance.
	float mirrored_row = row + floor(row * mix(0.88, 0.46, depth));
	vec2 source = snapped_screen_uv + vec2(wave_cells * cell_size * pixel_x, -mirrored_row * pixel_y);
	vec3 reflection = texture(scene_texture, source).rgb;

	// Sample a 2D pixel neighborhood to catch bright lanterns/windows for broken pixel glints.
	vec3 ref_l = texture(scene_texture, source + vec2(-2.0 * cell_size * pixel_x, 0.0)).rgb;
	vec3 ref_r = texture(scene_texture, source + vec2(2.0 * cell_size * pixel_x, 0.0)).rgb;
	vec3 ref_u = texture(scene_texture, source + vec2(0.0, -2.0 * cell_size * pixel_y)).rgb;
	vec3 bright_src = max(reflection, max(max(ref_l, ref_r) * 0.94, ref_u * 0.88));

	// Deepen the water color toward the bottom edge with subtle horizontal current bands.
	float current_band = value_noise(vec2(col_idx * 0.025 - TIME * 0.12, row_idx * 0.22));
	vec3 base_water = mix(water_tint.rgb * 0.92, water_tint.rgb * vec3(0.46, 0.55, 0.68), smoothstep(0.18, 0.95, depth));
	base_water *= mix(0.90, 1.08, step(0.58, current_band));

	vec3 water = mix(base_water, reflection, mix(0.76, 0.30, depth));

	// Crisp, irregular horizontal pixel glint bars (warm lantern sparkles + cool moonlight glints).
	float dash_id = floor(col_idx / mix(2.0, 5.0, hash21(vec2(row_idx, 7.1))));
	float glint_noise = value_noise(vec2(dash_id * 0.65 + TIME * 0.75, row_idx * 0.85 - TIME * 0.55));
	float crest_noise = value_noise(vec2(col_idx * 0.14 - TIME * 0.65, row_idx * 0.55 + TIME * 0.40));

	float luma = dot(bright_src, vec3(0.299, 0.587, 0.114));
	float warmth = max(bright_src.r - bright_src.b, 0.0);
	float warm_zone = smoothstep(0.34, 0.76, luma + warmth * 0.48);

	// Warm crisp pixel highlight dashes under lanterns, windows, and carried light.
	float warm_glint = step(mix(0.66, 0.44, warm_zone), glint_noise * 0.6 + crest_noise * 0.4) * warm_zone;
	vec3 warm_sparkle_col = mix(bright_src, vec3(1.0, 0.88, 0.62), 0.45);
	water = mix(water, water + warm_sparkle_col * 0.62, warm_glint * (1.0 - depth * 0.45));

	// Sparse cool moonlit pixel glints on dark water crests (Rain World / Kingdom pixel shimmer).
	float cool_glint = step(0.84, glint_noise * 0.55 + crest_noise * 0.45) * (1.0 - warm_zone * 0.7);
	water += vec3(0.11, 0.16, 0.20) * cool_glint * mix(0.85, 0.35, depth);

	// Split-Time Water Mirror: when the player pauses to gaze, faint warm golden lantern
	// columns from another era shimmer gently deep inside the river.
	if (memory_echo > 0.01) {
		float echo_band = smoothstep(0.18, 0.42, depth) * smoothstep(0.95, 0.55, depth);
		float col_phase = sin(col_idx * 0.042 + sin(row_idx * 0.11 - TIME * 0.55) * 0.9);
		float lantern_col = smoothstep(0.76, 0.98, col_phase);
		float echo_sparkle = step(0.54, value_noise(vec2(col_idx * 0.16 + TIME * 0.35, row_idx * 0.45 - TIME * 0.65)));
		water += vec3(0.96, 0.68, 0.30) * lantern_col * echo_band * mix(0.10, 0.34, echo_sparkle) * memory_echo;
	}

	// Quantized pixel shoreline undercut and broken bright water-edge pixels.
	float undercut = 1.0 - step(1.0, row_idx);
	water *= mix(1.0, 0.62, undercut);
	float rim_row = step(1.0, row_idx) * (1.0 - step(2.5, row_idx));
	float rim_break = step(0.36, value_noise(vec2(col_idx * 0.18 + TIME * 0.35, 3.7)));
	water += vec3(0.13, 0.18, 0.21) * rim_row * rim_break;

	COLOR = vec4(clamp(water, 0.0, 1.0), 1.0);
}
