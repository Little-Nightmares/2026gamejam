shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

const float PPM = 12.1569;
uniform int finish_mode : hint_range(0, 5) = 0;
uniform vec4 base_tint : source_color = vec4(0.55, 0.53, 0.49, 1.0);
uniform vec4 patina_tint : source_color = vec4(0.25, 0.29, 0.26, 1.0);
uniform float brick_pitch = 6.0;
uniform float foot_level = 0.0;
uniform float light_leak = 0.0;

varying vec3 world_point;
varying vec3 world_normal;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float noise_cell(vec2 p) {
	return fract(sin(dot(p,vec2(51.23,117.71)))*41217.15);
}

vec3 finish_at(vec2 p) {
	float grain = noise_cell(p);
	float stains = noise_cell(floor((p+vec2(2.0,5.0))/vec2(5.0,8.0)));
	float seam = 1.0;
	float relief = 0.12*grain;
	float brightness = 0.79 + 0.18*grain + 0.09*stains;
	if (finish_mode == 0) {
		float grit = step(0.77,grain) + step(0.83,stains)*0.25;
		brightness += grit*0.14 - 0.13*noise_cell(floor(p/11.0));
		relief += grit*0.16;
	} else if (finish_mode == 1) {
		float course = floor(p.y/4.0);
		vec2 brick = vec2(p.x+mod(course,2.0)*brick_pitch*0.5,p.y);
		vec2 piece = mod(brick,vec2(brick_pitch,4.0));
		seam = min(step(1.0,piece.x),step(1.0,piece.y));
		brightness = (0.80 + 0.25*noise_cell(floor(brick/vec2(brick_pitch,4.0))) + grain*0.11)*mix(0.49,1.0,seam);
		relief = seam*(0.31-0.11*step(3.0,piece.y)+0.08*grain);
	} else if (finish_mode == 2) {
		seam = min(step(1.0,mod(p.y,17.0)),step(1.0,mod(p.x,37.0)));
		float blowhole = step(0.965,grain);
		brightness = brightness*mix(0.74,1.0,seam) - blowhole*0.13;
		relief += seam*0.14-blowhole*0.16;
	} else if (finish_mode == 3 || finish_mode == 5) {
		float flute = mod(p.x,finish_mode == 3 ? 4.0 : 6.0);
		float lap = step(1.0,mod(p.y,14.0));
		float rust = step(0.70,stains)*noise_cell(vec2(p.x,floor(p.y/9.0)));
		brightness = (0.74 + 0.14*grain + 0.14*step(2.0,flute))*mix(0.75,1.0,lap)-rust*0.16;
		relief = (0.05+0.20*step(2.0,flute))*lap;
	} else {
		float lost_silver = noise_cell(floor(p/9.0))*0.22;
		brightness = 0.67 + 0.17*grain + 0.11*step(0.73,stains) - lost_silver;
		relief = 0.018*grain;
	}
	return vec3(brightness, relief, stains);
}

vec3 triplanar_finish(vec3 p, vec3 weights) {
	return finish_at(p.zy)*weights.x + finish_at(p.xz)*weights.y + finish_at(p.xy)*weights.z;
}

void fragment() {
	vec3 normal = normalize(world_normal);
	vec3 weight = pow(abs(normal), vec3(6.0));
	weight /= dot(weight,vec3(1.0));
	vec3 snapped = floor(world_point * PPM);
	vec3 sample_value = triplanar_finish(snapped,weight);
	vec3 relief = vec3(triplanar_finish(snapped+vec3(1,0,0),weight).y,
		triplanar_finish(snapped+vec3(0,1,0),weight).y,
		triplanar_finish(snapped+vec3(0,0,1),weight).y)-sample_value.y;
	relief -= normal*dot(normal,relief);
	NORMAL = normalize(mat3(VIEW_MATRIX)*(normal-relief*0.38));
	float wet = 1.0-smoothstep(0.05,1.5,world_point.y-foot_level+sample_value.z*0.48);
	float runoff = noise_cell(vec2(floor(snapped.x/3.0),floor(snapped.z/3.0)))*0.18;
	ALBEDO = mix(base_tint.rgb,patina_tint.rgb,clamp(wet*0.52+runoff+sample_value.z*0.18,0.0,0.79))*sample_value.x;
	ROUGHNESS = finish_mode == 4 ? 0.28 + sample_value.z*0.12 : (finish_mode == 3 ? 0.53 : 0.83)-wet*0.13;
	METALLIC = finish_mode == 3 ? 0.36 : (finish_mode == 4 ? 0.16 : 0.0);
	SPECULAR = finish_mode == 4 ? 0.50 : 0.24;
	EMISSION = base_tint.rgb*light_leak*(0.73+0.27*sample_value.z);
	AO = clamp(0.79+sample_value.y*0.32,0.63,1.0);
}
