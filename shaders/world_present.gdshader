shader_type canvas_item;
render_mode unshaded;

uniform float exposure = 1.0;
uniform float grade_amount = 1.0;

vec3 display_encoding(vec3 c) {
	return mix(12.92 * c, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
}

void fragment() {
	vec3 color = max(texture(TEXTURE, UV).rgb * exposure, vec3(0.0));
	float peak = max(max(color.r, color.g), color.b);
	// A common gain preserves hue under overlapping lights.
	float knee = 0.52;
	float excess = max(peak - knee, 0.0);
	float range_left = 0.94 - knee;
	float shoulder = knee + range_left * excess / (range_left + excess);
	color *= mix(1.0, min(1.0, shoulder / max(peak, 0.00001)), grade_amount);
	COLOR = vec4(display_encoding(clamp(color, vec3(0.0), vec3(1.0))), 1.0);
}
