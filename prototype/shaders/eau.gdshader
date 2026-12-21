shader_type spatial;
render_mode cull_disabled;
// Eau du canal et de la mer : vaguelettes, reflets, écume sur les bords.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec2 half_map = vec2(0.0);      // mer : demi-taille du terrain
uniform float clear = 0.0;
uniform vec3 deep : source_color = vec3(0.1, 0.298, 0.396);
uniform vec3 light : source_color = vec3(0.203, 0.481, 0.545);
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float high(vec2 p) { return texture(noise, p * 0.05 + TIME * vec2(0.012, 0.008)).r + 0.5 * texture(noise, p * 0.13 - TIME * vec2(0.016, 0.021)).r; }
void fragment() {
	float h = high(w.xz);
	float calm = 1.0 - smoothstep(60.0, 260.0, length(VERTEX));
	vec3 n = normalize(vec3((h - high(w.xz + vec2(0.35, 0.0))) * 2.2 * calm, 1.0, (h - high(w.xz + vec2(0.0, 0.35))) * 2.2 * calm));
	float a = texture(noise, w.xz * 0.045 + TIME * vec2(0.012, 0.008)).r;
	float b = texture(noise, w.xz * 0.07 - TIME * vec2(0.010, 0.014)).r;
	float foam = smoothstep(0.035, 0.0, abs(a - b)) * 0.35 * calm;
	vec2 reef = abs(w.xz) - half_map;             // ressac le long des récifs
	float off = length(max(reef, 0.0)) + (a - 0.5) * 5.0 + sin(TIME * 0.7 + w.x * 0.15 + w.z * 0.12) * 0.7;
	foam = max(foam, smoothstep(9.5, 6.0, off) * smoothstep(0.3, 0.62, h * 0.75) * 0.75 * step(0.5, half_map.x));
	float fres = pow(1.0 - clamp(dot(normalize(VIEW), normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)), 0.0, 1.0), 4.0);
	vec3 c = mix(deep, light, clamp(h * 0.8, 0.0, 1.0));
	ALBEDO = mix(mix(c, vec3(0.3, 0.45, 0.55), fres * 0.5), vec3(0.75, 0.85, 0.87), foam);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = mix(0.08, 0.7, foam);
	SPECULAR = 0.6;
	ALPHA = mix(1.0, mix(0.82, 0.95, fres), clear);
}
