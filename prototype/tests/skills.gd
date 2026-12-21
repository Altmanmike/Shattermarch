extends Node
## Vérifie les compétences une par une. Lancer :
## godot --headless --fixed-fps 60 --path . -- --server --port=24577 --skills

var m
var bad := 0


func ok(what: String, good: bool, info = "") -> void:
	print("OK    " if good else "ECHEC ", what, "  ", info)
	if not good:
		bad += 1


func wait(s: float) -> void:
	for i in int(s * 60):
		await get_tree().physics_frame


func hero(h: String, t: int, p: Vector3, look: Vector3) -> Node:
	var f = m._add_fighter(m.next_id, t, h, h)
	m.next_id += 1
	f.global_position = p
	f.aim = look.normalized()
	return f


func clean() -> void:
	for f in m.fighters.duplicate():
		f.dead = true
		f.respawn = INF
	m.fighters.clear()
	for c in m.creeps:
		c.queue_free()
	m.creeps.clear()
	m.wave_t = 9999.0
	m.beast_t = 9999.0
	for e in m.effects.list:
		e.node.queue_free()
	m.effects.list.clear()
	for i in m.walls.keys():
		m.wall_gone.rpc(i, false)


func _ready() -> void:
	await wait(0.2)
	m.started = true
	await run()
	print("BILAN ", "tout est bon" if bad == 0 else "%d échec(s)" % bad)
	get_tree().quit(bad)


func run() -> void:
	var o := Vector3(42, 0.1, 30)          # zone dégagée, hors brume et hors base
	var x := Vector3(-1, 0, 0)

	clean()
	var s = hero("seve", 0, o, x)
	var a = hero("rugmar", 0, o + Vector3(-5, 0, 0), x)
	var b = hero("vesk", 0, o + Vector3(-5, 0, 2), x)
	s.cast(0)
	a.hurt(200, null)
	ok("Lien : dégâts partagés", a.hp < 900 and b.hp < 620, [a.hp, b.hp])
	var before: float = a.hp
	s.aim = Vector3(-1, -0.26, 0).normalized()
	s.cast(1)
	var foe = hero("orsane", 1, o + Vector3(-7, 0, 0), x)
	await wait(2.0)
	ok("Racines : soin", a.hp > before, [before, a.hp])
	ok("Racines : ralentissement", foe.slow > 0.0)
	await wait(5.0)
	ok("Passif : excès en bouclier", a.barrier > 0.0 or b.barrier > 0.0, [a.barrier, b.barrier])
	a.global_position = o + Vector3(-15, 0, 0)
	b.global_position = o + Vector3(0, 0, 8)
	s.aim = x
	s.cast(2)
	ok("Appel : allié ramené", a.global_position.distance_to(s.global_position) < 2.0)
	s.cast(3)
	a.hurt(5000, foe)
	ok("Cercle : survit", not a.dead and a.hp >= 1.0, a.hp)

	clean()
	var r = hero("orsane", 0, o, x)
	foe = hero("rugmar", 1, Vector3(12, 0.1, 21), x)
	ok("Brume : ennemi caché", not m.sees(r, foe))
	r.aim = (foe.global_position - r.global_position).normalized()
	r.cast(0)
	ok("Faucon : ennemi révélé", m.sees(r, foe))
	foe.global_position = o + Vector3(-1.5, 0, 0)
	r.aim = x
	r.cast(2)
	await wait(0.2)
	ok("Collet : immobilise", foe.root > 0.0, foe.root)
	foe.global_position = o + Vector3(-12, 0, 0)
	m.make_wall(1, o + Vector3(-6, 0, 0), x, Vector3(8, 3, 0.8), 300.0, 12.0)
	var hp: float = foe.hp
	r.cast(3)
	await wait(1.0)
	ok("Carreau : traverse le mur", foe.hp < hp, [hp, foe.hp])
	r.global_position = Vector3(40, 0.1, 42)
	r.aim = (Vector3(22, 2.5, 34) - Vector3(40, 1.4, 42)).normalized()
	r.cast(1)
	await wait(1.3)
	ok("Grappin : arrive au mur", r.global_position.distance_to(Vector3(22, 0, 34)) < 6.5, r.global_position)
	foe.global_position = Vector3(40, 0.1, -30)
	r.global_position = Vector3(-15, 0.1, -30)
	foe.hp = 900.0
	r.aim = Vector3(1, -0.003, 0).normalized()
	r.still = 0.0
	r.wish = Vector3.ZERO
	await wait(1.2)
	r.attack = true
	await wait(0.1)
	r.attack = false
	await wait(1.2)
	ok("Passif : tir à 55 m immobile", foe.hp < 900.0, foe.hp)

	clean()
	var t = hero("tobrec", 0, o, x)
	a = hero("vesk", 0, o + Vector3(0, 0, 5), x)
	t.cast(0)
	ok("Tunnel : creusé", m.effects.list.any(func(e): return e.kind == "tunnel"))
	a.global_position = o + x * 2.6
	await wait(0.1)
	ok("Tunnel : un allié passe", a.global_position.x < o.x - 8.0, a.global_position)
	t.cast(1)
	foe = hero("rugmar", 1, o + Vector3(-18, 0, 0), x)
	a.global_position = o + Vector3(-1.6, 0, 1.2)
	a.aim = (foe.global_position - a.global_position - Vector3.UP * 1.3).normalized()
	a.attack = true
	await wait(0.2)
	a.attack = false
	await wait(1.4)
	ok("Mortier : un allié tire", foe.hp < 900.0, foe.hp)
	foe.global_position = o + Vector3(-5, 0, 0)
	hp = foe.hp
	t.cast(2)
	foe.global_position = o + Vector3(-5, 0, 9)
	await wait(2.2)
	ok("Bombe : suit sa cible", foe.hp < hp, [hp, foe.hp])
	m.make_wall(1, o + Vector3(-10, 0, 0), x, Vector3(8, 3, 0.8), 300.0, 30.0)
	foe.global_position = o + Vector3(-14, 0, 0)
	hp = foe.hp
	ok("Bombe en recharge", t.cds[2] > 0.0, t.cds[2])
	t.cast(3)
	await wait(1.6)
	ok("Foreuse : mur détruit", m.walls.is_empty())
	ok("Foreuse : touche derrière", foe.hp < hp or foe.dead, [hp, foe.hp])
	ok("Passif : bombe rechargée", t.cds[2] == 0.0, t.cds[2])

	clean()
	var gone = hero("tobrec", 0, o, x)
	m.fx.rpc("mortar", 0, gone.id, o, x, 20.0, 0)
	await wait(0.1)
	m.fighters.erase(gone)
	await wait(0.1)
	ok("Mortier : disparaît si Tobrec quitte la partie", m.effects.list.is_empty())
