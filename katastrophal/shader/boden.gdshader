shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Wiesen, Strassen und die braune Schneise, die der Sturm hinterlaesst.
uniform sampler2D spur : filter_linear, repeat_enable;
uniform float feld = 13.0;
uniform float gross = 260.0;
uniform float nacht = 0.0;
varying vec2 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 k = p / feld + 0.5;
	vec2 z = floor(k);
	vec2 f = abs(fract(k) - 0.5);
	float str = smoothstep(0.375, 0.385, max(f.x, f.y));
	vec3 gras = mod(z.x + z.y, 2.0) < 0.5 ? vec3(0.49, 0.73, 0.33) : vec3(0.55, 0.78, 0.4);
	vec3 c = mix(gras, vec3(0.55, 0.52, 0.57), str);
	float s = texture(spur, p / gross + 0.5).r;
	float kante = s + (fract(sin(dot(floor(p * 1.3), vec2(12.9, 78.2))) * 43758.5) - 0.5) * 0.35;
	c = mix(c, vec3(0.62, 0.45, 0.29), smoothstep(0.35, 0.5, kante));
	c = mix(c, c * vec3(0.55, 0.5, 0.72), nacht);
	ALBEDO = pow(c, vec3(2.2));
}
