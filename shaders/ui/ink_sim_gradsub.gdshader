shader_type canvas_item;
render_mode unshaded;

// Pass 4: Subtract Pressure Gradient -> True Divergence-Free Incompressible Velocity Field!
uniform sampler2D vel_tex : filter_linear, repeat_disable;
uniform sampler2D pres_tex : filter_linear, repeat_disable;
uniform vec2 texel = vec2(0.0026041667, 0.0052083333); // 1/384, 1/192

float rpres(vec2 uv) {
	return (texture(pres_tex, clamp(uv, vec2(0.004), vec2(0.996))).r - 0.5) * 2.0;
}

void fragment() {
	vec2 uv = UV;
	vec2 v = (texture(vel_tex, uv).rg - vec2(0.5)) * 2.0;
	float pL = rpres(uv - vec2(texel.x, 0.0));
	float pR = rpres(uv + vec2(texel.x, 0.0));
	float pD = rpres(uv - vec2(0.0, texel.y));
	float pU = rpres(uv + vec2(0.0, texel.y));
	v -= vec2(pR - pL, pU - pD) * 0.65;
	v = clamp(v, vec2(-1.0), vec2(1.0));
	COLOR = vec4(v * 0.5 + vec2(0.5), 0.5, 1.0);
}
