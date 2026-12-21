extends Node
## Vérifie la règle du territoire : majorité, recul, égalité, prolongation, fin.
## godot --headless --fixed-fps 60 --path . -- --server --port=24579 --capture

var m
var bad := 0


func ok(what: String, good: bool, info = "") -> void:
	if not good:
		bad += 1
	print("OK    " if good else "ECHEC ", what, "  ", info)


func wait(s: float) -> void:
	for i in int(s * 60):
		await get_tree().physics_frame


func own(l: Array) -> void:
	for i in l.size():
		m.bastions[i].owner = l[i]
		m.bastions[i].cap = 0.0 if l[i] < 0 else (-1.0 if l[i] == 0 else 1.0)


func _ready() -> void:
	await wait(0.2)
	m.started = true
	m.wave_t = 9999.0
	m.beast_t = 9999.0
	m.map.capture = 10.0
	ok("le défenseur possède tout au départ", m.bastions.all(func(b): return b.owner == 1))
	await wait(1.0)
	ok("rien ne bouge sans attaque", m.grip == 0.0)
	var f = m._add_fighter(m.next_id, 0, "rugmar", "Test")
	m.next_id += 1
	f.global_position = m.bastions[0].pos + Vector3(3, 0.1, 3)
	await wait(10.0)
	ok("seul sur un point : il devient neutre", m.bastions[0].owner == -1, m.bastions[0].cap)
	await wait(10.0)
	ok("puis il est pris", m.bastions[0].owner == 0)
	f.global_position = m.map.bases[0]
	await wait(5.0)
	ok("il reste pris quand on s'en va", m.bastions[0].owner == 0)
	ok("un point sur trois ne suffit pas", m.grip == 0.0)
	own([0, 0, 1])
	await wait(4.0)
	ok("majorité : le compte à rebours avance", absf(m.grip - 0.4) < 0.03, m.grip)
	own([0, -1, 1])
	await wait(2.0)
	ok("égalité : il est figé", absf(m.grip - 0.4) < 0.03, m.grip)
	own([0, 1, 1])
	await wait(1.0)
	ok("défenseur majoritaire : il recule", absf(m.grip - 0.2) < 0.03, m.grip)
	await wait(1.5)
	ok("territoire sécurisé", m.grip == 0.0 and m.stats.secured == 1)
	own([0, 0, 0])
	await wait(2.0)
	ok("tous les points : plus rapide", absf(m.grip - 0.3) < 0.03, m.grip)
	own([0, 0, 1])
	m.clock = m.D.TIME_LIMIT
	await wait(1.0)
	ok("prolongation tant que la capture avance", not m.over and m.extra)
	await wait(7.0)
	ok("fin du compte à rebours : l'attaquant gagne tout", m.over and m.winner == 0 and m.bastions.all(func(b): return b.owner == 0))
	m.over = false
	m.grip = 0.5
	own([0, 1, 1])
	await wait(0.1)
	ok("temps écoulé sans majorité : le défenseur garde", m.over and m.winner == 1)
	print("BILAN ", "tout est bon" if bad == 0 else "%d échec(s)" % bad)
	get_tree().quit(bad)
