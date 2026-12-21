shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Cercles au sol et champs de force. genre 0 : zone vivante, 1 : onde de choc, 2 : bouclier, 3 : glace, 4 : danger.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color;
uniform int kind = 0;
uniform float size = 1.0;          // rayon ou demi-largeur, en mètres
uniform float power = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q);
	float a = 0.0;
	vec3 c = tint.rgb;
	float n = texture(grain, wp.xz * 0.12 + TIME * vec2(0.03, 0.02)).r;
	float n2 = texture(grain, wp.xz * 0.21 - TIME * vec2(0.04, 0.01)).r;
	float rim = 0.16 / max(size, 0.5);
	if (kind == 2) {               // mailles hexagonales, bord brillant
		vec2 p = vec2(q.x * size, q.y * 1.4) * 2.4;
		vec2 r = vec2(1.0, 1.732);
		vec2 h1 = mod(p, r) - r * 0.5;
		vec2 h2 = mod(p - r * 0.5, r) - r * 0.5;
		vec2 h = dot(h1, h1) < dot(h2, h2) ? h1 : h2;
		h = abs(h);
		float cell = max(dot(h, normalize(r)), h.x);
		float web = smoothstep(0.42, 0.49, cell);
		float edge = max(smoothstep(0.9, 1.0, abs(q.x)), smoothstep(0.9, 1.0, abs(q.y)));
		float wave = smoothstep(0.1, 0.0, abs(fract(q.y * 0.5 - TIME * 0.35) - 0.5));
		a = 0.12 + web * 0.45 + edge * 0.8 + wave * 0.14;
		c = mix(c, vec3(1.0), edge * 0.35 + web * 0.15);
	} else if (d < 1.0) {
		float line = smoothstep(1.0, 1.0 - rim * 0.4, d) * smoothstep(1.0 - rim * 2.2, 1.0 - rim * 0.6, d);
		if (kind == 1) {
			a = smoothstep(0.45, 0.97, d) * smoothstep(1.0, 0.97, d);
			a *= 0.6 + 0.8 * n;
			c = mix(c, vec3(1.0), smoothstep(0.85, 0.97, d) * 0.5);
		} else if (kind == 3) {
			float crack = smoothstep(0.035, 0.0, abs(texture(grain, wp.xz * 0.09).r - 0.5)) + smoothstep(0.03, 0.0, abs(texture(grain, wp.xz * 0.2 + 0.4).r - 0.5)) * 0.6;
			float ragged = smoothstep(1.0, 0.9, d + (texture(grain, wp.xz * 0.15).r - 0.5) * 0.3);
			a = (0.62 + crack * 0.38) * ragged + line * 0.6;
			c = mix(c * 0.75, vec3(0.96, 0.99, 1.0), clamp(crack + n * 0.35, 0.0, 1.0));
		} else {
			float spin = atan(q.y, q.x);
			float dash = kind == 4 ? smoothstep(0.2, 0.3, abs(fract(spin * 3.8197 + TIME * 0.5) - 0.5)) : 1.0;
			float veil = smoothstep(0.35, 0.75, n * 0.6 + n2 * 0.5) * 0.45 + 0.12;
			a = line * dash + veil * smoothstep(0.0, 0.9, d) * 0.8 + smoothstep(0.8, 1.0, d) * 0.25 * smoothstep(1.0, 0.98, d);
			if (kind == 4) { a += 0.25 * (0.5 + 0.5 * sin(TIME * 9.0)) * smoothstep(1.0, 0.98, d); }
			c = mix(c, vec3(1.0), line * 0.35);
		}
	}
	ALBEDO = c * 1.25;
	ALPHA = clamp(a * tint.a * power, 0.0, 0.95);
}
