shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Ein ganzes Haus ist nur ein Quader. Fugen, Kloetze und Fenster malt der Shader.
uniform float nacht = 0.0;
uniform float frei = 0.0; // Haeuser naeher an der Kamera ducken sich, damit der Sturm sichtbar bleibt
const vec3 FARBEN[6] = vec3[6](vec3(0.894, 0.341, 0.18), vec3(0.949, 0.694, 0.204), vec3(0.18, 0.612, 0.792),
		vec3(0.965, 0.906, 0.796), vec3(0.365, 0.682, 0.357), vec3(0.898, 0.561, 0.69));
// INSTANCE_CUSTOM: Breite, Stockwerke, Tiefe, Farbnummer plus Zufall
varying vec3 ort;
varying flat vec4 mass;
varying flat vec3 farbe;
varying vec3 nrm;
void vertex() {
	mass = INSTANCE_CUSTOM;
	farbe = FARBEN[int(INSTANCE_CUSTOM.w)];
	float weit = -(MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).z;
	VERTEX.y *= min(1.0, mix(1.5 / max(mass.y, 1.0), 1.0, smoothstep(frei * 0.7, frei, weit)));
	ort = (VERTEX + vec3(0.5, 0.0, 0.5)) * mass.xyz;
	nrm = NORMAL;
}
float zufall(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 43758.5); }
void fragment() {
	vec3 zelle = floor(ort - nrm * 0.01);
	vec3 f = fract(ort);
	vec2 q = abs(nrm.x) > 0.5 ? f.zy : (abs(nrm.y) > 0.5 ? f.xz : f.xy);
	vec2 rand = min(q, 1.0 - q);
	float weit = clamp(fwidth(ort.x + ort.y + ort.z) * 0.7, 0.03, 0.2);
	float fuge = smoothstep(0.02, 0.02 + weit, min(rand.x, rand.y));
	vec3 c = mod(zelle.x + zelle.y + zelle.z, 5.0) < 0.5 ? vec3(0.94, 0.86, 0.71) : farbe;
	float glut = 0.0;
	if (abs(nrm.y) < 0.5 && mod(zelle.x + zelle.y + zelle.z, 2.0) < 0.5) {
		float fenster = step(0.24, rand.x) * step(0.22, rand.y);
		float an = step(zufall(zelle + mass.w), 0.6) * nacht;
		c = mix(c, mix(vec3(0.78, 0.9, 0.95), vec3(1.0, 0.83, 0.42), an), fenster);
		glut = fenster * an;
	}
	c = pow(c, vec3(2.2));
	ALBEDO = c * mix(0.55, 1.0, fuge);
	EMISSION = c * glut * 0.9;
}
