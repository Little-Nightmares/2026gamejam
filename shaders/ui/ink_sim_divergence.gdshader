shader_type canvas_item;
render_mode unshaded;

// Pass 2: Divergence of intermediate velocity field (256x128)
uniform sampler2D vel_tex : filter_linear, repeat_disable;
uniform vec2 texel = vec2(0.00390625, 0.0078125); // 1/256, 1/128

vec2 rvel(vec2 uv) {
	return (texture(vel_tex, clamp(uv, vec2(0.004), vec2(0.996))).rg - vec2(0.5)) * 2.0;
}

void fragment() {
	vec2 uv = UV;
	float vR = rvel(uv + vec2(texel.x, 0.0)).x;
	float vL = rvel(uv - vec2(texel.x, 0.0)).x;
	float vU = rvel(uv + vec2(0.0, texel.y)).y;
	float vD = rvel(uv - vec2(0.0, texel.y)).y;
	float div = 0.5 * ((vR - vL) + (vU - vD));
	COLOR = vec4(clamp(div * 0.5 + 0.5, 0.0, 1.0), 0.5, 0.5, 1.0);
}
