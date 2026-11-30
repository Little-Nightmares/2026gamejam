shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec4 cone_color : source_color = vec4(1.0, 0.78, 0.46, 0.24);
uniform float pixel_steps = 48.0;
uniform float shimmer_speed = 0.65;

float bayer4(vec2 p) {
	ivec2 ip = ivec2(mod(p, 4.0));
	int idx = ip.y * 4 + ip.x;
	int m[16] = int[16](
		0,  8,  2, 10,
		12, 4, 14,  6,
		3, 11,  1,  9,
		15, 7, 13,  5
	);
	return float(m[idx]) / 16.0;
}

void fragment() {
	// Quantize UV to a crisp pixel-art light cone grid
	vec2 q_uv = floor(UV * pixel_steps) / pixel_steps;
	// Top of cone is narrow (UV.y = 0), bottom flares wide (UV.y = 1)
	float half_w = mix(0.08, 0.48, q_uv.y);
	float dx = abs(q_uv.x - 0.5);
	float radial = 1.0 - smoothstep(half_w * 0.15, half_w, dx);
	// Soft vertical fade near lamp and near ground
	float top_fade = smoothstep(0.0, 0.12, q_uv.y);
	float bot_fade = pow(1.0 - q_uv.y, 1.35);
	// Subtle animated dust shimmer inside the beam
	float dust = 0.88 + 0.12 * sin(q_uv.y * 18.0 - TIME * shimmer_speed + q_uv.x * 12.0);
	float intensity = radial * top_fade * bot_fade * dust;
	// Light ordered dithering for authentic 2.5D pixel-art look
	float d = bayer4(UV * pixel_steps * 2.0);
	intensity = clamp(intensity + (d - 0.5) * 0.04, 0.0, 1.0);
	ALBEDO = cone_color.rgb * intensity;
	ALPHA = cone_color.a * intensity;
}
