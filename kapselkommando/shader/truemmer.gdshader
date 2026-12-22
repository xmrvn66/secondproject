shader_type spatial;
// Truemmer fliegen komplett im Shader: INSTANCE_CUSTOM = Geburtszeit und Startgeschwindigkeit.
render_mode diffuse_lambert, specular_disabled;
uniform float zeit = 0.0;
varying vec3 farbe;

void vertex() {
	float t = zeit - INSTANCE_CUSTOM.x;
	float s = t < 0.0 ? 0.0 : clamp((0.9 - t) * 4.0, 0.0, 1.0);
	float a = t * 9.0 + INSTANCE_CUSTOM.y * 5.0;
	mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xy = r * VERTEX.xy;
	VERTEX.yz = r * VERTEX.yz;
	vec3 weg = INSTANCE_CUSTOM.yzw * t;
	weg.y = max(0.05, weg.y - 10.0 * t * t);
	VERTEX = VERTEX * s + weg;
	farbe = COLOR.rgb;
}

void fragment() {
	ALBEDO = farbe;
}
