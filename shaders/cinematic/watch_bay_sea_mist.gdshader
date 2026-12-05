shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/cinematic/pixel_cloud_field.gdshaderinc"

const int LIGHT_COUNT = 12;
uniform vec4 watch_emitters[LIGHT_COUNT];
uniform vec4 watch_tints[LIGHT_COUNT];
uniform float visual_time = 0.0;
uniform float watch_mist = 0.0;
uniform float watch_dawn = 0.0;
uniform float watch_gale = 0.0;
uniform float watch_blood_tide = 0.0;
uniform float watch_sky_flash = 0.0;
uniform float slice = 0.0;
uniform vec3 search_origin;
uniform vec3 search_heading = vec3(-1.0, -0.31, 0.0);
uniform float search_energy = 0.0;
varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	vec2 pixel = floor(SCREEN_UV * vec2(480.0,240.0));
	vec2 p = floor(world_point.xz * 11.0)/11.0;
	float drift = visual_time * (0.35 + watch_gale * 0.42);
	float vapor = warped_cloud(p * vec2(0.20,0.53) + vec2(-drift + slice*5.7,4.4 + slice*3.8), drift*0.38);
	float filament = warped_cloud(p * vec2(0.31,0.83) + vec2(-drift*0.7,5.7),slice+drift*0.4);
	float wisps = smoothstep(0.44,0.77,vapor*0.80 + filament*0.2 + pixel_bayer(pixel)*0.039);
	float rim = smoothstep(0.0,0.13,UV.x) * smoothstep(1.0,0.86,UV.x) * smoothstep(0.0,0.13,UV.y) * smoothstep(1.0,0.91,UV.y);
	float strand = 0.56 + 0.44 * sin((p.y + vapor * 2.1) * 0.94);
	vec3 moon = mix(vec3(0.18,0.31,0.46),vec3(0.23,0.30,0.34),watch_mist);
	moon = mix(moon,vec3(0.48,0.21,0.14),watch_blood_tide*0.64);
	moon = mix(moon,vec3(0.42,0.56,0.52),watch_dawn);
	vec3 lamp = vec3(0.0);
	for (int i=0;i<LIGHT_COUNT;i++) {
		vec4 source = watch_emitters[i];
		if (source.w <= 0.0) continue;
		vec2 offset = (p - source.xy) / max(0.85, source.z);
		lamp += watch_tints[i].rgb * source.w * exp(-3.0 * dot(offset,offset));
	}
	vec3 lit = lamp/(vec3(1.0)+lamp);
	vec3 offset = vec3(p.x, world_point.y, p.y) - search_origin;
	float reach = dot(offset, search_heading);
	float spread = length(offset - reach * search_heading);
	float beam = smoothstep(0.2, 2.5, reach) * (1.0-smoothstep(9.0, 17.0, reach));
	beam *= 1.0 - smoothstep(max(0.1,reach*0.08), max(0.6,reach*0.22), spread);
	beam *= search_energy * (0.62+0.38*filament);
	ALBEDO = moon + lit * 0.69 + vec3(0.84,0.61,0.33)*beam + vec3(0.41,0.61,0.83) * watch_sky_flash;
	ALPHA = clamp((wisps*strand+beam*0.75)*rim*(0.28+watch_mist*0.17+watch_gale*0.08+watch_sky_flash*0.08)*(1.0-watch_dawn*0.77),0.0,0.33);
}
