shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// Sillage d'un coup d'arme : un croissant qui balaie l'arc puis s'effiloche. Posé à plat, l'avant vers -Z.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float age = 0.0;
uniform float sens = 1.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q);
	float w = atan(q.x * sens, -q.y) / 1.35;                         // -1 à 1 sur l'arc du coup
	float head = mix(-1.0, 1.25, smoothstep(0.0, 0.55, age));
	float behind = head - w;
	float arc = smoothstep(0.0, 0.08, behind) * smoothstep(1.9, 0.1, behind) * smoothstep(1.0, 0.8, abs(w));
	float thick = 0.5 * smoothstep(1.9, 0.0, behind) * smoothstep(0.0, 0.45, behind) + 0.03;
	float n = texture(grain, vec2(w * 0.5, d * 1.6 + age * 0.2)).r;
	float edge = smoothstep(0.97, 0.93, d) * smoothstep(0.95 - thick, 0.95, d);
	float a = arc * edge * smoothstep(age * 0.9 - 0.25, age * 0.9 + 0.2, n + 0.25);
	ALBEDO = mix(tint.rgb, vec3(1.0), smoothstep(0.8, 0.95, d) * arc) * 2.6;
	ALPHA = clamp(a * tint.a * smoothstep(1.0, 0.7, age), 0.0, 1.0);
}
