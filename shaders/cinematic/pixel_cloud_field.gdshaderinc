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

float pixel_bayer(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.0));
	const float order[16] = float[16](0.0,8.0,2.0,10.0,12.0,4.0,14.0,6.0,3.0,11.0,1.0,9.0,15.0,7.0,13.0,5.0);
	return (order[q.y * 4 + q.x] + 0.5) / 16.0 - 0.5;
}

float warped_cloud(vec2 point, float time_offset) {
	vec2 curl = vec2(
		cloud_noise(point * 0.68 + vec2(1.7, -time_offset)),
		cloud_noise(point * 0.71 + vec2(time_offset * 0.4, 9.2))
	);
	return fbm(point + (curl - 0.5) * vec2(1.9, 1.35));
}
