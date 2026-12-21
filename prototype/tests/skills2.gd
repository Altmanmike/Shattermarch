extends "res://tests/skills.gd"
## Vérifie Brannoc, Isaude, Quill, Hjarn et Rikka. Lancer :
## godot --headless --fixed-fps 60 --path . -- --server --port=24577 --skills=2

const O := Vector3(42, 0.1, 30)        # zone dégagée, hors brume et hors base
const X := Vector3(-1, 0, 0)


func kinds(k: int) -> Array:
	return m.creeps.filter(func(c): return c.kind == k and not c.dead)


func ready_all(f) -> void:
	f.cds = [0.0, 0.0, 0.0, 0.0]


func run() -> void:
	await brannoc()
	await isaude()
	await quill()
	await hjarn()
	await rikka()


func brannoc() -> void:
	clean()
	var b = hero("brannoc", 0, O, X)
	await wait(0.3)
	ok("Brannoc : Souche apparaît", kinds(2).size() == 1)
	var foe = hero("orsane", 1, O + X * 14.0, X)
	m.make_wall(1, O + X * 18.0, X, Vector3(8, 3, 0.8), 300.0, 30.0)
	b.cast(0)
	await wait(0.9)
	ok("Siffle : mord et immobilise", foe.hp < 560.0 and foe.root > 0.0, [foe.hp, foe.root])
	foe.global_position = Vector3(40, 0.1, -50)
	var beast = m._add_creep(m.next_id, 2, O + X * 5.0)
	beast.home = beast.global_position
	m.next_id += 1
	var life: float = b.hp
	b.cast(1)
	ok("Dresse : refuse une bête en forme", beast.team == 2 and b.cds[1] == 0.0)
	await wait(1.5)
	ok("Passif : la bête ignore Brannoc", b.hp == life, b.hp)
	beast.hp = 100.0
	b.aim = (beast.global_position + Vector3.UP - b.global_position - Vector3.UP).normalized()
	b.cast(1)
	ok("Dresse : bête blessée ralliée", beast.team == 0 and beast.master == b, beast.hp)
	b.aim = (X + Vector3(0, -0.12, 0)).normalized()
	b.cast(2)
	await wait(3.0)
	var d: float = b.pet.global_position.distance_to(b.global_position)
	ok("Sentinelle : Souche reste au poste", b.pet.posted and d > 6.0, d)
	foe.global_position = b.pet.home + Vector3(0, 0, 9)
	foe.revealed = 0.0
	await wait(0.4)
	ok("Sentinelle : révèle l'intrus", foe.revealed > 0.0)
	b.cast(2)
	ok("Sentinelle : rappel immédiat", not b.pet.posted)
	b.cast(3)
	ok("Meute : toutes ses bêtes", b.pet.rage > 0.0 and beast.rage > 0.0)
	b.hurt(99999.0, foe)
	await wait(0.2)
	ok("Souche part avec son maître", kinds(2).is_empty())


func isaude() -> void:
	clean()
	var i = hero("isaude", 0, Vector3(45, 0.1, 30), X)
	var foe = hero("rugmar", 1, Vector3(40, 0.1, -50), X)
	i.wish = X
	await wait(3.2)
	ok("Élan : se charge en ligne droite", i.elan > 0.9, i.elan)
	ok("Élan : +40 % de vitesse", absf(i.speed_now() / i.stat("speed") - 1.4) < 0.05, i.speed_now())
	i.wish = Vector3(0, 0, 1)
	await wait(0.2)
	ok("Élan : perdu en tournant", i.elan < 0.6, i.elan)
	i.global_position = O
	i.elan = 1.0
	i.elan_dir = X
	i.wish = X
	foe.global_position = O + X * 3.0
	i.attack = true
	await wait(0.05)
	i.attack = false
	ok("Coup lancé : élan consommé en dégâts", foe.hp < 900.0 - 80.0, [foe.hp, i.elan])
	i.wish = Vector3.ZERO
	i.global_position = O
	var f2 = hero("vesk", 1, O + X * 8.0, X)
	foe.global_position = O + X * 4.0
	var h := [foe.hp, f2.hp]
	i.cast(0)
	await wait(0.8)
	ok("Percée : traverse deux ennemis", foe.hp < h[0] and f2.hp < h[1] and i.global_position.x < O.x - 9.0, i.global_position)
	foe.global_position = Vector3(40, 0.1, -50)
	f2.global_position = Vector3(44, 0.1, -50)
	i.global_position = O
	i.velocity = Vector3.ZERO
	m.make_wall(1, O + X * 5.0, X, Vector3(12, 3, 0.8), 900.0, 30.0)
	await wait(0.2)
	i.cast(1)
	await wait(1.7)
	ok("Bond : passe un mur de 3 m", i.global_position.x < O.x - 6.0 and i.is_on_floor(), i.global_position)
	i.global_position = O
	var a = hero("orsane", 0, O + X * 4.0, X)
	ready_all(i)
	i.cast(2)
	i.aim = Vector3(0, 0, 1)
	i.wish = Vector3(0, 0, 1)
	await wait(1.0)
	ok("En croupe : l'allié suit", a.carrier == i and a.global_position.distance_to(i.global_position) < 2.5, a.global_position)
	foe.global_position = a.global_position + Vector3(0, -1.1, 15)
	foe.hp = 900.0
	a.aim = Vector3(0, -0.1, 1).normalized()
	a.attack = true
	await wait(0.6)
	a.attack = false
	ok("En croupe : il tire", foe.hp < 900.0, foe.hp)
	a.jump = true
	await wait(0.1)
	ok("En croupe : Espace pour descendre", a.carrier == null)
	i.global_position = O
	i.wish = Vector3.ZERO
	a.global_position = O + Vector3(4, 0, 0)
	foe.global_position = O + X * 2.0
	foe.hp = 900.0
	i.cast(3)
	await wait(0.2)
	ok("Chevauchée : renverse et entraîne", foe.hp < 900.0 and a.haste > 0.0 and i.elan == 1.0, [foe.hp, a.haste])


func quill() -> void:
	clean()
	var q = hero("quill", 0, O, X)
	var foe = hero("orsane", 1, O + X * 12.0, -X)
	await wait(0.5)
	q.cast(0)
	var c = kinds(3)[0]
	await wait(1.0)
	ok("Reflet : court", c.global_position.distance_to(O) > 4.0, c.global_position)
	var hp: float = foe.hp
	c.global_position = O + X * 4.0
	await wait(1.5)
	ok("Reflet : ses tirs ne blessent pas", foe.hp == hp, foe.hp)
	foe.revealed = 0.0
	c.hurt(9999.0, foe)
	ok("Éclat : le briseur est repéré", foe.marked > 2.0 and kinds(3).is_empty())
	q.cast(1)
	ok("Masque : prend l'apparence de l'ennemi", q.mask == foe.id, q.mask)
	var soldier = m._add_creep(m.next_id, 1, O + Vector3(0, 0, 4))
	m.next_id += 1
	await wait(0.6)
	ok("Masque : trompe les soldats", soldier.target != q)
	soldier.vanish()
	q.attack = true
	await wait(0.1)
	q.attack = false
	ok("Masque : tombe en attaquant", q.mask == 0)
	q.cast(2)
	ok("Leurre : faux mur posé", m.effects.at("fake0", O + X * 3.2, 0.5) and m.walls.is_empty())
	await wait(0.2)
	foe.global_position = O + X * 3.2
	await wait(0.1)
	ok("Leurre : s'efface au toucher", not m.effects.at("fake0", O + X * 3.2, 0.5))
	foe.global_position = Vector3(40, 0.1, -50)
	ready_all(q)
	q.cast(2)
	ok("Leurre : puis faux mortier", m.effects.at("fake1", O + X * 1.6, 1.5))
	ok("Leurre : ne tire pas", m.effects.mortar_for(q) == null)
	var a = hero("rugmar", 0, O + Vector3(0, 0, 5), X)
	q.cast(3)
	ok("Galerie : deux reflets par allié", kinds(3).size() == 4, kinds(3).size())
	ok("Galerie : ils imitent chacun", kinds(3).filter(func(k): return k.look == a.id).size() == 2)
	await wait(8.2)
	ok("Galerie : finit après 8 s", kinds(3).is_empty())
	ready_all(q)
	q.cast(0)
	var r = hero("orsane", 1, O + Vector3(2, 0, 2), X)
	r.aim = Vector3(-0.2, -1, 0).normalized()
	q.mask = r.id
	q.mask_t = 9.0
	r.cast(0)
	ok("Faucon d'Orsane : montre le vrai", q.mask == 0 and kinds(3).is_empty())


func hjarn() -> void:
	clean()
	var h = hero("hjarn", 0, O, X)
	var foe = hero("rugmar", 1, O + X * 8.0, X)
	h.aim = Vector3(-8, -1.3, 0).normalized()
	h.cast(0)
	await wait(0.1)
	foe.wish = Vector3(0, 0, 1)
	await wait(0.5)
	foe.wish = Vector3.ZERO
	var z: float = foe.global_position.z
	await wait(0.4)
	ok("Nappe : on glisse sans s'arrêter", foe.ice > 0.0 and foe.global_position.z > z + 0.4, foe.global_position.z - z)
	var h2 = hero("hjarn", 1, foe.global_position + Vector3(0, 0, 4), X)
	await wait(0.3)
	ok("Pas sûr : protégé par un Hjarn allié", foe.ice <= 0.0, foe.ice)
	foe.global_position = Vector3(40, 0.1, -50)
	h2.global_position = Vector3(44, 0.1, -50)
	# pont par-dessus un vrai mur de bastion (nord-est du bastion Sud)
	var mid := Vector3(0, 0, 42) + Vector3(cos(PI / 4), 0, sin(PI / 4)) * 11.0
	var inward := Vector3(-cos(PI / 4), 0, -sin(PI / 4))
	h.global_position = mid - inward * 8.2 + Vector3.UP * 0.1
	h.aim = inward.rotated(Vector3.UP, 0.0)
	var side := inward.cross(Vector3.UP) * 2.2
	h.global_position += side
	h.cast(1)
	h.wish = inward
	var top := 0.0
	for n in 36:
		await wait(0.1)
		top = maxf(top, h.global_position.y)
	h.wish = Vector3.ZERO
	var past: float = (h.global_position - mid).dot(inward)
	ok("Pont : franchit un mur de bastion", top > 4.0 and past > 6.0 and h.global_position.y < 1.5, [top, past, h.global_position.y])
	var w = m.walls.values()[0]
	w.hurt(9999.0, foe)
	await wait(0.1)
	ok("Pont : destructible", m.walls.is_empty())
	h.global_position = Vector3(12, 0.1, 30)
	foe.global_position = Vector3(12, 0.1, 21)
	ok("Gel : ennemi d'abord caché", not m.sees(h, foe))
	h.aim = Vector3(0, -1.3, -9).normalized()
	h.cast(2)
	await wait(0.05)
	ok("Gel : ennemi visible et immobilisé", m.sees(h, foe) and foe.root > 0.5, foe.root)
	ready_all(h)
	h.global_position = O
	h.aim = Vector3(0, -0.3, 1).normalized()
	h.cast(2)
	ok("Gel : refusé hors de la brume", h.cds[2] == 0.0)
	h.global_position = Vector3(6, 0.1, 42)
	foe.global_position = Vector3(5, 0.1, 44)
	h.global_position = Vector3(12, 0.1, 42)
	m.bastions[2].owner = 0
	m.bastions[2].cap = -1.0
	h.cast(3)
	foe.cds[0] = 5.0
	await wait(3.0)
	ok("Grand hiver : bastion imprenable", m.bastions[2].cap == -1.0, m.bastions[2].cap)
	ok("Grand hiver : recharges ralenties", absf(foe.cds[0] - 3.5) < 0.15, foe.cds[0])
	h.global_position = O
	await wait(7.0)
	ok("Grand hiver : fini, la capture reprend", m.bastions[2].cap > -1.0, m.bastions[2].cap)


func rikka() -> void:
	clean()
	var r = hero("rikka", 0, O, X)
	var foe = hero("rugmar", 1, O + X * 8.0, X)
	var g := [r.gold, foe.gold]
	r.attack = true
	await wait(0.4)
	r.attack = false
	ok("Passif : vole de l'or", r.stolen > 0.0 and foe.gold < g[1] + 2.0, [r.stolen, foe.gold])
	r.stolen = 300.0 * m.D.GOLD_SCALE
	var before: float = foe.gold
	r.W.steal(r, foe)
	ok("Passif : plafonné", foe.gold == before)
	r.cast(0)
	foe.global_position = O + X * 2.0
	before = foe.gold
	await wait(0.1)
	ok("Bourse : paie mais repère", foe.gold > before + 60.0 and foe.marked > 7.0, [foe.gold - before, foe.marked])
	foe.global_position = O + X * 8.0
	foe.gold = 1000.0
	r.cast(1)
	ok("Dette : posée", foe.debt_t > 7.0)
	before = r.gold
	foe.hurt(99999.0, r)
	ok("Dette : encaissée", foe.gold < 700.0 and r.gold > before + 800.0, [foe.gold, r.gold - before])
	ok("Boutique fermée sans étal", not r.near_shop())
	r.cast(2)
	ok("Étal : boutique ouverte sur place", r.near_shop())
	r.gold = 100.0
	r.cast(3)
	ok("Contrat : refusé sans or", kinds(4).is_empty() and r.cds[3] == 0.0)
	r.gold = 900.0
	r.cast(3)
	ok("Contrat : cinq soldats pour 500 or", kinds(4).size() == 5 and r.gold == 400.0, r.gold)
	await wait(10.2)
	ok("Étal : fermé après 10 s", not r.near_shop())
	var enemy = hero("vesk", 1, O + X * 6.0, X)
	await wait(3.0)
	ok("Contrat : ils attaquent", enemy.hp < 620.0, enemy.hp)
	await wait(17.5)
	ok("Contrat : partent après 30 s", kinds(4).is_empty())
