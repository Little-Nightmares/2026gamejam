shader_type canvas_item;
render_mode unshaded;

// Master 1920x960 Xuan Paper + 1024x512 True Navier-Stokes Suminagashi (墨流し) Ink Sea + Emerging Yongchang Watergate
uniform sampler2D ink_sim_tex : filter_linear, repeat_disable;
uniform sampler2D vel_sim_tex : filter_linear, repeat_disable;
uniform sampler2D watergate_tex : filter_linear, repeat_disable;
uniform vec2 parallax = vec2(0.0);
uniform int era_theme = 0;
uniform float open_progress = 1.0;

const vec2 GATE_ORIGIN = vec2(0.28, 0.405);
const vec2 GATE_SIZE = vec2(0.71, 0.34);
const vec2 ARCH_CENTER = vec2(0.638, 0.686);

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

float fbm2(vec2 p) {
	return vnoise(p) * 0.65 + vnoise(p * 2.17 + vec2(4.1, 2.3)) * 0.35;
}

vec3 sample_watergate_ink(vec2 w_uv) {
	if (w_uv.x <= 0.0 || w_uv.x >= 1.0 || w_uv.y <= 0.0 || w_uv.y >= 1.0) {
		return vec3(0.0);
	}
	vec2 px = 1.0 / vec2(textureSize(watergate_tex, 0));
	vec4 c = texture(watergate_tex, w_uv);
	float side_fade = smoothstep(0.0, 0.08, w_uv.x) * smoothstep(0.0, 0.07, 1.0 - w_uv.x);
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float ink_tone = clamp((1.0 - lum) * 1.48, 0.18, 1.0);
	vec4 left = texture(watergate_tex, w_uv - vec2(px.x, 0.0));
	vec4 above = texture(watergate_tex, w_uv - vec2(0.0, px.y));
	float a = smoothstep(0.09, 0.86, c.a * 0.60 + (left.a + above.a) * 0.20) * side_fade;
	float outline = clamp(dot(abs(c.rgb - left.rgb) + abs(c.rgb - above.rgb), vec3(0.299, 0.587, 0.114)) * 1.8, 0.0, 1.0);
	return vec3(a, ink_tone, outline);
}

void fragment() {
	vec2 uv = UV;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float open_t = clamp(open_progress, 0.0, 1.0);

	// 1. Warm Aged Song Xuan Paper Base (left typography column stays 100% crisp & luminous!)
	vec3 paper_hi = vec3(0.951, 0.935, 0.894);
	vec3 paper_lo = vec3(0.879, 0.856, 0.803);
	if (era_theme == 1) {
		paper_hi = vec3(0.936, 0.911, 0.867);
		paper_lo = vec3(0.858, 0.826, 0.770);
	} else if (era_theme == 2) {
		paper_hi = vec3(0.910, 0.932, 0.910);
		paper_lo = vec3(0.818, 0.852, 0.834);
	}
	vec2 center_d = (uv - vec2(0.38, 0.48)) * vec2(1.05, 1.12);
	vec3 col = mix(paper_hi, paper_lo, smoothstep(0.18, 0.96, length(center_d)));

	float pulp = fbm2(uv * vec2(22.0, 12.0));
	float dry_brush = fbm2(uv * vec2(68.0, 18.0)); // horizontal Xuan paper fiber tooth (飞白!)
	float laid_h = vnoise(uv * vec2(92.0, 350.0));
	float fine_fiber = hash21(floor(uv * vec2(960.0, 480.0))) - 0.5;
	col *= 1.0 + (pulp - 0.5) * 0.028 + (laid_h - 0.5) * 0.012 + fine_fiber * 0.012;

	// 2. Sample High-Res 1024x512 3-Phase Suminagashi Fluid & Divergence-Free Velocity
	vec2 sim_uv = clamp(uv + parallax * 0.40, vec2(0.001), vec2(0.999));
	vec4 s = texture(ink_sim_tex, sim_uv);
	vec2 vel = (texture(vel_sim_tex, sim_uv).rg - vec2(0.5)) * 2.0;

	// Water and pigment gradients share the same four neighboring samples.
	vec2 eps = vec2(0.0015, 0.0030);
	vec2 grad_x = texture(ink_sim_tex, sim_uv + vec2(eps.x, 0.0)).ra
		- texture(ink_sim_tex, sim_uv - vec2(eps.x, 0.0)).ra;
	vec2 grad_y = texture(ink_sim_tex, sim_uv + vec2(0.0, eps.y)).ra
		- texture(ink_sim_tex, sim_uv - vec2(0.0, eps.y)).ra;
	float w_grad = length(vec2(grad_x.y, grad_y.y));
	float dark_ring = smoothstep(0.025, 0.22, w_grad) * smoothstep(0.04, 0.35, s.a);
	float ridge = smoothstep(0.03, 0.26, length(vec2(grad_x.x, grad_y.x)));

	// Generous right ink sea framed gracefully inside the museum-scroll margin, keeping left title & seal 100% pure
	float left_protect = smoothstep(0.32, 0.49, uv.x);
	float wl_y = 0.745;
	float right_margin = smoothstep(0.027, 0.106, 1.0 - uv.x + (pulp - 0.5) * 0.018);
	float scroll_margin = smoothstep(0.045, 0.20, uv.y) * right_margin
		* (1.0 - smoothstep(wl_y - 0.018, wl_y + 0.024, uv.y));
	float ink_bounds = left_protect * scroll_margin;
	// s.r = Pine-Soot Sumi (焦墨/浓墨), s.g = Huāqīng Indigo-Slate Wash (花青/烟黛), s.b = Clean Water / Mist Carve (留白清墨)
	float mist_carve = clamp(s.b, 0.0, 1.4) * ink_bounds;
	float pigment = s.r + s.g;
	float sumi = clamp(s.r + dark_ring * 0.30 + ridge * 0.21 - mist_carve * 0.16, 0.0, 1.5) * ink_bounds;
	float celadon = clamp(s.g + dark_ring * 0.12, 0.0, 1.4) * ink_bounds;
	float water_halo = smoothstep(0.02, 0.58, s.a) * (0.14 + 0.08 * pulp) * ink_bounds;

	// Dry-brush flying-white (飞白) modulation along fast-moving ink edges
	float speed = length(vel);
	float feibai = mix(1.0, smoothstep(0.24, 0.74, dry_brush), clamp(speed * 0.85, 0.0, 0.52) * (1.0 - smoothstep(0.45, 0.92, sumi)));

	// Pure Ming/Song Scholarly Sumi-e Palette (墨分五色: 清/淡/重/浓/焦 + 淡花青, ZERO yellow/oil!)
	vec3 c_water   = vec3(0.75, 0.77, 0.75);
	vec3 c_indigo  = (era_theme == 1) ? vec3(0.25, 0.34, 0.39) : ((era_theme == 2) ? vec3(0.18, 0.38, 0.43) : vec3(0.19, 0.30, 0.34));
	vec3 c_sumi_l  = vec3(0.44, 0.47, 0.48);
	vec3 c_sumi_m  = vec3(0.18, 0.21, 0.23);
	vec3 c_sumi_d  = vec3(0.055, 0.068, 0.080);

	// Paper-preserving wet-ink absorption (so Xuan paper grain softly breathes through translucent mid-tones!)
	float paper_grain_mod = 0.94 + 0.10 * pulp + 0.05 * (dry_brush - 0.5);

	// Stone shares the tint of the surrounding wash. Limit the displacement near
	// the arch so its roof and opening stay readable as the pigment passes.
	float wg_left_mask = smoothstep(0.38, 0.52, uv.x);
	float near_bank = smoothstep(0.53, 0.73, uv.y);
	vec2 gate_uv = uv + parallax * 0.65;
	float arch_focus = 1.0 - smoothstep(0.034, 0.165, abs(gate_uv.x - ARCH_CENTER.x));
	vec2 vel_shear = vel * mix(0.024, 0.004, max(near_bank, arch_focus));
	vec2 wg_uv = (gate_uv - GATE_ORIGIN - vel_shear) / GATE_SIZE;
	wg_uv += (vec2(dry_brush, pulp) - vec2(0.5)) * mix(0.022, 0.004, max(near_bank, arch_focus));
	vec3 wg = sample_watergate_ink(wg_uv);
	float emerge_t = smoothstep(0.22, 0.95, open_t);
	float wet_stone = smoothstep(0.08, 0.69, pigment + s.a * 0.22);
	float stone_fade = smoothstep(0.06, 0.77, wg_uv.y + (dry_brush - 0.5) * 0.20);
	float gate_bounds = wg_left_mask * right_margin * (1.0 - smoothstep(wl_y - 0.004, wl_y + 0.007, uv.y));
	float stone = wg.x * stone_fade * gate_bounds * emerge_t * (0.15 + 0.42 * wet_stone);

	col = mix(col, col * mix(vec3(1.0), c_water, 0.85), water_halo);
	float pigment_density = sumi + celadon * 0.63 + stone;
	float blue_ratio = (celadon * 0.63 + stone * 0.27) / max(pigment_density, 0.001);
	vec3 wash = mix(c_sumi_l, c_sumi_m, smoothstep(0.08, 0.65, pigment_density));
	wash = mix(wash, c_sumi_d, smoothstep(0.57, 1.45, pigment_density) * 0.72);
	wash = mix(wash, c_indigo, blue_ratio * 0.47);
	vec3 stone_tone = mix(c_sumi_l, mix(c_sumi_d, c_indigo, 0.40), clamp(wg.y * 0.94 + wg.z * 0.08, 0.0, 1.0));
	wash = mix(wash, stone_tone, stone * near_bank * 0.50) * paper_grain_mod;
	float wash_depth = mix(0.55, 0.87, smoothstep(0.20, 0.68, uv.y));
	float ink_alpha = smoothstep(0.01, 0.83, pigment_density) * wash_depth * feibai;
	col = mix(col, wash, ink_alpha);
	float mist_a = smoothstep(0.09, 0.70, mist_carve) * smoothstep(0.05, 0.42, pigment);
	mist_a *= (1.0 - smoothstep(0.30, 0.72, stone)) * (0.22 + 0.16 * ridge);
	col = mix(col, paper_hi, mist_a);

	// Let midtones through around the gate, then print back the stone detail.
	float gate_mist = arch_focus * smoothstep(0.39, 0.56, gate_uv.y) * gate_bounds * emerge_t;
	col = mix(col, mix(paper_hi, c_water, 0.38), gate_mist * (0.09 + 0.23 * ink_alpha));
	float stone_detail = 0.74 + 0.20 * dry_brush + 0.15 * wg.z;
	float arch_impression = mix(0.46 + 0.12 * wet_stone, 0.62, smoothstep(0.03, 0.36, wg_uv.y));
	float gate_impression = wg.x * gate_bounds * emerge_t * stone_detail;
	gate_impression *= mix(stone_fade * (0.15 + 0.08 * wet_stone), arch_impression, arch_focus);
	col = mix(col, stone_tone, gate_impression);

	// The existing cutout in the texture confines the lantern light to the arch.
	vec2 arch_center = ARCH_CENTER - parallax * 0.65;
	float arch_d = length((uv - arch_center) * vec2(aspect, 1.0));
	float flicker = 0.94 + 0.06 * sin(TIME * 2.1) * cos(TIME * 1.4);
	float opening = (1.0 - wg.x) * gate_bounds * (1.0 - smoothstep(0.014, 0.055, arch_d));
	float arch_glow = opening * emerge_t * (0.42 + 0.30 * exp(-arch_d * 40.0));
	vec3 lantern_col = (era_theme == 2) ? vec3(0.80, 0.91, 0.92) : vec3(0.97, 0.93, 0.85);
	col = mix(col, lantern_col, arch_glow * flicker);
	vec2 lamp_at = arch_center + vec2(-0.037, 0.020);
	float lamp_d = length((uv - lamp_at) * vec2(aspect, 1.0));
	float breath = 0.58 + 0.42 * sin(TIME * 0.83);
	float lamp_halo = exp(-lamp_d * lamp_d * 2100.0) * emerge_t * (0.075 + 0.065 * breath);
	col = mix(col, vec3(0.97, 0.76, 0.48), lamp_halo);

	// Closer ripples spread out and interrupt the reflection more strongly.
	float wl_span = smoothstep(0.36, 0.53, uv.x) * right_margin;
	if (uv.y > wl_y) {
		float dy = uv.y - wl_y;
		float depth = clamp(dy / 0.22, 0.0, 1.0);
		float river_span = wl_span * (1.0 - smoothstep(0.16, 0.225, dy)) * emerge_t;
		float current = fbm2(vec2(uv.x * 9.0 - TIME * 0.18, dy * 22.0 + TIME * 0.12));
		float perspective = 19.0 * dy / (0.32 + dy);
		float phase = perspective + current * 1.45 - TIME * 0.27;
		float wave = sin(phase * 6.283185);
		vec2 ripple_cells = vec2(uv.x * mix(38.0, 16.0, depth) + TIME * 0.28, perspective * 1.4);
		float broken = smoothstep(0.29, 0.75, fbm2(ripple_cells));
		float crest = smoothstep(0.63, 0.99, wave) * broken;
		float trough = smoothstep(0.10, 0.90, -wave) * broken;
		float rip_x = ((current - 0.5) * 0.065 + wave * 0.018) * smoothstep(0.0, 0.17, dy);
		vec2 refl_uv = vec2(uv.x + rip_x, wl_y - dy * 1.28);
		vec4 reflected_ink = texture(ink_sim_tex, clamp(refl_uv + parallax * 0.40, vec2(0.001), vec2(0.999)));
		vec3 reflected_gate = sample_watergate_ink((refl_uv - GATE_ORIGIN + parallax * 0.65) / GATE_SIZE);

		vec3 river_tint = mix(c_water, c_indigo, 0.30);
		float body = smoothstep(0.0, 0.013, dy) * mix(0.12, 0.19, current);
		col = mix(col, river_tint, river_span * (body + trough * 0.037));
		float reflected_pigment = reflected_ink.r + reflected_ink.g * 0.68;
		float reflection = smoothstep(0.04, 0.95, reflected_pigment * 0.76 + reflected_gate.x * (0.34 + reflected_gate.y * 0.39));
		float reflection_alpha = reflection * exp(-dy * 10.0) * (0.38 + 0.18 * trough - 0.22 * crest);
		col = mix(col, mix(c_sumi_m, c_indigo, 0.54), river_span * reflection_alpha);
		col = mix(col, paper_hi, river_span * crest * (0.035 + depth * 0.095));

		float contact = exp(-dy * 114.0) * reflected_gate.x * (0.24 + 0.12 * current);
		col = mix(col, c_sumi_m, contact * wl_span * emerge_t);
		float glint_x = (uv.x - arch_center.x + rip_x * 1.25) / mix(0.014, 0.034, depth);
		float glint = exp(-glint_x * glint_x) * crest * exp(-dy * 12.0);
		col = mix(col, lantern_col, glint * river_span * 0.62 * flicker);
	}

	// Keep the cinnabar engraving separate from the moving water.
	float wl_line = 1.0 - smoothstep(SCREEN_PIXEL_SIZE.y * 0.45, SCREEN_PIXEL_SIZE.y * 1.15, abs(uv.y - wl_y));
	vec3 cinnabar = vec3(0.68, 0.21, 0.15);
	float wl_reveal = smoothstep(0.30, 0.95, open_t);
	col = mix(col, cinnabar, wl_line * wl_span * wl_reveal * 0.54);

	for (int i = 0; i < 4; i++) {
		float tx = 0.48 + float(i) * 0.12;
		float tick = (1.0 - smoothstep(0.0004, 0.0011, abs(uv.x - tx))) * (1.0 - smoothstep(0.003, 0.007, abs(uv.y - wl_y)));
		col = mix(col, cinnabar, tick * wl_span * wl_reveal * 0.78);
	}

	// 5. Refined Gallery-Mount Inner Hairline Frame + Subtle Aged Scroll Corner Vignette
	float vig = smoothstep(0.46, 0.92, length((uv - vec2(0.5)) * vec2(1.10, 1.18)));
	col *= 1.0 - vig * 0.035;
	vec2 frame_d = abs(uv - vec2(0.5));
	float fx = 1.0 - smoothstep(SCREEN_PIXEL_SIZE.x * 0.6, SCREEN_PIXEL_SIZE.x * 1.6, abs(frame_d.x - 0.478));
	float fy = 1.0 - smoothstep(SCREEN_PIXEL_SIZE.y * 0.6, SCREEN_PIXEL_SIZE.y * 1.6, abs(frame_d.y - 0.456));
	float frame_mask = max(fx * step(frame_d.y, 0.457), fy * step(frame_d.x, 0.479));
	col = mix(col, c_sumi_m, frame_mask * 0.18);

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
