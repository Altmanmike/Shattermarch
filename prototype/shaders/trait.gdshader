shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, skip_vertex_transform;
// Trait de lumière : traînée d'un tir ou étincelle. Il suit son axe Y (la tête en haut) et se tourne vers la caméra.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float ragged = 0.0;                // 1 : effilochée comme une flamme
uniform float gain = 2.4;
void vertex() {
	vec3 axis = MODEL_MATRIX[1].xyz;
	vec3 at = MODEL_MATRIX[3].xyz + axis * VERTEX.y;
	vec3 side = normalize(cross(axis, CAMERA_POSITION_WORLD - at) + vec3(1e-5));
	VERTEX = (VIEW_MATRIX * vec4(at + side * VERTEX.x * length(MODEL_MATRIX[0].xyz), 1.0)).xyz;
}
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float t = UV.y;
	float slim = mix(1.0, 0.25, t) * smoothstep(0.0, 0.06, t);          // tête ronde, queue fine
	float n = texture(grain, vec2(UV.x * 0.35, t * 0.7 - TIME * 2.6)).r;
	x = x / max(slim, 0.02) + ragged * (n - 0.5) * 2.2 * t;
	float halo = smoothstep(1.0, 0.0, x);
	float core = smoothstep(0.42, 0.0, x);
	float a = (halo * halo * 0.55 + core) * pow(1.0 - t, 1.4);
	a *= mix(1.0, smoothstep(0.25, 0.6, n + 0.45 - t * 0.5), ragged);
	ALBEDO = mix(tint.rgb * COLOR.rgb, vec3(1.0), core * (1.0 - t) * 0.75) * gain;
	ALPHA = clamp(a * tint.a * COLOR.a, 0.0, 1.0);
}
