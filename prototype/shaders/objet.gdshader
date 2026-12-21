shader_type spatial;
// Objets modelés par modeles/objets.py : couleurs sur les sommets. UV.x : couleur du camp, UV.y : lumière propre. Transparence .5 : tissu.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 team : source_color = vec3(1.0);
uniform vec3 roof : source_color = vec3(1.0);   // UV.x = .5 : couleur des toits
uniform float ice = 0.0;                   // 1 : glace, translucide sur les bords
uniform float hang = 0.0;                  // bannière qui pend : hauteur de son attache
uniform float fly = 0.0;                   // 1 : fanion tenu par son mât
uniform float plain = 0.0;                 // 1 : forme simple, sans ces UV
uniform float snow = 0.0;
varying vec3 op;
varying vec3 wn;
void vertex() {
	op = VERTEX;
	if (COLOR.a < 0.75) {
		float seat = MODEL_MATRIX[3].x * 1.7 + MODEL_MATRIX[3].z;
		if (hang > 0.0) {
			float k = clamp((hang - VERTEX.y) / 2.4, 0.0, 1.2);
			VERTEX.z += k * (sin(TIME * 1.7 + VERTEX.y * 2.2 + seat) * 0.13 + sin(TIME * 2.9 + VERTEX.x * 3.0 + VERTEX.y * 1.3 + seat) * 0.06);
			VERTEX.z -= k * 0.17;                  // elle flotte devant son mât, jamais à travers
			VERTEX.x += k * sin(TIME * 1.1 + seat) * 0.05;
			NORMAL = normalize(NORMAL + vec3(cos(TIME * 2.9 + VERTEX.x * 3.0 + seat) * 0.3, cos(TIME * 1.7 + VERTEX.y * 2.2 + seat) * 0.3, 0.0) * k);
		} else if (fly > 0.0) {
			float k = clamp(VERTEX.x / 0.75, 0.0, 1.0);
			VERTEX.z += k * (sin(TIME * 5.0 - VERTEX.x * 8.0 + seat) * 0.075 + sin(TIME * 3.1 - VERTEX.x * 4.0 + VERTEX.y * 3.0) * 0.04);
			VERTEX.y -= k * k * (0.07 + 0.03 * sin(TIME * 1.3 + seat));
			NORMAL = normalize(NORMAL + vec3(-cos(TIME * 5.0 - VERTEX.x * 8.0 + seat) * 0.5, 0.0, 0.0) * k);
		}
	}
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	float own = step(0.75, UV.x);
	float tile = step(0.25, UV.x) * (1.0 - own);
	vec3 c = plain > 0.5 ? team : COLOR.rgb * mix(vec3(1.0), team, own) * mix(vec3(1.0), roof, tile);
	float n = texture(grain, op.xy * 0.45 + op.z * 0.31).r;
	float f = texture(grain, op.zy * 1.6 + op.x * 0.9).r;
	c *= 0.74 + 0.36 * n + 0.2 * f;                       // coups de pinceau
	c = mix(c, vec3(0.8, 0.86, 0.94), snow * smoothstep(0.55, 0.85, wn.y) * (1.0 - ice));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float crack = ice * smoothstep(0.04, 0.0, abs(n - 0.5));
	ALBEDO = mix(c, vec3(0.93, 0.98, 1.0), max(crack * 0.6, ice * rim * 0.7));
	EMISSION = (plain > 0.5 ? vec3(0.0) : COLOR.rgb * UV.y * 2.6) + ice * (vec3(0.25, 0.55, 0.85) * (0.12 + rim * 0.55));
	ROUGHNESS = mix(0.82, 0.16, ice);
	SPECULAR = mix(0.3, 0.6, ice);
}
