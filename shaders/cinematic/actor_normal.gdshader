shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D actor_tex : source_color, filter_nearest, repeat_disable;
uniform float flip_x = 0.0;
uniform float normal_depth = 0.92;
uniform float gray = 0.0;

float luma_of(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 uv = vec2(mix(UV.x, 1.0 - UV.x, flip_x), UV.y);
	vec4 src = texture(actor_tex, uv);
	ALPHA = src.a;
	ALPHA_SCISSOR_THRESHOLD = 0.48;

	ALBEDO = mix(src.rgb, vec3(0.35), gray);
	ROUGHNESS = 0.78;
	SPECULAR = 0.32;

	// Real-time cylindrical silhouette inflate + fine clothing fold relief.
	vec2 texel = 1.0 / vec2(textureSize(actor_tex, 0));
	float a_l1 = texture(actor_tex, clamp(uv - vec2(texel.x * 1.5, 0.0), vec2(0.0), vec2(1.0))).a;
	float a_l2 = texture(actor_tex, clamp(uv - vec2(texel.x * 3.5, 0.0), vec2(0.0), vec2(1.0))).a;
	float a_r1 = texture(actor_tex, clamp(uv + vec2(texel.x * 1.5, 0.0), vec2(0.0), vec2(1.0))).a;
	float a_r2 = texture(actor_tex, clamp(uv + vec2(texel.x * 3.5, 0.0), vec2(0.0), vec2(1.0))).a;
	float a_u1 = texture(actor_tex, clamp(uv - vec2(0.0, texel.y * 2.0), vec2(0.0), vec2(1.0))).a;
	float a_d1 = texture(actor_tex, clamp(uv + vec2(0.0, texel.y * 2.0), vec2(0.0), vec2(1.0))).a;

	float l_l = luma_of(texture(actor_tex, clamp(uv - vec2(texel.x, 0.0), vec2(0.0), vec2(1.0))).rgb);
	float l_r = luma_of(texture(actor_tex, clamp(uv + vec2(texel.x, 0.0), vec2(0.0), vec2(1.0))).rgb);
	float l_u = luma_of(texture(actor_tex, clamp(uv - vec2(0.0, texel.y), vec2(0.0), vec2(1.0))).rgb);
	float l_d = luma_of(texture(actor_tex, clamp(uv + vec2(0.0, texel.y), vec2(0.0), vec2(1.0))).rgb);

	// Account for flip_x so left/right world normal always matches facing direction.
	float dir_sign = mix(1.0, -1.0, flip_x);
	float nx = (((a_l1 + a_l2) - (a_r1 + a_r2)) * 0.42 + (l_l - l_r) * 1.15) * dir_sign;
	float ny = ((a_u1 - a_d1) * 0.48 + (l_u - l_d) * 1.05);
	vec3 n = normalize(vec3(nx, ny, 1.0));
	NORMAL_MAP = n * 0.5 + vec3(0.5);
	NORMAL_MAP_DEPTH = normal_depth * (1.0 - gray);
}
