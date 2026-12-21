extends RefCounted
## La guerre des continents, sur le serveur : qui tient quoi, qui attaque, et où se joue la prochaine bataille.
## On n'attaque qu'un territoire voisin d'un des siens. Le vainqueur garde l'initiative ; tenir les six gagne le continent.

static var file := "user://guerre.json"
static var seats := {}        # équipe de chaque joueur à la dernière bataille, pour la lui rendre


static func all() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://continents.json"))


static func find(id: String) -> Dictionary:
	for c in all():
		if c.id == id:
			return c
	return {}


## Continent d'une carte, ou rien pour une carte d'essai.
static func of(map: String) -> String:
	for c in all():
		if c.territoires.any(func(t): return t.carte == map):
			return c.id
	return ""


## État de départ : trois territoires chacun, Aurore attaque.
static func fresh(id: String) -> Dictionary:
	var c := find(id)
	var s := {"id": id, "owner": {}, "attacker": 0, "target": "", "battles": 0, "conquered": -1, "open": []}
	for t in c.territoires:
		s.owner[t.carte] = int(t.camp)
	_next(s)
	return s


## Territoires ennemis voisins de ceux d'une équipe.
static func front(s: Dictionary, team: int) -> Array:
	var out := []
	for l in find(s.id).liens:
		for k in 2:
			if int(s.owner[l[k]]) == team and int(s.owner[l[1 - k]]) != team and not out.has(l[1 - k]):
				out.append(l[1 - k])
	return out


static func held(s: Dictionary, team: int) -> int:
	return s.owner.values().filter(func(o): return int(o) == team).size()


static func _next(s: Dictionary) -> void:
	s.open = front(s, int(s.attacker))
	if not s.open.has(s.target):
		s.target = s.open.pick_random() if not s.open.is_empty() else ""


## Une bataille est finie. Rend le nouvel état ; « conquered » vaut l'équipe qui vient de gagner le continent, ou -1.
static func after(old: Dictionary, winner: int) -> Dictionary:
	var s := old.duplicate(true)
	s.owner[s.target] = winner
	s.battles = int(s.battles) + 1
	s.attacker = winner
	if held(s, winner) == s.owner.size():
		s.conquered = winner
		s.open = []
		s.target = ""
		return s
	s.target = ""
	_next(s)
	return s


## Continent suivant, une fois celui-ci conquis.
static func beyond(id: String) -> String:
	var l := all()
	for i in l.size():
		if l[i].id == id:
			return l[(i + 1) % l.size()].id
	return l[0].id


static func load_state(id: String) -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else null
	if d is Dictionary and d.get(id) is Dictionary:
		var s: Dictionary = d[id]
		var f := fresh(id)
		# un fichier abîmé ou d'une ancienne version ne doit pas bloquer la guerre
		if s.get("owner") is Dictionary and s.owner.keys().all(func(k): return f.owner.has(k)) and s.owner.size() == f.owner.size():
			for k in ["attacker", "battles", "conquered"]:
				s[k] = int(s.get(k, f[k]))
			s.id = id
			s.target = str(s.get("target", ""))
			if s.conquered < 0:
				_next(s)
				if s.target != "":
					return s
	return fresh(id)


static func save(s: Dictionary) -> void:
	var d = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else {}
	if not d is Dictionary:
		d = {}
	d[s.id] = s
	var out := FileAccess.open(file, FileAccess.WRITE)
	if out:
		out.store_string(JSON.stringify(d, " "))
