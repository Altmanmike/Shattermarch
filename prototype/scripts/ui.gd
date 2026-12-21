extends RefCounted
## Style commun des menus : lie-de-vin, safran et turquoise, comme le concept. Et le dessin des cartes vues de dessus.

const BG := Color("34101d")
const DEEP := Color("260a14")
const UP := Color("4a1a2a")
const INK := Color("fbeee6")
const SOFT := Color("e2c3bd")
const GOLD := Color("f6b73c")
const TEAL := Color("4cc3cf")

static var _theme: Theme
const S := preload("res://scripts/settings.gd")

## Les quatre styles des menus : couleurs des fonds en dégradé (du haut vers le bas, ou de gauche à droite pour « h »), des bords et des titres.
const LOOKS := {
	"enluminure": {"name": "Enluminure", "panel": ["4f1a2c", "2b0b17", "14040a"], "edge": "c9963f", "double": true, "corners": true,
		"button": ["3d1423", "24070f"], "button_edge": "8a6326", "hover": ["5a1f33", "331019"], "hover_edge": "e3b55c", "text": "f2dca8",
		"on": ["b07a26", "f8dd8c", "d8a447", "fff0b8", "b98330"], "on_h": true, "on_edge": "fff0c0", "glow": "f0be5a", "title": ["fbe29a", "b07a26"], "fill": ["b07a26", "fbe29a"]},
	"braise": {"name": "Braise", "panel": ["5c1b31", "2c0b17", "160409"], "edge": "f6b73c8c", "shine": "ffd68c59",
		"button": ["6e2441", "3b1123"], "button_h": true, "bar": "f6b73c8c", "hover": ["a23d58", "5c1b31"], "hover_h": true, "hover_bar": "f6b73c",
		"on": ["ffd978", "f2a535", "d4761d"], "on_edge": "fff3d6", "glow": "f6b73c", "title": ["ffe7a8", "e0702a"], "fill": ["d4761d", "ffd978"]},
	"crepuscule": {"name": "Crépuscule", "panel": ["3a1c52", "5a1a34", "8a3b22"], "edge": "ffc89666",
		"button": ["5a286e", "3c1432"], "button_h": true, "bar": "6fe0e873", "hover": ["7b3a8e", "5a1a44"], "hover_h": true, "hover_bar": "6fe0e8",
		"on": ["7be6ee", "2f9aac"], "on_h": true, "on_edge": "e8fdff", "on_text": "13202a", "glow": "6fe0e8", "title": ["ffe3c4", "ff9a5a"], "fill": ["ff9a5a", "7be6ee"]},
	"verre": {"name": "Verre dépoli", "panel": ["ffffff24", "3c10228c", "16040bb3"], "edge": "ffffff52", "shine": "ffffff80", "blur": true,
		"button": ["ffffff29", "ffffff0a"], "button_edge": "ffffff38", "hover": ["ffffff4d", "ffffff1a"], "hover_edge": "ffffff99", "text": "ffffff",
		"on": ["ffdc8cf2", "f6aa3cd9"], "on_edge": "fff6dc", "glow": "ffc864", "title": ["ffffff", "ffe2b0"], "fill": ["ffffffa6", "ffffff"]},
	# cadres peints (images/cadres) : bois, fer et cuivre
	"forge": {"name": "Forge", "art": true, "panel": ["1a1418", "120d11"], "edge": "a8553a", "shine": "e0906040",
		"button": ["3a281c", "21160f"], "button_edge": "6e4030", "hover": ["5c3a26", "352116"], "hover_edge": "e8825a", "text": "f2dcc8",
		"on": ["ffb48a", "e0703f", "b04a26"], "on_edge": "ffe0c8", "on_text": "fff4ea", "glow": "ff8a5a", "title": ["ffd9b8", "c8633a"], "fill": ["a8482a", "ffa070"]},
}


static func look() -> Dictionary:
	return LOOKS.get(S.opt.get("menus", "enluminure"), LOOKS.enluminure)


static func colors(l: Array) -> Array:
	return l.map(func(c): return Color(c))


## Fond en dégradé, bords simples ou doubles, liseré clair en haut, barre d'accent à gauche, halo, coins ornés.
class Glaze extends StyleBox:
	var stops: Array = []         # couleurs réparties régulièrement
	var across := false           # de gauche à droite
	var edge := Color.TRANSPARENT
	var edge_w := 1.0
	var double := false
	var corners := false
	var shine := Color.TRANSPARENT
	var bar := Color.TRANSPARENT
	var bar_w := 4.0
	var glow := Color.TRANSPARENT

	func _draw(ci: RID, r: Rect2) -> void:
		var rs := RenderingServer
		if glow.a > 0.0:
			for k in 5:               # halo doux : des couches de plus en plus larges et pâles
				rs.canvas_item_add_rect(ci, r.grow(1.5 + k * 2.5), Color(glow, glow.a * (0.1 - k * 0.018)))
		var n := stops.size()
		for i in n - 1:
			var a := float(i) / (n - 1)
			var b := float(i + 1) / (n - 1)
			var p: PackedVector2Array
			var c: PackedColorArray
			if across:
				p = [Vector2(r.position.x + r.size.x * a, r.position.y), Vector2(r.position.x + r.size.x * b, r.position.y), Vector2(r.position.x + r.size.x * b, r.end.y), Vector2(r.position.x + r.size.x * a, r.end.y)]
				c = [stops[i], stops[i + 1], stops[i + 1], stops[i]]
			else:
				p = [Vector2(r.position.x, r.position.y + r.size.y * a), Vector2(r.end.x, r.position.y + r.size.y * a), Vector2(r.end.x, r.position.y + r.size.y * b), Vector2(r.position.x, r.position.y + r.size.y * b)]
				c = [stops[i], stops[i], stops[i + 1], stops[i + 1]]
			rs.canvas_item_add_polygon(ci, p, c)
		if shine.a > 0.0:
			rs.canvas_item_add_rect(ci, Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), shine)
		if bar.a > 0.0:
			rs.canvas_item_add_rect(ci, Rect2(r.position, Vector2(bar_w, r.size.y)), bar)
		if edge.a > 0.0:
			_frame(ci, r, edge, edge_w)
			if double:
				_frame(ci, r.grow(-4.0), Color(edge, edge.a * 0.6), 1.0)
		if corners and r.size.x > 120.0 and r.size.y > 80.0:
			for s in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				var o: Vector2 = Vector2(r.position.x if s.x > 0 else r.end.x, r.position.y if s.y > 0 else r.end.y) + s * 4.0
				rs.canvas_item_add_polyline(ci, [o + Vector2(0, 15) * s, o + Vector2(0, 4) * s, o + Vector2(4, 0) * s, o + Vector2(15, 0) * s], [Color("f8dd8c")], 2.0, true)
				rs.canvas_item_add_circle(ci, o + Vector2(4, 4) * s, 2.0, Color("fff0b8"))

	func _frame(ci: RID, r: Rect2, c: Color, w: float) -> void:
		var rs := RenderingServer
		rs.canvas_item_add_rect(ci, Rect2(r.position, Vector2(r.size.x, w)), c)
		rs.canvas_item_add_rect(ci, Rect2(r.position.x, r.end.y - w, r.size.x, w), c)
		rs.canvas_item_add_rect(ci, Rect2(r.position, Vector2(w, r.size.y)), c)
		rs.canvas_item_add_rect(ci, Rect2(r.end.x - w, r.position.y, w, r.size.y), c)


## Habillage d'un élément selon le style choisi. role : panel, card (bloc d'aide), inner (encart sombre), button, main (bouton principal),
## choice (petit choix des réglages), key (touche), field (saisie). state : normal, hover, on, off.
static func box(role: String, state := "normal", pad := Vector2(18, 9)) -> StyleBox:
	var l := look()
	if l.get("art", false) and role in ["panel", "card", "button", "main"] and state != "off":
		var a := StyleBoxTexture.new()
		var big := role in ["panel", "card"]
		a.texture = load("res://images/cadres/%s.png" % ("panneau" if big else ("bouton_on" if role == "main" or state in ["on", "hover"] else "bouton")))
		a.set_texture_margin_all(34.0 if role == "panel" else 24.0)
		if not big:
			a.texture_margin_left = 34.0
			a.texture_margin_right = 34.0
			if state == "hover" and role != "main":
				a.modulate_color = Color(0.85, 0.8, 0.8)
		a.content_margin_left = maxf(pad.x, 30.0 if big else 18.0)
		a.content_margin_right = a.content_margin_left
		a.content_margin_top = maxf(pad.y, (12.0 if role == "card" else 17.0) if big else 6.0)
		a.content_margin_bottom = a.content_margin_top
		return a
	var g := Glaze.new()
	g.content_margin_left = pad.x
	g.content_margin_right = pad.x
	g.content_margin_top = pad.y
	g.content_margin_bottom = pad.y
	if role in ["panel", "card", "inner"]:
		g.stops = colors(l.panel)
		if role == "inner":
			g.stops = g.stops.map(func(c): return c.darkened(0.35))
		g.edge = Color(l.edge)
		g.double = l.get("double", false) and role == "panel"
		g.corners = l.get("corners", false) and role == "panel"
		g.shine = Color(l.get("shine", "00000000"))
		if role == "card":
			g.bar = Color(l.get("glow", "f6b73c"))
		return g
	if role == "field":
		g.stops = colors(l.button).map(func(c): return c.darkened(0.4))
		g.edge = Color(l.get("button_edge", l.edge)) if state != "on" else Color(l.glow)
		return g
	var main := role == "main" or state == "on"
	if main and state == "hover":
		state = "on"
	if state == "off":
		g.stops = [Color(0.1, 0.03, 0.05, 0.7), Color(0.08, 0.02, 0.04, 0.7)]
		return g
	var k: String = "on" if main else ("hover" if state == "hover" else "button")
	g.stops = colors(l[k])
	g.across = l.get(k + "_h", false)
	g.edge = Color(l.get(k + "_edge", "00000000"))
	g.bar = Color(l.get("bar" if k == "button" else "hover_bar", "00000000")) if not main and role != "choice" else Color.TRANSPARENT
	g.shine = Color(1, 1, 1, 0.22) if k != "button" else Color(1, 1, 1, 0.08)
	if main and role != "choice":
		g.glow = Color(l.glow)
		if state == "on" and role == "main":
			g.glow.a = 1.4
	elif k == "hover" and role != "choice":
		g.glow = Color(l.glow, 0.45)
	return g


static func text_on() -> Color:
	return Color(look().get("on_text", "2a0a14"))


static func text_off() -> Color:
	return Color(look().get("text", "fbeee6"))


## Change de style : le thème est refait, les panneaux suivent.
static func restyle() -> void:
	_theme = null


## Verre dépoli : les panneaux floutent ce qu'il y a derrière eux. À appeler sur une page qui vient d'être construite.
static var blur: ShaderMaterial
static func dress(n: Node) -> void:
	if not look().get("blur", false):
		return
	if blur == null:
		blur = ShaderMaterial.new()
		blur.shader = load("res://shaders/flou.gdshader")
	for p in n.find_children("*", "PanelContainer", true, false):
		p.material = blur


static func title_paint() -> ShaderMaterial:
	var k := ShaderMaterial.new()
	k.shader = load("res://shaders/titre.gdshader")
	k.set_shader_parameter("top", Color(look().title[0]))
	k.set_shader_parameter("bottom", Color(look().title[1]))
	return k
static var _title: SystemFont
static var _body: FontVariation
static var _bold: FontVariation


static func title_font() -> Font:
	if _title == null:
		_title = SystemFont.new()
		_title.font_names = PackedStringArray(["Grenze Gotisch", "Palatino Linotype", "Book Antiqua", "Georgia", "serif"])
		_title.font_weight = 700
	return _title


static func body_font() -> Font:
	if _body == null:
		_body = _text(500)
	return _body


## Pour les textes posés sur le jeu : plus épais, donc lisibles avec leur contour.
static func bold_font() -> Font:
	if _bold == null:
		_bold = _text(700)
	return _bold


static func _text(weight: int) -> FontVariation:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Alegreya Sans", "Candara", "Trebuchet MS", "Segoe UI", "sans-serif"])
	f.font_weight = weight
	var v := FontVariation.new()
	v.base_font = f
	v.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}   # chiffres tous à la même hauteur
	return v


static func flat(c: Color, edge := Color.TRANSPARENT, left := 0, all := 0, pad := Vector2(18, 9)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = edge
	s.set_border_width_all(all)
	if left > 0:
		s.border_width_left = left
	s.set_corner_radius_all(3)
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	return s


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 19
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("normal", "Button", box("button"))
	t.set_stylebox("hover", "Button", box("button", "hover"))
	t.set_stylebox("pressed", "Button", box("button", "on"))
	t.set_stylebox("hover_pressed", "Button", box("button", "on"))
	t.set_stylebox("disabled", "Button", box("button", "off"))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", text_off())
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", text_on())
	t.set_color("font_hover_pressed_color", "Button", text_on())
	t.set_color("font_disabled_color", "Button", Color(SOFT, 0.45))
	t.set_stylebox("panel", "PanelContainer", box("panel", "normal", Vector2(28, 22)))
	t.set_stylebox("normal", "LineEdit", box("field", "normal", Vector2(14, 9)))
	t.set_stylebox("focus", "LineEdit", box("field", "on", Vector2(14, 9)))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_stylebox("slider", "HSlider", flat(Color(DEEP, 0.95), Color.TRANSPARENT, 0, 0, Vector2(4, 4)))
	t.set_stylebox("grabber_area", "HSlider", flat(GOLD, Color.TRANSPARENT, 0, 0, Vector2(4, 4)))
	t.set_stylebox("grabber_area_highlight", "HSlider", flat(GOLD.lightened(0.2), Color.TRANSPARENT, 0, 0, Vector2(4, 4)))
	_theme = t
	return t


## Petit signe blanc (images/signes) teinté : piece, epee, bouclier, coeur, botte, crane, drapeau, sablier, sac, tour, goutte, couronne.
static var signs := {}
static func sign_(ci: CanvasItem, n: String, r: Rect2, c := INK) -> void:
	if not signs.has(n):
		signs[n] = load("res://images/signes/%s.png" % n)
	ci.draw_texture_rect(signs[n], Rect2(r.position + Vector2(1, 1.5), r.size), false, Color(0.08, 0.02, 0.04, 0.75 * c.a))
	ci.draw_texture_rect(signs[n], r, false, c)


## Cadre peint étiré (images/cadres) : barre, case_fine ou panneau_fin. « r » : l'intérieur ; le cadre dépasse autour.
static var frames := {}
static func frame(ci: CanvasItem, n: String, r: Rect2) -> void:
	if not frames.has(n):
		var s := StyleBoxTexture.new()
		s.texture = load("res://images/cadres/%s.png" % n)
		var m: Array = {"barre": [34, 12], "case_fine": [12, 12], "panneau_fin": [18, 18]}[n]
		s.texture_margin_left = m[0]
		s.texture_margin_right = m[0]
		s.texture_margin_top = m[1]
		s.texture_margin_bottom = m[1]
		frames[n] = s
	var g: Vector2 = {"barre": Vector2(25, 9), "case_fine": Vector2(5, 5), "panneau_fin": Vector2(11, 11)}[n]
	(frames[n] as StyleBoxTexture).draw(ci.get_canvas_item(), r.grow_individual(g.x, g.y, g.x, g.y))


## Étiquette du type d'un héros : son signe et son nom, à sa couleur.
class TypeTag extends Control:
	var kind := "tank"
	var px := 18

	func _init(k: String, size_ := 18) -> void:
		kind = k
		px = size_
		var t: Array = preload("res://scripts/data.gd").TYPES[k]
		custom_minimum_size = Vector2(px * 1.9 + preload("res://scripts/ui.gd").bold_font().get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 12, px * 1.75)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		mouse_filter = Control.MOUSE_FILTER_STOP
		tooltip_text = t[3]

	func _draw() -> void:
		var t: Array = preload("res://scripts/data.gd").TYPES[kind]
		var c: Color = t[2]
		draw_rect(Rect2(Vector2.ZERO, custom_minimum_size), Color(0.07, 0.02, 0.04, 0.75))
		draw_rect(Rect2(Vector2.ZERO, custom_minimum_size), Color(c, 0.75), false, 1.5)
		preload("res://scripts/ui.gd").sign_(self, t[1], Rect2(8, px * 0.3, px * 1.15, px * 1.15), c)
		draw_string(preload("res://scripts/ui.gd").bold_font(), Vector2(px * 1.9 + 2, px * 1.24), t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)




## Le logo du jeu, large de « wide » pixels.
static func logo(parent: Node, wide: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://images/ecrans/logo.png")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(wide, wide * t.texture.get_height() / t.texture.get_width())
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


# --- petits éléments ----------------------------------------------------------
static func label(parent: Node, t: String, size := 19, c := INK, title := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	if title:
		l.add_theme_font_override("font", title_font())
		if c == GOLD:          # titre en dégradé, aux couleurs du style
			l.material = title_paint()
			l.resized.connect(func(): l.material.set_shader_parameter("high", l.size.y))
	parent.add_child(l)
	return l


static func para(parent: Node, t: String, size := 19, c := SOFT, width := 0.0) -> Label:
	var l := label(parent, t, size, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l


static func button(parent: Node, t: String, what: Callable, size := 20, least := Vector2(0, 46)) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = least
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(func(): preload("res://scripts/sfx.gd").ui(b, "clic", -8.0))
	b.mouse_entered.connect(func(): preload("res://scripts/sfx.gd").ui(b, "survol", -14.0))
	b.pressed.connect(what)
	parent.add_child(b)
	return b


static func row(parent: Node, gap := 14) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	parent.add_child(h)
	return h


static func column(parent: Node, gap := 10, width := 0.0) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	v.custom_minimum_size.x = width
	parent.add_child(v)
	return v


static func rule(parent: Node, width := 0.0) -> void:
	var r := ColorRect.new()
	r.color = Color(GOLD, 0.45)
	r.custom_minimum_size = Vector2(width, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)


# --- carte vue de dessus ------------------------------------------------------
static func draw_map(ci: CanvasItem, map: Dictionary, o: Vector2, k: float, points := true) -> void:
	var half: Vector2 = map.half
	var at := func(p: Vector3) -> Vector2: return o + (Vector2(p.x, p.z) + half) * k
	var team: Array = preload("res://scripts/data.gd").TEAM_COLOR
	for l in map.lanes:
		for i in range(1, l.path.size()):
			ci.draw_line(at.call(l.path[i - 1]), at.call(l.path[i]), Color(0.9, 0.76, 0.55, 0.45), 3)
	for r in map.mist:
		ci.draw_rect(Rect2(o + (r.position + half) * k, r.size * k), Color(0.81, 0.9, 0.9, 0.25))
	var stone := Color(0.62, 0.5, 0.45, 0.8)
	for e in map.things:
		var p: Vector2 = o + (Vector2(e.pos[0], e.pos[1]) + half) * k
		match e.type:
			"rocher", "tour": ci.draw_circle(p, e.rayon * k, stone)
			"eau": ci.draw_rect(Rect2(p - Vector2(e.taille[0], e.taille[2]) * k / 2, Vector2(e.taille[0], e.taille[2]) * k), Color("2f7f8c", 0.85))
			"bateau", "caisses": ci.draw_circle(p, 1.6 * k, stone)
			"lave": ci.draw_circle(p, e.rayon * k, Color("ff6a20"))
			"etang": ci.draw_circle(p, e.rayon * k, Color(0.66, 0.81, 0.9, 0.5))
			"donjon", "manoir", "courtine", "porterie", "guet", "terrasse", "palissade", "mine":
				var d := Vector2(e.taille[0], e.taille[2]) if e.has("taille") else Vector2({"donjon": 22, "manoir": 14, "porterie": 13.4, "guet": 10}.get(e.type, 9), {"donjon": 22, "manoir": 10, "guet": 10}.get(e.type, 3.5))
				if e.type in ["courtine", "palissade"]:
					d.y = 3.0 if e.type == "courtine" else 1.2
				ci.draw_set_transform(p, -deg_to_rad(e.get("angle", 0.0)))
				ci.draw_rect(Rect2(-d * k / 2, d * k), Color(0.72, 0.62, 0.55, 0.9))
				ci.draw_set_transform(Vector2.ZERO)
			"moulin", "statue", "aiguille": ci.draw_circle(p, (3.2 if e.type == "moulin" else 1.5) * k, stone)
			"champ":
				ci.draw_set_transform(p, -deg_to_rad(e.get("angle", 0.0)))
				ci.draw_rect(Rect2(Vector2(-e.taille[0], -e.taille[2]) * k / 2, Vector2(e.taille[0], e.taille[2]) * k), Color(0.85, 0.68, 0.29, 0.4))
				ci.draw_set_transform(Vector2.ZERO)
			"maison": ci.draw_rect(Rect2(p - Vector2(3, 3) * k, Vector2(6, 6) * k), stone)
			"rempart":
				var d: Vector2 = Vector2(e.taille[0] / 2.0, 0).rotated(-deg_to_rad(e.get("angle", 0.0))) * k
				ci.draw_line(p - d, p + d, Color(0.7, 0.74, 0.85, 0.9), 3)
	for t in 2:
		ci.draw_rect(Rect2(at.call(map.bases[t]) - Vector2(5, 5), Vector2(10, 10)), team[t])
	if points:
		for p in map.points:
			ci.draw_arc(at.call(p.pos), 9.0 * k, 0, TAU, 28, GOLD, 3, true)


## Case carrée avec une icône de compétence.
class Icon extends Button:
	var id := ""
	var vivid := GOLD
	var box := 60.0

	func _draw() -> void:
		preload("res://scripts/icons.gd").draw(self, id, Rect2(Vector2(12, 12), Vector2.ONE * (box - 24)), Color("8c2f1c") if button_pressed else vivid, 1.0, button_pressed, Rect2(Vector2.ZERO, Vector2.ONE * box))
		draw_rect(Rect2(Vector2.ZERO, Vector2.ONE * box), Color(vivid, 0.8), false, 2)
