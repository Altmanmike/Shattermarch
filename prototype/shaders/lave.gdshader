shader_type spatial;
// Lave : croûte sombre qui dérive, fissures brûlantes.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec2 p = abs(wn.y) > 0.5 ? wp.xz : vec2(wp.x + wp.z, wp.y * 0.6 + TIME * 0.5);    // les chutes coulent vers le bas
	vec2 w = vec2(texture(grain, p * 0.05 + TIME * 0.006).r, texture(grain, p * 0.05 + 0.4 - TIME * 0.005).r) - 0.5;
	float a = texture(grain, p * 0.06 + w * 0.25 + TIME * vec2(0.004, 0.002)).r;
	float b = texture(grain, p * 0.15 - w * 0.2 - TIME * vec2(0.003, 0.005)).r;
	float heat = 1.0 - smoothstep(0.0, 0.16, abs(a - 0.5)) * smoothstep(0.0, 0.1, abs(b - 0.48));
	heat = clamp(heat * (0.85 + 0.15 * sin(TIME * 0.8 + a * 20.0)) + 0.12, 0.0, 1.0);
	vec3 c = mix(vec3(0.05, 0.012, 0.01), vec3(1.0, 0.14, 0.01), smoothstep(0.05, 0.6, heat));
	c = mix(c, vec3(1.0, 0.62, 0.12), smoothstep(0.72, 1.0, heat));
	ALBEDO = c * 0.4;
	EMISSION = c * (0.5 + 2.4 * heat * heat);
	ROUGHNESS = mix(0.85, 0.4, heat);
}
