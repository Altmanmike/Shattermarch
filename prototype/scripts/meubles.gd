extends RefCounted
## Meubles des manoirs : taverne, bibliothèque, armurerie, maison (« interieur » dans le fichier de la carte).
## Repère local du manoir : portes en z = ±4,75, escalier le long de x = -5,4, étage à 4 m.
## Restent toujours libres : le passage entre les deux portes (|x| < 1,8), le pied et l'arrivée de l'escalier, la sortie du balcon.

const ROOMS := ["maison", "taverne", "bibliotheque", "armurerie"]
const H := 4.0
const WOOD := Color("7a563c")
const DARK := Color("4c352a")
const LIGHT := Color("a98258")
const STEEL := Color("aeb6c4")
const GOLD := Color("c99a3e")
const PAPER := Color("efe3cc")
static var BOX := BoxMesh.new()

const FAR := 32.0             # caché par les murs : inutile de le dessiner de loin

var kit
var root: Node3D
var fresh := false            # premier manoir de ce genre sur la carte : on fabrique sa forme, les suivants la reprennent
var parts := []               # [sommets, normales, couleurs, indices] : les meubles, puis ce qui brille


## Tous les meubles d'un manoir sont fondus en une seule forme : dessinés pièce par pièce, ils coûtaient 20 images par seconde.
func build(n: Node3D, kind: String) -> void:
	root = n
	fresh = not kit.w.headless and not kit.furniture.has(kind)
	for k in 2:
		parts.append([PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()])
	call("_" + kind, n)
	if kit.w.headless:
		return
	if fresh:
		var m := ArrayMesh.new()
		for k in 2:
			if parts[k][0].is_empty():
				continue
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = parts[k][0]
			a[Mesh.ARRAY_NORMAL] = parts[k][1]
			a[Mesh.ARRAY_COLOR] = parts[k][2]
			a[Mesh.ARRAY_INDEX] = parts[k][3]
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			var mat := StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.vertex_color_is_srgb = true
			mat.roughness = 0.9
			if k == 1:
				mat.emission_enabled = true
				mat.emission = Color("ff7a2c")
				mat.emission_energy_multiplier = 0.8
			m.surface_set_material(m.get_surface_count() - 1, mat)
		kit.furniture[kind] = m
	var i := MeshInstance3D.new()
	i.mesh = kit.furniture[kind]
	i.visibility_range_end = FAR
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(i)


func melt(shape: Mesh, n: Node3D, t: Transform3D, c: Color, hot := false) -> void:
	if not fresh:
		return
	while n != root:
		t = n.transform * t
		n = n.get_parent()
	var a := shape.surface_get_arrays(0)
	var g: Array = parts[1 if hot else 0]
	var first: int = g[0].size()
	var turn := t.basis.inverse().transposed()
	for v in a[Mesh.ARRAY_VERTEX]:
		g[0].append(t * v)
		g[2].append(c)
	for v in a[Mesh.ARRAY_NORMAL]:
		g[1].append((turn * v).normalized())
	for k in a[Mesh.ARRAY_INDEX]:
		g[3].append(first + k)


## « bloque » : arrête les personnages.
func put(n: Node3D, s: Vector3, p: Vector3, c: Color, bloque := false, tilt := Vector3.ZERO, hot := false) -> void:
	if bloque:
		kit.brick_body(n, s, p, tilt)
	if fresh:
		melt(BOX, n, Transform3D(Basis.from_euler(tilt) * Basis.from_scale(s), p), c, hot)


func ember(n: Node3D, s: Vector3, p: Vector3, tilt := Vector3.ZERO) -> void:
	put(n, s, p, Color("ff7a2c"), false, tilt, true)


func glow(n: Node3D, p: Vector3, energy := 1.6, wide := 5.0) -> void:
	if kit.w.headless:
		return
	var l := OmniLight3D.new()
	l.light_color = Color("ff9a4a")
	l.light_energy = energy
	l.omni_range = wide
	l.distance_fade_enabled = true
	l.distance_fade_begin = 24.0
	l.distance_fade_length = 8.0
	l.position = p
	n.add_child(l)


func spot(n: Node3D, p: Vector3, deg := 0.0) -> Node3D:
	var t := Node3D.new()
	t.position = p
	t.rotation.y = deg_to_rad(deg)
	n.add_child(t)
	return t


func table(n: Node3D, p: Vector3, long: float, wide: float, deg := 0.0) -> Node3D:
	var t := spot(n, p, deg)
	kit.brick_body(t, Vector3(long, 0.95, wide), Vector3(0, 0.47, 0))
	put(t, Vector3(long, 0.12, wide), Vector3(0, 0.89, 0), LIGHT)
	for x in [-1, 1]:
		for z in [-1, 1]:
			put(t, Vector3(0.13, 0.84, 0.13), Vector3((long / 2 - 0.12) * x, 0.42, (wide / 2 - 0.12) * z), DARK)
	return t


func stool(n: Node3D, p: Vector3) -> void:
	put(n, Vector3(0.5, 0.1, 0.5), p + Vector3(0, 0.5, 0), WOOD)
	put(n, Vector3(0.3, 0.46, 0.3), p + Vector3(0, 0.23, 0), DARK)


func mug(n: Node3D, p: Vector3) -> void:
	put(n, Vector3(0.14, 0.2, 0.14), p + Vector3(0, 0.1, 0), GOLD)


func candle(n: Node3D, p: Vector3) -> void:
	put(n, Vector3(0.22, 0.05, 0.22), p + Vector3(0, 0.02, 0), GOLD)
	put(n, Vector3(0.08, 0.26, 0.08), p + Vector3(0, 0.17, 0), PAPER)
	ember(n, Vector3(0.06, 0.12, 0.06), p + Vector3(0, 0.36, 0))


func rug(n: Node3D, p: Vector3, s: Vector2, c: Color) -> void:
	put(n, Vector3(s.x, 0.03, s.y), p + Vector3(0, 0.1, 0), c)
	put(n, Vector3(s.x - 0.4, 0.03, s.y - 0.4), p + Vector3(0, 0.115, 0), c.lightened(0.18))


func chest(n: Node3D, p: Vector3, deg := 0.0) -> void:
	var t := spot(n, p, deg)
	put(t, Vector3(1.1, 0.5, 0.7), Vector3(0, 0.25, 0), WOOD, true)
	put(t, Vector3(1.14, 0.22, 0.74), Vector3(0, 0.6, 0), DARK)
	put(t, Vector3(0.16, 0.24, 0.06), Vector3(0, 0.48, 0.37), GOLD)


## Tonneau couché (« couche ») ou debout.
func barrel(n: Node3D, p: Vector3, couche := false) -> void:
	kit.brick_body(n, Vector3(0.9, 1.1, 0.9), p + Vector3(0, 0.55, 0))
	if not fresh:
		return
	var t := spot(n, p + Vector3(0, 0.5 if couche else 0.55, 0))
	if couche:
		t.rotation.z = PI / 2
	for q in [[0.46, 1.1, WOOD], [0.49, 0.1, Color("3b3440")]]:
		for y in ([0.0] if q[1] > 1.0 else [-0.33, 0.33]):
			var m := CylinderMesh.new()
			m.top_radius = q[0]
			m.bottom_radius = q[0]
			m.height = q[1]
			m.radial_segments = 14
			m.rings = 0
			melt(m, t, Transform3D(Basis(), Vector3(0, y, 0)), q[2])


## Étagère adossée, face vers +z : livres ou bouteilles.
func shelf(n: Node3D, p: Vector3, long: float, high: float, deg: float, what: String) -> void:
	var t := spot(n, p, deg)
	kit.brick_body(t, Vector3(long, high, 0.5), Vector3(0, high / 2, 0))
	put(t, Vector3(long, high, 0.08), Vector3(0, high / 2, -0.21), DARK)
	for x in [-1, 1]:
		put(t, Vector3(0.1, high, 0.5), Vector3((long / 2 - 0.05) * x, high / 2, 0), WOOD)
	var rows := maxi(1, int(high / 0.62))
	var step := high / rows
	for r in rows + 1:
		put(t, Vector3(long, 0.08, 0.5), Vector3(0, minf(r * step + 0.04, high), 0), WOOD)
	for r in rows:
		if what == "livres":  # quelques blocs de livres de tailles et couleurs variées
			var x := -long / 2 + 0.14
			var k := r * 3
			while x < long / 2 - 0.35:
				var wide: float = [0.22, 0.34, 0.16, 0.28, 0.4][k % 5]
				var tall: float = step * [0.62, 0.74, 0.55, 0.7][k % 4]
				put(t, Vector3(wide, tall, 0.3), Vector3(x + wide / 2, r * step + 0.08 + tall / 2, 0.04), [Color("7a2438"), Color("2f5a5c"), Color("8a6a35"), Color("3b3f66"), Color("5b6a3c"), Color("6b4a3a")][(k * 5 + r) % 6], false,
					Vector3(0, 0, 0.16 if k % 6 == 5 else 0.0))
				x += wide + (0.03 if k % 4 else 0.16)
				k += 1
		else:
			for k in int(long / 0.42):
				put(t, Vector3(0.15, 0.32, 0.15), Vector3(-long / 2 + 0.3 + k * 0.42, r * step + 0.24, 0.05), [Color("3f6b4a"), Color("8a3a2c"), Color("c08a3a"), Color("54708a")][(k + r) % 4])


func bed(n: Node3D, p: Vector3, c: Color, deg := 0.0, wide := 1.5) -> void:   # tête vers +x
	var t := spot(n, p, deg)
	put(t, Vector3(2.5, 0.35, wide), Vector3(0, 0.2, 0), DARK, true)
	put(t, Vector3(2.4, 0.22, wide - 0.1), Vector3(0, 0.48, 0), PAPER)
	put(t, Vector3(1.6, 0.26, wide), Vector3(-0.42, 0.5, 0), c)
	put(t, Vector3(0.5, 0.2, wide * 0.6), Vector3(0.85, 0.66, 0), PAPER.lightened(0.3))
	put(t, Vector3(0.14, 1.2, wide + 0.1), Vector3(1.28, 0.6, 0), WOOD)


func hearth(n: Node3D) -> void:      # cheminée contre le mur de droite
	var stone: Color = kit.w.tone("wall").darkened(0.2)
	for z in [-1, 1]:
		kit.brick_body(n, Vector3(1.0, 1.6, 0.45), Vector3(6.0, 0.8, 0.95 * z))
	kit.brick_body(n, Vector3(1.0, 2.2, 2.35), Vector3(6.0, 2.7, 0))
	kit.brick_body(n, Vector3(0.2, 1.6, 1.5), Vector3(6.4, 0.8, 0))
	if not kit.w.headless:
		kit.w.looks.piece(n, "cheminee", Vector3(5.85, 0.05, 0), Vector3(2.8, 3.55, 1.35), -PI / 2, stone)
	for k in 3:
		put(n, Vector3(0.2, 0.2, 1.1), Vector3(5.95 + 0.14 * (k - 1), 0.2 + 0.14 * (k % 2), 0), DARK, false, Vector3(0, 0.25 * (k - 1), 0))
	ember(n, Vector3(0.34, 0.5, 0.5), Vector3(6.05, 0.5, -0.15), Vector3(0.3, 0.6, 0.4))
	ember(n, Vector3(0.24, 0.36, 0.36), Vector3(5.95, 0.45, 0.3), Vector3(0.5, 0.2, 0.7))
	glow(n, Vector3(5.1, 1.0, 0), 2.4, 6.0)


func _maison(n: Node3D) -> void:
	hearth(n)
	rug(n, Vector3(3.9, 0, 0.2), Vector2(2.2, 2.4), Color("7a2438"))
	var t := table(n, Vector3(4.1, 0, -3.0), 2.6, 1.2)
	for x in [-0.8, 0.8]:
		stool(t, Vector3(x, 0, 0.95))
		put(t, Vector3(0.4, 0.04, 0.4), Vector3(x, 0.97, 0.25), PAPER)
	put(t, Vector3(0.5, 0.22, 0.3), Vector3(0, 1.06, -0.1), Color("b9803f"))      # pain
	candle(t, Vector3(0.5, 0.95, -0.3))
	mug(t, Vector3(-0.4, 0.95, 0.2))
	shelf(n, Vector3(-3.1, 0, -4.2), 1.9, 2.2, 0, "bouteilles")
	barrel(n, Vector3(5.9, 0, 3.8))
	put(n, Vector3(0.8, 0.7, 0.7), Vector3(4.8, 0.35, 3.9), Color("b89a6a"), true, Vector3(0, 0.3, 0))     # sacs de farine
	put(n, Vector3(0.7, 0.5, 0.6), Vector3(4.85, 0.9, 3.9), Color("a98c5e"), false, Vector3(0, -0.2, 0.1))
	# étage : la chambre
	bed(n, Vector3(5.2, H, 2.9), Color("7a2438"), 0, 2.0)
	rug(n, Vector3(3.0, H, 0.6), Vector2(2.6, 2.0), Color("3f5c6e"))
	put(n, Vector3(0.7, 0.7, 0.7), Vector3(6.2, H + 0.35, 1.35), WOOD, true)
	candle(n, Vector3(6.2, H + 0.7, 1.35))
	put(n, Vector3(0.8, 2.3, 1.7), Vector3(6.15, H + 1.15, -3.5), WOOD, true)      # armoire
	put(n, Vector3(0.06, 2.0, 0.06), Vector3(5.73, H + 1.15, -3.5), DARK)
	for z in [-0.12, 0.12]:
		put(n, Vector3(0.08, 0.16, 0.06), Vector3(5.72, H + 1.15, -3.5 + z), GOLD)
	chest(n, Vector3(3.4, H, 4.1), 180)
	put(n, Vector3(1.0, 0.45, 0.6), Vector3(3.4, H + 0.4, -3.9), LIGHT, true)      # berceau
	put(n, Vector3(0.7, 0.2, 0.5), Vector3(3.5, H + 0.62, -3.9), PAPER)
	for x in [-0.4, 0.4]:
		put(n, Vector3(0.1, 0.16, 0.9), Vector3(3.4 + x, H + 0.08, -3.9), DARK)


func _taverne(n: Node3D) -> void:
	# comptoir, bouteilles derrière
	put(n, Vector3(0.7, 1.05, 4.6), Vector3(4.3, 0.52, -1.6), WOOD, true)
	put(n, Vector3(0.95, 0.12, 4.8), Vector3(4.25, 1.1, -1.6), LIGHT)
	shelf(n, Vector3(6.25, 0, -1.6), 4.2, 2.4, -90, "bouteilles")
	for z in [-3.2, -2.1, -0.4]:
		mug(n, Vector3(4.2, 1.16, z))
	candle(n, Vector3(4.3, 1.16, -1.2))
	for z in [-3.2, -1.8, -0.4]:
		stool(n, Vector3(3.45, 0, z))
	barrel(n, Vector3(5.9, 0, 3.8))
	barrel(n, Vector3(4.9, 0, 3.8))
	barrel(n, Vector3(5.4, 1.1, 3.8), true)
	var t := table(n, Vector3(-3.0, 0, -3.1), 1.5, 1.5, 10)
	for q in [Vector3(1.0, 0, 0.1), Vector3(0, 0, 1.05), Vector3(-0.2, 0, -1.0)]:
		stool(t, q)
	mug(t, Vector3(0.4, 0.95, 0.2))
	mug(t, Vector3(-0.2, 0.95, 0.45))
	candle(t, Vector3(-0.1, 0.95, -0.2))
	glow(n, Vector3(5.2, 2.2, -1.6), 1.4, 5.0)
	# étage : le dortoir des voyageurs
	for k in 3:
		bed(n, Vector3(5.2, H, -3.6 + k * 2.9), [Color("3f5c6e"), Color("7a4a2c"), Color("5b6a3c")][k], 0, 1.3)
		put(n, Vector3(0.5, 0.5, 0.5), Vector3(6.25, H + 0.25, -2.4 + k * 2.9) if k < 2 else Vector3(6.25, H + 0.25, 3.6), WOOD)
	candle(n, Vector3(6.25, H + 0.5, -2.4))
	chest(n, Vector3(2.8, H, -4.1))
	chest(n, Vector3(2.8, H, 4.1), 180)
	rug(n, Vector3(2.4, H, -0.3), Vector2(1.4, 4.6), Color("8a5a2c"))


func _bibliotheque(n: Node3D) -> void:
	shelf(n, Vector3(6.25, 0, 0), 8.6, 3.1, -90, "livres")
	for z in [-2.4, 2.4]:     # deux meubles dos à dos, entre lesquels on se cache
		shelf(n, Vector3(3.7, 0, z + 0.25), 2.5, 2.5, 0, "livres")
		shelf(n, Vector3(3.7, 0, z - 0.25), 2.5, 2.5, 180, "livres")
	rug(n, Vector3(3.7, 0, 0), Vector2(3.0, 2.4), Color("3b3f66"))
	var t := table(n, Vector3(-3.1, 0, -3.4), 1.8, 1.0)
	_book(t, Vector3(0, 0.95, 0.05))
	candle(t, Vector3(0.65, 0.95, -0.2))
	put(t, Vector3(0.4, 0.3, 0.3), Vector3(-0.6, 1.1, -0.1), Color("7a2438"), false, Vector3(0, 0.3, 0))
	stool(t, Vector3(0, 0, 0.85))
	# étage : salle de lecture
	for z in [-1, 1]:
		shelf(n, Vector3(4.1, H, 4.3 * z), 4.0, 1.0, 0 if z < 0 else 180, "livres")
	rug(n, Vector3(3.6, H, 0), Vector2(4.4, 4.0), Color("7a2438"))
	var r := table(n, Vector3(3.6, H, 0), 2.6, 1.5)
	_book(r, Vector3(-0.6, 0.95, 0.3))
	_book(r, Vector3(0.7, 0.95, -0.3))
	candle(r, Vector3(0, 0.95, 0))
	for x in [-0.7, 0.7]:
		stool(r, Vector3(x, 0, 1.1))
		stool(r, Vector3(x, 0, -1.1))
	put(n, Vector3(0.5, 0.8, 0.5), Vector3(6.1, H + 0.4, 0), DARK, true)           # globe
	var ball := SphereMesh.new()
	ball.radius = 0.42
	ball.height = 0.84
	ball.radial_segments = 16
	ball.rings = 8
	melt(ball, n, Transform3D(Basis(), Vector3(6.1, H + 1.3, 0)), Color("4a7a8c"))
	put(n, Vector3(0.06, 0.9, 0.9), Vector3(6.1, H + 1.3, 0), GOLD, false, Vector3(0.4, 0, 0))


func _book(n: Node3D, p: Vector3) -> void:
	put(n, Vector3(0.66, 0.04, 0.44), p + Vector3(0, 0.02, 0), Color("6b3a2c"))
	for x in [-1, 1]:
		put(n, Vector3(0.3, 0.04, 0.4), p + Vector3(0.155 * x, 0.06, 0), PAPER, false, Vector3(0, 0, 0.1 * x))


func _sword(n: Node3D, p: Vector3, tilt := Vector3.ZERO) -> void:
	var t := spot(n, p)
	t.rotation = tilt
	put(t, Vector3(0.11, 1.15, 0.04), Vector3(0, 0.1, 0), STEEL)
	put(t, Vector3(0.42, 0.07, 0.09), Vector3(0, 0.7, 0), GOLD)
	put(t, Vector3(0.08, 0.26, 0.08), Vector3(0, 0.86, 0), DARK)


func _armurerie(n: Node3D) -> void:
	# râtelier le long du mur de droite, boucliers au-dessus
	put(n, Vector3(0.5, 0.9, 6.0), Vector3(6.2, 0.45, -0.3), DARK, true)
	put(n, Vector3(0.12, 0.12, 6.0), Vector3(6.0, 1.45, -0.3), WOOD)
	for k in 9:
		if k % 3 == 2:        # une lance toutes les trois armes
			put(n, Vector3(0.07, 2.4, 0.07), Vector3(6.1, 2.0, -2.95 + k * 0.66), LIGHT, false, Vector3(0, 0, -0.06))
			put(n, Vector3(0.05, 0.4, 0.16), Vector3(6.17, 3.3, -2.95 + k * 0.66), STEEL)
		else:
			_sword(n, Vector3(6.0, 1.4, -2.95 + k * 0.66), Vector3(0, PI / 2, 0))
	for k in 3:
		for q in [[0.95, 0.12, STEEL.darkened(0.45)], [0.72, 0.18, [Color("7a2438"), Color("2f5a5c"), Color("8a6a35")][k]], [0.24, 0.26, GOLD]]:
			put(n, Vector3(q[1], q[0], q[0]), Vector3(6.46, 2.55, -2.6 + k * 2.0), q[2], false, Vector3(PI / 4, 0, 0))
	var t := table(n, Vector3(3.9, 0, -3.5), 2.2, 1.1)     # établi
	_sword(t, Vector3(0.1, 1.0, 0.1), Vector3(PI / 2, 0, 1.4))
	put(t, Vector3(0.5, 0.4, 0.4), Vector3(0.75, 1.15, -0.15), STEEL.darkened(0.3))
	_armour(n, Vector3(5.8, 0, 3.8), 215)
	_armour(n, Vector3(4.3, 0, 3.9), 190)
	# mannequin d'entraînement
	var d := spot(n, Vector3(-3.1, 0, -3.1), 35)
	kit.brick_body(d, Vector3(0.8, 2.0, 0.8), Vector3(0, 1.0, 0))
	put(d, Vector3(0.9, 0.12, 0.9), Vector3(0, 0.1, 0), DARK)
	put(d, Vector3(0.14, 1.4, 0.14), Vector3(0, 0.7, 0), WOOD)
	put(d, Vector3(0.62, 0.9, 0.42), Vector3(0, 1.4, 0), Color("c2a05c"))
	put(d, Vector3(1.5, 0.13, 0.13), Vector3(0, 1.65, 0), WOOD)
	put(d, Vector3(0.4, 0.42, 0.4), Vector3(0, 2.1, 0), Color("b08f4e"))
	# étage : salle des cartes
	rug(n, Vector3(3.2, H, 0), Vector2(4.0, 3.6), Color("2f4a4c"))
	var m := table(n, Vector3(3.2, H, 0), 3.0, 1.9)
	put(m, Vector3(2.5, 0.03, 1.5), Vector3(0, 0.965, 0), PAPER)
	put(m, Vector3(1.0, 0.02, 0.7), Vector3(-0.5, 0.985, -0.1), Color("8fa14e"), false, Vector3(0, 0.3, 0))
	put(m, Vector3(0.8, 0.02, 0.6), Vector3(0.6, 0.985, 0.2), Color("5f7f8c"), false, Vector3(0, -0.4, 0))
	for k in 6:
		put(m, Vector3(0.12, 0.22, 0.12), Vector3(-0.95 + k * 0.36, 1.09, 0.35 * sin(k * 2.0)), kit.w.D.TEAM_COLOR[k % 2])
	for x in [-1, 1]:         # caisses de flèches et cibles
		put(n, Vector3(1.1, 0.7, 0.8), Vector3(4.6 + 0.5 * x, H + 0.35, 4.0 * x), WOOD, true)
		for k in 4:
			put(n, Vector3(0.04, 0.8, 0.04), Vector3(4.3 + 0.5 * x + k * 0.2, H + 0.9, 4.0 * x), LIGHT, false, Vector3(0.1 * (k - 2), 0, 0.08 * (k % 3)))
			put(n, Vector3(0.1, 0.14, 0.03), Vector3(4.3 + 0.5 * x + k * 0.2, H + 1.28, 4.0 * x), PAPER, false, Vector3(0.1 * (k - 2), 0, 0.08 * (k % 3)))
	kit.brick_body(n, Vector3(0.5, 1.7, 1.3), Vector3(6.2, H + 0.85, 0))
	for q in [[1.3, 0.0, PAPER], [0.9, 0.05, Color("8a2c2c")], [0.5, 0.1, PAPER], [0.2, 0.15, Color("8a2c2c")]]:
		put(n, Vector3(0.2, q[0], q[0]), Vector3(6.25 - q[1], H + 1.15, 0), q[2])
	put(n, Vector3(0.12, 1.1, 0.12), Vector3(6.4, H + 0.5, 0), DARK)


func _armour(n: Node3D, p: Vector3, deg: float) -> void:
	var t := spot(n, p, deg)
	kit.brick_body(t, Vector3(0.8, 2.1, 0.7), Vector3(0, 1.05, 0))
	put(t, Vector3(0.8, 0.12, 0.7), Vector3(0, 0.06, 0), DARK)
	put(t, Vector3(0.12, 1.0, 0.12), Vector3(0, 0.5, 0), WOOD)
	put(t, Vector3(0.66, 0.75, 0.42), Vector3(0, 1.3, 0), STEEL.darkened(0.15))
	put(t, Vector3(0.96, 0.22, 0.5), Vector3(0, 1.66, 0), STEEL.darkened(0.3))
	put(t, Vector3(0.36, 0.42, 0.38), Vector3(0, 1.98, 0), STEEL)
	put(t, Vector3(0.28, 0.06, 0.06), Vector3(0, 2.0, 0.18), Color("1c1014"))
	put(t, Vector3(0.06, 0.3, 0.34), Vector3(0, 2.3, -0.04), Color("8a2c2c"))


## Grande salle du château : une table de chaque côté du tapis, entre les piliers. Repère du donjon (cheminées en z = ±8,4).
func _banquet(n: Node3D) -> void:
	var cloth := Color("5a2f5e")
	for side in 2:
		var t := spot(n, Vector3.ZERO, side * 180)
		var a := table(t, Vector3(0, 0, 5.0), 6.4, 1.3)
		put(a, Vector3(6.5, 0.02, 0.6), Vector3(0, 0.96, 0), cloth)
		for z in [-1, 1]:
			put(t, Vector3(5.8, 0.1, 0.45), Vector3(0, 0.5, 5.0 + 1.05 * z), WOOD)
			for x in [-2.6, 0.0, 2.6]:
				put(t, Vector3(0.14, 0.46, 0.4), Vector3(x, 0.23, 5.0 + 1.05 * z), DARK)
			for k in 7:
				put(a, Vector3(0.36, 0.03, 0.36), Vector3(-2.7 + k * 0.9, 0.97, 0.43 * z), Color("c8ccd2"))
				if (k + side) % 2 == 0:
					mug(a, Vector3(-2.4 + k * 0.9, 0.95, 0.36 * z))
				else:
					put(a, Vector3(0.2, 0.1, 0.16), Vector3(-2.7 + k * 0.9, 1.03, 0.43 * z), [Color("b9803f"), Color("8a4a2c"), Color("d0b060")][k % 3])
		_roast(a, Vector3(0, 0.97, 0))
		for x in [-1, 1]:
			_candelabra(a, Vector3(1.5 * x, 0.95, 0))
			put(a, Vector3(0.5, 0.16, 0.36), Vector3(2.4 * x, 1.05, 0), Color("c99a3e"))        # tourte, fruits
			for k in 3:
				put(a, Vector3(0.14, 0.14, 0.14), Vector3(2.28 * x + 0.12 * k, 1.2, 0.06 * (k % 2)), [Color("8a2c2c"), Color("7a9a3c"), Color("c0702c")][k], false, Vector3(0.3, k, 0.2))
			# fauteuils en bout de table
			var s := spot(t, Vector3(3.75 * x, 0, 5.0), 90 * x)
			put(s, Vector3(0.8, 0.12, 0.6), Vector3(0, 0.5, 0), cloth)
			put(s, Vector3(0.8, 1.5, 0.12), Vector3(0, 0.95, 0.3), WOOD)
			put(s, Vector3(0.3, 0.3, 0.05), Vector3(0, 1.4, 0.22), GOLD, false, Vector3(0, 0, PI / 4))
			# buffet, tonneau et tapisserie dans les angles
			put(t, Vector3(2.4, 1.0, 0.8), Vector3(6.2 * x, 0.5, 8.2), WOOD, true)
			put(t, Vector3(2.6, 0.1, 0.95), Vector3(6.2 * x, 1.05, 8.15), LIGHT)
			for k in 4:
				put(t, Vector3(0.16, 0.36, 0.16), Vector3(5.4 * x + (k * 0.5) * x, 1.28, 8.2), [Color("3f6b4a"), GOLD, Color("8a3a2c"), GOLD][k])
			put(t, Vector3(2.1, 2.0, 0.08), Vector3(6.2 * x, 2.6, 8.73), cloth)
			put(t, Vector3(1.7, 1.6, 0.1), Vector3(6.2 * x, 2.6, 8.72), cloth.lightened(0.14))
			put(t, Vector3(0.7, 0.7, 0.12), Vector3(6.2 * x, 2.6, 8.71), GOLD, false, Vector3(0, 0, PI / 4))
			put(t, Vector3(2.4, 0.1, 0.16), Vector3(6.2 * x, 3.65, 8.7), DARK)
			barrel(t, Vector3(8.1 * x, 0, 6.6))
			# trophées de part et d'autre de la cheminée
			_stag(t, Vector3(2.9 * x, 2.7, 8.7))
			# oriflammes au-dessus du tapis
			put(t, Vector3(1.1, 0.5, 0.05), Vector3(5.0 * x, 3.75, 1.9), [cloth, Color("c99a3e")][side])
			put(t, Vector3(0.78, 0.78, 0.05), Vector3(5.0 * x, 3.5, 1.9), [cloth, Color("c99a3e")][side], false, Vector3(0, 0, PI / 4))
		for k in 2:           # épées croisées et écu sur la hotte
			_sword(t, Vector3(0, 2.75, 7.9), Vector3(0, 0, 2.3 + k * 1.68))
		put(t, Vector3(0.6, 0.6, 0.1), Vector3(0, 2.75, 7.86), cloth, false, Vector3(0, 0, PI / 4))
		put(t, Vector3(0.28, 0.28, 0.12), Vector3(0, 2.75, 7.85), GOLD, false, Vector3(0, 0, PI / 4))
		# lustre : une roue de bougies autour de la lanterne
		for k in 8:
			var r := k * TAU / 8
			put(t, Vector3(0.9, 0.1, 0.12), Vector3(sin(r) * 1.1, 3.3, 5.0 + cos(r) * 1.1), DARK, false, Vector3(0, r, 0))
			put(t, Vector3(0.09, 0.2, 0.09), Vector3(sin(r) * 1.1, 3.45, 5.0 + cos(r) * 1.1), PAPER)
			ember(t, Vector3(0.07, 0.12, 0.07), Vector3(sin(r) * 1.1, 3.61, 5.0 + cos(r) * 1.1))
		for k in 2:
			put(t, Vector3(2.2, 0.07, 0.07), Vector3(0, 3.3, 5.0), DARK, false, Vector3(0, k * PI / 2, 0))


func _roast(n: Node3D, p: Vector3) -> void:
	put(n, Vector3(1.1, 0.04, 0.6), p, Color("c8ccd2"))
	put(n, Vector3(0.72, 0.3, 0.38), p + Vector3(0, 0.18, 0), Color("a0582c"))
	put(n, Vector3(0.24, 0.22, 0.24), p + Vector3(0.44, 0.2, 0), Color("b5683a"))
	put(n, Vector3(0.1, 0.1, 0.1), p + Vector3(0.6, 0.16, 0), Color("8a2c2c"))
	for x in [-0.25, 0.2]:
		for z in [-1, 1]:
			put(n, Vector3(0.12, 0.1, 0.2), p + Vector3(x, 0.07, 0.24 * z), Color("7a9a3c"), false, Vector3(0, x, 0))


func _candelabra(n: Node3D, p: Vector3) -> void:
	put(n, Vector3(0.26, 0.05, 0.26), p + Vector3(0, 0.03, 0), GOLD)
	put(n, Vector3(0.06, 0.46, 0.06), p + Vector3(0, 0.25, 0), GOLD)
	put(n, Vector3(0.6, 0.05, 0.06), p + Vector3(0, 0.46, 0), GOLD)
	for x in [-0.27, 0.0, 0.27]:
		put(n, Vector3(0.06, 0.2, 0.06), p + Vector3(x, 0.58, 0), PAPER)
		ember(n, Vector3(0.05, 0.11, 0.05), p + Vector3(x, 0.73, 0))


func _stag(n: Node3D, p: Vector3) -> void:     # tête de cerf, regard vers -z
	put(n, Vector3(0.7, 0.85, 0.08), p, DARK)
	put(n, Vector3(0.3, 0.42, 0.36), p + Vector3(0, -0.06, -0.2), Color("8a5c38"), false, Vector3(0.4, 0, 0))
	put(n, Vector3(0.26, 0.28, 0.46), p + Vector3(0, 0.16, -0.46), Color("9a6a42"), false, Vector3(-0.25, 0, 0))
	put(n, Vector3(0.14, 0.1, 0.08), p + Vector3(0, 0.1, -0.7), Color("2c1c18"))
	for x in [-1, 1]:
		put(n, Vector3(0.07, 0.62, 0.07), p + Vector3(0.28 * x, 0.58, -0.34), PAPER.darkened(0.15), false, Vector3(0, 0, -0.5 * x))
		put(n, Vector3(0.06, 0.34, 0.06), p + Vector3(0.36 * x, 0.6, -0.46), PAPER.darkened(0.15), false, Vector3(-0.7, 0, 0.2 * x))
		put(n, Vector3(0.06, 0.3, 0.06), p + Vector3(0.54 * x, 0.7, -0.34), PAPER.darkened(0.15), false, Vector3(0, 0, -1.2 * x))
