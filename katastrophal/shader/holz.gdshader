shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Bemaltes Holz. Vertexfarbe mit Alpha 0 heisst: Farbe des einzelnen Stuecks nehmen.
uniform float frei = 0.0; // direkt vor der Kamera verschwinden Teile
varying flat vec3 ton;
void vertex() {
	ton = INSTANCE_CUSTOM.rgb;
	float weit = -(MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).z;
	VERTEX *= smoothstep(frei * 0.7, frei, weit);
}
void fragment() { ALBEDO = pow(mix(ton, COLOR.rgb, COLOR.a), vec3(2.2)); }
