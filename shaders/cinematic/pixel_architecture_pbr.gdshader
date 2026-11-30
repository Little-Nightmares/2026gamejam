shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Procedural pixel-grained PBR architectural shader replacing untextured flat BoxMesh grayboxes.
// mat_mode: 0 = weathered modern concrete/terrazzo, 1 = future brushed titanium-alloy panels, 2 = ancient cedar timber/brick.
uniform vec4 base_color : source_color = vec4(0.55, 0.54, 0.50, 1.0);
uniform float mat_mode = 0.0;
uniform float pixel_density = 12.1569;
uniform float roughness_base = 0.82;
uniform float metallic_base = 0.0;
uniform float grime_strength = 0.28;

varying vec3 world_pos;
varying vec3 world_nrm;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Triplanar-style pixel coordinate locked to unified world pixel density (12.1569 px/m)
	vec3 an = abs(world_nrm);
	vec2 plane_uv = (an.y > 0.6) ? world_pos.xz : ((an.x > 0.6) ? world_pos.zy : world_pos.xy);
	vec2 px = floor(plane_uv * pixel_density);

	float n1 = hash21(px);
	float n2 = hash21(floor(px * 0.5) + vec2(19.3, 7.1));
	vec3 col = base_color.rgb;
	float rough = roughness_base;
	float metal = metallic_base;
	vec3 bump = vec3(0.0, 0.0, 1.0);

	if (mat_mode < 0.5) {
		// Modern weathered concrete / terrazzo: subtle pixel aggregate + vertical rain streak grime + panel seams
		float grain = (n1 - 0.5) * 0.08 + (n2 - 0.5) * 0.05;
		float streak = hash21(vec2(px.x, floor(px.y * 0.14))) * grime_strength;
		float seam_x = step(0.96, fract(plane_uv.x * 0.5));
		float seam_y = step(0.95, fract(plane_uv.y * 1.25));
		float seam = max(seam_x, seam_y);
		col = col * (1.0 + grain - streak * 0.28) * mix(1.0, 0.72, seam);
		rough = clamp(roughness_base + (n1 - 0.5) * 0.14 - streak * 0.12, 0.35, 0.96);
		bump = normalize(vec3((n1 - 0.5) * 0.26 - seam_x * 0.35, (n2 - 0.5) * 0.26 - seam_y * 0.35, 1.0));
	} else if (mat_mode < 1.5) {
		// Future brushed alloy / architectural composite: clean panel joints + fine horizontal brush + subtle sheen
		float brush = (hash21(vec2(floor(px.x * 0.35), px.y)) - 0.5) * 0.055;
		float seam_x = step(0.97, fract(plane_uv.x * 0.4));
		float seam_y = step(0.96, fract(plane_uv.y * 1.6));
		float seam = max(seam_x, seam_y);
		col = col * (1.0 + brush) * mix(1.0, 0.62, seam);
		rough = clamp(roughness_base * 0.62 + (n1 - 0.5) * 0.08 + seam * 0.25, 0.22, 0.78);
		metal = max(metallic_base, 0.32 * (1.0 - seam));
		bump = normalize(vec3(-seam_x * 0.42, (n2 - 0.5) * 0.12 - seam_y * 0.42, 1.0));
	} else {
		// Ancient weathered dark cedar timber / aged masonry: woodgrain bands + warm-dark crevices
		float wood = (hash21(vec2(floor(px.x * 0.2), px.y)) - 0.5) * 0.11;
		float plank = step(0.92, fract(plane_uv.y * 3.0));
		col = col * (1.0 + wood + (n1 - 0.5) * 0.06) * mix(1.0, 0.68, plank);
		rough = clamp(roughness_base + (n1 - 0.5) * 0.12, 0.58, 0.98);
		bump = normalize(vec3((n1 - 0.5) * 0.22, wood * 0.55 - plank * 0.45, 1.0));
	}

	// Edge bevel highlight on top faces (y-up) so slabs catch moonlight/sunset rims crisply
	float top_catch = smoothstep(0.6, 0.95, world_nrm.y);
	col = mix(col, col * 1.12, top_catch * 0.5);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = mix(0.32, 0.68, top_catch);
	NORMAL_MAP = bump * 0.5 + vec3(0.5);
	NORMAL_MAP_DEPTH = 0.75;
}
