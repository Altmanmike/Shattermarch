shader_type spatial;
// Toutes les matières du décor. Couleur du sommet : teinte, et genre dans l'alpha (0 uni, 1 pierre, 2 bois, 3 tuiles, 4 dalles, 5 roche, 6 lumière, 7 colline).
// UV : place sur la face, en mètres, depuis son centre. UV2 : demi-taille de la face (0 : pas d'arête de ce côté).
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 moss : source_color = vec3(0.3, 0.4, 0.2);
uniform vec3 tint : source_color = vec3(1.0);
uniform float snow = 0.0;
uniform sampler2DArray skins : source_color, repeat_enable, filter_linear_mipmap_anisotropic;   // images/matieres : 0 pierre claire, 1 pierre noire, 2 bois, 3 tuiles, 4 pavés, 5 roche
uniform sampler2DArray reliefs : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wp;
varying vec3 wn;
varying vec3 wt;

vec3 unsrgb(vec3 c) { return pow(c, vec3(2.2)); }

// Dessin d'une texture, ramené autour de 1 : la couleur vient de la carte. « mean » : couleur moyenne de la texture.
vec3 paint(float layer, vec2 q, vec3 mean) {
	vec3 t = texture(skins, vec3(q.x, -q.y, layer)).rgb;
	vec3 own = t / mean;
	float lum = dot(t, vec3(0.3, 0.6, 0.1)) / dot(mean, vec3(0.3, 0.6, 0.1));
	return mix(vec3(lum), own, 0.45);
}
vec2 relief(float layer, vec2 q) { return (texture(reliefs, vec3(q.x, -q.y, layer)).xy * 2.0 - 1.0) * 1.1; }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	wt = MODEL_NORMAL_MATRIX * TANGENT;
}

void fragment() {
	int kind = int(round(COLOR.a * 8.0));
	vec3 col = unsrgb(COLOR.rgb) * tint;
	vec2 uv = UV;
	vec3 n = normalize(wn);
	float big = texture(grain, wp.xz * 0.021 + wp.y * 0.017).r;
	float fine;
	vec2 bump = vec2(0.0);
	vec3 rock = vec3(0.0);
	float rough = 0.88;
	if (kind == 6) {
		ALBEDO = col;
		EMISSION = col * 1.5;
	} else {
		if (kind == 5) {           // roche : strates, selon la place dans le monde
			vec3 a = abs(n);
			vec2 s = a.x > a.z ? wp.zy : wp.xy;
			if (a.y > 0.75) { s = wp.xz; }
			fine = texture(grain, s * vec2(0.05, 0.16)).r;
			vec2 q = s / 4.6;
			col *= paint(5.0, q, vec3(0.1692, 0.1602, 0.1384)) * (0.8 + 0.4 * fine);
			col *= mix(0.8, 1.06, smoothstep(0.0, 7.0, wp.y));
			vec2 r = relief(5.0, q) * (a.y > 0.75 ? 0.4 : 1.0);      // repère du monde : le relief se pose directement sur la normale
			vec3 across = a.y > 0.75 ? vec3(1.0, 0.0, 0.0) : (a.x > a.z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0));
			vec3 rise = a.y > 0.75 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
			rock = across * r.x + rise * r.y;
		} else if (kind == 7) {     // collines lointaines : bois et prairies
			fine = texture(grain, wp.xz * 0.035 + wp.y * 0.02).r;
			float wood = smoothstep(0.46, 0.52, texture(grain, wp.xz * 0.009 + 0.2).r);
			col *= mix(0.95 + 0.2 * fine, 0.42 + 0.5 * fine, wood);
		} else {
			fine = texture(grain, uv * 0.31 + COLOR.rg).r;
			col *= 0.84 + 0.32 * fine;
			if (kind == 1) {       // murs : blocs peints, clairs ou noirs selon la pierre
				float black = step(dot(unsrgb(COLOR.rgb), vec3(0.333)), 0.05);
				vec2 q = uv / mix(3.4, 3.8, black) + COLOR.rg;
				col *= mix(paint(0.0, q, vec3(0.4408, 0.331, 0.1964)), paint(1.0, q, vec3(0.0202, 0.0232, 0.033)), black);
				bump = relief(black, q);
			} else if (kind == 2) {  // planches dans le sens de la longueur
				bool lying = UV2.x >= UV2.y;
				vec2 g = lying ? uv.xy : uv.yx;
				float wide = lying ? UV2.y : UV2.x;
				vec2 q = g / 2.3 + vec2(COLOR.r * 3.0, wide < 0.35 ? 0.085 : 0.0);
				col *= paint(2.0, q, vec3(0.0825, 0.0487, 0.0289));
				vec2 r = relief(2.0, q);
				bump = lying ? r : r.yx;
				rough = 0.8;
			} else if (kind == 3) {  // écailles d'ardoise, pointe vers le bas
				vec2 q = uv / 3.0;
				col *= paint(3.0, q, vec3(0.1744, 0.1754, 0.162));
				bump = relief(3.0, q);
				rough = 0.72;
			} else if (kind == 4) {  // pavés
				vec2 q = wp.xz / 4.2;
				col *= paint(4.0, vec2(q.x, -q.y), vec3(0.2038, 0.1832, 0.1527));
				bump = relief(4.0, vec2(q.x, -q.y));
			}
		}
		// arêtes usées : plus claires, et arrondies par la lumière
		vec2 edge = UV2 - abs(uv);
		float w = clamp(0.3 * min(UV2.x > 0.0 ? UV2.x : 9.0, UV2.y > 0.0 ? UV2.y : 9.0), 0.015, 0.09);
		vec2 near = vec2(UV2.x > 0.0 ? 1.0 - smoothstep(0.0, w, edge.x) : 0.0, UV2.y > 0.0 ? 1.0 - smoothstep(0.0, w, edge.y) : 0.0);
		bump += sign(uv) * near * 0.8;
		if (kind < 4) {
			col = mix(col, col * 1.45 + 0.012, max(near.x, near.y) * smoothstep(0.35, 0.6, fine) * 0.8);
		}
		vec3 side = normalize(wt);
		n = normalize(n + side * bump.x + cross(n, side) * bump.y + rock);
		// pied des murs sali, mousse ou neige sur le dessus
		if (kind != 4 && kind != 7) {
			float low = 1.0 - smoothstep(0.0, 1.5, wp.y + (fine - 0.5) * 0.9);
			col *= 1.0 - 0.26 * low;
			if (kind == 1 || kind == 5) {
				col = mix(col, moss * (0.5 + fine), low * smoothstep(0.46, 0.6, big) * 0.65);
			}
		}
		float top = smoothstep(0.62, 0.86, wn.y);
		if (kind == 5) {
			col = mix(col, moss * (0.65 + 0.7 * fine), top * smoothstep(0.3, 0.45, fine + 0.1));
		}
		if (snow > 0.0 && kind != 4 && kind != 2) {
			col = mix(col, vec3(0.78, 0.85, 0.93), top * snow * smoothstep(0.25, 0.4, fine + 0.12));
		}
		ALBEDO = col;
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	}
	ROUGHNESS = rough;
	SPECULAR = 0.3;
}
