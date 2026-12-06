shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float flame_time = 0.0;
uniform float seed = 0.0;
uniform float intensity = 1.0;
uniform float pixel_steps = 16.0;
uniform vec3 core_color : source_color = vec3(1.0, 0.96, 0.74);
uniform vec3 mid_color : source_color = vec3(1.0, 0.64, 0.18);
uniform vec3 outer_color : source_color = vec3(0.86, 0.24, 0.07);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	v += 0.55 * noise(p);
	v += 0.30 * noise(p * 2.1 + vec2(3.7, 1.9));
	v += 0.15 * noise(p * 4.3 + vec2(1.2, 5.4));
	return v;
}

void vertex() {
	// Y-axis billboard facing camera while staying upright
	vec3 cam_pos = INV_VIEW_MATRIX[3].xyz;
	vec3 world_pos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 to_cam = normalize(vec3(cam_pos.x - world_pos.x, 0.0, cam_pos.z - world_pos.z));
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 right = normalize(cross(up, to_cam));
	mat3 bb = mat3(right, up, to_cam);
	vec3 scale_vec = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 local_v = VERTEX * scale_vec;
	vec3 world_v = world_pos + bb * local_v;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world_v, 1.0);
}

void fragment() {
	// Quantize UV to crisp HD-2D pixel grid (no blurry smear, no ugly thick black border)
	vec2 uv = floor(UV * pixel_steps) / pixel_steps;
	float t = flame_time * 3.8 + seed * 11.3;
	float x = (uv.x - 0.5) * 2.0;
	float y = 1.0 - uv.y; // 0 at bottom, 1 at top

	// Gentle wind lean & organic tongue sway
	float sway = sin(t * 1.15 + y * 3.4) * 0.14 * y + cos(t * 2.1 + y * 5.2) * 0.06 * y;
	float xw = x - sway;

	// Teardrop silhouette tapering cleanly toward top
	float width = mix(0.68, 0.06, pow(clamp(y, 0.0, 1.0), 0.85));
	float n = fbm(vec2(xw * 2.2 + seed, y * 3.1 - t * 0.95));
	float dist = abs(xw) / max(width, 0.02);
	float shape = (1.0 - dist) + (n - 0.45) * (0.45 + 0.55 * y) - pow(y, 1.45) * 0.58;

	// Round base slightly
	float base_cut = smoothstep(0.0, 0.14, y);
	float mask = shape * base_cut;

	if (mask < 0.16) {
		discard;
	}

	// 3-step pixel-art fire ramp: outer crimson -> warm amber -> bright white-gold core
	vec3 col = outer_color;
	if (mask > 0.36) {
		col = mid_color;
	}
	if (mask > 0.62 && y < 0.58) {
		col = core_color;
	}

	// Soft warm glow falloff at top tips
	float alpha = clamp((mask - 0.16) * 2.6, 0.0, 0.94) * intensity;
	ALBEDO = col * (1.15 + 0.25 * intensity);
	ALPHA = alpha;
}
