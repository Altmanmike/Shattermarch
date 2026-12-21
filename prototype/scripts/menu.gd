extends Control
## Menu du jeu : accueil, jouer, héros, réglages, aide ; et le menu de pause pendant un match.

const D := preload("res://scripts/data.gd")
const UI := preload("res://scripts/ui.gd")
const S := preload("res://scripts/settings.gd")
const Texts := preload("res://scripts/skill_text.gd")
const Stage := preload("res://scripts/stage.gd")
const World := preload("res://scripts/world.gd")
const War := preload("res://scripts/war.gd")
const Land := preload("res://scripts/continent.gd")
const Sight := preload("res://scripts/viseur.gd")

var m
var in_game := false
var page := ""
var holder: Control
var shade: TextureRect
var dark: ColorRect
var stage
var waiting := ""             # action dont on attend la nouvelle touche
var wait_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = UI.theme()
	dark = ColorRect.new()
	dark.color = Color(UI.DEEP, 0.72)
	dark.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dark.mouse_filter = MOUSE_FILTER_IGNORE
	dark.visible = in_game
	add_child(dark)
	shade = TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(UI.DEEP, 0.97))
	g.set_color(1, Color(UI.DEEP, 0.0))
	g.add_point(0.38, Color(UI.DEEP, 0.8))
	var t := GradientTexture2D.new()
	t.gradient = g
	shade.texture = t
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shade.anchor_right = 0.72
	shade.mouse_filter = MOUSE_FILTER_IGNORE
	shade.visible = not in_game
	add_child(shade)
	if not in_game:
		if not D.HEROES.has(S.opt.heros):
			S.opt.heros = "rugmar"
		stage = Stage.new()
		m.add_child(stage)
		stage.setup(m)
		stage.present(S.opt.heros)


func open(p: String) -> void:
	visible = true
	waiting = ""
	page = p
	if holder:
		holder.queue_free()
	holder = Control.new()
	add_child(holder)
	holder.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	holder.mouse_filter = MOUSE_FILTER_IGNORE
	if stage:
		create_tween().tween_property(stage, "shift", {"heros": 0.2, "reglages": -1.5, "jouer": -1.5, "aide": -1.35}.get(p, -0.85), 0.35).set_trans(Tween.TRANS_SINE)
	shade.anchor_right = 0.34 if p == "heros" else 0.72
	_backdrop(not in_game and p != "jouer")
	match p:
		"accueil": _home()
		"jouer": _play()
		"heros": _heroes()
		"reglages": _settings()
		"aide": _help()
		"pause": _pause()
		"fiche": _sheet()
	UI.dress(holder)
	holder.modulate.a = 0.0
	create_tween().tween_property(holder, "modulate:a", 1.0, 0.18)
	if in_game:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	waiting = ""
	S.save()
	if in_game and not m.over:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func back() -> void:
	if in_game:
		if page in ["pause", "fiche"]:
			close()
		else:
			open("pause")
	elif page != "accueil":
		open("accueil")


func _input(e: InputEvent) -> void:
	if not visible or not (e is InputEventKey and e.pressed and not e.echo):
		return
	if waiting != "":
		if e.keycode != KEY_ESCAPE:
			S.bind(waiting, e.physical_keycode)
		get_viewport().set_input_as_handled()
		open("reglages")
	elif e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		back()
	elif in_game and page == "fiche" and e.physical_keycode == S.keys.fiche:
		get_viewport().set_input_as_handled()
		close()


## Tourner le héros en tirant dessus avec la souris.
func _gui_input(e: InputEvent) -> void:
	if stage and e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		stage.turn += e.relative.x * 0.01


# ============================== mise en page ==================================
## Colonne accrochée au bord gauche, ou au bord droit avec une position négative.
func _area(left: float, top: float, width: float, bottom := 30.0) -> VBoxContainer:
	var v := UI.column(holder, 12)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.set_anchors_preset(PRESET_RIGHT_WIDE if left < 0 else PRESET_LEFT_WIDE)
	v.offset_left = left
	v.offset_right = left + width
	v.offset_top = top
	v.offset_bottom = -bottom
	return v


func _head(v: Node, t: String) -> void:
	var h := UI.row(v, 18)
	UI.button(h, "Retour", back, 18, Vector2(100, 42)).size_flags_vertical = SIZE_SHRINK_CENTER
	UI.label(h, t, 42, UI.GOLD, true)


func _center(width: float) -> VBoxContainer:
	var c := CenterContainer.new()
	holder.add_child(c)
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	c.mouse_filter = MOUSE_FILTER_IGNORE
	var p := PanelContainer.new()
	c.add_child(p)
	return UI.column(p, 12, width)


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = MOUSE_FILTER_IGNORE
	return c


# ============================== accueil =======================================
func _home() -> void:
	var out := _area(70, 0, 600, 0)
	out.alignment = BoxContainer.ALIGNMENT_CENTER
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box("panel", "normal", Vector2(34, 30)))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	out.add_child(p)
	var v := UI.column(p, 12)
	UI.logo(v, 520)
	UI.para(v, "Prends les points. Tiens-les. Le territoire est à toi.", 22, UI.SOFT, 520)
	UI.rule(v, 520)
	if m.Hud.notice != "":
		UI.para(v, m.Hud.notice, 20, Color("ff9a86"), 520)
	v.add_child(_gap(6))
	for b in [["Jouer", "jouer"], ["Héros et compétences", "heros"], ["L'histoire", "histoire"], ["Réglages", "reglages"], ["Comment jouer", "aide"]]:
		var k := UI.button(v, b[0], open.bind(b[1]) if b[1] != "histoire" else _story, 28, Vector2(430, 62))
		k.alignment = HORIZONTAL_ALIGNMENT_LEFT
		k.size_flags_horizontal = SIZE_SHRINK_BEGIN
		if b[1] == "jouer":
			k.add_theme_stylebox_override("normal", UI.box("main"))
			k.add_theme_stylebox_override("hover", UI.box("main", "hover"))
			for c in ["font_color", "font_hover_color"]:
				k.add_theme_color_override(c, UI.text_on())
	var q := UI.button(v, "Quitter", func(): get_tree().quit(), 20, Vector2(430, 44))
	q.alignment = HORIZONTAL_ALIGNMENT_LEFT
	q.size_flags_horizontal = SIZE_SHRINK_BEGIN
	_name_plate()
	_first_time.call_deferred()


## L'introduction, en plein écran ; on revient à l'accueil ensuite. Jouée d'elle-même au tout premier lancement.
func _story() -> void:
	preload("res://scripts/intro.gd").play(self, func(): open("accueil"))


func _first_time() -> void:
	var a: Dictionary = m.args if m and m.get("args") is Dictionary else {}
	if not S.opt.get("intro_vue", true) and not in_game and not (a.has("drone") or a.has("shots") or a.has("server")) and DisplayServer.get_name() != "headless":
		_story()


## Nom du héros choisi, en bas à droite.
func _name_plate() -> void:
	var v := UI.column(holder, 4)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	v.offset_left = -470
	v.offset_top = -230
	v.offset_right = -60
	v.offset_bottom = -44
	v.alignment = BoxContainer.ALIGNMENT_END
	var i: Dictionary = D.HEROES[S.opt.heros]
	for l in [UI.label(v, i.name, 46, UI.INK, true), UI.label(v, i.role, 22, UI.GOLD)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.add_theme_color_override("font_outline_color", UI.DEEP)
		l.add_theme_constant_override("outline_size", 8)
	var tag := UI.TypeTag.new(i.type)
	tag.size_flags_horizontal = SIZE_SHRINK_END
	v.add_child(tag)
	UI.button(v, "Changer de héros", open.bind("heros"), 18, Vector2(190, 42)).size_flags_horizontal = SIZE_SHRINK_END


# ============================== jouer =========================================
func _play() -> void:
	var v := _area(90, 40, 890)
	_head(v, "Jouer")
	if War.of(S.opt.carte) == "":
		S.opt.carte = D.MAP
	if m.map.id != S.opt.carte:
		m.load_map(S.opt.carte)
		stage.place()
	var id := War.of(S.opt.carte)
	var r := UI.row(v, 10)
	var tabs := ButtonGroup.new()
	for c in War.all():
		var b := UI.button(r, c.nom, func():
			if c.id != War.of(S.opt.carte):
				_pick(c.territoires[0].carte)
				open("jouer"), 20, Vector2(180, 42))
		b.toggle_mode = true
		b.button_group = tabs
		b.set_pressed_no_signal(c.id == id)
	var state := War.load_state(id)
	UI.label(r, "   Aurore %d  –  Marée %d.  %s attaque." % [War.held(state, 0), War.held(state, 1), D.TEAM_NAME[int(state.attacker)]], 18, UI.SOFT).size_flags_vertical = SIZE_SHRINK_CENTER
	var land := Land.new()
	land.custom_minimum_size = Vector2(884, 392)
	v.add_child(land)
	land.setup(state)
	land.chosen = S.opt.carte
	var told := UI.para(v, "", 18, UI.INK, 884)
	var tell := func(): told.text = "%s, %d point%s.  %s" % [m.map.name, m.map.points.size(), "s" if m.map.points.size() > 1 else "", m.map.about]
	tell.call()
	land.picked.connect(func(k):
		_pick(k)
		land.chosen = k
		tell.call())
	var h := UI.row(v, 14)
	UI.label(h, "Pseudo", 20)
	_field(h, S.opt.pseudo, "pseudo", 16).placeholder_text = "Ton nom"
	UI.label(h, "    Héros : " + D.HEROES[S.opt.heros].name, 20, UI.GOLD)
	UI.button(h, "Changer", open.bind("heros"), 17, Vector2(90, 40))
	UI.rule(v, 884)
	var modes := UI.row(v, 16)
	_mode(modes, "Entraînement", "Seul contre les creeps, sur le territoire choisi.", "S'entraîner", func(): _go(func(): m.host(1, S.opt.heros, S.opt.pseudo, S.opt.carte)))
	_mode(modes, "Héberger la guerre", "%d contre %d. Les batailles s'enchaînent sur le continent." % [D.MIN_TEAM, D.MIN_TEAM], "Héberger", func(): _go(func(): m.host(D.MIN_TEAM, S.opt.heros, S.opt.pseudo, "", War.of(S.opt.carte))))
	var j := _mode(modes, "Rejoindre", "", "Rejoindre", func(): _go(func(): m.join(S.opt.ip, S.opt.heros, S.opt.pseudo)))
	var ip := _field(j, S.opt.ip, "ip", 60)
	ip.placeholder_text = "Adresse du serveur"
	j.move_child(ip, 1)


## La carte choisie apparaît derrière le héros.
func _pick(k: String) -> void:
	S.opt.carte = k
	S.save()
	if m.map.id != k:
		m.load_map(k)
		stage.place()


func _mode(parent: Node, t: String, d: String, action: String, what: Callable) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box("panel", "normal", Vector2(18, 14)))
	p.custom_minimum_size = Vector2(284, 168)
	parent.add_child(p)
	var v := UI.column(p, 8)
	UI.label(v, t, 26, UI.INK, true)
	if d != "":
		UI.para(v, d, 17, UI.SOFT, 240)
	var s := _gap(0)
	s.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(s)
	UI.button(v, action, what)
	return v


func _field(parent: Node, t: String, key: String, longest: int) -> LineEdit:
	var e := LineEdit.new()
	e.text = t
	e.max_length = longest
	e.custom_minimum_size = Vector2(230, 44)
	e.text_changed.connect(func(x): S.opt[key] = x.strip_edges())
	parent.add_child(e)
	return e


## Fond peint derrière le héros, à la place de la carte. La page « Jouer » garde la vraie carte, puisqu'on y choisit un territoire.
var canvas: CanvasLayer
func _backdrop(on: bool) -> void:
	if canvas == null:
		canvas = CanvasLayer.new()
		canvas.layer = -5
		add_child(canvas)
		var t := TextureRect.new()
		t.texture = load("res://images/ecrans/fond_menu.jpg")
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t.mouse_filter = MOUSE_FILTER_IGNORE
		canvas.add_child(t)
		t.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	canvas.visible = on
	m.ground.visible = not on
	m.env.background_mode = Environment.BG_CANVAS if on else Environment.BG_SKY
	m.env.background_canvas_max_layer = -5
	m.env.fog_enabled = not on
	m.env.volumetric_fog_enabled = not on
	if stage:
		stage.fill.visible = on


func _go(what: Callable) -> void:
	_backdrop(false)
	if S.opt.pseudo == "":
		S.opt.pseudo = "Joueur"
	S.save()
	m.Hud.notice = ""
	stage.queue_free()
	stage = null
	m.get_node("Vue").make_current()
	in_game = true
	dark.visible = true
	shade.visible = false
	visible = false
	what.call()


# ============================== héros =========================================
func _heroes() -> void:
	var v := _area(60, 40, 340)
	_head(v, "Héros")
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	v.add_child(g)
	var right := _area(-620, 40, 570)
	var group := ButtonGroup.new()
	for id in D.HEROES:
		var b := HeroCard.new()
		b.hero = id
		b.custom_minimum_size = Vector2(160, 138)
		_toggle(b, group, id == S.opt.heros)
		b.pressed.connect(func():
			S.opt.heros = id
			S.save()
			stage.present(id)
			_fill_sheet(right, id))
		g.add_child(b)
	_fill_sheet(right, S.opt.heros)


func _sheet() -> void:
	_fill_sheet(_center(600), m.player.hero if m.player else S.opt.heros)


func _fill_sheet(v: VBoxContainer, id: String) -> void:
	for n in v.get_children():
		v.remove_child(n)
		n.queue_free()
	var box := v
	if not in_game:
		var p := PanelContainer.new()
		v.add_child(p)
		box = UI.column(p, 10)
	var i: Dictionary = D.HEROES[id]
	var t: Dictionary = Texts.T[id]
	var h := UI.row(box, 14)
	UI.label(h, i.name, 44, UI.GOLD, true)
	UI.label(h, i.role, 22, UI.SOFT).size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(UI.TypeTag.new(i.type))
	UI.para(box, i.desc, 18, UI.INK, 500)
	var st := GridContainer.new()
	st.columns = 2
	st.add_theme_constant_override("h_separation", 34)
	var inset := MarginContainer.new()     # place des petits signes à gauche
	inset.add_theme_constant_override("margin_left", 22)
	box.add_child(inset)
	inset.add_child(st)
	for k in [["Vie", i.hp, 900.0, "%d"], ["Attaque", i.atk, 70.0, "%d"], ["Armure", i.armor, 28.0, "%d"], ["Vitesse", i.speed, 7.0, "%.1f"], ["Portée", i.range, 42.0, "%.0f m"], ["Cadence", 1.0 / i.rate, 1.82, "%.1f /s"]]:
		var b := StatBar.new()
		b.what = k[0]
		b.txt = k[3] % k[1]
		b.part = clampf(k[1] / k[2], 0.03, 1.0)
		b.custom_minimum_size = Vector2(232, 26)
		st.add_child(b)
	UI.rule(box)
	UI.label(box, "Clique sur une compétence pour voir ce qu'elle fait", 17, UI.SOFT)
	var r := UI.row(box, 12)
	var detail := PanelContainer.new()
	detail.add_theme_stylebox_override("panel", UI.box("inner", "normal", Vector2(18, 14)))
	detail.custom_minimum_size = Vector2(500, 196)
	box.add_child(detail)
	var explain := func(n: int, hit: bool):
		for c in detail.get_children():
			detail.remove_child(c)
			c.queue_free()
		var d := UI.column(detail, 6)
		if n < 0:
			UI.label(d, t.passive[0], 26, UI.TEAL, true)
			UI.label(d, "Passif, toujours actif", 17, UI.SOFT)
			UI.para(d, t.passive[1], 20, UI.INK, 480)
			return
		UI.label(d, i.skills[n][0], 26, UI.GOLD if n == 3 else UI.TEAL, true)
		UI.label(d, "Touche %s     Recharge %d s%s" % [S.label("c%d" % n), int(i.skills[n][1]), "     Ultime" if n == 3 else ""], 17, UI.SOFT)
		UI.para(d, t.skills[n], 20, UI.INK, 480)
		if stage and hit:
			stage.strike(id, n)
	var group := ButtonGroup.new()
	for n in 5:
		var c := UI.column(r, 3)
		if n < 4:
			var b := UI.Icon.new()
			b.id = id + str(n)
			b.vivid = UI.GOLD if n == 3 else UI.TEAL
			b.box = 84.0
			b.custom_minimum_size = Vector2(84, 84)
			_toggle(b, group, n == 0)
			b.pressed.connect(explain.bind(n, true))
			c.add_child(b)
			UI.label(c, S.label("c%d" % n), 18, UI.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			_toggle(UI.button(c, "Passif", explain.bind(-1, false), 18, Vector2(96, 84)), group, false)
	explain.call(0, false)
	if in_game:
		UI.button(box, "Fermer (%s)" % S.label("fiche"), back)
		return
	var a := UI.row(box, 12)
	UI.button(a, "Jouer avec %s" % i.name, open.bind("jouer"), 20, Vector2(252, 50))
	UI.button(a, "L'essayer maintenant", func(): _go(func(): m.host(1, id, S.opt.pseudo, S.opt.carte)), 20, Vector2(240, 50))


func _toggle(b: Button, g: ButtonGroup, on: bool) -> void:
	b.toggle_mode = true
	b.button_group = g
	b.focus_mode = FOCUS_NONE
	b.set_pressed_no_signal(on)


# ============================== réglages ======================================
func _settings() -> void:
	var v := _center(1430) if in_game else _area(60, 40, 1430)
	_head(v, "Réglages")
	var two := UI.row(v, 26)
	var left := UI.column(two, 14, 510)
	var a := _block(left, "Touches", 510)
	for k in S.ACTIONS:
		var r := UI.row(a, 10)
		UI.label(r, S.ACTIONS[k][0], 19).size_flags_horizontal = SIZE_EXPAND_FILL
		var b := UI.button(r, S.label(k), func(): pass, 18, Vector2(190, 31))
		for s in ["normal", "hover"]:
			b.add_theme_stylebox_override(s, UI.box("key", s, Vector2(12, 4)))
		b.pressed.connect(func():
			if waiting != "" and is_instance_valid(wait_button):
				wait_button.text = S.label(waiting)
			waiting = k
			wait_button = b
			b.text = "Appuie…")
	var r0 := UI.row(a, 10)
	UI.label(r0, "Attaquer", 19).size_flags_horizontal = SIZE_EXPAND_FILL
	UI.label(r0, "Clic gauche", 18, UI.SOFT)
	UI.button(a, "Remettre les touches d'origine", func():
		for k in S.ACTIONS:
			S.keys[k] = S.ACTIONS[k][1]
		S.save()
		open("reglages"), 17, Vector2(0, 38))
	var side := UI.column(two, 14, 510)
	var gfx := _block(side, "Graphismes", 510)
	var pr := UI.row(gfx, 8)
	for n in S.PRESETS:
		var b := UI.button(pr, n, func():
			S.opt.merge(S.PRESETS[n], true)
			S.save()
			S.apply(m)
			open("reglages"), 17, Vector2(110, 38))
		b.toggle_mode = true
		b.set_pressed_no_signal(S.PRESETS[n].keys().all(func(o): return S.opt[o] == S.PRESETS[n][o]))
	_choice(gfx, "Finesse 3D", "echelle", [0.5, 0.7, 0.85, 1.0], ["50 %", "70 %", "85 %", "100 %"])
	_choice(gfx, "Ombres", "ombres", [0, 1, 2, 3], ["Non", "Simples", "Nettes", "Fines"])
	_choice(gfx, "Lissage des bords", "lissage", [0, 1, 2], ["Non", "Normal", "Fort"])
	_choice(gfx, "Herbe", "herbe", [false, true], ["Non", "Oui"])
	_choice(gfx, "Ombres de contact", "ssao", [false, true], ["Non", "Oui"])
	if DisplayServer.get_screen_count() > 1:
		_choice(gfx, "Écran", "ecran", ["gauche", "droite"], ["Gauche", "Droite"])
	_choice(gfx, "Plein écran", "plein_ecran", [false, true], ["Non", "Oui"])
	_choice(gfx, "Images par seconde", "fps_max", [60, 120, 0], ["60", "120", "Libre"])
	_choice(gfx, "Synchro verticale", "vsync", [false, true], ["Non", "Oui"])
	_choice(gfx, "Afficher les images par seconde", "voir_fps", [false, true], ["Non", "Oui"])
	var view := _block(side, "Son, souris et vue", 510)
	_slider(view, "Volume", "volume", 0.0, 1.0, 0.05, "%.2f")
	_slider(view, "Musique", "musique", 0.0, 1.0, 0.05, "%.2f")
	_slider(view, "Bruitages", "sons", 0.0, 1.0, 0.05, "%.2f")
	_slider(view, "Vitesse de la souris", "souris", 0.2, 3.0, 0.05, "%.2f")
	_slider(view, "Champ de vision", "fov", 60, 100, 1, "%d°")
	_choice(view, "Inverser haut et bas", "inverser", [false, true], ["Non", "Oui"])
	var third := UI.column(two, 14, 370)
	var looks := _block(third, "Apparence", 370)
	_choice(looks, "Menus", "menus", UI.LOOKS.keys(), UI.LOOKS.values().map(func(l): return l.name), true)
	_choice(looks, "Interface de match", "interface", ["combinee", "commandement", "epure"], ["Combinée", "Commandement", "Épurée"], true)
	_sights(_block(third, "Viseur", 370))


## Choix du viseur : sa forme, sa couleur, sa taille, et un aperçu à taille réelle.
func _sights(v: VBoxContainer) -> void:
	var picks: Array = []
	var look := func() -> void:
		for b in picks:
			b.color = S.opt.viseur_couleur
			b.queue_redraw()
	var grid := GridContainer.new()
	grid.columns = 4
	v.add_child(grid)
	var g := ButtonGroup.new()
	for k in Sight.KINDS:
		var b := Sight.Pick.new()
		b.kind = k
		b.custom_minimum_size = Vector2(78, 56)
		b.tooltip_text = Sight.KINDS[k]
		for s in ["normal", "hover", "pressed", "hover_pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(0.32, 0.36, 0.34) if s != "hover" else Color(0.4, 0.45, 0.42)      # fond neutre : la couleur du viseur se juge mieux
			box.set_border_width_all(3 if s.ends_with("pressed") else 1)
			box.border_color = Color(UI.look().glow) if s.ends_with("pressed") else Color(1, 1, 1, 0.2)
			b.add_theme_stylebox_override(s, box)
		_toggle(b, g, S.opt.viseur == k)
		b.pressed.connect(func():
			S.opt.viseur = k
			S.save())
		grid.add_child(b)
		picks.append(b)
	var r := UI.row(v, 6)
	UI.label(r, "Couleur", 18).size_flags_horizontal = SIZE_EXPAND_FILL
	var g2 := ButtonGroup.new()
	for k in Sight.COLORS:
		var b := UI.button(r, "", func():
			S.opt.viseur_couleur = k
			S.save()
			look.call(), 14, Vector2(34, 30))
		for s in ["normal", "hover", "pressed", "hover_pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Sight.COLORS[k]
			box.set_border_width_all(4 if s.ends_with("pressed") else 1)
			box.border_color = UI.DEEP if s.ends_with("pressed") else Color(0, 0, 0, 0.4)
			box.set_expand_margin_all(3 if s.ends_with("pressed") else 0)
			b.add_theme_stylebox_override(s, box)
		_toggle(b, g2, S.opt.viseur_couleur == k)
	_slider(v, "Taille", "viseur_taille", 0.6, 2.0, 0.1, "%.1f")
	look.call()


func _block(parent: Node, t: String, width: float) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box("panel", "normal", Vector2(20, 12)))
	p.custom_minimum_size.x = width
	p.size_flags_vertical = SIZE_SHRINK_BEGIN
	parent.add_child(p)
	var v := UI.column(p, 6)
	UI.label(v, t, 26, UI.GOLD, true)
	return v


## « below » : les choix passent sous le nom, sur plusieurs lignes au besoin.
func _choice(parent: Node, t: String, key: String, values: Array, names: Array, below := false) -> void:
	var r: Container
	if below:
		UI.label(parent, t, 18)
		r = HFlowContainer.new()
		r.add_theme_constant_override("h_separation", 5)
		r.add_theme_constant_override("v_separation", 5)
		parent.add_child(r)
	else:
		r = UI.row(parent, 5)
		UI.label(r, t, 18).size_flags_horizontal = SIZE_EXPAND_FILL
	var g := ButtonGroup.new()
	for i in values.size():
		var b := UI.button(r, names[i], func():
			S.opt[key] = values[i]
			S.save()
			S.apply(m)
			if key == "menus":
				UI.restyle()
				theme = UI.theme()
				m.hud.theme = UI.theme()
			if key in S.PRESETS.Beau or key == "menus":
				open("reglages"), 16, Vector2(58, 32))
		for s in ["normal", "hover", "pressed", "hover_pressed"]:
			var on: bool = s.ends_with("pressed")
			b.add_theme_stylebox_override(s, UI.box("choice", "on" if on else s, Vector2(9, 3)))
		_toggle(b, g, S.opt[key] == values[i])


func _slider(parent: Node, t: String, key: String, low: float, high: float, step: float, f: String) -> void:
	var r := UI.row(parent, 12)
	UI.label(r, t, 18).size_flags_horizontal = SIZE_EXPAND_FILL
	var s := HSlider.new()
	s.min_value = low
	s.max_value = high
	s.step = step
	s.value = S.opt[key]
	s.custom_minimum_size = Vector2(190, 28)
	s.focus_mode = FOCUS_NONE
	r.add_child(s)
	var n := UI.label(r, f % S.opt[key], 18, UI.GOLD)
	n.custom_minimum_size.x = 48
	s.value_changed.connect(func(x):
		S.opt[key] = x
		n.text = f % x
		S.apply(m))
	s.drag_ended.connect(func(_x): S.save())


# ============================== aide ==========================================
func _help() -> void:
	var v := _center(860) if in_game else _area(90, 40, 860)
	_head(v, "Comment jouer")
	for x in [
		["Le but", "Un camp attaque, l'autre défend. L'attaquant doit tenir la majorité des points jusqu'à la fin du compte à rebours. Le défenseur le fait reculer en reprenant la majorité, et garde le territoire au bout de %d minutes." % int(D.TIME_LIMIT / 60)],
		["Prendre un point", "Reste dans son cercle. À plusieurs, c'est plus rapide, jusqu'à trois. Un point pris reste à ton camp, même si tu t'en vas."],
		["Le terrain", "Un geyser te propulse à l'étage, une source chaude te soigne. L'eau ralentit, la lave brûle. Dans une tempête de sable, on ne voit plus les ennemis au-delà de %d m." % int(D.STORM_SIGHT)],
		["La guerre", "Chaque continent compte six territoires. On n'attaque qu'un voisin. Le camp qui gagne une bataille vote pour la suivante ; celui qui tient les six gagne le continent."],
		["L'or et les objets", "Tu gagnes de l'or avec le temps, les creeps, les combats et les éliminations. Dépense-le avec %s, à ta base ou sur un point de ton camp. Deux composants forment un objet." % S.label("boutique")],
		["La brume", "On y est invisible de loin, mais au bout de %d s elle commence à te blesser. Les créatures qui y rôdent rapportent de l'or. Près du milieu, trois monstres enterrés en rapportent bien plus : venez à plusieurs. Un creep laisse parfois un objet au sol : passe dessus pour le prendre." % int(D.MIST_AIR)],
		["Les commandes", "%s %s %s %s pour bouger, %s pour sauter, la souris pour viser, clic gauche pour attaquer. Compétences : %s, %s, %s et %s. En plein match, %s montre ce qu'elles font." % [S.label("avancer"), S.label("gauche"), S.label("reculer"), S.label("droite"), S.label("sauter"), S.label("c0"), S.label("c1"), S.label("c2"), S.label("c3"), S.label("fiche")]],
	]:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UI.box("card", "normal", Vector2(20, 12)))
		v.add_child(p)
		var c := UI.column(p, 3)
		UI.label(c, x[0], 25, UI.GOLD, true)
		UI.para(c, x[1], 19, UI.INK, 800)


# ============================== pause =========================================
func _pause() -> void:
	var v := _center(420)
	UI.logo(v, 380)
	UI.label(v, "Le match continue pendant ce temps", 17, UI.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for b in [["Reprendre", close], ["Mes compétences", open.bind("fiche")], ["Réglages", open.bind("reglages")], ["Comment jouer", open.bind("aide")], ["Quitter la partie", func(): m.to_menu()]]:
		UI.button(v, b[0], b[1], 23, Vector2(0, 54))


# ============================== éléments dessinés =============================
class HeroCard extends Button:
	var hero := ""
	var face: Texture2D

	func _ready() -> void:
		var f := "res://images/portraits/%s.png" % hero
		if ResourceLoader.exists(f):
			face = load(f)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var l: Dictionary = UI.look()
		var c: Array = UI.colors(l.on if button_pressed else l.panel)
		draw_polygon([Vector2.ZERO, Vector2(r.size.x, 0), r.size, Vector2(0, r.size.y)], [c[0], c[0], c[-1], c[-1]])
		if face:
			# recadré au centre, aux proportions de la case
			var w: float = face.get_height() * r.size.x / r.size.y
			draw_texture_rect_region(face, r, Rect2((face.get_width() - w) / 2.0, 0, w, face.get_height()))
		draw_rect(Rect2(0, r.end.y - 30, r.size.x, 30), Color(UI.DEEP, 0.82))
		var kind: Array = D.TYPES[D.HEROES[hero].type]      # signe du type, dans le coin
		draw_rect(Rect2(r.end.x - 34, 5, 29, 29), Color(UI.DEEP, 0.85))
		draw_rect(Rect2(r.end.x - 34, 5, 29, 29), Color(kind[2], 0.7), false, 1.5)
		UI.sign_(self, kind[1], Rect2(r.end.x - 30, 9, 21, 21), kind[2])
		draw_string(UI.title_font(), Vector2(0, r.end.y - 8), D.HEROES[hero].name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 20, UI.GOLD if button_pressed else UI.INK)
		var edge := Color(l.glow)
		if button_pressed:
			for k in 3:
				draw_rect(r.grow(-2.0 - k * 2.0), Color(edge, 0.35 - k * 0.1), false, 2)
		draw_rect(r.grow(-1), edge if button_pressed else Color(edge, 0.8 if is_hovered() else 0.25), false, 3 if button_pressed else 2)


class StatBar extends Control:
	var what := ""
	var txt := ""
	var part := 0.0

	func _draw() -> void:
		var f := UI.body_font()
		var mark: String = {"Vie": "coeur", "Attaque": "epee", "Armure": "bouclier", "Vitesse": "botte", "Portée": "drapeau", "Cadence": "sablier"}.get(what, "")
		if mark != "":
			UI.sign_(self, mark, Rect2(-20, 4, 17, 17), Color(UI.look().fill[1]))
		draw_string(f, Vector2(0, 18), what, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UI.SOFT)
		draw_rect(Rect2(72, 8, 100, 9), UI.DEEP)
		var c: Array = UI.colors(UI.look().fill)
		draw_polygon([Vector2(72, 8), Vector2(72 + 100 * part, 8), Vector2(72 + 100 * part, 17), Vector2(72, 17)], [c[0], c[1], c[1], c[0]])
		draw_string(f, Vector2(182, 18), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UI.INK)
