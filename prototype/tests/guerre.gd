extends Node
## Vérifie les continents : cartes présentes, voisins, front, initiative, conquête, fichier abîmé.
## godot --headless --path . -- --server --port=24580 --guerre --batailles=1

var m
var bad := 0


func ok(what: String, good: bool, info = "") -> void:
	if not good:
		bad += 1
	print("OK    " if good else "ECHEC ", what, "  ", info)


func _ready() -> void:
	var W = m.War
	W.file = "user://guerre_essai.json"
	var seen := []
	for c in W.all():
		print("--- ", c.nom)
		ok("six territoires", c.territoires.size() == 6)
		for t in c.territoires:
			ok("carte %s présente, une seule fois" % t.carte, not m.read_map(t.carte).is_empty() and not t.carte in seen)
			seen.append(t.carte)
		var near := [c.territoires[0].carte]
		for k in 6:
			for l in c.liens:
				for s in 2:
					if l[s] in near and not l[1 - s] in near:
						near.append(l[1 - s])
		ok("tout se rejoint", near.size() == 6)
		var s: Dictionary = W.fresh(c.id)
		ok("trois contre trois", W.held(s, 0) == 3 and W.held(s, 1) == 3)
		ok("on attaque un voisin ennemi", s.target in W.front(s, 0) and int(s.owner[s.target]) == 1, s.target)
		var hold: Dictionary = W.after(s, 1)
		ok("le défenseur tient : il prend l'initiative", hold.attacker == 1 and W.held(hold, 1) == 3 and int(hold.owner[hold.target]) == 0, hold.target)
		var n := 0
		while s.conquered < 0 and n < 10:
			s = W.after(s, 0)
			n += 1
		ok("trois victoires de suite : continent conquis", n == 3 and s.conquered == 0, n)
		for seed_ in 300:         # longues guerres au hasard : toujours une cible valable
			var g: Dictionary = W.fresh(c.id)
			for k in 60:
				g = W.after(g, randi() % 2)
				if g.conquered >= 0:
					break
				if not g.target in W.front(g, g.attacker) or g.open.is_empty():
					ok("toujours une cible", false, g)
					break
		W.save(hold)
		ok("la guerre reprend où elle en était", str(W.load_state(c.id).owner) == str(W.load_state(c.id).owner) and W.load_state(c.id).attacker == 1 and W.load_state(c.id).target == hold.target)
	ok("les trois continents se suivent", W.beyond("brisemarche") == "givrombre" and W.beyond("givrombre") == "solambre" and W.beyond("solambre") == "brisemarche")
	for junk in ["pas du json", "[1,2]", "{\"brisemarche\": {\"owner\": {\"base\": 0}}}"]:
		var f := FileAccess.open(W.file, FileAccess.WRITE)
		f.store_string(junk)
		f.close()
		ok("fichier abîmé : on repart de zéro", W.held(W.load_state("brisemarche"), 0) == 3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(W.file))
	print("BILAN ", "tout est bon" if bad == 0 else "%d échec(s)" % bad)
	get_tree().quit(bad)
