shader_type canvas_item;
// Titres en dégradé, du haut vers le bas ; le contour sombre garde sa couleur.
uniform vec4 top : source_color = vec4(1.0, 0.9, 0.6, 1.0);
uniform vec4 bottom : source_color = vec4(0.88, 0.44, 0.16, 1.0);
uniform float high = 40.0;
varying float y;
void vertex() { y = VERTEX.y; }
void fragment() {
	vec4 c = COLOR;
	if (dot(c.rgb, vec3(0.333)) > 0.33) {
		c.rgb = mix(top.rgb, bottom.rgb, clamp(y / high, 0.0, 1.0));
	}
	COLOR = c;
}
