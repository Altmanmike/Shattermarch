extends RefCounted
## Silhouettes provisoires des héros et des creeps, faites de formes simples.

const D := preload("res://scripts/data.gd")
const Model := preload("res://scripts/model.gd")
const CreepModel := preload("res://scripts/creep_model.gd")
const CREEPS := {0: "soldat", 1: "bete", 2: "souche", 4: "soldat", 5: "mage", 6: "lourd", 7: "behemoth", 8: "rodeur", 9: "eclaireur"}


static func build(m, body: Node3D, weapon: Node3D, hero: String, team: int) -> void:
	body.set_meta("model", Model.available(hero))
	if body.get_meta("model"):
		var p := Model.new()
		p.setup(hero, team)
		if hero == "isaude":
			p.mount = CreepModel.new()
			p.mount.setup("monture", team)
			body.add_child(p.mount)
		body.add_child(p)
		return
	var c: Color = D.TEAM_COLOR[team]
	var dark := Color("2a0d17")
	if hero == "rugmar":
		m.box(body, Vector3(0.36, 0.7, 0.4), Vector3(-0.25, 0.35, 0), dark)
		m.box(body, Vector3(0.36, 0.7, 0.4), Vector3(0.25, 0.35, 0), dark)
		m.box(body, Vector3(1.05, 0.95, 0.65), Vector3(0, 1.15, 0), Color("8d7a80"))
		m.box(body, Vector3(0.5, 1.0, 0.7), Vector3(0, 1.12, 0), c)
		m.ball(body, 0.36, Vector3(-0.68, 1.55, 0), Color("b9a7a8"))
		m.ball(body, 0.36, Vector3(0.68, 1.55, 0), Color("b9a7a8"))
		m.box(body, Vector3(0.5, 0.55, 0.5), Vector3(0, 1.95, 0), Color("cfc0bd"))
		m.box(body, Vector3(0.36, 0.1, 0.06), Vector3(0, 1.98, -0.26), dark)
		m.box(body, Vector3(0.85, 1.1, 0.12), Vector3(-0.7, 1.05, -0.42), c)
		m.box(weapon, Vector3(0.1, 1.3, 0.1), Vector3(0, 0.3, 0), Color("7a4a35"))
		m.box(weapon, Vector3(0.65, 0.4, 0.4), Vector3(0, 0.95, 0), Color("6d5a60"))
	elif hero == "seve":
		m.cone(body, 0.3, 0.72, 1.35, Vector3(0, 0.68, 0), c)
		m.cone(body, 0.22, 0.36, 0.35, Vector3(0, 1.45, 0), Color("5f8f4a"))
		m.ball(body, 0.28, Vector3(0, 1.8, 0), Color("e9b89a"))
		m.ball(body, 0.31, Vector3(0, 1.87, 0.07), Color("7a2438"))
		for x in [-1, 1]:
			var h = m.cone(body, 0.02, 0.07, 0.6, Vector3(0.25 * x, 2.25, 0), Color("7a4a35"))
			h.rotation.z = -0.4 * x
		m.box(weapon, Vector3(0.07, 1.7, 0.07), Vector3(0, 0.2, 0), Color("7a4a35"))
		m.ball(weapon, 0.17, Vector3(0, 1.1, 0), Color("a8e07a"), true)
	elif hero == "orsane":
		m.box(body, Vector3(0.22, 0.8, 0.26), Vector3(-0.16, 0.4, 0), dark)
		m.box(body, Vector3(0.22, 0.8, 0.26), Vector3(0.16, 0.4, 0), dark)
		m.cone(body, 0.26, 0.5, 1.0, Vector3(0, 1.15, 0.04), Color("8c1b28"))
		m.box(body, Vector3(0.56, 0.16, 0.56), Vector3(0, 1.05, 0), c)
		m.ball(body, 0.25, Vector3(0, 1.8, -0.04), Color("e9b89a"))
		m.ball(body, 0.31, Vector3(0, 1.86, 0.08), Color("b8323c"))
		m.ball(body, 0.08, Vector3(0.1, 1.84, -0.28), Color("f6b73c"), true)
		m.cone(body, 0.12, 0.12, 0.8, Vector3(-0.22, 1.35, 0.38), Color("7a4a35"))
		m.box(weapon, Vector3(0.09, 0.09, 1.2), Vector3(0, 0.3, -0.3), Color("7a4a35"))
		m.box(weapon, Vector3(1.1, 0.06, 0.08), Vector3(0, 0.3, -0.75), Color("e2c3bd"))
	elif hero == "tobrec":
		m.box(body, Vector3(0.3, 0.55, 0.36), Vector3(-0.2, 0.28, 0), dark)
		m.box(body, Vector3(0.3, 0.55, 0.36), Vector3(0.2, 0.28, 0), dark)
		m.ball(body, 0.56, Vector3(0, 0.98, 0), Color("99614a"))
		m.box(body, Vector3(0.9, 0.16, 0.95), Vector3(0, 0.85, 0), c)
		m.ball(body, 0.29, Vector3(0, 1.62, 0), Color("e9b89a"))
		m.cone(body, 0.16, 0.36, 0.26, Vector3(0, 1.88, 0), Color("c9871b"))
		m.box(body, Vector3(0.34, 0.34, 0.12), Vector3(0, 1.43, -0.24), Color("b8323c"))
		for x in [-0.12, 0.12]:
			m.ball(body, 0.09, Vector3(x, 1.68, -0.25), Color("4cc3cf"), true)
		m.box(body, Vector3(0.65, 0.7, 0.35), Vector3(0, 1.15, 0.6), Color("5c3a30"))
		m.ball(weapon, 0.22, Vector3(0, 0.2, 0), Color("2a0d17"))
	elif hero == "vesk":
		m.box(body, Vector3(0.24, 0.75, 0.28), Vector3(-0.17, 0.37, 0), dark)
		m.box(body, Vector3(0.24, 0.75, 0.28), Vector3(0.17, 0.37, 0), dark)
		m.cone(body, 0.28, 0.6, 1.2, Vector3(0, 1.05, 0.04), Color("1b3f46"))
		m.box(body, Vector3(0.62, 0.16, 0.62), Vector3(0, 1.0, 0), c)
		m.ball(body, 0.26, Vector3(0, 1.75, -0.04), Color("e9b89a"))
		m.cone(body, 0.02, 0.4, 0.75, Vector3(0, 1.9, 0.06), Color("28606a"))
		m.box(body, Vector3(0.1, 0.9, 0.5), Vector3(0, 1.1, 0.42), c)
		m.box(weapon, Vector3(0.07, 0.6, 0.12), Vector3(0, 0.3, 0), Color("e8e0da"))
	elif hero == "brannoc":
		_legs(m, body, dark, 0.2)
		m.cone(body, 0.42, 0.55, 1.0, Vector3(0, 1.15, 0), Color("6b5a55"))
		m.ball(body, 0.5, Vector3(-0.42, 1.55, 0.1), Color("8a7770"))
		m.ball(body, 0.28, Vector3(0.02, 1.85, -0.08), Color("c98f70"))
		m.cone(body, 0.2, 0.04, 0.5, Vector3(0.02, 1.55, -0.28), Color("7a3f28"))
		m.box(body, Vector3(0.7, 0.18, 0.7), Vector3(0, 1.6, 0.02), c)
		m.box(weapon, Vector3(0.08, 2.0, 0.08), Vector3(0, 0.2, 0), Color("7a4a35"))
		m.ball(weapon, 0.15, Vector3(0, 1.25, 0), Color("e2d8c8"))
	elif hero == "isaude":
		var cream := Color("e8d6b8")
		for x in [-0.22, 0.22]:
			m.box(body, Vector3(0.12, 0.9, 0.14), Vector3(x, 0.45, 0.1), Color("8a6a50"))
		var trunk = m.ball(body, 0.55, Vector3(0, 1.15, 0.1), cream)
		trunk.scale = Vector3(0.9, 0.85, 1.4)
		m.cone(body, 0.14, 0.24, 0.9, Vector3(0, 1.7, -0.62), cream)
		m.ball(body, 0.22, Vector3(0, 2.15, -0.7), cream)
		var beak = m.cone(body, 0.0, 0.12, 0.35, Vector3(0, 2.12, -1.0), Color("c9703a"))
		beak.rotation.x = -PI / 2
		for x in [-0.3, 0.0, 0.3]:
			var tail = m.box(body, Vector3(0.22, 0.75, 0.06), Vector3(x, 1.6, 0.95), Color("a87f5c"))
			tail.rotation = Vector3(0.6, 0, -x)
		m.box(body, Vector3(1.05, 0.3, 0.8), Vector3(0, 1.4, 0.1), c)
		m.cone(body, 0.22, 0.3, 0.7, Vector3(0, 1.95, 0.15), Color("9c4030"))
		m.ball(body, 0.23, Vector3(0, 2.45, 0.12), Color("b8533c"))
		m.box(body, Vector3(0.07, 0.16, 0.6), Vector3(0, 2.72, 0.3), Color("fff5ea"))
		m.box(weapon, Vector3(0.07, 0.07, 3.2), Vector3(-0.1, 0.8, -0.7), Color("7a4a35"))
		m.box(weapon, Vector3(0.03, 0.35, 0.6), Vector3(-0.1, 0.62, -1.3), c)
	elif hero == "quill":
		m.cone(body, 0.16, 0.6, 1.4, Vector3(0, 0.75, 0), Color("4a2338"))
		for x in [-1, 1]:
			var collar = m.box(body, Vector3(0.5, 0.8, 0.06), Vector3(0.36 * x, 1.75, 0.14), c)
			collar.rotation.z = -0.5 * x
		m.ball(body, 0.26, Vector3(0, 1.75, -0.05), Color("e8ecee"))
		m.ball(body, 0.27, Vector3(0, 1.84, 0.05), Color.WHITE)
		for a in [0.5, 1.2, 1.9, 2.6]:
			var shard = m.box(body, Vector3(0.12, 0.24, 0.04), Vector3(cos(a) * 0.95, 1.3 + sin(a) * 0.8, 0.4), Color("dfe9ec"), true)
			shard.rotation.z = a
		m.box(weapon, Vector3(0.5, 0.4, 0.04), Vector3(0, 0.3, 0), Color("cfe6e6"), true)
	elif hero == "hjarn":
		m.cone(body, 0.36, 0.62, 1.8, Vector3(0, 0.9, 0), Color("dde4ea"))
		m.box(body, Vector3(0.32, 1.5, 0.95), Vector3(0, 1.0, 0), c)
		m.ball(body, 0.27, Vector3(0, 2.08, 0), Color("b3b9bf"))
		m.ball(body, 0.3, Vector3(0, 2.16, 0.07), Color("eef4f8"))
		m.cone(body, 0.22, 0.02, 0.9, Vector3(0, 1.68, -0.32), Color("eef4f8"))
		for x in [-0.1, 0.1]:
			m.ball(body, 0.05, Vector3(x, 2.1, -0.25), Color.WHITE, true)
		m.box(weapon, Vector3(0.08, 2.4, 0.08), Vector3(0, 0.3, 0), Color("7a6a68"))
		var ice = m.box(weapon, Vector3(0.5, 0.6, 0.2), Vector3(0, 1.6, -0.15), Color("9fb8e0"), true)
		ice.rotation.z = 0.6
	elif hero == "rikka":
		_legs(m, body, dark, 0.14)
		m.cone(body, 0.26, 0.6, 1.0, Vector3(0, 1.0, 0), Color("3f5345"))
		m.ball(body, 0.25, Vector3(0, 1.62, -0.04), Color("e3b08f"))
		m.cone(body, 0.72, 0.72, 0.07, Vector3(0, 1.82, 0), Color("5c4034"))
		m.cone(body, 0.24, 0.34, 0.32, Vector3(0, 2.0, 0), Color("5c4034"))
		m.cone(body, 0.35, 0.37, 0.1, Vector3(0, 1.9, 0), c)
		m.box(body, Vector3(0.95, 0.14, 0.95), Vector3(0, 0.6, 0), c)
		m.ball(body, 0.36, Vector3(-0.3, 1.0, 0.5), Color("8a5f42"))
		m.box(weapon, Vector3(0.12, 0.14, 0.6), Vector3(0, 0.3, -0.1), Color("b87445"))


static func _legs(m, body: Node3D, c: Color, x: float) -> void:
	for s in [-1, 1]:
		m.box(body, Vector3(0.26, 0.7, 0.3), Vector3(x * s, 0.35, 0), c)


## kind : 0 soldat, 1 créature de brume, 2 Souche, 4 soldat d'élite, 5 mage, 6 lourd
static func creep(m, body: Node3D, kind: int, team: int) -> void:
	var c: Color = D.TEAM_COLOR[team]
	if CREEPS.has(kind) and CreepModel.available(CREEPS[kind]):
		var p := CreepModel.new()
		p.setup(CREEPS[kind], team, 1.15 if kind == 4 else 1.0)
		body.add_child(p)
		body.set_meta("model", true)
		if kind == 4:         # engagé par Rikka : grand bouclier rond en cuivre
			m.cone(body, 0.34, 0.34, 0.07, Vector3(-0.38, 1.0, -0.22), Color("b87445")).rotation.x = PI / 2
		elif kind == 1 and team < 2:
			p.collar = m.cone(body, 0.2, 0.3, 0.22, Vector3(0, 1.4, -0.9), c)
			p.collar.rotation.x = -0.6
		return
	if kind == 1:
		m.ball(body, 0.75, Vector3(0, 0.9, 0.2), Color("5f7f80"))
		m.ball(body, 0.45, Vector3(0, 1.2, -0.6), Color("88aaa9"))
		for x in [-0.18, 0.18]:
			m.ball(body, 0.09, Vector3(x, 1.3, -0.98), Color("fff0a8"), true)
			m.cone(body, 0.0, 0.12, 0.7, Vector3(x * 1.6, 1.8, -0.5), Color("e2d8c8"))
		if team < 2:
			m.cone(body, 0.5, 0.55, 0.2, Vector3(0, 1.05, -0.25), c)
	elif kind == 2:
		m.ball(body, 0.6, Vector3(0, 0.75, 0.25), Color("4d5b3c"))
		m.ball(body, 0.42, Vector3(0, 0.95, -0.45), Color("6d8050"))
		m.box(body, Vector3(1.0, 0.12, 0.6), Vector3(0, 1.28, 0.25), c)
		for x in [-0.2, 0.2]:
			m.ball(body, 0.07, Vector3(x * 0.8, 1.05, -0.83), Color("f3e08a"), true)
			m.cone(body, 0.0, 0.1, 0.4, Vector3(x * 1.4, 1.4, -0.4), Color("e2d8c8"))
	else:
		var big := 1.25 if kind == 4 else 1.0
		m.box(body, Vector3(0.6, 0.75, 0.45) * big, Vector3(0, 0.75, 0) * big, c)
		m.ball(body, 0.24 * big, Vector3(0, 1.32, 0) * big, Color("cfc0bd") if kind == 0 else Color("b87445"))
		m.box(body, Vector3(0.36, 0.4, 0.3) * big, Vector3(0, 0.2, 0) * big, Color("2a0d17"))
		m.box(body, Vector3(0.05, 1.7, 0.05) * big, Vector3(0.42, 0.95, -0.15) * big, Color("7a4a35"))
		if kind == 4:
			m.box(body, Vector3(0.6, 0.8, 0.1), Vector3(-0.45, 1.0, -0.35), Color("b87445"))
