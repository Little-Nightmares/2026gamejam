shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;

uniform sampler2D artwork : source_color, repeat_disable, filter_nearest_mipmap;
uniform vec4 air : source_color = vec4(0.49, 0.63, 0.67, 1.0);
uniform float distance_haze = 0.18;
uniform float weather = 0.0;
uniform float pigment = 1.1;
uniform float joins_water = 0.0;
uniform vec4 water_color : source_color = vec4(0.153, 0.243, 0.286, 1.0);

void fragment() {
	vec4 art = texture(artwork, UV);
	ALPHA = art.a;
	ALPHA_SCISSOR_THRESHOLD = 0.44;
	float fade = distance_haze + weather * distance_haze * 0.30 * (0.35 + UV.y * 0.65);
	ALBEDO = mix(art.rgb * pigment, air.rgb, fade);
	ALBEDO = mix(ALBEDO, water_color.rgb, joins_water * smoothstep(0.89, 1.0, UV.y));
}
