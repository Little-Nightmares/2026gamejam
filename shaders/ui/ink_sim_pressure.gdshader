shader_type canvas_item;
render_mode unshaded;

// Pass 3: Pressure Poisson Jacobi Iteration (chained 4x per frame for true incompressible fluid plumes!)
uniform sampler2D prev_pres : filter_linear, repeat_disable;
uniform sampler2D div_tex : filter_linear, repeat_disable;
uniform vec2 texel = vec2(0.00390625, 0.0078125); // 1/256, 1/128
uniform float init_clear = 0.0;

float rpres(vec2 uv) {
	return (texture(prev_pres, clamp(uv, vec2(0.004), vec2(0.996))).r - 0.5) * 2.0;
}

void fragment() {
	if (init_clear > 0.5) {
		COLOR = vec4(0.5, 0.5, 0.5, 1.0);
	} else {
		vec2 uv = UV;
		float pL = rpres(uv - vec2(texel.x, 0.0));
		float pR = rpres(uv + vec2(texel.x, 0.0));
		float pD = rpres(uv - vec2(0.0, texel.y));
		float pU = rpres(uv + vec2(0.0, texel.y));
		float div = (texture(div_tex, uv).r - 0.5) * 2.0;
		float p = (pL + pR + pD + pU - div) * 0.25;
		COLOR = vec4(clamp(p * 0.5 + 0.5, 0.0, 1.0), 0.5, 0.5, 1.0);
	}
}
