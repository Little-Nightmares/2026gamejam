shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(0.72,0.9,1.0,1.0);
uniform float energy=0.0;
uniform float softness=0.0;
void fragment() {
 float edge=mix(1.0,pow(max(0.0,1.0-abs(UV.x*2.0-1.0)),1.7),softness);
 ALBEDO=tint.rgb*energy;
 EMISSION=tint.rgb*energy;
 ALPHA=edge;
}
