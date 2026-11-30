shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

// Era-aware living cinema pixel sky (drifting layered pixel clouds with lit undersides, moon/stars/dusk glow).
uniform vec4 horizon : source_color = vec4(0.58, 0.41, 0.34, 1.0);
uniform vec4 zenith : source_color = vec4(0.14, 0.25, 0.38, 1.0);
uniform float haze = 0.24;
uniform float era_mode = 0.0; // 0 = Ancient Night, 1 = Modern Golden-Blue Dusk, 2 = Future Eco Twilight
uniform bool ancient_crisis = false;
uniform float watch_blood_tide = 0.0;
uniform float watch_sky_flash = 0.0;
uniform float visual_time = 0.0;

float cloud_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 s = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(cloud_hash(cell), cloud_hash(cell + vec2(1.0, 0.0)), s.x),
		mix(cloud_hash(cell + vec2(0.0, 1.0)), cloud_hash(cell + vec2(1.0)), s.x), s.y);
}

float fbm(vec2 p) {
	return 0.55 * cloud_noise(p) + 0.30 * cloud_noise(p * 2.15 + vec2(3.1, 1.7)) + 0.15 * cloud_noise(p * 4.7 + vec2(7.3, 4.2));
}

void fragment() {
	vec2 grid = vec2(420.0, 192.0);
	vec2 suv = floor(UV * grid) / grid;
	// UV.y goes 0 (top/zenith) -> 1 (bottom/horizon)
	float h = smoothstep(0.04, 0.84, suv.y);
	vec3 sky = mix(zenith.rgb, horizon.rgb, pow(h, 1.15));

	// Subtle twilight / moon atmospheric horizon glow band
	float hor_glow = exp(-pow((suv.y - 0.72) * 5.2, 2.0));
	if (era_mode > 0.5 && era_mode < 1.5) {
		// Modern golden-apricot sunset glow
		sky += vec3(0.32, 0.14, 0.06) * hor_glow * 0.65;
	} else if (era_mode >= 1.5) {
		// Future distant eco-city cyan-teal horizon bloom
		sky += vec3(0.05, 0.20, 0.26) * hor_glow * 0.55;
	} else {
		// Ancient silver-blue moonlight horizon mist
		sky += vec3(0.08, 0.13, 0.19) * hor_glow * 0.30;
	}

	// Fine crisp pinpoint stars in upper night sky (Ancient & Future only, never overpowering)
	if (era_mode < 0.5 || era_mode >= 1.5) {
		vec2 star_cell = floor(UV * vec2(680.0, 320.0));
		float sh = cloud_hash(star_cell);
		if (sh > 0.9975 && suv.y < 0.44) {
			float twinkle = 0.50 + 0.50 * sin(visual_time * (1.8 + fract(sh * 91.0) * 2.5) + sh * 40.0);
			float star_fade = smoothstep(0.44, 0.12, suv.y);
			sky += vec3(0.75, 0.85, 0.98) * twinkle * star_fade * 0.42;
		}
	}

	// Soft celestial glow disc (Moon in Ancient, low Sunset Glow in Modern)
	vec2 body_pos = (era_mode > 0.5 && era_mode < 1.5) ? vec2(0.74, 0.56) : (ancient_crisis ? vec2(0.70, 0.34) : vec2(0.28, 0.24));
	vec2 bd = (suv - body_pos) * vec2(2.2, 1.0);
	float bdist = length(bd);
	if (era_mode < 0.5) {
		// Moon disc + soft halo
		float moon_halo = exp(-bdist * 9.0) * 0.17;
		float moon_disc = 1.0 - smoothstep(0.018, 0.026, bdist);
		sky += vec3(0.55, 0.72, 0.90) * moon_halo + vec3(0.86, 0.92, 0.98) * moon_disc * 0.72;
	} else if (era_mode < 1.5) {
		// Warm sunset glow
		float sun_halo = exp(-bdist * 3.8) * 0.34;
		sky += vec3(0.95, 0.56, 0.28) * sun_halo;
	}

	// Layered slow-drifting pixel cloud bands with lit undersides & cool shaded tops
	float drift = visual_time * 0.008;
	if (era_mode < 0.5) {
		// Broad night wisps share the sky hue and stay soft near the moon.
		vec2 wind_uv = UV * vec2(4.0, 14.5) + vec2(8.2 + drift, 13.8);
		float wisp = cloud_noise(wind_uv) * 0.82 + cloud_noise(wind_uv * 1.73) * 0.18;
		float veil = smoothstep(0.35, 0.79, wisp) * smoothstep(0.12, 0.50, UV.y)
			* (1.0 - smoothstep(0.59, 0.89, UV.y)) * smoothstep(0.024, 0.12, bdist);
		sky += veil * vec3(0.022, 0.037, 0.057);
	} else {
		vec2 cp1 = suv * vec2(7.0, 18.0) + vec2(8.2 + drift, 13.8);
		vec2 cp2 = suv * vec2(12.0, 28.0) + vec2(21.4 + drift * 1.6, 5.2);
		float c1 = fbm(cp1);
		float c1_below = fbm(cp1 + vec2(0.0, 0.22));
		float c2 = fbm(cp2);

		float band_mask = smoothstep(0.14, 0.42, suv.y) * smoothstep(0.86, 0.56, suv.y);
		float cloud1 = smoothstep(0.46, 0.70, c1) * band_mask;
		float cloud2 = smoothstep(0.52, 0.76, c2) * band_mask * 0.65;
		// Underside rim where cloud sits above clearer air
		float rim_under = clamp(c1 - c1_below, 0.0, 0.35) * 3.2 * cloud1;

		vec3 cloud_dark = zenith.rgb * 0.72;
		vec3 cloud_lit = era_mode < 1.5 ? vec3(0.92, 0.58, 0.38) : vec3(0.32, 0.58, 0.68);

		vec3 c_col = mix(cloud_dark, cloud_lit, clamp(0.35 + rim_under, 0.0, 1.0));
		float c_alpha = clamp((cloud1 * 0.58 + cloud2 * 0.32) * max(0.32, haze * 1.45), 0.0, 0.72);
		sky = mix(sky, c_col, c_alpha);
	}

	sky = mix(sky, sky * vec3(1.68, 0.68, 0.53) + vec3(0.17, 0.029, 0.025), watch_blood_tide);
	sky += vec3(0.25, 0.65, 0.82) * watch_sky_flash * (0.40 + 0.47 * hor_glow);
	ALBEDO = clamp(sky, vec3(0.0), vec3(1.0));
}
