shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform float watch_time = 0.0;
uniform float wind = 0.6;

void vertex() {
	float fly = pow(1.0 - UV.x, 1.25);
	float phase = watch_time * (3.4 + wind) + UV.x * 12.0;
	VERTEX.z += fly * (sin(phase) * (0.065 + wind * 0.045));
	VERTEX.y += fly * (cos(phase * 0.73) * 0.07 - 0.07);
}

void fragment() {
	vec2 p = floor(UV * vec2(48.0, 26.0));
	if (p.x < 5.0 && abs(p.y - 13.0) < 5.0 - p.x) discard;
	float border = step(p.y, 1.0) + step(24.0, p.y);
	float seal = 1.0 - step(5.0, abs(p.x - 28.0) + abs(p.y - 13.0));
	float thread = mod(p.x + p.y, 2.0);
	ALBEDO = mix(vec3(0.30, 0.055, 0.035), vec3(0.70, 0.43, 0.16), clamp(border + seal, 0.0, 1.0)) * (0.93 + thread * 0.07);
	ROUGHNESS = 0.89;
}
