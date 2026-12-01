shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never;

#include "res://shaders/cinematic/pixel_cloud_field.gdshaderinc"

uniform float watch_blood_tide = 0.0;
uniform float watch_sky_flash = 0.0;
uniform float watch_sheet = 0.0;
uniform float watch_flash_x = 0.38;
uniform float visual_time = 0.0;
uniform float watch_mist = 0.0;
uniform float watch_dawn = 0.0;
uniform float watch_gale = 0.0;
uniform float watch_cloud = 0.0;

float ridge(float x, float phase) {
	return sin(x * 20.0 + phase) * 0.55 + sin(x * 44.0 + phase * 2.0) * 0.22 + sin(x * 68.0 + phase) * 0.10;
}

vec3 cloud_layer(vec3 sky, vec2 p, vec2 stretch, float layer, float time, float moisture, float moonlight, float flash, float grain) {
	vec2 q = p * stretch + vec2(4.3 + layer * 8.37 + time * (0.16 + layer * 0.13), 11.7 + layer * 4.2);
	float billow = warped_cloud(q, time * 0.36);
	float belt = exp(-pow((p.y - (0.21 + layer * 0.27)) / (0.25 + layer * 0.032 + moisture * 0.19), 2.0));
	float mass = billow * 0.72 + belt * 0.32;
	float coverage = smoothstep(0.54 - moisture * 0.13, 0.75 - moisture * 0.10, mass + grain * 0.055);
	float rim = clamp((billow - warped_cloud(q + vec2(-0.09, -0.29), time * 0.36)) * 3.4 + 0.25 + moonlight * 0.17, 0.0, 1.0);
	float tone = rim + grain * 0.14;
	vec3 belly = vec3(0.020,0.038,0.073);
	vec3 body = vec3(0.102,0.144,0.206);
	vec3 crest = vec3(0.26,0.37,0.49);
	vec3 cloud = tone>0.59 ? crest : (tone>0.33 ? body : belly);
	cloud = mix(cloud, cloud * vec3(1.65,0.62,0.51), watch_blood_tide * 0.75);
	cloud = mix(cloud, cloud + vec3(0.19,0.20,0.127), watch_dawn * 0.72);
	cloud += vec3(0.25,0.39,0.54) * (moonlight * rim * 0.36 + flash * (0.34 + 0.66 * rim));
	return mix(sky, cloud, coverage * (0.45 + layer * 0.13 + moisture * 0.15));
}

void fragment() {
	vec2 grid = vec2(480.0, 240.0);
	vec2 cell = floor(SCREEN_UV * grid);
	vec2 p = (cell + 0.5) / grid;
	float grain = pixel_bayer(cell);
	vec2 sky_p = vec2(p.x, p.y / 0.18);
	float air = exp(-pow((p.y - 0.139) / 0.054, 2.0));
	float moisture = clamp(watch_cloud * 0.68 + watch_gale * 0.38 + watch_mist * 0.14, 0.0, 1.0) * (1.0 - watch_dawn * 0.90);
	vec3 sky = mix(vec3(0.017,0.026,0.058), vec3(0.070,0.113,0.169), clamp(sky_p.y,0.0,1.0));
	sky = mix(sky, vec3(0.11,0.062,0.070) + vec3(0.084,0.014,0.011) * air, watch_blood_tide * 0.78);
	sky = mix(sky, vec3(0.08,0.21,0.25) + vec3(0.27,0.17,0.038) * air, watch_dawn);
	vec2 moon = (p - vec2(0.206, 0.054)) * vec2(2.0,1.0);
	float radius = mix(0.024,0.034,watch_blood_tide);
	float distance = length(moon);
	float moonlight = 1.0 - smoothstep(radius,0.115,distance);
	float flash = max(watch_sheet * (0.22 + 0.78 * exp(-pow((p.x - watch_flash_x) * 4.6, 2.0))), watch_sky_flash * 0.75);
	float flow = visual_time * (0.31 + moisture * 0.97);
	sky = cloud_layer(sky,sky_p,vec2(3.8,4.3),0.0,flow,moisture,moonlight,flash,grain);
	float lunar_disc = 1.0 - step(radius + grain * 0.003, distance);
	vec3 lunar_color = mix(vec3(0.88,0.96,1.0),vec3(1.00,0.34,0.13),watch_blood_tide);
	sky += lunar_color * (moonlight * moonlight * 0.19 + lunar_disc * (0.59 + 0.07 * step(0.0,sin(p.x*750.0)*cos(p.y*385.0)))) * (1.0 - watch_dawn*0.80);
	sky = cloud_layer(sky,sky_p,vec2(6.9,4.1),1.0,flow,moisture,moonlight,flash,grain);
	sky = cloud_layer(sky,sky_p,vec2(12.0,5.6),2.0,flow,moisture,moonlight*0.35,flash,grain);
	float far = 0.119 + ridge(p.x,1.0)*0.016;
	float middle = 0.145 + ridge(p.x,3.6)*0.019;
	float near = 0.169 + ridge(p.x,7.1)*0.018;
	if (p.y > far) sky = mix(vec3(0.043,0.085,0.116),vec3(0.128,0.234,0.238),watch_dawn);
	if (p.y > middle) sky *= 0.77;
	if (p.y > near) sky *= 0.64;
	float haze = air * (0.26 + watch_mist * 0.49 + watch_gale * 0.13);
	float haze_break = 0.63 + 0.38 * warped_cloud(vec2(p.x * 13.0,p.y * 47.0) + vec2(flow * 0.14,4.1),flow*0.25);
	sky = mix(sky,mix(vec3(0.10,0.19,0.235),vec3(0.31,0.38,0.26),watch_dawn),haze * haze_break);
	for (int i=0;i<7;i++) {
		float x = 0.080 + float(i)*0.083 + sin(float(i)*8.1)*0.012;
		float y = 0.157 + ridge(x,7.1)*0.014;
		vec2 offset = (p - vec2(x,y)) * vec2(1.0,0.54);
		float light_distance = length(offset);
		sky += (1.0 - step(0.0026,light_distance)) * vec3(0.40,0.22,0.070) * (0.55 + sin(visual_time*1.4+float(i))*0.18);
	}
	ALBEDO = sky + vec3(0.13,0.22,0.34) * watch_sky_flash * (0.40 + air*0.60);
}
