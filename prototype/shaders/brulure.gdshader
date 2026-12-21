shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// Trace noire laissée au sol par une explosion, avec des fissures qui rougeoient puis s'éteignent.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float age = 0.0;
uniform float seed = 0.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float n = texture(grain, q * 0.3 + seed).r;
	float f = texture(grain, q * 0.9 - seed).r;
	float w = atan(q.y, q.x);
	float star = texture(grain, vec2(w * 0.9549 + seed, 0.3)).r;
	float a = smoothstep(1.0, 0.45, length(q) * (1.15 + (star - 0.5) * 0.7) + (n - 0.5) * 0.45);
	float crack = smoothstep(0.06, 0.0, abs(f - 0.5)) * smoothstep(0.75, 0.1, length(q));
	ALBEDO = mix(vec3(0.035, 0.028, 0.028), vec3(3.0, 0.75, 0.12), crack * smoothstep(0.3, 0.0, age));
	ALPHA = a * mix(0.78, 0.92, f) * smoothstep(1.0, 0.6, age);
}
