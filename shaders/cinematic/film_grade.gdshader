shader_type canvas_item;

uniform float visual_time = 0.0;
uniform float vignette_strength = 0.15;
uniform float grain_strength = 0.014;
uniform float grade_strength = 1.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	vec3 col = src.rgb;

	// Cinematic split-toning: cool midnight teal shadows, warm amber highlights.
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	float shadow_w = 1.0 - smoothstep(0.05, 0.42, luma);
	float high_w = smoothstep(0.48, 0.92, luma);
	vec3 graded = col;
	graded += vec3(-0.012, 0.004, 0.018) * shadow_w;
	graded += vec3(0.022, 0.008, -0.012) * high_w;
	// Open midtone shadow detail so pixel artwork and normal relief read clearly without washing out blacks.
	graded = pow(max(graded, vec3(0.0)), vec3(0.95));
	col = mix(col, max(graded, vec3(0.0)), grade_strength);

	// Soft anamorphic lens vignette.
	vec2 centered = (UV - vec2(0.5)) * vec2(1.18, 1.0);
	float vig = smoothstep(0.38, 0.92, length(centered));
	col *= 1.0 - vig * vignette_strength * grade_strength;

	// Fine cinema film grain to bridge smooth 3D volumetric gradients with crisp pixel art.
	vec2 tex_px = floor(UV * vec2(textureSize(TEXTURE, 0)));
	float tick = floor(visual_time * 12.0);
	float grain = (hash12(tex_px + vec2(tick * 17.3, tick * 7.1)) - 0.5) * 2.0;
	col += vec3(grain * grain_strength * grade_strength * (0.45 + 0.55 * shadow_w));

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), src.a);
}
