shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform float pixels_per_meter : hint_range(6.0, 64.0) = 12.1569;
uniform int mat_mode : hint_range(0, 4) = 0;
uniform vec4 base_color : source_color = vec4(0.28, 0.34, 0.34, 1.0);
uniform vec4 accent_color : source_color = vec4(0.13, 0.20, 0.17, 1.0);
uniform float wet_origin = 0.0;
uniform float bay_wet_sheen : hint_range(0.0, 1.0) = 0.0;
uniform float mortar_strength : hint_range(0.0, 1.0) = 1.0;
uniform float fascia_height = 3.8;

varying vec3 world_point;
varying vec3 world_normal;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float grain(vec2 pixel) {
	return fract(sin(dot(pixel, vec2(127.1, 311.7))) * 43758.5453);
}

// Each projection returns brightness, relief, mineral/soot coverage, and roughness.
vec4 material_pixel(vec2 pixel, float height, bool horizontal_plane) {
	float fleck = grain(pixel);
	float patch = grain(floor(pixel / 4.0));
	if (mat_mode == 0) {
		// Low-frequency age and waterlines use the same snapped coordinates as the grout.
		float row = floor(pixel.y / 5.0);
		float row_shift = floor(grain(vec2(row, 1.0)) * 5.0);
		float end_chips = step(0.67, grain(floor(pixel / vec2(3.0, 2.0))));
		vec2 bond = vec2(pixel.x + mod(row, 2.0) * 7.0 + row_shift, pixel.y);
		vec2 unit = mod(bond, vec2(14.0, 5.0));
		float joint = min(step(1.0, unit.x), step(1.0, unit.y));
		float nicks = end_chips * max(step(13.0, unit.x), step(4.0, unit.y)) * joint;
		float cut = grain(floor(bond / vec2(14.0, 5.0)));
		float deposit = grain(floor((pixel + vec2(3.0, 5.0)) / vec2(9.0, 7.0)));
		float streak = grain(vec2(floor(pixel.x / 3.0), floor(pixel.y / 10.0)));
		float scale = step(0.68, deposit * 0.55 + patch * 0.33 + fleck * 0.12);
		float age = deposit * 0.13 + scale * 0.065 + streak * 0.055;
		float wet = 1.0 - smoothstep(0.08, 1.64, height - wet_origin + deposit * 0.63 - streak * 0.32);
		float moss = wet * (0.24 + 0.65 * smoothstep(0.23, 0.76, deposit * 0.62 + patch * 0.38));
		float chipped = (max(step(4.0, unit.y), step(13.0, unit.x)) * (0.40 + 0.60 * end_chips)) * joint;
		float grout = mix(1.0, 0.58 + 0.18 * wet, ((1.0 - joint) + nicks * 0.21) * mortar_strength);
		float lightness = (0.81 + 0.21 * cut + 0.17 * fleck - age + 0.11 * chipped * mortar_strength) * grout;
		float relief = 0.24 + 0.17 * fleck - 0.16 * scale - (1.0 - joint) * mortar_strength * 0.36;
		return vec4(lightness, relief, max(0.07 * streak, moss), mix(0.93, 0.66, wet));
	}
	if (mat_mode == 1) {
		float row = floor(pixel.y / 3.0);
		vec2 brick = vec2(pixel.x + mod(row, 2.0) * 4.0, pixel.y);
		float lost = step(0.81, patch * 0.68 + grain(floor(pixel / 9.0)) * 0.32);
		float mortar = min(step(1.0, mod(brick.x, 8.0)), step(1.0, mod(brick.y, 3.0)));
		float streak = grain(vec2(floor(pixel.x / 2.0), 5.0));
		float drip = (1.0 - smoothstep(0.05, 1.7, fascia_height - height + streak * 0.65)) * streak;
		return vec4(0.86 + 0.22 * patch + 0.13 * fleck - drip * 0.20 - lost * (1.0 - mortar) * 0.17,
			0.08 + 0.10 * fleck - lost * (1.0 - mortar) * 0.22, lost * 0.72, 0.92);
	}
	if (mat_mode == 2) {
		float warp = floor(sin(pixel.y * 0.09) * 1.2 + grain(floor(pixel / vec2(5.0, 14.0))));
		float fibre = grain(vec2(pixel.x + warp, floor(pixel.y / 15.0)));
		float mortise = step(0.82, fibre) * step(18.0, mod(pixel.y + floor(fibre * 17.0), 26.0));
		return vec4(0.70 + 0.36 * fibre + 0.13 * fleck - 0.25 * mortise,
			0.12 * fibre - 0.18 * mortise, 0.12 * patch, 0.83);
	}
	if (mat_mode == 3) {
		float roll = mod(pixel.x, 3.0);
		float lap = step(1.0, mod(pixel.y, 4.0));
		float crown = 1.0 - abs(roll - 1.0) * 0.85;
		float cap = horizontal_plane ? crown : max(crown, 0.35);
		return vec4(0.66 + 0.34 * cap + 0.11 * fleck + 0.11 * lap,
			0.40 * cap + 0.10 * lap, 0.09 * patch, 0.72 - 0.22 * cap);
	}
	float ember = grain(floor(pixel / 7.0));
	float crack = step(0.88, grain(vec2(pixel.x + floor(pixel.y / 3.0), floor(pixel.y / 5.0))));
	return vec4(0.56 + 0.50 * patch + 0.12 * fleck - 0.21 * crack,
		0.13 * fleck - crack * 0.25, smoothstep(0.3, 1.5, height - wet_origin) * ember, 0.86 + 0.12 * crack);
}

vec4 triplanar_pixel(vec3 pixel, vec3 weight) {
	float height = (pixel.y + 0.5) / pixels_per_meter;
	return material_pixel(pixel.zy, height, false) * weight.x
		+ material_pixel(pixel.xz, height, true) * weight.y
		+ material_pixel(pixel.xy, height, false) * weight.z;
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 weight = pow(abs(n), vec3(5.0));
	weight /= dot(weight, vec3(1.0));
	vec3 pixel = floor(world_point * pixels_per_meter);
	vec4 sample_pixel = triplanar_pixel(pixel, weight);
	vec3 relief = vec3(
		triplanar_pixel(pixel + vec3(1, 0, 0), weight).y,
		triplanar_pixel(pixel + vec3(0, 1, 0), weight).y,
		triplanar_pixel(pixel + vec3(0, 0, 1), weight).y) - vec3(sample_pixel.y);
	relief -= n * dot(n, relief);
	NORMAL = normalize(mat3(VIEW_MATRIX) * (n - relief * 0.48));
	ALBEDO = mix(base_color.rgb, accent_color.rgb, sample_pixel.z) * sample_pixel.x;
	float tide_wet = (1.0 - smoothstep(0.30, 1.52, world_point.y - wet_origin)) * bay_wet_sheen;
	ALBEDO *= 1.0 - tide_wet * 0.07;
	ROUGHNESS = mix(sample_pixel.w, max(0.29, sample_pixel.w - 0.27), tide_wet);
	SPECULAR = mat_mode == 3 ? 0.33 : 0.23 + tide_wet * 0.19;
	AO = clamp(0.82 + sample_pixel.y * 0.28, 0.60, 1.0);
}
