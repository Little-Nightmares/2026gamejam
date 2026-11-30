shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;
// 3-layer domain-warped volumetric pixel clouds + moon-behind-cloud silver glow (no moon sticker).

uniform int sheet = -1;
uniform float visual_time = 0.0;
uniform vec4 zenith : source_color = vec4(0.055, 0.095, 0.165, 1.0);
uniform vec4 horizon : source_color = vec4(0.24, 0.36, 0.46, 1.0);
uniform float illumination = 1.0;
uniform float moon_aperture = 1.0;
uniform float night_gain = 1.0;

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

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.55;
	for (int i = 0; i < 3; i++) {
		v += amp * noise(p);
		p = p * 2.04 + vec2(13.7, 7.3);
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
	// Coarse pixel grid matching the 186x69 Codixel world aesthetic.
	vec2 grid = vec2(480.0, 180.0);
	vec2 cell = floor(UV * grid);
	vec2 p = (cell + vec2(0.5)) / grid;
	float h = 1.0 - p.y;

	// Off-screen moon-behind-clouds glow aperture (drifting gently).
	float aperture_center = 0.54 + sin(visual_time * 0.12) * 0.025;
	float aperture = exp(-pow((p.x - aperture_center + (h - 0.55) * 0.12) * 7.5, 2.0));

	vec3 sky_col = mix(horizon.rgb * 0.68, zenith.rgb, smoothstep(0.18, 0.86, h));
	if (sheet < 0) {
		ALBEDO = (sky_col + vec3(0.32, 0.48, 0.62) * aperture * 0.42 * moon_aperture) * night_gain;
		ALPHA = 1.0;
	} else {
		float k = float(sheet);
		// Distinct scales & visible flow speeds for High (0), Mid (1), Low (2) cloud layers.
		vec2 scale_xy = (sheet == 0) ? vec2(9.0, 5.5) : ((sheet == 1) ? vec2(12.0, 3.8) : vec2(16.0, 4.5));
		float flow = (sheet == 0) ? 0.032 : ((sheet == 1) ? 0.058 : 0.092);
		vec2 at = vec2(p.x * scale_xy.x - visual_time * flow + k * 3.7, h * scale_xy.y + k * 1.9);
		vec2 warp = (vec2(fbm(at * 0.55 + vec2(visual_time * 0.05, 0.0)),
			fbm(at * 0.55 + vec2(-visual_time * 0.04 + 4.2, 2.1))) - vec2(0.5)) * (1.1 + k * 0.25);

		float d0 = fbm(at + warp);
		float d_lit = fbm(at + warp + vec2(0.08, 0.16));
		float band = smoothstep(0.12, 0.30, h) * (1.0 - smoothstep(0.76, 0.94, h));

		// 3-tone volumetric cloud shading (silver-blue rim, slate core, dark indigo belly).
		float dither = bayer4(cell) * 0.08;
		float tone = clamp(0.45 + (d0 - d_lit) * 3.4 + aperture * 0.42 + dither, 0.0, 1.0);
		vec3 shadow_c = zenith.rgb * 0.62;
		vec3 mid_c = mix(zenith.rgb, horizon.rgb, 0.52) * illumination;
		vec3 lit_c = mix(horizon.rgb, vec3(0.54, 0.70, 0.84), 0.55) * illumination;
		vec3 col = shadow_c;
		if (tone > 0.64) {
			col = lit_c;
		} else if (tone > 0.34) {
			col = mid_c;
		}

		float cov = (sheet == 0) ? 0.46 : ((sheet == 1) ? 0.44 : 0.49);
		float opacity = smoothstep(cov - 0.10, cov + 0.14, d0) * (0.58 + k * 0.08) * band * (1.0 - 0.48 * aperture);
		ALBEDO = col * night_gain;
		ALPHA = clamp(opacity, 0.0, 0.85);
	}
}
