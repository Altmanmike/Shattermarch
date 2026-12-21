shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Brins d'herbe : même teinte que le sol au pied, plus clairs au bout, couchés par le vent.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 grass0 : source_color;
uniform vec3 grass1 : source_color;
uniform float reach = 42.0;
varying vec3 base;
varying float up;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float big = textureLod(grain, o.xz * 0.011, 0.0).r;
	float mid = textureLod(grain, o.xz * 0.06 + 0.3, 0.0).r;
	base = mix(grass0, grass1, smoothstep(0.32, 0.68, big * 0.7 + mid * 0.3));
	up = VERTEX.y;
	float far = distance(CAMERA_POSITION_WORLD, o);
	VERTEX *= 1.0 - smoothstep(reach * 0.65, reach, far);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = textureLod(grain, o.xz * 0.018 + TIME * vec2(0.035, 0.02), 0.0).r - 0.35;
	w.xz += vec2(0.8, 0.5) * gust * up * up * 0.9 + vec2(sin(TIME * 2.3 + o.x * 1.7)) * 0.03 * up;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
	NORMAL = normalize((inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0)));
}
void fragment() {
	ALBEDO = base * mix(0.55, 1.25, up);
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
