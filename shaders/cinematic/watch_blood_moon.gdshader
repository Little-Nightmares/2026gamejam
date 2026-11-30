shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

void fragment() {
 vec2 pixel = floor(UV * 84.0) / 84.0;
 vec2 delta = pixel - vec2(0.5);
 float distance_to_core = length(delta);
 float disk = 1.0 - smoothstep(0.246, 0.257, distance_to_core);
 float halo = exp(-distance_to_core * 8.9) * smoothstep(0.51, 0.33, distance_to_core);
 float bands = sin(pixel.y * 83.0 + sin(pixel.x * 22.0) * 0.8);
 vec3 body = mix(vec3(0.85,0.15,0.11), vec3(1.45,0.50,0.23), 0.55 - 0.25 * bands);
 ALBEDO = mix(vec3(0.87, 0.18, 0.13), body, disk);
 ALPHA = max(disk * 0.97, halo * 2.45);
}

