shader_type fog;

uniform sampler2D density_field : repeat_enable, filter_linear;
uniform float visual_time = 0.0;
uniform float amount = 0.0;
uniform vec4 mist_color : source_color = vec4(0.48, 0.64, 0.72, 1.0);
uniform float drift = 0.028;

void fog() {
	vec2 p = WORLD_POSITION.xz + vec2(-visual_time * drift * 16.0, visual_time * drift * 4.0);
	float a = texture(density_field, p * vec2(0.09, 0.14)).r;
	float b = texture(density_field, p * vec2(0.19, 0.23) + vec2(visual_time * 0.02, 0.31)).r;
	float patch = smoothstep(0.28, 0.72, a * 0.68 + b * 0.32);
	float margins = smoothstep(0.0, 0.16, UVW.x) * (1.0 - smoothstep(0.84, 1.0, UVW.x));
	float band = smoothstep(0.0, 0.14, UVW.y) * (1.0 - smoothstep(0.28, 0.96, UVW.y));
	float depth = smoothstep(0.0, 0.20, UVW.z) * (1.0 - smoothstep(0.76, 1.0, UVW.z));
	DENSITY = amount * patch * margins * band * depth;
	ALBEDO = mist_color.rgb;
	EMISSION = mist_color.rgb * 0.012;
}
