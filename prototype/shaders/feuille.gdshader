shader_type spatial;
// Arbres : le feuillage prend la teinte de la carte (alpha du sommet 0), l'écorce garde la sienne (alpha 1).
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform float snow = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float sway = sin(TIME * 1.1 + o.x * 0.3 + o.z * 0.2 + VERTEX.y * 2.0) * 0.5 + sin(TIME * 2.7 + wp.x + wp.z) * 0.25;
	VERTEX.xz += sway * 0.018 * VERTEX.y * VERTEX.y * (1.0 - COLOR.a * 0.6);
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec2 s = abs(wn.x) > abs(wn.z) ? wp.zy : wp.xy;
	float leaf = texture(grain, s * 0.36 + wp.y * 0.05).r;
	float mass = texture(grain, s * 0.07 + 0.2).r;
	leaf = mix(leaf, 0.5, smoothstep(0.08, 0.4, fwidth(s.x) + fwidth(s.y)));      // pas de scintillement au loin
	vec3 c = mix(tint * COLOR.r * 1.5, pow(COLOR.rgb, vec3(2.2)), step(0.5, COLOR.a));
	c *= mix(0.55, 1.45, smoothstep(0.3, 0.7, leaf)) * (0.75 + 0.5 * mass);
	c = mix(c, c * vec3(1.25, 1.15, 0.8), smoothstep(0.1, 0.9, wn.y) * 0.5 * (1.0 - COLOR.a));
	c = mix(c, vec3(0.8, 0.87, 0.95), snow * (1.0 - COLOR.a) * smoothstep(0.35, 0.6, wn.y + (leaf - 0.5) * 0.7));
	ALBEDO = c;
	BACKLIGHT = c * 0.35 * (1.0 - COLOR.a);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
