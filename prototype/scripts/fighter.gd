extends CharacterBody3D
## Un héros, toujours piloté par un humain. Le serveur simule, les clients affichent.

const D := preload("res://scripts/data.gd")
const Bodies := preload("res://scripts/bodies.gd")
const W := preload("res://scripts/wave2.gd")

var m
var id := 0
var peer := 0
var team := 0
var hero := "rugmar"
var info: Dictionary
var pseudo := ""

# ordres reçus du joueur
var wish := Vector3.ZERO
var aim := Vector3.FORWARD
var attack := false
var jump := false

var hp := 1.0
var gold := 500.0
var earned := 500.0
var bag: Array = []
var cds := [0.0, 0.0, 0.0, 0.0]
var blink_cd := 0.0
var atk_cd := 0.0
var dead := false
var respawn := 0.0
var stun := 0.0
var silence := 0.0
var revealed := 0.0
var mist_t := 0.0
var empowered := false
var charge_t := 0.0
var charge_dir := Vector3.ZERO
var knock := Vector3.ZERO
var knock_t := 0.0
var has_shadow := false
var shadow_pos := Vector3.ZERO
var shadow_t := 0.0
var hunt: Array = []
var hunt_t := 0.0
var hunt_bonus := 0
var helpers := {}
var streak := 0
var kills := 0
var deaths := 0
var assists := 0
var root := 0.0               # immobilisé, mais peut encore agir
var slow := 0.0
var barrier := 0.0            # bouclier né des soins en excès
var guard := 0.0              # ne peut pas descendre sous 1 point de vie
var link = null
var link_t := 0.0
var healers := {}
var still := 0.0
var hook := Vector3.ZERO
var hook_t := 0.0
var tunnel_cd := 0.0
var forced := false           # client : déplacement imposé par le serveur

# deuxième vague
var ice := 0.0                # sur une nappe gelée
var glide := Vector3.ZERO
var chill := 0.0              # recharges deux fois plus lentes
var haste := 0.0
var marked := 0.0             # visible même dans la brume
var debt_t := 0.0
var debt_src = null
var pet = null
var pet_t := 0.0
var elan := 0.0
var elan_dir := Vector3.ZERO
var lance_t := 0.0
var lance_dmg := 0.0
var bond_t := 0.0
var ride_t := 0.0
var hit := {}
var carrier = null            # monte en croupe de ce héros
var carried_t := 0.0
var mask := 0                 # identifiant du héros imité
var mask_t := 0.0
var last_seen = null
var look_cd := 0.0
var fake := 0
var stolen := 0.0
var steal_t := 60.0
var note := ""                # client : phrase d'état
var alt := ""                 # client : nom de la compétence R

var body: Node3D
var weapon: Node3D
var swing := 0.0
# côté client
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var net_max := 1.0
var seen := 0
var shown := true


func setup(match_node, i: int, t: int, h: String, n: String) -> void:
	m = match_node
	id = i
	team = t
	hero = h
	info = D.HEROES[h]
	pseudo = n
	collision_layer = 2
	collision_mask = 1 | 4
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = 0.35
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 2.0
	cs.shape = cap
	cs.position.y = 1.0
	add_child(cs)
	body = Node3D.new()
	add_child(body)
	weapon = Node3D.new()
	weapon.position = Vector3(0.72, 1.0, -0.25)
	body.add_child(weapon)
	if not m.headless:
		Bodies.build(m, body, weapon, hero, team)
	hp = max_hp()
	net_max = hp


# --- statistiques et achats ---------------------------------------------------
func stat(s: String) -> float:
	var v: float = info[s]
	for item in bag:
		for c in item:
			if D.COMPONENTS[c].stat == s:
				v += D.COMPONENTS[c].val
	return v


func max_hp() -> float:
	return stat("hp") if m.server or self == m.player else net_max


func speed_now() -> float:
	return 0.0 if root > 0.0 else stat("speed") * (0.6 if slow > 0.0 else 1.0) * (1.0 + 0.4 * elan) * (1.3 if haste > 0.0 else 1.0) * (D.WADE if m.in_water(global_position, m.clock) else 1.0)


## Les soins en excès de Sève deviennent un bouclier ; un lien partage les soins.
func heal(amount: float, src, shared := false) -> void:
	if dead:
		return
	if src and src != self:
		healers[src] = 6.0
	if link and not shared and not link.dead:
		link.heal(amount * 0.5, src, true)
	var room := max_hp() - hp
	hp = minf(max_hp(), hp + amount)
	if src and src.hero == "seve" and amount > room:
		barrier = minf(250.0, barrier + amount - maxf(0.0, room))
	m.stats.healed += amount


func earn(g: float) -> void:
	gold += g
	earned += g


func near_shop() -> bool:
	if dead or global_position.distance_to(m.map.bases[team]) < 13.0:
		return true
	for b in m.bastions:
		if b.owner == team and global_position.distance_to(b.pos) < D.BASTION_R + 3.0:
			return true
	return m.effects.at("stall", global_position, 5.0, team)


func buy(item: String) -> bool:
	if not (D.ITEMS.has(item) or D.COMPONENTS.has(item)):
		return false
	var p := D.price(item, bag)
	if not near_shop() or gold < p:
		return false
	var next := bag.duplicate()
	if D.ITEMS.has(item):
		if bag.has(item):
			return false
		for c in item:
			next.erase(c)
	next.append(item)
	if next.size() > D.SLOTS:
		return false
	var before := max_hp()
	bag = next
	gold -= p
	if not dead:
		hp += maxf(0.0, max_hp() - before)
	m.stats.bought += 1
	return true


func in_mist() -> bool:
	return m.misty(global_position)


## Le héros que les adversaires croient voir (masque de Quill).
func face():
	if mask > 0 and m.player and m.player.team != team:
		var o = m.find_fighter(mask)
		if o:
			return o
	return self


func set_mask(i: int) -> void:
	if i == mask:
		return
	mask = i
	if m.headless:
		return
	for n in body.get_children():
		if n != weapon:
			n.queue_free()
	for n in weapon.get_children():
		n.queue_free()
	var o = face()
	Bodies.build(m, body, weapon, o.hero, o.team)


# --- boucle -------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	if not m.server:
		_client(delta)
		return
	if not m.started or m.over:
		return
	for i in 4:
		cds[i] = maxf(0.0, cds[i] - delta * (0.5 if chill > 0.0 else 1.0))
	blink_cd = maxf(0.0, blink_cd - delta)
	atk_cd = maxf(0.0, atk_cd - delta)
	silence = maxf(0.0, silence - delta)
	revealed = maxf(0.0, revealed - delta)
	swing = maxf(0.0, swing - delta * 4.0)
	root = maxf(0.0, root - delta)
	slow = maxf(0.0, slow - delta)
	guard = maxf(0.0, guard - delta)
	tunnel_cd = maxf(0.0, tunnel_cd - delta)
	barrier = maxf(0.0, barrier - 12.0 * delta)
	link_t -= delta
	if link and (link_t <= 0.0 or link.dead):
		link = null
	still = 0.0 if wish.length() > 0.1 else still + delta
	for k in healers.keys():
		healers[k] -= delta
		if healers[k] <= 0.0:
			healers.erase(k)
	for k in helpers.keys():
		helpers[k] -= delta
		if helpers[k] <= 0.0:
			helpers.erase(k)
	if dead:
		respawn -= delta
		if respawn <= 0.0:
			_revive()
		return
	if has_shadow:
		shadow_t -= delta
		if shadow_t <= 0.0:
			_set_shadow(false)
	_zones(delta)
	if dead:
		return
	W.tick(self, delta)
	if not hunt.is_empty():
		_hunt_tick(delta)
		return
	if hook_t > 0.0:
		_hook_tick(delta)
		return
	if carrier:
		W.carried(self, delta)
		return
	var stunned := stun > 0.0
	stun = maxf(0.0, stun - delta)
	var flat := Vector3.ZERO
	if knock_t > 0.0:
		knock_t -= delta
		flat = knock
	elif charge_t > 0.0:
		charge_t -= delta
		flat = charge_dir * 19.0
	elif lance_t > 0.0:
		lance_t -= delta
		flat = charge_dir * 24.0
		W.lance_hits(self)
	elif bond_t > 0.0:
		flat = charge_dir * maxf(speed_now(), 10.0)
	else:
		flat = W.slide(self, Vector3.ZERO if stunned else wish * speed_now(), delta)
	_slide(flat, delta, not stunned)
	if bond_t > 0.0:
		bond_t -= delta
		if bond_t < 1.5 and is_on_floor():
			bond_t = 0.0
	if knock_t > 0.0 and is_on_wall():
		knock_t = 0.0
		stun = 1.0
		m.burst.rpc(global_position + Vector3.UP * 1.5, Color("ffe2a8"), 0.9)
	if charge_t > 0.0:
		_charge_hit()
	if attack and not stunned and charge_t <= 0.0 and atk_cd <= 0.0:
		_basic()
	if Vector2(aim.x, aim.z).length() > 0.01:
		body.rotation.y = atan2(-aim.x, -aim.z)


func _slide(flat: Vector3, delta: float, can_jump: bool) -> void:
	velocity = Vector3(flat.x, velocity.y - 22.0 * delta, flat.z)
	if jump and can_jump and is_on_floor():
		velocity.y = 8.0
	if can_jump and is_on_floor() and m.on_geyser(global_position):
		velocity.y = D.GEYSER_LIFT
		if not m.headless:
			m.geyser(global_position)
	jump = false
	move_and_slide()


## Affichage : interpolation, et prédiction du déplacement pour son propre héros.
func _client(delta: float) -> void:
	visible = shown and not dead
	if dead:
		global_position = net_pos
		return
	var before := global_position
	if self == m.player and stun <= 0.0 and not forced and m.started and not m.over:
		_slide(wish * speed_now(), delta, true)
		var gap := net_pos - global_position
		if gap.length() > 2.5:
			global_position = net_pos
		else:
			global_position += Vector3(gap.x, 0, gap.z) * minf(1.0, delta * 6.0)
	elif global_position.distance_to(net_pos) > 5.0:
		global_position = net_pos
	else:
		global_position = global_position.lerp(net_pos, minf(1.0, delta * 14.0))
	var yaw := atan2(-aim.x, -aim.z) if self == m.player else net_yaw
	body.rotation.y = lerp_angle(body.rotation.y, yaw, minf(1.0, delta * 14.0))
	swing = maxf(0.0, swing - delta * 4.0)
	weapon.rotation.x = -swing * 1.7
	var sp := before.distance_to(global_position) / delta
	body.position.y = 0.0 if body.get_meta("model", false) else absf(sin(Time.get_ticks_msec() * 0.009 + id)) * 0.09 * minf(1.0, sp / 6.0)


func _zones(delta: float) -> void:
	if global_position.distance_to(m.map.bases[1 - team]) < 13.0:
		hurt(150.0 * delta, null)
	elif global_position.distance_to(m.map.bases[team]) < 13.0:
		hp = minf(max_hp(), hp + 120.0 * delta)
	if not dead and m.in_bath(global_position):
		hp = minf(max_hp(), hp + D.BATH * delta)
	if not dead and is_on_floor() and m.in_lava(global_position):
		hurt(D.LAVA * delta, null)
	if dead:
		return
	if not in_mist():
		mist_t = maxf(0.0, mist_t - delta * 3.0)
	elif hero == "vesk":
		hp = minf(max_hp(), hp + 18.0 * delta)
	elif not m.in_pocket(global_position):
		mist_t += delta
		if mist_t > D.MIST_AIR:
			hurt(60.0 * delta, null)


func _basic() -> void:
	mask = 0
	var tube = m.effects.mortar_for(self)
	if tube:
		if tube.cd <= 0.0:
			tube.cd = 2.2
			atk_cd = 0.5
			_shell(tube.src)
		return
	atk_cd = info.rate
	swing = 1.0
	revealed = 1.0
	var dmg := stat("atk")
	if empowered and bag.has("LE"):
		dmg *= 1.4
	empowered = false
	dmg *= 1.0 + 1.2 * elan
	if info.has("shot"):
		var reach: float = info.range * (1.6 if hero == "orsane" and still > 1.0 else 1.0)
		m.knife.rpc(id, global_position + Vector3.UP * 1.3 + aim * 0.6, aim, dmg, reach)
		return
	var dir := Vector3(aim.x, 0, aim.z).normalized()
	for f in m.targets(team):
		var d: Vector3 = f.global_position - global_position
		if d.length() < info.range and dir.dot(d.normalized()) > 0.35 and m.clear(self, f):
			f.hurt(dmg, self)
			elan = 0.0
	var a := global_position + Vector3.UP
	var r: Dictionary = m.ray(a, a + dir * info.range, 4)
	if r and r.collider.team != team:
		r.collider.hurt(dmg, self)


# --- dégâts -------------------------------------------------------------------
func hurt(amount: float, src, shared := false) -> void:
	if dead or m.over or not m.server:
		return
	if link and not shared and not link.dead:
		amount *= 0.5
		link.hurt(amount, src, true)
		if dead:
			return
	var k := 100.0 / (100.0 + stat("armor"))
	if hero == "rugmar":
		for w in m.walls.values():
			if w.team == team and w.global_position.distance_to(global_position) < 6.0:
				k *= 0.85
				break
	if bag.has("PC") and hp < max_hp() * 0.3:
		k *= 0.75
	var loss := amount * k
	var soak := minf(barrier, loss)
	barrier -= soak
	hp -= loss - soak
	if guard > 0.0:
		hp = maxf(hp, 1.0)
	if src and src.get("pseudo") != null:
		helpers[src] = 10.0
		src.revealed = 1.0
		m.tell_hit(src, global_position + Vector3.UP * 2.4, int(round(amount * k)), false)
		m.tell_hit(self, global_position + Vector3.UP * 2.4, int(round(amount * k)), true)
	if hp <= 0.0:
		_die()


func _die() -> void:
	dead = true
	hp = 0.0
	deaths += 1
	respawn = D.RESPAWN
	collision_layer = 0
	hunt.clear()
	charge_t = 0.0
	knock_t = 0.0
	hook_t = 0.0
	barrier = 0.0
	link = null
	carrier = null
	mask = 0
	for k in ["elan", "lance_t", "bond_t", "ride_t", "ice", "chill", "haste", "marked"]:
		set(k, 0.0)
	if has_shadow:
		_set_shadow(false)
	m.burst.rpc(global_position + Vector3.UP, D.TEAM_COLOR[team], 1.5)
	m.on_death(self)
	debt_t = 0.0
	streak = 0
	helpers.clear()
	healers.clear()


func _revive() -> void:
	dead = false
	collision_layer = 2
	stun = 0.0
	silence = 0.0
	mist_t = 0.0
	root = 0.0
	velocity = Vector3.ZERO
	hp = max_hp()
	global_position = m.spawn_point(team)


# --- compétences (serveur) ----------------------------------------------------
func cast(i: int) -> void:
	if i < 0 or i > 3 or dead or not m.started or m.over or stun > 0.0 or silence > 0.0 or not hunt.is_empty():
		return
	if hero == "vesk" and i == 0 and has_shadow:
		var here := global_position
		global_position = shadow_pos
		m.burst.rpc(here + Vector3.UP, Color("4cc3cf"), 1.0)
		_set_shadow(false)
		empowered = true
		return
	if W.recast(self, i) or cds[i] > 0.0:
		return
	var dir := Vector3(aim.x, 0, aim.z).normalized()
	if dir.length() < 0.5:
		return
	if hero == "rugmar":
		match i:
			0: m.make_wall(team, global_position + dir * 3.2, dir, Vector3(8, 3, 0.8), 320.0 + stat("pow") * 4.0, 12.0)
			1:
				charge_t = 0.5
				charge_dir = dir
			2: m.shield.rpc(team, global_position + dir * 1.6, dir, 5.0)
			3:
				for n in 12:
					var a := TAU * n / 12.0
					var o := Vector3(cos(a), 0, sin(a))
					m.make_wall(team, global_position + o * 7.5, o, Vector3(4.1, 3.4, 0.9), 500.0, 8.0)
	elif hero != "vesk":
		if not _cast_new(i, dir):
			return
	else:
		match i:
			0:
				shadow_pos = global_position
				shadow_t = 8.0
				_set_shadow(true)
			1: m.pocket.rpc(global_position + dir * 2.0)
			2:
				if not _backstab(dir):
					return
			3:
				var near: Array = m.heroes(team).filter(func(f): return f.global_position.distance_to(global_position) < 18.0 and m.sees(self, f))
				if near.is_empty():
					return
				near.sort_custom(func(a, b): return a.hp < b.hp)
				hunt = near.slice(0, 3)
				hunt_t = 0.0
				hunt_bonus = 3
	cds[i] = info.skills[i][1]
	empowered = true
	m.tell_cast(self, i)
	m.stats.casts[hero][i] += 1


func _set_shadow(on: bool) -> void:
	has_shadow = on
	m.shadow.rpc(id, shadow_pos, on)


func _charge_hit() -> void:
	for f in m.targets(team):
		if f.global_position.distance_to(global_position) < 2.1:
			charge_t = 0.0
			f.knock = charge_dir * 17.0
			f.knock_t = 0.35
			f.charge_t = 0.0
			m.burst.rpc(f.global_position + Vector3.UP, Color("f6b73c"), 1.0)
			f.hurt(90.0 + stat("pow"), self)
			return


func _backstab(dir: Vector3) -> bool:
	var best = null
	var bd := 7.0
	for f in m.targets(team):
		var d: Vector3 = f.global_position - global_position
		if d.length() < bd and dir.dot(d.normalized()) > 0.6 and m.clear(self, f):
			best = f
			bd = d.length()
	if not best:
		return false
	var look: Vector3 = -best.body.global_transform.basis.z
	var behind := look.dot(dir) > 0.2
	global_position = best.global_position - dir * 1.4
	swing = 1.0
	best.silence = 1.0
	if behind:
		m.stats.backstabs += 1
	best.hurt((85.0 + stat("pow") * 1.5) * (2.0 if behind else 1.0), self)
	return true


func _hunt_tick(delta: float) -> void:
	hunt_t -= delta
	if hunt_t > 0.0:
		return
	hunt_t = 0.35
	var f = hunt.pop_front()
	if f.dead:
		return
	var d: Vector3 = f.global_position - global_position
	d.y = 0
	global_position = f.global_position - d.normalized() * 1.4
	velocity = Vector3.ZERO
	swing = 1.0
	m.burst.rpc(global_position + Vector3.UP, Color("4cc3cf"), 1.0)
	f.hurt(130.0 + stat("pow") * 1.5, self)
	if f.dead and hunt_bonus > 0:
		hunt_bonus -= 1
		for e in m.heroes(team):
			if not hunt.has(e) and e.global_position.distance_to(global_position) < 18.0:
				hunt.append(e)
				break


func blink() -> void:
	if not bag.has("EF") or blink_cd > 0.0 or dead or stun > 0.0 or not m.started or m.over:
		return
	blink_cd = 40.0
	var dir := wish if wish.length() > 0.1 else aim
	dir = Vector3(dir.x, 0, dir.z).normalized()
	var a := global_position + Vector3.UP
	var r: Dictionary = m.ray(a, a + dir * 8.0, 1 | 4)
	m.burst.rpc(a, Color.WHITE, 1.0)
	global_position += dir * (8.0 if r.is_empty() else maxf(0.0, a.distance_to(r.position) - 0.8))


# --- Sève, Orsane, Tobrec -----------------------------------------------------
func _cast_new(i: int, dir: Vector3) -> bool:
	if info.has("wave2"):
		return W.cast(self, i, dir)
	var eye := global_position + Vector3.UP * 1.3
	match hero + str(i):
		"seve0":
			var l := _aimed_allies(18.0)
			if l.is_empty():
				return false
			var a = l[0]
			var b = l[1] if l.size() > 1 else self
			a.link = b
			b.link = a
			a.link_t = 6.0
			b.link_t = 6.0
			m.linked.rpc(a.id, b.id, 6.0)
		"seve1":
			m.fx.rpc("roots", team, id, _ground(12.0), dir, 6.0, 0)
		"seve2":
			var l := _aimed_allies(22.0)
			if l.is_empty():
				return false
			m.burst.rpc(l[0].global_position + Vector3.UP, Color("a8e07a"), 1.0)
			l[0].global_position = global_position + dir * 1.2
			l[0].velocity = Vector3.ZERO
			l[0].root = 0.0
		"seve3":
			for f in m.allies(team):
				if f.global_position.distance_to(global_position) < 20.0:
					f.guard = 5.0
			m.fx.rpc("guard", team, id, global_position, dir, 5.0, id)
		"orsane0":
			var p := _ground(35.0)
			m.burst.rpc(p + Vector3.UP * 6.0, Color("ffe2a8"), 3.0)
			m.fx.rpc("falcon", team, id, p, dir, 6.0, 0)
			for f in m.heroes(team):
				if f.global_position.distance_to(p) < 24.0:
					f.revealed = 6.0
					m.stats.spotted += 1
					f.mask = 0
			# le faucon montre le vrai : les reflets de la zone se brisent
			for c in m.creeps.duplicate():
				if c.team != team and c.kind == 3 and c.global_position.distance_to(p) < 24.0:
					c.vanish()
		"orsane1":
			var r: Dictionary = m.ray(eye, eye + aim * 28.0, 1 | 4)
			if r.is_empty() or r.position.distance_to(eye) < 3.0:
				return false
			hook = r.position + r.normal * 0.7
			hook_t = 1.2
		"orsane2":
			m.fx.rpc("snare", team, id, m.feet(self) + dir * 1.5, dir, 45.0, 0)
		"orsane3":
			m.fx.rpc("aim", team, id, eye, aim, 0.7, 0)
		"tobrec0":
			var a := global_position + dir * 2.6
			var out := Vector3.ZERO
			for d in [16.0, 13.0, 19.0, 10.0]:
				var p: Vector3 = global_position + dir * d
				if m.inside(p) and m.is_free(p):
					out = p
					break
			if out == Vector3.ZERO or not m.is_free(a):
				return false
			a.y = m.floor_at(a)
			out.y = m.floor_at(out)
			m.fx.rpc("tunnel", team, id, a, out - a, 12.0, 0)
		"tobrec1":
			m.fx.rpc("mortar", team, id, m.feet(self) + dir * 1.6, dir, 20.0, 0)
		"tobrec2":
			var best = null
			var bd := 8.0
			for f in m.targets(team):
				var d: Vector3 = f.global_position - global_position
				if d.length() < bd and dir.dot(d.normalized()) > 0.8 and m.clear(self, f):
					best = f
					bd = d.length()
			var r: Dictionary = m.ray(eye, eye + aim * 8.0, 1 | 4)
			var p: Vector3 = r.position if r else _ground(8.0)
			m.fx.rpc("bomb", team, id, p, dir, 2.0, best.id if best else 0)
		"tobrec3":
			m.fx.rpc("drill", team, id, m.feet(self) + dir * 3.0, dir, 3.2, 0)
	return true


## Alliés dans la direction visée, du mieux visé au moins bien visé.
func _aimed_allies(reach: float) -> Array:
	var l: Array = m.allies(team).filter(func(f): return f != self and f.global_position.distance_to(global_position) < reach)
	var score := func(f) -> float: return aim.dot((f.global_position - global_position).normalized())
	l.sort_custom(func(a, b): return score.call(a) > score.call(b))
	return l


## Point du sol visé, limité à une portée.
func _ground(reach: float) -> Vector3:
	var eye := global_position + Vector3.UP * 1.3
	var r: Dictionary = m.ray(eye, eye + aim * reach, 1 | 4)
	var p: Vector3 = r.position + r.normal * 0.2 if r else eye + aim * reach
	return Vector3(p.x, m.floor_at(p), p.z)


func _shell(owner_f) -> void:
	m.stats.shells += 1
	m.fx.rpc("shell", team, owner_f.id, _ground(45.0), aim, 1.2, 0)


func _hook_tick(delta: float) -> void:
	hook_t -= delta
	var d := hook - (global_position + Vector3.UP)
	if d.length() < 1.2 or hook_t <= 0.0:
		hook_t = 0.0
		velocity = Vector3(0, 9.5, 0) + Vector3(aim.x, 0, aim.z) * 2.0
		m.stats.hooks += 1
		return
	velocity = d.normalized() * 30.0
	move_and_slide()
