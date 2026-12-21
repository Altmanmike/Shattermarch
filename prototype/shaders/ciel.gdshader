shader_type sky;
// Ciel peint : dégradé de la carte, halo du soleil et nuages qui dérivent.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 top : source_color;
uniform vec3 horizon : source_color;
uniform vec3 below : source_color;
uniform vec3 glow : source_color;
uniform float clouds = 0.6;
uniform float stars = 0.0;
void sky() {
	vec3 d = EYEDIR;
	vec3 c = mix(horizon, top, 1.0 - exp(-max(d.y, 0.0) * 4.5));
	if (d.y < 0.0) { c = mix(horizon, below, smoothstep(0.0, -0.35, d.y)); }
	float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
	c += glow * (pow(s, 8.0) * 0.1 + pow(s, 60.0) * 0.35 + smoothstep(0.9988, 0.9994, s) * 5.0);
	if (d.y > 0.015) {
		vec2 p = d.xz / (d.y + 0.16);
		float a = texture(grain, p * 0.11 + TIME * vec2(0.0011, 0.0006)).r;
		float b = texture(grain, p * 0.31 - TIME * vec2(0.0007, 0.0012)).r;
		float m = smoothstep(0.55, 0.72, a * 0.72 + b * 0.28) * clouds * smoothstep(0.015, 0.2, d.y);
		float lit = texture(grain, p * 0.11 + TIME * vec2(0.0011, 0.0006) - LIGHT0_DIRECTION.xz * 0.02).r;
		vec3 body = mix(horizon * 1.12 + glow * 0.12, mix(horizon, top, 0.55) * 0.82, smoothstep(-0.05, 0.06, lit - a));
		c = mix(c, body, m);
		if (stars > 0.0) {
			vec2 g = floor(p * 60.0);
			float h = fract(sin(dot(g, vec2(12.99, 78.23))) * 43758.5);
			c += vec3(0.8, 0.88, 1.0) * step(0.994, h) * stars * (1.0 - m) * smoothstep(0.35, 0.1, length(fract(p * 60.0) - 0.5));
		}
	}
	COLOR = c;
}
