shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D actor_tex : source_color, filter_nearest, repeat_disable;
uniform sampler2D actor_normal : hint_normal, filter_nearest, repeat_disable;
uniform float has_normal_map = 0.0;
uniform float flip_x = 0.0;
uniform float normal_depth = 0.92;
uniform float gray = 0.0;
uniform vec4 rim_tint : source_color = vec4(0.62, 0.78, 0.92, 1.0);
uniform float rim_strength = 0.42;

float luma_of(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	// Sprite3D.flip_h already flips UV cleanly inside the AtlasTexture cell; NEVER do 1.0 - UV.x on an atlas!
	vec2 uv = UV;
	vec4 src = texture(actor_tex, uv);
	ALPHA = src.a;
	ALPHA_SCISSOR_THRESHOLD = 0.48;

	ALBEDO = mix(src.rgb, vec3(0.35), gray);
	ROUGHNESS = 0.72;
	SPECULAR = 0.38;

	// Real-time silhouette edge rim light (REPLACED / The Last Night pop-out separation)
	vec2 texel = 1.0 / vec2(textureSize(actor_tex, 0));
	float a_l1 = texture(actor_tex, clamp(uv - vec2(texel.x * 1.5, 0.0), vec2(0.0), vec2(1.0))).a;
	float a_l2 = texture(actor_tex, clamp(uv - vec2(texel.x * 3.5, 0.0), vec2(0.0), vec2(1.0))).a;
	float a_r1 = texture(actor_tex, clamp(uv + vec2(texel.x * 1.5, 0.0), vec2(0.0), vec2(1.0))).a;
	float a_r2 = texture(actor_tex, clamp(uv + vec2(texel.x * 3.5, 0.0), vec2(0.0), vec2(1.0))).a;
	float a_u1 = texture(actor_tex, clamp(uv - vec2(0.0, texel.y * 2.0), vec2(0.0), vec2(1.0))).a;
	float a_d1 = texture(actor_tex, clamp(uv + vec2(0.0, texel.y * 2.0), vec2(0.0), vec2(1.0))).a;

	float edge_top = clamp(src.a - a_u1, 0.0, 1.0);
	float edge_side = clamp(src.a - min(a_l1, a_r1), 0.0, 1.0);
	float rim_mask = clamp(edge_top * 0.92 + edge_side * 0.35, 0.0, 1.0) * (1.0 - gray);
	EMISSION = rim_tint.rgb * rim_mask * rim_strength * 0.48;

	if (has_normal_map > 0.5) {
		vec3 nm = texture(actor_normal, uv).rgb;
		if (flip_x > 0.5) {
			nm.r = 1.0 - nm.r;
		}
		NORMAL_MAP = nm;
		NORMAL_MAP_DEPTH = normal_depth * (1.0 - gray);
	} else {
		float l_l = luma_of(texture(actor_tex, clamp(uv - vec2(texel.x, 0.0), vec2(0.0), vec2(1.0))).rgb);
		float l_r = luma_of(texture(actor_tex, clamp(uv + vec2(texel.x, 0.0), vec2(0.0), vec2(1.0))).rgb);
		float l_u = luma_of(texture(actor_tex, clamp(uv - vec2(0.0, texel.y), vec2(0.0), vec2(1.0))).rgb);
		float l_d = luma_of(texture(actor_tex, clamp(uv + vec2(0.0, texel.y), vec2(0.0), vec2(1.0))).rgb);

		float dir_sign = mix(1.0, -1.0, flip_x);
		float nx = (((a_l1 + a_l2) - (a_r1 + a_r2)) * 0.42 + (l_l - l_r) * 1.15) * dir_sign;
		float ny = ((a_u1 - a_d1) * 0.48 + (l_u - l_d) * 1.05);
		vec3 n = normalize(vec3(nx, ny, 1.0));
		NORMAL_MAP = n * 0.5 + vec3(0.5);
		NORMAL_MAP_DEPTH = normal_depth * (1.0 - gray);
	}
}
