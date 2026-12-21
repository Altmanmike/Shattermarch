shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, skip_vertex_transform;
// Lien de Sève : un brin de lumière qui ondule entre deux alliés. Le ruban suit l'axe Y du maillage (tourné vers Z) et fait face à la caméra.
uniform float twist = 0.0;                 // 0 ou 1 : les deux brins tournent en sens opposé
uniform float long = 1.0;                  // distance en mètres, pour garder la même finesse
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying float u;
void vertex() {
	u = UV.y;
	float bend = sin(u * 3.14159);
	float a = u * long * 1.6 + TIME * (twist > 0.5 ? -3.0 : 3.0) + twist * 3.14159;
	vec3 side = vec3(cos(a), sin(a), 0.0) * 0.12 * bend;
	vec3 at = (MODEL_MATRIX * vec4(side.x, VERTEX.y, side.y, 1.0)).xyz;
	vec3 axis = normalize(MODEL_MATRIX[1].xyz);
	vec3 across = normalize(cross(axis, CAMERA_POSITION_WORLD - at) + vec3(1e-5));
	VERTEX = (VIEW_MATRIX * vec4(at + across * VERTEX.x * 0.45 + vec3(0.0, -bend * 0.18, 0.0), 1.0)).xyz;
}
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float n = texture(grain, vec2(u * long * 0.3 - TIME * 0.6, twist)).r;
	float core = smoothstep(0.5, 0.0, x);
	float bead = smoothstep(0.6, 0.85, fract(u * long * 0.9 - TIME * 1.4 + twist * 0.5));      // des perles de sève filent le long du lien
	ALBEDO = mix(vec3(0.25, 0.85, 0.15), vec3(0.85, 1.0, 0.55), core * 0.35 + bead * 0.5) * 0.9;
	ALPHA = clamp((smoothstep(1.0, 0.1, x) * 0.3 + core * 0.45) * (0.6 + 0.6 * n) + bead * core, 0.0, 1.0) * smoothstep(0.0, 0.04, u) * smoothstep(1.0, 0.96, u);
}
