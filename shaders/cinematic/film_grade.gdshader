shader_type canvas_item;

// Era-dependent shadow tint, highlight spill, contrast and fine grain.
uniform float visual_time = 0.0;
uniform float vignette_strength = 0.22;
uniform float watch_crisis = 0.0;
uniform float grain_strength = 0.008;
uniform float grade_strength = 1.0;
uniform vec4 shadow_tint : source_color = vec4(0.045, 0.075, 0.135, 1.0);
uniform vec4 high_tint : source_color = vec4(1.06, 0.99, 0.91, 1.0);
uniform float halation_strength = 0.32;
uniform float contrast_boost = 0.18;
uniform float letterbox_amount = 0.0;
uniform float anamorphic_strength = 0.24;
uniform vec4 streak_tint : source_color = vec4(1.0, 0.78, 0.52, 1.0);
uniform float ca_strength = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float ink_fbm(vec2 p) {
	float v = 0.0;
	v += 0.54 * vnoise(p);
	v += 0.29 * vnoise(p * 2.17 + vec2(13.7, 7.3));
	v += 0.17 * vnoise(p * 4.83 + vec2(5.1, 29.4));
	return v;
}

vec3 bright_warm(vec3 c) {
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	float w = smoothstep(0.72, 0.98, l);
	return c * w;
}

void fragment() {
	vec2 tex_sz = vec2(textureSize(TEXTURE, 0));
	vec2 px = 1.0 / tex_sz;
	vec4 src = texture(TEXTURE, UV);
	vec3 col = src.rgb;

	// 0. Subtle edge-only Panavision Chromatic Aberration (zero shift in focal center!)
	if (ca_strength > 0.00001 && grade_strength > 0.01) {
		vec2 d = UV - vec2(0.5);
		float edge_w = smoothstep(0.16, 0.55, length(d));
		vec2 ca_off = d * ca_strength * edge_w * grade_strength;
		col.r = texture(TEXTURE, clamp(UV + ca_off, vec2(0.0), vec2(1.0))).r;
		col.b = texture(TEXTURE, clamp(UV - ca_off, vec2(0.0), vec2(1.0))).b;
	}

	// 1. 35mm Film Halation: soft warm-amber/crimson bleed around bright lanterns, windows & neon signs
	if (halation_strength > 0.001 && grade_strength > 0.01) {
		vec2 o1 = px * 4.5;
		vec2 o2 = px * 9.5;
		vec3 halo = bright_warm(texture(TEXTURE, clamp(UV + vec2(o1.x, 0.0), vec2(0.0), vec2(1.0))).rgb)
			+ bright_warm(texture(TEXTURE, clamp(UV - vec2(o1.x, 0.0), vec2(0.0), vec2(1.0))).rgb)
			+ bright_warm(texture(TEXTURE, clamp(UV + vec2(0.0, o1.y), vec2(0.0), vec2(1.0))).rgb)
			+ bright_warm(texture(TEXTURE, clamp(UV - vec2(0.0, o1.y), vec2(0.0), vec2(1.0))).rgb)
			+ 0.65 * bright_warm(texture(TEXTURE, clamp(UV + vec2(o2.x, o2.y), vec2(0.0), vec2(1.0))).rgb)
			+ 0.65 * bright_warm(texture(TEXTURE, clamp(UV - vec2(o2.x, o2.y), vec2(0.0), vec2(1.0))).rgb)
			+ 0.65 * bright_warm(texture(TEXTURE, clamp(UV + vec2(o2.x, -o2.y), vec2(0.0), vec2(1.0))).rgb)
			+ 0.65 * bright_warm(texture(TEXTURE, clamp(UV - vec2(o2.x, -o2.y), vec2(0.0), vec2(1.0))).rgb);
		halo = max(halo / 6.6 - bright_warm(src.rgb) * 0.75, vec3(0.0));
		// Tint halation slightly warm amber-red like 35mm cinema stock
		col += halo * vec3(1.14, 0.86, 0.68) * halation_strength * grade_strength * (1.0 - clamp(col, 0.0, 1.0));
	}

	// 1b. Anamorphic Horizontal Lens Streak on peak HDR lamps, neon & water highlights
	if (anamorphic_strength > 0.001 && grade_strength > 0.01) {
		vec3 streak = vec3(0.0);
		float weights[4] = float[4](0.34, 0.25, 0.16, 0.09);
		float offsets[4] = float[4](8.0, 18.0, 32.0, 50.0);
		for (int i = 0; i < 4; i++) {
			vec2 dx = vec2(px.x * offsets[i], 0.0);
			vec3 sl = texture(TEXTURE, clamp(UV - dx, vec2(0.0), vec2(1.0))).rgb;
			vec3 sr = texture(TEXTURE, clamp(UV + dx, vec2(0.0), vec2(1.0))).rgb;
			float wl = smoothstep(0.85, 1.0, dot(sl, vec3(0.299, 0.587, 0.114)));
			float wr = smoothstep(0.85, 1.0, dot(sr, vec3(0.299, 0.587, 0.114)));
			streak += (sl * wl + sr * wr) * weights[i];
		}
		col += streak * streak_tint.rgb * anamorphic_strength * grade_strength * (1.0 - clamp(col, 0.0, 1.0));
	}

	// 2. Era Black-Point Unification (Lift) + Highlight Tint (Gain)
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	float shadow_w = 1.0 - smoothstep(0.02, 0.36, luma);
	float high_w = smoothstep(0.42, 0.90, luma);
	vec3 graded = col;
	// Unify disparate asset black points into a single cohesive cinematic shadow color
	graded = max(graded, shadow_tint.rgb * 0.18) + shadow_tint.rgb * shadow_w * smoothstep(0.0, 0.12, luma) * 0.18;
	graded *= mix(vec3(1.0), high_tint.rgb, high_w * 0.72);

	// 3. Punchy Cinema S-Curve Contrast (deep rich darks + glowing highlights without crushing detail)
	graded = clamp(graded, vec3(0.0), vec3(1.0));
	vec3 s_curve = graded * graded * (3.0 - 2.0 * graded);
	graded = mix(graded, s_curve, contrast_boost);
	col = mix(col, clamp(graded, vec3(0.0), vec3(1.0)), grade_strength);

	// 4. Anamorphic cinema lens vignette framing the hero focal corridor
	vec2 centered = (UV - vec2(0.5)) * vec2(1.08, 1.02);
	float vig = smoothstep(0.38, 0.82, length(centered));
	col *= 1.0 - vig * vignette_strength * grade_strength;
	float emergency = smoothstep(0.10, 0.85, vig) * watch_crisis;
	col = col * (1.0-emergency*0.50) + vec3(0.27,0.031,0.015)*emergency*0.44;

	// 5. Fine 12fps cinema film grain bridging 3D lighting and pixel art
	vec2 tex_px = floor(UV * tex_sz);
	float tick = floor(visual_time * 12.0);
	float grain = (hash12(tex_px + vec2(tick * 17.3, tick * 7.1)) - 0.5) * 2.0;
	col += vec3(grain * grain_strength * grade_strength * (0.45 + 0.55 * shadow_w));

	// 6. Chinese ink-wash widescreen cinema borders for dialogue & narrative focus
	if (letterbox_amount > 0.001) {
		float edge_dist = min(UV.y, 1.0 - UV.y);
		float side_seed = UV.y < 0.5 ? 2.3 : 17.9;
		float brush_wave = (ink_fbm(vec2(UV.x * 7.5 + side_seed, side_seed * 0.4)) - 0.5) * 0.036;
		float dry_fiber = (ink_fbm(vec2(UV.x * 26.0 + side_seed * 2.0, edge_dist * 42.0)) - 0.5) * 0.018;
		float ink_edge = (0.106 + brush_wave + dry_fiber) * letterbox_amount;
		// Soft translucent ink-wash halo bleeding inward from the brush edge
		float wash = 1.0 - smoothstep(ink_edge - 0.006, ink_edge + 0.036 * letterbox_amount, edge_dist);
		// Rich dense pine-soot ink body with feathered organic brush boundary
		float solid_ink = 1.0 - smoothstep(ink_edge - 0.014, ink_edge + 0.006, edge_dist);
		vec3 ink_col = vec3(0.016, 0.022, 0.030);
		col = mix(col, ink_col * 1.15, wash * 0.42 * letterbox_amount);
		col = mix(col, ink_col, solid_ink * (0.94 + 0.06 * letterbox_amount));
	}

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), src.a);
}
