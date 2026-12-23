shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Der Trichter: jeder Watteballen kreist allein im Shader, das kostet keine Rechenzeit im Skript.
// INSTANCE_CUSTOM: x Winkel, y Hoehe 0 bis 1 (negativ: Staub am Boden), z Zufall, w Groesse
uniform float zeit = 0.0;
uniform float hoch = 20.0;
uniform float fuss = 1.0;
uniform float krone = 8.0;
uniform vec2 neigung = vec2(0.0);
uniform float hitze = 0.0;
uniform bool flamme = false;
uniform vec3 dunkel : source_color = vec3(0.81, 0.76, 0.7);
uniform vec3 hell : source_color = vec3(1.0, 0.97, 0.92);
uniform vec3 staub : source_color = vec3(0.85, 0.72, 0.54);
varying flat vec3 ton;
varying flat float glut;
void vertex() {
	float zuf = INSTANCE_CUSTOM.z;
	float t = INSTANCE_CUSTOM.y;
	float r; float y; float gr; float a = INSTANCE_CUSTOM.x;
	vec2 m = vec2(0.0);
	glut = 0.0;
	if (t < 0.0) {
		float k = fract(-t + zeit * (0.25 + zuf * 0.2));
		r = fuss * mix(1.3, 5.0, k);
		y = fuss * 0.9 * sin(k * 3.14) * (0.4 + zuf);
		gr = fuss * INSTANCE_CUSTOM.w * 0.6 * sin(k * 3.14);
		a -= zeit * 3.0 / (1.0 + k * 2.0);
		ton = staub * (0.85 + zuf * 0.2);
	} else {
		t = fract(t + (flamme ? zeit * (0.5 + zuf * 0.4) : zeit * 0.03));
		float hoehe = flamme ? t * 0.45 : t;
		r = fuss + (krone - fuss) * (hoehe * 0.45 + hoehe * hoehe * 0.55);
		m = vec2(sin(hoehe * 3.2 - zeit * 1.3) * 0.2, cos(hoehe * 2.6 - zeit) * 0.1) * krone * hoehe + neigung * hoehe * hoehe;
		y = hoehe * hoch;
		float dreh = zeit * mix(7.0, 2.2, sqrt(hoehe));
		gr = (r * 0.27 + fuss * 0.12) * INSTANCE_CUSTOM.w;
		gr *= smoothstep(0.0, 0.03, t) * smoothstep(1.0, 0.95, t);
		float band = cos(a * 4.0 + hoehe * 16.0) * 0.5 + 0.5;
		a -= dreh;
		ton = mix(dunkel, hell, clamp(band + (zuf - 0.5) * 0.3, 0.0, 1.0));
		glut = hitze * step(zuf, 0.45 * (1.0 - hoehe * 2.2)) * step(hoehe, 0.42);
		if (flamme) { glut = 1.0; gr = gr * 0.95 + fuss * 0.14; r = r * 1.3 + fuss * 0.3; }
	}
	vec3 v = VERTEX * gr * (flamme ? vec3(0.45, 1.7, 0.45) : vec3(0.8, 0.62, 1.65));
	float c = cos(a); float s = sin(a);
	mat3 d = mat3(vec3(c, 0.0, s), vec3(0.0, 1.0, 0.0), vec3(-s, 0.0, c));
	VERTEX = d * v + vec3(c * r + m.x, y, s * r + m.y);
	NORMAL = normalize(d * NORMAL);
	if (glut > 0.0) { ton = mix(vec3(1.0, 0.22, 0.02), vec3(1.0, 0.5, 0.04), zuf * 1.3); }
}
void fragment() {
	ALBEDO = ton * (1.0 - glut);
	EMISSION = ton * glut;
}
