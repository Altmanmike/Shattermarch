extends StaticBody3D
## Mur destructible et temporaire. Le serveur décide de sa disparition.

var m
var id := 0
var team := 0
var hp := 300.0
const Rendu := preload("res://scripts/rendu.gd")
var life := 12.0
var size := Vector3.ONE


func setup(match_node, t: int, dims: Vector3, health: float, duration: float, bridge := false) -> void:
	m = match_node
	size = dims
	team = t
	hp = health
	life = duration
	collision_layer = 4
	collision_mask = 0
	if bridge:
		_bridge()
		return
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position.y = size.y / 2
	add_child(cs)
	if m.headless:
		return
	var up: Node3D = Rendu.thing(self, "mur", Vector3(0, -size.y, 0), Vector3(size.x / 8.0, size.y / 3.0, size.z / 0.8), 0.0, m.D.TEAM_COLOR[t])
	create_tween().tween_property(up, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)      # il jaillit de terre


## Pont de glace : deux rampes et un tablier assez haut pour passer un mur de bastion.
func _bridge() -> void:
	var flat := 2.0
	var run := size.z / 2 - flat
	var slope := atan(size.y / run)
	for part in [[0.0, size.y - 0.2, 0.0, flat * 2 - 0.1], [-1.0, size.y / 2 - 0.15, flat + run / 2 - 0.13, run / cos(slope)], [1.0, size.y / 2 - 0.15, flat + run / 2 - 0.13, run / cos(slope)]]:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(size.x, 0.4, part[3])
		cs.shape = b
		cs.position = Vector3(0, part[1], part[2] * (part[0] if part[0] != 0.0 else 1.0))
		cs.rotation.x = slope * part[0]
		add_child(cs)
		if m.headless:
			continue
		m.box(cs, b.size, Vector3.ZERO, Color("bcd6ea")).material_override = Rendu.matter("objet", {"team": Color("a8d4ee"), "ice": 1.0, "plain": 1.0})
		for z in range(int(part[3] / 1.3)):         # des cristaux le long des bords
			for x in [-1, 1]:
				Rendu.thing(cs, "glace", Vector3(size.x / 2 * x, 0.1, -part[3] / 2 + 0.7 + z * 1.3), Vector3.ONE * randf_range(0.55, 0.95), randf() * TAU, Color.WHITE, {"ice": 1.0})
		for x in [-1, 1]:
			m.box(cs, Vector3(0.12, 0.3, part[3]), Vector3(size.x / 2 * x, 0.25, 0), m.D.TEAM_COLOR[team])


func _physics_process(delta: float) -> void:
	if not m.server:
		return
	life -= delta
	if life <= 0.0 or hp <= 0.0:
		if hp <= 0.0:
			m.stats.walls_broken += 1
		m.wall_gone.rpc(id, hp <= 0.0)


func hurt(amount: float, src) -> void:
	var up := hp > 0.0
	hp -= amount * (1.5 if src and src.bag.has("LP") else 1.0)
	if up and hp <= 0.0 and src and src.get("hero") == "tobrec":
		src.cds[2] = 0.0
		src.cds[1] = maxf(0.0, src.cds[1] - 6.0)
