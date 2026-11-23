shader_type canvas_item;
render_mode unshaded;

uniform vec4 mist_deep_color : source_color = vec4(0.18, 0.28, 0.38, 0.34);
uniform vec4 mist_light_color : source_color = vec4(0.34, 0.47, 0.56, 0.34);
uniform float drift_time = 0.0;
uniform vec2 mist_scale = vec2(6.5, 2.2);
uniform float coverage : hint_range(0.15, 0.85, 0.01) = 0.46;
uniform float pixel_size = 2.0;
uniform float band_width = 4000.0;
uniform float band_height = 120.0;
uniform float phase_offset = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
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

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 3; i++) {
		v += amp * value_noise(p);
		p = p * 2.05 + vec2(11.3, 6.7);
		amp *= 0.48;
	}
	return v;
}

float bayer4(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.0));
	int idx = q.y * 4 + q.x;
	const float m[16] = float[16](
		0.0, 8.0, 2.0, 10.0,
		12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0,
		15.0, 7.0, 13.0, 5.0
	);
	return (m[idx] / 16.0) - 0.5;
}

void fragment() {
	vec2 grid = max(floor(vec2(band_width, band_height) / pixel_size), vec2(1.0));
	vec2 cell = floor(UV * grid);
	vec2 uv = (cell + vec2(0.5)) / grid;

	vec2 p = vec2(uv.x * mist_scale.x - drift_time * 0.16 + phase_offset, uv.y * mist_scale.y + phase_offset * 0.5);
	vec2 warp = vec2(
		fbm(p * 0.7 + vec2(drift_time * 0.07, -drift_time * 0.04)),
		fbm(p * 0.7 + vec2(-drift_time * 0.05 + 4.1, drift_time * 0.06 + 2.3))
	) - vec2(0.5);
	float n1 = fbm(p + warp * 0.55);
	float n2 = fbm(vec2(uv.x * mist_scale.x * 1.6 + drift_time * 0.09 + 3.2, uv.y * mist_scale.y * 1.4));
	float wisp = n1 * 0.68 + n2 * 0.32;

	// Denser near the bottom, curling upward into irregular wispy peaks.
	float vertical = smoothstep(0.0, 0.38, uv.y) * smoothstep(1.0, 0.74, uv.y);
	float ridge_cutoff = coverage + (1.0 - uv.y) * 0.20;
	float mask = smoothstep(ridge_cutoff - 0.16, ridge_cutoff + 0.18, wisp) * vertical;

	float dither = bayer4(cell) * 0.05;
	float alpha = clamp((mask + dither * mask) * mist_deep_color.a, 0.0, 1.0);
	vec3 col = mix(mist_deep_color.rgb, mist_light_color.rgb, clamp((wisp - 0.35) * 1.6 + (1.0 - uv.y) * 0.35, 0.0, 1.0));
	COLOR = vec4(col, alpha);
}
