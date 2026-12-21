shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
// Colonne d'eau et de vapeur d'un geyser.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void vertex() {
	float t = clamp(VERTEX.y / 6.0 + 0.5, 0.0, 1.0);
	VERTEX.xz *= 0.8 + 0.35 * sin(TIME * 9.0 - t * 12.0) * t + t * 0.5;
}
void fragment() {
	float a = texture(grain, vec2(UV.x * 1.5, UV.y * 0.7 + TIME * 1.5)).r;
	float b = texture(grain, vec2(UV.x * 3.0 + 0.4, UV.y * 1.2 + TIME * 2.3)).r;
	float up = 1.0 - UV.y * 2.0;             // le flanc du cylindre occupe la moitié haute des UV
	ALBEDO = mix(vec3(0.55, 0.85, 0.88), vec3(0.95), smoothstep(0.4, 0.7, a));
	ALPHA = smoothstep(0.42, 0.62, a * 0.6 + b * 0.4) * smoothstep(0.0, 0.5, 1.0 - up) * 0.75;
}
