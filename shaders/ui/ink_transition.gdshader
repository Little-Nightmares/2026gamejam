shader_type canvas_item;
render_mode unshaded;

uniform float progress : hint_range(0.0, 2.0) = 0.0;
uniform sampler2D cover_sheet : filter_linear, repeat_disable;
uniform sampler2D reveal_sheet : filter_linear, repeat_disable;
uniform vec4 cover_frames = vec4(-1.9, 5.4, 13.5, 22.0);
uniform vec4 reveal_frames = vec4(0.3, 5.3, 11.8, 19.5);
uniform vec2 flip_uv = vec2(0.0);
uniform vec2 flow_seed = vec2(0.0);

uniform vec4 dilute_ink : source_color = vec4(0.72, 0.70, 0.66, 1.0);
uniform vec4 mid_ink : source_color = vec4(0.34, 0.32, 0.30, 1.0);
uniform vec4 ink_pool : source_color = vec4(0.105, 0.101, 0.097, 1.0);

const float GRID = 5.0;

float hash21(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 19.19);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float sample_tile(sampler2D sheet, vec2 uv, float frame) {
	vec2 tile = vec2(mod(frame, GRID), floor(frame / GRID));
	vec2 tile_size = vec2(textureSize(sheet, 0)) / GRID;
	vec2 texel = mix(vec2(0.5), tile_size - 0.5, clamp(uv, vec2(0.0), vec2(1.0)));
	return texture(sheet, (tile * tile_size + texel) / (tile_size * GRID)).r;
}

float ink_density(sampler2D sheet, vec2 uv, float frame) {
	float index = clamp(frame, 0.0, 24.0);
	float left = floor(index);
	return 1.0 - mix(sample_tile(sheet, uv, left),
		sample_tile(sheet, uv, min(24.0, left + 1.0)), fract(index));
}

// A monotone curve through four frame positions, with shared tangents at the joins.
float clip_frame(vec4 knots, float t) {
	vec3 slopes = knots.yzw - knots.xyz;
	vec4 tangents = vec4(slopes.x, 2.0 * slopes.x * slopes.y / (slopes.x + slopes.y),
		2.0 * slopes.y * slopes.z / (slopes.y + slopes.z), slopes.z);
	float position = clamp(t, 0.0, 1.0) * 3.0;
	int segment = min(int(position), 2);
	float s = position - float(segment);
	float s2 = s * s;
	float s3 = s2 * s;
	return (2.0 * s3 - 3.0 * s2 + 1.0) * knots[segment]
		+ (s3 - 2.0 * s2 + s) * tangents[segment]
		+ (-2.0 * s3 + 3.0 * s2) * knots[segment + 1]
		+ (s3 - s2) * tangents[segment + 1];
}

// Blend a regularized square-root wicking curve and a slower pigment curve.
float capillary_time(float t, float permeability) {
	const float WET_START = 0.09;
	float start = sqrt(WET_START);
	float wick = (sqrt(t + WET_START) - start) / (sqrt(1.0 + WET_START) - start);
	float pigment = t * t * (1.30 - 0.30 * t);
	return mix(pigment, wick, mix(0.16, 0.94, permeability));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 pixels = uv / SCREEN_PIXEL_SIZE;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 field = uv * vec2(aspect, 1.0);
	float pooling = noise(field * 3.8 + flow_seed);
	float mottling = noise(field * 15.0 + flow_seed.yx);
	float fiber = hash21(floor(pixels * vec2(0.58, 0.85))) - 0.5;
	vec3 paper_bed = ink_pool.rgb * (0.86 + 0.23 * pooling + 0.09 * mottling) + fiber * 0.010;

	if (progress <= 0.0 || progress >= 2.0) {
		COLOR = vec4(0.0);
	} else if (progress == 1.0) {
		COLOR = vec4(paper_bed, 1.0);
	} else {
		bool covering = progress < 1.0;
		float t = covering ? progress : progress - 1.0;

		// Permeability varies along the paper fibers. The clocks agree only at each endpoint.
		float channels = noise(field * vec2(5.7, 2.9) + flow_seed.yx + 31.0);
		float permeability = smoothstep(0.23, 0.78, 0.71 * channels + 0.29 * pooling);
		float local_t = capillary_time(t, permeability);
		float spread = sin(local_t * 3.14159265);
		vec2 crop = min(vec2(aspect / 2.0, 2.0 / aspect), vec2(1.0));
		vec2 matte_uv = 0.5 + (uv - 0.5) * crop;
		matte_uv += spread * vec2((channels - 0.5) * 0.031, (mottling - 0.5) * 0.019);
		matte_uv = mix(matte_uv, 1.0 - matte_uv, flip_uv);

		float frame = clip_frame(covering ? cover_frames : reveal_frames, local_t);
		float lead = spread * mix(0.50, 2.15, permeability);
		float density;
		float ahead;
		if (covering) {
			density = ink_density(cover_sheet, matte_uv, frame);
			ahead = ink_density(cover_sheet, matte_uv, frame + lead);
		} else {
			density = ink_density(reveal_sheet, matte_uv, frame);
			ahead = ink_density(reveal_sheet, matte_uv, frame + lead);
		}

		// The faster aqueous edge is visible through the underlying scene.
		float wet_front = max(covering ? ahead - density : density - ahead, 0.0);
		float stain = covering ? max(density, 0.36 * ahead) : density;
		float dilute = smoothstep(0.025, 0.29, stain);
		float body = smoothstep(0.23, 0.76, density);
		float dense = smoothstep(0.58, 0.96, density);
		float opacity = 0.41 * dilute + 0.36 * body + 0.23 * dense;

		vec3 pale = dilute_ink.rgb * (0.92 + 0.15 * mottling);
		vec3 middle = mid_ink.rgb * (0.83 + 0.22 * pooling + 0.13 * mottling);
		vec3 pigment = mix(pale, middle, smoothstep(0.15, 0.47, density));
		pigment = mix(pigment, paper_bed, smoothstep(0.46, 0.90, density));
		float edge = wet_front * (1.0 - dense);
		pigment = mix(pigment, pale, edge * 0.36);
		pigment += fiber * mix(0.018, 0.008, dense);

		if (covering) {
			// Raise the first seed from its dense center, including clips that start mid-bloom.
			opacity *= smoothstep(-1.75, 0.35, frame + (density - 0.72) * 1.35);
			float seal = smoothstep(0.91, 0.998, t);
			pigment = mix(pigment, paper_bed, seal);
			opacity = mix(opacity, 1.0, seal);
		} else {
			float release = smoothstep(0.0, 0.085, t);
			pigment = mix(paper_bed, pigment, release);
			opacity = mix(1.0, opacity, release) * (1.0 - smoothstep(0.90, 1.0, t));
		}
		COLOR = vec4(pigment, opacity);
	}
}
