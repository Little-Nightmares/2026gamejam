shader_type spatial;
render_mode diffuse_burley;

varying vec2 wall_position;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(137.27, 256.1))) * 43758.54);
}

void vertex() {
	wall_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xy;
}

void fragment() {
	vec2 cell = floor(wall_position * 13.0);
	float chalk = hash(cell);
	float patch = hash(floor(cell / vec2(9.0, 6.0)));
	float dark_base = 1.0 - smoothstep(0.32, 1.16, wall_position.y);
	float board_join = step(0.89, fract(wall_position.x * 2.5));
	float upright = step(0.92, fract((wall_position.x + 0.36) / 3.9));
	float beam = max(upright, 1.0 - step(0.18, abs(wall_position.y - 4.15)));
	vec3 plaster = vec3(0.29, 0.22, 0.15) * (0.81 + chalk * 0.12 + patch * 0.17);
	vec3 wood = vec3(0.16, 0.10, 0.065) * (0.90 + chalk * 0.12);
	ALBEDO = mix(plaster, wood, max(dark_base * (0.60 + board_join * 0.38), beam));
	ROUGHNESS = 0.98;
}
