extends Node3D
const Eclats := preload("res://scripts/eclats.gd")
const Rendu := preload("res://scripts/rendu.gd")
const GIVRE := {"ice": 1.0}
## Objets temporaires des compétences : racines, collets, tunnels, mortiers, bombes, foreuse…
## L'affichage tourne partout ; la logique (dégâts, soins) seulement sur le serveur.

var m
var list: Array = []


func add(kind: String, team: int, owner_id: int, pos: Vector3, dir: Vector3, life: float, on_id: int) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = pos
	if Vector2(dir.x, dir.z).length() > 0.01:
		n.rotation.y = atan2(-dir.x, -dir.z)
	var e := {"kind": kind, "team": team, "src": m.find_fighter(owner_id), "pos": pos, "dir": dir, "t": life,
		"node": n, "on": m.find_unit(on_id) if on_id > 0 else null, "cd": 0.0, "hit": {}}
	_look(e, n)
	list.append(e)


func _look(e: Dictionary, n: Node3D) -> void:
	if m.headless:
		return
	var c: Color = m.D.TEAM_COLOR[e.team]
	match e.kind:
		"falcon":
			preload("res://scripts/model.gd").falcon(n, e)
		"roots":
			Eclats.zone(n, 5.0, Vector3(0, 0.1, 0), Color(0.5, 0.95, 0.4, 0.9))
			for i in 9:
				var a := TAU * i / 9.0
				_grow(Rendu.thing(n, "racine", Vector3(cos(a), 0, sin(a)) * 4.3, Vector3.ONE * randf_range(0.85, 1.25), PI / 2 - a), i * 0.03)
		"ice":
			Eclats.zone(n, 5.15, Vector3(0, 0.08, 0), c)
			Eclats.zone(n, 5.2, Vector3(0, 0.1, 0), Color(0.72, 0.88, 1.0), Eclats.GLACE)
		"freeze":
			m.ball(n, 7.0, Vector3.ZERO, Color(0.8, 0.9, 1.0, 0.22)).scale.y = 0.45
			for i in 10:
				var a := TAU * i / 10.0
				_grow(Rendu.thing(n, "glace", Vector3(cos(a), 0, sin(a)) * 6.4, Vector3(1.6, 1.9, 1.6) * randf_range(0.8, 1.2), a, Color.WHITE, GIVRE), i * 0.02)
		"winter":
			Eclats.zone(n, 16.5, Vector3(0, 0.1, 0), Color(0.75, 0.9, 1.0, 0.8), Eclats.GLACE)
			for i in 24:
				var a := TAU * i / 24.0
				_grow(Rendu.thing(n, "glace", Vector3(cos(a), 0, sin(a)) * 16.0, Vector3(2.2, 2.9, 2.2) * randf_range(0.8, 1.25), a, Color.WHITE, GIVRE), i * 0.015)
		"purse":
			Rendu.thing(n, "bourse", Vector3.ZERO, Vector3.ONE * 1.15, randf() * TAU)
			Eclats.halo(n, Color("f6d37a"), 1.5)
			if m.player == null or m.player.team == e.team:
				Eclats.zone(n, 0.95, Vector3(0, 0.1, 0), c)
		"stall":
			m.looks.piece(n, "etal", Vector3.ZERO, Vector3(3.2, 2.5, 2.0), 0.0, c)
			Eclats.zone(n, 5.0, Vector3(0, 0.1, 0), c)
		"fake0":
			Rendu.thing(n, "mur", Vector3.ZERO, Vector3.ONE, 0.0, c)      # le même que celui de Rugmar : c'est tout l'intérêt
		"snare", "fake2":
			n.visible = e.kind == "fake2" or m.player == null or m.player.team == e.team
			Rendu.thing(n, "collet", Vector3.ZERO, Vector3.ONE * 1.3, 0.0, c)
		"tunnel":
			for p in [Vector3.ZERO, n.to_local(e.pos + e.dir)]:
				Rendu.thing(n, "trou", p + Vector3(0, 0.02, 0), Vector3.ONE, 0.0 if p == Vector3.ZERO else PI, c, {"fly": 0.0})
		"mortar", "fake1":
			Rendu.thing(n, "mortier", Vector3.ZERO, Vector3.ONE, 0.0, c)
		"shell":
			Eclats.zone(n, 4.5, Vector3(0, 0.1, 0), Color(1.0, 0.25, 0.15), Eclats.DANGER)
		"bomb":
			if not preload("res://scripts/model.gd").prop(n, "tobrec", "Bombe", 0.8):
				m.ball(n, 0.35, Vector3.ZERO, Color("2a1a1e"))
			m.ball(n, 0.11, Vector3(0, 0.42, 0), Color("ff8a4a"), true)
		"aim":
			var l := MeshInstance3D.new()        # le rayon de visée du carreau, qui se resserre
			var q := QuadMesh.new()
			q.size = Vector2(0.5, 120.0)
			l.mesh = q
			l.material_override = Rendu.matter("trait", {"tint": Color(1.0, 0.35, 0.25, 0.8), "ragged": 0.25, "gain": 1.8})
			l.position = Vector3(0, 0, -60)
			l.rotation.x = PI / 2
			l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(l)
			Eclats.halo(n, Color(1.0, 0.45, 0.3), 0.9)
			n.look_at(e.pos + e.dir)
			l.name = "l"
		"drill":
			Rendu.thing(n, "foreuse", Vector3(0, 0, 0.6), Vector3.ONE * 1.15, 0.0, c)
			var d := Rendu.thing(n, "meche", Vector3(0, 1.8, 0.5), Vector3.ONE * 1.15)
			d.create_tween().set_loops().tween_property(d, "rotation:z", TAU, 0.45).as_relative()
			var t := Timer.new()              # terre et fumée tout le long
			t.wait_time = 0.09
			t.autostart = true
			t.timeout.connect(func():
				Eclats.puff(m, n.global_position + Vector3(randf_range(-1, 1), 0.4, randf_range(-1, 1)), 1.1, 0.9, 0.0, Color("94806c"), 0.5)
				Eclats.debris(m, n.global_position + Vector3.UP * 0.4, 0.9, Color("6b5747")))
			n.add_child(t)
		"guard":
			Eclats.zone(n, 20.0, Vector3(0, 0.1, 0), c)
	if m.looks:
		m.looks.paint(n)


## Sort de terre en grandissant.
func _grow(k: Node3D, wait: float) -> void:
	var full := k.scale
	k.scale = full * 0.05
	k.create_tween().tween_property(k, "scale", full, 0.35).set_delay(wait).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	if m.over:
		return
	for e in list.duplicate():
		if m.server and not m.fighters.has(e.src):     # son héros a quitté la partie
			m.fx_gone.rpc(e.kind, e.pos)
			list.erase(e)
			e.node.queue_free()
			continue
		e.t -= delta
		if e.on != null:
			if is_instance_valid(e.on) and not e.on.dead:
				e.pos = e.on.global_position + Vector3.UP * 1.2
				e.node.global_position = e.pos
			else:
				e.on = null
		if e.kind == "drill":
			e.pos += e.dir * 14.0 * delta
			e.node.global_position = e.pos
		if m.server:
			_tick(e, delta)
		if e.t <= 0.0:
			if m.server:
				_end(e)
			list.erase(e)
			e.node.queue_free()


func _near(p: Vector3, r: float, l: Array) -> Array:
	return l.filter(func(f): return f.global_position.distance_to(p) < r)


func _tick(e: Dictionary, delta: float) -> void:
	e.cd -= delta
	match e.kind:
		"roots":
			for f in _near(e.pos, 5.0, m.allies(e.team)):
				f.heal(45.0 * delta, e.src)
			for f in _near(e.pos, 5.0, m.targets(e.team)):
				f.slow = 0.2
		"snare":
			var l := _near(e.pos, 1.7, m.targets(e.team))
			if not l.is_empty():
				l[0].root = 1.8
				l[0].hurt(40.0, e.src)
				if l[0].get("pseudo") != null:
					l[0].revealed = 4.0
					m.tell_team(e.team, "%s est pris dans un collet" % l[0].pseudo)
				m.stats.snares += 1
				e.t = 0.0
				m.fx_gone.rpc("snare", e.pos)
		"ice":
			for f in _near(e.pos, 5.0, m.targets(e.team)):
				if f.get("pseudo") == null:
					f.slow = 0.2
				elif not f.W.sure_footed(m, f):
					f.ice = 0.15
		"winter":
			for f in _near(e.pos, 16.0, m.heroes(e.team)):
				f.chill = 0.2
		"purse":
			var l := _near(e.pos, 1.5, m.heroes(e.team))
			if not l.is_empty():
				l[0].earn(30.0 * m.D.GOLD_SCALE)
				l[0].marked = 8.0
				m.stats.purses += 1
				m.tell_team(e.team, "%s a ramassé la bourse piégée" % l[0].pseudo)
				_drop(e)
		"fake0", "fake1", "fake2":
			for f in m.targets(e.team):
				if _touches(e, f.global_position, 0.6):
					_drop(e)
					break
		"tunnel":
			var other: Vector3 = e.pos + e.dir
			for f in m.allies(e.team):
				if f.tunnel_cd > 0.0:
					continue
				for way in [[e.pos, other], [other, e.pos]]:
					if f.global_position.distance_to(way[0]) < 1.4:
						f.global_position = way[1] + Vector3.UP * 0.1
						f.tunnel_cd = 1.5
						m.stats.tunnels += 1
						break
		"drill":
			for f in _near(e.pos, 3.2, m.targets(e.team)):
				if not e.hit.has(f):
					e.hit[f] = true
					var away: Vector3 = f.global_position - e.pos
					away.y = 0
					f.knock = (away.normalized() + e.dir).normalized() * 14.0
					f.knock_t = 0.3
					f.hurt(200.0 + e.src.stat("pow") * 1.5, e.src)
			for w in m.walls.values():
				if w.team != e.team and m.wall_dist(w, e.pos) < 2.5:
					w.hurt(99999.0, e.src)


func _end(e: Dictionary) -> void:
	match e.kind:
		"shell":
			m.blast(e.src, e.pos, 4.5, 120.0 + e.src.stat("pow"), 1.5)
		"bomb":
			m.blast(e.src, e.pos, 4.0, 170.0 + e.src.stat("pow") * 1.5, 3.0)
		"aim":
			for f in m.targets(e.team):
				var c: Vector3 = f.global_position + Vector3.UP * 1.1
				var p := Geometry3D.get_closest_point_to_segment(c, e.pos, e.pos + e.dir * 120.0)
				if p.distance_to(c) < 1.1:
					f.hurt(300.0 + e.src.stat("pow") * 2.0, e.src)
					m.stats.pierced += 1


func _drop(e: Dictionary) -> void:
	e.t = 0.0
	m.fx_gone.rpc(e.kind, e.pos)
	m.burst.rpc(e.pos + Vector3.UP, Color("e8f4f6"), 1.0)


func _touches(e: Dictionary, p: Vector3, margin: float) -> bool:
	if e.kind != "fake0":
		return Vector2(e.pos.x - p.x, e.pos.z - p.z).length() < 1.2 + margin and absf(p.y - e.pos.y) < 2.0
	var l: Vector3 = e.node.global_transform.affine_inverse() * p
	return absf(l.x) < 4.0 + margin and absf(l.z) < 0.4 + margin and absf(l.y) < 3.0


## Un tir ennemi fait disparaître une illusion.
func pop_fakes(p: Vector3, team: int) -> void:
	for e in list:
		if e.team != team and e.t > 0.0 and e.kind.begins_with("fake") and _touches(e, p, 0.4):
			_drop(e)


## Un effet de ce type couvre-t-il ce point ? (équipe -1 : peu importe)
func at(kind: String, p: Vector3, r: float, team := -1) -> bool:
	for e in list:
		if e.kind == kind and e.t > 0.0 and (team < 0 or e.team == team) and Vector2(e.pos.x - p.x, e.pos.z - p.z).length() < r:
			return true
	return false


## Mortier allié à portée de main : n'importe quel héros peut le tirer.
func mortar_for(f):
	for e in list:
		if e.kind == "mortar" and e.team == f.team and e.pos.distance_to(f.global_position) < 2.6:
			return e
	return null
