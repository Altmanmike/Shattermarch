extends Node
## Vérifie chaque carte : voies, patrouilles, accès aux points, égalité des camps.
## godot --headless --fixed-fps 60 --path . -- --server --port=24578 --cartes

var m
var bad := 0


func ok(what: String, good: bool, info = "") -> void:
	if not good:
		bad += 1
	print("OK    " if good else "ECHEC ", what, "  ", info)


func wait(s: float) -> void:
	for i in int(s * 60):
		await get_tree().physics_frame


## Couloir libre entre deux points (largeur d'un personnage).
func blocked(l: Array) -> Array:
	var out := []
	for i in range(1, l.size()):
		var n := int(l[i].distance_to(l[i - 1]))
		for k in n + 1:
			var p: Vector3 = l[i - 1].lerp(l[i], float(k) / maxf(1, n))
			if not m.is_free(p + Vector3.UP * 0.1) or m.in_lava(p):
				out.append(p.round())
	return out


func _ready() -> void:
	for f in DirAccess.get_files_at("res://cartes"):
		if f.ends_with(".json") and (m.args.cartes == "" or f.get_basename() in m.args.cartes.split(",")):
			await check(f.get_basename())
	print("BILAN ", "tout est bon" if bad == 0 else "%d échec(s)" % bad)
	get_tree().quit(bad)


func check(id: String) -> void:
	print("--- ", id)
	ok("se charge", m.load_map(id))
	await wait(0.2)
	var map: Dictionary = m.map
	ok("1 à 4 points", map.points.size() in [1, 2, 3, 4], map.points.size())
	for i in map.lanes.size():
		var b := blocked(map.lanes[i].path)
		ok("voie %d dégagée" % i, b.is_empty(), b)
	for i in map.patrols.size():
		var b := blocked(map.patrols[i].path + [map.patrols[i].path[0]])
		ok("patrouille %d dégagée" % i, b.is_empty(), b)
	# quadrillage : les deux bases atteignent chaque point, à distance comparable
	var d := [flood(map.bases[0]), flood(map.bases[1])]
	var sum := [0, 0]
	for p in map.points:
		var r := []
		ok("pas de lave sur %s" % p.name, not m.in_lava(p.pos))
		for t in 2:
			var best := INF
			for c in d[t]:
				if (p.ways.is_empty() and Vector2(c.x - p.pos.x, c.y - p.pos.z).length() < 6.0) or p.ways.any(func(w): return Vector2(c.x - w[0].x, c.y - w[0].z).length() < 2.5):
					best = minf(best, d[t][c])
			r.append(best)
			sum[t] += best
		ok("accès à %s" % p.name, r[0] < INF and r[1] < INF, r)
	ok("trajets égaux pour les deux camps", absf(sum[0] - sum[1]) < 0.06 * sum[0], sum)
	# en vrai : les vagues arrivent et les créatures font leur ronde
	for c in m.creeps:
		c.queue_free()
	m.creeps.clear()
	m.wave_t = 0.0
	m.beast_t = 0.0
	m.waves = 1
	m.started = true
	await wait(0.3)
	m.clock = 0.0
	var kinds := {}
	for c in m.creeps:
		kinds[c.kind] = kinds.get(c.kind, 0) + 1
	var waves: Array = m.creeps.filter(func(c): return c.team == 0)
	var beasts: Array = m.creeps.filter(func(c): return c.team == 2 and c.kind == 1)
	var den: Array = map.lair
	for c in m.creeps.filter(func(c): return c.team == 1):
		c.vanish()            # un seul camp, pour que la vague traverse
	var seen := {}
	var reached := {}
	var time := 50.0          # assez pour la plus longue ronde, pauses comprises
	for l in map.patrols:
		var long := 0.0
		for i in l.path.size():
			long += l.path[i].distance_to(l.path[i - 1])
		time = maxf(time, long / (m.D.BEAST.speed * m.D.PATROL_PACE) + l.path.size() * 2.0 + 10.0)
	for l in map.lanes:
		var long := 0.0
		for i in range(1, l.path.size()):
			long += l.path[i].distance_to(l.path[i - 1])
		time = maxf(time, long / 2.6)
	for k in int(time * 4):
		await wait(0.25)
		m.wave_t = 99.0
		m.beast_t = 99.0
		for b in beasts:
			if is_instance_valid(b):
				if not seen.has(b):
					seen[b] = {}
				seen[b][b.patrol_i] = true
		for c in waves:
			if is_instance_valid(c) and c.global_position.distance_to(map.bases[1]) < map.bases[0].distance_to(map.bases[1]) * 0.36:
				reached[c] = true
	ok("la vague traverse la carte", reached.size() == waves.size(), "%d/%d  types %s  en route %s" % [reached.size(), waves.size(), kinds, waves.filter(func(c): return is_instance_valid(c) and not reached.has(c)).map(func(c): return c.global_position.round())])
	var done := beasts.filter(func(b): return is_instance_valid(b) and seen[b].size() == b.patrol.size()).size()
	ok("les créatures font leur ronde", done == beasts.size(), "%d/%d" % [done, beasts.size()])
	if not den.is_empty():        # la tanière : enterrés, réveillés par un héros, longs à revenir
		for c in m.creeps.duplicate():
			c.vanish()
		m.wave_t = 999.0
		m.beast_t = 999.0
		m.lair_t = 0.0
		await wait(0.2)
		var pack: Array = m.creeps.duplicate()
		ok("trois monstres enterrés", pack.size() == 3 and pack.all(func(c): return c.hidden) and m.targets(0).is_empty(), pack.size())
		ok("tanière à distance voisine des deux bases", absf(near(d[0], den[0]) - near(d[1], den[0])) < 36.0, [near(d[0], den[0]), near(d[1], den[0])])
		var f = m._add_fighter(m.next_id, 0, "rugmar", "Test")
		m.next_id += 1
		var away: Vector3 = den[0] + (map.bases[0] - den[0]).normalized() * 14.0
		f.global_position = Vector3(away.x, 0.1, away.z)
		await wait(1.0)
		ok("ils ne bougent pas tant qu'on reste loin", pack.all(func(c): return c.hidden))
		var slot: Vector3 = den[0] + Vector3(0, 0.1, 0)
		f.global_position = slot
		await wait(3.5)
		ok("ils surgissent et frappent", pack.all(func(c): return not c.hidden) and (f.dead or f.hp < f.max_hp() - 60.0), f.hp)
		f.global_position = Vector3(map.bases[0].x, 0.1, map.bases[0].z)
		await wait(24.0)
		ok("seuls, ils se renterrent", pack.all(func(c): return is_instance_valid(c) and c.hidden and c.hp == c.max_hp()), pack.map(func(c): return c.global_position.round()))
		for c in pack:
			c.hidden = false
			c.hurt(9999.0, f)
		await wait(0.2)
		ok("ils tardent à revenir", m.creeps.is_empty() and m.lair_t > 170.0, m.lair_t)
		m.lair_t = 0.1
		await wait(0.4)
		ok("puis ils reviennent", m.creeps.size() == 3)
		for c in m.creeps.duplicate():
			c.vanish()
		map.lair = []             # la suite du contrôle se fait sans eux
		m.fighters.erase(f)
		f.queue_free()
	if not map.lava.is_empty():
		var l: Vector3 = map.lava[0]
		var f = m._add_fighter(m.next_id, 0, "rugmar", "Test")
		m.next_id += 1
		f.global_position = Vector3(l.x, 0.05, l.z)
		await wait(1.0)
		ok("la lave brûle", f.hp < f.max_hp() - 40.0, f.hp)
		f.global_position = Vector3(l.x + l.y + 1.5, 0.05, l.z)
		await wait(0.2)
		var hp: float = f.hp
		await wait(1.0)
		ok("pas à côté", f.hp >= hp, f.hp)
		m.fighters.erase(f)
		f.queue_free()
	for i in map.points.size():   # un héros monte chaque escalier, et le point ne se prend que d'en haut
		var p: Dictionary = map.points[i]
		for w in p.ways:
			var f = m._add_fighter(m.next_id, 0, "rugmar", "Test")
			m.next_id += 1
			f.global_position = w[0] + Vector3.UP * 0.1
			m.started = true
			var top := false
			for k in 480:
				top = top or (f.global_position.y > p.pos.y - 0.3 and Vector2(f.global_position.x - w[1].x, f.global_position.z - w[1].z).length() < 0.5)
				var to: Vector3 = (p.pos if top else w[1]) - f.global_position
				f.wish = Vector3(to.x, 0, to.z).normalized()
				await get_tree().physics_frame
				if top and Vector2(to.x, to.z).length() < 1.5 and f.global_position.y > p.pos.y - 0.3:
					break
			ok("on monte à %s" % p.name, f.global_position.distance_to(p.pos) < 3.0, f.global_position.round())
			ok("on le prend d'en haut", m.count_near(p.pos, p.r, 0, 2.6) == 1)
			f.global_position = Vector3(p.pos.x, 0.1, p.pos.z)
			ok("pas d'en bas", m.count_near(p.pos, p.r, 0, 2.6) == 0)
			m.fighters.erase(f)
			f.queue_free()
	for o in map.things.filter(func(o): return o.type == "courtine" and o.get("escalier", 0) != 0):     # on monte sur les remparts
		var b := Transform3D(Basis(Vector3.UP, deg_to_rad(o.get("angle", 0.0))), m.at(o.pos))
		var f = m._add_fighter(m.next_id, 0, "rugmar", "Test")
		m.next_id += 1
		f.global_position = b * Vector3(-7.0 * o.escalier, 0.1, 2.8)
		m.started = true
		for goal in [b * Vector3(3.4 * o.escalier, 4.5, 2.8), b * Vector3(3.4 * o.escalier, 4.5, 0)]:
			for k in 300:
				var to: Vector3 = goal - f.global_position
				f.wish = Vector3(to.x, 0, to.z).normalized()
				await get_tree().physics_frame
				if Vector2(to.x, to.z).length() < 0.4:
					break
		ok("on monte au rempart", absf(f.global_position.y - 4.5) < 0.6, f.global_position.round())
		m.fighters.erase(f)
		f.queue_free()
	var visited := []
	for o in map.things.filter(func(o): return o.type == "manoir"):
		var kind: String = o.get("interieur", "maison")
		if visited.has(kind):
			continue
		visited.append(kind)
		var b := Transform3D(Basis(Vector3.UP, deg_to_rad(o.get("angle", 0.0))), m.at(o.pos))
		var f = m._add_fighter(m.next_id, 0, "rugmar", "Test")
		m.next_id += 1
		f.global_position = b * Vector3(0, 0.1, 5.6)
		m.started = true
		for step in [["de part en part", Vector3(0, 0, -5.6)], ["retour", Vector3(0, 0, 3.4)], ["pied de l'escalier", Vector3(-3.4, 0, 3.9)], ["", Vector3(-5.4, 0, 3.7)], ["en haut", Vector3(-5.4, 4, -3.8)], ["", Vector3(-2.5, 4, -3.6)], ["à travers l'étage", Vector3(0, 4, 3.0)], ["au balcon", Vector3(0, 4, 6.0)]]:
			var goal: Vector3 = b * step[1]
			for k in 300:
				var to: Vector3 = goal - f.global_position
				f.wish = Vector3(to.x, 0, to.z).normalized()
				await get_tree().physics_frame
				if Vector2(to.x, to.z).length() < 0.4:
					break
			if step[0] != "":
				ok("%s : %s" % [kind, step[0]], f.global_position.distance_to(goal) < 1.3, f.global_position.round())
		m.fighters.erase(f)
		f.queue_free()
	for o in map.things.filter(func(o): return o.get("abris", false)):     # les abris arrêtent les tirs, pareil pour les deux camps
		for s in [1.0, -1.0]:
			for l in [[Vector3(5.3, 5.8, 8.0), Vector3(5.3, 5.8, 3.0)], [Vector3(-5.0, 5.8, 7.0), Vector3(-1.0, 5.8, 3.0)], [Vector3(8.0, 5.8, 0.4), Vector3(3.0, 5.8, 0.4)]]:
				ok("abri", not m.ray(m.at(o.pos) + l[0] * Vector3(s, 1, s), m.at(o.pos) + l[1] * Vector3(s, 1, s), 1).is_empty(), l[0])
	if not map.geysers.is_empty():       # un geyser porte sur le plateau voisin
		var f = m._add_fighter(m.next_id, 0, "rugmar", "Test")
		m.next_id += 1
		m.started = true
		for g in map.geysers:
			var near: Array = map.points.filter(func(p): return Vector2(p.pos.x - g.x, p.pos.z - g.z).length() < 16.0)
			f.global_position = g + Vector3.UP * 0.1
			f.velocity = Vector3.ZERO
			var high := 0.0
			for k in 150:
				var to: Vector3 = (near[0].pos if not near.is_empty() else g) - f.global_position
				f.wish = Vector3(to.x, 0, to.z).limit_length(1.0)
				await get_tree().physics_frame
				high = maxf(high, f.global_position.y)
			ok("le geyser propulse", high > 5.0 and (near.is_empty() or f.global_position.distance_to(near[0].pos) < 3.0), [high, f.global_position.round()])
		m.fighters.erase(f)
		f.queue_free()
	for o in map.things.filter(func(o): return o.type == "dune").slice(0, 2):     # on passe par-dessus une dune
		var b := Transform3D(Basis(Vector3.UP, deg_to_rad(o.angle)), m.at(o.pos))
		var f = m._add_fighter(m.next_id, 0, "rugmar", "Test")
		m.next_id += 1
		f.global_position = m.at(o.pos) + Vector3.UP * (o.taille[1] + 0.3)
		m.started = true
		f.wish = b.basis * Vector3(0, 0, 1)
		await wait(1.6)
		var low: float = f.global_position.y
		f.wish = -f.wish
		await wait(1.6)
		ok("on monte sur la dune", low < 1.0 and f.global_position.y > o.taille[1] - 0.6, [low, f.global_position.y])
		m.fighters.erase(f)
		f.queue_free()
	if not map.baths.is_empty() or not map.pools.is_empty() or (not map.water.is_empty() and map.tide == Vector2.ZERO):
		var f = m._add_fighter(m.next_id, 0, "rugmar", "Test")
		m.next_id += 1
		var q: Vector3 = Vector3(map.pools[0].x, 0.05, map.pools[0].z) if not map.pools.is_empty() else Vector3(map.water[0].get_center().x, 0.05, map.water[0].get_center().y)
		f.global_position = q
		ok("dans l'eau, on patauge", f.speed_now() < f.stat("speed") * 0.7, f.speed_now())
		if not map.baths.is_empty():
			f.hp = 300.0
			m.started = true
			await wait(2.0)
			ok("la source soigne", f.hp > 360.0, f.hp)
		m.fighters.erase(f)
		f.queue_free()
	if map.storm != Vector2.ZERO:
		var a = m._add_fighter(m.next_id, 0, "rugmar", "Test")
		var b = m._add_fighter(m.next_id + 1, 1, "rugmar", "Test")
		m.next_id += 2
		a.global_position = Vector3(-15, 0, 0)
		b.global_position = Vector3(15, 0, 0)
		m.clock = 5.0
		ok("temps calme : on se voit", m.sees(a, b))
		m.clock = map.storm.x + 10.0
		ok("tempête : on ne se voit plus", not m.sees(a, b))
		b.global_position = Vector3(-5, 0, 0)
		ok("sauf de près", m.sees(a, b))
		for f in [a, b]:
			m.fighters.erase(f)
			f.queue_free()
	if map.tide != Vector2.ZERO:
		var r: Rect2 = map.water[0]
		var f = m._add_fighter(m.next_id, 0, "rugmar", "Test")
		m.next_id += 1
		f.global_position = Vector3(r.position.x + 1.0, 0.05, r.get_center().y)
		m.clock = 5.0
		var dry: float = f.speed_now()
		ok("à marée basse, on court", is_equal_approx(dry, f.stat("speed")), dry)
		m.clock = map.tide.x + 10.0
		ok("à marée haute, on patauge", f.speed_now() < dry * 0.7, f.speed_now())
		f.global_position = Vector3(0, 0.05, 0)
		ok("les ponts restent rapides", is_equal_approx(f.speed_now(), dry))
		m.fighters.erase(f)
		f.queue_free()
	m.started = false


## Distance d'un lieu dans un quadrillage.
func near(d: Dictionary, p: Vector3) -> float:
	var best := INF
	for c in d:
		if Vector2(c.x - p.x, c.y - p.z).length() < 3.0:
			best = minf(best, d[c])
	return best


func flood(from: Vector3) -> Dictionary:
	var out := {Vector2i(roundi(from.x), roundi(from.z)): 0.0}
	var todo: Array = out.keys()
	while not todo.is_empty():
		var next := []
		for c in todo:
			for s in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
				var q: Vector2i = c + s
				if out.has(q) or not m.inside(Vector3(q.x, 0, q.y), 1.0) or not m.is_free(Vector3(q.x, 0.1, q.y)) or m.in_lava(Vector3(q.x, 0, q.y)):
					continue
				out[q] = out[c] + 2.0
				next.append(q)
		todo = next
	return out
