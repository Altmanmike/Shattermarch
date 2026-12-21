extends Control
## La boutique : cinq composants, quatre objets à fabriquer, le sac et ce que l'achat change.

const D := preload("res://scripts/data.gd")
const UI := preload("res://scripts/ui.gd")
const S := preload("res://scripts/settings.gd")
const Icons := preload("res://scripts/icons.gd")
const Sfx := preload("res://scripts/sfx.gd")
const W := 1240.0
const H := 776.0
const NO := Color("ff8a70")
const STATS := [["hp", "Vie"], ["atk", "Attaque"], ["pow", "Pouvoir"], ["armor", "Armure"], ["speed", "Vitesse"]]

var m
var spots := {}               # identifiant -> rectangle cliquable
var hover := ""
var mouse := Vector2(-1, -1)
var had: Array = []           # sac vu à l'image précédente, pour fêter l'achat
var flash := {}               # identifiant -> instant de l'achat
var refusal := ""
var refused_at := -9999


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visible = false


func open() -> void:
	had = m.player.bag.duplicate()
	refusal = ""
	visible = true


func _process(_d: float) -> void:
	if not visible or m.player == null:
		return
	if m.player.bag != had:
		for id in m.player.bag:
			if m.player.bag.count(id) > had.count(id):
				flash[id] = Time.get_ticks_msec()
				Sfx.ui(self, "or", -4.0, 0.85 if D.ITEMS.has(id) else 1.1)
		had = m.player.bag.duplicate()
	hover = ""
	for id in spots:
		if spots[id].has_point(mouse):
			hover = id
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if hover != "" else CURSOR_ARROW
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		mouse = e.position
	if not e is InputEventMouseButton or not e.pressed or e.button_index != MOUSE_BUTTON_LEFT:
		return
	for id in spots:
		if spots[id].has_point(e.position):
			if id == "fermer":
				m.hud.toggle_shop()
				return
			var why := obstacle(id)
			if why == "":
				m.send("buy", id)
			else:
				refusal = why
				refused_at = Time.get_ticks_msec()
			Sfx.ui(self, "clic", -8.0, 1.0 if why == "" else 0.7)
			return


## Ce qui empêche l'achat, ou rien. Mêmes règles que fighter.buy(), qui décide.
func obstacle(id: String) -> String:
	var f = m.player
	if D.ITEMS.has(id) and f.bag.has(id):
		return "Tu as déjà cet objet"
	if not f.near_shop():
		return "Trop loin de la boutique"
	var miss: int = D.price(id, f.bag) - int(f.gold)
	if miss > 0:
		return "Il te manque %s or" % number(miss)
	if after(id).size() > D.SLOTS:
		return "Ton sac est plein"
	return ""


## Le sac après l'achat.
func after(id: String) -> Array:
	var bag: Array = m.player.bag.duplicate()
	if D.ITEMS.has(id):
		for c in id:
			bag.erase(c)
	bag.append(id)
	return bag


static func number(n: int) -> String:
	return "%d %03d" % [floori(n / 1000.0), n % 1000] if n >= 1000 else str(n)


static func title(id: String) -> String:
	return D.ITEMS[id].name if D.ITEMS.has(id) else D.COMPONENTS[id].name


func _write(p: Vector2, t: String, s: int, c := UI.INK, align := 0.0, f: Font = null) -> void:
	if f == null:
		f = UI.bold_font()
	p.x -= f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x * align
	draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)


func _frame(r: Rect2, fill: Color, edge: Color, wide := 2.0) -> void:
	draw_rect(r, fill)
	draw_rect(r, edge, false, wide)


func _coin(p: Vector2, r: float, c := UI.GOLD) -> void:
	UI.sign_(self, "piece", Rect2(p - Vector2(r, r) * 1.25, Vector2(r, r) * 2.5), c)


func _draw() -> void:
	if m.player == null:
		return
	var f = m.player
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.02, 0.04, 0.55))
	var o := ((size - Vector2(W, H)) / 2).floor()
	var wood: Texture2D = preload("res://images/ecrans/fond_boutique.jpg")
	var wide := wood.get_height() * W / H      # recadré aux proportions du panneau
	draw_texture_rect_region(wood, Rect2(o, Vector2(W, H)), Rect2((wood.get_width() - wide) / 2.0, 0, wide, wood.get_height()), Color(1.0, 0.95, 0.95))
	draw_rect(Rect2(o + Vector2(24, 24), Vector2(W - 48, H - 48)), Color(UI.DEEP, 0.5))     # voile : les textes restent lisibles
	draw_rect(Rect2(o, Vector2(W, H)), Color(UI.GOLD, 0.7), false, 2.0)
	# auvent rayé, comme un étal
	var n := 31
	for i in n:
		var w := W / n
		var c: Color = UI.GOLD if i % 2 == 0 else Color("8c2f3c")
		draw_rect(Rect2(o + Vector2(i * w, -20), Vector2(w, 20)), c)
		draw_circle(o + Vector2((i + 0.5) * w, 0), w / 2, c, true, -1, true)
	_write(o + Vector2(36, 74), "Boutique", 46, UI.GOLD, 0.0, UI.title_font())
	var near: bool = f.near_shop()
	var told: bool = Time.get_ticks_msec() - refused_at < 2200 and refusal != ""
	_write(o + Vector2(250, 70), refusal if told else ("Ouverte : clique sur ce que tu veux acheter" if near else "Trop loin : reviens à ta base ou sur un point de ton camp"), 19,
		NO if told or not near else UI.SOFT)
	var money := number(int(f.gold)) + " or"
	_write(o + Vector2(W - 100, 74), money, 34, UI.GOLD, 1.0)
	_coin(o + Vector2(W - 122 - UI.bold_font().get_string_size(money, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x, 63), 15)
	spots = {"fermer": Rect2(o + Vector2(W - 68, 36), Vector2(40, 40))}
	var x: Rect2 = spots.fermer
	_frame(x, Color("6d2a3f") if hover == "fermer" else UI.DEEP, Color(UI.GOLD, 0.5))
	draw_line(x.position + Vector2(13, 13), x.end - Vector2(13, 13), UI.INK, 3, true)
	draw_line(x.position + Vector2(27, 13), x.position + Vector2(13, 27), UI.INK, 3, true)

	_section(o + Vector2(36, 118), "Composants", "à porter tels quels, ou à assembler")
	var i := 0
	for id in D.COMPONENTS:
		_component(id, Rect2(o + Vector2(36 + i * 236, 132), Vector2(224, 178)))
		i += 1
	_section(o + Vector2(36, 348), "Objets", "deux composants + %s or ; ce que tu as déjà est déduit" % number(D.FEE))
	i = 0
	for id in D.ITEMS:
		_item(id, Rect2(o + Vector2(36 + i * 295.5, 362), Vector2(281, 280)))
		i += 1
	_bag(o + Vector2(36, 668))
	_stats(o + Vector2(560, 668))


func _section(p: Vector2, a: String, b: String) -> void:
	_write(p, a, 22, UI.INK)
	var w := UI.bold_font().get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_write(p + Vector2(w + 14, 0), b, 17, UI.SOFT, 0.0, UI.body_font())


## Fond commun des cartes. Rend le voile à poser : 1 si l'achat est possible.
func _card(id: String, r: Rect2) -> float:
	spots[id] = r
	var why := obstacle(id)
	var linked: bool = hover != "" and hover != id and (D.ITEMS.has(hover) and id in hover.split("") or D.ITEMS.has(id) and hover in id.split(""))
	var edge := Color(UI.GOLD, 0.28)
	if hover == id:
		edge = UI.GOLD
	elif linked:
		edge = UI.TEAL
	elif why == "":
		edge = Color(UI.GOLD, 0.65)
	_frame(r, Color("55203a") if hover == id else Color(UI.UP, 0.95 if why == "" else 0.6), edge, 3.0 if hover == id or linked else 2.0)
	var age: float = (Time.get_ticks_msec() - flash.get(id, -9999)) / 600.0
	if age < 1.0:
		draw_rect(r.grow(age * 10.0), Color(UI.GOLD, 0.5 * (1.0 - age)), false, 4.0)
		draw_rect(r, Color(1, 0.9, 0.6, 0.3 * (1.0 - age)))
	return 1.0 if why == "" or m.player.bag.has(id) else 0.6


func _price(id: String, r: Rect2) -> void:
	var f = m.player
	var why := obstacle(id)
	var p := D.price(id, f.bag)
	if D.ITEMS.has(id) and f.bag.has(id):
		draw_rect(r, Color(UI.TEAL, 0.9))
		_write(r.get_center() + Vector2(0, 7), "Dans ton sac", 19, UI.DEEP, 0.5)
		return
	draw_rect(r, UI.GOLD if why == "" else Color(UI.DEEP, 0.9))
	var t := number(p) + " or"
	if why != "" and p > f.gold:
		t += "   (manque %s)" % number(p - int(f.gold))
	var w := UI.bold_font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	var c := r.get_center() + Vector2(13, 7)
	_write(c, t, 19, UI.DEEP if why == "" else (NO if p > f.gold else UI.SOFT), 0.5)
	_coin(c + Vector2(-w / 2 - 16, -7), 9, Color("8c2f1c") if why == "" else UI.GOLD)


func _component(id: String, r: Rect2) -> void:
	var dim := _card(id, r)
	var k: Dictionary = D.COMPONENTS[id]
	Icons.draw(self, id, Rect2(r.position + Vector2(r.size.x / 2 - 36, 12), Vector2(72, 72)), UI.GOLD, dim)
	var top := r.position + Vector2(r.size.x / 2, 0)
	_write(top + Vector2(0, 107), k.name, 19, Color(UI.INK, dim), 0.5)
	_write(top + Vector2(0, 130), k.txt, 17, Color(UI.TEAL, dim), 0.5)
	_price(id, Rect2(r.position + Vector2(2, r.size.y - 36), Vector2(r.size.x - 4, 34)))
	var many: int = m.player.bag.count(id)
	if many > 0:
		draw_rect(Rect2(r.end.x - 42, r.position.y + 2, 40, 24), UI.TEAL)
		_write(Vector2(r.end.x - 22, r.position.y + 20), "x%d" % many, 17, UI.DEEP, 0.5)


func _item(id: String, r: Rect2) -> void:
	var dim := _card(id, r)
	var k: Dictionary = D.ITEMS[id]
	_frame(Rect2(r.position + Vector2(14, 14), Vector2(92, 92)), UI.DEEP, Color(UI.GOLD, 0.5 * dim))
	Icons.draw(self, id, Rect2(r.position + Vector2(20, 20), Vector2(80, 80)), UI.GOLD, dim)
	var font := UI.bold_font()
	var name_h := font.get_multiline_string_size(k.name, HORIZONTAL_ALIGNMENT_LEFT, 160, 20).y
	draw_multiline_string(font, r.position + Vector2(117, 33), k.name, HORIZONTAL_ALIGNMENT_LEFT, 160, 20, -1, Color(UI.INK, dim))
	for i in 2:
		_write(r.position + Vector2(117, 33 + name_h + i * 20), D.COMPONENTS[id[i]].txt, 16, Color(UI.TEAL, dim))
	# recette : une coche sur ce qu'on a déjà
	var y := r.position.y + 118
	var got: Array = m.player.bag.duplicate()
	for i in 2:
		var b := Rect2(r.position.x + 14 + i * 66, y, 42, 42)
		var has: bool = got.has(id[i])
		got.erase(id[i])
		_frame(b, UI.DEEP, UI.TEAL if has else Color(UI.SOFT, 0.35))
		Icons.draw(self, id[i], b.grow(-6), UI.GOLD, 1.0 if has else 0.65, false, b)
		if has:
			draw_circle(b.end - Vector2(3, 3), 9, UI.TEAL, true, -1, true)
			draw_polyline(PackedVector2Array([b.end + Vector2(-8, -3), b.end + Vector2(-4, 1), b.end + Vector2(2, -7)]), UI.DEEP, 2.5, true)
		_write(Vector2(b.end.x + 12, y + 28), "+", 22, UI.SOFT, 0.5)
	_write(Vector2(r.position.x + 152, y + 28), number(D.FEE) + " or", 18, UI.SOFT)
	draw_multiline_string(UI.body_font(), r.position + Vector2(14, 186), k.txt.replace("Touche 1 (&)", "Touche " + S.label("fumee")), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 26, 17, 3, Color(UI.INK, maxf(dim, 0.75)))
	_price(id, Rect2(r.position + Vector2(2, r.size.y - 40), Vector2(r.size.x - 4, 38)))


func _bag(p: Vector2) -> void:
	_write(p + Vector2(0, 14), "Ton sac", 19, UI.INK)
	var bag: Array = m.player.bag
	for i in D.SLOTS:
		var b := Rect2(p + Vector2(i * 76, 24), Vector2(66, 66))
		var full: bool = i < bag.size()
		_frame(b, UI.DEEP, (UI.GOLD if D.ITEMS.has(bag[i]) else Color(UI.TEAL, 0.8)) if full else Color(UI.SOFT, 0.2))
		if full:
			Icons.draw(self, bag[i], b.grow(-8), UI.GOLD, 1.0, false, b)
			if D.ITEMS.has(hover) and bag[i] in hover.split("") and not bag.has(hover):
				draw_rect(b, UI.TEAL, false, 4.0)


## Les cinq valeurs du héros ; au survol d'un achat, ce qu'il ajoute.
func _stats(p: Vector2) -> void:
	var ready: bool = hover != "" and hover != "fermer" and not (D.ITEMS.has(hover) and m.player.bag.has(hover))
	_write(p + Vector2(0, 14), "Avec « %s »" % title(hover) if ready else "Tes valeurs", 19, UI.TEAL if ready else UI.INK)
	for i in STATS.size():
		var r := Rect2(p + Vector2(i * 129, 24), Vector2(119, 66))
		var key: String = STATS[i][0]
		var now: float = m.player.stat(key)
		var more := 0.0
		if ready:
			for part in [[after(hover), 1.0], [m.player.bag, -1.0]]:
				for id in part[0]:
					for c in id:
						if D.COMPONENTS[c].stat == key:
							more += D.COMPONENTS[c].val * part[1]
		_frame(r, UI.DEEP, UI.TEAL if more > 0.001 else Color(UI.SOFT, 0.2))
		_write(r.position + Vector2(10, 23), STATS[i][1], 16, UI.SOFT)
		var t := "%.1f" % now if key == "speed" else str(roundi(now))
		_write(r.position + Vector2(10, 53), t, 24, UI.INK)
		if more > 0.001:
			_write(Vector2(r.end.x - 8, r.position.y + 53), "+%.2f" % more if key == "speed" else "+%d" % roundi(more), 18, UI.TEAL, 1.0)
