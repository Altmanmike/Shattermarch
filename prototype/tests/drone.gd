extends Node
## TEST DE CHARGE UNIQUEMENT. Remplace un humain au clavier dans un client de test
## (argument --drone) pour vérifier le réseau à 20 connexions. Jamais utilisé en jeu.

var m
var f
var t := 0.0
var goal := Vector3.ZERO
var side := 1.0
var cam: Camera3D
var last := Vector3.ZERO


func _ready() -> void:
	_aim_for()
	if not m.headless:
		cam = Camera3D.new()
		f.add_child(cam)
		cam.make_current()


## Choisit un point, de préférence à reprendre ; « climb » : l'escalier à monter s'il est à l'étage.
var voted := false
var climb := []
var up := false
var top := false
var point := 0
func _aim_for() -> void:
	var l := range(m.bastions.size()).filter(func(i): return m.bastions[i].owner != f.team)
	point = l.pick_random() if not l.is_empty() else randi() % m.bastions.size()
	goal = m.bastions[point].pos
	var ways: Array = m.map.points[point].ways
	climb = ways.pick_random() if not ways.is_empty() else []


func _physics_process(delta: float) -> void:
	for e in m.texts:
		if e.has("gold") and not e.has("told"):
			e.told = true
			print("OR ", f.pseudo, " ", e.t)
	if cam:
		var back := Vector3(f.aim.x, 0, f.aim.z).normalized()
		cam.look_at_from_position(f.global_position - back * 5.0 + Vector3.UP * 2.8, f.global_position + back * 4.0 + Vector3.UP * 1.2)
	if m.over and not m.war.is_empty() and not voted and f.team == int(m.war.attacker) and not m.war.open.is_empty():
		voted = true
		m.vote.rpc_id(1, m.war.open[0])
	if not m.started or m.over or f.dead:
		return
	t -= delta
	var target = null
	var best := 22.0
	for e in m.targets(f.team):
		var d: float = e.global_position.distance_to(f.global_position) + (8.0 if e.get("pseudo") == null else 0.0)
		if e.visible and d < best:
			best = d
			target = e
	var d := 99.0
	var to: Vector3 = goal + Vector3(2, 0, 3) - f.global_position
	if f.global_position.y < goal.y - 1.5:
		top = false
	elif not climb.is_empty() and Vector2(f.global_position.x - climb[1].x, f.global_position.z - climb[1].z).length() < 1.2:
		top = true
	if not climb.is_empty() and not top:
		var foot: Vector3 = climb[0] - f.global_position
		foot.y = 0
		if f.global_position.y > 0.5 or foot.length() < 1.2:
			up = true
		to = (climb[1] if up else climb[0]) - f.global_position
	else:
		up = false
	if m.bastions[point].owner == f.team and randf() < 0.004:
		_aim_for()
	if target:
		d = target.global_position.distance_to(f.global_position)
		f.aim = (target.global_position + Vector3.UP * 1.1 - f.global_position - Vector3.UP * 1.3).normalized()
		if not f.info.has("shot"):
			to = target.global_position - f.global_position
	elif to.length() > 1.0:
		f.aim = to.normalized()
	to.y = 0
	var dir: Vector3 = to.normalized() if to.length() > 1.5 else f.aim.cross(Vector3.UP) * side
	var a: Vector3 = f.global_position + Vector3.UP * 0.8
	for deg in ([0] if up else [0, 40, 80, 120]):
		var r: Vector3 = dir.rotated(Vector3.UP, deg_to_rad(deg) * side)
		if m.ray(a, a + r * 2.4, 5).is_empty():
			dir = r
			break
	f.wish = Vector3(dir.x, 0, dir.z).normalized()
	f.attack = target != null and d < f.info.range
	m.order.rpc_id(1, Vector2(f.wish.x, f.wish.z), f.aim, f.attack)
	if t <= 0.0:
		t = randf_range(0.5, 1.0)
		if f.global_position.distance_to(last) < 1.0:
			side = -side
		last = f.global_position
		if target:
			m.send("cast", str(randi() % 4))
		if f.near_shop():
			for id in ["PC", "LE", "EF", "LP"]:
				if not f.bag.has(id):
					for c in id:
						if not f.bag.has(c):
							m.send("buy", c)
					m.send("buy", id)
					break
		if f.bag.has("EF") and f.hp < f.max_hp() * 0.4:
			m.send("blink")
