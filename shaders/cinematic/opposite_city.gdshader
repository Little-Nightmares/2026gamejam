shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

uniform vec4 skyline : source_color = vec4(0.12, 0.19, 0.24, 1.0);
uniform vec4 river_mist : source_color = vec4(0.34, 0.44, 0.47, 1.0);
uniform float height_gain = 1.0;
uniform float lights = 0.4;
uniform float offset = 0.0;

float hash(float p) {
	return fract(sin(p * 127.1 + 71.7) * 43758.5453);
}

void fragment() {
	vec2 cell = floor(UV * vec2(1376.0, 128.0));
	float block = floor((cell.x + offset) / 24.0);
	float panel = mod(cell.x + offset, 24.0);
	float u = hash(block);
	float v = hash(block + 251.0);
	float tower = floor((10.0 + u * u * 73.0) * height_gain);
	float from_ground = 127.0 - cell.y;
	bool setback = from_ground > tower - 5.0 && panel < 7.0;
	bool occupied = from_ground < tower && panel < 16.0 + floor(v * 8.0) && !setback;
	float line = 1.0 - step(2.3, mod(from_ground, 7.0));
	float column = 1.0 - step(2.0, mod(panel + 1.0, 5.0));
	float seed = hash(block * 7.1 + floor(from_ground / 7.0) * 31.0 + floor(panel / 5.0));
	float lit = line * column * step(0.74, seed) * step(4.0, from_ground) * step(from_ground, tower - 6.0);
	float side = mix(0.68, 1.0, step(7.0, panel));
	float facade = mix(0.90, 1.06, hash(block + floor(from_ground / 8.0) * 32.5));
	vec3 walls = skyline.rgb * mix(0.70, 1.11, u) * side * facade;
	walls = mix(walls, river_mist.rgb, (1.0 - smoothstep(0.0, 23.0, from_ground)) * 0.43);
	ALBEDO = walls + vec3(0.70, 0.45, 0.24) * lights * lit * 0.17;
	ALPHA = float(occupied);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
