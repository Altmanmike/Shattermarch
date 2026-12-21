shader_type canvas_item;
// Panneaux en verre dépoli : le fond (transparent) laisse voir le décor flouté derrière, teinté de sa couleur ; les bords restent nets.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
void fragment() {
	if (COLOR.a < 0.98) {
		vec3 behind = textureLod(screen, SCREEN_UV, 3.2).rgb;
		COLOR = vec4(mix(behind * 0.8, COLOR.rgb, COLOR.a), 1.0);
	}
}
