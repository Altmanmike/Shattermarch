extends RefCounted
## Bâtiments des cartes : donjon, manoir, remparts… Ceux à étage se visitent : on monte par de vrais escaliers.
## Chaque pièce est posée dans un repère local ; « real » dit si elle arrête les personnages.

const KINDS := ["donjon", "manoir", "courtine", "porterie", "guet", "terrasse", "moulin", "tente", "palissade", "champ", "tombes",
	"mine", "statue", "arche", "chariot", "cloitre", "aiguille", "menhir",
	"pyramide", "riad", "passerelle", "caravanserail", "galion", "vasques", "colosse", "tete", "fromager", "squelette", "etal", "pont"]
const Rooms := preload("res://scripts/meubles.gd")
const WOOD := "6a4a38"
const BEAM := "4c352a"
const PLANK := "9a7650"
const SMOOTH := [WOOD, BEAM, PLANK, "7a563c", "7a4e34", "55362a", "ece2c8", "ead2a6"]     # bois, os et murs crépis : pas de blocs taillés

var w                         # world.gd
var mats := {}
var boxes := {}
var furniture := {}           # formes des meubles déjà fabriquées (meubles.gd)


func material(c: Color, stone: bool) -> StandardMaterial3D:
	var k := c.to_html() + str(stone)
	if not mats.has(k):
		mats[k] = w._stone(c) if stone else w.mat(c)
	return mats[k]


func brick(n: Node3D, s: Vector3, p: Vector3, c: Color, real := true, tilt := Vector3.ZERO) -> void:
	if real:
		brick_body(n, s, p, tilt)
	if w.headless:
		return
	var i := MeshInstance3D.new()
	if not boxes.has(s):      # pièces identiques : une seule forme, dessinée en une fois
		boxes[s] = BoxMesh.new()
		boxes[s].size = s
	i.mesh = boxes[s]
	if s.length() < 2.5:    # les petits détails disparaissent au loin
		i.visibility_range_end = 75.0
	i.material_override = material(c, real and s.length() > 4.0 and not c.to_html(false) in SMOOTH)
	i.position = p
	i.rotation = tilt
	n.add_child(i)


func brick_body(n: Node3D, s: Vector3, p: Vector3, tilt := Vector3.ZERO) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = s
	cs.shape = sh
	b.add_child(cs)
	b.position = p
	b.rotation = tilt
	n.add_child(b)


func spire(n: Node3D, r: float, h: float, p: Vector3, c: Color, sides := 14) -> void:
	if w.headless:
		return
	var k: MeshInstance3D = w.cone(n, 0.04, r, h, p, c)
	(k.mesh as CylinderMesh).radial_segments = sides
	if sides == 4:
		k.rotation.y = PI / 4


## Escalier plein, du bas « a » au haut « b » (milieu des marches), large de « wide ».
func stairs(n: Node3D, a: Vector3, b: Vector3, wide: float, c: Color) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var side := d.normalized().cross(Vector3.UP) * wide / 2
	var pts := PackedVector3Array()
	for s in [-1.0, 1.0]:
		pts.append_array([a + side * s, b + side * s, Vector3(b.x, a.y - 0.02, b.z) + side * s])
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = sh
	var body := StaticBody3D.new()
	body.add_child(cs)
	n.add_child(body)
	if w.headless:
		return
	var count := ceili((b.y - a.y) / 0.3)
	for i in count:
		var top := (b.y - a.y) * (i + 0.6) / count
		var m := BoxMesh.new()
		m.size = Vector3(wide, top, d.length() / count + 0.02)
		var k := MeshInstance3D.new()
		k.mesh = m
		k.material_override = material(c.lightened(0.05 * (i % 2)), false)
		k.position = a + d * ((i + 0.5) / count) + Vector3.UP * top / 2
		k.rotation.y = atan2(d.x, d.z)
		n.add_child(k)


## Lanterne pendue : sans elle, les salles seraient trop sombres.
func lamp(n: Node3D, p: Vector3, wide := 9.0) -> void:
	if w.headless:
		return
	var l := OmniLight3D.new()
	l.light_color = Color("ffc27a")
	l.light_energy = 2.2
	l.omni_range = wide
	l.position = p
	n.add_child(l)
	brick(n, Vector3(0.3, 0.45, 0.3), p + Vector3.UP * 0.3, Color("ffd58a"), false)
	brick(n, Vector3(0.06, 0.45, 0.06), p + Vector3.UP * 0.73, Color("2c2630"), false)     # tige jusqu'au plafond


## Parapet crénelé le long de x, de x0 à x1.
func battlement(n: Node3D, x0: float, x1: float, y: float, z: float, c: Color) -> void:
	var long := x1 - x0
	if long < 0.6:
		return
	if long >= 1.8:           # créneaux sculptés ; ce qui arrête les personnages reste un simple muret
		brick_body(n, Vector3(long, 0.95, 0.5), Vector3((x0 + x1) / 2, y + 0.47, z))
		if w.headless:
			return
		var many := maxi(1, roundi(long / 3.3))
		for i in many:
			w.looks.piece(n, "creneau", Vector3(x0 + (i + 0.5) * long / many, y - 1.02, z), Vector3(long / many, 2.6, 1.2), 0.0 if z > 0.0 else PI)
		return
	brick(n, Vector3(long, 0.95, 0.5), Vector3((x0 + x1) / 2, y + 0.47, z), c)
	var k := maxi(1, int(long / 2.0))
	for i in k:
		brick(n, Vector3(1.0, 0.65, 0.5), Vector3(x0 + (i + 0.5) * long / k, y + 1.27, z), c, false)


func window(n: Node3D, p: Vector3, size: Vector3, turn: float) -> void:
	if not w.headless:
		w.looks.piece(n, "fenetre", p, size, turn, w.tone("wall").lightened(0.08))


## Haut d'une tour carrée : murs sculptés et toit de tuiles. « body » : largeur du corps ; le toit déborde d'un tiers.
func turret(n: Node3D, p: Vector3, body: float, high: float, turn := 0.0) -> void:
	if not w.headless:
		w.looks.piece(n, "tourelle", p, Vector3(body * 1.31, high, body * 1.31), turn)


## Pilier sculpté ; « wide » : largeur qui arrête les personnages.
func _pillar(n: Node3D, p: Vector3, wide: float, high: float, c: Color) -> void:
	brick_body(n, Vector3(wide, high, wide), p + Vector3.UP * high / 2)
	if not w.headless:
		w.looks.piece(n, "pilier", p, Vector3(wide * 1.45, high, wide * 1.45), 0.0, c)


func _turned(n: Node3D, deg: float) -> Node3D:
	var t := Node3D.new()
	t.rotation.y = deg_to_rad(deg)
	n.add_child(t)
	return t


func build(o: Dictionary) -> void:
	var n := Node3D.new()
	n.position = w.at(o.pos)
	n.rotation.y = deg_to_rad(o.get("angle", 0.0))
	w.ground.add_child(n)
	var s := Vector3.ONE
	if o.has("taille"):
		s = Vector3(o.taille[0], o.taille[1], o.taille[2])
	call("_" + o.type, n, s, o)


## Donjon carré : une salle traversante au rez-de-chaussée, une terrasse crénelée au-dessus, un escalier de chaque côté.
func _donjon(n: Node3D, _s: Vector3, o: Dictionary) -> void:
	var c: Color = w.tone("wall")
	var cap: Color = w.tone("cap")
	var h := 4.5
	for x in [-1, 1]:         # façades percées d'un grand porche
		for z in [-1, 1]:
			brick(n, Vector3(1.2, h, 7.5), Vector3(9.4 * x, h / 2, 6.25 * z), c)
			brick(n, Vector3(1.6, h, 0.7), Vector3(9.5 * x, h / 2, 2.9 * z), cap, false)
			brick(n, Vector3(0.12, 2.6, 1.2), Vector3(10.06 * x, 2.8, 6.2 * z), w.D.TEAM_COLOR[0 if x < 0 else 1], false)
		brick(n, Vector3(1.2, 0.8, 5.2), Vector3(9.4 * x, h - 0.4, 0), c)
	for z in [-1, 1]:
		brick(n, Vector3(20, h, 1.2), Vector3(0, h / 2, 9.4 * z), c)
		for x in [-5.5, 0, 5.5]:
			brick(n, Vector3(0.35, 1.5, 0.1), Vector3(x, 2.6, 8.76 * z), Color("ffd58a"), false)
		for x in [-5, 5]:
			_pillar(n, Vector3(x, 0, 5 * z), 1.3, h - 0.5, cap)
	brick(n, Vector3(20, 0.5, 20), Vector3(0, h - 0.25, 0), w.tone("floor"))
	lamp(n, Vector3(0, 3.3, 5), 13.0)
	lamp(n, Vector3(0, 3.3, -5), 13.0)
	if o.get("salle", "") == "trone":
		_throne_hall(n, c)
	else:
		_hall(n, c, o.get("salle", "") == "banquet")
	if o.get("abris", false):
		_cover(n, h, c.lightened(0.1), cap)
	for k in [0, 180]:        # escalier extérieur, palier, et trouée dans le parapet
		var t := _turned(n, k)
		stairs(t, Vector3(-5.5, 0, 11.4), Vector3(3.0, h, 11.4), 2.8, c.lightened(0.08))
		brick(t, Vector3(3.4, h, 2.8), Vector3(4.7, h / 2, 11.4), c)
		battlement(t, -8.6, 2.9, h, 9.7, c)
		battlement(t, 6.5, 8.6, h, 9.7, c)
		battlement(t, 3.0, 6.4, h, 12.6, c)
		battlement(_turned(t, 90), -8.6, 8.6, h, 9.7, c)
		brick(t, Vector3(0.5, 1.2, 2.8), Vector3(6.2, h + 0.6, 11.4), c)
	for x in [-1, 1]:
		for z in [-1, 1]:
			brick(n, Vector3(3.0, 8.2, 3.0), Vector3(9.8 * x, 4.1, 9.8 * z), c.darkened(0.06))
			turret(n, Vector3(9.8 * x, 6.3, 9.8 * z), 3.1, 6.3, (0.0 if x > 0 else PI) + PI / 2)


## Abris de la terrasse, les mêmes pour les deux escaliers : un mur à l'arrivée, un mur en biais, un pilier à brasero.
## Plus hauts que les tirs (1,3 m) ; le milieu et le chemin direct depuis l'escalier restent libres.
func _cover(n: Node3D, h: float, c: Color, cap: Color) -> void:
	for k in [0, 180]:
		var t := _turned(n, k)
		for q in [[Vector3(5.3, h, 5.8), 0.0, 3.2], [Vector3(-4.2, h, 4.2), -45.0, 3.4]]:
			var wall := _turned(t, q[1])
			wall.position = q[0]
			brick(wall, Vector3(q[2], 1.7, 0.8), Vector3(0, 0.85, 0), c)
			brick(wall, Vector3(q[2] + 0.2, 0.2, 1.0), Vector3(0, 1.75, 0), cap, false)
		brick(t, Vector3(1.2, 2.2, 1.2), Vector3(6.2, h + 1.1, 0.4), c)
		brick(t, Vector3(1.5, 0.25, 1.5), Vector3(6.2, h + 2.3, 0.4), cap, false)
		brick(t, Vector3(0.9, 0.35, 0.9), Vector3(6.2, h + 2.55, 0.4), Color("ff8a3c"), false, Vector3(0.1, 0.5, 0.1))
		if not w.headless:
			var fire := OmniLight3D.new()
			fire.light_color = Color("ff8a45")
			fire.light_energy = 2.0
			fire.omni_range = 7.0
			fire.position = Vector3(6.2, h + 3.2, 0.4)
			t.add_child(fire)


func furnish(n: Node3D, kind: String) -> void:
	var rooms := Rooms.new()  # gardé nulle part : les deux se tiendraient l'un l'autre en mémoire
	rooms.kit = self
	rooms.build(n, kind)


## Pièce lumineuse, sans collision.
func ember(n: Node3D, s: Vector3, p: Vector3, tilt := Vector3.ZERO, lava := false) -> void:
	if w.headless:
		return
	var i: MeshInstance3D = w.box(n, s, p, Color("ff7a2c"), true)
	i.rotation = tilt
	if lava:
		i.material_override = w._lava()


## Salle de la Citadelle : le Trône de Cendre d'un côté, la forge de l'autre, entre des chutes de lave.
## Les deux côtés arrêtent les personnages exactement pareil ; la lave du décor est derrière une margelle et ne brûle pas.
func _throne_hall(n: Node3D, c: Color) -> void:
	var cap: Color = w.tone("cap")
	var ash := Color("6a6672")
	var iron := Color("454957")
	for x in 6:               # grandes dalles sombres
		for z in 6:
			brick(n, Vector3(2.95, 0.06, 2.9), Vector3((x - 2.5) * 3.0, 0.04, (z - 2.5) * 2.92), w.tone("floor").darkened(0.05 if (x + z) % 2 == 0 else 0.2), false)
	brick(n, Vector3(19.4, 0.04, 2.6), Vector3(0, 0.09, 0), Color("211a2b"), false)
	for k in 3:               # emblème au milieu : losanges emboîtés
		brick(n, Vector3(2.6 - k * 0.8, 0.05, 2.6 - k * 0.8), Vector3(0, 0.1 + k * 0.012, 0), [iron, Color("211a2b"), Color("d9622a")][k], false, Vector3(0, PI / 4, 0))
	for side in 2:
		var t := _turned(n, side * 180)
		ember(t, Vector3(19.4, 0.05, 0.1), Vector3(0, 0.09, 1.3))
		brick(t, Vector3(7.4, 0.1, 3.4), Vector3(0, 0.08, 7.1), cap, false)
		ember(t, Vector3(7.4, 0.05, 0.08), Vector3(0, 0.1, 5.36))
		# ce qui arrête : le socle, le haut dossier (ou la hotte), l'enclume (ou le coffre), les margelles, les gardes
		brick_body(t, Vector3(2.4, 1.0, 1.4), Vector3(0, 0.5, 7.3))
		brick_body(t, Vector3(2.4, 3.9, 0.8), Vector3(0, 1.95, 8.4))
		if not w.headless:     # le trône d'un côté, la forge de l'autre : modèles sculptés
			w.looks.piece(t, "trone" if side == 0 else "forge", Vector3(0, 0, 7.75), Vector3(3.1, 4.3, 2.2) if side == 0 else Vector3(2.9, 4.1, 2.3), PI, ash if side == 0 else cap.lightened(0.2))
		brick(t, Vector3(1.1, 0.7, 0.6), Vector3(0, 0.45, 5.0), iron)
		for x in [-1, 1]:
			brick(t, Vector3(1.7, 0.5, 1.1), Vector3(2.4 * x, 0.25, 8.25), cap)
			ember(t, Vector3(1.4, 0.06, 0.8), Vector3(2.4 * x, 0.5, 8.25), Vector3.ZERO, true)
			ember(t, Vector3(1.2, 3.6, 0.12), Vector3(2.4 * x, 2.2, 8.72), Vector3.ZERO, true)
			for e in [-1, 1]:
				brick(t, Vector3(0.28, 4.0, 0.5), Vector3(2.4 * x + 0.74 * e, 2.0, 8.6), iron, false)
			_guard(t, Vector3(6.6 * x, 0, 7.7), ash, iron)
			# piliers cerclés de braise, cages pendues à leurs chaînes, bannières noires
			brick(t, Vector3(1.6, 0.35, 1.6), Vector3(5 * x, 3.8, 5), iron, false)
			brick(t, Vector3(1.6, 0.35, 1.6), Vector3(5 * x, 0.2, 5), iron, false)
			ember(t, Vector3(1.36, 0.09, 1.36), Vector3(5 * x, 2.75, 5))
			ember(t, Vector3(1.36, 0.09, 1.36), Vector3(5 * x, 0.6, 5))
			_cage(t, Vector3(7.2 * x, 2.8, 4.0), iron)
			brick(t, Vector3(0.08, 2.9, 1.7), Vector3(8.74 * x, 2.35, 6.2), Color("17131d"), false)
			brick(t, Vector3(0.1, 0.14, 1.9), Vector3(8.72 * x, 3.8, 6.2), iron, false)
			ember(t, Vector3(0.1, 0.6, 0.6), Vector3(8.7 * x, 2.5, 6.2), Vector3(PI / 4, 0, 0))
			brick(t, Vector3(0.5, 0.35, 8.8), Vector3(7.2 * x, 3.85, 4.4), iron, false)
		if not w.headless:
			for x in [-1, 1]:
				var glow := OmniLight3D.new()
				glow.light_color = Color("ff7038")
				glow.light_energy = 3.0
				glow.omni_range = 8.0
				glow.position = Vector3(3.0 * x, 1.8, 7.0)
				t.add_child(glow)


func _throne(t: Node3D, ash: Color, iron: Color) -> void:
	brick(t, Vector3(1.5, 0.14, 1.2), Vector3(0, 1.06, 7.2), Color("7a2438"), false)
	for x in [-1, 1]:
		brick(t, Vector3(0.4, 0.6, 1.4), Vector3(1.0 * x, 1.3, 7.3), ash.lightened(0.12), false)
		ember(t, Vector3(0.26, 0.26, 0.26), Vector3(1.0 * x, 1.72, 6.75), Vector3(0.6, 0.6, 0))
	for k in 7:               # dossier en éventail de lames
		var a := (k - 3) * 0.17
		brick(t, Vector3(0.2, 2.7 - absf(k - 3) * 0.22, 0.14), Vector3(sin(a) * 1.9, 1.0 + cos(a) * 1.35, 7.9 + 0.02 * k), Color("8e95a6").darkened(0.22 * (k % 2)), false, Vector3(0, 0, -a))
	ember(t, Vector3(0.42, 0.42, 0.2), Vector3(0, 2.95, 7.78), Vector3(0, 0, PI / 4))
	brick(t, Vector3(1.2, 0.16, 0.7), Vector3(0, 0.84, 5.0), Color("b98a3a"), false)     # coffre aux offrandes
	brick(t, Vector3(0.2, 0.26, 0.06), Vector3(0, 0.62, 4.68), Color("e0b04a"), false)


func _forge(t: Node3D, iron: Color, cap: Color) -> void:
	ember(t, Vector3(1.9, 0.2, 1.0), Vector3(0, 1.05, 7.25), Vector3(0, 0, 0), true)     # braises
	ember(t, Vector3(1.5, 1.0, 0.1), Vector3(0, 1.6, 7.97), Vector3.ZERO, true)
	brick(t, Vector3(2.7, 0.9, 1.7), Vector3(0, 3.0, 7.5), iron, false)                  # hotte
	brick(t, Vector3(1.9, 0.7, 1.3), Vector3(0, 3.7, 7.6), cap, false)
	brick(t, Vector3(1.5, 0.22, 0.5), Vector3(0.1, 0.9, 5.0), iron.lightened(0.25), false)     # enclume, lame rougie et marteau
	ember(t, Vector3(1.1, 0.05, 0.14), Vector3(0.25, 1.04, 5.0), Vector3(0, 0.25, 0))
	brick(t, Vector3(0.28, 0.2, 0.2), Vector3(-0.45, 1.12, 5.0), iron.lightened(0.4), false)
	brick(t, Vector3(0.08, 0.08, 0.7), Vector3(-0.45, 1.12, 4.75), Color(WOOD), false)
	for k in 3:               # épées finies, plantées contre le socle
		brick(t, Vector3(0.1, 1.2, 0.04), Vector3(-0.6 + 0.6 * k, 0.75, 6.54), Color("aeb6c4"), false, Vector3(-0.1, 0, 0.06 * (k - 1)))
		brick(t, Vector3(0.36, 0.07, 0.08), Vector3(-0.6 + 0.6 * k, 1.36, 6.48), Color("b98a3a"), false)


## Armure géante appuyée sur son épée, les yeux rouges.
func _guard(t: Node3D, p: Vector3, ash: Color, iron: Color) -> void:
	brick(t, Vector3(1.4, 0.5, 1.4), p + Vector3(0, 0.25, 0), iron)
	brick(t, Vector3(1.0, 2.6, 0.7), p + Vector3(0, 1.8, 0.1), ash.darkened(0.1))
	brick(t, Vector3(1.5, 0.45, 0.85), p + Vector3(0, 2.75, 0.1), iron.lightened(0.12), false)
	brick(t, Vector3(0.5, 0.6, 0.5), p + Vector3(0, 3.3, 0.05), ash.lightened(0.08), false)
	ember(t, Vector3(0.34, 0.07, 0.06), p + Vector3(0, 3.33, -0.2))
	brick(t, Vector3(0.16, 1.7, 0.06), p + Vector3(0, 1.3, -0.45), Color("aeb6c4"), false)
	brick(t, Vector3(0.6, 0.12, 0.12), p + Vector3(0, 2.15, -0.45), iron, false)


func _cage(t: Node3D, p: Vector3, iron: Color) -> void:
	for k in 4:
		brick(t, Vector3(0.14, 0.2, 0.05), p + Vector3(0, 0.45 + 0.2 * k, 0), iron, false, Vector3(0, PI / 2 * (k % 2), 0))
	for x in [-1, 1]:
		for z in [-1, 1]:
			brick(t, Vector3(0.05, 0.6, 0.05), p + Vector3(0.22 * x, 0, 0.22 * z), iron, false)
	for y in [-1, 1]:
		brick(t, Vector3(0.55, 0.06, 0.55), p + Vector3(0, 0.32 * y, 0), iron, false)
	ember(t, Vector3(0.28, 0.36, 0.28), p)


## Intérieur du donjon : dallage, tapis, tables, cheminées et bannières. Le passage central reste libre.
func _hall(n: Node3D, c: Color, feast := false) -> void:
	for x in 6:               # dalles en damier
		for z in 6:
			brick(n, Vector3(2.95, 0.06, 2.9), Vector3((x - 2.5) * 3.0, 0.04, (z - 2.5) * 2.92), w.tone("floor").darkened(0.12 if (x + z) % 2 == 0 else 0.26), false)
	brick(n, Vector3(19.4, 0.04, 2.6), Vector3(0, 0.09, 0), Color("7a2438"), false)
	for z in [-1, 1]:
		brick(n, Vector3(19.4, 0.045, 0.22), Vector3(0, 0.09, 1.15 * z), Color("f0ac2c"), false)
		# cheminée au milieu du mur, une table de chaque côté
		brick_body(n, Vector3(3.0, 3.2, 0.9), Vector3(0, 1.6, 8.4 * z))
		if not w.headless:
			w.looks.piece(n, "cheminee", Vector3(0, 0, 8.0 * z), Vector3(3.5, 3.95, 1.6), PI if z > 0 else 0.0, c.darkened(0.1))
		for k in 3:
			brick(n, Vector3(1.1, 0.18, 0.18), Vector3(0.1 * (k - 1), 0.4 + 0.13 * (k % 2), (8.05 + 0.14 * (k - 1)) * z), Color(BEAM), false, Vector3(0, 0.3 * (k - 1), 0.05))
		ember(n, Vector3(0.7, 0.5, 0.3), Vector3(0, 0.7, 8.05 * z), Vector3(0.2, 0.3, 0.5))
		for x in [-1, 1]:
			if feast:
				continue
			brick_body(n, Vector3(3.4, 1.0, 1.2), Vector3(5.6 * x, 0.5, 7.4 * z))
			if not w.headless:     # table et ses deux bancs, sculptés
				w.looks.piece(n, "table", Vector3(5.6 * x, 0, 7.3 * z), Vector3(3.6, 1.25, 2.7))
			brick(n, Vector3(0.22, 0.3, 0.22), Vector3(5.2 * x, 1.18, 7.3 * z), Color("e08a3c"), false)
			brick(n, Vector3(0.5, 0.1, 0.5), Vector3(6.2 * x, 1.08, 7.5 * z), Color("c8ccd2"), false)
			brick(n, Vector3(1.3, 2.4, 0.08), Vector3(2.8 * x, 2.6, 8.74 * z), Color("7a2438"), false)
			brick(n, Vector3(0.5, 0.5, 0.1), Vector3(2.8 * x, 2.8, 8.7 * z), Color("f0ac2c"), false, Vector3(0, 0, PI / 4))
	if feast:
		furnish(n, "banquet")
	for x in [-3, 3]:         # poutres du plafond
		brick(n, Vector3(0.5, 0.35, 17.6), Vector3(2.4 * x, 3.85, 0), Color(BEAM), false)
	if w.headless:
		return
	for z in [-1, 1]:
		var fire := OmniLight3D.new()
		fire.light_color = Color("ff8a45")
		fire.light_energy = 3.0
		fire.omni_range = 8.0
		fire.position = Vector3(0, 1.2, 6.9 * z)
		n.add_child(fire)


## Maison à étage, 14 x 10 : deux portes en bas, un escalier à l'intérieur, une chambre à fenêtres et un balcon.
func _manoir(n: Node3D, _s: Vector3, o: Dictionary) -> void:
	var stone: Color = w.tone("wall").darkened(0.08)
	var wall := Color(w.TONES[w.map.tone].get("house", "c9b08e"))
	var beam := Color(BEAM)
	var h := 4.0
	for z in [-1, 1]:
		for x in [-1, 1]:
			brick(n, Vector3(5.4, h, 0.5), Vector3(4.3 * x, h / 2, 4.75 * z), stone)
			window(n, Vector3(4.3 * x, 0.75, 5.24 * z), Vector3(2.1, 2.75, 0.7), 0.0 if z > 0 else PI)
		brick(n, Vector3(3.2, 0.7, 0.5), Vector3(0, h - 0.35, 4.75 * z), stone)
	for x in [-1, 1]:
		brick(n, Vector3(0.5, h, 9.0), Vector3(6.75 * x, h / 2, 0), stone)
	brick(n, Vector3(13, 0.06, 9), Vector3(0, 0.05, 0), Color(PLANK).darkened(0.25), false)
	furnish(n, o.get("interieur", "maison"))
	# plancher, avec la trémie de l'escalier le long du mur de gauche
	var plank := Color(PLANK)
	lamp(n, Vector3(1.0, 3.0, 0))
	lamp(n, Vector3(1.0, h + 2.4, 0))
	brick(n, Vector3(11.3, 0.4, 10), Vector3(1.35, h - 0.2, 0), plank)
	brick(n, Vector3(2.7, 0.4, 1.9), Vector3(-5.65, h - 0.2, -4.05), plank)
	stairs(n, Vector3(-5.4, 0, 2.7), Vector3(-5.4, h, -3.1), 2.1, Color(WOOD))     # 1,8 m libres devant la première marche
	brick(n, Vector3(0.16, 0.95, 6.6), Vector3(-4.2, h + 0.47, 1.2), beam)
	# étage : appui, fenêtres ouvertes, linteau
	for x in [-1, 1]:
		brick(n, Vector3(0.35, 1.0, 10), Vector3(6.8 * x, h + 0.5, 0), wall)
		brick(n, Vector3(0.35, 0.8, 10), Vector3(6.8 * x, h + 3.0, 0), wall)
		for z in [-4.85, -1.6, 1.6, 4.85]:
			brick(n, Vector3(0.45, 3.4, 0.4), Vector3(6.8 * x, h + 1.7, z), beam)
	for z in [-1, 1]:
		brick(n, Vector3(14, 0.8, 0.35), Vector3(0, h + 3.0, 4.8 * z), wall)
		for x in [-3.6, -1.3, 1.3, 3.6]:
			brick(n, Vector3(0.4, 3.4, 0.45), Vector3(x, h + 1.7, 4.8 * z), beam)
		for x in [-1, 1]:
			brick(n, Vector3(5.4, 1.0, 0.35), Vector3(4.1 * x, h + 0.5, 4.8 * z), wall)
	brick(n, Vector3(2.4, 1.0, 0.35), Vector3(0, h + 0.5, -4.8), wall)
	brick(n, Vector3(6, 0.3, 2.2), Vector3(0, h - 0.15, 6.0), plank)     # balcon
	brick(n, Vector3(6, 0.9, 0.15), Vector3(0, h + 0.45, 7.0), beam)
	for x in [-1, 1]:
		brick(n, Vector3(0.15, 0.9, 2.0), Vector3(2.95 * x, h + 0.45, 6.0), beam)
		brick(n, Vector3(0.3, h - 0.3, 0.3), Vector3(2.8 * x, (h - 0.3) / 2, 6.9), beam)
	brick(n, Vector3(15, 0.25, 11.2), Vector3(0, h + 3.5, 0), beam)
	if w.headless:
		return
	var roof := PrismMesh.new()
	roof.size = Vector3(12.0, 3.6, 15.4)
	var r: MeshInstance3D = w._mesh(n, roof, Vector3(0, h + 5.4, 0), Color(o.get("toit", w.TONES[w.map.tone].roof)), false)
	r.rotation.y = PI / 2
	brick(n, Vector3(1.3, 3.4, 1.3), Vector3(4.4, h + 5.6, -2.0), stone, false)


## Rempart où l'on marche. Créneaux vers l'extérieur (z négatif). « escalier » : 1 ou -1 selon le sens de la montée, 0 sans.
func _courtine(n: Node3D, s: Vector3, o: Dictionary) -> void:
	var c: Color = w.tone("wall")
	var h := 4.5
	brick(n, Vector3(s.x, h, 3.2), Vector3(0, h / 2, 0), c)
	brick(n, Vector3(s.x, 0.35, 3.5), Vector3(0, h - 0.5, 0), w.tone("cap"), false)
	battlement(n, -s.x / 2, s.x / 2, h, -1.35, c)
	var way: int = o.get("escalier", 0)
	if way != 0:
		stairs(n, Vector3(-6.2 * way, 0, 2.8), Vector3(2.2 * way, h, 2.8), 2.4, c.lightened(0.08))
		brick(n, Vector3(2.8, h, 2.4), Vector3(3.6 * way, h / 2, 2.8), c)


## Porte fortifiée, longue de 13,4 m, passage de 7 m le long de z ; le chemin de ronde continue au-dessus.
func _porterie(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	var c: Color = w.tone("wall")
	var h := 4.5
	for x in [-1, 1]:
		brick(n, Vector3(3.2, h, 3.2), Vector3(5.1 * x, h / 2, 0), c)
		brick(n, Vector3(2.6, 8.4, 2.4), Vector3(5.0 * x, 4.2, -2.7), c.darkened(0.06))
		turret(n, Vector3(5.0 * x, 6.4, -2.7), 2.75, 5.8, PI)
		brick_body(n, Vector3(1.1, 4.4, 1.2), Vector3(3.05 * x, 2.2, -1.9))     # jambages de la porte : il reste 5 m de passage
	brick(n, Vector3(7.2, 0.7, 3.2), Vector3(0, h - 0.35, 0), c)
	battlement(n, -3.6, 3.6, h, -1.35, c)
	if not w.headless:        # porte sculptée, sa herse relevée
		w.looks.piece(n, "porte", Vector3(0, 0, -1.95), Vector3(9.4, 5.9, 1.5), PI)


## Tour de guet en bois, plateforme à 4,5 m.
func _guet(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	var c := Color(WOOD)
	var h := 4.5
	for x in [-1, 1]:
		for z in [-1, 1]:
			brick(n, Vector3(0.8, h, 0.8), Vector3(4.4 * x, h / 2, 4.4 * z), c)
			brick(n, Vector3(0.35, 3.6, 0.35), Vector3(4.6 * x, h + 1.8, 4.6 * z), c)
	brick(n, Vector3(10, 0.4, 10), Vector3(0, h - 0.2, 0), Color(PLANK))
	stairs(n, Vector3(-6.5, 0, 6.2), Vector3(1.6, h, 6.2), 2.4, c.lightened(0.1))
	brick(n, Vector3(3.2, 0.4, 2.4), Vector3(3.2, h - 0.2, 6.2), Color(PLANK))
	brick(n, Vector3(0.4, h - 0.4, 0.4), Vector3(4.5, (h - 0.4) / 2, 7.1), c)
	for r in [[0, -4.85, 10.0, 0], [-4.85, 0, 10.0, 1], [4.85, 0, 10.0, 1], [-1.75, 4.85, 6.5, 0], [3.2, 7.3, 3.2, 0], [4.75, 6.2, 2.3, 1]]:
		brick(n, Vector3(r[2] if r[3] == 0 else 0.2, 0.95, 0.2 if r[3] == 0 else r[2]), Vector3(r[0], h + 0.47, r[1]), Color(BEAM))
	for z in [-1, 1]:
		brick(n, Vector3(9.4, 0.25, 0.25), Vector3(0, 2.3, 4.4 * z), Color(BEAM), false, Vector3(0, 0, 0.42 * z))
	spire(n, 8.0, 3.4, Vector3(0, h + 5.2, 0), w.tone("roof"), 4)


## Haute estrade de pierre, un grand escalier sur chaque côté. taille : [longueur, hauteur, largeur].
func _terrasse(n: Node3D, s: Vector3, o: Dictionary) -> void:
	var c: Color = w.tone("wall")
	brick(n, s, Vector3(0, s.y / 2, 0), c)
	brick(n, Vector3(s.x + 0.4, 0.3, s.z + 0.4), Vector3(0, s.y - 0.3, 0), w.tone("cap"), false)
	for k in 4:
		var t := _turned(n, k * 90)
		var far := (s.x if k % 2 == 0 else s.z) / 2
		stairs(t, Vector3(far + s.y * 1.8, 0, 0), Vector3(far, s.y, 0), 5.0, c.lightened(0.08))
	for x in [-1, 1]:
		for z in [-1, 1]:
			var p := Vector3((s.x / 2 - 0.9) * x, s.y, (s.z / 2 - 0.9) * z)
			_pillar(n, p, 1.2, 4.2, c.darkened(0.08))
			brick(n, Vector3(0.7, 0.7, 0.7), p + Vector3.UP * 4.6, Color("ffd58a"), false, Vector3(0.6, 0.4, 0.6))
	if o.get("decor", "") != "mausolee":
		return
	for k in 4:               # quatre tombeaux en rond, face au centre : on s'abrite derrière, les quatre escaliers restent libres
		var t := _turned(n, 45 + k * 90)
		t.position.y = s.y
		brick_body(t, Vector3(2.7, 1.6, 1.3), Vector3(0, 0.8, 5.6))
		if not w.headless:
			w.looks.piece(t, "tombeau", Vector3(0, 0, 5.6), Vector3(3.2, 2.05, 1.8), PI, c.lightened(0.12))
		for x in [-1, 1]:     # flammes bleues des morts
			brick(t, Vector3(0.3, 0.5, 0.3), Vector3(1.9 * x, 0.25, 5.6), w.tone("cap"), false)
			if not w.headless:
				w.box(t, Vector3(0.2, 0.34, 0.2), Vector3(1.9 * x, 0.68, 5.6), Color("7ad0ff"), true).rotation = Vector3(0.3, 0.6, 0.2)
		if not w.headless:
			var l := OmniLight3D.new()
			l.light_color = Color("7ac0ff")
			l.light_energy = 1.6
			l.omni_range = 5.0
			l.position = Vector3(0, 1.2, 4.2)
			t.add_child(l)


func _moulin(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	var sh := CylinderShape3D.new()
	sh.radius = 3.1
	sh.height = 9.0
	var cs := CollisionShape3D.new()
	cs.shape = sh
	var b := StaticBody3D.new()
	b.add_child(cs)
	b.position.y = 4.5
	n.add_child(b)
	if w.headless:
		return
	w.looks.piece(n, "moulin", Vector3.ZERO, Vector3(7.4, 12.4, 7.2), 0.0, Color("d8ccb4"))
	var hub := Node3D.new()
	hub.set_meta("bouge", true)
	hub.position = Vector3(0, 7.9, 4.0)
	n.add_child(hub)
	w.looks.piece(hub, "ailes", Vector3(0, -5.4, 0), Vector3(10.8, 10.8, 2.6))     # l'axe au milieu du modèle
	hub.create_tween().set_loops().tween_property(hub, "rotation:z", TAU, 14.0).as_relative()


func _tente(n: Node3D, _s: Vector3, o: Dictionary) -> void:
	var c: Color = w.D.TEAM_COLOR[int(o.get("camp", 0))].lerp(Color("cdb894"), 0.25)
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(3.6, 2.4, 5.0)
	cs.shape = sh
	b.add_child(cs)
	b.position.y = 1.2
	n.add_child(b)
	if w.headless:
		return
	w.looks.piece(n, "tente", Vector3.ZERO, Vector3(5.6, 4.5, 5.9), 0.0, c)


func _palissade(n: Node3D, s: Vector3, _o: Dictionary) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(s.x, 2.6, 0.6)
	cs.shape = sh
	b.add_child(cs)
	b.position.y = 1.3
	n.add_child(b)
	if w.headless:
		return
	var k := int(s.x / 0.62)
	for i in k:
		var h := 2.5 + 0.35 * sin(i * 2.4)
		var p := Vector3((i + 0.5) * s.x / k - s.x / 2, 0, 0)
		var c := Color("7a563c").darkened(0.12 * (i % 2))
		brick(n, Vector3(0.5, h, 0.5), p + Vector3.UP * h / 2, c, false)
		spire(n, 0.36, 0.6, p + Vector3.UP * (h + 0.3), c, 4)
	brick(n, Vector3(s.x, 0.2, 0.15), Vector3(0, 1.7, 0.32), Color(BEAM), false)


## Champ de blé : décor, on le traverse.
func _champ(n: Node3D, s: Vector3, _o: Dictionary) -> void:
	if w.headless:
		return
	brick(n, Vector3(s.x, 0.04, s.z), Vector3(0, 0.03, 0), Color("8a6c3a"), false)
	var k := int(s.z / 1.3)
	for i in k:
		var tall := 0.75 + 0.12 * sin(i * 1.7)
		brick(n, Vector3(s.x - 0.6, tall, 0.5), Vector3(0.2 * sin(i * 2.1), tall / 2, (i + 0.5) * s.z / k - s.z / 2), Color("d9ae4a").darkened(0.1 * (i % 3)), false)


func _tombes(n: Node3D, _s: Vector3, o: Dictionary) -> void:
	for i in int(o.get("nombre", 6)):
		var p := Vector3((i % 3) * 2.8 - 2.8, 0, floorf(i / 3.0) * 3.2 - 1.6)
		var tall := 1.2 + 0.25 * (i * 7 % 3)
		brick(n, Vector3(1.0, tall, 0.3), p + Vector3.UP * tall / 2, w.tone("wall").darkened(0.08 * (i % 3)), true, Vector3(0, 0.1 * (i % 3) - 0.1, 0.05 * (i % 2)))
		brick(n, Vector3(1.2, 0.12, 2.0), p + Vector3(0, 0.06, 1.1), w.tone("rock0"), false)


## Entrée de mine étayée, adossée à un talus, avec ses rails.
func _mine(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	var c := Color(WOOD)
	brick_body(n, Vector3(9, 5.5, 3.5), Vector3(0, 2.75, -2.4))
	if not w.headless:
		w.looks.piece(n, "mine", Vector3(0, 0, -2.7), Vector3(10.6, 6.2, 5.6), 0.0, w.tone("rock0"))
	for x in [-1, 1]:
		brick(n, Vector3(0.12, 0.1, 9), Vector3(0.6 * x, 0.1, 3.8), Color("5c6068"), false)
	for k in 8:
		brick(n, Vector3(1.9, 0.08, 0.3), Vector3(0, 0.05, 0.2 + k * 1.15), Color(BEAM), false)
	brick(n, Vector3(1.5, 1.2, 2.2), Vector3(0, 0.9, 5.6), Color("6c6f78"))
	brick(n, Vector3(1.2, 0.4, 1.9), Vector3(0, 1.6, 5.6), Color("c98a3c"), false)


func _statue(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	var c: Color = w.tone("wall").lightened(0.1)
	brick_body(n, Vector3(2.2, 4.0, 2.2), Vector3(0, 2.0, 0))
	if not w.headless:
		w.looks.piece(n, "statue", Vector3.ZERO, Vector3(2.5, 6.4, 2.5), 0.0, c)


## Arche en ruine, passage de 5 m.
func _arche(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	var c: Color = w.tone("wall")
	for x in [-1, 1]:
		brick_body(n, Vector3(1.8, 6, 1.6), Vector3(3.3 * x, 3, 0))
	if not w.headless:
		w.looks.piece(n, "porte", Vector3.ZERO, Vector3(8.8, 7.4, 2.1))
	brick(n, Vector3(1.8, 1.1, 1.2), Vector3(4.8, 0.55, 2.0), c, true, Vector3(0.1, 0.5, 0.1))


func _chariot(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	brick_body(n, Vector3(3.8, 2.4, 2.0), Vector3(0, 1.2, 0))
	if not w.headless:        # le timon dépasse vers x positif
		w.looks.piece(n, "chariot", Vector3(0.85, 0, 0), Vector3(5.7, 3.1, 2.9))


## Galerie carrée à arcades, ouverte au milieu de chaque côté.
func _cloitre(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	var c: Color = w.tone("wall")
	for k in 4:
		var t := _turned(n, k * 90)
		for x in [-1, 1]:
			brick(t, Vector3(8.0, 1.1, 0.7), Vector3(8.0 * x, 0.55, 12.0), c)
			for i in 4:
				brick(t, Vector3(0.6, 3.2, 0.6), Vector3((4.3 + i * 2.5) * x, 2.5, 12.0), c.lightened(0.1))
			brick(t, Vector3(8.4, 0.6, 3.4), Vector3(8.0 * x, 4.3, 12.6), w.tone("roof"), false, Vector3(0.22, 0, 0))
		var g := _turned(n, 45 + k * 90)      # un buis dans chaque angle, taillé assez haut pour s'y cacher, et un banc
		brick(g, Vector3(4.2, 0.5, 1.5), Vector3(0, 0.25, 8.2), c)
		brick(g, Vector3(3.8, 1.4, 1.1), Vector3(0, 1.1, 8.2), w.tone("tree0"))
		for x in [-1.5, -0.5, 0.5, 1.5]:
			brick(g, Vector3(0.24, 0.2, 0.2), Vector3(x, 1.86, 8.0 + 0.2 * sin(x * 4.0)), [Color("e8e0f0"), Color("b58ad0")][int(x + 1.5) % 2], false, Vector3(0.4, x, 0.3))
		if not w.headless:
			w.cone(g, 0.12, 0.18, 2.2, Vector3(0, 2.6, 8.2), Color(BEAM))
			w.ball(g, 1.1, Vector3(0, 4.1, 8.2), w.tone("tree1"))
		brick(t, Vector3(2.4, 0.5, 0.6), Vector3(7.0, 0.25, 11.1), c.lightened(0.15))


## Aiguille d'obsidienne, « haut » en mètres.
func _aiguille(n: Node3D, _s: Vector3, o: Dictionary) -> void:
	var h: float = o.get("haut", 7.0)
	var c := Color("2b2530")
	brick_body(n, Vector3(2.6, h, 2.6), Vector3(0, h / 2, 0))
	if not w.headless:
		w.looks.piece(n, "aiguille", Vector3.ZERO, Vector3(4.6, h + 2.2, 4.4), absf(o.pos[0] * 1.7 + o.pos[1]))


func _menhir(n: Node3D, _s: Vector3, o: Dictionary) -> void:
	var h: float = o.get("haut", 4.0)
	brick(n, Vector3(1.5, h, 1.0), Vector3(0, h / 2, 0), w.tone("rock1"), true, Vector3(0.05, 0, 0.07))
	brick(n, Vector3(0.5, 0.5, 0.06), Vector3(0, h * 0.65, 0.54), Color("a9dfe6"), false, Vector3(0, 0, 0.8))


# ============================== Solambre ======================================
const GOLD := "e0a83c"


## Pyramide à trois gradins, 34 x 34, sommet à 6 m. Deux grands escaliers dans l'axe x, deux petits en biais sur l'axe z,
## et une galerie qui la traverse de part en part le long de z, avec une chambre au milieu.
func _pyramide(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	var c: Color = w.tone("wall")
	var cap: Color = w.tone("cap")
	var blue: Color = w.tone("roof")
	for k in [0, 180]:
		var t := _turned(n, k)
		brick(t, Vector3(10.5, 2, 34), Vector3(11.75, 1, 0), c)
		brick(t, Vector3(6.3, 2, 25.6), Vector3(9.65, 3, 0), c.lightened(0.04))
		for z in [-1, 1]:
			brick(t, Vector3(3.9, 2, 12), Vector3(4.55, 1, 11 * z), c)
			brick(t, Vector3(3.9, 2, 7.8), Vector3(4.55, 3, 8.9 * z), c.lightened(0.04))
			brick(t, Vector3(0.5, 4.6, 0.9), Vector3(2.9, 2.0, 13.1 * z), cap, false)
		brick(t, Vector3(5.2, 0.5, 7.8), Vector3(0, 3.75, 8.9), c)
		brick(t, Vector3(6.6, 0.8, 1.0), Vector3(0, 4.4, 13.0), cap, false)
		brick(t, Vector3(1.4, 1.0, 0.2), Vector3(0, 4.4, 13.55), Color(GOLD), false, Vector3(0, 0, PI / 4))
		stairs(t, Vector3(21.2, 0, 0), Vector3(8.6, 6, 0), 5.0, c.lightened(0.1))
		stairs(t, Vector3(5.6, 0, 21.2), Vector3(5.6, 6, 8.6), 3.6, c.lightened(0.1))
		for z in [-1, 1]:         # rampes basses du grand escalier
			for q in [[19.1, 1.0], [14.9, 3.0], [10.7, 5.0]]:
				brick(t, Vector3(1.0, 1.4, 1.0), Vector3(q[0], q[1] + 0.5, 3.1 * z), cap, false)
				brick(t, Vector3(0.5, 0.4, 0.5), Vector3(q[0], q[1] + 1.4, 3.1 * z), Color(GOLD), false)
		for q in [[17.05, 1.4, 34.0], [12.85, 3.4, 25.6]]:     # frise bleue de chaque gradin
			brick(t, Vector3(0.12, 0.4, q[2]), Vector3(q[0], q[1], 0), blue, false)
		# chambre : sarcophage d'or contre le mur, deux piliers
		brick(t, Vector3(1.2, 1.1, 3.0), Vector3(5.6, 0.55, 0), cap)
		brick(t, Vector3(1.0, 0.3, 2.7), Vector3(5.6, 1.25, 0), Color(GOLD), false)
		brick(t, Vector3(0.5, 0.35, 0.5), Vector3(5.6, 1.5, 1.0), Color(GOLD), false)
		brick(t, Vector3(1.0, 3.5, 1.0), Vector3(3.4, 1.75, 3.4), cap)
		brick(t, Vector3(0.1, 1.8, 2.0), Vector3(6.46, 2.4, 0), blue, false)
		# sommet : un pylône à chaque coin, un muret devant l'escalier
		for z in [-1, 1]:
			brick(t, Vector3(1.6, 3.6, 1.6), Vector3(7.4, 7.8, 7.4 * z), c.darkened(0.06))
			brick(t, Vector3(1.9, 0.3, 1.9), Vector3(7.4, 9.7, 7.4 * z), cap, false)
			spire(t, 1.0, 1.3, Vector3(7.4, 10.4, 7.4 * z), Color(GOLD), 4)
		brick(t, Vector3(0.8, 1.6, 3.4), Vector3(4.2, 6.8, 2.2), c)
		brick(t, Vector3(1.0, 0.2, 3.6), Vector3(4.2, 7.65, 2.2), cap, false)
	brick(n, Vector3(17.2, 2, 17.2), Vector3(0, 5, 0), c.lightened(0.08))
	brick(n, Vector3(13, 0.5, 10.2), Vector3(0, 3.75, 0), c)
	brick(n, Vector3(5.2, 0.05, 34), Vector3(0, 0.04, 0), w.tone("floor"), false)
	brick(n, Vector3(12.8, 0.05, 10), Vector3(0, 0.05, 0), w.tone("floor"), false)
	brick(n, Vector3(2.2, 1.0, 2.2), Vector3(0, 6.5, 0), cap)
	ember(n, Vector3(1.2, 0.5, 1.2), Vector3(0, 7.2, 0), Vector3(0.1, 0.6, 0.1))
	for z in [-9, 0, 9]:
		lamp(n, Vector3(0, 2.6, z), 11.0)


## Maison de terrasse : murs pleins, toit plat où l'on se bat, à 4,5 m. « escalier » : 1 ou -1, côté z positif.
## Parapets aux coins seulement : on entre et on sort du toit par le milieu des côtés (voir « passerelle »).
func _riad(n: Node3D, s: Vector3, o: Dictionary) -> void:
	var c := Color(w.TONES[w.map.tone].get("house", "ead2a6"))
	var beam := Color(BEAM)
	var h := 4.5
	var way: int = o.get("escalier", 0)
	var gay: Color = [Color("b4483a"), Color("2f7f88"), Color("d08a34"), Color("7a4a78")][absi(int(o.pos[0] * 3.0 + o.pos[1])) % 4]
	brick(n, Vector3(s.x, h, s.z), Vector3(0, h / 2, 0), c)
	brick(n, Vector3(s.x + 0.15, 0.7, s.z + 0.15), Vector3(0, 0.35, 0), c.darkened(0.25), false)
	for x in [-1, 1]:
		for z in [-1, 1]:
			if not (way != 0 and z == 1 and x == way):     # l'escalier arrive à ce coin
				brick(n, Vector3(2.4, 1.0, 0.4), Vector3((s.x / 2 - 1.2) * x, h + 0.5, (s.z / 2 - 0.2) * z), c)
			brick(n, Vector3(0.4, 1.0, 2.0), Vector3((s.x / 2 - 0.2) * x, h + 0.5, (s.z / 2 - 1.4) * z), c)
			brick(n, Vector3(0.6, 0.5, 0.6), Vector3((s.x / 2 - 0.3) * x, h + 1.2, (s.z / 2 - 0.3) * z), c.lightened(0.1), false)
	for z in [-1, 1]:             # porte bleue, fenêtres à claire-voie, poutres qui dépassent
		if z == 1 and way != 0:
			continue
		brick(n, Vector3(1.6, 2.5, 0.12), Vector3(0, 1.25, s.z / 2 * z), Color("2f6f86"), false)
		brick(n, Vector3(2.1, 0.3, 0.3), Vector3(0, 2.7, s.z / 2 * z), beam, false)
		for x in [-1, 1]:
			brick(n, Vector3(0.9, 1.2, 0.12), Vector3(s.x * 0.31 * x, 2.6, s.z / 2 * z), Color("5a3a30"), false)
			brick(n, Vector3(0.6, 0.9, 0.14), Vector3(s.x * 0.31 * x, 2.6, s.z / 2 * z), Color("ffc870"), false)
		for k in int(s.x / 1.6):
			brick(n, Vector3(0.22, 0.22, 0.7), Vector3((k + 0.5) * 1.6 - int(s.x / 1.6) * 0.8, h - 0.55, (s.z / 2 + 0.2) * z), beam, false)
		brick(n, Vector3(s.x * 0.5, 0.08, 1.8), Vector3(0, 3.25, (s.z / 2 + 0.85) * z), gay, false, Vector3(0.28 * z, 0, 0))     # auvent de toile
	if o.get("dome", false):      # coupole : un abri au milieu du toit
		brick(n, Vector3(3.4, 1.6, 3.4), Vector3(0, h + 0.8, 0), c.lightened(0.06))
		if not w.headless:
			w.ball(n, 1.75, Vector3(0, h + 1.6, 0), w.tone("roof"))
			spire(n, 0.16, 1.0, Vector3(0, h + 3.7, 0), Color(GOLD), 6)
	elif not o.get("nu", false):   # linge, tapis et jarres
		brick(n, Vector3(2.6, 0.05, 1.7), Vector3(-s.x * 0.16, h + 0.04, -s.z * 0.1), gay, false)
		brick(n, Vector3(1.6, 1.5, 0.9), Vector3(s.x * 0.2, h + 0.75, -s.z * 0.2), Color("a37a4c"))
		for k in 3:
			_jar(n, Vector3(-s.x * 0.28 + k * 0.7, h, s.z * 0.24), 0.8 + 0.15 * (k % 2))
	if way != 0:
		stairs(n, Vector3(-4.6 * way, 0, s.z / 2 + 1.1), Vector3(2.6 * way, h, s.z / 2 + 1.1), 2.2, c)
		brick(n, Vector3(2.2, h, 2.2), Vector3(3.7 * way, h / 2, s.z / 2 + 1.1), c)


func _jar(n: Node3D, p: Vector3, tall: float) -> void:
	if w.headless:
		return
	w.cone(n, 0.3 * tall, 0.18 * tall, 0.55 * tall, p + Vector3.UP * 0.275 * tall, Color("b8653c"))
	w.cone(n, 0.14 * tall, 0.3 * tall, 0.3 * tall, p + Vector3.UP * 0.7 * tall, Color("a85632"))
	w.cone(n, 0.2 * tall, 0.16 * tall, 0.12 * tall, p + Vector3.UP * 0.9 * tall, Color("c87848"))


## Planches d'un toit à l'autre, à 4,5 m. taille : [longueur, 0, largeur].
func _passerelle(n: Node3D, s: Vector3, _o: Dictionary) -> void:
	brick(n, Vector3(s.x, 0.25, s.z), Vector3(0, 4.375, 0), Color(PLANK))
	for z in [-1, 1]:
		brick(n, Vector3(s.x, 0.2, 0.2), Vector3(0, 4.2, s.z * 0.4 * z), Color(BEAM), false)
		for x in [-1, 1]:
			brick(n, Vector3(0.18, 1.1, 0.18), Vector3((s.x / 2 - 0.3) * x, 5.0, s.z / 2 * z), Color(BEAM), false)
		brick(n, Vector3(s.x - 0.6, 0.07, 0.07), Vector3(0, 5.4, s.z / 2 * z), Color("d8c8a0"), false)
	for k in int(s.x / 1.5):      # fanions
		brick(n, Vector3(0.5, 0.6, 0.04), Vector3((k + 0.5) * 1.5 - int(s.x / 1.5) * 0.75, 5.1, s.z / 2), [Color("b4483a"), Color("2f7f88"), Color(GOLD)][k % 3], false)


## Grande auberge carrée, 32 x 32 : une cour, quatre porches, et une galerie à l'étage qui en fait le tour.
func _caravanserail(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	var c: Color = w.tone("wall")
	var cap: Color = w.tone("cap")
	var blue: Color = w.tone("roof")
	var h := 4.5
	for k in 4:
		var t := _turned(n, k * 90)
		brick(t, Vector3(8.1, h, 4.4), Vector3(-7.55, h / 2, 13.8), c)
		brick(t, Vector3(12.5, h, 4.4), Vector3(9.75, h / 2, 13.8), c)
		brick(t, Vector3(7.0, 0.7, 4.4), Vector3(0, h - 0.35, 13.8), c)
		for x in [-1, 1]:         # grand porche encadré de bleu
			brick(t, Vector3(1.1, 6.2, 0.8), Vector3(4.0 * x, 3.1, 16.2), c.lightened(0.08), false)
			brick(t, Vector3(0.5, 4.4, 0.2), Vector3(4.0 * x, 2.6, 16.65), blue, false)
			brick(t, Vector3(1.0, 1.0, 0.6), Vector3(3.1 * x, h - 0.9, 13.8), cap, false, Vector3(0, 0, PI / 4))
			battlement(t, 1.7 if x > 0 else -15.6, 15.6 if x > 0 else -1.7, h, 15.7, c)
			brick(t, Vector3(1.3, 2.0, 0.1), Vector3(8.0 * x, 2.4, 16.04), Color("5a3a30"), false)
			brick(t, Vector3(0.9, 1.6, 0.14), Vector3(8.0 * x, 2.4, 16.04), Color("ffc870"), false)
		brick(t, Vector3(3.0, 2.2, 3.0), Vector3(14.6, h + 1.1, 14.6), c.lightened(0.05))      # tourelles d'angle à coupole
		if not w.headless:
			w.ball(t, 1.6, Vector3(14.6, h + 2.2, 14.6), blue)
			spire(t, 0.14, 1.0, Vector3(14.6, h + 4.2, 14.6), Color(GOLD), 6)
		for i in 4:               # arcades peintes autour de la cour
			var x: float = [-9.6, -5.6, 5.6, 9.6][i]
			if k % 2 == 0 and x > 0:
				continue
			brick(t, Vector3(2.6, 3.0, 0.1), Vector3(x, 1.5, 11.58), c.darkened(0.45), false)
			brick(t, Vector3(3.0, 0.35, 0.25), Vector3(x, 3.15, 11.5), blue, false)
		if k % 2 == 0:            # escalier de la cour ; il arrive sur la galerie d'à côté
			stairs(t, Vector3(4.6, 0, 10.4), Vector3(11.6, h, 10.4), 2.2, c.lightened(0.1))
			brick(t, Vector3(23.2, 0.9, 0.25), Vector3(0, h + 0.45, 11.75), cap)
		else:
			brick(t, Vector3(20.4, 0.9, 0.25), Vector3(1.4, h + 0.45, 11.75), cap)
		lamp(t, Vector3(0, 2.9, 13.8), 8.0)
		_jar(t, Vector3(-10.6, 0, 10.8), 1.5)
		_jar(t, Vector3(-10.9, 0, 9.7), 1.2)
	for k in 4:                   # fontaine et bassins d'angle
		var t := _turned(n, 45 + k * 90)
		brick(t, Vector3(3.2, 1.5, 0.9), Vector3(0, 0.75, 7.6), cap)
		brick(t, Vector3(2.8, 0.5, 0.6), Vector3(0, 1.7, 7.6), w.tone("tree0"), false)
	if w.headless:
		brick(n, Vector3(2.4, 1.2, 2.4), Vector3(0, 0.6, 0), cap)
		return
	brick(n, Vector3(2.4, 1.2, 2.4), Vector3(0, 0.6, 0), cap)
	w.cone(n, 1.3, 0.5, 0.5, Vector3(0, 1.5, 0), blue)
	w.ball(n, 0.35, Vector3(0, 2.0, 0), Color(GOLD))


## Galion échoué, long de 36 m : on traverse sa coque éventrée, et on monte sur le pont (4,5 m) par deux passerelles de planches.
func _galion(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	var c := Color("7a4e34")
	var dark := Color("55362a")
	var h := 4.5
	for x in [-1, 1]:
		brick(n, Vector3(10.5, h - 0.4, 9.0), Vector3(8.75 * x, (h - 0.4) / 2, 0), c)
		for z in [-1, 1]:
			for y in 3:           # bordé à clins : des lattes qui dépassent, plus larges en haut
				brick(n, Vector3(10.6, 0.5, 0.3), Vector3(8.75 * x, 0.9 + y * 1.35, (4.5 + 0.12 * y) * z), dark if y % 2 == 0 else c.lightened(0.12), false)
	brick(n, Vector3(28, 0.4, 10), Vector3(0, h - 0.2, 0), Color(PLANK))
	for x in [-1, 1]:             # membrures au bord de la brèche
		for z in [-1, 0, 1]:
			brick(n, Vector3(0.35, 4.2, 0.35), Vector3(3.2 * x, 2.0, 4.2 * z), dark, false, Vector3(0.12 * z, 0, 0.06 * x))
	for z in [-1, 1]:             # proue pointue
		brick(n, Vector3(7.0, h + 0.8, 0.8), Vector3(16.6, (h + 0.8) / 2, 2.35 * z), c, true, Vector3(0, 0.62 * z, 0))
	brick(n, Vector3(4.0, 0.4, 5.0), Vector3(15.4, h - 0.2, 0), Color(PLANK))
	brick(n, Vector3(9.0, 0.5, 0.5), Vector3(22.0, h + 2.2, 0), dark, false, Vector3(0, 0, 0.35))
	brick(n, Vector3(5.5, 3.2, 9.6), Vector3(-15.2, h + 0.6, 0), c)                # château arrière, ses fenêtres
	brick(n, Vector3(4.6, h - 1.0, 8.0), Vector3(-15.4, (h - 1.0) / 2, 0), dark)
	brick(n, Vector3(5.9, 0.4, 10.2), Vector3(-15.2, h + 2.3, 0), Color(GOLD).darkened(0.25), false)
	for z in [-3, 0, 3]:
		brick(n, Vector3(0.12, 1.1, 1.4), Vector3(-18.0, h + 0.7, z), Color("ffc870"), false)
	for k in [0, 180]:
		var t := _turned(n, k)
		stairs(t, Vector3(13.6, 0, 6.2), Vector3(6.2, h, 6.2), 2.4, Color(WOOD))
		brick(t, Vector3(2.8, 0.4, 2.4), Vector3(4.8, h - 0.2, 6.2), Color(PLANK))
		brick(t, Vector3(0.4, h - 0.4, 0.4), Vector3(3.8, (h - 0.4) / 2, 7.0), dark)
		for q in [[-12.4, 3.3], [6.4, 12.4]]:       # bastingage, ouvert devant la passerelle
			brick(t, Vector3(q[1] - q[0], 0.95, 0.25), Vector3((q[0] + q[1]) / 2, h + 0.47, 4.85), c)
			brick(t, Vector3(q[1] - q[0], 0.14, 0.45), Vector3((q[0] + q[1]) / 2, h + 1.0, 4.85), Color(GOLD).darkened(0.2), false)
		brick(t, Vector3(1.5, 1.4, 1.5), Vector3(8.4, h + 0.7, -2.4), Color("a37a4c"))        # caisses : des abris sur le pont
		brick(t, Vector3(1.0, 0.9, 1.0), Vector3(8.2, h + 1.85, -2.4), Color("8c6a48"), false, Vector3(0, 0.4, 0))
		brick(t, Vector3(2.6, 1.3, 0.8), Vector3(-5.6, h + 0.65, 1.6), Color("8c6a48"))
	brick(n, Vector3(0.9, 11, 0.9), Vector3(0, h + 5.5, 0), dark)                  # grand mât, vergues et voiles en lambeaux
	brick(n, Vector3(0.35, 0.35, 11), Vector3(0, h + 8.5, 0), dark, false, Vector3(0.1, 0, 0))
	for k in 4:
		brick(n, Vector3(0.08, 4.2 - 0.8 * (k % 3), 2.1), Vector3(0.2, h + 6.3 + 0.4 * (k % 3), -4.0 + 2.6 * k), Color("e8dcc0"), false, Vector3(0.1, 0, 0.12))
	brick(n, Vector3(0.7, 9.0, 0.7), Vector3(11.0, 3.2, -7.6), dark, false, Vector3(1.25, 0.5, 0))     # mât tombé
	brick(n, Vector3(0.5, 0.12, 9.0), Vector3(0, 0.07, 0), Color(PLANK), false)


## Terrasses de calcaire : un grand plateau rond à 4,5 m, deux escaliers dans l'axe x, des vasques en degrés tout autour.
func _vasques(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	var c := Color("f1ebdc")
	_drum(n, 11.0, 4.5, Vector3.ZERO, c)
	for k in [0, 180]:
		var t := _turned(n, k)
		stairs(t, Vector3(18.6, 0, 0), Vector3(10.95, 4.5, 0), 4.4, Color("ded4be"))
		for q in [[40.0, 13.0, 1.2, 3.6], [64.0, 12.4, 2.4, 3.2], [-40.0, 13.0, 1.2, 3.6], [-64.0, 12.4, 2.4, 3.2]]:
			var a := deg_to_rad(q[0])
			var p: Vector3 = Vector3(cos(a), 0, sin(a)) * q[1]
			_drum(t, q[3], q[2], p, c.darkened(0.03))
			_pool(t, q[3] - 0.45, p + Vector3.UP * (q[2] + 0.03))
		for z in [-1, 1]:         # aiguilles de calcaire : les abris du sommet
			brick(t, Vector3(2.4, 1.7, 0.9), Vector3(5.2, 5.35, 4.6 * z), c.darkened(0.08), true, Vector3(0, 0.5 * z, 0))
			spire(t, 0.7, 2.6, Vector3(5.4, 7.2, 4.6 * z), c.darkened(0.05), 7)
	if w.headless:
		return
	for k in 34:                  # bourrelet et coulures au bord du plateau
		var a := TAU * k / 34.0
		if absf(sin(a)) < 0.24:
			continue
		w.ball(n, 0.55, Vector3(cos(a) * 10.9, 4.4, sin(a) * 10.9), c).scale = Vector3(1.1, 0.55, 1.1)
		w.cone(n, 0.3, 0.75, 2.2 + 1.4 * sin(k * 2.3), Vector3(cos(a) * 11.0, 1.5 + 0.7 * sin(k * 2.3), sin(a) * 11.0), c.darkened(0.03 * (k % 3)))


func _drum(n: Node3D, r: float, h: float, p: Vector3, c: Color) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r + 0.25
	m.height = h
	m.radial_segments = 32
	m.rings = 1
	var cs := CollisionShape3D.new()
	cs.shape = m.create_convex_shape()
	var b := StaticBody3D.new()
	b.add_child(cs)
	b.position = p + Vector3.UP * h / 2
	n.add_child(b)
	if not w.headless:
		w._mesh(n, m, p + Vector3.UP * h / 2, c, false)


func _pool(n: Node3D, r: float, p: Vector3) -> void:
	if w.headless:
		return
	var i: MeshInstance3D = w.cone(n, r, r, 0.02, p, Color.WHITE)
	(i.mesh as CylinderMesh).radial_segments = 28
	i.material_override = w.Rendu.matter("eau", {"clear": 1.0, "deep": Color("1c8f9c"), "light": Color("8be0dc")})


## Colosse assis, 9 m.
func _colosse(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	var c: Color = w.tone("wall")
	var d := c.darkened(0.1)
	brick(n, Vector3(5.0, 1.0, 6.4), Vector3(0, 0.5, 0.4), w.tone("cap"))
	brick(n, Vector3(4.4, 6.2, 1.2), Vector3(0, 4.1, -1.9), d)
	brick(n, Vector3(3.4, 1.8, 3.6), Vector3(0, 1.9, 0.0), c)
	brick(n, Vector3(2.8, 3.0, 1.6), Vector3(0, 4.3, -0.8), c, false)
	brick(n, Vector3(3.8, 0.9, 1.7), Vector3(0, 5.5, -0.8), c.lightened(0.05), false)
	for x in [-1, 1]:
		brick(n, Vector3(1.1, 2.0, 1.1), Vector3(0.95 * x, 2.0, 2.2), c)
		brick(n, Vector3(1.2, 0.5, 1.9), Vector3(0.95 * x, 1.2, 2.7), d, false)
		brick(n, Vector3(0.8, 2.4, 0.9), Vector3(1.75 * x, 4.3, -0.6), d, false)
		brick(n, Vector3(0.7, 0.6, 2.2), Vector3(1.3 * x, 3.1, 0.7), d, false)
		brick(n, Vector3(0.5, 2.0, 1.5), Vector3(1.05 * x, 6.9, -0.9), w.tone("roof"), false, Vector3(0, 0, 0.16 * x))
	brick(n, Vector3(1.5, 1.8, 1.5), Vector3(0, 6.9, -0.7), c.lightened(0.08), false)
	brick(n, Vector3(2.0, 0.6, 1.7), Vector3(0, 8.0, -0.8), Color(GOLD), false)
	brick(n, Vector3(0.3, 0.9, 0.3), Vector3(0, 5.8, 0.15), Color(GOLD), false)


## Tête de pierre géante à demi enfouie, avalée par la mousse. Un abri à tous les angles.
func _tete(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	var c: Color = w.tone("wall")
	var d := c.darkened(0.28)
	brick(n, Vector3(4.6, 5.0, 4.2), Vector3(0, 2.5, 0), c)
	brick(n, Vector3(5.4, 1.1, 4.8), Vector3(0, 4.6, 0.1), c.darkened(0.08), false)
	brick(n, Vector3(5.0, 0.8, 4.4), Vector3(0, 5.5, 0), c.darkened(0.15), false)
	brick(n, Vector3(3.8, 0.9, 3.4), Vector3(0, 6.2, -0.1), w.tone("tree1").darkened(0.1), false)
	for x in [-1, 1]:
		brick(n, Vector3(1.2, 0.65, 0.2), Vector3(1.15 * x, 3.4, 2.12), d, false)
		brick(n, Vector3(0.5, 0.35, 0.24), Vector3(1.15 * x, 3.4, 2.14), Color("7ae0c0"), false)
		brick(n, Vector3(0.7, 2.4, 1.2), Vector3(2.55 * x, 2.9, 0.2), c.darkened(0.1), false)
		brick(n, Vector3(0.9, 0.9, 1.3), Vector3(2.6 * x, 1.5, 0.2), Color(GOLD).darkened(0.35), false)
	brick(n, Vector3(0.9, 1.6, 0.7), Vector3(0, 2.6, 2.3), c.lightened(0.06), false)
	brick(n, Vector3(2.4, 0.35, 0.5), Vector3(0, 1.35, 2.15), c.lightened(0.04), false)
	brick(n, Vector3(2.2, 0.3, 0.45), Vector3(0, 0.95, 2.12), d, false)


## Arbre géant de la jungle : contreforts où se cacher, et une voûte de feuillage très haut.
func _fromager(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	var c := Color("625a3a")
	brick_body(n, Vector3(3.4, 18, 3.4), Vector3(0, 9, 0))
	for k in 5:
		var t := _turned(n, k * 72 + 20)
		brick_body(t, Vector3(0.7, 3.2, 3.4), Vector3(0, 1.6, 3.0))
		if w.headless:
			continue
		var fin := PrismMesh.new()      # contrefort : une lame triangulaire
		fin.size = Vector3(4.2, 6.5, 0.7)
		fin.left_to_right = 0.0
		var f: MeshInstance3D = w._mesh(t, fin, Vector3(0, 3.25, 3.1), c.darkened(0.06 * (k % 2)), false)
		f.rotation.y = -PI / 2
	if w.headless:
		return
	w.cone(n, 1.3, 2.1, 20, Vector3(0, 10, 0), c)
	for k in 5:
		var a := k * 1.257
		var arm: MeshInstance3D = w.cone(n, 0.25, 0.7, 8, Vector3(cos(a) * 3.0, 18.5, sin(a) * 3.0), c)
		arm.quaternion = Quaternion(Vector3.UP, Vector3(cos(a), 0.8, sin(a)).normalized())
		for j in 2:               # lianes
			brick(n, Vector3(0.09, 9.0 + 2.0 * j, 0.09), Vector3(cos(a + j) * (3.5 + j * 2), 14.5 - j, sin(a + j) * (3.5 + j * 2)), Color("3f5a2c"), false)
	var o: Vector3 = n.position
	for k in 7:                   # feuillage : les mêmes masses que les arbres, agrandies
		var a := k * 0.9
		var r := 0.0 if k == 6 else 5.6
		w.looks.crown(o + Vector3(cos(a) * r, 19.5 + (3.0 if k == 6 else 0.6 * sin(k * 2.0)), sin(a) * r), 17.0, 0.12 * k)


## Squelette d'un géant des sables : des côtes en arche sous lesquelles on passe, et le crâne. Long de 20 m selon x.
func _squelette(n: Node3D, _s: Vector3, _o: Dictionary) -> void:
	var c := Color("ece2c8")
	for k in 6:
		var x := -7.0 + k * 2.9
		var r := 3.3 - 0.28 * absf(k - 2.0)
		for z in [-1, 1]:
			brick(n, Vector3(0.6, 2.6, 0.6), Vector3(x, 1.3, r * z), c, true, Vector3(-0.1 * z, 0, 0))
			brick(n, Vector3(0.5, 2.0, 0.5), Vector3(x, 3.2, (r - 0.45) * z), c.darkened(0.05), false, Vector3(-0.6 * z, 0, 0))
			brick(n, Vector3(0.42, 1.9, 0.42), Vector3(x, 4.2, (r - 1.8) * z), c, false, Vector3(-1.2 * z, 0, 0))
		brick(n, Vector3(1.5, 0.7, 0.9), Vector3(x, 4.7, 0), c.darkened(0.08), false)
	brick(n, Vector3(3.4, 2.4, 3.0), Vector3(11.4, 1.5, 0), c)
	brick(n, Vector3(2.4, 1.2, 2.0), Vector3(13.9, 0.9, 0), c)
	for z in [-1, 1]:
		brick(n, Vector3(0.9, 0.8, 0.12), Vector3(11.9, 1.9, 1.5 * z), Color("3a2a26"), false)
		brick(n, Vector3(2.2, 0.4, 0.4), Vector3(10.2, 3.2, 1.2 * z), c, false, Vector3(0, 0, 0.6))
		for k in 3:
			brick(n, Vector3(0.2, 0.5, 0.2), Vector3(13.2 + 0.6 * k, 0.25, 0.8 * z), c.lightened(0.2), false)


## Étal de marché : un comptoir où s'abriter sous une toile rayée.
func _etal(n: Node3D, _s: Vector3, o: Dictionary) -> void:
	var gay: Color = [Color("b4483a"), Color("2f7f88"), Color("d08a34")][absi(int(o.pos[0] + o.pos[1] * 2)) % 3]
	brick_body(n, Vector3(3.9, 2.4, 1.7), Vector3(0, 1.2, 0))
	if not w.headless:
		w.looks.piece(n, "etal", Vector3.ZERO, Vector3(4.6, 3.4, 2.7), 0.0, gay)


## Tablier de planches posé sur une rivière, entre deux « eau ». Décor : le sol est déjà plat. taille : [longueur, 0, largeur].
func _pont(n: Node3D, s: Vector3, _o: Dictionary) -> void:
	if w.headless:
		return
	var k := int(s.x / 0.55)
	for i in k:
		brick(n, Vector3(0.48, 0.1, s.z), Vector3((i + 0.5) * s.x / k - s.x / 2, 0.06, 0.06 * sin(i * 2.3)), Color(PLANK).darkened(0.1 * (i % 3)), false)
	for z in [-1, 1]:
		for x in [-1, 1]:
			brick(n, Vector3(0.4, 1.9, 0.4), Vector3(s.x / 2 * x, 0.95, (s.z / 2 + 0.25) * z), Color(WOOD), false)
		brick(n, Vector3(s.x, 0.09, 0.09), Vector3(0, 1.35, (s.z / 2 + 0.25) * z), Color("c8b488"), false)
