extends Control
## Un continent vu de dessus : territoires à la couleur de leur camp, front, votes. Sert au menu et entre deux batailles.

signal picked(map: String)

const D := preload("res://scripts/data.gd")
const UI := preload("res://scripts/ui.gd")
const War := preload("res://scripts/war.gd")
const World := preload("res://scripts/world.gd")
const SHADER := """shader_type canvas_item;
uniform sampler2D data : filter_nearest;
uniform sampler2D soft : filter_linear;
uniform sampler2D paint : source_color, filter_linear;   // carte peinte
uniform float painted = 0.0;
uniform vec4 soil[7];
uniform vec4 camp[7];
uniform float glow[7];
void fragment() {
	int i = int(round(texture(data, UV).r * 255.0 / 40.0));
	vec3 d = texture(soft, UV).rgb;
	float ink = smoothstep(0.02, 0.12, d.b);
	vec3 c;
	if (i == 0) {
		float shore = smoothstep(0.0, 1.0, d.b);
		c = mix(vec3(0.30, 0.40, 0.42), vec3(0.09, 0.14, 0.19), shore) * (0.92 + 0.16 * d.g);
		float ring = smoothstep(0.06, 0.0, abs(d.b - 0.5)) * 0.12;
		c += ring;
	} else {
		vec3 t = camp[i].rgb;
		c = mix(soil[i].rgb, t, 0.34) * (0.5 + d.g);
		vec3 art = texture(paint, UV).rgb;
		float lit = dot(art, vec3(0.3, 0.6, 0.1));
		c = mix(c, mix(art, t * (0.35 + lit), 0.3), painted);     // le dessin, voilé à la couleur du camp
		c = mix(t * 1.05, c, smoothstep(0.1, 0.62, d.b));
		c = mix(vec3(0.13, 0.04, 0.08), c, ink);
		c += glow[i] * vec3(0.20, 0.17, 0.12);
	}
	COLOR = vec4(c, 1.0);
}"""

static var pixels := {}       # images gardées en mémoire, pour savoir où l'on clique

var state := {}               # voir war.gd ; vide : état de départ
var land := {}
var chosen := ""
var open: Array = []          # territoires cliquables ; vide : tous
var votes := {}
var sea: TextureRect
var ink: Control
var over := ""


func setup(s: Dictionary) -> void:
	state = s
	land = War.find(s.id)
	var f := "res://images/continents/%s.png" % s.id
	if sea == null:
		sea = TextureRect.new()
		sea.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sea.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(sea)
		sea.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		var sh := Shader.new()
		sh.code = SHADER
		var k := ShaderMaterial.new()
		k.shader = sh
		sea.material = k
		ink = Control.new()
		ink.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(ink)
		ink.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		ink.draw.connect(_paint)
	sea.texture = load(f)
	var art := "res://images/continents/%s_peint.png" % s.id
	var has_art := ResourceLoader.exists(art)
	sea.material.set_shader_parameter("painted", 1.0 if has_art else 0.0)
	if has_art:
		sea.material.set_shader_parameter("paint", load(art))
	if not pixels.has(s.id):
		pixels[s.id] = sea.texture.get_image()
	for k in ["data", "soft"]:
		sea.material.set_shader_parameter(k, sea.texture)
	var soil := [Color.BLACK]
	for t in land.territoires:
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://cartes/%s.json" % t.carte))
		var tone: Dictionary = World.TONES[d.get("ambiance", "automne")]
		t.nom = d.nom
		t.points = d.points.size()
		soil.append(Color(tone.grass0).lerp(Color(tone.grass1), 0.6))
	sea.material.set_shader_parameter("soil", soil)


func at(u: Array) -> Vector2:
	return Vector2(u[0], u[1]) * size


func under(p: Vector2) -> String:
	if state.is_empty() or not Rect2(Vector2.ZERO, size).has_point(p):
		return ""
	var im: Image = pixels[state.id]
	var i := roundi(im.get_pixelv(Vector2i(p / size * Vector2(im.get_size() - Vector2i.ONE))).r * 255.0 / 40.0)
	return land.territoires[i - 1].carte if i > 0 else ""


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		over = under(e.position)
		if not open.is_empty() and not open.has(over):
			over = ""
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if over != "" else CURSOR_ARROW
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and over != "":
			preload("res://scripts/sfx.gd").ui(self, "clic", -8.0)
			picked.emit(over)


func _process(_d: float) -> void:
	if state.is_empty():
		return
	var camp := [Color.BLACK]
	var glow := [0.0]
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
	for t in land.territoires:
		camp.append(D.TEAM_COLOR[int(state.owner[t.carte])])
		var g := 0.0
		if t.carte == over:
			g += 0.45
		if t.carte == chosen:
			g += 0.6
		if open.has(t.carte):
			g += 0.35 * beat
		glow.append(g)
	sea.material.set_shader_parameter("camp", camp)
	sea.material.set_shader_parameter("glow", glow)
	ink.queue_redraw()


func _paint() -> void:
	var places := {}
	for t in land.territoires:
		places[t.carte] = at(t.pos)
	for l in land.liens:
		var a: Vector2 = places[l[0]]
		var b: Vector2 = places[l[1]]
		var front: bool = int(state.owner[l[0]]) != int(state.owner[l[1]])
		var d := (b - a).normalized()
		ink.draw_dashed_line(a + d * 34, b - d * 34, Color(1, 0.96, 0.9, 0.75 if front else 0.25), 3.0 if front else 2.0, 9.0, true, true)
	var font := UI.bold_font()
	for t in land.territoires:
		var p: Vector2 = places[t.carte]
		var c: Color = D.TEAM_COLOR[int(state.owner[t.carte])]
		var here: bool = t.carte == state.target
		ink.draw_circle(p, 19, UI.DEEP, true, -1, true)
		ink.draw_circle(p, 16, UI.GOLD if t.carte == chosen else c, true, -1, true)
		if here:                  # épées croisées : la bataille est là
			for s in [-1.0, 1.0]:
				ink.draw_line(p + Vector2(-8 * s, 8), p + Vector2(8 * s, -9), UI.DEEP, 3.5, true)
				ink.draw_line(p + Vector2(-8.5 * s, 2), p + Vector2(-2.5 * s, 8), UI.DEEP, 3, true)
		else:
			var w := font.get_string_size(str(t.points), HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
			ink.draw_string(font, p + Vector2(-w / 2, 7), str(t.points), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UI.DEEP)
		var many: int = votes.get(t.carte, 0)
		var name_: String = t.nom
		if many > 0:
			var v := "%d vote%s" % [many, "s" if many > 1 else ""]
			var long_v := font.get_string_size(v, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			ink.draw_rect(Rect2(p.x - long_v / 2 - 8, p.y + 48, long_v + 16, 22), UI.GOLD)
			ink.draw_string(font, Vector2(p.x - long_v / 2, p.y + 65), v, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UI.DEEP)
		var f := UI.title_font()
		var px := 22 if size.x > 700 else 18
		var long := f.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var q := Vector2(clampf(p.x - long / 2, 6, size.x - long - 6), p.y + 42)
		ink.draw_string_outline(f, q, name_, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 7, Color(UI.DEEP, 0.9))
		ink.draw_string(f, q, name_, HORIZONTAL_ALIGNMENT_LEFT, -1, px, UI.GOLD if t.carte == chosen else UI.INK)
	ink.draw_rect(Rect2(Vector2.ZERO, size), Color(UI.GOLD, 0.5), false, 2)
