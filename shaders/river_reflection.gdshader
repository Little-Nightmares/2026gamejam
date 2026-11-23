shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 water_tint : source_color;
uniform float map_width = 1800.0;
uniform float water_depth = 112.0;

void fragment() {
	float row = floor(UV.y * water_depth);
	float depth = row / water_depth;
	float pixel_x = dFdx(UV.x) * map_width * SCREEN_PIXEL_SIZE.x;
	float pixel_y = dFdy(UV.y) * water_depth * SCREEN_PIXEL_SIZE.y;
	// The reflection starts at the shoreline and compresses toward the bottom.
	float mirrored_row = row + floor(row * mix(0.90, 0.45, depth));
	float wave = sin(row * 0.47 - TIME * 1.75) + 0.5 * sin(row * 0.20 + TIME * 1.10);
	vec2 source = SCREEN_UV + vec2(round(wave * mix(0.8, 3.6, depth)) * pixel_x, -mirrored_row * pixel_y);
	vec3 reflection = texture(scene_texture, source).rgb;
	vec3 water = mix(water_tint.rgb, reflection, mix(0.69, 0.34, depth));
	float ripples = step(0.96, sin(floor(UV.x * map_width / 13.0) * 0.29 + row * 0.7 + TIME * 0.9));
	water += ripples * 0.035;
	COLOR = vec4(water, 1.0);
}
