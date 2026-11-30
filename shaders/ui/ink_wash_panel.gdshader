shader_type canvas_item;

// Organic ink-wash & splatter reveal shader for UI panels, dialogue, and bubbles.
uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform vec4 ink_color : source_color = vec4(0.028, 0.042, 0.054, 0.88);
uniform vec4 rim_color : source_color = vec4(0.86, 0.72, 0.48, 0.22);
uniform vec2 box_aspect = vec2(3.5, 1.0);
uniform float edge_softness : hint_range(0.02, 0.30) = 0.11;
uniform float splatter_strength : hint_range(0.0, 1.0) = 0.72;
uniform float seed = 1.0;
uniform vec2 origin = vec2(0.5, 0.5);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7) + seed * 19.37);
	p += dot(p, p + 43.21);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.52;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 5; i++) {
		v += amp * noise(p);
		p = rot * p * 2.08 + vec2(9.7, 6.3);
		amp *= 0.48;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	vec2 p = uv * box_aspect;

	// Multi-scale ink bleed + fibrous Xuan-paper diffusion
	float n_macro = fbm(p * 1.45 + vec2(seed * 2.3, seed * 1.1));
	float n_mid = fbm(p * 4.2 + vec2(5.1, seed * 3.7));
	float n_fiber = fbm(p * 13.5 + vec2(n_macro * 1.8));
	float grain = noise(p * 32.0);

	// Soft oval-rect distance inside control bounds (generous margin so ink never clips at quad edge)
	vec2 centered = (uv - 0.5) * 2.0;
	vec2 q = abs(centered) - vec2(0.76, 0.68);
	float box_sdf = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);

	// Organic brushstroke irregularity along edges (horizontal ink drag + vertical bleed)
	float brush_drag = (n_macro - 0.5) * 0.34 + (n_mid - 0.5) * 0.16 + (n_fiber - 0.5) * 0.06;
	float ink_field = -box_sdf + brush_drag;

	// Resting ink-wash silhouette with soft feathered wet bleed
	float rest_body = smoothstep(-0.04, 0.06 + edge_softness, ink_field);
	float rest_halo = smoothstep(-0.14, 0.04, ink_field) * 0.32 * n_mid;

	// Ink-splatter droplets scattered organically around the outer fringe
	float drop_cell = noise(p * 9.5 + vec2(n_macro * 2.6, n_mid * 1.9));
	float drop_micro = noise(p * 21.0 + vec2(3.4, seed * 7.1));
	float fringe = smoothstep(-0.22, -0.02, ink_field) * (1.0 - smoothstep(0.02, 0.18, ink_field));
	float droplets = smoothstep(0.76 - splatter_strength * 0.10, 0.84 - splatter_strength * 0.08, drop_cell) * fringe * 0.85;
	droplets += smoothstep(0.84, 0.90, drop_micro) * fringe * 0.65;

	// Reveal expansion from origin like ink blooming & splattering outward
	vec2 d_orig = (uv - origin) * vec2(1.0, 1.15);
	float radial = length(d_orig) / 1.05;
	float flow = radial - (n_macro - 0.45) * 0.52 - (n_mid - 0.5) * 0.24 * splatter_strength;
	float front = mix(-0.35, 1.32, reveal);
	float spread = 1.0 - smoothstep(front - 0.16, front + 0.04, flow);

	// Extra active splatter sparks right along the advancing ink front during unfold
	float front_ring = exp(-pow((flow - front + 0.04) * 7.0, 2.0)) * (1.0 - smoothstep(0.90, 1.0, reveal));
	float active_sparks = smoothstep(0.70, 0.82, drop_cell) * front_ring * 0.95;

	float shape = clamp(max(max(rest_body, rest_halo) * spread, max(droplets * spread, active_sparks)), 0.0, 1.0);
	// Fade out cleanly right at the quad boundary so no hard clip line ever appears
	vec2 quad_fade = smoothstep(vec2(0.0), vec2(0.035), uv) * smoothstep(vec2(0.0), vec2(0.035), 1.0 - uv);
	shape *= quad_fade.x * quad_fade.y;

	// Rich ink-wash internal tonal pooling (darker wet rim, subtle warm lantern wash near center)
	vec3 col = ink_color.rgb;
	col *= 0.88 + 0.20 * n_macro + 0.05 * (grain - 0.5);
	float wet_edge = smoothstep(-0.02, 0.08, ink_field) * (1.0 - smoothstep(0.08, 0.26, ink_field));
	col = mix(col, col * 0.58, wet_edge * 0.65);

	// Very faint warm lantern-gold ink sheen softly woven into the inner wash (no hard box outline!)
	float inner_warmth = smoothstep(0.10, 0.45, ink_field) * (0.35 + 0.65 * n_mid);
	col = mix(col, mix(col, rim_color.rgb, 0.14), inner_warmth * rim_color.a);

	// Darker wet advancing front while unfolding
	col = mix(col, col * 0.45, front_ring * 0.55);

	COLOR = vec4(col, shape * ink_color.a);
}
