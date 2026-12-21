extends CharacterBody3D
## Seule IA du jeu : soldats, mages et lourds sur les voies, créatures de brume en patrouille, et ce que les héros dirigent
## (Souche et bêtes dressées de Brannoc, reflets de Quill, soldats engagés par Rikka).

const D := preload("res://scripts/data.gd")
const Bodies := preload("res://scripts/bodies.gd")
enum { SOLDIER, BEAST, PET, COPY, ELITE, MAGE, HEAVY, BEHEMOTH, RODEUR, ECLAIREUR }     # les trois derniers : monstres de la tanière

var m
var id := 0
var team := 2
var kind := SOLDIER
var look := 0                 # reflet : identifiant du héros imité
var info: Dictionary
var hp := 1.0
var dead := false
var bag: Array = []
var path: Array = []
var patrol: Array = []        # boucle d'une créature ; « home » avance dessus
var patrol_i := 0
var post := Vector3.ZERO      # place dans le groupe
var rest := 0.0
var wind := 0.0               # coup lancé, pas encore porté
var wind_on = null
var home := Vector3.ZERO
var target = null
var think := 0.0
var go := Vector3.ZERO
var atk_cd := 0.0
var stun := 0.0
var silence := 0.0
var root := 0.0
var slow := 0.0
var knock := Vector3.ZERO
var knock_t := 0.0
var charge_t := 0.0
var helpers := {}
var side := 1.0
# créature dirigée par un héros
var master = null
var life := INF
var rage := 0.0
var posted := false
var leap_t := 0.0
var leap_on = null
var goal := Vector3.ZERO      # reflet : destination, ou écart avec le héros suivi
var follow := false
var swing := 0.0
var smell_t := 0.0
var hidden := false           # enterré dans sa tanière : ni vu, ni touché
var calm := 0.0               # secondes sans proie
var body: Node3D
var weapon: Node3D
# côté client
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var seen := 0


func setup(match_node, i: int, t: int, k: int, who: int) -> void:
	m = match_node
	id = i
	team = t
	kind = k
	look = who
	info = [D.CREEP, D.BEAST, D.PET, D.COPY, D.ELITE, D.MAGE, D.HEAVY, D.BEHEMOTH, D.RODEUR, D.ECLAIREUR][k]
	hp = info.hp
	side = 1.0 if i % 2 == 0 else -1.0
	collision_layer = 8
	collision_mask = 1 | 4
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.5
	cs.shape = cap
	cs.position.y = 0.75
	if k == BEHEMOTH:
		cap.radius = 0.8
		cap.height = 2.6
		cs.position.y = 1.3
	add_child(cs)
	body = Node3D.new()
	add_child(body)
	weapon = Node3D.new()
	weapon.position = Vector3(0.72, 1.0, -0.25)
	body.add_child(weapon)
	if m.headless:
		return
	if k == COPY:
		var f = m.find_fighter(look)
		if f:
			Bodies.build(m, body, weapon, f.hero, t)
	else:
		Bodies.creep(m, body, k, t)


func max_hp() -> float:
	return info.hp


func tame(f, seconds: float) -> void:
	team = f.team
	master = f
	life = seconds
	path.clear()
	patrol = []
	wind = 0.0
	target = null
	helpers.clear()
	hp = maxf(hp, max_hp() * 0.7)
	m.stats.tamed += 1


func leap(e) -> void:
	posted = false
	leap_on = e
	leap_t = 1.5


## Les trois surgissent ensemble. « prey » : celui qui s'est approché.
func wake(prey) -> void:
	hidden = false
	collision_layer = 8
	calm = 0.0
	stun = 0.8                # le temps de sortir de terre
	target = prey


func dig() -> void:
	hidden = true
	collision_layer = 0
	velocity = Vector3.ZERO
	go = Vector3.ZERO
	target = null
	hp = max_hp()
	helpers.clear()


func vanish() -> void:
	if dead:
		return
	dead = true
	hp = 0.0
	m.creeps.erase(self)
	queue_free()


## Client : le creep tombe en arrière et disparaît dans le sol. Un reflet, lui, vole en éclats.
func fall() -> void:
	set_physics_process(false)
	collision_layer = 0
	if m.headless or not visible or kind == COPY or not body.get_meta("model", false):
		if not m.headless:
			m.burst(global_position + Vector3.UP * 0.8, Color("e8f4f6") if kind == COPY else D.TEAM_COLOR[team], 0.8)
		queue_free()
		return
	for n in body.get_children():
		if n.has_method("freeze"):
			n.freeze()
	m.sparks(global_position + Vector3.UP * 0.6, D.TEAM_COLOR[team], 0.5)
	var tw := create_tween()
	tw.tween_property(body, "rotation:x", 1.45, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.5)
	tw.tween_property(body, "position:y", -1.1, 0.6)
	tw.tween_callback(queue_free)


func hurt(amount: float, src) -> void:
	if dead or hidden or not m.server:
		return
	hp -= amount
	if src and src.get("pseudo") != null:
		helpers[src] = true
		m.tell_hit(src, global_position + Vector3.UP * 1.9, int(amount), false)
		if team == 2:
			target = src
	if hp > 0.0:
		return
	if kind == COPY:
		m.stats.shattered += 1
		if src and src.get("pseudo") != null:
			src.revealed = maxf(src.revealed, 3.0)
			src.marked = maxf(src.marked, 3.0)
	else:
		var part: float = info.gold * D.GOLD_SCALE / maxi(1, helpers.size())
		for h in helpers:
			h.earn(part)
		# dernier coup : seul son auteur voit l'or s'élever au-dessus du creep
		if src and helpers.has(src) and m.by_peer.has(src.peer):
			m.gold_text.rpc_id(src.peer, global_position + Vector3.UP * (2.7 if kind == HEAVY else 2.2), roundi(part))
		m.stats.creeps += 1
		if master == null and not helpers.is_empty():
			m.loot.roll(global_position, kind)
		if kind == BEHEMOTH and src and src.get("pseudo") != null:
			m.say.rpc("%s terrasse le Béhémoth" % src.pseudo, Color("f0c030"), "capture")
	vanish()


func _physics_process(delta: float) -> void:
	if not m.server:
		_client(delta)
		return
	if m.over or dead:
		return
	atk_cd -= delta
	think -= delta
	life -= delta
	rage = maxf(0.0, rage - delta)
	swing = maxf(0.0, swing - delta * 4.0)
	if life <= 0.0 or (master and (not m.fighters.has(master) or (master.dead and kind == PET))):
		if kind == PET:
			master.pet_t = 0.0
		vanish()
		return
	if hidden:
		if think <= 0.0:
			think = 0.2
			for e in m.fighters:
				var d: Vector3 = e.global_position - home
				if not e.dead and Vector2(d.x, d.z).length() < D.LAIR_WAKE and absf(d.y) < 3.0:
					m.stats.lairs += 1
					for c in m.creeps:
						if c.hidden:
							c.wake(e)
					return
		return
	if leap_t > 0.0:
		_leap(delta)
		return
	if think <= 0.0:
		think = 0.25
		if kind == COPY:
			_mimic()
		else:
			_think()
		if dead:
			return
	var v := go * float(info.speed) * (0.6 if slow > 0.0 else 1.0) * (1.4 if rage > 0.0 else 1.0)
	if target == null and patrol.size() > 1:
		v *= D.PATROL_PACE
	if wind > 0.0:
		wind -= delta
		if stun > 0.0 or knock_t > 0.0:
			wind = 0.0
		elif wind <= 0.0:
			_land()
	slow -= delta
	root -= delta
	if root > 0.0:
		v = Vector3.ZERO
	if knock_t > 0.0:
		knock_t -= delta
		v = knock
	elif stun > 0.0:
		stun -= delta
		v = Vector3.ZERO
	velocity = Vector3(v.x, velocity.y - 22.0 * delta, v.z)
	move_and_slide()


func _client(delta: float) -> void:
	if kind >= BEHEMOTH:
		_sink(delta)
	global_position = global_position.lerp(net_pos, minf(1.0, delta * 12.0))
	body.rotation.y = lerp_angle(body.rotation.y, net_yaw, minf(1.0, delta * 10.0))
	if kind < BEHEMOTH:
		body.position.y = 0.0 if body.get_meta("model", false) else absf(sin(Time.get_ticks_msec() * 0.008 + id)) * 0.08
	body.scale = body.scale.lerp(Vector3.ONE * (1.35 if rage > 0.0 else 1.0), minf(1.0, delta * 6.0))
	swing = maxf(0.0, swing - delta * 4.0)
	weapon.rotation.x = -swing * 1.7
	if kind == COPY and m.player:
		# un reflet se cache dans la brume comme un vrai héros
		visible = team == m.player.team or not m.misty(global_position) or global_position.distance_to(m.player.global_position) < 5.0


## Enterré, seule sa crête dépasse ; il sort d'un coup dans une gerbe de terre.
var sunk := -1.0
func _sink(delta: float) -> void:
	if sunk < 0.0:
		sunk = 1.0 if hidden else 0.0
	var was := sunk
	sunk = move_toward(sunk, 1.0 if hidden else 0.0, delta * (0.8 if hidden else 3.2))
	body.position.y = -float(info.deep) * sunk
	if was == 1.0 and sunk < 1.0 and not m.headless:
		m.sparks(global_position + Vector3.UP * 0.4, Color("ffb02e"), 2.2)
		m.sparks(global_position + Vector3.UP * 0.3, Color("6a5040"), 2.0, true)
		preload("res://scripts/sfx.gd").at(m, "choc", global_position, 3.0, 0.6 if kind == BEHEMOTH else 1.0)


## Souche bondit par-dessus les obstacles et s'accroche à sa cible.
func _leap(delta: float) -> void:
	leap_t -= delta
	if not is_instance_valid(leap_on) or leap_on.dead or leap_t <= 0.0:
		leap_t = 0.0
		global_position = master.global_position + Vector3.UP * 0.1
		return
	var d: Vector3 = leap_on.global_position - global_position
	_face(d)
	global_position += d.normalized() * minf(26.0 * delta, d.length())
	if d.length() < 1.3:
		leap_t = 0.0
		velocity = Vector3.ZERO
		target = leap_on
		leap_on.root = maxf(leap_on.root, 1.5)
		_bite(leap_on, 55.0 + master.stat("pow"))


## Les dégâts d'une créature dirigée comptent pour son héros, sans trahir sa position.
func _bite(e, dmg: float) -> void:
	swing = 1.0
	if master == null:
		e.hurt(dmg, self)
		return
	var r: float = master.revealed
	e.hurt(dmg, master)
	master.revealed = r


func _wants(e) -> bool:
	if kind >= BEHEMOTH:          # seulement les héros et leurs bêtes
		return e.get("pseudo") != null or e.get("master") != null
	if e.team == 2 and team < 2:
		return master != null and master.hero != "brannoc"
	if m.disguised(e):
		return false
	if team == 2 and not helpers.has(e):
		# Brannoc sent la brume : les créatures l'ignorent, lui et ses bêtes
		if e.get("hero") == "brannoc" or (e.get("master") and e.master.hero == "brannoc"):
			return false
	return true


func _think() -> void:
	var pos := global_position
	if master == null and team < 2 and pos.distance_to(m.map.bases[1 - team]) < 14.0:
		vanish()
		return
	if master and not posted:
		home = master.global_position
		if pos.distance_to(home) > 32.0:
			global_position = home + Vector3.UP * 0.1
			pos = global_position
	if target and (not is_instance_valid(target) or target.dead or target.team == team or pos.distance_to(target.global_position) > info.sight * 1.6):
		target = null
	if (team == 2 or master) and pos.distance_to(home) > (D.LAIR_LEASH if kind >= BEHEMOTH else 14.0):
		target = null
		if kind >= BEHEMOTH:
			calm = 3.0            # proie lâchée : il rentre d'abord
	if kind >= BEHEMOTH:
		calm = 0.0 if target else calm + 0.25
		if (calm > 6.0 and Vector2(pos.x - home.x, pos.z - home.z).length() < 1.8) or calm > 20.0:
			global_position = home + Vector3.UP * 0.05
			dig()
			return
		if calm > 0.0 and pos.distance_to(home) > 12.0:
			_steer(home)
			return
	if posted:
		_sentinel(pos)
	if target and kind != COPY and absf(target.global_position.y - pos.y) > 2.8:     # perché à l'étage : hors d'atteinte
		target = null
	if target == null and patrol.size() > 1:
		rest -= 0.25
		if Vector2(pos.x - home.x, pos.z - home.z).length() < 1.5 and rest <= 0.0:
			patrol_i = (patrol_i + 1) % patrol.size()
			home = patrol[patrol_i] + post
			rest = 1.5
	if target == null and not (master and pos.distance_to(home) > 14.0):
		var best: float = info.sight
		for e in m.targets(team):
			var d: float = pos.distance_to(e.global_position)
			if d < best and absf(e.global_position.y - pos.y) < 2.6 and _wants(e) and m.sees(self, e):
				best = d
				target = e
	go = Vector3.ZERO
	var to := home
	if target:
		to = target.global_position
		var reach: float = info.get("reach", 2.3)
		if pos.distance_to(to) < reach and (reach < 4.0 or m.clear(self, target)):
			_face(to - pos)
			if atk_cd <= 0.0 and stun <= 0.0:
				atk_cd = info.get("rate", 1.0)
				swing = 1.0
				wind_on = target
				wind = info.get("wind", 0.0)
				if wind <= 0.0:
					_land()
			return
	elif not path.is_empty():
		to = path[0]
		if Vector2(pos.x - to.x, pos.z - to.z).length() < 4.0:
			path.pop_front()
	elif master:
		var a := id * 2.4
		to = home + (Vector3.ZERO if posted else Vector3(cos(a), 0, sin(a)) * 2.4)
	if _steer(to):
		return
	var dir := Vector3(to.x - pos.x, 0, to.z - pos.z).normalized()
	var eye := pos + Vector3.UP * 0.8
	var w: Dictionary = m.ray(eye, eye + dir * 2.4, 4)
	if w and w.collider.team != team and atk_cd <= 0.0:
		atk_cd = info.get("rate", 1.0)
		swing = 1.0
		w.collider.hurt(info.atk * info.get("siege", 1.0), self)


## Le coup porte : au contact, à distance (mage) ou tout autour de la cible (lourd).
func _land() -> void:
	var e = wind_on
	wind_on = null
	if not is_instance_valid(e) or e.dead or e.team == team:
		return
	var far: float = global_position.distance_to(e.global_position)
	if far > info.get("reach", 2.3) + 2.0:
		return                # la cible a esquivé
	var dmg: float = info.atk * (1.6 if rage > 0.0 else 1.0)
	if kind == MAGE or kind == ECLAIREUR:
		m.bolt.rpc(global_position + Vector3.UP * 1.3, e.global_position + Vector3.UP * 1.1, team)
	if info.has("splash"):
		var c: Vector3 = e.global_position
		m.slam.rpc(c, info.splash)
		for o in m.targets(team):
			if o.global_position.distance_to(c) < info.splash and (o == e or _wants(o)):
				_bite(o, dmg)
	else:
		_bite(e, dmg)
	if rage > 0.0:
		hp = minf(max_hp(), hp + dmg)


## Avance vers un point en contournant les obstacles. Faux si tout est bouché.
func _steer(to: Vector3) -> bool:
	var dir := to - global_position
	dir.y = 0
	if dir.length() < 1.0:
		return true
	dir = dir.normalized()
	go = dir
	var a := global_position + Vector3.UP * 0.8
	for deg in [0, 35, 70, 105]:
		for s in [side, -side]:
			var d := dir.rotated(Vector3.UP, deg_to_rad(deg) * s)
			if m.ray(a, a + d * 2.2, 1 | 4).is_empty():
				go = d
				_face(go)
				return true
	return false


func _sentinel(pos: Vector3) -> void:
	smell_t -= 0.25
	for e in m.heroes(team):
		if e.global_position.distance_to(pos) < 10.0:
			e.revealed = maxf(e.revealed, 0.5)
			if smell_t <= 0.0:
				smell_t = 8.0
				m.tell_team(team, "Souche a senti %s" % e.pseudo)


## Reflet : court, saute, vise et tire dans le vide comme un joueur.
func _mimic() -> void:
	go = Vector3.ZERO
	if follow:
		_steer(master.global_position + goal + master.wish * 3.0)
	else:
		if Vector2(goal.x - global_position.x, goal.z - global_position.z).length() < 4.0 or not m.inside(goal):
			goal = m.bastions.pick_random().pos + Vector3(3, 0, 3)
		_steer(goal)
	if is_on_floor() and randf() < 0.06:
		velocity.y = 8.0
	var best = null
	var near: float = master.info.range
	for e in m.heroes(team):
		var d: float = e.global_position.distance_to(global_position)
		if d < near and m.sees(self, e):
			near = d
			best = e
	if best == null:
		return
	var eye := global_position + Vector3.UP * 1.3
	var aim: Vector3 = (best.global_position + Vector3.UP * 1.1 - eye).normalized()
	_face(aim)
	if atk_cd <= 0.0:
		atk_cd = master.info.rate
		swing = 1.0
		if master.info.has("shot"):
			m.knife.rpc(look, eye + aim * 0.6, aim, 0.0, master.info.range)


func _face(d: Vector3) -> void:
	if Vector2(d.x, d.z).length() > 0.01:
		body.rotation.y = atan2(-d.x, -d.z)
