shader_type canvas_item;
render_mode unshaded;

uniform float phase = 0.0;
uniform bool effects_enabled = true;
uniform float water_strength : hint_range(0.0, 3.0) = 1.0;

void fragment() {
	vec2 sample_uv = UV;
	if (effects_enabled) {
		// The original illustration already contains the reflection.
		// Distort only its water region, leaving masonry and corner reeds stable.
		float water = smoothstep(0.695, 0.735, UV.y);
		float foreground = smoothstep(0.83, 0.98, UV.y);
		float sides = smoothstep(0.015, 0.17, UV.x) * (1.0 - smoothstep(0.83, 0.985, UV.x));
		water *= mix(1.0, sides, foreground);
		float row = floor(UV.y * 720.0) / 720.0;
		float wave = sin(row * 185.0 + phase * 0.85) * 0.75;
		wave += sin(row * 321.0 - phase * 0.57) * 0.40;
		sample_uv.x += wave * water * water_strength / 1280.0;
	}
	vec4 color = texture(TEXTURE, sample_uv);
	if (effects_enabled) {
		float lamps = step(0.70, UV.x) * (1.0 - step(0.88, UV.x));
		lamps *= step(0.35, UV.y) * (1.0 - step(0.60, UV.y));
		float warmth = smoothstep(0.12, 0.36, color.r - color.b);
		float breath = sin(phase * 0.72) * 0.015 + sin(phase * 1.11) * 0.006;
		color.rgb *= 1.0 + lamps * warmth * breath;
	}
	COLOR = color;
}
