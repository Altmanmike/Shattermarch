shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// Bouffée de feu puis de fumée, ou fumée seule, toujours face à la caméra. « age » va de 0 à 1.
// Le relief vient d'un bruit tordu par un autre ; la lumière, de la différence de densité vers le soleil.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D fond : hint_depth_texture, filter_nearest;
uniform float age = 0.0;
uniform float heat = 1.0;                  // 0 : fumée seule
uniform float seed = 0.0;
uniform vec3 smoke : source_color = vec3(0.2, 0.17, 0.16);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0]), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1]), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
float dense(vec2 q) {
	float r = seed * 2.4 + age * (fract(seed * 3.7) - 0.5) * 1.6;      // chaque bouffée tourne à son rythme
	vec2 p = mat2(vec2(cos(r), sin(r)), vec2(-sin(r), cos(r))) * q;
	vec2 bend = vec2(texture(grain, p * 0.11 + seed).r, texture(grain, p * 0.11 - seed * 1.7).r) - 0.5;
	p += bend * (0.7 + age * 0.6);
	float n = texture(grain, p * 0.17 + seed * 0.37 - vec2(0.0, age * 0.05)).r;
	float f = texture(grain, p * 0.42 - seed * 0.61 + vec2(age * 0.07)).r;
	n = 1.0 - abs(n * 2.0 - 1.0) * 0.75 + (f - 0.5) * 0.45;             // bosses rondes, creux nets
	return 1.05 - length(q) * mix(1.75, 1.2, sqrt(age)) + (n - 0.55) * mix(0.62, 0.95, heat);
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	q.y = -q.y;
	float d = dense(q);
	float sun = dense(q + vec2(-0.14, 0.2));
	float soft = 1.0 - heat;                                           // la poussière est plus vaporeuse que la fumée d'un feu
	float gone = smoothstep(0.25, 1.0, age);                           // la fumée se troue avant de disparaître
	float body = smoothstep(gone * 0.95 - soft * 0.12, gone * 0.95 + 0.22 + soft * 0.55 + gone * 0.3, d);
	float lit = clamp(0.5 + (d - sun) * mix(1.15, 1.7, heat) + q.y * 0.22, 0.0, 1.0);
	vec3 c = mix(smoke * vec3(0.42, 0.42, 0.5), smoke * 1.05, smoothstep(0.1, 0.55, lit));
	c = mix(c, min(smoke * 2.1 + 0.06, vec3(1.0)), smoothstep(0.55, 0.95, lit));
	float hot = heat * clamp(d * 0.75 + 0.62 - age * 2.5, 0.0, 1.0);
	vec3 fire = mix(vec3(0.75, 0.05, 0.0), vec3(1.0, 0.33, 0.02), smoothstep(0.1, 0.4, hot));
	fire = mix(fire, vec3(1.0, 0.72, 0.18), smoothstep(0.4, 0.7, hot));
	fire = mix(fire, vec3(1.0, 0.96, 0.78), smoothstep(0.72, 1.0, hot));
	fire *= 1.1 + hot * 1.7;
	c += vec3(1.0, 0.28, 0.05) * heat * smoothstep(0.55, 0.1, age) * (1.0 - lit) * 0.5;     // braise dans les creux
	ALBEDO = mix(c, fire, smoothstep(0.04, 0.2, hot));
	vec4 z = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(fond, SCREEN_UV).r, 1.0);
	float near_ = smoothstep(0.0, 0.6, VERTEX.z - z.z / z.w) * smoothstep(0.3, 1.6, -VERTEX.z);     // pas de coupure nette au sol ni devant l'œil
	ALPHA = body * near_ * mix(mix(0.74, 0.9, heat), 1.0, hot) * smoothstep(1.0, 0.86, length(q)) * smoothstep(1.0, 0.8, age);
}
