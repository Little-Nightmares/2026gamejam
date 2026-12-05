shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 watch_emitters[12];
uniform vec4 watch_tints[12];
uniform float flash = 0.0;
uniform float opacity = 0.35;
varying vec3 world_point;
void vertex() { world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
 float head = smoothstep(0.0,0.85,UV.y);
 float taper = 1.0-smoothstep(0.08,0.48,abs(UV.x-0.5)/(0.35+0.65*head));
 float end = 1.0-smoothstep(0.90,1.0,UV.y);
 vec3 light = vec3(0.24,0.40,0.56);
 for(int i=0;i<12;i++) {
  vec4 p=watch_emitters[i];
  if(p.w<=0.0) continue;
  vec2 d=(world_point.xz-p.xy)/max(p.z,0.1);
  light+=watch_tints[i].rgb*p.w*exp(-2.6*dot(d,d))*exp(-max(world_point.y-4.0,0.0)*0.22);
 }
 ALBEDO=mix(light,vec3(2.1,2.5,2.9),flash)*(0.45+0.55*head);
 EMISSION=mix(light,vec3(2.1,2.5,2.9),flash)*(0.45+0.55*head);
 ALPHA=taper*head*end*opacity;
}
