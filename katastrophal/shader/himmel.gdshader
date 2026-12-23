shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
uniform vec3 oben : source_color = vec3(0.49, 0.77, 0.91);
uniform vec3 unten : source_color = vec3(0.87, 0.94, 0.89);
varying float h;
void vertex() { h = VERTEX.y; }
void fragment() { ALBEDO = mix(unten, oben, smoothstep(0.0, 0.42, h)); }
