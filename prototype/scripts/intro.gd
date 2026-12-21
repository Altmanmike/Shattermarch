extends Control
## Introduction : l'histoire de la Marche en tableaux peints, un texte raconté sous chacun.
## Images : images/intro/intro_<nom>.jpg (prompts dans ../concept/prompt-gemini-intro-2026.md). Tant qu'une image manque, une peinture du jeu la remplace.
## Clic, Espace ou flèche : tableau suivant. Échap : passer.

const UI := preload("res://scripts/ui.gd")
const D := preload("res://scripts/data.gd")
const S := preload("res://scripts/settings.gd")
const Sfx := preload("res://scripts/sfx.gd")

## [image, remplaçante, titre, texte, héros montrés, zoom de départ, d'arrivée, glissement]
const PAGES := [
	["marche", "ecrans/fond_menu", "Avant la Brisure",
		"Il n'y avait qu'une terre : la Marche. Ses routes allaient d'une mer à l'autre, ses ports ne fermaient jamais, et tous ses peuples juraient sur une seule couronne.", [], 1.0, 1.12, Vector2(-0.03, 0.0)],
	["brisure", "ecrans/charge_necropole", "La Brisure",
		"Une nuit, la terre se fendit en trois. Le roi disparut avec sa couronne, et les vallées se remplirent d'une brume grise qui ne s'est jamais retirée. Ce qui s'y perd en revient changé, quand il en revient.", [], 1.12, 1.0, Vector2(0.03, 0.01)],
	["continents", "continents/brisemarche_peint", "Trois continents",
		"Des morceaux de la Marche sont nés trois continents. Brisemarche la verte, ses bocages, ses villes et ses ports. Givrombre, la glace au nord, la lave au sud, et des tombes entre les deux. Solambre la dorée, ses sables, sa jungle et ses cités de grès.", [], 1.0, 1.1, Vector2(0.0, -0.03)],
	["coeur", "ecrans/charge_abbaye", "Cœur-de-Brume",
		"Au centre de chaque continent dort un Cœur-de-Brume. Celui qui le tient scelle le continent tout entier. On dit que la brume lui obéit, et que la couronne perdue repose tout au fond.", [], 1.1, 1.0, Vector2(-0.02, 0.02)],
	["factions", "ecrans/affiche", "L'Aurore et la Marée",
		"Deux bannières se sont levées. L'Aurore, couleur safran, veut rebâtir la Marche d'autrefois sous un seul roi. La Marée, couleur turquoise, jure qu'aucun roi ne reprendra jamais une terre devenue libre. Entre elles, chaque colline se dispute.", [], 1.0, 1.1, Vector2(0.02, 0.0)],
	["heros1", "ecrans/charge_base", "Ceux que la Brisure a changés",
		"Ce ne sont pas des soldats. Rugmar, le tailleur de pierre qui porte un rempart sur son dos. Sève, à moitié femme et à moitié bois vivant, qui relie les blessés entre eux. Orsane, qui tire plus loin que l'œil, et son faucon qui voit pour elle.", ["rugmar", "seve", "orsane"], 1.06, 1.0, Vector2(0.0, 0.0)],
	["heros2", "ecrans/charge_guet", "Des gens de la brume",
		"Vesk, le contrebandier qui respire la brume et frappe dans le dos. Tobrec, le vieux mineur jovial et son barillet de bombes. Brannoc, le berger que les bêtes de brume laissent passer, avec Souche, sa bête née d'une souche d'arbre.", ["vesk", "tobrec", "brannoc"], 1.0, 1.06, Vector2(0.0, 0.0)],
	["heros3", "ecrans/charge_port", "Et bien d'autres",
		"Isaude et son échassier de guerre, que rien n'arrête une fois lancés. Quill, l'illusionniste au visage de miroir. Hjarn, le garde-givre qui fige les cols. Et Rikka, la marchande dont le chapeau est une boutique, qui vole de l'or à chaque tir.", ["isaude", "quill", "hjarn", "rikka"], 1.06, 1.0, Vector2(0.0, 0.0)],
	["bataille", "ecrans/charge_chateau", "Point par point",
		"Un territoire se prend point par point. Tenir la plupart des points fait tourner le compte à rebours. Quand il arrive au bout, tout le territoire change de camp. Le défenseur peut le faire reculer en reprenant les points.", [], 1.0, 1.12, Vector2(0.02, -0.02)],
	["appel", "ecrans/charge_ville", "La guerre de la Marche commence",
		"Choisis ton camp, ton héros, et ton premier territoire. Prends les points. Tiens-les. Le territoire est à toi.", [], 1.12, 1.0, Vector2(0.0, 0.0)],
]

var done: Callable
var page := -1
var pics: Array[TextureRect] = []
var title: Label
var text: Label
var faces: HBoxContainer
var hint: Label
var bars: Array[ColorRect] = []
var busy := 0.0
var typing: Tween


static func play(parent: Node, then: Callable) -> void:
	var i := new()
	i.done = then
	parent.add_child(i)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(black)
	for k in 2:                   # deux tableaux qui se fondent l'un dans l'autre
		var t := TextureRect.new()
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		t.modulate.a = 0.0
		add_child(t)
		pics.append(t)
	var veil := TextureRect.new()     # assombrit le bas, sous le texte
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0.04, 0.01, 0.03, 0.92))
	g.add_point(0.55, Color(0.04, 0.01, 0.03, 0.55))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	veil.texture = gt
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.anchor_top = 0.5
	veil.anchor_right = 1.0
	veil.anchor_bottom = 1.0
	add_child(veil)
	for k in 2:                   # bandes de cinéma
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.anchor_right = 1.0
		b.anchor_top = 0.0 if k == 0 else 1.0
		b.anchor_bottom = b.anchor_top
		b.offset_top = 0.0 if k == 0 else -64.0
		b.offset_bottom = 64.0 if k == 0 else 0.0
		add_child(b)
		bars.append(b)
	faces = HBoxContainer.new()
	faces.alignment = BoxContainer.ALIGNMENT_CENTER
	faces.add_theme_constant_override("separation", 26)
	faces.anchor_right = 1.0
	faces.anchor_top = 0.16
	faces.anchor_bottom = 0.6
	add_child(faces)
	var box := VBoxContainer.new()
	box.anchor_left = 0.14
	box.anchor_right = 0.86
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_top = -300
	box.offset_bottom = -92
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	title = Label.new()
	title.add_theme_font_override("font", UI.bold_font())
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", UI.GOLD)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	title.add_theme_constant_override("shadow_offset_y", 3)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	text = Label.new()
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_font_size_override("font_size", 27)
	text.add_theme_color_override("font_color", Color("f3e6d4"))
	text.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	text.add_theme_constant_override("shadow_offset_y", 2)
	text.add_theme_constant_override("line_spacing", 6)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(text)
	hint = Label.new()
	hint.text = "Clic : suite      Échap : passer"
	hint.add_theme_font_size_override("font_size", 17)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	hint.anchor_left = 1.0
	hint.anchor_right = 1.0
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -330
	hint.offset_top = -48
	hint.offset_right = -28
	hint.offset_bottom = -20
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(hint)
	_next()


static func image(n: String, spare: String) -> Texture2D:
	for f in ["res://images/intro/intro_%s.jpg" % n, "res://images/intro/intro_%s.png" % n, "res://images/%s.jpg" % spare, "res://images/%s.png" % spare]:
		if ResourceLoader.exists(f):
			return load(f)
	return null


func _next() -> void:
	if busy > 0.0:
		return
	if page >= 0 and text.visible_ratio < 1.0:     # un premier clic finit d'écrire le texte
		typing.kill()
		text.visible_ratio = 1.0
		return
	page += 1
	if page >= PAGES.size():
		_close()
		return
	busy = 0.35
	var p: Array = PAGES[page]
	var a := pics[page % 2]
	var b := pics[(page + 1) % 2]
	a.texture = image(p[0], p[1])
	a.pivot_offset = size / 2
	a.scale = Vector2.ONE * p[5]
	a.position = Vector2.ZERO
	a.move_to_front()
	for n in [get_child(3)] + bars + [faces, title.get_parent(), hint]:
		n.move_to_front()
	var tw := create_tween().set_parallel()
	tw.tween_property(a, "modulate:a", 1.0, 1.1)
	tw.tween_property(b, "modulate:a", 0.0, 1.1)
	var slow := create_tween().set_parallel()         # le tableau avance doucement, comme une caméra
	slow.tween_property(a, "scale", Vector2.ONE * p[6], 14.0).set_trans(Tween.TRANS_SINE)
	slow.tween_property(a, "position", Vector2(p[7].x * size.x, p[7].y * size.y), 14.0).set_trans(Tween.TRANS_SINE)
	title.text = p[2]
	title.modulate.a = 0.0
	create_tween().tween_property(title, "modulate:a", 1.0, 0.8).set_delay(0.3)
	text.text = p[3]
	text.visible_ratio = 0.0
	typing = create_tween()
	typing.tween_property(text, "visible_ratio", 1.0, p[3].length() / 42.0).set_delay(0.8)
	for c in faces.get_children():
		c.queue_free()
	if not ResourceLoader.exists("res://images/intro/intro_%s.jpg" % p[0]):      # tant que le tableau peint manque, on montre les portraits
		for i in p[4].size():
			_face(p[4][i], i)


## Portrait d'un héros, avec son nom et son rôle, qui monte en place.
func _face(hero: String, i: int) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.modulate.a = 0.0
	faces.add_child(v)
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UI.DEEP, 0.85)
	sb.set_border_width_all(3)
	sb.border_color = UI.GOLD
	sb.set_corner_radius_all(4)
	sb.shadow_size = 14
	sb.shadow_color = Color(0, 0, 0, 0.6)
	frame.add_theme_stylebox_override("panel", sb)
	v.add_child(frame)
	var t := TextureRect.new()
	t.texture = load("res://images/portraits/%s.png" % hero) if ResourceLoader.exists("res://images/portraits/%s.png" % hero) else null
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(250, 280)
	frame.add_child(t)
	var n := Label.new()
	n.text = D.HEROES[hero].name
	n.add_theme_font_override("font", UI.bold_font())
	n.add_theme_font_size_override("font_size", 30)
	n.add_theme_color_override("font_color", Color("fff4e0"))
	n.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	var r := Label.new()
	var ty: Array = D.TYPES.get(D.HEROES[hero].get("type", ""), ["", "", Color.WHITE])
	r.text = "%s · %s" % [D.HEROES[hero].role, ty[0]]
	r.add_theme_font_size_override("font_size", 18)
	r.add_theme_color_override("font_color", ty[2])
	r.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(r)
	var tw := v.create_tween().set_parallel()
	tw.tween_property(v, "modulate:a", 1.0, 0.6).set_delay(0.5 + i * 0.35)


func _process(delta: float) -> void:
	busy = maxf(0.0, busy - delta)
	Sfx.music(self, "menu", delta)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_next()
		accept_event()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			_close()
		elif e.keycode in [KEY_SPACE, KEY_ENTER, KEY_RIGHT, KEY_KP_ENTER]:
			_next()
		get_viewport().set_input_as_handled()


func _close() -> void:
	set_process(false)
	S.opt.intro_vue = true
	S.save()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func():
		if done.is_valid():
			done.call()
		queue_free())
