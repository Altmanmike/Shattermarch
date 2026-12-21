shader_type spatial;
// Le terrain : herbe, chemins et brume au sol, avec des bords irréguliers. « plan » : distance au chemin (r) et à la brume (g).
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plan : filter_linear, repeat_disable;
uniform sampler2D grass_skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_skin : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dirt_relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float lush = 1.0;          // 0 : sol sans herbe (sable, neige, cendre), la terre seule
uniform vec2 span;                 // demi-taille couverte par le plan
uniform vec3 grass0 : source_color;
uniform vec3 grass1 : source_color;
uniform vec3 road : source_color;
uniform vec3 haze : source_color;
uniform float snow = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec2 p = wp.xz;
	float big = texture(grain, p * 0.011).r;
	float mid = texture(grain, p * 0.06 + 0.3).r;
	float fine = texture(grain, p * 0.43).r;
	vec3 col = mix(grass0, grass1, smoothstep(0.32, 0.68, big * 0.7 + mid * 0.3));
	col = mix(col, vec3(0.74, 0.81, 0.9), snow * smoothstep(0.3, 0.6, mid + 0.12) * 0.75);
	vec2 turf = p / 5.0;
	vec2 soil = mat2(vec2(0.83, 0.56), vec2(-0.56, 0.83)) * p / 6.5;      // de biais : les ornières de l'image ne suivent aucun axe
	vec3 green = texture(grass_skin, turf).rgb / vec3(0.1719, 0.2246, 0.0691);
	vec3 earth = texture(dirt_skin, soil).rgb / vec3(0.293, 0.1988, 0.1087);
	float green_l = dot(green, vec3(0.3, 0.6, 0.1));
	float earth_l = dot(earth, vec3(0.3, 0.6, 0.1));
	col *= mix(mix(vec3(earth_l), earth, 0.35), mix(vec3(green_l), green, 0.4), lush) * mix(1.0, 0.75 + 0.25 / max(green_l, 0.3), snow);
	col *= 0.82 + 0.3 * fine;
	vec2 at = p / span * 0.5 + 0.5;
	vec4 m = (abs(p.x) < span.x && abs(p.y) < span.y) ? texture(plan, at) : vec4(1.0);
	float way = m.r * 8.0 + (mid - 0.5) * 2.6 + (fine - 0.5) * 0.9;        // mètres depuis l'axe du chemin
	vec3 dirt = road * mix(vec3(earth_l), earth, 0.4) * (0.74 + 0.36 * mid + 0.12 * fine);
	dirt *= mix(0.84, 1.0, smoothstep(0.35, 1.0, abs(abs(m.r * 8.0) - 1.2)));    // ornières
	float edge = smoothstep(3.5, 2.5, way);
	col = mix(col, col * 0.62, smoothstep(4.4, 3.3, way) * (1.0 - edge));
	col = mix(col, dirt, edge);
	col = mix(col, haze * (0.75 + 0.5 * fine), smoothstep(0.5, 0.2, m.g + (mid - 0.5) * 0.35) * 0.85);
	vec2 r = mix(texture(dirt_relief, soil).xy, texture(grass_relief, turf).xy, lush * (1.0 - edge)) * 2.0 - 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(wn + vec3(r.x, 0.0, -r.y) * 0.7), 0.0)).xyz);
	ALBEDO = col * 0.85;
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
