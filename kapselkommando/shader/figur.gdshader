shader_type spatial;
// Viele Figuren in einem Zeichenaufruf. Teile mit Alpha 0 im Vertex bekommen die Farbe der Instanz.
render_mode diffuse_lambert, specular_disabled;
uniform float watscheln = 0.0;
varying vec3 farbe;

void vertex() {
	farbe = COLOR.a < 0.5 ? COLOR.rgb * INSTANCE_CUSTOM.rgb : COLOR.rgb;
	farbe = mix(farbe, vec3(1.0), clamp(INSTANCE_CUSTOM.a, 0.0, 1.0));
	float p = sin(TIME * 9.0 + MODEL_MATRIX[3].x * 7.0) * watscheln;
	float w = p * 0.14 * step(0.03, VERTEX.y);
	VERTEX.xy = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * VERTEX.xy;
	VERTEX.y += abs(p) * 0.12 * step(0.03, VERTEX.y);
}

void fragment() {
	ALBEDO = farbe;
}
