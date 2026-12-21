extends RefCounted
## Deuxième vague : Brannoc, Isaude, Quill, Hjarn et Rikka. Tout s'exécute sur le serveur.

const D := preload("res://scripts/data.gd")
const FAKE := ["Faux mur", "Faux mortier", "Faux collet"]
const UP := Vector3.UP


# --- chaque image -------------------------------------------------------------
static func tick(f, delta: float) -> void:
	for k in ["ice", "chill", "haste", "marked", "debt_t", "mask_t", "ride_t"]:
		f.set(k, maxf(0.0, f.get(k) - delta))
	if f.marked > 0.0:
		f.revealed = maxf(f.revealed, 0.2)
	if f.mask > 0 and f.mask_t <= 0.0:
		f.mask = 0
	match f.hero:
		"brannoc": _pet_tick(f, delta)
		"isaude": _elan_tick(f, delta)
		"quill":
			f.look_cd -= delta
			if f.look_cd <= 0.0:
				f.look_cd = 0.3
				var e = _aimed(f, f.m.heroes(f.team), 40.0, 0.5)
				if e:
					f.last_seen = e
		"rikka":
			f.steal_t -= delta
			if f.steal_t <= 0.0:
				f.steal_t = 60.0
				f.stolen = 0.0


## Deuxième appui sur une compétence déjà posée : pas de recharge à attendre.
static func recast(f, i: int) -> bool:
	if f.hero == "brannoc" and i == 2 and _has_pet(f) and f.pet.posted:
		f.pet.posted = false
		return true
	return false


static func cast(f, i: int, dir: Vector3) -> bool:
	var m = f.m
	var here: Vector3 = f.m.feet(f)
	match f.hero + str(i):
		"brannoc0":
			var e = _aimed(f, m.targets(f.team), 24.0, 0.85)
			if e == null or not _has_pet(f):
				return false
			f.pet.leap(e)
		"brannoc1":
			var prey: Array = m.creeps.filter(func(c): return c.team != f.team and c.master == null and c.kind < 7 and c.hp < c.max_hp() * 0.5)
			var e = _aimed(f, prey, 10.0, 0.6)
			if e == null:
				return false
			var mine: Array = m.creeps.filter(func(c): return c.master == f and c.kind in [0, 1, 5, 6])
			if mine.size() >= 2:
				mine[0].vanish()
			e.tame(f, 40.0)
			m.burst.rpc(e.global_position + UP, Color("a8e07a"), 1.4)
		"brannoc2":
			if not _has_pet(f):
				return false
			f.pet.posted = true
			f.pet.home = f._ground(15.0)
			f.pet.target = null
		"brannoc3":
			for c in m.creeps:
				if c.master == f:
					c.rage = 10.0
			m.burst.rpc(f.global_position + UP, Color("a8e07a"), 3.0)
		"isaude0":
			f.lance_dmg = 70.0 + 110.0 * f.elan + f.stat("pow")
			f.lance_t = 0.55
			f.hit.clear()
			f.charge_dir = dir
			f.elan = 0.0
		"isaude1":
			if not f.is_on_floor():
				return false
			f.bond_t = 1.7
			f.charge_dir = dir
			f.velocity.y = 14.5
		"isaude2":
			var l: Array = f._aimed_allies(8.0).filter(func(a): return a.carrier == null and a.hero != "isaude")
			if l.is_empty():
				return false
			l[0].carrier = f
			l[0].carried_t = 6.0
			m.stats.rides += 1
		"isaude3":
			f.ride_t = 8.0
			f.hit.clear()
		"quill0":
			_copy(f, f, here + dir.cross(UP) * 0.8, 10.0, false).goal = here + dir * 40.0
		"quill1":
			if f.last_seen == null or not m.fighters.has(f.last_seen):
				return false
			f.mask = f.last_seen.id
			f.mask_t = 10.0
			m.burst.rpc(f.global_position + UP, Color("e8ecee"), 1.2)
		"quill2":
			m.fx.rpc("fake%d" % f.fake, f.team, f.id, here + dir * (3.2 if f.fake == 0 else 1.6), dir, 20.0, 0)
			f.fake = (f.fake + 1) % 3
		"quill3":
			for a in m.allies(f.team):
				if a.global_position.distance_to(f.global_position) < 15.0:
					for s in [-1.0, 1.0]:
						var off: Vector3 = Vector3(a.aim.x, 0, a.aim.z).normalized().cross(UP) * 2.6 * s
						_copy(f, a, a.global_position + off, 8.0, true).goal = off
		"hjarn0":
			m.fx.rpc("ice", f.team, f.id, f._ground(12.0), dir, 8.0, 0)
		"hjarn1":
			m.make_wall(f.team, here + dir * 8.2, dir, Vector3(3, 4.3, 14), 350.0, 12.0, true)
		"hjarn2":
			var p: Vector3 = f._ground(14.0)
			if not _mist_near(m, p):
				return false
			for e in m.heroes(f.team):
				if e.global_position.distance_to(p) < 7.0 and e.in_mist():
					e.root = maxf(e.root, 1.0)
					m.stats.frozen += 1
			m.fx.rpc("freeze", f.team, f.id, p, dir, 8.0, 0)
		"hjarn3":
			m.fx.rpc("winter", f.team, f.id, here, dir, 8.0, 0)
		"rikka0":
			m.fx.rpc("purse", f.team, f.id, here + dir * 2.0, dir, 40.0, 0)
		"rikka1":
			var e = _aimed(f, m.heroes(f.team), 22.0, 0.85)
			if e == null:
				return false
			e.debt_t = 8.0
			e.debt_src = f
			m.tell_team(f.team, "%s est endetté : 8 s pour le faire tomber" % e.pseudo)
		"rikka2":
			m.fx.rpc("stall", f.team, f.id, here + dir * 2.2, dir, 10.0, 0)
		"rikka3":
			if f.gold < D.CONTRACT:
				if m.by_peer.has(f.peer):
					m.say.rpc_id(f.peer, "Il faut %d or pour le contrat" % D.CONTRACT, Color("ff9a86"))
				return false
			f.gold -= D.CONTRACT
			for n in 5:
				var c = m._add_creep(m.next_id, f.team, here + dir.rotated(UP, (n - 2) * 0.5) * 2.2 + UP * 0.1, 4)
				m.next_id += 1
				c.master = f
				c.life = 30.0
	return true


# --- outils -------------------------------------------------------------------
## Cible la mieux visée, à portée, visible et sans obstacle.
static func _aimed(f, l: Array, reach: float, least: float):
	var best = null
	var score := least
	for e in l:
		var d: Vector3 = e.global_position - f.global_position
		var s: float = f.aim.dot(d.normalized())
		if d.length() < reach and s > score and f.m.sees(f, e) and f.m.clear(f, e):
			best = e
			score = s
	return best


static func _has_pet(f) -> bool:
	return f.pet != null and is_instance_valid(f.pet) and not f.pet.dead


static func _mist_near(m, p: Vector3) -> bool:
	for o in [Vector3.ZERO, Vector3(5, 0, 0), Vector3(-5, 0, 0), Vector3(0, 0, 5), Vector3(0, 0, -5)]:
		if m.in_mist_zone(p + o) or m.in_pocket(p + o):
			return true
	return false


static func _copy(f, who, p: Vector3, life: float, follow: bool) -> Node:
	var c = f.m._add_creep(f.m.next_id, f.team, p + UP * 0.1, 3, who.id)
	f.m.next_id += 1
	c.master = who
	c.life = life
	c.follow = follow
	f.m.stats.copies += 1
	return c


static func _pet_tick(f, delta: float) -> void:
	if _has_pet(f):
		return
	f.pet_t -= delta
	if f.pet_t > 0.0:
		return
	f.pet = f.m._add_creep(f.m.next_id, f.team, f.global_position + f.body.global_transform.basis.x * 1.5 + UP * 0.1, 2)
	f.m.next_id += 1
	f.pet.master = f
	f.pet_t = 20.0


# --- Isaude -------------------------------------------------------------------
static func _elan_tick(f, delta: float) -> void:
	if f.ride_t > 0.0:
		f.elan = 1.0
		_trample(f)
		return
	if f.bond_t > 0.0 or f.lance_t > 0.0:
		return
	var w: Vector3 = f.wish
	if w.length() < 0.1 or f.root > 0.0 or f.stun > 0.0:
		f.elan = maxf(0.0, f.elan - 3.0 * delta)
		return
	if f.elan_dir.dot(w) > 0.9:
		f.elan = minf(1.0, f.elan + delta / 3.0)
	else:
		f.elan = maxf(0.0, f.elan - 4.0 * delta)
	f.elan_dir = f.elan_dir.lerp(w, minf(1.0, 6.0 * delta)).normalized()
	if f.is_on_wall() and f.get_real_velocity().length() < f.speed_now() * 0.5:
		f.elan = 0.0


static func _trample(f) -> void:
	for e in f.m.targets(f.team):
		if e.global_position.distance_to(f.global_position) < 2.3 and f.m.clock - f.hit.get(e.id, -9.0) > 1.5:
			f.hit[e.id] = f.m.clock
			var away: Vector3 = e.global_position - f.global_position
			away.y = 0
			e.knock = (away.normalized() + f.wish).normalized() * 13.0
			e.knock_t = 0.3
			e.hurt(110.0 + f.stat("pow"), f)
	for a in f.m.allies(f.team):
		if a != f and a.global_position.distance_to(f.global_position) < 8.0:
			a.haste = 0.3


static func lance_hits(f) -> void:
	for e in f.m.targets(f.team):
		if not f.hit.has(e.id) and e.global_position.distance_to(f.global_position) < 2.3:
			f.hit[e.id] = f.m.clock
			f.m.burst.rpc(e.global_position + UP, Color("ffe2a8"), 0.8)
			e.hurt(f.lance_dmg, f)


## Allié en croupe : il suit la monture, vise et attaque librement.
static func carried(f, delta: float) -> void:
	var c = f.carrier
	f.carried_t -= delta
	f.stun = maxf(0.0, f.stun - delta)
	if f.carried_t <= 0.0 or f.jump or c.dead or not f.m.fighters.has(c) or f.global_position.distance_to(c.global_position) > 6.0:
		f.carrier = null
		f.jump = false
		if f.global_position.distance_to(c.global_position) < 6.0:
			f.global_position = c.global_position + UP * 0.2
		f.velocity = Vector3.ZERO
		return
	f.global_position = c.global_position + UP * 1.45 + c.body.global_transform.basis.z * 0.35
	f.velocity = Vector3.ZERO
	if f.attack and f.stun <= 0.0 and f.atk_cd <= 0.0:
		f._basic()
	if Vector2(f.aim.x, f.aim.z).length() > 0.01:
		f.body.rotation.y = atan2(-f.aim.x, -f.aim.z)


# --- Hjarn : glisse -----------------------------------------------------------
static func slide(f, flat: Vector3, delta: float) -> Vector3:
	if f.ice <= 0.0:
		f.glide = flat
		return flat
	if f.is_on_wall():
		f.glide = Vector3(f.get_real_velocity().x, 0, f.get_real_velocity().z)
	if flat.length() > 0.1:
		f.glide = f.glide.move_toward(flat, 5.0 * delta)
	return f.glide


static func sure_footed(m, f) -> bool:
	for a in m.allies(f.team):
		if a.hero == "hjarn" and a.global_position.distance_to(f.global_position) < 8.0:
			return true
	return false


# --- Rikka : or ---------------------------------------------------------------
static func steal(f, e) -> void:
	var g: float = minf(minf(5.0 * D.GOLD_SCALE, e.gold), 300.0 * D.GOLD_SCALE - f.stolen)
	if g <= 0.0:
		return
	e.gold -= g
	f.stolen += g
	f.earn(g)
	f.m.stats.stolen += g


## Une cible endettée tombe : son or est partagé entre ceux qui ont aidé et Rikka.
static func collect(e, who: Array) -> void:
	if e.debt_t <= 0.0 or e.debt_src == null:
		return
	var l := who.duplicate()
	if not l.has(e.debt_src):
		l.append(e.debt_src)
	var g: float = minf(150.0 * D.GOLD_SCALE, e.gold)
	e.gold -= g
	e.debt_t = 0.0
	for h in l:
		h.earn(g / l.size())
	e.m.stats.debts += 1
	e.m.tell_team(e.debt_src.team, "Dette payée : %d or pris à %s" % [int(g), e.pseudo])


# --- affichage : phrase d'état et nom de la compétence R ----------------------
static func note(f) -> String:
	if f.carrier:
		return "En croupe, Espace pour descendre"
	if f.debt_t > 0.0:
		return "Endetté : %d s" % ceili(f.debt_t)
	if f.marked > 0.0:
		return "Repéré : %d s" % ceili(f.marked)
	if f.chill > 0.0:
		return "Grand hiver : recharges ralenties"
	if f.ice > 0.0:
		return "Sol gelé"
	if f.mask > 0:
		var o = f.m.find_fighter(f.mask)
		return "Masque de %s : %d s" % [o.pseudo if o else "?", ceili(f.mask_t)]
	match f.hero:
		"isaude":
			return "Élan %d %%" % int(f.elan * 100.0)
		"brannoc":
			return "" if f.dead else ("Souche : %d vie" % int(f.pet.hp) if _has_pet(f) else "Souche revient dans %d s" % ceili(maxf(0.0, f.pet_t)))
		"quill":
			return "Masque prêt : %s" % f.last_seen.pseudo if f.last_seen and f.cds[1] <= 0.0 else ""
	return ""


static func label(f) -> String:
	if f.hero == "quill":
		return FAKE[f.fake]
	if f.hero == "brannoc" and _has_pet(f) and f.pet.posted:
		return "Rappeler"
	return ""
