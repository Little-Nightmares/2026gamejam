shader_type canvas_item;
render_mode unshaded;

uniform vec3 lit_color : source_color = vec3(0.46, 0.58, 0.72);
uniform vec3 mid_color : source_color = vec3(0.22, 0.32, 0.45);
uniform vec3 shadow_color : source_color = vec3(0.10, 0.16, 0.25);
uniform float max_alpha : hint_range(0.0, 1.0, 0.01) = 0.78;
uniform vec2 cloud_scale = vec2(5.0, 2.0);
uniform float scroll_px_per_sec = 26.0;
uniform float morph_speed = 0.09;
uniform float warp_strength = 0.42;
uniform float coverage : hint_range(0.1, 0.9, 0.01) = 0.48;
uniform float softness : hint_range(0.02, 0.35, 0.01) = 0.12;
uniform float relief : hint_range(0.5, 6.0, 0.1) = 2.8;
uniform vec2 light_dir = vec2(0.18, -0.24);
uniform float pixel_size = 2.0;
uniform float band_width = 4000.0;
uniform float band_height = 140.0;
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
	float amp = 0.54;
	for (int i = 0; i < 4; i++) {
		v += amp * value_noise(p);
		p = p * 2.03 + vec2(17.3, 9.1);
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

float cloud_density(vec2 p, float t_morph) {
	vec2 warp = vec2(
		fbm(p * 0.72 + vec2(t_morph, -t_morph * 0.45)),
		fbm(p * 0.72 + vec2(-t_morph * 0.65 + 5.2, t_morph * 0.35 + 1.3))
	) - vec2(0.5);
	return fbm(p + warp * warp_strength);
}

void fragment() {
	vec2 grid = max(floor(vec2(band_width, band_height) / pixel_size), vec2(1.0));
	vec2 cell = floor(UV * grid);
	vec2 uv = (cell + vec2(0.5)) / grid;

	// Sample in isotropic world-pixel space so clouds are billowy, not stretched into bars.
	vec2 world_px = vec2(uv.x * band_width - scroll_px_per_sec * TIME, uv.y * band_height);
	float t_morph = TIME * morph_speed;
	vec2 p = vec2(world_px.x / (cloud_scale.x * 42.0) + phase_offset, world_px.y / (cloud_scale.y * 28.0) + phase_offset * 0.41);

	float d0 = cloud_density(p, t_morph);
	float d_lit = cloud_density(p + light_dir * 0.16, t_morph);
	float d_under = cloud_density(p - vec2(0.0, 0.14), t_morph);

	float band_mask = smoothstep(0.0, 0.24, uv.y) * smoothstep(1.0, 0.62, uv.y);
	float shape = smoothstep(coverage - softness, coverage + softness, d0) * band_mask;

	// Volumetric 3-tone shading: moonlit top/rim, slate core, shadowed heavy belly.
	float dither = bayer4(cell) * 0.08;
	float lit_factor = clamp((d0 - d_lit) * relief + 0.52 + (1.0 - uv.y) * 0.25 + dither, 0.0, 1.0);
	float belly_shadow = smoothstep(0.35, 0.88, uv.y) * smoothstep(coverage - 0.05, coverage + 0.24, d_under);

	// Step into crisp pixel-art tonal bands for readable cloud thickness.
	float tone = clamp(lit_factor - belly_shadow * 0.42, 0.0, 1.0);
	vec3 col = shadow_color;
	if (tone > 0.62) {
		col = lit_color;
	} else if (tone > 0.34) {
		col = mid_color;
	}

	float alpha = clamp(shape * max_alpha, 0.0, 1.0);
	alpha = step(0.06, alpha + bayer4(cell) * 0.08) * alpha;
	COLOR = vec4(col, alpha);
}
