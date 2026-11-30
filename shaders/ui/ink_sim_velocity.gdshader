shader_type canvas_item;
render_mode unshaded;

// Pass 1: Incompressible Navier-Stokes Velocity Advection + Strong Vorticity Confinement + Dual Splat Force
uniform sampler2D prev_vel : filter_linear, repeat_disable;
uniform vec2 texel = vec2(0.0026041667, 0.0052083333); // 1/384, 1/192
uniform float dt = 0.016;
uniform float init_clear = 0.0;
uniform vec2 splat0_pos = vec2(-1.0, -1.0);
uniform vec2 splat0_vel = vec2(0.0, 0.0);
uniform float splat0_rad = 0.04;
uniform float splat0_str = 0.0;
uniform vec2 splat1_pos = vec2(-1.0, -1.0);
uniform vec2 splat1_vel = vec2(0.0, 0.0);
uniform float splat1_rad = 0.025;
uniform float splat1_str = 0.0;

vec2 rvel(vec2 uv) {
	return (texture(prev_vel, clamp(uv, vec2(0.003), vec2(0.997))).rg - vec2(0.5)) * 2.0;
}

float curl_at(vec2 uv) {
	float vR = rvel(uv + vec2(texel.x, 0.0)).y;
	float vL = rvel(uv - vec2(texel.x, 0.0)).y;
	float vU = rvel(uv + vec2(0.0, texel.y)).x;
	float vD = rvel(uv - vec2(0.0, texel.y)).x;
	return 0.5 * ((vR - vL) - (vU - vD));
}

void fragment() {
	if (init_clear > 0.5) {
		COLOR = vec4(0.5, 0.5, 0.5, 1.0);
	} else {
		vec2 uv = UV;
		float aspect = texel.y / texel.x;

		// 1. Semi-Lagrangian Advection
		vec2 vc = rvel(uv);
		vec2 back_uv = clamp(uv - vc * vec2(1.0 / aspect, 1.0) * dt * 0.68, vec2(0.003), vec2(0.997));
		vec2 v = rvel(back_uv);

		// 2. Strong Vorticity Confinement -> sharp curling mushroom plumes & marbling tendrils!
		float cC = curl_at(uv);
		float cL = abs(curl_at(uv - vec2(texel.x, 0.0)));
		float cR = abs(curl_at(uv + vec2(texel.x, 0.0)));
		float cD = abs(curl_at(uv - vec2(0.0, texel.y)));
		float cU = abs(curl_at(uv + vec2(0.0, texel.y)));
		vec2 grad = vec2(cR - cL, cU - cD);
		float glen = length(grad) + 0.0001;
		vec2 vort = vec2(grad.y, -grad.x) / glen * cC * 16.0;
		v += vort * dt;

		// Gentle viscous dissipation + calm cushion protecting left typography & seal (x < 0.36)
		float left_wall = smoothstep(0.26, 0.39, uv.x);
		float border = smoothstep(0.0, 0.03, uv.y) * smoothstep(0.0, 0.04, 1.0 - uv.y) * smoothstep(0.0, 0.025, 1.0 - uv.x);
		if (uv.x < 0.38 && v.x < 0.0) {
			v.x *= mix(0.15, 1.0, left_wall);
		}
		v *= 0.986 * mix(0.38, 1.0, left_wall) * border;

		// 3. Dual External Force Injection (Primary Splash + Secondary Jet/Droplet/Mouse)
		if (splat0_str > 0.001) {
			vec2 d0 = (uv - splat0_pos) * vec2(aspect, 1.0);
			float f0 = exp(-dot(d0, d0) / max(0.00012, splat0_rad * splat0_rad));
			v += splat0_vel * f0 * splat0_str;
		}
		if (splat1_str > 0.001) {
			vec2 d1 = (uv - splat1_pos) * vec2(aspect, 1.0);
			float f1 = exp(-dot(d1, d1) / max(0.00008, splat1_rad * splat1_rad));
			v += splat1_vel * f1 * splat1_str;
		}

		v = clamp(v, vec2(-1.0), vec2(1.0));
		COLOR = vec4(v * 0.5 + vec2(0.5), 0.5, 1.0);
	}
}
