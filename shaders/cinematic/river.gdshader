shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D mirror_frame : filter_nearest, repeat_disable;
uniform float visual_time = 0.0;
uniform float sky_sheen = 1.0;
uniform float watch_blood_tide = 0.0;
uniform float watch_sky_flash = 0.0;
uniform float watch_mist = 0.0;
uniform float watch_dawn = 0.0;
uniform float watch_gale = 0.0;
uniform float watch_bay = 0.0;
const int WATCH_LIGHT_COUNT = 12;
uniform vec4 watch_emitters[WATCH_LIGHT_COUNT];
uniform vec4 watch_tints[WATCH_LIGHT_COUNT];
uniform vec4 watch_ripples[24];
uniform float memory_echo = 0.0;
uniform float quay_edge = 4.12;
uniform vec4 deep : source_color = vec4(0.048, 0.105, 0.145, 1.0);
uniform vec4 far_deep : source_color = vec4(0.022, 0.048, 0.076, 1.0);

varying vec3 position_world;
void vertex() {
	position_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	vec3 v = fract(p.xyx * 0.1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}

void fragment() {
	// Align water pixels to the 186x69 Codixel street scale (~12.5 pixels per meter).
	vec2 cell_id = floor(position_world.xz * vec2(12.5, 11.0));
	float z_from_edge = max(position_world.z - quay_edge, 0.0);
	float row_idx = floor((position_world.z - quay_edge) * 11.0);
	float shore_shadow = 1.0 - smoothstep(0.0, 3.0, row_idx + 0.35);
	float shore_glints = smoothstep(0.8, 4.0, row_idx + 0.35);
	float depth_t = clamp(z_from_edge / 6.5, 0.0, 1.0);

	// 2D organic wave field: alternating calm mirror patches and lively ripple patches.
	float calm_mask = smoothstep(0.24, 0.80, noise(cell_id * vec2(0.04, 0.09) + vec2(visual_time * 0.14, -visual_time * 0.08)));
	float n1 = noise(cell_id * vec2(0.085, 0.24) + vec2(-visual_time * 0.65, visual_time * 0.52)) - 0.5;
	float n2 = noise(cell_id * vec2(0.21, 0.48) + vec2(visual_time * 0.92, -visual_time * 0.72)) - 0.5;
	float wave_shift = round((n1 * 2.5 + n2 * 1.3) * mix(0.6, 2.6, depth_t) * mix(0.45, 1.3, calm_mask));

	// Snap mirror UV onto a crisp pixel grid matching the 960x480 Codixel viewport (3px virtual pixel).
	vec2 screen_grid = vec2(320.0, 160.0);
	vec2 snapped_screen = (floor(SCREEN_UV * screen_grid) + vec2(0.5)) / screen_grid;
	vec2 at = vec2(snapped_screen.x, 1.0 - snapped_screen.y);
	at.x = clamp(at.x + (wave_shift / screen_grid.x), 0.002, 0.998);
	at.y = clamp(at.y + (round(n2 * 1.2) / screen_grid.y), 0.002, 0.998);

 vec2 ripple_normal=vec2(0.0);
 float ripple_foam=0.0;
 if(watch_bay>0.5) {
  for(int i=0;i<24;i++) {
   vec4 r=watch_ripples[i];
   float elapsed=visual_time-r.z;
   if(r.w<=0.0 || elapsed<0.0 || elapsed>2.2) continue;
   vec2 d=position_world.xz-r.xy;
   float dist=length(d);
   float radius=elapsed*(1.6+r.w);
   float envelope=exp(-pow((dist-radius)*3.3,2.0))*exp(-elapsed*1.8)*r.w;
   ripple_normal+=d/max(dist,0.02)*sin((dist-radius)*15.0)*envelope;
   ripple_foam+=envelope*max(0.0,cos((dist-radius)*15.0));
  }
  at=clamp(at+ripple_normal*vec2(0.019,0.013),vec2(0.002),vec2(0.998));
 }
 vec3 reflected = texture(mirror_frame, at).rgb;
	// Sample a small neighborhood + vertical column to gather warm lantern/window light into broken-gold ripples.
	vec3 ref_l = texture(mirror_frame, vec2(clamp(at.x - 2.0 / screen_grid.x, 0.002, 0.998), at.y)).rgb;
	vec3 ref_r = texture(mirror_frame, vec2(clamp(at.x + 2.0 / screen_grid.x, 0.002, 0.998), at.y)).rgb;
	vec3 ref_u = texture(mirror_frame, vec2(at.x, clamp(at.y - 3.0 / screen_grid.y, 0.002, 0.998))).rgb;
	vec3 ref_d = texture(mirror_frame, vec2(at.x, clamp(at.y + 3.0 / screen_grid.y, 0.002, 0.998))).rgb;
	vec3 bright_src = max(reflected, max(max(ref_l, ref_r) * 0.94, max(ref_u, ref_d) * 0.88));

	// Base water tint with subtle horizontal pixel current bands.
	float current_band = noise(cell_id * vec2(0.035, 0.34) + vec2(-visual_time * 0.18, 0.0));
	vec3 water_base = mix(deep.rgb, far_deep.rgb, smoothstep(0.12, 0.95, depth_t));
	water_base *= mix(0.88, 1.12, step(0.56, current_band));

	float edge_fade = smoothstep(0.001, 0.035, min(at.x, 1.0 - at.x));
	float ref_strength = mix(0.76, 0.34, depth_t) * edge_fade * sky_sheen;
	vec3 water = mix(water_base, reflected * 0.92, ref_strength) * (1.0 - shore_shadow * 0.47);

	// Upgraded two-tier Codixel broken-gold glints (碎金波光):
	// Tier 1: medium golden horizontal ripple bars dancing under lanterns, windows, and boat lamps.
	float dash_len = mix(2.0, 5.0, hash(vec2(row_idx, 11.3)));
	float dash_id = floor(cell_id.x / dash_len);
	float glint_n = noise(vec2(dash_id * 0.72 + visual_time * 0.95, row_idx * 0.92 - visual_time * 0.68));
	float crest_n = noise(vec2(cell_id.x * 0.18 - visual_time * 0.75, row_idx * 0.62 + visual_time * 0.48));

	float luma = dot(bright_src, vec3(0.299, 0.587, 0.114));
	float warmth = max(bright_src.r - bright_src.b, 0.0);
	float source_luma = dot(reflected, vec3(0.299, 0.587, 0.114));
	float warm_zone = smoothstep(0.16, 0.54, luma * 0.88 + warmth * 0.85)
		* smoothstep(0.04, 0.18, source_luma);
	float warm_glint = step(mix(0.64, 0.38, warm_zone), glint_n * 0.58 + crest_n * 0.42) * warm_zone * sky_sheen * shore_glints;
	vec3 warm_bar_col = mix(bright_src, vec3(1.14, 0.78, 0.30), 0.58) * 0.68 * (1.0 - depth_t * 0.36);
	water += warm_bar_col * warm_glint * (vec3(1.06) - min(water, vec3(0.95)));

	// Tier 2: crisp 1-2px HDR liquid-gold sparks on wave crests inside warm light columns (kisses HDR Soft Bloom!).
	float fine_id = floor(cell_id.x / 2.0);
	float spark_n = noise(vec2(fine_id * 1.15 - visual_time * 1.35, row_idx * 1.45 + visual_time * 0.92));
	float micro_spark = step(mix(0.82, 0.62, warm_zone), spark_n * 0.65 + crest_n * 0.35) * smoothstep(0.22, 0.72, warm_zone) * sky_sheen * shore_glints;
	vec3 gold_spark_col = vec3(1.50, 1.04, 0.42) * (1.0 - depth_t * 0.40);
	water += gold_spark_col * micro_spark * 0.64;

	// Lively pixel wave-crest glints across open water (avoiding the near-shore AO band).
	float cool_glint = step(0.79, glint_n * 0.55 + crest_n * 0.45) * (1.0 - warm_zone * 0.72) * sky_sheen * shore_glints;
	water += vec3(0.11, 0.17, 0.23) * cool_glint * mix(0.88, 0.38, depth_t);

	// Split-Time Water Mirror: faint warm golden cross-era lantern echoes when gazing.
	if (memory_echo > 0.01) {
		float echo_band = smoothstep(0.15, 0.38, depth_t) * smoothstep(0.96, 0.50, depth_t);
		float col_phase = sin(cell_id.x * 0.055 + sin(row_idx * 0.14 - visual_time * 0.55) * 0.85);
		float lantern_col = smoothstep(0.78, 0.98, col_phase);
		float echo_spark = step(0.52, noise(vec2(cell_id.x * 0.18 + visual_time * 0.35, row_idx * 0.48 - visual_time * 0.65)));
		vec3 echo_col = vec3(1.10, 0.74, 0.30) * lantern_col * echo_band * mix(0.16, 0.44, echo_spark) * memory_echo;
		water += echo_col * (vec3(1.05) - min(water, vec3(0.92)));
	}

	water = mix(water, water * vec3(1.32, 0.62, 0.48) + vec3(0.18, 0.032, 0.025) * (0.55 + current_band * 0.5), watch_blood_tide);
	water += vec3(0.14, 0.48, 0.61) * watch_sky_flash * (0.15 + 0.60 * glint_n);
	if (watch_bay > 0.5) {
		float band = 1.0 - smoothstep(0.018, 0.084, abs(SCREEN_UV.x - 0.206 + (crest_n - 0.5) * 0.095));
		float silver = band * step(0.58, glint_n * 0.68 + crest_n * 0.32) * smoothstep(0.19, 0.31, SCREEN_UV.y);
		water += mix(vec3(0.25, 0.38, 0.47), vec3(0.42, 0.12, 0.06), watch_blood_tide) * silver * (0.53 - watch_mist * 0.29);
		water = mix(water, water * 0.78 + vec3(0.051, 0.091, 0.108), watch_mist * (0.25 + 0.24 * depth_t));
		water = mix(water, water * 0.76 + vec3(0.021, 0.046, 0.066) + cool_glint * 0.07, watch_gale * 0.73);
		vec3 lamp_pool = vec3(0.0);
		for (int i=0;i<WATCH_LIGHT_COUNT;i++) {
			vec4 source = watch_emitters[i];
		if (source.w <= 0.0) continue;
			vec2 offset = (cell_id/vec2(12.5,11.0) - source.xy) / max(source.z,0.85);
			offset.y *= 0.74;
			lamp_pool += watch_tints[i].rgb * source.w * exp(-3.7 * dot(offset,offset));
		}
		float shards = 0.17 + 0.83 * step(0.49,glint_n*0.72+crest_n*0.28);
		water += shards * 0.48 * lamp_pool/(vec3(1.0)+lamp_pool);
		water += vec3(0.15, 0.24, 0.20) * watch_dawn * (0.27 + silver * 0.73);
	}
 water+=vec3(0.30,0.48,0.58)*ripple_foam;
	ALBEDO = clamp(water, vec3(0.0), vec3(1.42));
}
