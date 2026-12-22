shader_type spatial;
// Kapsel: farbige Kugel, das Symbol schaut immer zur Kamera und bleibt dadurch lesbar.
uniform sampler2D symbole : filter_linear_mipmap, repeat_disable;
varying vec3 farbe;
varying float art;

void vertex() {
	farbe = INSTANCE_CUSTOM.rgb;
	art = INSTANCE_CUSTOM.a;
}

void fragment() {
	vec2 q = NORMAL.xy * vec2(0.5, -0.5) / 0.86 + 0.5;
	float nr = floor(art + 0.5);  // sonst flimmern Vielfache von 4
	vec2 feld = vec2(mod(nr, 4.0), floor(nr / 4.0));
	float m = texture(symbole, (feld + clamp(q, 0.02, 0.98)) / vec2(4.0, 3.0)).a;
	m *= step(abs(q.x - 0.5), 0.48) * step(abs(q.y - 0.5), 0.48);
	float rand = smoothstep(0.42, 0.34, NORMAL.z);
	ALBEDO = mix(mix(farbe, vec3(1.0), rand * 0.8), vec3(1.0), m);
	ROUGHNESS = 0.3;
}
