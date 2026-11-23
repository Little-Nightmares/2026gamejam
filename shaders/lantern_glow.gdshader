shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec3 core_color : source_color = vec3(1.0, 0.86, 0.56);
uniform vec3 outer_color : source_color = vec3(0.95, 0.52, 0.20);
uniform float intensity : hint_range(0.0, 2.0, 0.01) = 0.52;
uniform float dither_strength : hint_range(0.0, 0.15, 0.005) = 0.045;
uniform float pixel_grid = 72.0;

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
	vec2 cell = floor(UV * pixel_grid);
	vec2 uv = (cell + vec2(0.5)) / pixel_grid;
	// Slightly elliptical horizontal air scatter, avoiding a stiff compass-circle look.
	vec2 p = (uv - vec2(0.5)) * vec2(1.85, 2.15);
	float r2 = dot(p, p);
	float edge_fade = smoothstep(1.0, 0.62, sqrt(r2));
	// Smooth double-Gaussian falloff: tight warm core + wide atmospheric scatter.
	float core = exp(-r2 * 16.0);
	float scatter = exp(-r2 * 3.2);
	float glow = (core * 0.62 + scatter * 0.38) * edge_fade * intensity;
	// Subtle pixel dithering so the glow steps organically into the pixel-art sky.
	glow = max(glow + bayer4(cell) * dither_strength * smoothstep(0.02, 0.22, glow), 0.0);
	vec3 col = mix(outer_color, core_color, clamp(core * 1.45, 0.0, 1.0));
	COLOR = vec4(col * glow, 1.0);
}
