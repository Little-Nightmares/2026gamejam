shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 stone : source_color = vec4(0.47, 0.48, 0.43, 1.0);
uniform vec4 seam : source_color = vec4(0.29, 0.31, 0.28, 1.0);
uniform vec4 moss : source_color = vec4(0.30, 0.33, 0.23, 1.0);

varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash(vec2 cell) {
	vec3 p = fract(cell.xyx * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec2 p) {
	vec2 c = floor(p);
	vec2 t = fract(p);
	t = t * t * (3.0 - 2.0 * t);
	return mix(mix(hash(c), hash(c + vec2(1, 0)), t.x), mix(hash(c + vec2(0, 1)), hash(c + 1.0), t.x), t.y);
}

void fragment() {
	vec2 p = floor(world_xz * 80.0) / 80.0;
	float row = floor(p.y / 0.58);
	vec2 slab = vec2(p.x / 1.04 + hash(vec2(row, 4.0)) * 0.91, p.y / 0.58);
	slab.x += (noise(p * vec2(2.7, 11.0)) - 0.5) * 0.13;
	slab.y += (noise(p * vec2(8.0, 2.2) + 18.0) - 0.5) * 0.085;
	vec2 cell = floor(slab);
	vec2 uv = fract(slab);
	vec2 border = min(uv, 1.0 - uv);
	float corner = max(0.0, 0.11 - min(border.x, border.y)) * 0.29;
	float joint = min(border.x * 1.04, border.y * 0.58) - corner;
	float block = smoothstep(0.008, 0.025, joint);
	float variation = 0.79 + hash(cell + 12.0) * 0.26;
	float structure = noise(p * vec2(15.0, 23.0)) * 0.12 + noise(p * 5.7) * 0.13;
	float grain = floor((structure + variation) * 16.0) / 16.0;
	vec3 color = mix(seam.rgb, stone.rgb * grain, block);
	float overgrowth = smoothstep(0.59, 0.80, noise(p * 2.25));
	color = mix(color, moss.rgb, overgrowth * (0.18 + (1.0 - block) * 0.46));
	float light_edge = (1.0 - smoothstep(0.032, 0.070, uv.y)) * block;
	color *= 1.0 + light_edge * 0.19;
	float patch = noise(p * vec2(1.35, 3.7) + 31.1);
	float damp = smoothstep(0.52, 0.78, patch) * (0.52 + 0.48 * smoothstep(1.1, 3.9, p.y));
	float puddle = smoothstep(0.61, 0.73, noise(p * vec2(0.93, 2.67) + 25.2));
	float wet = max(damp, puddle * smoothstep(0.1, 1.12, p.y));
	ALBEDO = color * mix(1.0, 0.66, wet);
	ROUGHNESS = mix(0.91, 0.23, wet);
	SPECULAR = mix(0.22, 0.42, wet);
}
