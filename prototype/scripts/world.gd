extends Node3D
## Construit la carte décrite par un fichier de res://cartes/ (voir cartes/LISEZMOI.md), et les formes 3D simples.

const D := preload("res://scripts/data.gd")
const Kit := preload("res://scripts/kit.gd")
const Rendu := preload("res://scripts/rendu.gd")

## Couleurs d'une carte, choisies par « ambiance » dans son fichier.
const TONES := {
	"automne": {"arbres": ["rond", "pin", "rond"], "grass0": "5d6f45", "grass1": "97935a", "road": "a78c68", "mist": "53664f", "moss": "6f7d4a", "rock0": "8a7468", "rock1": "a38a72",
		"tree0": "4f6b4a", "tree1": "a8763f", "hill": "b5776a", "roof": "8c4a3c", "sky": "c96f66", "horizon": "fbd9ae", "below": "6b3a3f",
		"fog": "f2bfa0", "sun": "ffe0b8", "sun_power": 1.3, "wall": "9a8378", "cap": "8f5a5c", "floor": "a3948a", "mist_glow": "000000", "sun_turn": Vector3(-38, 35, 0), "snow": false},
	"neige": {"arbres": ["pin"], "touffes": 1.5, "brins": 0.3, "grass0": "7f93ad", "grass1": "bccadb", "road": "747a8c", "mist": "6c7f98", "moss": "dde8f4", "rock0": "5a6478", "rock1": "78839a",
		"tree0": "2f4d55", "tree1": "4d6a72", "hill": "8497b8", "roof": "cfdcea", "sky": "2c3a66", "horizon": "b9a6c9", "below": "39436a",
		"fog": "9fb0d4", "sun": "ffd2c0", "sun_power": 1.0, "wall": "7d8698", "cap": "5f6880", "floor": "8a90a0", "mist_glow": "3c4860", "sun_turn": Vector3(-30, -140, 0), "snow": true},
	"cendre": {"ambiant": 1.4, "touffes": 1.7, "brins": 0.3, "grass0": "4a4247", "grass1": "75686a", "road": "8d7a72", "mist": "5c5458", "moss": "50474c", "rock0": "3d363e", "rock1": "5a4d52",
		"tree0": "2e2629", "tree1": "4a3a38", "hill": "4d4350", "roof": "5c3a36", "sky": "1f3a40", "horizon": "e8a25c", "below": "2a2228",
		"fog": "b98a6c", "sun": "ffd9a8", "sun_power": 1.25, "wall": "6d6068", "cap": "4c4048", "floor": "84757a", "mist_glow": "3a3030",
		"sun_turn": Vector3(-42, 60, 0), "snow": false, "burnt": true},
	"obsidienne": {"ambiant": 3.8, "touffes": 1.9, "brins": 0.3, "grass0": "4a4247", "grass1": "75686a", "road": "8d7a72", "mist": "5c5458", "moss": "50474c", "rock0": "3d363e", "rock1": "5a4d52",
		"tree0": "2e2629", "tree1": "4a3a38", "hill": "4d4350", "roof": "5a1f24", "sky": "1f3a40", "horizon": "e8a25c", "below": "2a2228",
		"fog": "b98a6c", "sun": "ffd9a8", "sun_power": 1.25, "wall": "2b3147", "cap": "1d2131", "floor": "3a3b4a", "mist_glow": "3a3030",
		"sun_turn": Vector3(-42, 60, 0), "snow": false, "burnt": true},
	"cote": {"arbres": ["parasol"], "touffes": 0.9, "grass0": "7f8650", "grass1": "c2aa76", "road": "967b5a", "mist": "8f9a86", "moss": "a3a65e", "rock0": "94877a", "rock1": "bcae98",
		"tree0": "47663a", "tree1": "71853f", "hill": "93a9a6", "roof": "b4553d", "sky": "2f5f98", "horizon": "eed9ba", "below": "2b5a66",
		"fog": "cfd6cf", "sun": "ffe9c4", "sun_power": 1.1, "wall": "d6c8b0", "cap": "a35c40", "floor": "93795a", "mist_glow": "000000",
		"sun_turn": Vector3(-48, 25, 0), "snow": false, "sea": true, "house": "ede4d4"},
	"ete": {"arbres": ["rond", "pin"], "grass0": "5f7f3e", "grass1": "8fa14e", "road": "a98c62", "mist": "5f7a58", "moss": "7d9448", "rock0": "86807a", "rock1": "a9a294",
		"tree0": "3f6b38", "tree1": "6b8a3c", "hill": "7f9a78", "roof": "6b4a58", "sky": "3f74b8", "horizon": "f0e3c4", "below": "4a5a44",
		"fog": "cdd8c8", "sun": "fff0d2", "sun_power": 1.25, "wall": "b0a690", "cap": "7d6f66", "floor": "a39a86", "mist_glow": "000000",
		"sun_turn": Vector3(-46, 40, 0), "snow": false, "house": "e6d8ba"},
	"ble": {"arbres": ["rond"], "brins": 0.5, "grass0": "8a7c3c", "grass1": "bfa352", "road": "8f6f4a", "mist": "8a8458", "moss": "9c9448", "rock0": "8a7560", "rock1": "b09a78",
		"tree0": "6f7a34", "tree1": "b0803a", "hill": "b59a5c", "roof": "7a3f34", "sky": "6a8fc0", "horizon": "ffe0a8", "below": "6b5a3a",
		"fog": "f0d8a8", "sun": "ffdca0", "sun_power": 1.3, "wall": "b59f84", "cap": "7a5a48", "floor": "a08c70", "mist_glow": "000000",
		"sun_turn": Vector3(-30, 60, 0), "snow": false, "house": "ecdcb8"},
	"marais": {"arbres": ["rond", "pin"], "brins": 0.5, "grass0": "3f5244", "grass1": "66745a", "road": "6f6552", "mist": "4a5c54", "moss": "556b45", "rock0": "5a5f5c", "rock1": "7a7f76",
		"tree0": "2f4638", "tree1": "55603c", "hill": "5a7068", "roof": "4a4a5c", "sky": "5a7474", "horizon": "cfd6b8", "below": "34443e",
		"fog": "a9bcae", "sun": "e8f0d0", "sun_power": 0.95, "wall": "8a8f86", "cap": "5c625f", "floor": "7a7c70", "mist_glow": "1c2a26",
		"sun_turn": Vector3(-40, -35, 0), "snow": false, "house": "b8b49c"},
	"ardoise": {"arbres": ["rond", "pin"], "touffes": 0.75, "grass0": "5c6658", "grass1": "87866c", "road": "857a6e", "mist": "6a7470", "moss": "707a58", "rock0": "6a6a74", "rock1": "8c8a90",
		"tree0": "3f5c4a", "tree1": "7a7a44", "hill": "7f869c", "roof": "46506e", "sky": "4f6494", "horizon": "f2cfae", "below": "4a4a5c",
		"fog": "cbbfc0", "sun": "ffdcb8", "sun_power": 1.15, "wall": "a89c94", "cap": "66606c", "floor": "8f8580", "mist_glow": "000000",
		"sun_turn": Vector3(-34, -60, 0), "snow": false, "house": "d8c6ae"},
	"canyon": {"arbres": ["parasol", "rond"], "touffes": 1.6, "brins": 0.34, "grass0": "9a5f3c", "grass1": "c08552", "road": "7a5440", "mist": "94705a", "moss": "8a7a44", "rock0": "8c4a34", "rock1": "b8704a",
		"tree0": "6a6a34", "tree1": "94803c", "hill": "a85f48", "roof": "5c4a44", "sky": "3f7fa0", "horizon": "ffd9a0", "below": "6b3a2c",
		"fog": "e8b48c", "sun": "ffe2b0", "sun_power": 1.25, "wall": "a87c5c", "cap": "6f4a3c", "floor": "94705a", "mist_glow": "000000",
		"sun_turn": Vector3(-50, 20, 0), "snow": false, "house": "c9a27c"},
	"nuit": {"ambiant": 1.3, "arbres": ["pin"], "touffes": 0.8, "etoiles": 0.9, "nuages": 0.4, "grass0": "5b6672", "grass1": "87929a", "road": "8a8290", "mist": "4a5678", "moss": "4a6470", "rock0": "5c5f70", "rock1": "7d8092",
		"tree0": "3a5048", "tree1": "5f6a58", "hill": "3a4470", "roof": "3c3458", "sky": "20264e", "horizon": "9a94b8", "below": "343a5a",
		"fog": "6f7aa0", "sun": "dfe6ff", "sun_power": 1.7, "wall": "a3a4b4", "cap": "6a6880", "floor": "9090a2", "mist_glow": "2c3860",
		"sun_turn": Vector3(-44, 130, 0), "snow": false, "house": "8c88a4"},
	"desert": {"arbres": ["palmier"], "foret": 30, "touffes": 2.2, "brins": 0.4, "grass0": "c9a062", "grass1": "e0bf84", "road": "b08a58", "mist": "a98f66", "moss": "c8a86c", "rock0": "a86a44", "rock1": "cc9462",
		"tree0": "5c7434", "tree1": "8a8f3e", "hill": "d9ad72", "roof": "3f7f88", "sky": "2f78b8", "horizon": "fbe6bc", "below": "8a6238",
		"fog": "ecc98e", "sun": "fff0cc", "sun_power": 1.2, "wall": "cfa878", "cap": "9a6a48", "floor": "c0a27a", "mist_glow": "000000",
		"sun_turn": Vector3(-52, 30, 0), "snow": false, "house": "ead2a6"},
	"couchant": {"arbres": ["palmier"], "foret": 24, "touffes": 2.4, "brins": 0.36, "grass0": "b8814e", "grass1": "d8a468", "road": "8f6444", "mist": "92705c", "moss": "b08a50", "rock0": "8a4c3c", "rock1": "b87450",
		"tree0": "586034", "tree1": "85803c", "hill": "b97658", "roof": "2f6a7a", "sky": "4a4a8c", "horizon": "ffb070", "below": "6a3a34",
		"fog": "e89c6c", "sun": "ffd2a4", "sun_power": 1.4, "wall": "c9965e", "cap": "8a5a3c", "floor": "b08a62", "mist_glow": "000000",
		"sun_turn": Vector3(-26, -50, 0), "snow": false, "house": "e0bd8c"},
	"jungle": {"arbres": ["palmier", "rond", "rond"], "foret": 200, "touffes": 0.5, "brins": 0.6, "grass0": "2f5a30", "grass1": "5a8638", "road": "7d6646", "mist": "3f6450", "moss": "4f7f34", "rock0": "5c6258", "rock1": "7c8270",
		"tree0": "245a30", "tree1": "5c8a30", "hill": "4a7a54", "roof": "5c6a3c", "sky": "4a94a0", "horizon": "e6edc4", "below": "2c4a34",
		"fog": "b4d0a8", "sun": "fff2c0", "sun_power": 1.25, "wall": "8c9282", "cap": "5f6a58", "floor": "7f8470", "mist_glow": "16261c",
		"sun_turn": Vector3(-56, -25, 0), "snow": false, "house": "c4b48a"},
	"sources": {"arbres": ["parasol", "pin"], "touffes": 1.3, "brins": 0.36, "grass0": "a9aa88", "grass1": "e2ddc4", "road": "c8b898", "mist": "a8bcb4", "moss": "d8d8bc", "rock0": "bdb4a2", "rock1": "e6dfcf",
		"tree0": "3f6a50", "tree1": "6c8a4c", "hill": "b9c8bc", "roof": "4a8a94", "sky": "3a86c0", "horizon": "f2f0dc", "below": "6a8a88",
		"fog": "d8e8e4", "sun": "fff2dc", "sun_power": 1.05, "wall": "d2c8b4", "cap": "9c9280", "floor": "c9bfa8", "mist_glow": "202828",
		"sun_turn": Vector3(-44, 55, 0), "snow": false, "house": "eee6d4"},
	"recif": {"arbres": ["palmier"], "touffes": 1.8, "brins": 0.4, "grass0": "d0b47e", "grass1": "ead6a8", "road": "bd9c6c", "mist": "a3b09a", "moss": "b4b070", "rock0": "8a8078", "rock1": "b8ab9a",
		"tree0": "4c7a34", "tree1": "7f9440", "hill": "7fae9c", "roof": "b4553d", "sky": "2470b4", "horizon": "e4f2e8", "below": "2b6a70",
		"fog": "cfe6e0", "sun": "fff4d8", "sun_power": 1.15, "wall": "cdbfa4", "cap": "8f7a62", "floor": "b09a74", "mist_glow": "000000",
		"sun_turn": Vector3(-50, -40, 0), "snow": false, "sea": true, "house": "e8dcc0"},
}

var headless := DisplayServer.get_name() == "headless"
var ring_mats: Array = []
var flag_mats: Array = []
var swell: ShaderMaterial     # eau du canal et de la mer
var water: Array = []         # surfaces qui montent et descendent
var hazes: Array = []         # nappes de brume de la carte
var map := {}                 # carte en cours : bases, points, voies, patrouilles… en Vector3
var env: Environment
var looks                     # matières et herbe (rendu.gd) ; rien sur le serveur
var sun: DirectionalLight3D
var kit                       # bâtiments (kit.gd)
var ground: Node3D            # tout le décor ; remplacé quand la carte change


func tone(k: String) -> Color:
	return Color(TONES[map.tone][k])


func mat(c: Color, glow := false) -> StandardMaterial3D:
	var k := StandardMaterial3D.new()
	k.albedo_color = c
	k.roughness = 0.9
	if c.a < 1.0:
		k.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow:
		k.emission_enabled = true
		k.emission = Color(c.r, c.g, c.b)
		k.emission_energy_multiplier = 0.8
	return k


func _mesh(parent: Node, shape: Mesh, p: Vector3, c: Color, glow: bool) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = shape
	i.material_override = mat(c, glow)
	i.position = p
	parent.add_child(i)
	return i


func box(parent: Node, s: Vector3, p: Vector3, c: Color, glow := false) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = s
	return _mesh(parent, b, p, c, glow)


func ball(parent: Node, r: float, p: Vector3, c: Color, glow := false) -> MeshInstance3D:
	var b := SphereMesh.new()
	b.radius = r
	b.height = r * 2
	b.radial_segments = 20
	b.rings = 10
	return _mesh(parent, b, p, c, glow)


func cone(parent: Node, top: float, bottom: float, h: float, p: Vector3, c: Color) -> MeshInstance3D:
	var b := CylinderMesh.new()
	b.top_radius = top
	b.bottom_radius = bottom
	b.height = h
	b.radial_segments = 14
	return _mesh(parent, b, p, c, false)


func _body(shape: Shape3D, p: Vector3, rot := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var cs := CollisionShape3D.new()
	cs.shape = shape
	b.add_child(cs)
	b.position = p
	b.rotation.y = rot
	ground.add_child(b)
	return b


func solid(s: Vector3, p: Vector3, c: Color, rot := 0.0) -> StaticBody3D:
	var sh := BoxShape3D.new()
	sh.size = s
	var b := _body(sh, p, rot)
	box(b, s, Vector3.ZERO, c)
	return b


func mist(p: Vector3, size: Vector3, density: float, shape: RenderingServer.FogVolumeShape, parent: Node = self) -> FogVolume:
	var v := FogVolume.new()
	var k := FogMaterial.new()
	k.density = density
	k.albedo = Color("cfe6e6")
	k.edge_fade = 0.35
	k.emission = tone("mist_glow")
	v.material = k
	v.shape = shape
	v.size = size
	parent.add_child(v)
	v.position = p
	return v


# ============================== lecture d'une carte ===========================
## Cartes proposées aux joueurs : identifiant -> nom. Celles marquées « essai » sont pour les tests.
static func all_maps() -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at("res://cartes"):
		if f.ends_with(".json"):
			var d = JSON.parse_string(FileAccess.get_file_as_string("res://cartes/" + f))
			if d is Dictionary and not d.get("essai", false):
				out[f.get_basename()] = "%s (%d point%s)" % [d.nom, d.points.size(), "s" if d.points.size() > 1 else ""]
	return out


static func at(a: Array, y := 0.0) -> Vector3:
	return Vector3(a[0], y, a[1])


static func line(l: Array) -> Array:
	return l.map(func(a): return at(a))


static func read_map(id: String) -> Dictionary:
	var f := "res://cartes/%s.json" % id
	if not id.is_valid_filename() or not FileAccess.file_exists(f):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(f))
	if not d is Dictionary:
		printerr("Carte illisible : ", f)
		return {}
	var things := []
	for o in d.obstacles:
		things.append(o)
		if o.get("miroir", false):       # jumeau à l'opposé, pour que les deux camps soient à égalité
			var t: Dictionary = o.duplicate()
			t.pos = [-o.pos[0], -o.pos[1]]
			t.angle = o.get("angle", 0.0) + 180.0
			if o.has("camp"):
				t.camp = 1 - int(o.camp)
			things.append(t)
	return {"id": id, "name": d.nom, "about": d.get("resume", ""), "tone": d.get("ambiance", "automne"), "half": Vector2(d.demi_taille[0], d.demi_taille[1]), "seed": int(d.graine),
		"defender": int(d.defenseur), "capture": float(d.capture), "bases": line(d.bases), "towers": d.get("tours_base", true),
		"points": d.points.map(func(p): return {"name": p.nom, "pos": at(p.pos, p.get("etage", 0.0)), "style": p.style, "r": float(p.get("rayon", D.BASTION_R)),
			"ways": p.get("acces", []).map(line)}),
		"mist": d.brume.map(func(b): return Rect2(b.centre[0] - b.taille[0] / 2.0, b.centre[1] - b.taille[1] / 2.0, b.taille[0], b.taille[1])),
		"lava": things.filter(func(o): return o.type == "lave").map(func(o): return Vector3(o.pos[0], o.rayon, o.pos[1])),   # y = rayon
		"water": things.filter(func(o): return o.type == "eau").map(func(o): return Rect2(o.pos[0] - o.taille[0] / 2.0, o.pos[1] - o.taille[2] / 2.0, o.taille[0], o.taille[2])),
		"tide": Vector2(d.maree.basse, d.maree.haute) if d.has("maree") else Vector2.ZERO,
		"pools": things.filter(func(o): return o.type == "bassin").map(func(o): return Vector3(o.pos[0], o.rayon, o.pos[1])),
		"baths": things.filter(func(o): return o.type == "bassin" and o.get("soin", false)).map(func(o): return Vector3(o.pos[0], o.rayon, o.pos[1])),
		"geysers": things.filter(func(o): return o.type == "geyser").map(func(o): return at(o.pos)),
		"storm": Vector2(d.tempete.calme, d.tempete.souffle) if d.has("tempete") else Vector2.ZERO,
		"lair": [at(d.taniere.pos), deg_to_rad(d.taniere.get("angle", 0.0))] if d.has("taniere") else [],     # milieu, direction
		"roads": d.chemins.map(line), "things": things,
		"lanes": d.voies.map(func(v): return {"path": line(v.points), "soldiers": int(v.soldats), "mages": int(v.mages),
			"heavies": int(v.lourds), "heavy_every": maxi(1, int(v.lourd_toutes_les))}),
		"patrols": d.patrouilles.map(func(p): return {"path": line(p.trajet), "count": int(p.nombre)})}


func in_mist_zone(p: Vector3) -> bool:
	for r in map.mist:
		if r.has_point(Vector2(p.x, p.z)):
			return true
	return false


func in_lava(p: Vector3) -> bool:
	if p.y > 0.5:             # on peut sauter par-dessus
		return false
	for l in map.lava:
		if Vector2(p.x - l.x, p.z - l.z).length() < l.y:
			return true
	return false


## Hauteur de l'eau, de 0 (basse) à 1 (haute) : basse, montée de 4 s, haute, descente de 4 s. Même calcul chez tous, d'après l'horloge du match.
func tide(t: float) -> float:
	if map.tide == Vector2.ZERO:       # rivière : toujours pleine
		return 0.0 if map.water.is_empty() else 1.0
	return _beat(map.tide, t)


## Tempête de sable, de 0 (calme) à 1 : au plus fort, on ne voit plus un ennemi au loin.
func storm(t: float) -> float:
	return 0.0 if map.storm == Vector2.ZERO else _beat(map.storm, t)


func _beat(c: Vector2, t: float) -> float:
	var k := fmod(t, c.x + c.y)
	return clampf((k - c.x) / 4.0, 0.0, 1.0) * clampf((c.x + c.y - k) / 4.0, 0.0, 1.0)


## Secondes avant que l'eau (ou le vent) ne change de sens, et vrai si elle va monter.
func next_tide(t: float, c: Vector2 = map.tide) -> Array:
	var k := fmod(t, c.x + c.y)
	return [c.x - k, true] if k < c.x else [c.x + c.y - 4.0 - k, false]


func _in_round(l: Array, p: Vector3) -> bool:
	if p.y > 0.5:
		return false
	for c in l:
		if Vector2(p.x - c.x, p.z - c.z).length() < c.y:
			return true
	return false


func in_bath(p: Vector3) -> bool:
	return _in_round(map.baths, p)


func on_geyser(p: Vector3) -> bool:
	if p.y > 0.6:
		return false
	for g in map.geysers:
		if Vector2(p.x - g.x, p.z - g.z).length() < D.GEYSER_R:
			return true
	return false


func in_water(p: Vector3, t: float) -> bool:
	if _in_round(map.pools, p):
		return true
	if map.water.is_empty() or tide(t) < 0.5 or (map.tide == Vector2.ZERO and p.y > 0.5):
		return false
	for r in map.water:
		if r.has_point(Vector2(p.x, p.z)):
			return true
	return false


func flow(t: float) -> void:
	for w in water:
		w.position.y = lerpf(-0.12, 0.16, tide(t))
	if map.storm != Vector2.ZERO:
		var s := storm(t)
		env.fog_density = lerpf(0.002, 0.06, s)
		env.fog_sky_affect = s
		for v in hazes:       # éclairée par le ciel, la brume ferait un trou bleu dans le sable
			v.material.density = 0.5 * (1.0 - s)
		env.fog_light_color = tone("fog").lerp(tone("grass0"), s * 0.6)


func inside(p: Vector3, margin := 4.0) -> bool:
	return absf(p.x) < map.half.x - margin and absf(p.z) < map.half.y - margin


# ============================== construction ==================================
func build_map(id: String) -> bool:
	var next := read_map(id)
	if next.is_empty():
		return false
	map = next
	if ground:
		remove_child(ground)
		ground.queue_free()
	ground = Node3D.new()
	add_child(ground)
	kit = Kit.new()
	kit.w = self
	looks = null
	if not headless:
		looks = Rendu.new()
		looks.w = self
	_light()
	ring_mats.clear()
	flag_mats.clear()
	water.clear()
	hazes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed
	var h: Vector2 = map.half
	var floor_ := solid(Vector3(h.x * 2 + 180, 1, h.y * 2 + 140), Vector3(0, -0.5, 0), Color("75814f"))
	if not headless:
		(floor_.get_child(1) as MeshInstance3D).material_override = looks.soil()
	for s in [-1, 1]:
		var long := BoxShape3D.new()
		long.size = Vector3(h.x * 2 + 2, 16, 1)
		_body(long, Vector3(0, 7, h.y * s))
		var wide := BoxShape3D.new()
		wide.size = Vector3(1, 16, h.y * 2 + 2)
		_body(wide, Vector3(h.x * s, 7, 0))
	for r in map.mist:
		var c: Vector2 = r.get_center()
		hazes.append(mist(Vector3(c.x, 1.6, c.y), Vector3(r.size.x + 2, 5.5, r.size.y + 2), 0.5, RenderingServer.FOG_VOLUME_SHAPE_BOX, ground))
	for t in 2:
		_base(map.bases[t], t)
	for p in map.points:
		_bastion(p)
	for o in map.things:
		_thing(o, rng)
	if not map.lair.is_empty():
		_den(map.lair[0], map.lair[1])
	if not headless:
		_horizon()
		looks.dress(ground)
		looks.grass(ground)
		looks.ways_dress(ground)
	flow(0.0)
	if not headless:
		preload("res://scripts/sfx.gd").ambience(self, map.tone)
	return true


## Marque une couleur comme de la pierre : rendu.gd y taille des blocs.
func _stone(c: Color) -> StandardMaterial3D:
	var k := mat(c)
	k.set_meta("pierre", true)
	return k


func _lava() -> ShaderMaterial:
	return Rendu.matter("lave")


func _sea() -> ShaderMaterial:
	if swell == null:
		swell = Rendu.matter("eau", {"half_map": map.half})
	return swell


## Coque de bateau, proue vers +X, posée sur y = 0. Sans collision.
func hull(parent: Node, s: Vector3, c: Color) -> void:
	var rows := []
	for i in 9:
		var t := i / 8.0
		var wide := s.z / 2 * (0.72 + 0.28 * sin(t * PI)) * sqrt(maxf(0.0, 1.0 - pow(t, 5.0)))
		var top := s.y * (0.62 + 0.38 * pow(absf(t * 2.0 - 0.9), 2.0))
		var keel := s.y * 0.45 * pow(t, 6.0)
		rows.append([Vector3((t - 0.5) * s.x, top, -wide), Vector3((t - 0.5) * s.x, s.y * 0.2 + keel, -wide * 0.72), Vector3((t - 0.5) * s.x, keel, 0),
			Vector3((t - 0.5) * s.x, s.y * 0.2 + keel, wide * 0.72), Vector3((t - 0.5) * s.x, top, wide)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quad := func(a: Vector3, b: Vector3, d: Vector3, e: Vector3):
		for v in [a, b, d, a, d, e]:
			st.add_vertex(v)
	for i in 8:
		for k in 4:
			quad.call(rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k])
	for k in 3:               # tableau arrière
		for v in [rows[0][0], rows[0][k + 2], rows[0][k + 1]]:
			st.add_vertex(v)
	st.generate_normals()
	var h := _mesh(parent, st.commit(), Vector3.ZERO, c, false)
	(h.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	box(parent, Vector3(s.x * 0.72, 0.08, s.z * 0.8), Vector3(-s.x * 0.08, s.y * 0.48, 0), Color("a3835c"))
	for i in 8:               # liston clair qui souligne le bord
		for k in [0, 4]:
			var a: Vector3 = rows[i][k]
			var b: Vector3 = rows[i + 1][k]
			var r := box(parent, Vector3(a.distance_to(b) + 0.06, 0.14, 0.14), (a + b) / 2, Color("efe3cc"))
			r.quaternion = Quaternion(Vector3.RIGHT, (b - a).normalized())


func _crate(parent: Node, p: Vector3, s: float, turn := 0.0) -> void:
	var b := box(parent, Vector3.ONE * s, p, Color("a37a4c"))
	b.rotation.y = turn
	for y in [-0.42, 0.42]:
		box(b, Vector3(s * 1.04, s * 0.14, s * 1.04), Vector3(0, y * s, 0), Color("7a5636"))


func _base(b: Vector3, t: int) -> void:
	cone(ground, 11, 11, 0.06, b + Vector3.UP * 0.03, tone("floor").lerp(D.TEAM_COLOR[t].darkened(0.3), 0.3))
	var tor := TorusMesh.new()     # cercle à la couleur du camp
	tor.inner_radius = 10.5
	tor.outer_radius = 11.0
	_mesh(ground, tor, b + Vector3.UP * 0.02, D.TEAM_COLOR[t], true)
	var out := b.normalized()
	# la boutique du camp : un étal au bord du disque, face au milieu de la base
	var stall: Vector3 = b + out.cross(Vector3.UP) * 9.4 + out * 1.5
	var stand := Node3D.new()
	stand.position = stall
	stand.rotation.y = atan2(b.x - stall.x, b.z - stall.z)
	ground.add_child(stand)
	kit.brick_body(stand, Vector3(3.9, 2.6, 2.0), Vector3(0, 1.3, 0))
	kit.brick_body(stand, Vector3(1.6, 1.0, 1.4), Vector3(-3.0, 0.5, 0.2))
	if not headless:
		looks.piece(stand, "etal", Vector3.ZERO, Vector3(4.6, 3.5, 2.9), 0.0, D.TEAM_COLOR[t])
		Rendu.thing(stand, "tonneaux", Vector3(-3.3, 0, 0.1), Vector3.ONE, 0.4)
	for z in [-1, 1]:
		if not map.towers:        # ces cartes habillent leurs bases elles-mêmes : il reste deux étendards
			var q: Vector3 = b + out.cross(Vector3.UP) * 9.0 * z - out * 5.0
			if not headless:
				Rendu.thing(ground, "etendard", q, Vector3.ONE * 1.4, atan2(out.x, out.z), D.TEAM_COLOR[t], {"hang": 4.66})
			continue
		var p: Vector3 = b + out * 8 + out.cross(Vector3.UP) * -13 * z
		solid(Vector3(3, 9, 3), p + Vector3.UP * 4.5, tone("wall"))
		if headless:
			continue
		looks.piece(ground, "tourelle", p + Vector3.UP * 6.2, Vector3(4.2, 6.6, 4.2), atan2(-out.x, -out.z))
		Rendu.thing(ground, "fanion", p + Vector3.UP * 12.4, Vector3.ONE * 2.2, 0.0, D.TEAM_COLOR[t], {"fly": 1.0})
		Rendu.thing(ground, "etendard", b + out.cross(Vector3.UP) * 9.6 * z - out * 6.0, Vector3.ONE * 1.2, atan2(out.x, out.z), D.TEAM_COLOR[t], {"hang": 4.66})
		for a in [0.0, PI / 2]:
			box(ground, Vector3(1.3, 3.4, 3.2), p + Vector3.UP * 4.2, D.TEAM_COLOR[t]).rotation.y = a


## Rocher. Le tronc de cône arrête les personnages, sa forme visible est dans rendu.gd.
func rock(p: Vector3, r: float, h: float, rng: RandomNumberGenerator, blocks := true) -> void:
	var shade := rng.randf()
	var spin := rng.randf() * TAU
	var m := CylinderMesh.new()
	m.top_radius = r * 0.62
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 7
	m.rings = 1
	if blocks:
		_body(m.create_convex_shape(), p + Vector3.UP * h / 2, spin)
	if headless:
		return
	looks.rock(p, r, h, shade, spin)


func tree(p: Vector3, h: float, shade: float, blocks := true) -> void:
	if blocks:
		var s := CylinderShape3D.new()
		s.radius = 0.5
		s.height = 4.0
		_body(s, p + Vector3.UP * 2)
	if headless:
		return
	if TONES[map.tone].get("burnt", false):   # arbre calciné : un tronc et des branches nues
		looks.piece(ground, "arbre_mort", p, Vector3(h * 0.95, h * 0.95, h * 0.55), shade * 40.0, tone("tree0").lerp(tone("rock1"), 0.4 + shade * 0.4))
		return
	looks.tree(p, h, shade)


func _thing(o: Dictionary, rng: RandomNumberGenerator) -> void:
	var p := at(o.pos)
	var rot := deg_to_rad(o.get("angle", 0.0))
	var s := Vector3.ONE
	if o.has("taille"):
		s = Vector3(o.taille[0], o.taille[1], o.taille[2])
	if o.type in Kit.KINDS:
		kit.build(o)
		return
	match o.type:
		"bloc":
			solid(s, p + Vector3.UP * s.y / 2, Color(o.get("couleur", "#9a8378")), rot)
		"muret":
			var w := solid(s, p + Vector3.UP * s.y / 2, tone("wall"), rot)
			box(w, Vector3(s.x + 0.3, 0.22, s.z + 0.3), Vector3(0, s.y / 2, 0), tone("wall").lightened(0.2))
		"maison":
			var w := solid(s, p + Vector3.UP * s.y / 2, Color(TONES[map.tone].get("house", "c9b08e")), rot)
			if not headless:              # la maison modelée ; la boîte ne sert plus qu'à arrêter les gens
				w.get_child(1).free()
				Rendu.thing(w, "maison2" if s.y > 4.0 or int(absf(p.x * 7.0 + p.z * 3.0)) % 3 == 0 else "maison", Vector3(0, -s.y / 2, 0), Vector3(s.x / 6.0, s.y / 3.2, s.z / 5.0), PI, Color(TONES[map.tone].get("house", "c9b08e")), {"roof": tone("roof"), "snow": looks.snow()})
				return
			var roof := PrismMesh.new()
			roof.size = Vector3(s.z + 1.2, s.y * 0.8, s.x + 1.0)
			_mesh(w, roof, Vector3(0, s.y * 0.9, 0), tone("roof"), false).rotation.y = PI / 2
			for x in [-1, 1]:
				for z in [-1, 1]:
					box(w, Vector3(0.35, s.y, 0.35), Vector3(s.x / 2 * x, 0, s.z / 2 * z), Color("5c3a30"))
			box(w, Vector3(1.2, 2.1, 0.12), Vector3(0, 1.05 - s.y / 2, s.z / 2 + 0.03), Color("5c3a30"))
			for x in [-0.3, 0.3]:
				kit.window(w, Vector3(s.x * x, -0.55, s.z / 2 + 0.15), Vector3(1.25, 1.65, 0.42), 0.0)
		"rempart":
			var w := solid(s, p + Vector3.UP * s.y / 2, Color("7d8698"), rot)
			if not headless:
				(w.get_child(1) as MeshInstance3D).material_override = _stone(Color("8d97aa"))
			box(w, Vector3(s.x, 0.4, s.z + 0.8), Vector3(0, s.y / 2 - 0.2, 0), Color("5f6880"))
			var n := maxi(1, roundi(s.x / 3.3))
			for k in (0 if headless else n):
				for z in [-1, 1]:
					looks.piece(w, "creneau", Vector3((k + 0.5) * s.x / n - s.x / 2, s.y / 2 - 1.02, (s.z / 2 - 0.25) * z), Vector3(s.x / n, 2.6, 1.2), 0.0 if z > 0 else PI)
		"eau":                # canal : lit de vase, bords de pierre côté ponts, et l'eau qui monte (flow)
			box(ground, Vector3(s.x + 1.6, 0.03, s.z), p + Vector3.UP * 0.02, Color("cdb98c"))
			box(ground, Vector3(s.x, 0.03, s.z), p + Vector3.UP * 0.035, Color("7f7558"))
			for z in [-1, 1]:
				if absf(p.z + s.z / 2 * z) < map.half.y - 1.0:
					solid(Vector3(s.x + 1.0, 0.45, 0.5), p + Vector3(0, 0.225, (s.z / 2 + 0.25) * z), tone("wall"))
					for x in [-1, 1]:
						cone(ground, 0.22, 0.28, 1.1, p + Vector3(s.x / 2 * x, 0.55, (s.z / 2 + 0.25) * z), Color("5c4034"))
			if headless:
				return
			for k in 5:       # flaques et algues, visibles quand l'eau est basse
				var q := p + Vector3(rng.randf_range(-0.4, 0.4) * s.x, 0.055, rng.randf_range(-0.42, 0.42) * s.z)
				var pool := cone(ground, 1.0, 1.0, 0.01, q, Color("5d7f7c"))
				pool.scale = Vector3(rng.randf_range(1.0, 2.2), 1, rng.randf_range(0.7, 1.5))
				pool.material_override.roughness = 0.1
				ball(ground, 0.35, q + Vector3(2.0, 0, 0.6), Color("5d6f3c")).scale.y = 0.3
			var plane := PlaneMesh.new()
			plane.size = Vector2(s.x, s.z)
			var top := _mesh(ground, plane, p, Color.WHITE, false)
			top.material_override = Rendu.matter("eau", {"clear": 1.0})
			water.append(top)
		"bassin":             # eau peu profonde, toujours pleine : on y patauge. « soin » : source chaude qui soigne
			var warm: bool = o.get("soin", false)
			cone(ground, o.rayon + 0.5, o.rayon + 0.7, 0.07, p + Vector3.UP * 0.035, Color("f4efe2") if warm else tone("road").lightened(0.1))
			if headless:
				return
			var top := cone(ground, o.rayon, o.rayon, 0.02, p + Vector3.UP * 0.14, Color.WHITE)
			(top.mesh as CylinderMesh).radial_segments = 40
			top.material_override = Rendu.matter("eau", {"clear": 1.0, "deep": Color("1c8f9c") if warm else Color("0c5a5c"), "light": Color("8be0dc") if warm else Color("3fa08c")})
			for k in int(o.rayon * 4.0):     # bord de galets
				var a := TAU * (k + rng.randf() * 0.5) / int(o.rayon * 4.0)
				var b := ball(ground, rng.randf_range(0.25, 0.5), p + Vector3(cos(a), 0, sin(a)) * (o.rayon + 0.15), Color("f2ebdc") if warm else tone("rock1"))
				b.scale.y = 0.6
		"geyser":             # on y entre, on s'envole
			cone(ground, D.GEYSER_R, D.GEYSER_R + 0.7, 0.12, p + Vector3.UP * 0.06, Color("f4efe2"))
			if headless:
				return
			var top := cone(ground, D.GEYSER_R - 0.3, D.GEYSER_R - 0.3, 0.02, p + Vector3.UP * 0.15, Color.WHITE)
			top.material_override = Rendu.matter("eau", {"clear": 1.0, "deep": Color("1c8f9c"), "light": Color("b8f4ee")})
			var jet := cone(ground, 0.9, 0.35, 6.0, p + Vector3.UP * 3.0, Color.WHITE)
			jet.set_meta("bouge", true)
			jet.material_override = Rendu.matter("jet")
			jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"dune":               # vrai relief : on monte dessus
			_dune(p, s, rot)
		"bateau":
			var sh := BoxShape3D.new()
			sh.size = Vector3(s.x * 0.86, s.y, s.z * 0.8)
			var w := _body(sh, p + Vector3.UP * s.y / 2, rot)
			var n := Node3D.new()
			n.position.y = -s.y / 2 + 0.02
			n.rotation.x = 0.1
			w.add_child(n)
			hull(n, s, [Color("8c3f34"), Color("3f5b4c"), Color("6a4a38")][rng.randi() % 3])
			cone(n, 0.07, 0.12, s.x * 0.75, Vector3(0.4, s.x * 0.45, 0), Color("6a4a38"))
			box(n, Vector3(s.x * 0.5, 0.22, 0.22), Vector3(-s.x * 0.1, s.y * 1.25, 0), Color("efe3cc"))
		"caisses":
			var w := solid(Vector3(3.0, 1.5, 1.5), p + Vector3.UP * 0.75, Color("a37a4c"), rot)
			w.get_child(1).queue_free()
			_crate(w, Vector3(-0.76, 0, 0), 1.46)
			_crate(w, Vector3(0.76, 0, 0), 1.46, 0.06)
			_crate(w, Vector3(-0.3, 1.25, 0), 1.0, 0.5)
			var keg := cone(w, 0.42, 0.42, 1.1, Vector3(1.0, 1.28, 0), Color("7a4a35"))
			for y in [-0.35, 0.35]:
				cone(keg, 0.45, 0.45, 0.1, Vector3(0, y, 0), Color("4c4048"))
		"lave":
			cone(ground, o.rayon + 0.7, o.rayon + 0.9, 0.06, p + Vector3.UP * 0.03, Color("2a2226"))
			if headless:
				return
			var hot := cone(ground, o.rayon, o.rayon, 0.05, p + Vector3.UP * 0.06, Color("ff6a20"))
			(hot.mesh as CylinderMesh).radial_segments = 28
			hot.material_override = _lava()
			var glow := OmniLight3D.new()
			glow.light_color = Color("ff7a35")
			glow.light_energy = 3.0
			glow.omni_range = o.rayon * 2.2 + 3.0
			glow.position = p + Vector3.UP * 2
			ground.add_child(glow)
		"etang":
			var ice := cone(ground, o.rayon, o.rayon, 0.05, p + Vector3.UP * 0.03, Color("a9cfe6"))
			ice.material_override.roughness = 0.12
			ice.material_override.metallic = 0.3
			cone(ground, o.rayon + 0.5, o.rayon + 0.5, 0.04, p + Vector3.UP * 0.02, Color("e6eef7"))
		"tour":
			var sh := CylinderShape3D.new()
			sh.radius = o.rayon
			sh.height = o.haut
			var w := _body(sh, p + Vector3.UP * o.haut / 2)
			if not headless:
				looks.piece(w, "tour_ronde", Vector3.DOWN * o.haut / 2, Vector3(o.rayon * 2.35, o.haut + 1.6, o.rayon * 2.35), rng.randf() * TAU)
		"rocher":
			rock(p, o.rayon, o.haut, rng)
		"bosquet":
			for k in int(o.nombre):
				var a := rng.randf() * TAU
				var q: Vector3 = p + Vector3(cos(a), 0, sin(a)) * o.rayon * sqrt(rng.randf())
				var h := rng.randf_range(6, 11)
				var shade := rng.randf() * 0.7
				if inside(q, 1.5) and is_open(q, 4.5):
					tree(q, h, shade)


## Bosse de sable en dôme, posée dans un repère tourné. La forme visible est la forme solide, avec la matière du sol.
func _dune(p: Vector3, s: Vector3, rot: float) -> void:
	var pts := PackedVector3Array()
	var rings := []
	for r in [1.0, 0.85, 0.68, 0.5, 0.3, 0.12]:
		var ring := []
		for k in 24:
			var a := TAU * k / 24.0
			ring.append(Vector3(cos(a) * r * s.x / 2, s.y * (1.0 - r * r), sin(a) * r * s.z / 2))
		rings.append(ring)
		pts.append_array(PackedVector3Array(ring))
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	var body := _body(sh, p, rot)
	if headless:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := func(v: Vector3) -> Vector3: return Vector3(8.0 * v.x * s.y / (s.x * s.x), 1.0, 8.0 * v.z * s.y / (s.z * s.z)).normalized()
	for r in rings.size():
		for k in 24:
			var e := (k + 1) % 24
			var tri := [rings[r][k], rings[r][e], Vector3.UP * s.y] if r == rings.size() - 1 else [rings[r][k], rings[r][e], rings[r + 1][e], rings[r][k], rings[r + 1][e], rings[r + 1][k]]
			for v in tri:
				st.set_normal(up.call(v))
				st.add_vertex(v)
	var i := MeshInstance3D.new()
	i.mesh = st.commit()
	i.material_override = looks.earth
	body.add_child(i)


## Tanière : rien de voyant, les monstres y sont cachés. Trois rochers de la carte, et pour seuls indices
## quelques éclats de soufre ternes et deux ou trois fissures tièdes, où se confondent les crêtes qui dépassent.
func _den(p: Vector3, turn: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed + 77
	for k in 3:               # de larges passages entre les rochers
		var a := turn + TAU * (k + 0.5) / 5.0
		rock(p + Vector3(cos(a), 0, sin(a)) * 6.2, [1.5, 1.9, 1.4][k], [2.3, 3.0, 2.0][k], rng)
	if headless:
		return
	for k in 11:
		var a := rng.randf() * TAU
		var h := rng.randf_range(0.25, 0.65)
		var c := cone(ground, h * 0.02, h * 0.2, h, p + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.8, 5.0) + Vector3.UP * h * 0.4, Color("a8822e").lerp(tone("rock0"), rng.randf() * 0.5))
		(c.mesh as CylinderMesh).radial_segments = 5
		c.rotation = Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
	for k in 3:
		var a := turn + TAU * (k + rng.randf() * 0.5) / 3.0
		var from := p + Vector3(cos(a), 0, sin(a)) * 0.7
		for j in 2:
			a += rng.randf_range(-0.6, 0.6)
			var to := from + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.7, 1.2)
			var crack := box(ground, Vector3(from.distance_to(to) + 0.05, 0.02, 0.09 - 0.03 * j), (from + to) / 2 + Vector3.UP * 0.03, Color("8a4a1c"), true)
			crack.rotation.y = -a
			from = to


## Vrai si le lieu ne gêne ni une voie, ni une patrouille, ni un chemin, ni un point, ni une base.
func is_open(p: Vector3, gap: float) -> bool:
	for q in map.bases + map.points.map(func(b): return b.pos):
		if q.distance_to(p) < 13.5:
			return false
	if not map.lair.is_empty() and map.lair[0].distance_to(p) < 8.5:
		return false
	for l in map.roads + map.lanes.map(func(v): return v.path) + map.patrols.map(func(v): return v.path + [v.path[0]]):
		for i in range(1, l.size()):
			if Geometry3D.get_closest_point_to_segment(p, l[i - 1], l[i]).distance_to(p) < gap:
				return false
	return true


## Décor hors du terrain, sans collision : falaises au bord, forêt et collines au loin.
func _horizon() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed + 1
	var h: Vector2 = map.half
	if TONES[map.tone].get("sea", false):
		_coast(rng, h)
		return
	for s in [-1, 1]:
		var x := -h.x - 4
		while x < h.x + 8:
			rock(Vector3(x, 0, (h.y + 5.5) * s), rng.randf_range(5.5, 7), rng.randf_range(7, 13), rng, false)
			x += rng.randf_range(6.5, 8.5)
		var z := -h.y
		while z < h.y + 4:
			rock(Vector3((h.x + 5.5) * s, 0, z), rng.randf_range(5.5, 7), rng.randf_range(7, 13), rng, false)
			z += rng.randf_range(6.5, 8.5)
	for i in int(TONES[map.tone].get("foret", 120)):
		var a := rng.randf() * TAU
		tree(Vector3(cos(a) * h.x, 0, sin(a) * h.y) * rng.randf_range(1.5, 1.95), rng.randf_range(8, 15), rng.randf() * 0.7, false)
	if TONES[map.tone].get("burnt", false):   # volcan au loin
		var v := Vector3(0, 0, -h.y - 130)
		cone(ground, 16, 85, 80, v + Vector3.UP * 38, Color("3a3038"))
		cone(ground, 13, 15, 3, v + Vector3.UP * 78.5, Color("ff7a35")).material_override = _lava()
	for i in 16:
		var a := TAU * i / 16.0
		var hill := ball(ground, 34, Vector3(cos(a) * (h.x + 135), -8, sin(a) * (h.y + 125)), tone("hill"))
		hill.scale = Vector3(1.5, rng.randf_range(0.7, 1.5), 1.2)


## Bord de mer : récifs bas, large tout autour, îles et voiles au loin.
func _coast(rng: RandomNumberGenerator, h: Vector2) -> void:
	for s in [-1, 1]:
		for a in [[Vector3(0, 0, (h.y + 252) * s), Vector2(h.x * 2 + 1000, 500)], [Vector3((h.x + 252) * s, 0, 0), Vector2(500, h.y * 2 + 4)]]:
			var plane := PlaneMesh.new()
			plane.size = a[1]
			_mesh(ground, plane, a[0] + Vector3.UP * 0.1, Color.WHITE, false).material_override = _sea()
		var x := -h.x - 2
		while x < h.x + 4:
			if absf(x) > 13.0 or map.water.is_empty():    # le canal s'ouvre sur la mer
				rock(Vector3(x, 0, (h.y + 4) * s), rng.randf_range(3.0, 4.6), rng.randf_range(2.0, 5.5), rng, false)
			x += rng.randf_range(4.5, 7.0)
		var z := -h.y
		while z < h.y + 3:
			rock(Vector3((h.x + 4) * s, 0, z), rng.randf_range(3.0, 4.6), rng.randf_range(2.0, 5.5), rng, false)
			z += rng.randf_range(4.5, 7.0)
	for i in 9:
		var a := TAU * (i + rng.randf() * 0.6) / 9.0
		var isle := ball(ground, 24, Vector3(cos(a) * (h.x + 190), -5, sin(a) * (h.y + 190)), tone("hill"))
		isle.scale = Vector3(rng.randf_range(1.2, 2.4), rng.randf_range(0.5, 1.1), 1.2)
	for i in 8:
		var a := TAU * (i + 0.3 + rng.randf() * 0.4) / 8.0
		var n := Node3D.new()
		ground.add_child(n)
		n.position = Vector3(cos(a) * (h.x + 60 + i * 5), -0.5, sin(a) * (h.y + 55 + i * 5))
		n.rotation.y = rng.randf() * TAU
		hull(n, Vector3(13, 3, 4.6), Color("6a4a38"))
		cone(n, 0.1, 0.18, 13, Vector3(0.5, 7, 0), Color("6a4a38"))
		var sail := PrismMesh.new()
		sail.size = Vector3(7.5, 9.5, 0.12)
		sail.left_to_right = 1.0
		_mesh(n, sail, Vector3(-3.4, 7.6, 0), Color("f4ead6"), false)


func _bastion(b: Dictionary) -> void:
	var o: Vector3 = b.pos
	var rm := mat(Color.WHITE, true)
	var tor := TorusMesh.new()
	tor.inner_radius = b.r - 0.25
	tor.outer_radius = b.r
	var ring := MeshInstance3D.new()
	ring.mesh = tor
	ring.material_override = rm
	ring.position = o + Vector3.UP * 0.05
	ground.add_child(ring)
	ring_mats.append(rm)
	cone(ground, b.r - 0.3, b.r - 0.3, 0.05, o + Vector3.UP * 0.03, tone("floor"))
	match b.style:
		"ruine":
			for i in 4:
				var a := PI / 4 + i * PI / 2
				var p := o + Vector3(cos(a), 0, sin(a)) * 11.0
				solid(Vector3(6, 4, 1.2), p + Vector3.UP * 2, tone("wall"), -a + PI / 2)
				kit._pillar(ground, p, 1.8, 6.0, tone("wall"))
			_totem(o)
		"village":
			# place du village : un puits et quatre étals
			var sh := CylinderShape3D.new()
			sh.radius = 1.5
			sh.height = 1.2
			_body(sh, o + Vector3.UP * 0.6)
			if not headless:
				Rendu.thing(ground, "puits", o, Vector3.ONE * 0.95, 0.4)
			for i in 4:
				var a := PI / 4 + i * PI / 2
				var q := o + Vector3(cos(a), 0, sin(a)) * 10.8
				var w := Node3D.new()
				w.position = q
				w.rotation.y = atan2(o.x - q.x, o.z - q.z)      # face à la place
				ground.add_child(w)
				kit.brick_body(w, Vector3(3.5, 2.2, 1.7), Vector3(0, 1.1, 0))
				if not headless:
					looks.piece(w, "etal", Vector3.ZERO, Vector3(4.1, 3.1, 2.5), 0.0, [Color("b8432e"), Color("3f6f8a"), Color("7a8a3a"), Color("c98a2c")][i])
		"forge":
			# deux établis, un grand foyer et des braises ; ouvert dans l'axe de la voie
			kit.brick_body(ground, Vector3(3.0, 2.4, 2.4), o + Vector3.UP * 1.2)
			if not headless:
				looks.piece(ground, "forge", o + Vector3(0, 0, -0.2), Vector3(3.4, 5.0, 2.7), 0.0, Color("6d7686"))
			for x in [-1, 1]:
				solid(Vector3(5, 1.2, 1.4), o + Vector3(5.5 * x, 0.6, 10.5), Color("5c3a30"))
				solid(Vector3(5, 3, 1.2), o + Vector3(5.5 * x, 1.5, -10.5), Color("6d7686"))
			if not headless:
				var fire := OmniLight3D.new()
				fire.light_color = Color("ff9a50")
				fire.light_energy = 5.0
				fire.omni_range = 13.0
				fire.position = o + Vector3(0, 3.6, 0)
				ground.add_child(fire)
		"chapelle":
			# nef ouverte : deux rangées de piliers et un clocher au centre
			for x in [-8, -3, 3, 8]:
				for z in [-1, 1]:
					kit._pillar(ground, o + Vector3(x, 0, 10.2 * z), 1.2, 6.0, Color("8d97aa"))
			for z in [-1, 1]:
				box(ground, Vector3(18, 0.8, 1.4), o + Vector3(0, 6.3, 10.2 * z), Color("5f6880"))
			solid(Vector3(2.6, 8, 2.6), o + Vector3.UP * 4, Color("7d8698"))
			cone(ground, 0.05, 2.4, 3.4, o + Vector3.UP * 9.6, tone("roof"))
			for z in [-1, 1]:
				box(ground, Vector3(1.0, 2.2, 0.1), o + Vector3(0, 4.6, 1.33 * z), Color("ffd58a"), true)
		"cratere":
			# cercle d'aiguilles d'obsidienne penchées vers un cristal ; ouvert dans l'axe de la voie
			for i in 8:
				var a := PI / 8 + i * PI / 4
				var tall: float = [5.5, 3.5, 7.0, 4.5][i % 4]
				var q := o + Vector3(cos(a), 0, sin(a)) * 10.6
				kit.brick_body(ground, Vector3(1.6, tall, 1.6), q + Vector3.UP * tall / 2)
				if not headless:
					looks.piece(ground, "aiguille", q, Vector3(2.9, tall + 1.8, 2.9), a * 2.3)
			solid(Vector3(2.0, 1.0, 2.0), o + Vector3.UP * 0.5, Color("2b2530"), PI / 4)
			cone(ground, 0.05, 0.75, 2.6, o + Vector3.UP * 3.6, Color("ff9a50")).material_override = mat(Color("ff9a50"), true)
			cone(ground, 0.75, 0.05, 1.3, o + Vector3.UP * 1.65, Color("ff9a50")).material_override = mat(Color("ff9a50"), true)
		"quai":
			# débarcadère : plancher, marchandises et une grue, côté mer ; la voie passe de l'autre côté (z négatif)
			for k in 7:
				box(ground, Vector3(17.0 - absf(k - 3) * 1.2, 0.05, 1.15), o + Vector3(0, 0.07, (k - 3) * 1.25), Color("8c6a48") if k % 2 == 0 else Color("9c7853"))
			solid(Vector3(1.5, 1.2, 1.5), o + Vector3.UP * 0.6, Color("7a5636"))
			solid(Vector3(1.4, 8, 1.4), o + Vector3(-6, 4, 8.5), Color("6a4a38"))
			var arm := box(ground, Vector3(0.45, 0.45, 9), o + Vector3(-3.4, 8.0, 5.9), Color("7a5636"))
			arm.rotation.y = -PI / 4
			box(ground, Vector3(0.08, 3.2, 0.08), o + Vector3(-0.5, 6.4, 3.0), Color("3a2226"))
			_crate(ground, o + Vector3(-0.5, 4.2, 3.0), 1.3, 0.4)
			for x in [0.5, 5.5]:
				solid(Vector3(3.4, 1.7, 2.0), o + Vector3(x, 0.85, 10.2), Color("a37a4c"))
				_crate(ground, o + Vector3(x - 0.5, 2.3, 10.2), 1.2, 0.3)
			for x in [-1, 1]:
				solid(Vector3(1.2, 1.5, 4.5), o + Vector3(10.4 * x, 0.75, 4.5), tone("wall"))
		"phare":
			# phare blanc et rouge, muret en demi-lune côté mer (z négatif)
			var sh := CylinderShape3D.new()
			sh.radius = 2.1
			sh.height = 9.0
			_body(sh, o + Vector3.UP * 4.5)
			for k in 4:
				cone(ground, 2.1 - 0.2 * (k + 1), 2.1 - 0.2 * k, 2.0, o + Vector3.UP * (1.0 + 2.0 * k), Color("f2ebdf") if k % 2 == 0 else Color("b4483a"))
			cone(ground, 1.8, 1.5, 0.35, o + Vector3.UP * 8.1, Color("5c4034"))
			cone(ground, 0.75, 0.75, 1.3, o + Vector3.UP * 8.9, Color("ffe6a0")).material_override = mat(Color("ffe6a0"), true)
			cone(ground, 0.1, 1.3, 1.0, o + Vector3.UP * 10.0, Color("b4483a"))
			for i in 5:
				var a := PI + PI * (i + 0.5) / 5.0
				solid(Vector3(4.6, 1.5, 0.9), o + Vector3(cos(a), 0, sin(a)) * 10.4 + Vector3.UP * 0.75, tone("wall"), -a + PI / 2)
		"bivouac":
			# grand feu entre quatre tentes de toile rayée ; ouvert dans les quatre axes
			for k in 7:
				var a := TAU * k / 7.0
				ball(ground, 0.34, o + Vector3(cos(a), 0.1, sin(a)) * 1.3, tone("rock0"))
			for k in 3:
				cone(ground, 0.16, 0.2, 2.2, o + Vector3.UP * 0.35, Color("5c3a30")).rotation = Vector3(PI / 2 - 0.25, k * PI / 3, 0)
			solid(Vector3(1.3, 0.9, 1.3), o + Vector3.UP * 0.45, Color("7a4a35"))
			cone(ground, 0.05, 0.6, 1.7, o + Vector3.UP * 1.3, Color("ff9a3c")).material_override = mat(Color("ff9a3c"), true)
			for i in 4:
				var a := PI / 4 + i * PI / 2
				var w := solid(Vector3(5.2, 2.3, 3.0), o + Vector3(cos(a), 0, sin(a)) * 11.2 + Vector3.UP * 1.15, [Color("b4483a"), Color("2f7f88")][i % 2], -a + PI / 2)
				for x in 3:
					box(w, Vector3(0.7, 2.34, 3.04), Vector3((x - 1) * 1.9, 0, 0), Color("f0e2c4"))
				var top := PrismMesh.new()
				top.size = Vector3(4.2, 1.5, 6.0)
				_mesh(w, top, Vector3(0, 1.85, 0), Color("e8c98a"), false).rotation.y = PI / 2
			if not headless:
				var fire := OmniLight3D.new()
				fire.light_color = Color("ff9a50")
				fire.light_energy = 4.0
				fire.omni_range = 12.0
				fire.position = o + Vector3(0, 2.4, 0)
				ground.add_child(fire)
		"obelisque":
			# aiguille de grès à pointe d'or, quatre chapiteaux tombés
			solid(Vector3(2.6, 1.0, 2.6), o + Vector3.UP * 0.5, tone("cap"))
			solid(Vector3(1.5, 8.0, 1.5), o + Vector3.UP * 4.9, tone("wall"))
			for y in [2.6, 4.4, 6.2]:
				box(ground, Vector3(1.56, 0.2, 1.56), o + Vector3.UP * y, tone("roof"))
			var tip := cone(ground, 0.02, 1.05, 1.4, o + Vector3.UP * 9.6, Color("f0b83c"))
			(tip.mesh as CylinderMesh).radial_segments = 4
			tip.rotation.y = PI / 4
			tip.material_override = mat(Color("f0b83c"), true)
			for i in 4:
				var a := PI / 4 + i * PI / 2
				var q := o + Vector3(cos(a), 0, sin(a)) * 10.6
				solid(Vector3(2.0, 1.7 if i % 2 == 0 else 4.6, 2.0), q + Vector3.UP * (0.85 if i % 2 == 0 else 2.3), tone("wall"), -a)
				solid(Vector3(3.4, 1.5, 1.5), q + Vector3(-sin(a), 0, cos(a)) * 3.0 + Vector3.UP * 0.75, tone("wall").darkened(0.08), -a + PI / 2 + 0.2)
		"cour":
			# cour d'armes : colonnes brisées et statue
			for i in 8:
				var a := PI / 8 + i * PI / 4
				var tall: float = [4.5, 1.6, 3.2, 5.0][i % 4]
				solid(Vector3(1.3, tall, 1.3), o + Vector3(cos(a), 0, sin(a)) * 10.2 + Vector3.UP * tall / 2, Color("7d8698"), a)
			kit.brick_body(ground, Vector3(2.2, 4.0, 2.2), o + Vector3.UP * 2.0)
			if not headless:
				looks.piece(ground, "statue", o, Vector3(2.5, 6.0, 2.5), 0.0, tone("wall").lightened(0.1))
		"carriere":
			# cercle de blocs taillés, et une grue
			for i in 6:
				var a := i * TAU / 6
				var tall := 2.4 if i % 2 == 0 else 4.2
				solid(Vector3(3.4, tall, 2.4), o + Vector3(cos(a), 0, sin(a)) * 11.0 + Vector3.UP * tall / 2, Color("b7a692"), -a + PI / 2 + 0.2)
			var mast := solid(Vector3(1.2, 7, 1.2), o + Vector3.UP * 3.5, Color("5c3a30"))
			if not headless:
				mast.get_child(1).free()
				Rendu.thing(ground, "grue", o, Vector3.ONE * 0.92, PI, Color.WHITE, {"snow": looks.snow()})
	if b.style == "nu" and not map.things.any(func(t): return t.type in ["pyramide", "galion", "caravanserail"] and at(t.pos).distance_to(Vector3(o.x, 0, o.z)) < 3.0):
		_totem(o)
	if not headless:
		flag_mats.append(Rendu.thing(ground, "fanion", o, Vector3(4.6, 4.95, 4.6), 0.0, Color("cdbcb4"), {"fly": 1.0}).material_override)


## Totem d'un point à capturer : mât sculpté cerclé de cuivre. Le drapeau est planté dedans.
func _totem(o: Vector3) -> void:
	for l in map.lanes:         # jamais en travers d'une voie
		for i in range(1, l.path.size()):
			if Geometry3D.get_closest_point_to_segment(Vector3(o.x, 0, o.z), l.path[i - 1], l.path[i]).distance_to(Vector3(o.x, 0, o.z)) < 2.2 and o.y < 1.0:
				return
	kit.brick_body(ground, Vector3(1.1, 3.4, 1.1), o + Vector3.UP * 1.7)
	if not headless:
		looks.piece(ground, "borne", o, Vector3(2.1, 3.7, 2.1))


func _light() -> void:
	env = Environment.new()
	var sky := Sky.new()
	var t: Dictionary = TONES[map.tone]
	if not headless:
		sky.sky_material = Rendu.matter("ciel", {"top": tone("sky"), "horizon": tone("horizon"), "below": tone("below"), "glow": tone("sun"),
			"clouds": t.get("nuages", 0.75), "stars": t.get("etoiles", 0.0)})
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = TONES[map.tone].get("ambiant", 1.0)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.tonemap_white = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.4
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.0
	env.ssao_enabled = true
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0
	env.volumetric_fog_length = 110.0
	env.volumetric_fog_ambient_inject = 0.6
	env.fog_enabled = true
	env.fog_light_color = tone("fog")
	env.fog_density = 0.002
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.15
	env.fog_sun_scatter = 0.12
	var we := WorldEnvironment.new()
	we.environment = env
	ground.add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = TONES[map.tone].sun_turn
	sun.light_color = tone("sun")
	sun.light_energy = TONES[map.tone].sun_power
	sun.shadow_enabled = true
	sun.light_angular_distance = 0.6
	sun.directional_shadow_max_distance = 130.0
	sun.directional_shadow_blend_splits = true
	ground.add_child(sun)
