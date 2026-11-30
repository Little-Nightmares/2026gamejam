shader_type canvas_item;
render_mode unshaded;

// Pass 5: 1024x512 High-Res 3-Phase Suminagashi (墨流し) Ink + Xuan Paper Capillary Advection
// R = Deep Pine-Soot Sumi Black (焦墨/浓墨)
// G = Song Mineral Celadon / Indigo (石青/烟黛)
// B = Gold-Leaf / Amber Thread (泥金)
// A = Fast Wet Water Front (清水润湿前沿 -> drives crisp dark-edge pigment rings!)
uniform sampler2D prev_ink : filter_linear, repeat_disable;
uniform sampler2D vel_tex : filter_linear, repeat_disable;
uniform vec2 texel = vec2(0.0009765625, 0.001953125); // 1/1024, 1/512
uniform float dt = 0.016;
uniform float init_clear = 0.0;

uniform vec2 splat0_pos = vec2(-1.0, -1.0);
uniform float splat0_rad = 0.04;
uniform vec4 splat0_pigment = vec4(0.0); // (sumi, celadon, gold, water)

uniform vec2 splat1_pos = vec2(-1.0, -1.0);
uniform float splat1_rad = 0.025;
uniform vec4 splat1_pigment = vec4(0.0);

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float paper_perm(vec2 uv) {
	float n1 = vnoise(uv * vec2(46.0, 26.0));
	float n2 = vnoise(uv * vec2(120.0, 68.0) + vec2(5.1, 8.7));
	return clamp(n1 * 0.60 + n2 * 0.40, 0.0, 1.0);
}

vec4 splat_drop(vec2 uv, float aspect, vec2 pos, float rad, vec4 pig) {
	if (pig.r + pig.g + pig.b + pig.a <= 0.001) {
		return vec4(0.0);
	}
	vec2 d = (uv - pos) * vec2(aspect, 1.0);
	float ang = atan(d.y, d.x);
	// Organic calligraphic splash profile (feathered bristles + micro-spikes)
	float spike = 0.72 + 0.44 * vnoise(vec2(ang * 4.5 + pos.x * 19.0, length(d) * 26.0));
	float reff = rad * spike;
	float r2 = dot(d, d);
	float core = exp(-r2 / max(0.00006, reff * reff));
	float halo = exp(-r2 / max(0.00012, (reff * 1.45) * (reff * 1.45)));
	return vec4(pig.rgb * core, pig.a * halo);
}

void fragment() {
	if (init_clear > 0.5) {
		COLOR = vec4(0.0, 0.0, 0.0, 0.0);
	} else {
		vec2 uv = UV;
		float aspect = texel.y / texel.x;
		vec2 v = (texture(vel_tex, uv).rg - vec2(0.5)) * 2.0;

		// 1. Sharp Semi-Lagrangian Advection along True Divergence-Free Velocity
		vec2 adv_uv = clamp(uv - v * vec2(1.0 / aspect, 1.0) * dt * 0.68, vec2(0.001), vec2(0.999));
		vec4 s = texture(prev_ink, adv_uv);

		// 2. Crisp Capillary Water Seepage (water A spreads along fibers; pigments R/G/B stay RAZOR SHARP!)
		float perm = paper_perm(uv);
		vec4 nL = texture(prev_ink, clamp(uv - vec2(texel.x, 0.0), vec2(0.001), vec2(0.999)));
		vec4 nR = texture(prev_ink, clamp(uv + vec2(texel.x, 0.0), vec2(0.001), vec2(0.999)));
		vec4 nD = texture(prev_ink, clamp(uv - vec2(0.0, texel.y), vec2(0.001), vec2(0.999)));
		vec4 nU = texture(prev_ink, clamp(uv + vec2(0.0, texel.y), vec2(0.001), vec2(0.999)));
		vec4 avg4 = (nL + nR + nD + nU) * 0.25;

		// Keep pigment ribbons crisp (very low diffusion 0.012..0.045), let water halo run ahead (0.12..0.30)!
		float pig_diff = mix(0.008, 0.042, perm) * smoothstep(0.02, 0.20, s.a);
		float wat_diff = mix(0.08, 0.28, perm);
		s.rgb = mix(s.rgb, avg4.rgb, pig_diff);
		s.a = mix(s.a, avg4.a, wat_diff);

		// Gentle organic dissipation so ink海 continuously breathes without saturating solid black
		float left_guard = smoothstep(0.20, 0.34, uv.x);
		s.rgb *= 0.9968 * mix(0.84, 1.0, left_guard);
		s.a *= 0.9945 * mix(0.84, 1.0, left_guard);

		// 3. Inject Dual Suminagashi Splashes / Jets / Mouse Brush
		s += splat_drop(uv, aspect, splat0_pos, splat0_rad, splat0_pigment);
		s += splat_drop(uv, aspect, splat1_pos, splat1_rad, splat1_pigment);

		COLOR = clamp(s, vec4(0.0), vec4(2.0));
	}
}
