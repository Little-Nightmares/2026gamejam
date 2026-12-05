shader_type spatial;
render_mode diffuse_burley;

uniform sampler2D limewash : source_color, filter_nearest, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = floor(vec2(world.x, world.y) * 40.0) / 40.0;
	vec2 at = vec2(cell.x / 6.4, clamp(1.0 - cell.y / 5.7, 0.01, 0.99));
	vec3 pigment = texture(limewash, at).rgb;
	float foot = smoothstep(0.0, 1.05, world.y);
	ALBEDO = pigment * mix(vec3(0.65, 0.69, 0.65), vec3(1.0), foot);
	ROUGHNESS = 0.93;
}
