extends RefCounted
## L'apparence des décors. Les cartes sont construites avec des formes simples (world.gd, kit.gd) ; ici on leur donne leurs
## matières (dossier shaders/) et on les fond en quelques grosses formes, pour que la carte graphique ait peu à faire.
## Le serveur n'appelle jamais ce fichier. Une pièce qui bouge porte la marque « bouge » et reste à part.

enum { UNI, PIERRE, BOIS, TUILES, DALLES, ROCHE, LUMIERE, COLLINE }
const CHUNK := 26.0
const PLAN := 256             # côté de l'image qui décrit le sol
# [normale, sens horizontal, sens vertical] de chaque face d'une boîte
const FACES := [[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.BACK, Vector3.RIGHT, Vector3.UP],
	[Vector3.FORWARD, Vector3.LEFT, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK]]

static var grain: ImageTexture
static var shaders := {}
static var skins: Array = []          # textures peintes : [couleurs, reliefs], une couche par matière
const SKINS := ["pierre_claire", "pierre_noire", "bois", "tuiles", "paves", "roche"]

var w                         # world.gd
var chunks := {}              # [case x, case z, petit] -> tableaux de sommets
var taken := PackedByteArray()    # cases du sol occupées : pas d'herbe
var span := Vector2.ZERO
var woods := {}
var earth: ShaderMaterial    # matière du sol, reprise par les dunes


static func shader(id: String) -> Shader:
	if not shaders.has(id):
		shaders[id] = load("res://shaders/%s.gdshader" % id)
	return shaders[id]


## Bruit commun à toutes les matières, contrasté pour occuper toute l'échelle de gris.
static func noise() -> ImageTexture:
	if grain == null:
		var n := FastNoiseLite.new()
		n.seed = 7
		n.noise_type = FastNoiseLite.TYPE_PERLIN
		n.frequency = 0.02
		n.fractal_octaves = 5
		var i := n.get_seamless_image(512, 512, false, false, 0.15, true)
		i.generate_mipmaps()
		grain = ImageTexture.create_from_image(i)
	return grain


static func picture(n: String) -> Texture2D:
	return load("res://images/matieres/%s.png" % n)


## Les six matières du décor, empilées dans une seule texture pour que tout le décor se dessine d'un coup.
static func paints() -> Array:
	if skins.is_empty():
		for end in ["", "_relief"]:
			var l: Array[Image] = []
			for n in SKINS:
				var i: Image = picture(n + end).get_image()
				if i.is_compressed():
					i.decompress()
				i.convert(Image.FORMAT_RGB8)
				i.generate_mipmaps()
				l.append(i)
			var t := Texture2DArray.new()
			t.create_from_images(l)
			skins.append(t)
	return skins


## Réglages de chaque pièce sculptée : couleur moyenne de sa pierre, ou ce qu'elle a de particulier.
const PIECES := {"creneau": {"mean": Vector3(0.45, 0.36, 0.25)}, "tourelle": {"mean": Vector3(0.45, 0.36, 0.25)}, "tour_ronde": {"mean": Vector3(0.45, 0.36, 0.25)},
	"porte": {"mean": Vector3(0.374, 0.301, 0.221)}, "fenetre": {"mean": Vector3(0.356, 0.283, 0.208), "glow": 1.0}, "cheminee": {"mean": Vector3(0.301, 0.241, 0.178)},
	"pilier": {"mean": Vector3(0.358, 0.287, 0.216)}, "statue": {"mean": Vector3(0.25, 0.212, 0.162)}, "tombeau": {"mean": Vector3(0.296, 0.246, 0.192)},
	"mine": {"mean": Vector3(0.298, 0.228, 0.16)}, "rocher": {"mean": Vector3(0.275, 0.205, 0.142)}, "ailes": {"own": 1.0}, "chariot": {"own": 1.0}, "aiguille": {"own": 1.0}, "tente": {"own": 1.0, "banded": 1.0},
	"sapin": {"own": 1.0, "leaf": 1.0}, "arbre_mort": {"mean": Vector3(0.12, 0.119, 0.118)}, "trone": {"mean": Vector3(0.141, 0.141, 0.142)},
	"forge": {"mean": Vector3(0.167, 0.157, 0.142)}, "table": {"own": 1.0}, "borne": {"own": 1.0}, "etal": {"own": 1.0, "striped": 1.0}}

## Pose models/decor_<n>.glb. « size » : taille voulue, en mètres. « paint_ » : couleur de la pierre (celle des murs sinon), ou du camp pour une tente.
var pieces := {}
func piece(parent: Node3D, n: String, p: Vector3, size: Vector3, turn := 0.0, paint_ := Color(0, 0, 0, 0)) -> MeshInstance3D:
	if not pieces.has(n):
		var scene: Node = load("res://models/decor_%s.glb" % n).instantiate()
		pieces[n] = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		scene.free()
	var id := n + paint_.to_html()
	if not pieces.has(id):
		var v := {"skin": picture(n + "_couleur"), "skin_relief": picture(n + "_relief"), "wall": paint_ if paint_.a > 0.0 else w.tone("wall"), "roof": w.tone("roof"), "band": paint_, "snow": snow()}
		v.merge(PIECES.get(n, {}))
		pieces[id] = matter("modele", v)
	var i := MeshInstance3D.new()
	i.mesh = pieces[n]
	i.material_override = pieces[id]
	var box: AABB = i.mesh.get_aabb()
	i.transform = Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(size / box.size), p)
	parent.add_child(i)
	return i


## Pose models/obj_<n>.glb, modelé par ../modeles/objets.py. « k » : échelle. « look » : réglages du shader « objet » (ice, hang, fly…).
static var props := {}
static func shape(n: String) -> Mesh:
	if not props.has(n):
		var scene: Node = load("res://models/obj_%s.glb" % n).instantiate()
		props[n] = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		scene.free()
	return props[n]


static func thing(parent: Node3D, n: String, p := Vector3.ZERO, k := Vector3.ONE, turn := 0.0, team := Color.WHITE, look := {}) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = shape(n)
	var v := {"team": team}
	v.merge(look)
	i.material_override = matter("objet", v)
	i.transform = Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(k), p)
	parent.add_child(i)
	return i


## Habille les chemins : pierres de bordure, lanternes, fanions à la couleur du point le plus proche (« way_flags », mis à jour par match.gd).
var way_flags := []
func ways_dress(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = w.map.seed + 5
	var lots := {"bordure": [], "lanterne": []}
	var flags := []
	for p in w.map.points:
		flags.append([])
	var lit := 0
	var dark: bool = w.map.tone in ["nuit", "neige", "marais", "couchant", "obsidienne", "ardoise", "jungle"]
	for l in w.map.roads:
		var run := 0.0
		var next := 2.0
		var n := 0
		for i in range(1, l.size()):
			var a: Vector3 = l[i - 1]
			var b: Vector3 = l[i]
			var d := (b - a)
			d.y = 0.0
			var long := d.length()
			d = d.normalized()
			while next < run + long:
				var c := a + d * (next - run)
				c.y = 0.0
				var side := d.cross(Vector3.UP)
				for s in [-1.0, 1.0]:
					var e: Vector3 = c + side * s * rng.randf_range(3.5, 3.9)
					if rng.randf() < 0.62 and _free(e, 3.75):
						lots["bordure"].append(Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x) + rng.randf_range(-0.12, 0.12)) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.85, 1.2)), e))
				var s2 := 1.0 if n % 2 == 0 else -1.0
				var q: Vector3 = c + side * s2 * 4.3
				if n % 5 == 2 and _free(q, 3.6):
					lots["lanterne"].append(Transform3D(Basis(Vector3.UP, atan2(side.x * s2, side.z * s2)), q))
					if dark and lit < 14:
						var o := OmniLight3D.new()
						o.light_color = Color("ffc27a")
						o.light_energy = 2.4
						o.omni_range = 7.5
						o.distance_fade_enabled = true
						o.distance_fade_begin = 45.0
						o.position = q - side * s2 * 0.6 + Vector3.UP * 2.1
						root.add_child(o)
						lit += 1
				elif n % 5 == 0 and _free(q, 3.6):
					var best := 0
					for k in w.map.points.size():
						if w.map.points[k].pos.distance_to(q) < w.map.points[best].pos.distance_to(q):
							best = k
					flags[best].append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.5, 0.5) + 0.6), q))
				n += 1
				next += 3.1
			run += long
	for n in lots:
		_many(root, n, lots[n], {"snow": snow()})
	way_flags.clear()
	for l in flags:
		way_flags.append(_many(root, "fanion", l, {"team": Color("cdbcb4"), "fly": 1.0}))


func _many(root: Node3D, n: String, l: Array, look: Dictionary) -> ShaderMaterial:
	var k := matter("objet", look)
	if l.is_empty():
		return k
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = shape(n)
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, l[i])
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = k
	root.add_child(i)
	return k


## Libre : ni construction, ni autre chemin, ni point, ni base, ni eau.
func _free(p: Vector3, gap: float) -> bool:
	var c := _cell(Vector2(p.x, p.z)).clamp(Vector2i.ZERO, Vector2i.ONE * (PLAN - 1))
	if taken[c.y * PLAN + c.x] == 1 or ways[c.y * PLAN + c.x] < gap - 0.5 or absf(p.x) > w.map.half.x - 2.0 or absf(p.z) > w.map.half.y - 2.0:
		return false
	for b in w.map.points:
		if Vector2(b.pos.x - p.x, b.pos.z - p.z).length() < b.r + 1.0:
			return false
	for b in w.map.bases:
		if Vector2(b.x - p.x, b.z - p.z).length() < 12.5:
			return false
	for r in w.map.water:
		if r.grow(1.0).has_point(Vector2(p.x, p.z)):
			return false
	for l in w.map.lava + w.map.pools:
		if Vector2(l.x - p.x, l.z - p.z).length() < l.y + 1.0:
			return false
	return true


static func matter(id: String, values := {}) -> ShaderMaterial:
	var k := ShaderMaterial.new()
	k.shader = shader(id)
	if id == "decor":
		k.set_shader_parameter("skins", paints()[0])
		k.set_shader_parameter("reliefs", paints()[1])
	k.set_shader_parameter("noise" if id == "eau" else "grain", noise())
	for v in values:
		k.set_shader_parameter(v, values[v])
	return k


func snow() -> float:
	return 1.0 if w.TONES[w.map.tone].snow else 0.0


# ============================== fondre le décor ===============================
func dress(root: Node3D) -> void:
	for c in root.get_children():
		_walk(c, Transform3D.IDENTITY)
	var skin := matter("decor", {"moss": w.tone("moss"), "snow": snow()})
	for key in chunks:
		var i := MeshInstance3D.new()
		i.mesh = _mesh(chunks[key])
		i.material_override = skin
		if key.z == 1:        # petits détails : invisibles au loin, et sans ombre portée
			i.visibility_range_end = 75.0
			i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(i)
	chunks.clear()


func _walk(n: Node, t: Transform3D) -> void:
	if not n is Node3D or n.has_meta("bouge"):
		return
	t = t * n.transform
	for c in n.get_children():
		_walk(c, t)
	if not n is MeshInstance3D or n.mesh == null or not n.material_override is StandardMaterial3D:
		return
	var k: StandardMaterial3D = n.material_override
	if k.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or k.cull_mode != BaseMaterial3D.CULL_BACK or k.roughness < 0.5 or k in w.flag_mats or k in w.ring_mats:
		_claim(n.mesh, t)
		return
	if not (n.mesh is BoxMesh or n.mesh is CylinderMesh or n.mesh is PrismMesh or n.mesh is SphereMesh):
		return
	_claim(n.mesh, t)
	var box: AABB = t * n.mesh.get_aabb()
	var small := 1 if box.size.length() < 2.6 else 0
	var key := Vector3i(floori(t.origin.x / CHUNK), floori(t.origin.z / CHUNK), small)
	if not chunks.has(key):
		chunks[key] = [PackedVector3Array(), PackedVector3Array(), PackedFloat32Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array(), PackedInt32Array()]
	var c := k.albedo_color
	c.a = kind(n.mesh, k) / 8.0
	if n.mesh is BoxMesh:
		_box(chunks[key], n.mesh.size, t, c)
	else:
		_shape(chunks[key], n.mesh, t, c)
	if n.get_child_count() == 0:
		n.get_parent().remove_child(n)
		n.free()
	else:
		n.mesh = null


func same(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.02


## Devine la matière d'après la forme et la couleur.
func kind(m: Mesh, k: StandardMaterial3D) -> int:
	if k.emission_enabled:
		return LUMIERE
	var c := k.albedo_color
	if k.has_meta("pierre"):
		return PIERRE
	if same(c, w.tone("floor")):
		return DALLES
	if m is SphereMesh:
		return COLLINE if m.radius > 20.0 else UNI
	if m is CylinderMesh:
		if m.height < 0.1:
			return DALLES if m.bottom_radius > 5.0 else UNI
		if m.top_radius <= 0.21 and m.bottom_radius >= 1.2:
			return TUILES
	if m is PrismMesh:
		return TUILES if m.size.x * m.size.z > 60.0 or same(c, w.tone("roof")) else UNI
	if m is BoxMesh and same(c, w.tone("roof")) and m.size.x * m.size.z > 12.0:
		return TUILES
	if m is BoxMesh and m.size.y < 0.1 and c.h > 0.1:
		return UNI             # vase, sable
	if c.h > 0.015 and c.h < 0.13 and c.s > 0.34 and c.v < 0.72 and not same(c, w.tone("wall")) and not same(c, w.tone("cap")):
		return BOIS
	if c.s < 0.36 and c.v < 0.86 and m.get_aabb().size.length() > 1.9:
		return PIERRE
	return UNI


func _push(g: Array, p: Vector3, n: Vector3, side: Vector3, c: Color, uv: Vector2, edge: Vector2) -> void:
	g[0].append(p)
	g[1].append(n)
	g[2].append(side.x)
	g[2].append(side.y)
	g[2].append(side.z)
	g[2].append(1.0)
	g[3].append(c)
	g[4].append(uv)
	g[5].append(edge)


func _box(g: Array, size: Vector3, t: Transform3D, c: Color) -> void:
	var h := size / 2.0
	for f in FACES:
		var u := absf((f[1] as Vector3).dot(h))
		var v := absf((f[2] as Vector3).dot(h))
		var mid: Vector3 = t * ((f[0] as Vector3) * h)
		var side: Vector3 = t.basis * f[1]
		var rise: Vector3 = t.basis * f[2]
		var n: Vector3 = (t.basis * f[0]).normalized()
		if n.y < -0.9 and mid.y < 0.3:     # dessous posé au sol : jamais vu
			continue
		var first: int = g[0].size()
		var dir := side.normalized()
		for q in [Vector2(-u, -v), Vector2(u, -v), Vector2(u, v), Vector2(-u, v)]:
			_push(g, mid + side * q.x + rise * q.y, n, dir, c, q, Vector2(u, v))
		for k in [0, 2, 1, 0, 3, 2]:
			g[6].append(first + k)


func _shape(g: Array, m: PrimitiveMesh, t: Transform3D, c: Color) -> void:
	var a := m.get_mesh_arrays()
	var first: int = g[0].size()
	var turn := t.basis.inverse().transposed()
	var round := m is CylinderMesh
	var r: float = (m.top_radius + m.bottom_radius) * 0.5 if round else 0.0
	for i in a[Mesh.ARRAY_VERTEX].size():
		var p: Vector3 = a[Mesh.ARRAY_VERTEX][i]
		var n: Vector3 = a[Mesh.ARRAY_NORMAL][i]
		var side := Vector3.UP.cross(n)
		side = side.normalized() if side.length() > 0.02 else Vector3.RIGHT
		var uv := Vector2(p.dot(side), p.dot(n.cross(side)))
		var edge := Vector2.ZERO
		if round and absf(n.y) < 0.99:
			uv = Vector2(a[Mesh.ARRAY_TEX_UV][i].x * TAU * maxf(r, 0.3), p.y)
			edge = Vector2(0, m.height / 2)
		_push(g, t * p, (turn * n).normalized(), (t.basis * side).normalized(), c, uv, edge)
	for k in a[Mesh.ARRAY_INDEX]:
		g[6].append(first + k)


## Habille un objet apparu en cours de partie (mur, étal, mortier), sans le fondre dans le décor.
var skin_now: ShaderMaterial
func paint(n: Node) -> void:
	for c in n.get_children():
		paint(c)
	if not n is MeshInstance3D or not n.material_override is StandardMaterial3D:
		return
	var k: StandardMaterial3D = n.material_override
	if k.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or not (n.mesh is BoxMesh or n.mesh is CylinderMesh or n.mesh is SphereMesh):
		return
	if skin_now == null:
		skin_now = matter("decor", {"moss": w.tone("moss")})
	var g := [PackedVector3Array(), PackedVector3Array(), PackedFloat32Array(), PackedColorArray(), PackedVector2Array(), PackedVector2Array(), PackedInt32Array()]
	var c := k.albedo_color
	c.a = kind(n.mesh, k) / 8.0
	if n.mesh is BoxMesh:
		_box(g, n.mesh.size, Transform3D.IDENTITY, c)
	else:
		_shape(g, n.mesh, Transform3D.IDENTITY, c)
	n.mesh = _mesh(g)
	n.material_override = skin_now


func _mesh(g: Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	for k in [[Mesh.ARRAY_VERTEX, 0], [Mesh.ARRAY_NORMAL, 1], [Mesh.ARRAY_TANGENT, 2], [Mesh.ARRAY_COLOR, 3], [Mesh.ARRAY_TEX_UV, 4], [Mesh.ARRAY_TEX_UV2, 5], [Mesh.ARRAY_INDEX, 6]]:
		a[k[0]] = g[k[1]]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


# ============================== sol ===========================================
func _cell(p: Vector2) -> Vector2i:
	return Vector2i(((p / span * 0.5 + Vector2.ONE * 0.5) * PLAN).floor())


## Note la place prise au sol par une pièce, pour ne pas y faire pousser d'herbe.
func _claim(m: Mesh, t: Transform3D) -> void:
	var b := m.get_aabb()
	var box := t * b
	if box.position.y > 0.5 or box.size.x > 150.0:
		return
	var lo := _cell(Vector2(box.position.x - 0.3, box.position.z - 0.3)).clamp(Vector2i.ZERO, Vector2i.ONE * (PLAN - 1))
	var hi := _cell(Vector2(box.end.x + 0.3, box.end.z + 0.3)).clamp(Vector2i.ZERO, Vector2i.ONE * (PLAN - 1))
	var back := t.affine_inverse()
	var half := b.size / 2 + Vector3.ONE * 0.5
	var mid := b.get_center()
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var p := ((Vector2(x, y) + Vector2.ONE * 0.5) / PLAN * 2.0 - Vector2.ONE) * span
			var q := back * Vector3(p.x, t.origin.y, p.y) - mid
			if absf(q.x) < half.x and absf(q.z) < half.z:
				taken[y * PLAN + x] = 1


var ways := PackedFloat32Array()      # distance au chemin le plus proche, en mètres (8 au plus)
var hazes := PackedFloat32Array()


## Distances aux chemins et aux nappes de brume, peintes dans une petite image que le sol relit.
func soil() -> ShaderMaterial:
	span = w.map.half + Vector2.ONE * 8.0
	taken.resize(PLAN * PLAN)
	ways.resize(PLAN * PLAN)
	ways.fill(8.0)
	hazes.resize(PLAN * PLAN)
	hazes.fill(1.0)
	var step := span * 2.0 / PLAN
	for l in w.map.roads:
		for i in range(1, l.size()):
			var a := Vector2(l[i - 1].x, l[i - 1].z)
			var b := Vector2(l[i].x, l[i].z)
			var lo := _cell(a.min(b) - Vector2.ONE * 8).clamp(Vector2i.ZERO, Vector2i.ONE * (PLAN - 1))
			var hi := _cell(a.max(b) + Vector2.ONE * 8).clamp(Vector2i.ZERO, Vector2i.ONE * (PLAN - 1))
			for y in range(lo.y, hi.y + 1):
				for x in range(lo.x, hi.x + 1):
					var p := (Vector2(x, y) + Vector2.ONE * 0.5) * step - span
					var k := y * PLAN + x
					ways[k] = minf(ways[k], p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	var paved := PackedFloat32Array()     # distance à la voie des soldats, qui est pavée
	paved.resize(PLAN * PLAN)
	paved.fill(8.0)
	for v in w.map.lanes:
		for i in range(1, v.path.size()):
			var a := Vector2(v.path[i - 1].x, v.path[i - 1].z)
			var b := Vector2(v.path[i].x, v.path[i].z)
			var lo := _cell(a.min(b) - Vector2.ONE * 8).clamp(Vector2i.ZERO, Vector2i.ONE * (PLAN - 1))
			var hi := _cell(a.max(b) + Vector2.ONE * 8).clamp(Vector2i.ZERO, Vector2i.ONE * (PLAN - 1))
			for y in range(lo.y, hi.y + 1):
				for x in range(lo.x, hi.x + 1):
					var p := (Vector2(x, y) + Vector2.ONE * 0.5) * step - span
					var k := y * PLAN + x
					paved[k] = minf(paved[k], p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	for r in w.map.mist:
		var lo := _cell(r.position - Vector2.ONE * 4).clamp(Vector2i.ZERO, Vector2i.ONE * (PLAN - 1))
		var hi := _cell(r.end + Vector2.ONE * 4).clamp(Vector2i.ZERO, Vector2i.ONE * (PLAN - 1))
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				var p := (Vector2(x, y) + Vector2.ONE * 0.5) * step - span
				var q: Vector2 = (p - r.get_center()).abs() - r.size / 2
				hazes[y * PLAN + x] = minf(hazes[y * PLAN + x], clampf(maxf(q.x, q.y) / 4.0 + 0.35, 0.0, 1.0))
	var bytes := PackedByteArray()
	bytes.resize(PLAN * PLAN * 3)
	for k in PLAN * PLAN:
		bytes[k * 3] = int(ways[k] / 8.0 * 255.0)
		bytes[k * 3 + 1] = int(hazes[k] * 255.0)
		bytes[k * 3 + 2] = int(paved[k] / 8.0 * 255.0)
	var img := Image.create_from_data(PLAN, PLAN, false, Image.FORMAT_RGB8, bytes)
	earth = matter("sol", {"grass_skin": picture("herbe"), "grass_relief": picture("herbe_relief"), "dirt_skin": picture("terre"), "dirt_relief": picture("terre_relief"), "stone_skin": picture("paves"), "stone_relief": picture("paves_relief"), "stone": w.tone("floor"),
		"lush": 1.0 if w.TONES[w.map.tone].get("touffes", 0.62) < 1.0 else 0.15,
		"plan": ImageTexture.create_from_image(img), "span": span, "grass0": w.tone("grass0"), "grass1": w.tone("grass1"), "road": w.tone("road"), "haze": w.tone("mist"), "snow": snow()})
	return earth


## Touffes d'herbe, loin des chemins et des constructions. Trop courtes pour cacher quelqu'un.
func grass(root: Node3D) -> void:
	var t: Dictionary = w.TONES[w.map.tone]
	var gap: float = t.get("touffes", 0.62)
	var tall: float = t.get("brins", 0.42)
	var rng := RandomNumberGenerator.new()
	rng.seed = w.map.seed
	var lots := {}
	var h: Vector2 = w.map.half
	var z := -h.y
	while z < h.y:
		var x := -h.x
		while x < h.x:
			var p := Vector2(x + rng.randf() * gap, z + rng.randf() * gap)
			x += gap
			var c := _cell(p).clamp(Vector2i.ZERO, Vector2i.ONE * (PLAN - 1))
			var k := c.y * PLAN + c.x
			if taken[k] == 1 or ways[k] < 3.6 or (ways[k] < 5.0 and rng.randf() < 0.5):
				continue
			var key := Vector2i((p / 20.0).floor())
			if not lots.has(key):
				lots[key] = PackedFloat32Array()
			var a := rng.randf() * TAU
			var s := tall * rng.randf_range(0.6, 1.25)
			var wide := s * rng.randf_range(0.9, 1.3)
			var ca := cos(a) * wide
			var sa := sin(a) * wide
			lots[key].append_array([ca, 0.0, sa, p.x, 0.0, s, 0.0, 0.0, -sa, 0.0, ca, p.y])
		z += gap
	var skin := matter("herbe", {"grass0": w.tone("grass0"), "grass1": w.tone("grass1")})
	var tuft := _tuft()
	for key in lots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tuft
		mm.instance_count = lots[key].size() / 12
		mm.buffer = lots[key]
		var i := MultiMeshInstance3D.new()
		i.multimesh = mm
		i.material_override = skin
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i.visibility_range_end = 58.0
		i.add_to_group("herbe")
		root.add_child(i)


func _tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 6:
		var a := k * 2.4
		var o := Vector3(cos(a), 0, sin(a)) * (0.12 + 0.09 * k)
		var dir := Vector3(cos(a + 1.2), 0, sin(a + 1.2)) * 0.085
		var lean := Vector3(cos(a), 0, sin(a)) * (0.12 + 0.05 * (k % 3))
		var high := 0.65 + 0.35 * fmod(k * 0.618, 1.0)
		var m0 := o + lean * 0.35 + Vector3.UP * high * 0.55
		for v in [o - dir, o + dir, m0 + dir * 0.7, o - dir, m0 + dir * 0.7, m0 - dir * 0.7, m0 - dir * 0.7, m0 + dir * 0.7, o + lean + Vector3.UP * high]:
			st.add_vertex(v)
	return st.commit()


# ============================== rochers et arbres =============================
static var shapes := {}


static func _facet(g: Array, a: Vector3, b: Vector3, c: Vector3, col: Color, n := Vector3.ZERO) -> void:
	if n == Vector3.ZERO:
		n = (c - a).cross(b - a).normalized()
	for v in [a, b, c]:
		g[0].append(v)
		g[1].append(n)
		g[2].append(col)


static func _commit(g: Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = g[0]
	a[Mesh.ARRAY_NORMAL] = g[1]
	a[Mesh.ARRAY_COLOR] = g[2]
	var side := PackedFloat32Array()
	side.resize(g[0].size() * 4)
	for i in g[0].size():
		side[i * 4] = 1.0
		side[i * 4 + 3] = 1.0
	a[Mesh.ARRAY_TANGENT] = side
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Rocher taillé en strates, de rayon 1 et de haut 1 ; ses épaules dépassent un peu.
static func rock_shape(v: int) -> ArrayMesh:
	var id := "roc%d" % v
	if shapes.has(id):
		return shapes[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + v
	var g := [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
	var col := Color(1, 1, 1, ROCHE / 8.0)
	for part in [[Vector3.ZERO, 1.04, 1.0, 13], [Vector3(0.38, 0, 0.12), 0.56, 1.2, 9], [Vector3(-0.3, 0, 0.36), 0.5, 1.1, 8], [Vector3(-0.2, 0, -0.5), 0.6, 0.72, 8]]:
		var seg: int = part[3]
		var rows := []
		var hs := [0.0, 0.2, 0.24, 0.5, 0.55, 0.8, 0.84, 1.0]
		var rs := [1.05, 0.98, 0.9, 0.9, 0.8, 0.78, 0.68, 0.64]
		var dent := []
		for s in seg:
			dent.append(rng.randf_range(0.86, 1.12))
		for r in hs.size():
			var ring := []
			for s in seg:
				var a: float = TAU * (s + 0.25 * sin(s * 5.0 + v)) / seg
				var k: float = part[1] * rs[r] * dent[s] * rng.randf_range(0.96, 1.04)
				ring.append(part[0] + Vector3(cos(a) * k, part[2] * (hs[r] + (rng.randf_range(-0.025, 0.025) if r > 0 else 0.0)), sin(a) * k))
			rows.append(ring)
		for r in hs.size() - 1:
			for s in seg:
				var e := (s + 1) % seg
				_facet(g, rows[r][s], rows[r][e], rows[r + 1][e], col)
				_facet(g, rows[r][s], rows[r + 1][e], rows[r + 1][s], col)
		var tip: Vector3 = part[0] + Vector3.UP * part[2] * 1.03
		for s in seg:
			_facet(g, rows[-1][s], rows[-1][(s + 1) % seg], tip, col)
	shapes[id] = _commit(g)
	return shapes[id]


## Arbre de haut 1. « pin » : jupes de branches en étoile ; « rond » et « parasol » : masses de feuilles.
static func tree_shape(sort: String, v: int) -> ArrayMesh:
	var id := sort + str(v)
	if shapes.has(id):
		return shapes[id]
	if sort == "palmier":
		shapes[id] = _palm(v)
		return shapes[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = 90 + v
	var g := [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
	var bark := Color(0.34, 0.23, 0.19, 1.0)
	var lean := Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05))
	var top := 0.62 if sort == "pin" else 0.7
	for s in (0 if sort == "couronne" else 7):     # tronc évasé au pied
		var a0 := TAU * s / 7.0
		var a1 := TAU * (s + 1) / 7.0
		var pts := []
		for q in [[0.0, 0.052], [0.07, 0.03], [top, 0.016]]:
			for a in [a0, a1]:
				pts.append(Vector3(cos(a) * q[1], q[0], sin(a) * q[1]) + lean * q[0])
		for r in 2:
			_facet(g, pts[r * 2], pts[r * 2 + 1], pts[r * 2 + 3], bark)
			_facet(g, pts[r * 2], pts[r * 2 + 3], pts[r * 2 + 2], bark)
	if sort == "pin":
		for k in 6:
			var t := k / 5.0
			var y := lerpf(0.2, 0.8, t)
			var r := lerpf(0.235, 0.075, t) * rng.randf_range(0.92, 1.08)
			var tip := lean * (y + 0.2) + Vector3.UP * (y + lerpf(0.24, 0.2, t))
			var n := 14
			var ring := []
			for s in n:
				var a := TAU * (s + 0.5 * (k % 2)) / n
				var far := r * ((1.0 if s % 2 == 0 else 0.66) * rng.randf_range(0.9, 1.1))
				ring.append(lean * y + Vector3(cos(a) * far, y - (0.035 if s % 2 == 0 else 0.0), sin(a) * far))
			var light := lerpf(0.62, 1.0, t)
			for s in n:
				var a: Vector3 = ring[s]
				var b: Vector3 = ring[(s + 1) % n]
				var out := ((a + b) / 2 - lean * y)
				_facet(g, a, b, tip, Color(light, light, light, 0.0), (Vector3(out.x, 0, out.z).normalized() + Vector3.UP * 0.55 + (tip - a).cross(b - a).normalized() * 0.4).normalized())
				_facet(g, b, a, lean * y + Vector3.UP * (y + 0.05), Color(light * 0.45, light * 0.45, light * 0.45, 0.0), Vector3.DOWN)
	else:
		var blobs := [[Vector3(0, 0.74, 0), 0.2], [Vector3(0.15, 0.62, 0.05), 0.155], [Vector3(-0.13, 0.64, 0.1), 0.16], [Vector3(0.0, 0.6, -0.16), 0.16], [Vector3(-0.06, 0.86, -0.02), 0.13], [Vector3(0.09, 0.82, 0.08), 0.12]]
		if sort in ["parasol", "couronne"]:
			blobs = [[Vector3(0, 0.84, 0), 0.27], [Vector3(0.22, 0.78, 0.06), 0.2], [Vector3(-0.2, 0.8, 0.12), 0.2], [Vector3(0.02, 0.77, -0.22), 0.2]]
		var ball := SphereMesh.new()
		ball.radial_segments = 11
		ball.rings = 6
		ball.radius = 1.0
		ball.height = 2.0
		var a := ball.get_mesh_arrays()
		for q in blobs:
			var pts := PackedVector3Array()
			for p in a[Mesh.ARRAY_VERTEX]:
				var bump := 1.0 + 0.16 * sin(p.x * 5.0 + q[1] * 50.0 + v) * sin(p.y * 6.0 + v * 2.0) * cos(p.z * 5.0)
				pts.append(q[0] + lean + p * q[1] * bump * Vector3(1, 0.88 if sort == "rond" else 0.45, 1))
			for i in range(0, a[Mesh.ARRAY_INDEX].size(), 3):
				for k in 3:
					var j: int = a[Mesh.ARRAY_INDEX][i + k]
					var p: Vector3 = pts[j]
					var light := clampf(0.5 + (p.y - 0.5) * 1.25, 0.4, 1.0)
					g[0].append(p)
					g[1].append((a[Mesh.ARRAY_NORMAL][j] + Vector3.UP * 0.25).normalized())
					g[2].append(Color(light, light, light, 0.0))
	shapes[id] = _commit(g)
	return shapes[id]


## Palmier de haut 1 : stipe courbé et annelé, une couronne de palmes retombantes.
static func _palm(v: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + v
	var g := [PackedVector3Array(), PackedVector3Array(), PackedColorArray()]
	var bend := Vector3(cos(v * 2.1), 0, sin(v * 2.1)) * rng.randf_range(0.08, 0.17)
	var mid := func(t: float) -> Vector3: return Vector3.UP * t * 0.8 + bend * t * t
	for r in 8:
		var a0: Vector3 = mid.call(r / 8.0)
		var a1: Vector3 = mid.call((r + 1) / 8.0)
		var r0 := lerpf(0.032, 0.016, r / 8.0) * (1.5 if r == 0 else 1.0)
		var r1 := lerpf(0.032, 0.016, (r + 1) / 8.0) * 1.25      # bourrelet de chaque anneau
		var bark := Color(0.5, 0.38, 0.27, 1.0).darkened(0.14 * (r % 2))
		for s in 7:
			var d0 := Vector3(cos(TAU * s / 7.0), 0, sin(TAU * s / 7.0))
			var d1 := Vector3(cos(TAU * (s + 1) / 7.0), 0, sin(TAU * (s + 1) / 7.0))
			_facet(g, a0 + d0 * r0, a0 + d1 * r0, a1 + d1 * r1, bark, (d0 + d1).normalized())
			_facet(g, a0 + d0 * r0, a1 + d1 * r1, a1 + d0 * r1, bark, (d0 + d1).normalized())
	var head: Vector3 = mid.call(1.0)
	for k in 13:
		var a := TAU * k / 13.0 * 2.0 + rng.randf() * 0.3
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var rise := lerpf(0.16, -0.02, k / 13.0)
		var long := rng.randf_range(0.27, 0.34)
		var last := head
		var wide := 0.012
		for s in 5:
			var t := (s + 1) / 5.0
			var here := head + out * long * t + Vector3.UP * (rise * sin(t * 2.2) - 0.2 * t * t)
			var w1: float = [0.045, 0.06, 0.055, 0.036, 0.004][s]
			var light := lerpf(0.55, 1.0, t)
			for e in [-1.0, 1.0]:     # deux pans repliés vers le bas
				var a0: Vector3 = last + side * wide * e + Vector3.DOWN * wide * 0.45
				var a1: Vector3 = here + side * w1 * e + Vector3.DOWN * w1 * 0.45
				var n: Vector3 = (Vector3.UP + side * e * 0.5 + out * 0.2).normalized()
				for tri in [[last, a0, a1], [last, a1, here]]:
					_facet(g, tri[0], tri[1], tri[2], Color(light, light, light, 0.0), n)
					_facet(g, tri[0], tri[2], tri[1], Color(light, light, light, 0.0) * Color(0.7, 0.7, 0.7, 1), n)
			last = here
			wide = w1
	for k in 4:               # noix
		var q := head + Vector3(cos(k * 1.6), -0.6, sin(k * 1.6)) * 0.028
		for s in 4:
			var d0 := Vector3(cos(s * PI / 2), 0, sin(s * PI / 2)) * 0.016
			var d1 := Vector3(cos((s + 1) * PI / 2), 0, sin((s + 1) * PI / 2)) * 0.016
			_facet(g, q + d0, q + d1, q + Vector3.DOWN * 0.02, Color(0.4, 0.26, 0.16, 1), (d0 + d1).normalized())
			_facet(g, q + d0, q + d1, q + Vector3.UP * 0.02, Color(0.4, 0.26, 0.16, 1), (d0 + d1).normalized())
	return _commit(g)


func rock(p: Vector3, r: float, h: float, shade: float, spin: float) -> void:
	var step := roundi(shade * 3)
	if h < r * 2.1:           # rocher sculpté ; les plus élancés gardent la forme en strates
		var i := piece(w.ground, "rocher", p, Vector3(r * 2.1, h * 1.04, r * 2.1), spin, w.tone("rock0").lerp(w.tone("rock1"), step / 3.0))
		_claim(i.mesh, i.transform)
		return
	if not woods.has("roc%d" % step):
		woods["roc%d" % step] = matter("decor", {"moss": w.tone("moss"), "snow": snow(), "tint": w.tone("rock0").lerp(w.tone("rock1"), step / 3.0)})
	_plant(rock_shape(absi(int(spin * 100)) % 4), p, Vector3(r, h, r), spin, woods["roc%d" % step])
	var i: MeshInstance3D = w.ground.get_child(-1)
	_claim(i.mesh, i.transform)


func tree(p: Vector3, h: float, shade: float) -> void:
	var step := roundi(shade * 4)
	if not woods.has(step):
		woods[step] = matter("feuille", {"tint": w.tone("tree0").lerp(w.tone("tree1"), step / 4.0), "snow": snow()})
	var pick := absi(int(shade * 1000.0))
	var sorts: Array = w.TONES[w.map.tone].get("arbres", ["pin"])
	var s := 2.2 + h
	if sorts[pick % sorts.size()] == "pin":      # sapin sculpté, teinté comme les arbres de la carte
		piece(w.ground, "sapin", p, Vector3(s * 0.72, s, s * 0.68), shade * 50.0, w.tone("tree0").lerp(w.tone("tree1"), step / 4.0))
		return
	_plant(tree_shape(sorts[pick % sorts.size()], pick % 3), p, Vector3.ONE * s, shade * 50.0, woods[step])


## Masse de feuillage sans tronc, pour les arbres géants ; « p » est son milieu.
func crown(p: Vector3, size: float, shade: float) -> void:
	var step := roundi(shade * 4)
	if not woods.has(step):
		woods[step] = matter("feuille", {"tint": w.tone("tree0").lerp(w.tone("tree1"), step / 4.0), "snow": snow()})
	_plant(tree_shape("couronne", step % 3), p - Vector3.UP * 0.8 * size, Vector3.ONE * size, shade * 50.0, woods[step])


func _plant(m: Mesh, p: Vector3, s: Vector3, spin: float, k: Material) -> void:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = k
	i.transform = Transform3D(Basis(Vector3.UP, spin) * Basis.from_scale(s), p)
	w.ground.add_child(i)
