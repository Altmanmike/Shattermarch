shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// Éclat d'un choc : une étoile de rayons inégaux, un cœur blanc et un anneau qui s'ouvre.
uniform vec4 tint : source_color = vec4(1.0);
uniform float age = 0.0;
uniform float seed = 0.0;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0]), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1]), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
float hash(float x) { return fract(sin(x * 91.7 + seed * 13.1) * 4375.5); }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q);
	float w = (atan(q.y, q.x) / TAU + 0.5) * 9.0;
	w += (sin(w * TAU / 9.0 + seed) + sin(w * TAU / 4.5 + seed * 2.3) * 0.6) * 0.75;      // rayons jamais régulièrement espacés
	float i = mod(floor(w), 9.0);
	float reach = mix(0.25, 1.0, pow(hash(i), 1.5)) * sqrt(min(age * 3.0 + 0.35, 1.0));
	float ray = smoothstep(0.34 * (1.0 - d / reach), 0.0, abs(fract(w) - 0.5)) * step(d, reach) * smoothstep(age * 1.1 - 0.15, age * 1.1 + 0.1, d);
	float heart = smoothstep(0.5 * (1.0 - age), 0.0, d);
	float r = 0.2 + 0.7 * sqrt(age);
	float ring = smoothstep(0.22 * (1.0 - age) + 0.01, 0.0, abs(d - r)) * 0.1;
	float a = (ray + heart * 1.6 + ring) * (1.0 - age * age);
	ALBEDO = mix(tint.rgb, vec3(1.0), clamp(heart + ray * (1.0 - age) * 0.55, 0.0, 1.0)) * 2.6;
	ALPHA = clamp(a * tint.a, 0.0, 1.0);
}
