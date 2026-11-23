shader_type canvas_item;
// Shaded ground mist on the player's own depth plane (z_index = 4):
// absorbs cool night ambient in the dark and glows warm amber when the player's
// carried lantern or fixed street lamps shine through it.

uniform vec4 base_mist_color : source_color = vec4(0.56, 0.68, 0.76, 0.38);
uniform float drift_time = 0.0;
uniform vec2 mist_scale = vec2(9.5, 2.1);
uniform float coverage : hint_range(0.15, 0.85, 0.01) = 0.44;
uniform float pixel_size = 2.0;
uniform float band_width = 2400.0;
uniform float band_height = 104.0;
uniform float phase_offset = 2.7;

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
	float amp = 0.56;
	for (int i = 0; i < 3; i++) {
		v += amp * value_noise(p);
		p = p * 2.04 + vec2(9.7, 5.3);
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

	vec2 p = vec2(uv.x * mist_scale.x - drift_time * 0.22 + phase_offset, uv.y * mist_scale.y);
	vec2 curl = vec2(
		fbm(p * 0.75 + vec2(drift_time * 0.09, -drift_time * 0.05)),
		fbm(p * 0.75 + vec2(-drift_time * 0.06 + 6.1, drift_time * 0.07))
	) - vec2(0.5);
	float tendrils = fbm(p + curl * 0.65);
	float fine = value_noise(p * 2.6 + vec2(drift_time * 0.14, -drift_time * 0.08));
	float density = tendrils * 0.76 + fine * 0.24;

	// Thickest around boots/knees (uv.y near 0.75..0.95), occasionally curling up to waist/chest (uv.y 0.05..0.5).
	float height_bias = smoothstep(0.0, 0.72, uv.y);
	float cutoff = mix(coverage + 0.24, coverage - 0.06, height_bias);
	float vertical_edge = smoothstep(0.0, 0.14, uv.y) * smoothstep(1.0, 0.88, uv.y);
	float mask = smoothstep(cutoff - 0.14, cutoff + 0.16, density) * vertical_edge;

	float dither = bayer4(cell) * 0.06;
	float alpha = clamp((mask + dither * mask) * base_mist_color.a, 0.0, 1.0);
	COLOR = vec4(base_mist_color.rgb, alpha);
}
