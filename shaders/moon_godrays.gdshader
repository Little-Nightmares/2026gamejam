shader_type canvas_item;
render_mode unshaded, blend_add;
// Restrained, poetic silver-cyan moonlight Tyndall shafts slanting down through
// unseen clouds from an off-screen upper-right moon source.

uniform vec3 ray_color : source_color = vec3(0.36, 0.54, 0.74);
uniform float ray_strength : hint_range(0.0, 0.5, 0.005) = 0.14;
uniform float weather_factor : hint_range(0.0, 1.5, 0.01) = 1.0;
uniform vec2 source_uv = vec2(0.84, -0.32);
uniform float drift_time = 0.0;
uniform float pixel_steps = 180.0;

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
	vec2 grid = vec2(pixel_steps * 1.77, pixel_steps);
	vec2 cell = floor(UV * grid);
	vec2 uv = (cell + vec2(0.5)) / grid;

	vec2 delta = uv - source_uv;
	float angle = atan(delta.y, delta.x);
	float dist = length(delta);

	// Modulate shafts by slow-drifting cloud-gap noise so beams breathe and part naturally.
	float r1 = noise1d(angle * 10.5 - drift_time * 0.12);
	float r2 = noise1d(angle * 21.0 + drift_time * 0.07 + 7.3);
	float r3 = noise1d(angle * 5.2 - drift_time * 0.05 + 2.1);
	float beam = smoothstep(0.46, 0.86, r1 * 0.52 + r2 * 0.28 + r3 * 0.20);

	// Soft atmospheric attenuation from cloud deck down to the river surface.
	float vertical = smoothstep(0.02, 0.26, uv.y) * smoothstep(1.0, 0.52, uv.y);
	float radial = smoothstep(1.38, 0.28, dist);
	float val = beam * vertical * radial * ray_strength * weather_factor;
	val = max(val + bayer4(cell) * 0.012 * smoothstep(0.01, 0.08, val), 0.0);

	COLOR = vec4(ray_color * val, 1.0);
}
