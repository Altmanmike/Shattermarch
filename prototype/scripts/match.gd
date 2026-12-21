extends "res://scripts/world.gd"
## Réseau et arbitrage. Le serveur dédié fait autorité ; les clients envoient leurs ordres.
## Serveur : godot --headless --path . -- --server [--carte=base] [--min=10] [--port=24565]

const Fighter := preload("res://scripts/fighter.gd")
const Creep := preload("res://scripts/creep.gd")
const Wall := preload("res://scripts/wall.gd")
const Knife := preload("res://scripts/projectile.gd")
const PlayerCtl := preload("res://scripts/player.gd")
const Effects := preload("res://scripts/effects.gd")
const Hud := preload("res://scripts/hud.gd")
const Settings := preload("res://scripts/settings.gd")
const War := preload("res://scripts/war.gd")

static var back := {}         # entre deux batailles : de quoi revenir sur le même serveur
const Sfx := preload("res://scripts/sfx.gd")
const Model := preload("res://scripts/model.gd")
const BLAST := Color("ff9a5a")

static var server_pid := -1   # serveur lancé par ce client, s'il héberge

var args := {}
var server := false
var fighters: Array = []
var by_peer := {}
var creeps: Array = []
var walls := {}
var shields: Array = []
var pockets: Array = []
var shadows := {}
var links: Array = []
var effects
var bastions: Array = []
var attacker := 0
var grip := 0.0               # avancée du compte à rebours de capture, de 0 à 1
var grip_dir := 0             # 1 : l'attaquant tient la majorité, -1 : le défenseur fait reculer, 0 : figé
var extra := false            # prolongation
var waves := 0
var clock := 0.0
var started := false
var over := false
var winner := -1
var min_team := D.MIN_TEAM
var lobby := [0, 0]
var countdown := 0.0
var standing := [0, 0]        # héros debout dans chaque camp, envoyé par le serveur
var next_id := 1
var wave_t := 3.0
var beast_t := 0.0
var loot                      # butin laissé par les creeps (butin.gd)
var lair_t := 0.0             # avant le retour des monstres de la tanière
var net_t := 0.0
var tick := 0
var over_t := 15.0
var stats := {"fights": 0, "walls_broken": 0, "blocked": 0, "backstabs": 0, "bought": 0, "captures": 0, "secured": 0, "creeps": 0,
	"healed": 0.0, "snares": 0, "tunnels": 0, "shells": 0, "pierced": 0, "spotted": 0, "hooks": 0,
	"tamed": 0, "rides": 0, "copies": 0, "shattered": 0, "frozen": 0, "stolen": 0.0, "debts": 0, "lairs": 0, "loot": 0, "purses": 0, "casts": {}}
# client
var player = null
var hud
var feed: Array = []
var texts: Array = []
var hit_at := -9999           # dernier coup donné et reçu, en millisecondes : croix et voile rouge
var hurt_at := -9999
var status := ""
var my_hero := "rugmar"
var my_team := -1             # place gardée d'une bataille à l'autre
var war := {}                 # guerre des continents (war.gd) ; vide pour une carte seule
var polls := {}               # vote pour la prochaine bataille : joueur -> carte
var my_name := "Joueur"
var tries := 0
var address := ""
var port := D.PORT


func _ready() -> void:
	randomize()
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	port = int(args.get("port", D.PORT))
	# les tests n'utilisent pas les réglages du joueur
	Settings.start(not ["server", "drone", "shots", "dossier"].any(func(k): return args.has(k)))
	for k in ["interface", "menus"]:     # essais : forcer un style
		if args.has(k):
			Settings.opt[k] = args[k]
	for h in D.HEROES:
		stats.casts[h] = [0, 0, 0, 0]
	var first: String = args.get("carte", "arene" if args.has("skills") else Settings.opt.carte)
	if args.has("server") and args.has("continent"):
		if War.find(args.continent).is_empty():
			printerr("Continent inconnu : %s" % args.continent)
			get_tree().quit(1)
			return
		if args.has("batailles"):     # essai : ne pas toucher à la guerre du joueur
			War.file = "user://guerre_essai.json"
		war = War.load_state(back.get("guerre", args.continent))
		back.guerre = war.id
		first = war.target
	elif not args.has("carte") and not args.has("skills") and not all_maps().has(first):
		first = D.MAP
	if not load_map(first):
		printerr("Carte inconnue : %s" % first)
		get_tree().quit(1)
		return
	effects = Effects.new()
	effects.m = self
	add_child(effects)
	loot = preload("res://scripts/butin.gd").new()
	loot.name = "Butin"
	loot.m = self
	add_child(loot)
	multiplayer.peer_connected.connect(_patient)
	multiplayer.peer_disconnected.connect(_peer_left)
	multiplayer.connected_to_server.connect(func(): hello.rpc_id(1, my_hero, my_name, my_team))
	multiplayer.connection_failed.connect(_retry)
	multiplayer.server_disconnected.connect(func():
		if not server and is_inside_tree() and over and not war.is_empty() and not args.has("once"):
			_follow()
		elif not server and is_inside_tree() and (not over or args.has("drone")):
			to_menu("Le serveur a fermé la partie."))
	if args.has("server"):
		_serve()
		if args.has("skills"):
			var t: Node = load("res://tests/skills%s.gd" % args.skills).new()
			t.m = self
			add_child(t)
		for k in ["cartes", "capture", "guerre", "tanieres"]:
			if args.has(k):
				var t: Node = load("res://tests/%s.gd" % k).new()
				t.m = self
				add_child(t)
		return
	var cam := Camera3D.new()
	cam.name = "Vue"
	add_child(cam)
	cam.look_at_from_position(Vector3(-46, 24, 46), Vector3(0, 2, 0))
	cam.make_current()
	Sfx.ambience(self)
	hud = Hud.new()
	hud.m = self
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	if back.has("ip"):            # la guerre continue : on rejoint la bataille suivante
		var b := back
		back = {}
		server_pid = b.pid
		my_team = b.team
		port = b.port
		join(b.ip, b.hero, b.name)
	elif args.has("join"):
		join(args.join, args.get("hero", "rugmar"), args.get("name", "Joueur"))
	elif args.has("train"):
		host.call_deferred(1, args.get("hero", "rugmar"), "Toi")
	elif args.has("heberge"):     # essai : comme le bouton « Héberger la guerre »
		host.call_deferred(int(args.get("min", D.MIN_TEAM)), args.get("hero", "rugmar"), "Hôte", "", args.heberge)
	if args.has("shots"):
		get_window().unfocusable = true     # une fenêtre de test ne doit pas prendre le clavier
		_shots(args.shots)


## Construit une carte et remet ses points à leur propriétaire de départ.
func load_map(id: String) -> bool:
	if not build_map(id):
		return false
	if not war.is_empty():        # en guerre, c'est le front qui dit qui attaque
		map.defender = 1 - int(war.attacker)
	attacker = 1 - map.defender
	Settings.apply(self)
	bastions.clear()
	for p in map.points:
		bastions.append({"pos": p.pos, "owner": map.defender, "cap": -1.0 if map.defender == 0 else 1.0, "r": p.r, "fight": {}, "lone": 0.0})
	return true


func _exit_tree() -> void:
	if not server and server_pid > 0:
		OS.kill(server_pid)
		server_pid = -1


# ============================== serveur =======================================
func _serve() -> void:
	server = true
	min_team = clampi(int(args.get("min", D.MIN_TEAM)), 1, D.MAX_TEAM)
	if args.has("prise"):
		map.capture = float(args.prise)
	var p := ENetMultiplayerPeer.new()
	var e := p.create_server(port, D.MAX_TEAM * 2)
	if e != OK:
		printerr("Port %d indisponible (%s)" % [port, error_string(e)])
		get_tree().quit(1)
		return
	multiplayer.multiplayer_peer = p
	print("Serveur Shattermarch, port %d, %d contre %d minimum" % [port, min_team, min_team])


@rpc("any_peer", "call_remote", "reliable")
func hello(hero: String, pseudo: String, wish := -1) -> void:
	if not server:
		return
	var who := multiplayer.get_remote_sender_id()
	if by_peer.has(who) or over or not D.HEROES.has(hero):
		return
	_count()
	var t := 0 if lobby[0] <= lobby[1] else 1
	if wish in [0, 1] and lobby[wish] < int(War.seats.get(wish, 0)):     # il garde son camp de la bataille d'avant
		t = wish
	if lobby[t] >= D.MAX_TEAM:
		multiplayer.multiplayer_peer.disconnect_peer(who)
		return
	var f := _add_fighter(next_id, t, hero, pseudo.strip_edges().left(16))
	f.gold = float(args.get("or", f.gold))     # pour les essais de la boutique
	next_id += 1
	f.peer = who
	f.global_position = spawn_point(t)
	by_peer[who] = f
	_count()
	_send_roster()


func _add_fighter(i: int, t: int, hero: String, pseudo: String) -> Node:
	var f := Fighter.new()
	add_child(f)
	f.setup(self, i, t, hero, pseudo if pseudo != "" else "Joueur")
	fighters.append(f)
	return f


## Un PC lent se fige pendant qu'il charge la carte et les héros : ne pas le croire parti au bout de 5 s, le réglage d'origine.
func _patient(who: int) -> void:
	var p = multiplayer.multiplayer_peer
	if p is ENetMultiplayerPeer and (server or who == 1):
		p.get_peer(who).set_timeout(64, D.PATIENCE, D.PATIENCE * 2)


func _peer_left(who: int) -> void:
	if not server or not by_peer.has(who):
		return
	# le nœud reste en mémoire : couteaux et éliminations peuvent encore le citer
	var f = by_peer[who]
	f.dead = true
	f.respawn = INF
	f.collision_layer = 0
	fighters.erase(f)
	by_peer.erase(who)
	_count()
	_send_roster()
	if by_peer.is_empty() and started:
		_reset()


func _count() -> void:
	lobby = [0, 0]
	for f in fighters:
		lobby[f.team] += 1


func _send_roster() -> void:
	var l := []
	for f in fighters:
		l.append([f.id, f.peer, f.team, f.hero, f.pseudo, f.kills, f.deaths, f.assists, int(f.earned)])
	roster.rpc(l, min_team, started, map.id, war)


func _reset() -> void:
	multiplayer.multiplayer_peer.close()
	get_tree().reload_current_scene()


func _physics_process(delta: float) -> void:
	if started and not over:
		clock += delta
		for l in [shields, pockets]:
			for s in l.duplicate():
				s.t -= delta
				if s.t <= 0.0:
					s.node.queue_free()
					l.erase(s)
	if not headless:
		flow(clock)
	if not server:
		_paint()
		return
	if over:
		over_t -= delta
		if over_t <= 0.0:
			_elect()
			if args.has("once") or (args.has("batailles") and int(war.get("battles", 0)) >= int(args.batailles)):
				get_tree().quit()
			else:
				_reset()
		return
	if not started:
		if lobby[0] >= min_team and (lobby[1] >= min_team or min_team == 1):
			if countdown <= 0.0:
				countdown = 5.0
			countdown -= delta
			if countdown <= 0.0:
				started = true
				_send_roster()
				say.rpc("Le match commence", Color("fbeee6"), "debut")
		else:
			countdown = 0.0
	else:
		_play(delta)
	net_t += delta
	if net_t >= 0.05:
		net_t = 0.0
		_broadcast()


func _play(delta: float) -> void:
	for f in fighters:
		f.earn(D.GOLD_SEC * D.GOLD_SCALE * delta)
	_waves(delta)
	_lair(delta)
	var held := [0, 0]
	for i in bastions.size():
		_bastion_tick(i, delta)
		if bastions[i].owner >= 0:
			held[bastions[i].owner] += 1
	_territory(held, delta)


## Principe de PlanetSide 2 : la majorité des points décide du sens du compte à rebours.
func _territory(held: Array, delta: float) -> void:
	var n := bastions.size()
	var dir := 0
	if held[attacker] * 2 > n:
		dir = 1
	elif held[1 - attacker] * 2 > n:
		dir = -1
	if dir != grip_dir:
		if dir == 1:
			say.rpc("%s tient la majorité : capture en cours" % D.TEAM_NAME[attacker], D.TEAM_COLOR[attacker], "capture")
		elif dir == -1 and grip > 0.0:
			say.rpc("%s reprend la majorité" % D.TEAM_NAME[1 - attacker], D.TEAM_COLOR[1 - attacker])
		grip_dir = dir
	if dir == 1:
		grip += delta / map.capture * (D.ALL_POINTS if held[attacker] == n and n > 1 else 1.0)
	elif dir == -1 and grip > 0.0:
		grip -= delta / map.capture * D.TAKE_BACK
		if grip <= 0.0:
			stats.secured += 1
			say.rpc("Territoire sécurisé", D.TEAM_COLOR[1 - attacker], "capture")
	grip = clampf(grip, 0.0, 1.0)
	if grip >= 1.0:
		for b in bastions:
			b.owner = attacker
			b.cap = -1.0 if attacker == 0 else 1.0
		_finish(attacker)
	elif clock >= D.TIME_LIMIT:
		if dir != 1:
			_finish(1 - attacker)
		elif not extra:
			extra = true
			say.rpc("Prolongation : reprenez les points !", Color("fbeee6"), "debut")


func _waves(delta: float) -> void:
	wave_t -= delta
	if wave_t <= 0.0:
		wave_t = D.WAVE_EVERY
		waves += 1
		for t in 2:
			var n := creeps.filter(func(c): return c.team == t and c.kind in [0, 5, 6] and c.master == null).size()
			for lane in map.lanes:
				var way: Array = lane.path.duplicate()
				if t == 1:
					way.reverse()
				# les lourds devant, les mages derrière
				var group := []
				for k in (lane.heavies if waves % lane.heavy_every == 0 else 0):
					group.append(Creep.HEAVY)
				for k in lane.soldiers:
					group.append(Creep.SOLDIER)
				for k in lane.mages:
					group.append(Creep.MAGE)
				var ahead: Vector3 = (way[1] - way[0]).normalized()
				for k in group.size():
					if n >= D.CREEP_CAP:
						break
					n += 1
					var p: Vector3 = way[0] - ahead * 1.6 * floorf(k / 2.0) + ahead.cross(Vector3.UP) * (0.8 if k % 2 == 0 else -0.8)
					var c := _add_creep(next_id, t, p + Vector3.UP * 0.1, group[k])
					next_id += 1
					c.path = way.slice(1) + [map.bases[1 - t]]
	beast_t -= delta
	if beast_t <= 0.0:
		beast_t = D.BEAST_EVERY
		for i in map.patrols.size():
			var l: Array = map.patrols[i].path
			for k in map.patrols[i].count:
				var slot: int = i * 100 + k
				if creeps.any(func(c): return c.team == 2 and c.get_meta("slot", -1) == slot):
					continue
				var a: float = TAU * k / map.patrols[i].count
				var post: Vector3 = Vector3(cos(a), 0, sin(a)) * (1.6 if map.patrols[i].count > 1 else 0.0)
				var c := _add_creep(next_id, 2, l[0] + post + Vector3.UP * 0.1)
				next_id += 1
				c.set_meta("slot", slot)
				c.home = l[0] + post
				c.post = post
				c.patrol = l


## Une seule tanière par carte : Béhémoth, Rôdeur et Éclaireur, enterrés. Ils reviennent bien plus tard que les autres créatures.
func _lair(delta: float) -> void:
	if map.lair.is_empty():
		return
	if creeps.any(func(c): return c.kind >= Creep.BEHEMOTH):
		lair_t = D.LAIR_EVERY
		return
	lair_t -= delta
	if lair_t > 0.0:
		return
	for k in 3:
		var c := _add_creep(next_id, 2, lair_spot(k) + Vector3.UP * 0.05, Creep.BEHEMOTH + k)
		next_id += 1
		c.home = lair_spot(k)
		c.body.rotation.y = map.lair[1] + [0.0, 0.9, -0.8][k]
		c.dig()


func lair_spot(k: int) -> Vector3:
	return map.lair[0] + ([Vector3(0, 0, 1.4), Vector3(2.6, 0, -1.0), Vector3(-2.6, 0, -1.0)][k] as Vector3).rotated(Vector3.UP, map.lair[1])


func _add_creep(i: int, t: int, p: Vector3, kind := -1, look := 0) -> Node:
	var c := Creep.new()
	add_child(c)
	c.setup(self, i, t, kind if kind >= 0 else (1 if t == 2 else 0), look)
	c.global_position = p
	c.net_pos = p
	creeps.append(c)
	return c


func _bastion_tick(i: int, delta: float) -> void:
	var b: Dictionary = bastions[i]
	var d := count_near(b.pos, b.r, 1, 2.6) - count_near(b.pos, b.r, 0, 2.6)
	if effects.at("winter", b.pos, 16.0):
		d = 0
	b.cap = clampf(b.cap + clampi(d, -3, 3) * delta / 9.0, -1.0, 1.0)
	var now: int = b.owner
	if b.cap <= -1.0:
		now = 0
	elif b.cap >= 1.0:
		now = 1
	elif (now == 0 and b.cap > 0.0) or (now == 1 and b.cap < 0.0):
		now = -1
	if now != b.owner:
		b.owner = now
		if now >= 0:
			stats.captures += 1
			say.rpc("%s prend %s" % [D.TEAM_NAME[now], map.points[i].name], D.TEAM_COLOR[now], "capture")
	_fight(b, delta)


## Un combat commence quand les deux camps sont au bastion ; il paie à son issue.
func _fight(b: Dictionary, delta: float) -> void:
	var n := [count_near(b.pos, D.FIGHT_R, 0), count_near(b.pos, D.FIGHT_R, 1)]
	if b.fight.is_empty() and (n[0] == 0 or n[1] == 0):
		return
	for f in fighters:
		if not f.dead and f.global_position.distance_to(b.pos) < D.FIGHT_R:
			b.fight[f] = true
	if n[0] > 0 and n[1] > 0:
		b.lone = 0.0
		return
	b.lone += delta
	if b.lone < 3.0:
		return
	var w := 0 if n[0] > 0 else (1 if n[1] > 0 else -1)
	if w >= 0:
		stats.fights += 1
		for f in b.fight:
			var won: bool = f.team == w
			var g: float = (D.GOLD_WIN if won else D.GOLD_LOSS) * D.GOLD_SCALE
			f.earn(g)
			if by_peer.has(f.peer):
				say.rpc_id(f.peer, "Combat %s : +%d or" % ["gagné" if won else "perdu", int(g)], Color("ffe2a8"))
	b.fight.clear()
	b.lone = 0.0


func on_death(f) -> void:
	var who: Array = f.helpers.keys()
	if who.is_empty():
		say.rpc("%s est tombé" % f.pseudo, D.TEAM_COLOR[f.team])
		return
	var killer = who[0]
	for h in who:
		if f.helpers[h] > f.helpers[killer]:
			killer = h
	# soigner un allié qui se bat compte comme une aide
	for h in f.helpers:
		for s in h.healers:
			if not who.has(s):
				who.append(s)
	var pot := D.GOLD_KILL
	if f.streak >= 3:
		pot += minf(250.0, D.GOLD_BOUNTY * (f.streak - 2))
	var part := pot * D.GOLD_SCALE / who.size()
	for h in who:
		h.earn(part)
		if h != killer:
			h.assists += 1
		if by_peer.has(h.peer):
			gold_text.rpc_id(h.peer, f.global_position + Vector3.UP * 3, int(part), true)
	Fighter.W.collect(f, who)
	killer.kills += 1
	killer.streak += 1
	say.rpc("%s élimine %s" % [killer.pseudo, f.pseudo], D.TEAM_COLOR[killer.team])
	_send_roster()


func _finish(t: int) -> void:
	_broadcast()
	_send_roster()
	if not war.is_empty():
		war = War.after(war, t)
		War.save(war)
		War.seats = {0: lobby[0], 1: lobby[1]}
		over_t = D.VOTE
	ended.rpc(t, war)
	var kd := {}
	for h in D.HEROES:
		kd[h] = [0, 0]
	stats.healed = int(stats.healed)
	stats.stolen = int(stats.stolen)
	for f in fighters:
		kd[f.hero][0] += f.kills
		kd[f.hero][1] += f.deaths
	print("RESULT ", JSON.stringify({"winner": D.TEAM_NAME[t], "time": int(clock), "map": map.id, "grip": snappedf(grip, 0.01), "players": fighters.size(),
		"earned": fighters.map(func(f): return int(f.earned)), "kd": kd, "stats": stats}))


## 20 fois par seconde : chaque joueur ne reçoit que les ennemis qu'il peut voir.
func _broadcast() -> void:
	tick += 1
	var up := [0, 0]              # héros debout dans chaque camp
	for f in fighters:
		up[f.team] += int(not f.dead)
	var head := PackedFloat32Array([tick, clock, grip, grip_dir, countdown, up[0], up[1]])
	for b in bastions:
		head.append_array([b.owner, b.cap])
	world_state.rpc(head)
	var row := {}
	for f in fighters:
		row[f] = PackedFloat32Array([f.id, f.global_position.x, f.global_position.y, f.global_position.z, f.body.rotation.y,
			f.hp, f.max_hp(), (1 if f.dead else 0) + (2 if f.swing > 0.6 else 0) + (4 if f.marked > 0.0 or f.debt_t > 0.0 else 0), f.mask])
	for who in by_peer:
		var me = by_peer[who]
		var out := PackedFloat32Array()
		for f in fighters:
			if f == me or f.dead or sees(me, f):
				out.append_array(row[f])
		for i in range(0, out.size(), 9 * 30):
			heroes_state.rpc_id(who, tick, out.slice(i, i + 9 * 30))
		if tick % 2 == 0:
			own.rpc_id(who, [me.gold, me.cds, me.blink_cd, me.stun, me.silence, me.mist_t, me.respawn, me.has_shadow, ",".join(me.bag),
				me.root, me.slow, me.barrier, me.guard, me.knock_t > 0.0 or me.charge_t > 0.0 or me.hook_t > 0.0 or me.lance_t > 0.0 or me.bond_t > 0.0 or me.ice > 0.0 or me.carrier != null,
				me.elan, me.haste, Fighter.W.note(me), Fighter.W.label(me)])
	if tick % 2 == 0:
		var out := PackedFloat32Array()
		for c in creeps:
			out.append_array([c.id, c.team, c.kind, c.look, c.global_position.x, c.global_position.y, c.global_position.z, c.body.rotation.y, c.hp,
				(1 if c.rage > 0.0 else 0) + (2 if c.swing > 0.4 else 0) + (4 if c.hidden else 0)])
		for i in range(0, maxi(1, out.size()), 10 * 28):
			creeps_state.rpc(tick, out.slice(i, i + 10 * 28))


# --- ordres des joueurs, vérifiés avant usage ---------------------------------
func _sender():
	return by_peer.get(multiplayer.get_remote_sender_id()) if server else null


@rpc("any_peer", "call_remote", "unreliable_ordered")
func order(move: Vector2, look: Vector3, atk: bool) -> void:
	var f = _sender()
	if f and move.is_finite() and look.is_finite() and look.length() > 0.1:
		move = move.limit_length(1.0)
		f.wish = Vector3(move.x, 0, move.y)
		f.aim = look.normalized()
		f.attack = atk


@rpc("any_peer", "call_remote", "reliable")
func act(kind: String, arg: String) -> void:
	var f = _sender()
	if not f:
		return
	match kind:
		"cast": f.cast(int(arg))
		"jump": f.jump = true
		"blink": f.blink()
		"buy": f.buy(arg)


# ============================== client ========================================
func host(minimum: int, hero: String, pseudo: String, where := "", land := "") -> void:
	if server_pid > 0:
		OS.kill(server_pid)
	var cmd := ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--", "--server", "--min=%d" % minimum, "--port=%d" % port, "--continent=" + land if land != "" else "--carte=" + (where if where != "" else str(map.id))]
	for k in ["batailles", "prise"]:     # essais
		if args.has(k):
			cmd.append("--%s=%s" % [k, args[k]])
	server_pid = OS.create_process(OS.get_executable_path(), cmd)
	join("127.0.0.1", hero, pseudo)


func join(ip: String, hero: String, pseudo: String) -> void:
	address = ip
	my_hero = hero
	my_name = pseudo
	status = "Connexion à %s…" % ip
	if hud and tries == 0:
		hud.loading("affiche", "Connexion…", "Recherche du serveur à l'adresse %s" % ip)
	var p := ENetMultiplayerPeer.new()
	if p.create_client(ip, port) != OK:
		_retry()
		return
	multiplayer.multiplayer_peer = p


func _retry() -> void:
	tries += 1
	if tries > 4:
		to_menu("Serveur introuvable à l'adresse %s." % address)
		return
	await get_tree().create_timer(1.0).timeout
	join(address, my_hero, my_name)


func to_menu(_why := "") -> void:
	Hud.notice = _why
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	multiplayer.multiplayer_peer.close()
	if args.has("drone"):
		print("QUITTE ", _why)
		get_tree().quit()
		return
	get_tree().reload_current_scene.call_deferred()


func send(kind: String, arg := "") -> void:
	if player:
		act.rpc_id(1, kind, arg)


@rpc("authority", "call_remote", "reliable")
func roster(l: Array, minimum: int, on: bool, where: String, front: Dictionary) -> void:
	var turn: bool = not front.is_empty() and int(front.attacker) != attacker     # même carte, autre assaillant
	if not over:
		war = front
	if where != map.id or (turn and not over):
		print("Carte du serveur : ", where)
		if not load_map(where):
			to_menu("Il te manque la carte « %s »." % where)
			return
	min_team = minimum
	started = on
	if status != "" and hud:      # on vient d'arriver : le paysage de la carte, le temps de lire son nom
		hud.loading("charge_" + map.id, map.name, map.about, 2.6)
	status = ""
	var keep := {}
	for e in l:
		keep[e[0]] = true
		var f = find_fighter(e[0])
		if f == null:
			f = _add_fighter(e[0], e[2], e[3], e[4])
			f.net_pos = spawn_point(e[2])
			f.global_position = f.net_pos
			if e[1] == multiplayer.get_unique_id():
				player = f
				var ctl: Node = load("res://tests/drone.gd").new() if args.has("drone") else PlayerCtl.new()
				ctl.m = self
				ctl.f = f
				ctl.name = "Commandes"
				f.add_child(ctl)
		f.kills = e[5]
		f.deaths = e[6]
		f.assists = e[7]
		f.earned = e[8]
	for f in fighters.duplicate():
		if not keep.has(f.id):
			fighters.erase(f)
			f.queue_free()
	_count()


func find_fighter(i: int):
	for f in fighters:
		if f.id == i:
			return f
	return null


@rpc("authority", "call_remote", "unreliable_ordered")
func world_state(h: PackedFloat32Array) -> void:
	clock = h[1]
	grip = h[2]
	grip_dir = int(h[3])
	countdown = h[4]
	standing = [int(h[5]), int(h[6])]
	if h.size() != 7 + bastions.size() * 2:
		return                # la carte du serveur n'est pas encore construite ici
	for i in bastions.size():
		bastions[i].owner = int(h[7 + i * 2])
		bastions[i].cap = h[8 + i * 2]


@rpc("authority", "call_remote", "unreliable")
func heroes_state(t: int, a: PackedFloat32Array) -> void:
	if t < tick:
		return
	tick = t
	for i in range(0, a.size(), 9):
		var f = find_fighter(int(a[i]))
		if f == null:
			continue
		f.seen = t
		f.net_pos = Vector3(a[i + 1], a[i + 2], a[i + 3])
		f.net_yaw = a[i + 4]
		f.hp = a[i + 5]
		f.net_max = a[i + 6]
		var fl := int(a[i + 7])
		var was: bool = f.dead
		f.dead = fl & 1 == 1
		if f.dead and not was and f == player:
			Sfx.ui(self, "mort", -3.0)
		if f.dead and not was and f.shown and not headless:
			_corpse(f)
		if was != f.dead or not f.shown:
			f.global_position = f.net_pos
		if fl & 2 and f.swing < 0.2:
			f.swing = 1.0
			if not f.info.has("shot") and f.visible and not headless:
				Sfx.at(self, {"rugmar": "masse", "hjarn": "taille", "isaude": "lance", "brannoc": "masse"}.get(f.hero, "elan"), f.global_position + Vector3.UP, -2.0)
		f.marked = 1.0 if fl & 4 else 0.0
		f.set_mask(int(a[i + 8]))
	for f in fighters:
		f.shown = tick - f.seen < 4


@rpc("authority", "call_remote", "unreliable")
func creeps_state(t: int, a: PackedFloat32Array) -> void:
	var known := {}
	for c in creeps:
		known[c.id] = c
	for i in range(0, a.size(), 10):
		var p := Vector3(a[i + 4], a[i + 5], a[i + 6])
		var c = known.get(int(a[i]))
		if c and c.team != int(a[i + 1]):      # créature dressée : elle change de camp
			c.dead = true
			creeps.erase(c)
			c.queue_free()
			c = null
		if c == null:
			c = _add_creep(int(a[i]), int(a[i + 1]), p, int(a[i + 2]), int(a[i + 3]))
		c.net_pos = p
		c.net_yaw = a[i + 7]
		c.hp = a[i + 8]
		c.rage = float(int(a[i + 9]) & 1)
		c.hidden = int(a[i + 9]) & 4 != 0
		if int(a[i + 9]) & 2 and c.swing < 0.2:
			c.swing = 1.0
		c.seen = t
	for c in creeps.duplicate():
		if t - c.seen > 6:
			c.dead = true
			creeps.erase(c)
			c.fall()


@rpc("authority", "call_remote", "unreliable_ordered")
func own(s: Array) -> void:
	if player == null:
		return
	player.gold = s[0]
	player.cds = s[1]
	player.blink_cd = s[2]
	player.stun = s[3]
	player.silence = s[4]
	player.mist_t = s[5]
	player.respawn = s[6]
	player.has_shadow = s[7]
	player.bag = Array(s[8].split(",", false))
	player.root = s[9]
	player.slow = s[10]
	player.barrier = s[11]
	player.guard = s[12]
	player.forced = s[13]
	player.elan = s[14]
	player.haste = s[15]
	player.note = s[16]
	player.alt = s[17]


func _paint() -> void:
	for i in bastions.size():
		var b: Dictionary = bastions[i]
		var c := Color("cdbcb4").lerp(D.TEAM_COLOR[0 if b.cap < 0 else 1], absf(b.cap))
		ring_mats[i].albedo_color = c
		ring_mats[i].emission = c
		if i < flag_mats.size():
			for k in [flag_mats[i], looks.way_flags[i]]:      # le grand drapeau du point, et les fanions des chemins alentour
				k.set_shader_parameter("team", Color("cdbcb4") if b.owner < 0 else D.TEAM_COLOR[b.owner])
	for l in links.duplicate():
		l.t -= get_physics_process_delta_time()
		var a = find_fighter(l.a)
		var b = find_fighter(l.b)
		if l.t <= 0.0 or a == null or b == null or a.dead or b.dead:
			l.node.queue_free()
			links.erase(l)
			continue
		var pa: Vector3 = a.global_position + Vector3.UP * 1.2
		var pb: Vector3 = b.global_position + Vector3.UP * 1.2
		l.node.visible = a.visible and b.visible and pa.distance_to(pb) > 0.3
		if l.node.visible and absf((pb - pa).normalized().y) < 0.99:
			l.node.look_at_from_position((pa + pb) / 2.0, pb)
			l.node.scale = Vector3(1, 1, pa.distance_to(pb))
			for q in l.node.get_children():
				q.material_override.set_shader_parameter("long", pa.distance_to(pb))


# ============================== événements partagés ===========================
## Le camp qui a l'initiative choisit où frapper ; sans vote, le sort décide.
@rpc("any_peer", "call_remote", "reliable")
func vote(where: String) -> void:
	var f = _sender()
	if f == null or not over or war.is_empty() or f.team != int(war.attacker) or not where in war.open:
		return
	polls[f.id] = where
	var sum := {}
	for k in polls.values():
		sum[k] = sum.get(k, 0) + 1
	tally.rpc(sum)


@rpc("authority", "call_local", "reliable")
func tally(sum: Dictionary) -> void:
	if hud and hud.land:
		hud.land.votes = sum


func _elect() -> void:
	if war.is_empty():
		return
	if int(war.conquered) >= 0:   # continent gagné : on passe au suivant, celui-ci repart de zéro
		War.save(War.fresh(war.id))
		back.guerre = War.beyond(war.id)
		return
	var best := 0
	for k in war.open:
		var n: int = polls.values().count(k)
		if n > best:
			best = n
			war.target = k
	War.save(war)


## Client : la bataille suivante commence, on revient avec le même héros et le même camp.
func _follow() -> void:
	back = {"ip": address, "hero": my_hero, "name": my_name, "team": player.team if player else -1, "pid": server_pid, "port": port}
	server_pid = -1               # le serveur hébergé ici doit survivre au changement de scène
	multiplayer.multiplayer_peer.close()
	get_tree().reload_current_scene.call_deferred()


@rpc("authority", "call_local", "reliable")
func ended(t: int, front: Dictionary) -> void:
	over = true
	war = front
	winner = t
	if hud and hud.menu_open():
		hud.menu.close()
	if not server and not headless:
		Sfx.ui(self, "victoire" if player and player.team == t else "defaite")
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


@rpc("authority", "call_remote", "reliable")
func say(t: String, c: Color, sound := "") -> void:
	if sound != "":
		var good: bool = player == null or c == D.TEAM_COLOR[player.team]
		Sfx.ui(self, sound if sound != "capture" or good else "perte", -5.0)
	feed.push_front({"t": t, "c": c, "at": Time.get_ticks_msec()})
	feed = feed.slice(0, 6)


func tell_hit(f, p: Vector3, v: int, bad: bool) -> void:
	if by_peer.has(f.peer) and v > 0:
		hit_text.rpc_id(f.peer, p, str(v), bad)


@rpc("authority", "call_remote", "unreliable")
func hit_text(p: Vector3, t: String, bad: bool) -> void:
	if bad:
		hurt_at = Time.get_ticks_msec()
		Sfx.ui(self, "choc", -8.0)
		Sfx.excite(0.2)
	else:
		hit_at = Time.get_ticks_msec()
		Sfx.ui(self, "touche", -10.0)
		Sfx.excite(0.14)
	texts.append({"p": p + Vector3(randf_range(-0.4, 0.4), 0, 0), "t": t, "c": Color("ff7a66") if bad else Color.WHITE, "at": Time.get_ticks_msec()})


@rpc("authority", "call_remote", "reliable")
func gold_text(p: Vector3, v: int, hero := false) -> void:
	Sfx.ui(self, "victime" if hero else "or", -4.0 if hero else -8.0)
	texts.append({"p": p, "t": "+%d d'or" % v, "c": Color("ffd24a"), "at": Time.get_ticks_msec(), "gold": true})


@rpc("authority", "call_remote", "unreliable")
func burst(p: Vector3, c: Color, size: float) -> void:
	if headless:
		return
	if size <= 1.8 or c != BLAST:
		sparks(p, c, size)
		Eclats.star(self, p, c, 0.45 + size * 0.75, 0.16 + size * 0.05)
		Eclats.puff(self, p, 0.25 + size * 0.4, 0.55 + size * 0.2, 0.0, Color("9a8f88").lerp(c, 0.25), 0.8)
		Eclats.flash(self, p, c, 1.6 * size, 2.5 + size * 2.0, 0.16)
	if size > 1.8 and c == BLAST:
		Sfx.at(self, "explosion", p, 2.0, 1.0, 120.0)
		preload("res://scripts/player.gd").shake(self, p, size / 3.2)
		if player and player.global_position.distance_to(p) < 25.0:
			Sfx.excite(0.12)
		Eclats.blast(self, p, size)

## Le héros abattu tombe à la renverse, puis disparaît dans une bouffée de fumée. Le vrai est déjà caché.
class Corpse extends Node3D:
	var swing := 0.0
	var hero := ""


func _corpse(f) -> void:
	var c := Corpse.new()
	c.hero = f.face().hero
	var body := Node3D.new()
	c.add_child(body)
	add_child(c)
	c.global_position = f.global_position
	body.rotation.y = f.body.rotation.y
	preload("res://scripts/bodies.gd").build(self, body, body, c.hero, f.face().team)
	for n in body.get_children():
		if n.has_method("die"):
			n.die()
	var tw := c.create_tween()
	tw.tween_interval(0.16)
	tw.tween_property(body, "rotation:x", PI * 0.47, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(body, "position:y", 0.16, 0.42)
	tw.tween_callback(func():
		Eclats.puff(self, c.global_position + Vector3.UP * 0.3, 0.9, 0.8, 0.0, Color("94806c"))
		Sfx.at(self, "corps", c.global_position, 0.0))
	tw.tween_interval(2.2)
	tw.tween_callback(func(): sparks(c.global_position + Vector3.UP * 0.3, Color("9a8f88"), 0.8, true))
	tw.tween_interval(0.12)
	tw.tween_callback(c.queue_free)


## Gerbe et bruit d'eau quand quelqu'un s'envole d'un geyser.
func geyser(p: Vector3) -> void:
	sparks(p + Vector3.UP * 0.5, Color("c8f4f0"), 1.2)
	Sfx.at(self, "elan", p + Vector3.UP, 2.0)


## Gerbe d'éclats, ou fumée sombre.
func sparks(p: Vector3, c: Color, size: float, smoke := false) -> void:
	Eclats.sparks(self, p, c, size, smoke)


## Une compétence part : prévient ceux qui voient le héros (un Vesk caché ne se trahit pas).
func tell_cast(f, i: int) -> void:
	for who in by_peer:
		if f.hero == "quill" and by_peer[who].team != f.team:
			continue          # son geste dirait lequel est le vrai parmi ses reflets
		if sees(by_peer[who], f):
			gesture.rpc_id(who, f.id, i)


@rpc("authority", "call_remote", "unreliable")
func gesture(i: int, skill: int) -> void:
	var f = find_fighter(i)
	if f == null or headless:
		return
	for n in f.body.get_children():
		if n.has_method("gesture"):
			n.gesture(skill)
	Sfx.at(self, "%s_%d" % [f.hero, skill], f.global_position + Vector3.UP, 3.0 if skill == 3 else -1.0, 1.0, 110.0 if skill == 3 else 75.0)
	# anneau au sol, à la couleur du camp
	var wide := 5.0 if skill == 3 else 2.3
	var c: Color = D.TEAM_COLOR[f.team]
	Eclats.wave(self, wide, feet(f) + Vector3.UP * 0.09, c, 0.5 if skill == 3 else 0.35)
	if skill == 3:
		Eclats.flash(self, f.global_position + Vector3.UP * 1.5, c, 5.0, 12.0, 0.6)
		sparks(f.global_position + Vector3.UP, c, 1.4)


## Boule lancée par un mage : l'affichage seulement, le serveur a déjà compté les dégâts.
@rpc("authority", "call_remote", "unreliable")
func bolt(a: Vector3, b: Vector3, t: int) -> void:
	if headless:
		return
	var k := ball(self, 0.2, a, D.TEAM_COLOR[t].lightened(0.35), true)
	if a.distance_to(b) > 0.5 and absf((b - a).normalized().y) < 0.99:
		k.look_at(b)
	Eclats.trail(k, D.TEAM_COLOR[t], 2.4, 0.75, 1.0)
	Eclats.halo(k, D.TEAM_COLOR[t], 1.1)
	Eclats.shed(k, D.TEAM_COLOR[t])
	var tw := create_tween()
	Sfx.at(self, "magie", a, -9.0, 0.8)
	tw.tween_property(k, "position", b, a.distance_to(b) / 34.0)
	tw.tween_callback(func():
		burst(b, D.TEAM_COLOR[t], 0.5)
		k.queue_free())


## Coup de poing au sol d'un lourd.
@rpc("authority", "call_remote", "unreliable")
func slam(p: Vector3, r: float) -> void:
	if headless:
		return
	Sfx.at(self, "coup_sol", p, 1.0)
	preload("res://scripts/player.gd").shake(self, p, 0.5)
	sparks(p + Vector3.UP * 0.2, Color("a3846a"), 0.9)
	Eclats.debris(self, p + Vector3.UP * 0.2, 1.2, Color("6b5747"))
	for i in 8:                   # la poussière part en couronne
		var d := Vector3(cos(i * TAU / 8.0), 0, sin(i * TAU / 8.0))
		var k := Eclats.puff(self, p + d * r * 0.3 + Vector3.UP * 0.2, 0.75, randf_range(0.8, 1.2), 0.0, Color("94806c"), 0.3)
		k.create_tween().tween_property(k, "position", p + d * r * 0.95 + Vector3.UP * 0.35, 0.7).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	Eclats.wave(self, r, Vector3(p.x, p.y + 0.09, p.z), Color(0.95, 0.8, 0.6, 0.9), 0.35)


@rpc("authority", "call_local", "reliable")
func knife(i: int, p: Vector3, dir: Vector3, dmg: float, reach: float) -> void:
	var f = find_fighter(i)
	if f == null:
		return
	var k := Knife.new()
	k.m = self
	k.src = f
	k.team = f.team
	k.dmg = dmg
	k.left = reach
	k.vel = dir * float(f.info.shot)
	k.splash = f.info.get("splash", 0.0)
	add_child(k)
	k.global_position = p
	if headless:
		return
	if k.splash > 0.0:
		Sfx.at(self, "bombe_jet", p, -2.0)
		if Model.prop(k, "tobrec", "Bombe", 0.5):
			k.create_tween().set_loops().tween_property(k, "rotation:x", -TAU, 0.6).as_relative()
		else:
			ball(k, 0.22, Vector3.ZERO, Color("2a1a1e"))
		ball(k, 0.07, Vector3(0, 0.26, 0), Color("ff8a4a"), true)
		Eclats.fuse(self, k)
		Eclats.puff(self, p, 0.45, 0.6, 0.0, Color("8a817c"))
		return
	if absf(dir.y) < 0.99:
		k.look_at(p + dir)
	Sfx.at(self, {"vesk": "dague", "orsane": "arbalete", "rikka": "monnaie", "seve": "graine", "quill": "eventail"}.get(f.hero, "lance"), p,
		-3.0)
	k.tone = MISSILE.get(f.hero, k.tone)
	Eclats.star(self, p, k.tone, 0.5, 0.12)      # le départ du tir
	_missile(k, f.hero)


## Lumière du tir de chaque héros : traînée, départ et impact.
const MISSILE := {"vesk": Color("4fd8f0"), "orsane": Color("ffd9a0"), "rikka": Color("ff8a3c"), "seve": Color("9ae060"), "quill": Color("d08af0")}


## Ce que chaque héros lance vraiment. Le projectile regarde vers -Z.
func _missile(k: Node3D, hero: String) -> void:
	var glow := Color("fff0cf")
	var spin: Node3D = null
	match hero:
		"vesk":               # sa dague-hameçon tourne sur elle-même
			glow = Color("7fe6f2")
			spin = Node3D.new()
			k.add_child(spin)
			var flat := Node3D.new()      # le crochet bien visible de côté
			flat.rotation.y = PI / 2
			spin.add_child(flat)
			if not Model.prop(flat, "vesk", "Hamecon", 0.8):
				box(flat, Vector3(0.05, 0.5, 0.12), Vector3.ZERO, Color("e8e0da"))
			spin.create_tween().set_loops().tween_property(spin, "rotation:x", -TAU, 0.28).as_relative()
		"orsane":             # carreau : hampe, pointe et empennage
			Rendu.thing(k, "carreau", Vector3.ZERO, Vector3.ONE * 1.15)
		"rikka":              # une pièce de cuivre rouge
			glow = Color("ff9a62")
			spin = Node3D.new()
			k.add_child(spin)
			Rendu.thing(spin, "ecu", Vector3.ZERO, Vector3.ONE * 1.2)
			spin.create_tween().set_loops().tween_property(spin, "rotation:x", TAU, 0.3).as_relative()
		"seve":               # graine lumineuse entourée de deux feuilles
			glow = Color("a8e07a")
			spin = Node3D.new()
			k.add_child(spin)
			Rendu.thing(spin, "graine", Vector3.ZERO, Vector3.ONE * 1.2)
			spin.create_tween().set_loops().tween_property(spin, "rotation:z", TAU, 0.5).as_relative()
		"quill":              # lame de verre, comme ses éventails
			glow = Color("e6c8f2")
			spin = Node3D.new()
			k.add_child(spin)
			Rendu.thing(spin, "lame", Vector3.ZERO, Vector3.ONE * 1.25)
			spin.create_tween().set_loops().tween_property(spin, "rotation:z", TAU, 0.35).as_relative()
		_:
			box(k, Vector3(0.07, 0.07, 0.6), Vector3.ZERO, glow, true)
	glow = MISSILE.get(hero, glow)
	Eclats.trail(k, glow, 3.6 if hero == "orsane" else 2.6, 0.2 if hero == "orsane" else 0.4, 1.0 if hero in ["seve", "quill"] else 0.35)
	if hero != "orsane":
		Eclats.halo(k, glow, 0.95 if hero in ["seve", "quill"] else 0.7)
		Eclats.shed(k, glow, 20 if hero in ["seve", "quill"] else 12, 0.6 if hero == "seve" else -1.5)


func make_wall(t: int, p: Vector3, dir: Vector3, size: Vector3, hp: float, life: float, bridge := false) -> void:
	wall.rpc(next_id, t, p, dir, size, hp, life, bridge)
	var w = walls[next_id]
	next_id += 1
	if bridge:
		return
	for f in fighters + creeps:
		var l: Vector3 = w.global_transform.affine_inverse() * f.global_position
		if not f.dead and absf(l.x) < size.x / 2 + 0.5 and absf(l.z) < size.z / 2 + 0.5:
			l.z = (size.z / 2 + 0.6) * (1.0 if l.z >= 0 else -1.0)
			f.global_position = w.global_transform * l


@rpc("authority", "call_local", "reliable")
func wall(i: int, t: int, p: Vector3, dir: Vector3, size: Vector3, hp: float, life: float, bridge: bool) -> void:
	var w := Wall.new()
	add_child(w)
	w.setup(self, t, size, hp, life, bridge)
	w.id = i
	w.global_position = Vector3(p.x, 0, p.z)
	w.rotation.y = atan2(dir.x, dir.z)
	walls[i] = w


@rpc("authority", "call_local", "reliable")
func wall_gone(i: int, broken: bool) -> void:
	var w = walls.get(i)
	if w:
		if broken:
			burst(w.global_position + Vector3.UP, Color("b9a79c"), 1.6)
			if not headless:
				sparks(w.global_position + Vector3.UP, Color("8d7f76"), 1.8, true)
			Sfx.at(self, "mur", w.global_position, 1.0)
		walls.erase(i)
		w.queue_free()


@rpc("authority", "call_local", "reliable")
func shield(t: int, p: Vector3, dir: Vector3, life: float) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = Vector3(p.x, 0, p.z)
	n.rotation.y = atan2(dir.x, dir.z)
	var c: Color = D.TEAM_COLOR[t]
	if headless:
		box(n, Vector3(6.4, 2.8, 0.08), Vector3(0, 1.4, 0), c)
	else:
		Eclats.field(n, Vector2(6.4, 2.8), Vector3(0, 1.4, 0), c)
	if headless or not Model.prop(n, "rugmar", "Herse", 1.9):
		box(n, Vector3(1.0, 1.5, 0.16), Vector3(0, 0.75, 0), c)
	else:
		n.get_child(-1).position.y += 0.95
	shields.append({"team": t, "pos": n.global_position + Vector3.UP * 1.3, "dir": dir, "t": life, "node": n})


@rpc("authority", "call_local", "reliable")
func pocket(p: Vector3) -> void:
	var v := mist(Vector3(p.x, 1.5, p.z), Vector3(13, 6, 13), 2.2, RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID)
	pockets.append({"pos": Vector3(p.x, 0, p.z), "t": 6.0, "node": v})


@rpc("authority", "call_remote", "reliable")
func shadow(i: int, p: Vector3, on: bool) -> void:
	if shadows.has(i):
		shadows[i].queue_free()
		shadows.erase(i)
	if on:
		var n := Node3D.new()
		add_child(n)
		n.global_position = p
		shadows[i] = n
		if headless or not Model.ghost(n, "vesk"):
			cone(n, 0.05, 0.6, 1.9, Vector3.UP * 0.95, Color(0.3, 0.76, 0.81, 0.45))
		var f = find_fighter(i)
		if f:
			n.rotation.y = f.body.rotation.y


@rpc("authority", "call_local", "reliable")
func fx(kind: String, t: int, owner_id: int, p: Vector3, dir: Vector3, life: float, on_id: int) -> void:
	effects.add(kind, t, owner_id, p, dir, life, on_id)


@rpc("authority", "call_remote", "reliable")
func fx_gone(kind: String, p: Vector3) -> void:
	for e in effects.list:
		if e.kind == kind and e.pos.distance_to(p) < 0.1:
			e.t = 0.0


@rpc("authority", "call_remote", "reliable")
func linked(a: int, b: int, life: float) -> void:
	if headless:
		return
	var n := Node3D.new()           # une liane de lumière verte, deux brins qui se tordent l'un autour de l'autre
	add_child(n)
	for k in 2:
		var q := MeshInstance3D.new()
		var mesh := QuadMesh.new()
		mesh.size = Vector2(0.22, 1.0)
		mesh.subdivide_depth = 24
		q.mesh = mesh
		q.material_override = Rendu.matter("lien", {"twist": float(k)})
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.extra_cull_margin = 4.0
		q.rotation.x = -PI / 2
		n.add_child(q)
	links.append({"a": a, "b": b, "t": life, "node": n})


func tell_team(t: int, txt: String) -> void:
	for f in fighters:
		if f.team == t and by_peer.has(f.peer):
			say.rpc_id(f.peer, txt, D.TEAM_COLOR[t])


## Explosion : héros et creeps ennemis, et murs ennemis avec un multiplicateur.
func blast(src, p: Vector3, r: float, dmg: float, wall_mul: float) -> void:
	burst.rpc(p, BLAST, maxf(1.9, r * 0.8))
	for f in targets(src.team):
		if (f.global_position + Vector3.UP).distance_to(p) < r + 0.5:
			f.hurt(dmg, src)
	for w in walls.values():
		if w.team != src.team and wall_dist(w, p) < r:
			w.hurt(dmg * wall_mul, src)


# --- requêtes -----------------------------------------------------------------
func heroes(not_team: int) -> Array:
	return fighters.filter(func(f): return f.team != not_team and not f.dead)


func allies(t: int) -> Array:
	return fighters.filter(func(f): return f.team == t and not f.dead)


func find_unit(i: int):
	for f in fighters + creeps:
		if f.id == i:
			return f
	return null


func wall_dist(w, p: Vector3) -> float:
	var l: Vector3 = w.global_transform.affine_inverse() * p
	var h: Vector3 = w.size / 2.0
	return Vector3(maxf(0, absf(l.x) - h.x), maxf(0, absf(l.y - h.y) - h.y), maxf(0, absf(l.z) - h.z)).length()


func is_free(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.8
	q.shape = s
	q.transform.origin = p + Vector3.UP * 1.2
	q.collision_mask = 1 | 4
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func targets(not_team: int) -> Array:
	return (fighters + creeps).filter(func(f): return f.team != not_team and not f.dead and not f.get("hidden"))


## Un héros caché dans la brume n'est vu que de près, ou s'il vient d'attaquer.
func sees(a, b) -> bool:
	if a.team == b.team or not b.has_method("in_mist") or b.revealed > 0.0:
		return true
	var d: float = a.global_position.distance_to(b.global_position)
	return (not b.in_mist() or d < 5.0) and (d < D.STORM_SIGHT or storm(clock) < 0.5)


## « tall » : hauteur comptée au-dessus du point ; ainsi un point à l'étage ne se prend pas d'en bas.
func count_near(p: Vector3, r: float, t: int, tall := 99.0) -> int:
	var n := 0
	for f in fighters:
		var d: Vector3 = f.global_position - p
		if f.team == t and not f.dead and Vector2(d.x, d.z).length() < r and d.y > -1.0 and d.y < tall:
			n += 1
	return n


func ray(a: Vector3, b: Vector3, mask: int) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, mask))


## Hauteur du sol sous un point : 0, un étage ou un rempart.
func floor_at(p: Vector3) -> float:
	var r := ray(p + Vector3.UP * 0.4, p + Vector3.DOWN * 40.0, 1)
	return r.position.y if r and r.position.y > 0.06 else 0.0


func feet(f) -> Vector3:
	var p: Vector3 = f.global_position
	return Vector3(p.x, floor_at(p), p.z)


func clear(a, b) -> bool:
	return ray(a.global_position + Vector3.UP * 1.3, b.global_position + Vector3.UP * 1.1, 1 | 4).is_empty()


func spawn_point(t: int) -> Vector3:
	var out: Vector3 = map.bases[t].normalized()
	return map.bases[t] + out * randf_range(-4, 4) + out.cross(Vector3.UP) * randf_range(-7, 7) + Vector3.UP * 0.1


## Brume naturelle ou lâchée par Vesk, sauf là où Hjarn l'a figée.
func misty(p: Vector3) -> bool:
	return (in_mist_zone(p) or in_pocket(p)) and not effects.at("freeze", p, 7.0)


func disguised(e) -> bool:
	return e.get("pseudo") != null and e.mask > 0


func in_pocket(p: Vector3) -> bool:
	for k in pockets:
		if k.pos.distance_to(p) < 6.0:
			return true
	return false


## Outil de test : captures d'écran à des instants donnés, puis sortie.
func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	if args.has("fin"):           # essai de la guerre : l'écran entre deux batailles
		while not over:
			await get_tree().physics_frame
		await _snap(dir, "fin_%s" % map.id, 4.0)
		return
	await _snap(dir, "menu", 1.0)
	while not started:
		await get_tree().physics_frame
	if args.has("achats"):        # serveur de test lancé avec --or=9000
		hud.toggle_shop()
		await get_tree().create_timer(0.4).timeout
		for id in ["C", "P", "PC", "L", "L", "LE", "EF", "LE", "F"]:
			var at: Vector2 = get_viewport().get_screen_transform() * hud.shop.spots[id].get_center()
			var move := InputEventMouseMotion.new()
			move.position = at
			move.global_position = at
			Input.parse_input_event(move)
			await _snap(dir, "survol_" + id, 0.15)
			for down in [true, false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.position = at
				e.global_position = at
				e.pressed = down
				Input.parse_input_event(e)
			await _snap(dir, "achat_" + id, 0.35)
			print("ACHAT ", id, "  sac ", player.bag, "  or ", int(player.gold), "  ", hud.shop.refusal)
		hud.toggle_shop()
		await _snap(dir, "sac", 0.3)
		get_tree().quit()
		return
	if args.has("train"):
		var from: Vector3 = player.global_position
		_key(KEY_W, true)
		await get_tree().create_timer(3.0).timeout
		_key(KEY_E, true)
		await get_tree().create_timer(0.5).timeout
		print("AVANCE ", from.distance_to(player.global_position), " RECHARGE ", player.cds)
		await get_tree().create_timer(2.5).timeout
		_key(KEY_W, false)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if args.has("nu"):            # photo sans interface (maquettes)
		hud.visible = false
	for k in [2, 14, 24, 34]:
		while clock < k:
			await get_tree().physics_frame
		await _snap(dir, "t%d" % k, 0.1)
	_key(Settings.keys.scores, true)
	await _snap(dir, "scores", 0.3)
	_key(Settings.keys.scores, false)
	hud.toggle_shop()
	await _snap(dir, "boutique", 0.5)
	hud.toggle_shop()
	for p in ["pause", "fiche", "reglages"]:
		hud.open_menu(p)
		await _snap(dir, p, 0.5)
	hud.menu.close()
	print("IMAGE carte graphique ", snappedf(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), 0.1), " ms, processeur ", snappedf(RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()), 0.1), " ms")
	print("FPS ", Engine.get_frames_per_second())
	get_tree().quit()


func _snap(dir: String, n: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	if headless:
		return
	RenderingServer.force_draw(false)      # marche aussi quand l'écran est en veille
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
