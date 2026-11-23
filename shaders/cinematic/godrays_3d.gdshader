shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Restrained poetic silver-cyan moonlight Tyndall shafts slanting down in 3D space.

uniform vec3 ray_color : source_color = vec3(0.36, 0.56, 0.74);
uniform float ray_strength = 0.22;
uniform float weather_factor = 1.0;
uniform float visual_time = 0.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float noise1d(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash11(i), hash11(i + 1.0), f);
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
	vec2 grid = vec2(240.0, 120.0);
	vec2 cell = floor(UV * grid);
	vec2 uv = (cell + vec2(0.5)) / grid;

	// Slanted beam coordinate pouring from upper-right to lower-left.
	float slant = uv.x + uv.y * 0.34;
	float r1 = noise1d(slant * 9.5 - visual_time * 0.14);
	float r2 = noise1d(slant * 19.0 + visual_time * 0.08 + 5.7);
	float beam = smoothstep(0.42, 0.84, r1 * 0.62 + r2 * 0.38);

	float h_fade = smoothstep(0.0, 0.18, uv.x) * smoothstep(1.0, 0.82, uv.x);
	float v_fade = smoothstep(0.0, 0.22, uv.y) * smoothstep(1.0, 0.42, uv.y);
	float val = beam * h_fade * v_fade * ray_strength * weather_factor;
	val = max(val + bayer4(cell) * 0.015 * smoothstep(0.01, 0.08, val), 0.0);

	ALBEDO = ray_color * val;
	ALPHA = clamp(val * 2.5, 0.0, 1.0);
}
