shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

const float PPM = 12.1569;
uniform int finish_mode : hint_range(0, 5) = 0;
uniform vec4 base_tint : source_color = vec4(0.62, 0.66, 0.62, 1.0);
uniform vec4 aged_tint : source_color = vec4(0.26, 0.37, 0.33, 1.0);
uniform float footing = 0.0;
uniform float emission_gain = 0.31;

varying vec3 world_point;
varying vec3 world_normal;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float variation(vec2 p) {
	return fract(sin(dot(p,vec2(51.13,117.29)))*41171.713);
}

vec3 pixel_finish(vec2 p) {
	float grain = variation(p);
	float patina = variation(floor((p+vec2(5,2))/vec2(7,11)));
	float lightness = 0.85+0.10*grain+patina*0.095;
	float relief = 0.07*grain;
	if (finish_mode == 0) {
		float tie = step(0.96,grain)*step(0.58,patina);
		float seam = max(1.0-step(1.0,mod(p.x,29.0)),1.0-step(1.0,mod(p.y,18.0)));
		lightness -= tie*0.15+0.11*seam;
		relief += 0.15*grain-tie*0.16-seam*0.13;
	} else if (finish_mode == 1) {
		float fibre = variation(vec2(floor(p.x/12.0),p.y+floor(sin(p.x*0.13))));
		float joint = step(1.0,mod(p.y,5.0));
		lightness = (0.77+0.22*fibre+0.09*grain)*mix(0.61,1.0,joint);
		relief = 0.12*grain+0.15*joint;
	} else if (finish_mode == 2) {
		float brushed = variation(vec2(floor(p.x/16.0),p.y));
		lightness = 0.75+0.19*brushed+grain*0.09-patina*0.08;
		relief = 0.16*brushed+0.04*grain;
	} else if (finish_mode == 3) {
		lightness = 0.79+0.12*grain+0.085*patina;
		relief = 0.021*grain;
	} else if (finish_mode == 4) {
		lightness = 0.86+0.11*variation(floor(p/vec2(3,1)));
	} else {
		float seam = step(1.0,mod(p.x,6.0))*step(1.0,mod(p.y,11.0));
		lightness = (0.72+0.22*grain+0.12*patina)*mix(0.70,1.0,seam);
		relief = seam*0.19+grain*0.09;
	}
	return vec3(lightness,relief,patina);
}

vec3 triplanar(vec3 p, vec3 weights) {
	return pixel_finish(p.zy)*weights.x+pixel_finish(p.xz)*weights.y+pixel_finish(p.xy)*weights.z;
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 weights = pow(abs(n),vec3(5.0));
	weights /= dot(weights,vec3(1.0));
	vec3 p = floor(world_point*PPM);
	vec3 value = triplanar(p,weights);
	vec3 bumps = vec3(triplanar(p+vec3(1,0,0),weights).y,
		triplanar(p+vec3(0,1,0),weights).y,triplanar(p+vec3(0,0,1),weights).y)-vec3(value.y);
	bumps -= n*dot(n,bumps);
	NORMAL = normalize(mat3(VIEW_MATRIX)*(n-bumps*0.35));
	float damp = 1.0-smoothstep(0.0,1.15,world_point.y-footing+value.z*0.50);
	ALBEDO = mix(base_tint.rgb,aged_tint.rgb,clamp(value.z*0.20+damp*0.43,0.0,0.76))*value.x;
	ROUGHNESS = finish_mode == 3 ? 0.43 : (finish_mode == 2 ? 0.56 : 0.82)-damp*0.12;
	METALLIC = finish_mode == 2 ? 0.40 : 0.0;
	SPECULAR = finish_mode == 3 ? 0.33 : 0.24;
	EMISSION = base_tint.rgb*emission_gain*(0.76+value.x*0.24);
}
