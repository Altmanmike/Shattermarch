shader_type spatial;
render_mode cull_disabled;
// Pièces sculptées : leur propre texture. La pierre prend la couleur des murs (ou des rochers) de la carte, les tuiles celle des toits ;
// le bois, la paille et la toile gardent la leur.
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D skin_relief : filter_linear_mipmap_anisotropic;
uniform vec3 wall : source_color;
uniform vec3 roof : source_color;
uniform vec3 mean = vec3(0.33, 0.27, 0.2);       // couleur moyenne de la pierre dans la texture
uniform float own = 0.0;                          // 1 : rien n'est teinté
uniform vec3 band : source_color = vec3(0.0);     // tente : couleur du camp, sur ses bandes grises
uniform float banded = 0.0;
uniform float striped = 0.0;                      // étal : rayures rouges à la couleur « band »
uniform float glow = 0.0;
uniform float leaf = 0.0;                         // feuillage : vert de la texture remplacé par celui de la carte (couleur « wall »)
uniform vec3 leaf_mean = vec3(0.047, 0.109, 0.039);                         // vitres éclairées
uniform float snow = 0.0;
varying vec3 wn;
void vertex() { wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec3 t = texture(skin, UV).rgb;
	float hi = max(t.r, max(t.g, t.b));
	float sat = (hi - min(t.r, min(t.g, t.b))) / max(hi, 0.001);
	float l = dot(t, vec3(0.3, 0.6, 0.1));
	float red = smoothstep(2.2, 3.4, t.r / max(t.g, 0.004)) * smoothstep(0.03, 0.08, t.r) * (1.0 - own);
	float stone = (1.0 - smoothstep(0.6, 0.72, sat)) * (1.0 - own);
	float lum = l / dot(mean, vec3(0.3, 0.6, 0.1));
	vec3 c = mix(t, wall * mix(vec3(lum), t / mean, 0.45), stone);
	c = mix(c, roof * clamp(t.r / 0.28, 0.2, 1.8), red);
	float green = leaf * smoothstep(1.05, 1.3, t.g / max(t.r, 0.003)) * step(t.b, t.g);
	float gl = dot(t, vec3(0.3, 0.6, 0.1)) / dot(leaf_mean, vec3(0.3, 0.6, 0.1));
	c = mix(c, wall * mix(vec3(gl), t / leaf_mean, 0.35), green);
	float cloth = banded * (1.0 - smoothstep(0.2, 0.3, l)) * (1.0 - smoothstep(0.45, 0.6, sat)) * smoothstep(0.02, 0.05, l);
	c = mix(c, band * clamp(l / 0.11, 0.35, 1.5), cloth);
	c = mix(c, band * clamp(t.r / 0.34, 0.3, 1.6), striped * smoothstep(3.0, 4.2, t.r / max(t.g, 0.004)) * smoothstep(0.03, 0.08, t.r));
	float pane = glow * smoothstep(0.55, 0.7, sat) * smoothstep(0.3, 0.5, t.r);
	c = mix(c, vec3(0.78, 0.85, 0.93), snow * smoothstep(0.55, 0.8, wn.y));
	ALBEDO = c;
	EMISSION = t * pane * 1.3;
	NORMAL_MAP = texture(skin_relief, UV).rgb;
	ROUGHNESS = 0.88;
	SPECULAR = 0.3;
}
