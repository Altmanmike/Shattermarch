extends Control
## Interface dessinée, menu, boutique et tableau final.

const D := preload("res://scripts/data.gd")
const UI := preload("res://scripts/ui.gd")
const S := preload("res://scripts/settings.gd")
const Icons := preload("res://scripts/icons.gd")
const Menu := preload("res://scripts/menu.gd")
const INK := Color("fbeee6")
const BG := Color(0.15, 0.04, 0.08, 0.82)

static var notice := ""

var m
var font: Font
var shop: Control
var land: Control             # continent affiché entre deux batailles
var menu: Control
var end_done := false
var veil: GradientTexture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = UI.theme()
	font = UI.bold_font()
	shop = preload("res://scripts/shop.gd").new()
	shop.m = m
	add_child(shop)
	if not m.args.has("join") and not m.args.has("train") and m.status == "" and not m.back.has("ip"):
		open_menu("accueil")


func _panel() -> PanelContainer:
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	holder.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(holder)
	var p := PanelContainer.new()
	holder.add_child(p)
	return p


func _label(parent: Node, t: String, s: int, c := INK) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", s)
	l.add_theme_color_override("font_color", c)
	parent.add_child(l)
	return l


func _button(parent: Node, t: String, what: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = FOCUS_NONE
	b.add_theme_font_size_override("font_size", 18)
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(what)
	parent.add_child(b)
	return b


func _field(parent: Node, t: String) -> LineEdit:
	var e := LineEdit.new()
	e.text = t
	e.custom_minimum_size = Vector2(230, 44)
	e.add_theme_font_size_override("font_size", 18)
	parent.add_child(e)
	return e


func _row(parent: Node) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	parent.add_child(h)
	return h


func open_menu(p: String) -> void:
	if menu == null:
		menu = Menu.new()
		menu.m = m
		menu.in_game = m.player != null
		add_child(menu)
	menu.open(p)


## Musique : le thème au menu, les deux couches de match en partie.
func _music(delta: float) -> void:
	preload("res://scripts/sfx.gd").music(m, "" if m.over else ("match" if m.started and m.player != null else "menu"), delta)


func menu_open() -> bool:
	return menu != null and menu.visible


func busy() -> bool:
	return shop.visible or menu_open()


func toggle_shop() -> void:
	if not m.player or m.over or menu_open():
		return
	if shop.visible:
		shop.visible = false
	else:
		shop.open()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if shop.visible else Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	_music(delta)
	queue_redraw()
	if m.over and not end_done:
		end_done = true
		shop.visible = false
		var p := _panel()
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		p.add_child(v)
		_label(v, "Victoire !" if m.player and m.winner == m.player.team else "Défaite", 46, D.TEAM_COLOR[m.winner])
		var war: Dictionary = m.war
		_label(v, ("%s capture le territoire." if m.winner == m.attacker else "%s garde le territoire.") % D.TEAM_NAME[m.winner], 22)
		var h := _row(v)
		for t in 2:
			if t == 1 and not war.is_empty():
				_show_land(h, war)
			var c := VBoxContainer.new()
			c.custom_minimum_size.x = 440 if war.is_empty() else 290
			h.add_child(c)
			var l: Array = m.fighters.filter(func(f): return f.team == t)
			l.sort_custom(func(a, b): return a.kills * 2 + a.assists > b.kills * 2 + b.assists)
			for f in l.slice(0, 16):
				_label(c, ("%s (%s)   %d / %d / %d   %d or" if war.is_empty() else "%s, %s  %d/%d/%d") % ([f.pseudo, f.info.name, f.kills, f.deaths, f.assists] + ([int(f.earned)] if war.is_empty() else [])), 17, D.TEAM_COLOR[t])
		_button(v, "Retour au menu", func(): m.to_menu())


## Après une bataille de la guerre : l'état du continent, et le vote du camp qui attaque.
func _show_land(parent: Node, war: Dictionary) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	parent.add_child(v)
	var mine: bool = m.player and m.player.team == int(war.attacker)
	land = preload("res://scripts/continent.gd").new()
	land.custom_minimum_size = Vector2(680, 381)
	v.add_child(land)
	land.setup(war)
	var t := ""
	if int(war.conquered) >= 0:
		t = "%s conquiert %s ! La guerre continue sur %s." % [D.TEAM_NAME[int(war.conquered)], land.land.nom, m.War.find(m.War.beyond(war.id)).nom]
	elif mine:
		t = "Ton camp a l'initiative : clique sur le territoire à attaquer."
		land.open = war.open
		land.picked.connect(func(k):
			land.chosen = k
			m.vote.rpc_id(1, k))
	else:
		t = "%s a l'initiative et choisit où attaquer." % D.TEAM_NAME[int(war.attacker)]
	_label(v, t, 20, UI.GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label(v, "Prochaine bataille dans quelques instants. Tu gardes ton héros et ton camp.", 16, UI.SOFT).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _text(p: Vector2, t: String, s: int, c := INK, center := false) -> void:
	if center:
		p.x -= font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x / 2
	draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 4, Color(0.12, 0.03, 0.06, 0.8 * c.a))
	draw_string(font, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)


func _bar(r: Rect2, k: float, c: Color) -> void:
	draw_rect(r, BG)
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0, 1), r.size.y)), c)


func _draw() -> void:
	if menu_open() and m.player == null:
		return
	var mid := size.x / 2
	if S.opt.voir_fps:
		_text(Vector2(size.x / 2 - 30, size.y - 6) if S.opt.interface == "epure" else Vector2(20, 26), "%d IPS" % Engine.get_frames_per_second(), 17, UI.TEAL)
	if m.status != "":
		_text(Vector2(mid, size.y / 2), m.status, 30, INK, true)
	if m.player == null:
		return
	if not m.started:
		draw_rect(Rect2(mid - 330, 120, 660, 118), BG)
		_text(Vector2(mid, 165), "Match dans %d s" % ceili(m.countdown) if m.countdown > 0.0 else "En attente de joueurs", 32, INK, true)
		for t in 2:
			_text(Vector2(mid - 160 + t * 320, 212), "%s : %d / %d" % [D.TEAM_NAME[t], m.lobby[t], m.min_team], 24, D.TEAM_COLOR[t], true)
	if S.opt.interface == "epure":
		_objective_slim(mid)
	else:
		_objective(mid)
	var now := Time.get_ticks_msec()
	var y := 40.0
	for e in m.feed:
		if now - e.at < 7000:
			_text(Vector2(size.x - 330, y), e.t, 17, e.c)
			y += 24
	_minimap()
	var cam := get_viewport().get_camera_3d()
	for f in m.fighters + m.creeps:
		if f.dead or f == m.player or not f.visible or f.get("hidden"):
			continue
		# ce que l'on croit voir : un masque ou un reflet passe pour un vrai héros
		var who = f
		if f.get("pseudo") != null:
			who = f.face()
		elif f.kind == 3:
			who = m.find_fighter(f.look)
			if who == null:
				continue
		var is_hero: bool = who.get("pseudo") != null
		var giant: bool = not is_hero and f.kind >= 7
		var p: Vector3 = f.global_position + Vector3.UP * (f.info.tall if giant else 1.9 if not is_hero else (3.2 if who.hero == "isaude" else 2.6))
		if cam.is_position_behind(p) or cam.global_position.distance_to(p) > (45.0 if is_hero or giant else 22.0):
			continue
		var s := cam.unproject_position(p)
		var w := 64.0 if is_hero else (96.0 if giant else 34.0)
		_bar(Rect2(s.x - w / 2, s.y, w, 7 if is_hero or giant else 4), f.hp / f.max_hp(), Color("f0b020") if giant else D.TEAM_COLOR[who.team])
		if giant:
			_text(s + Vector2(0, -5), f.info.name, 14, Color("ffe08a"), true)
		if is_hero:
			_text(s + Vector2(0, -5), "Reflet" if f != who and f.team == m.player.team else who.pseudo, 14, INK, true)
			if f.marked > 0.0 if f.get("pseudo") != null else false:
				_text(s + Vector2(0, -22), "REPÉRÉ", 14, Color("ff9a86"), true)
	for e in m.texts.duplicate():
		var age: float = (now - e.at) / 1000.0
		if e.has("gold"):     # monte un peu en ralentissant, puis s'efface doucement
			var k := clampf(age / 1.8, 0.0, 1.0)
			if k >= 1.0:
				m.texts.erase(e)
			elif not cam.is_position_behind(e.p):
				_text(cam.unproject_position(e.p + Vector3.UP * 0.5 * (1.0 - (1.0 - k) * (1.0 - k))), e.t, 26,
					Color(e.c, 1.0 - smoothstep(0.35, 1.0, k)), true)
		elif age > 0.9:
			m.texts.erase(e)
		elif not cam.is_position_behind(e.p):
			_text(cam.unproject_position(e.p + Vector3.UP * age), e.t, 22, Color(e.c, 1.0 - age), true)
	if not m.over:
		_feedback(mid, now)
		_draw_player(m.player, mid)
		if S.down("scores") and not busy():
			_scores(mid)


## Croix quand on touche, voile rouge quand on est touché ou presque mort.
func _feedback(mid: float, now: int) -> void:
	var f = m.player
	var hurt: float = clampf(1.0 - (now - m.hurt_at) / 450.0, 0.0, 1.0) * 0.5
	if not f.dead and f.hp < f.max_hp() * 0.3:
		hurt = maxf(hurt, 0.28 + 0.12 * sin(now * 0.006))
	if hurt > 0.01:
		if veil == null:
			var g := Gradient.new()
			g.set_color(0, Color(0.7, 0.05, 0.05, 0.0))
			g.set_color(1, Color(0.7, 0.05, 0.05, 1.0))
			g.set_offset(0, 0.55)
			veil = GradientTexture2D.new()
			veil.gradient = g
			veil.fill = GradientTexture2D.FILL_RADIAL
			veil.fill_from = Vector2(0.5, 0.5)
			veil.fill_to = Vector2(1.05, 1.05)
		draw_texture_rect(veil, Rect2(Vector2.ZERO, size), false, Color(1, 1, 1, hurt))
	var hit: float = 1.0 - (now - m.hit_at) / 220.0
	if hit > 0.0 and not f.dead:
		var c := Vector2(mid, size.y / 2)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * (8 + 5 * hit), c + d * (16 + 5 * hit), Color(1, 1, 1, hit), 3, true)


func _scores(mid: float) -> void:
	var rows := maxi(m.lobby[0], m.lobby[1])
	var h := 96.0 + rows * 28
	var y := maxf(120.0, size.y / 2 - h / 2 - 30)
	draw_rect(Rect2(mid - 600, y, 1200, h), Color(UI.BG, 0.94))
	draw_rect(Rect2(mid - 600, y, 1200, h), Color(UI.GOLD, 0.6), false, 2)
	if not m.war.is_empty():
		_text(Vector2(mid, y - 12), "%s :  Aurore %d  –  Marée %d" % [m.War.find(m.war.id).nom, m.War.held(m.war, 0), m.War.held(m.war, 1)], 22, UI.GOLD, true)
	for t in 2:
		var x := mid - 575 + t * 600
		draw_string(UI.title_font(), Vector2(x, y + 40), D.TEAM_NAME[t], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, D.TEAM_COLOR[t])
		for k in [[300, "Élim."], [360, "Morts"], [425, "Aides"], [495, "Or"]]:
			_text(Vector2(x + k[0], y + 64), k[1], 15, UI.SOFT)
		var l: Array = m.fighters.filter(func(f): return f.team == t)
		l.sort_custom(func(a, b): return a.kills * 2 + a.assists > b.kills * 2 + b.assists)
		for i in l.size():
			var f = l[i]
			var at := Vector2(x, y + 92 + i * 28)
			if f == m.player:
				draw_rect(Rect2(at.x - 8, at.y - 20, 566, 27), Color(UI.GOLD, 0.16))
			_text(at, f.pseudo, 18, UI.GOLD if f == m.player else INK)
			var kind: Array = D.TYPES[f.info.type]
			UI.sign_(self, kind[1], Rect2(at.x + 148, at.y - 15, 18, 18), kind[2])
			_text(at + Vector2(170, 0), f.info.name, 16, UI.SOFT)
			for k in [[300, f.kills], [360, f.deaths], [425, f.assists], [495, int(f.earned)]]:
				_text(at + Vector2(k[0], 0), str(k[1]), 18)


## Coin de la carte, en bas à droite.
## Place de la carte : en bas à droite (combinée), en bas à gauche (commandement), petite en haut à gauche (épurée).
func _map_scale() -> float:
	return {"commandement": 118.0, "epure": 78.0}.get(S.opt.interface, 105.0) / maxf(m.map.half.x, m.map.half.y)


func _map_frame() -> Rect2:
	var s: Vector2 = m.map.half * 2 * _map_scale()
	match S.opt.interface:
		"commandement": return Rect2(Vector2(20, size.y - s.y - 20), s)
		"epure": return Rect2(Vector2(24, 24), s)
	return Rect2(size - s - Vector2(20, 20), s)


func _under_map() -> Vector2:
	var r := _map_frame()
	return r.position + (Vector2(0, r.size.y + 26) if S.opt.interface == "epure" else Vector2(0, -12))


func _minimap() -> void:
	var half: Vector2 = m.map.half
	var k := _map_scale()
	var o := _map_frame().position
	var at := func(p: Vector3) -> Vector2: return o + (Vector2(p.x, p.z) + half) * k
	if S.opt.interface == "epure":
		draw_rect(Rect2(o, half * 2 * k).grow(4), Color(UI.DEEP, 0.85))
	else:
		UI.frame(self, "panneau_fin", Rect2(o, half * 2 * k))
	draw_rect(Rect2(o, half * 2 * k), BG)
	UI.draw_map(self, m.map, o, k, false)
	for b in m.bastions:
		draw_arc(at.call(b.pos), b.r * k, 0, TAU, 24, INK if b.owner < 0 else D.TEAM_COLOR[b.owner], 3)
	for c in m.creeps:
		if c.team < 2:
			if c.visible:
				draw_circle(at.call(c.global_position), 4 if c.kind == 3 else 2, D.TEAM_COLOR[c.team])
	for f in m.fighters:
		if not f.dead and f.shown:
			draw_circle(at.call(f.global_position), 6 if f == m.player else 4, Color.WHITE if f == m.player else D.TEAM_COLOR[f.face().team])


## Haut de l'écran : les deux camps, une bannière par point (remplie à la couleur de celui qui la tient), la capture et le temps.
func _objective(mid: float) -> void:
	var n: int = m.bastions.size()
	var step := 74.0
	for p in m.map.points:
		step = maxf(step, font.get_string_size(p.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16.0)
	var wide := maxf(step * n, 250.0) + 220.0
	var top := 10.0
	UI.frame(self, "panneau_fin", Rect2(mid - wide / 2, top + 2, wide, 138))
	for t in 2:                   # chaque camp, son rôle et ses héros debout
		var x := mid + (wide / 2 - 58) * (-1 if t == 0 else 1)
		_text(Vector2(x, top + 32), D.TEAM_NAME[t], 20, D.TEAM_COLOR[t], true)
		_text(Vector2(x, top + 54), "attaque" if t == m.attacker else "défend", 14, UI.SOFT, true)
		_text(Vector2(x, top + 84), "%d debout" % m.standing[t], 15, INK, true)
		if t == m.player.team:
			draw_rect(Rect2(x - 44, top + 96, 88, 3), D.TEAM_COLOR[t])
	for i in n:
		var b: Dictionary = m.bastions[i]
		var x: float = mid + (i - (n - 1) / 2.0) * step
		_banner(Vector2(x, top + 4), b)
		var name_c: Color = INK if b.owner < 0 else D.TEAM_COLOR[b.owner]
		_text(Vector2(x, top + 84), m.map.points[i].name, 14, name_c, true)
	var bar := 240.0
	draw_rect(Rect2(mid - bar / 2, top + 98, bar, 8), Color(0.05, 0.01, 0.02, 0.9))
	draw_rect(Rect2(mid - bar / 2, top + 98, bar * m.grip, 8), D.TEAM_COLOR[m.attacker])
	var held := 0
	for b in m.bastions:
		held += int(b.owner == m.attacker)
	var rate: float = D.ALL_POINTS if held == n and held > 1 else 1.0
	var need := ceili((1.0 - m.grip) * m.map.capture / rate)
	var left := maxi(0, int(D.TIME_LIMIT - m.clock))
	var clock := "prolongation" if left == 0 else "%d:%02d" % [floori(left / 60.0), left % 60]
	var txt := "%s  ·  %s" % [m.map.name, clock]
	if m.grip_dir == 1:
		txt = "Capture %d %%  ·  prise dans %d:%02d  ·  %s" % [roundi(m.grip * 100), floori(need / 60.0), need % 60, clock]
	elif m.grip > 0.0:
		txt = ("Sécurisation %d %%  ·  %s" if m.grip_dir == -1 else "Égalité : capture figée à %d %%  ·  %s") % [roundi(m.grip * 100), clock]
	_text(Vector2(mid, top + 128), txt, 16, INK, true)


## Bannière pendue à sa hampe ; le tissu se remplit d'en haut, à la couleur de l'équipe qui prend le point.
func _banner(at: Vector2, b: Dictionary) -> void:
	var wood := Color("7a5530")
	var rim := Color("b8863b")
	draw_rect(Rect2(at.x - 25, at.y, 50, 5), wood)
	var cloth := PackedVector2Array([at + Vector2(-21, 5), at + Vector2(21, 5), at + Vector2(21, 46), at + Vector2(0, 62), at + Vector2(-21, 46)])
	draw_colored_polygon(cloth, Color("2b1608"))
	var k: float = absf(b.cap)
	if k > 0.02:
		var c: Color = D.TEAM_COLOR[0 if b.cap < 0 else 1]
		var low := 5.0 + 57.0 * k
		var fill := PackedVector2Array()
		for p in cloth:
			fill.append(Vector2(p.x, minf(p.y, at.y + low)))
		draw_colored_polygon(fill, c if b.owner >= 0 else c.darkened(0.3))
	cloth.append(cloth[0])
	draw_polyline(cloth, rim, 2.5, true)


## Haut de l'écran, interface épurée : un losange par point, une fine barre de capture.
func _objective_slim(mid: float) -> void:
	var n: int = m.bastions.size()
	for i in n:
		var b: Dictionary = m.bastions[i]
		var p := Vector2(mid + (i - (n - 1) / 2.0) * 44.0 - 60.0, 30)
		var c: Color = INK if b.owner < 0 else D.TEAM_COLOR[b.owner]
		var gem := PackedVector2Array([p + Vector2(0, -10), p + Vector2(10, 0), p + Vector2(0, 10), p + Vector2(-10, 0)])
		draw_colored_polygon(gem, Color(D.TEAM_COLOR[0 if b.cap < 0 else 1], 0.25 + 0.75 * absf(b.cap)))
		gem.append(gem[0])
		draw_polyline(gem, c, 2.0, true)
		_text(p + Vector2(0, 28), m.map.points[i].name.split(" ")[-1].left(1), 13, c, true)
	var left := maxi(0, int(D.TIME_LIMIT - m.clock))
	_text(Vector2(mid + n * 22.0 - 10.0, 37), "prolong." if left == 0 else "%d:%02d" % [floori(left / 60.0), left % 60], 20, INK)
	draw_rect(Rect2(mid - 130, 66, 260, 4), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(mid - 130, 66, 260 * m.grip, 4), D.TEAM_COLOR[m.attacker])
	var txt := "%s %s" % ["Ton camp", "attaque" if m.player.team == m.attacker else "défend"]
	if m.grip_dir == 1:
		txt = "Capture en cours : %d %%" % roundi(m.grip * 100)
	elif m.grip > 0.0 and m.grip_dir == -1:
		txt = "Sécurisation : %d %%" % roundi(m.grip * 100)
	_text(Vector2(mid, 88), txt, 14, Color("ffe2a8"), true)


## Bas de l'écran, selon l'interface choisie.
func _draw_player(f, mid: float) -> void:
	var b := size.y
	if f.dead:
		_text(Vector2(mid, b / 2), "Retour dans %d s. Tu peux acheter (%s)." % [ceili(f.respawn), S.label("boutique")], 30, INK, true)
	elif not shop.visible:
		preload("res://scripts/viseur.gd").draw(self, Vector2(mid, b / 2), S.opt.viseur, S.opt.viseur_couleur, S.opt.viseur_taille)
		if S.opt.interface == "epure":     # la vie en arc autour du viseur, la recharge de l'ultime en face
			var k: float = clampf(f.hp / f.max_hp(), 0, 1)
			draw_arc(Vector2(mid, b / 2), 34, PI * 0.72, PI * 0.72 + PI * 0.56 * k, 24, Color("8fd97c") if k > 0.3 else Color("e2533f"), 3, true)
			var u: float = 1.0 - clampf(f.cds[3] / f.info.skills[3][1], 0, 1)
			draw_arc(Vector2(mid, b / 2), 34, -PI * 0.28, -PI * 0.28 + PI * 0.56 * u, 24, Color(UI.GOLD, 0.9), 3, true)
	match S.opt.interface:
		"commandement": _command_bar(f, mid)
		"epure": _slim_bar(f, mid)
		_: _center_bar(f, mid)
	_states(f, mid, {"commandement": 205.0, "epure": 150.0}.get(S.opt.interface, 168.0))


## Interface combinée : sous le viseur, la vie, les compétences, et les objets de part et d'autre.
func _center_bar(f, mid: float) -> void:
	var b := size.y
	var box := 64.0
	var gap := 15.0
	var row := b - 94.0
	var x0 := mid - (box * 4 + gap * 3) / 2
	var mh: float = f.max_hp()
	var hp := Rect2(mid - 160, row - 38, 320, 18)
	UI.frame(self, "barre", hp)
	_bar(hp, f.hp / mh, Color("8fd97c") if f.hp > mh * 0.3 else Color("e2533f"))
	if f.barrier > 1.0:
		draw_rect(Rect2(hp.position.x, hp.position.y, hp.size.x * minf(1.0, f.barrier / mh), 4), Color("d8f0c8"))
	_text(Vector2(mid, row - 24), "%d / %d" % [maxi(0, int(f.hp)), int(mh)], 14, INK, true)
	var gold := "%d or" % int(f.gold)
	var gw := font.get_string_size(gold, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	_text(Vector2(hp.position.x - 36 - gw, row - 23), gold, 18, D.TEAM_COLOR[0])
	UI.sign_(self, "piece", Rect2(hp.position.x - 60 - gw, row - 40, 20, 20), D.TEAM_COLOR[0])
	_tally(Vector2(hp.end.x + 36, row - 23), f)
	for i in 4:
		var r := Rect2(x0 + i * (box + gap), row, box, box)
		var vivid: Color = UI.GOLD if i == 3 else UI.TEAL
		var cd: float = f.cds[i]
		var swap: bool = f.hero == "vesk" and i == 0 and f.has_shadow
		var off := cd > 0.0 and not swap
		UI.frame(self, "case_fine", r)
		Icons.draw(self, f.hero + str(i), r.grow(-11), vivid, 0.35 if off else 1.0, false, r)
		if off:
			draw_rect(Rect2(r.position, Vector2(box, box * clampf(cd / f.info.skills[i][1], 0, 1))), Color(0.09, 0.02, 0.05, 0.6))
			_text(r.get_center() + Vector2(0, 10), str(ceili(cd)), 26, INK, true)
		draw_rect(r, vivid if not off else Color(vivid, 0.3), false, 2)
		var key := S.label("c%d" % i)
		draw_rect(Rect2(r.position.x, r.position.y, 10 + font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, 19), Color(UI.DEEP, 0.95))
		_text(r.position + Vector2(5, 14), key, 14, vivid)
		_text(Vector2(r.get_center().x, r.end.y + 16), "Échanger" if swap else (f.alt if i == 2 and f.alt != "" else f.info.skills[i][0]), 13, INK, true)
	for k in D.SLOTS:             # trois cases à gauche des compétences, trois à droite
		var side := -1 if k < 3 else 1
		var j := k if k < 3 else k - 3
		var x := x0 - 18 - 50 * (3 - j) if side < 0 else x0 + box * 4 + gap * 3 + 28 + 50 * j
		var r := Rect2(x, row + box - 40, 40, 40)
		UI.frame(self, "case_fine", r)
		if k < f.bag.size():
			var id: String = f.bag[k]
			Icons.draw(self, id, r.grow(-5), UI.GOLD, 1.0, false, r)
			draw_rect(r, UI.GOLD if D.ITEMS.has(id) else Color(UI.TEAL, 0.6), false, 1.5)
	var shop_txt := S.label("boutique") + " : boutique" + (" ouverte" if f.near_shop() else "")
	_text(Vector2(x0 - 18 - 50 * 3, b - 8), shop_txt, 13, UI.SOFT)
	if f.bag.has("EF"):
		_text(Vector2(x0 + box * 4 + gap * 3 + 28, b - 8), S.label("fumee") + " : Pas-de-fumée " + ("prêt" if f.blink_cd <= 0 else "%d s" % ceili(f.blink_cd)), 13, UI.SOFT)


## Bandeau de commandement : portrait, compétences, vie, grille d'objets et or, dans un seul panneau en bas.
func _command_bar(f, mid: float) -> void:
	var b := size.y
	var r := Rect2(mid - 430, b - 164, 860, 150)
	UI.frame(self, "panneau_fin", r)
	var face = _face(f.hero)
	var c := Vector2(r.position.x + 77, r.get_center().y)
	draw_circle(c, 61, UI.DEEP)
	if face:
		var disc := PackedVector2Array()       # portrait découpé en rond
		var uv := PackedVector2Array()
		for k in 40:
			var d := Vector2.from_angle(TAU * k / 40.0)
			disc.append(c + d * 57.0)
			uv.append(Vector2(0.5 + d.x * 0.5 * face.get_height() / face.get_width(), 0.5 + d.y * 0.5))
		draw_colored_polygon(disc, Color.WHITE, uv, face)
	draw_texture_rect(preload("res://images/cadres/anneau.png"), Rect2(c - Vector2(73, 73), Vector2(146, 146)), false, Color(1.5, 1.4, 1.3))
	var x0 := r.position.x + 156
	for i in 4:
		var q := Rect2(x0 + i * 84, r.position.y + 8, 68, 68)
		_skill(f, i, q, 13)
	var mh: float = f.max_hp()
	var hp := Rect2(x0 + 14, r.position.y + 117, 292, 18)
	UI.frame(self, "barre", hp)
	_bar(hp, f.hp / mh, Color("8fd97c") if f.hp > mh * 0.3 else Color("e2533f"))
	if f.barrier > 1.0:
		draw_rect(Rect2(hp.position.x, hp.position.y, hp.size.x * minf(1.0, f.barrier / mh), 3), Color("d8f0c8"))
	_text(hp.get_center() + Vector2(0, 6), "%d / %d" % [maxi(0, int(f.hp)), int(mh)], 14, INK, true)
	for k in D.SLOTS:
		var q := Rect2(x0 + 350 + (k % 3) * 52, r.position.y + 14 + floorf(k / 3.0) * 52, 46, 46)
		_slot(f, k, q)
	_text(Vector2(x0 + 350, r.end.y - 12), S.label("boutique") + " : boutique" + (" ouverte" if f.near_shop() else ""), 13, UI.SOFT)
	UI.sign_(self, "piece", Rect2(r.end.x - 154, r.position.y + 24, 32, 32), D.TEAM_COLOR[0])
	_text(Vector2(r.end.x - 116, r.position.y + 51), "%d" % int(f.gold), 30, D.TEAM_COLOR[0])
	_tally(Vector2(r.end.x - 152, r.position.y + 94), f)
	if f.bag.has("EF"):
		_text(Vector2(r.end.x - 150, r.position.y + 132), "Fumée " + ("prête" if f.blink_cd <= 0 else "%d s" % ceili(f.blink_cd)), 13, UI.SOFT)


## Interface épurée : la vie en gros chiffres à gauche, les compétences et les objets à droite, rien au milieu.
func _slim_bar(f, mid: float) -> void:
	var b := size.y
	var mh: float = f.max_hp()
	_text(Vector2(36, b - 128), f.info.name, 16, UI.SOFT)
	var hp := "%d" % maxi(0, int(f.hp))
	_text(Vector2(36, b - 78), hp, 46, INK if f.hp > mh * 0.3 else Color("ff7a66"))
	_text(Vector2(44 + font.get_string_size(hp, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x, b - 78), "/ %d" % int(mh), 18, UI.SOFT)
	draw_rect(Rect2(36, b - 66, 280, 6), Color(0, 0, 0, 0.45))
	draw_rect(Rect2(36, b - 66, 280 * clampf(f.hp / mh, 0, 1), 6), Color("8fd97c") if f.hp > mh * 0.3 else Color("e2533f"))
	if f.barrier > 1.0:
		draw_rect(Rect2(36, b - 72, 280 * minf(1.0, f.barrier / mh), 3), Color("d8f0c8"))
	UI.sign_(self, "piece", Rect2(34, b - 52, 22, 22), D.TEAM_COLOR[0])
	_text(Vector2(62, b - 34), "%d" % int(f.gold), 20, D.TEAM_COLOR[0])
	_tally(Vector2(150, b - 35), f)
	_text(Vector2(36, b - 12), "%s : boutique" % S.label("boutique"), 13, UI.SOFT)
	var right := size.x - 260.0 - 36.0
	for i in 4:
		_skill(f, i, Rect2(right + i * 66, b - 96, 56, 56), 9, true)
	for k in D.SLOTS:
		_slot(f, k, Rect2(right + 30 + k * 38, b - 140, 34, 34))
	if f.bag.has("EF"):
		_text(Vector2(right, b - 150), "Fumée " + ("prête" if f.blink_cd <= 0 else "%d s" % ceili(f.blink_cd)), 13, UI.SOFT)


## Une compétence : icône, recharge, touche, et son nom dessous sauf en interface épurée.
func _skill(f, i: int, r: Rect2, inset: float, light := false) -> void:
	var vivid: Color = UI.GOLD if i == 3 else UI.TEAL
	var cd: float = f.cds[i]
	var swap: bool = f.hero == "vesk" and i == 0 and f.has_shadow
	var off := cd > 0.0 and not swap
	if light:
		draw_rect(r, Color(UI.DEEP, 0.6))
	else:
		UI.frame(self, "case_fine", r)
	Icons.draw(self, f.hero + str(i), r.grow(-inset), vivid, 0.35 if off else 1.0, false, r)
	if off:
		draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * clampf(cd / f.info.skills[i][1], 0, 1))), Color(0.09, 0.02, 0.05, 0.6))
		_text(r.get_center() + Vector2(0, r.size.x * 0.15), str(ceili(cd)), int(r.size.x * 0.4), INK, true)
	draw_rect(r, (Color(INK, 0.8) if light else vivid) if not off else Color(vivid, 0.3), false, 1.5 if light else 2.0)
	var key := S.label("c%d" % i)
	if light:
		_text(Vector2(r.get_center().x, r.end.y + 15), key, 13, INK, true)
		return
	draw_rect(Rect2(r.position.x, r.position.y, 10 + font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x, 19), Color(UI.DEEP, 0.95))
	_text(r.position + Vector2(5, 14), key, 14, vivid)
	_text(Vector2(r.get_center().x, r.end.y + 15), "Échanger" if swap else (f.alt if i == 2 and f.alt != "" else f.info.skills[i][0]), 13, INK, true)


func _slot(f, k: int, r: Rect2) -> void:
	if S.opt.interface == "epure":
		draw_rect(r, Color(UI.DEEP, 0.85))
	else:
		UI.frame(self, "case_fine", r)
	if k < f.bag.size():
		var id: String = f.bag[k]
		Icons.draw(self, id, r.grow(-5), UI.GOLD, 1.0, false, r)
		draw_rect(r, UI.GOLD if D.ITEMS.has(id) else Color(UI.TEAL, 0.6), false, 1.5)
	else:
		draw_rect(r, Color(INK, 0.25), false, 1)


## Éliminations, morts et aides, chacune avec son signe.
func _tally(p: Vector2, f) -> void:
	for k in [["epee", f.kills, INK], ["crane", f.deaths, UI.SOFT], ["bouclier", f.assists, UI.SOFT]]:
		UI.sign_(self, k[0], Rect2(p.x, p.y - 15, 18, 18), k[2])
		_text(p + Vector2(21, 0), str(k[1]), 16, k[2])
		p.x += 30 + font.get_string_size(str(k[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x


## Écran de chargement : l'affiche pendant la connexion, puis le paysage de la carte quelques secondes, avec son nom.
var cover: Control
var cover_pic: TextureRect
var cover_name: Label
var cover_about: Label
func loading(pic: String, title := "", about := "", hold := 0.0) -> void:
	if m.headless or m.args.has("dossier"):
		return
	if cover == null:
		cover = Control.new()
		cover.mouse_filter = MOUSE_FILTER_IGNORE
		cover.z_index = 50
		add_child(cover)
		cover.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		cover_pic = TextureRect.new()
		cover_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cover_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		cover_pic.mouse_filter = MOUSE_FILTER_IGNORE
		cover.add_child(cover_pic)
		cover_pic.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		var dusk := TextureRect.new()      # bas de l'image assombri, pour le nom
		var g := Gradient.new()
		g.set_color(0, Color(0.06, 0.02, 0.04, 0.0))
		g.set_color(1, Color(0.06, 0.02, 0.04, 0.92))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill_to = Vector2(0, 1)
		dusk.texture = t
		dusk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		dusk.mouse_filter = MOUSE_FILTER_IGNORE
		cover.add_child(dusk)
		dusk.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		dusk.anchor_top = 0.6
		var v := UI.column(cover, 4)
		v.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
		v.offset_left = 70
		v.offset_top = -190
		v.offset_bottom = -50
		v.offset_right = 1100
		v.alignment = BoxContainer.ALIGNMENT_END
		cover_name = UI.label(v, "", 62, UI.GOLD, true)
		cover_about = UI.para(v, "", 22, UI.INK, 1000)
		var corner := UI.logo(cover, 300)
		corner.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
		corner.offset_left = -340
		corner.offset_right = -40
		corner.offset_top = 34
		corner.offset_bottom = 94
	var f := "res://images/ecrans/%s.jpg" % pic
	cover_pic.texture = load(f if ResourceLoader.exists(f) else "res://images/ecrans/affiche.jpg")
	cover_name.text = title
	cover_about.text = about
	cover.modulate.a = 1.0
	cover.visible = true
	if hold > 0.0:
		var tw := cover.create_tween()
		tw.tween_interval(hold)
		tw.tween_property(cover, "modulate:a", 0.0, 0.6)
		tw.tween_callback(func(): cover.visible = false)


var faces := {}
func _face(hero: String):
	if not faces.has(hero):
		var p := "res://images/portraits/%s.png" % hero
		faces[hero] = load(p) if ResourceLoader.exists(p) else null
	return faces[hero]


## Messages d'état au-dessus de l'interface : « lift », leur hauteur depuis le bas.
func _states(f, mid: float, lift: float) -> void:
	var b := size.y
	if f.note != "" and not f.dead:
		_text(Vector2(mid, b - lift - 24), f.note, 18, Color("ffe2a8"), true)
	if m.in_lava(f.global_position) and not f.dead:
		_text(Vector2(mid, b - lift - 48), "La lave te brûle !", 22, Color("ff7a35"), true)
	if m.map.tide != Vector2.ZERO:
		var next: Array = m.next_tide(m.clock)
		_text(_under_map(), "L'eau %s dans %d s" % ["monte" if next[1] else "baisse", ceili(next[0])] if next[0] > 0.0 else "L'eau baisse", 18,
			Color("ffd9a0") if next[1] and next[0] < 8.0 else Color("a8e4ea"))
	if m.map.storm != Vector2.ZERO:
		var next: Array = m.next_tide(m.clock, m.map.storm)
		_text(_under_map(), "Tempête de sable dans %d s" % ceili(next[0]) if next[1] else "Tempête : on n'y voit plus au loin", 18,
			Color("ffd9a0") if not next[1] or next[0] < 8.0 else Color("f0dcb0"))
	if f.dead:
		pass
	elif m.in_bath(f.global_position):
		_text(Vector2(mid, b - lift - 48), "Source chaude : elle te soigne", 20, Color("a8e07a"), true)
	elif m.in_water(f.global_position, m.clock):
		_text(Vector2(mid, b - lift - 48), "Tu patauges : prends un pont" if not m.map.water.is_empty() else "Tu patauges", 20, Color("a8e4ea"), true)
	if f.silence > 0.0:
		_text(Vector2(mid, b - lift), "Réduit au silence", 20, Color("ff7a66"), true)
	elif f.stun > 0.0:
		_text(Vector2(mid, b - lift), "Étourdi", 20, Color("ff7a66"), true)
	elif f.root > 0.0:
		_text(Vector2(mid, b - lift), "Immobilisé", 20, Color("ff7a66"), true)
	elif f.guard > 0.0:
		_text(Vector2(mid, b - lift), "Protégé de la mort", 20, Color("a8e07a"), true)
	elif m.effects.mortar_for(f):
		_text(Vector2(mid, b - lift), "Clic : tirer au mortier", 20, D.TEAM_COLOR[0], true)
	elif f.hero != "vesk" and f.mist_t > 1.0:
		_text(Vector2(mid, b - lift), "Brume : encore %d s" % maxi(0, int(D.MIST_AIR - f.mist_t)), 20, Color("cfe6e6"), true)
