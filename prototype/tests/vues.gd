extends Node
## Photos de la carte et des creeps : godot --path . --position 2080,90 res://tests/vues.tscn -- --carte=base --dossier=shots/vues [--heros=tobrec]
func _ready() -> void:
	get_window().unfocusable = true
	var m: Node = load("res://main.tscn").instantiate()
	add_child(m)
	m.hud.visible = false
	m.hud.menu._backdrop(false)
	var dir: String = m.args.get("dossier", "shots/vues")
	DirAccess.make_dir_recursive_absolute(dir)
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var l := []
	for t in 2:
		for k in 4:
			l.append(m._add_creep(1000 + l.size(), t, Vector3(-40 + k * 2.2, 0, 1.5 - t * 5), [0, 5, 6, 4][k]))
	for k in 2:
		l.append(m._add_creep(1000 + l.size(), [2, 1][k], Vector3(-31 + k * 3, 0, -1), 1))
	var alone: Node = m._add_creep(1100, 2, Vector3(-4, 0, -24), 1)
	alone.net_yaw = 1.2
	for t in 2:
		var f: Node = m._add_fighter(1 + t, t, m.args.get("heros", "vesk"), "Test")
		f.global_position = Vector3(-43, 0, 1.5 - t * 5)
		f.net_pos = f.global_position
		f.shown = true
	for c in l:
		c.net_yaw = PI
	if m.args.has("heros"):       # gros plan sur un héros : attente, coup, course
		var f: Node = m.find_fighter(1)
		f.net_yaw = PI - 0.5
		m.find_fighter(2).net_yaw = 0.6
		for c in l:
			c.visible = false
		cam.look_at_from_position(Vector3(-41.2, 1.9, 5.6), Vector3(-42.4, 1.0, 0))
		await get_tree().create_timer(1.5).timeout
		await photo(dir + "/h0.png")
		if m.args.has("or"):      # l'or du dernier coup, à trois instants
			m.hud.visible = true
			m.hud.menu.visible = false
			m.started = true
			m.player = m.find_fighter(2)
			m.gold_text(l[0].global_position + Vector3.UP * 2.2, 45)
			l[0].visible = true
			for k in 3:
				await get_tree().create_timer([0.1, 0.5, 0.6][k]).timeout
				await photo("%s/or%d.png" % [dir, k])
			get_tree().quit()
			return
		if f.hero == "quill":         # geste, et un reflet à côté de lui
			m._add_creep(1300, 0, Vector3(-41.2, 0, 0.6), 3, 1).net_yaw = PI - 0.5
			m.gesture(1, 0)
			for k in 3:
				await get_tree().create_timer(0.2).timeout
				await photo("%s/geste%d.png" % [dir, k])
			await get_tree().create_timer(0.8).timeout
		if f.hero in ["hjarn", "rikka"]:     # vue de dos, puis geste des compétences
			cam.look_at_from_position(Vector3(-42.4, 2.2, 0.6), Vector3(-43, 1.35, -3.5))
			await get_tree().create_timer(0.6).timeout
			await photo(dir + "/dos.png")
			cam.look_at_from_position(Vector3(-41.2, 1.9, 5.6), Vector3(-42.4, 1.0, 0))
			m.gesture(1, 0)
			for k in 4:
				await get_tree().create_timer(0.16).timeout
				await photo("%s/geste%d.png" % [dir, k])
			await get_tree().create_timer(0.8).timeout
		if f.hero == "isaude":        # au galop, puis un allié en croupe
			for k in 40:
				f.net_pos += Vector3(0.11, 0, 0)
				f.net_yaw = -PI / 2
				cam.look_at_from_position(f.global_position + Vector3(1.2, 1.8, 5.6), f.global_position + Vector3(0.3, 1.5, 0))
				await get_tree().process_frame
				if k in [26, 30, 34, 38]:
					await photo("%s/galop%d.png" % [dir, (k - 26) / 4])
			f.net_yaw = -PI / 2
			var up: Node = m._add_fighter(9, 0, "orsane", "Passager")
			up.shown = true
			up.net_yaw = -PI / 2
			for k in 50:
				f.net_pos += Vector3(0.11, 0, 0)
				f.global_position = f.net_pos
				up.net_pos = f.global_position + Vector3(-0.35, 1.45, 0)
				up.global_position = up.net_pos
				cam.look_at_from_position(f.global_position + Vector3(1.2, 2.2, 5.6), f.global_position + Vector3(0.1, 1.9, 0))
				await get_tree().process_frame
			await photo(dir + "/croupe.png")
			up.visible = false
			m.fighters.erase(up)
			f.net_yaw = PI - 0.5
			await get_tree().create_timer(1.0).timeout
		if f.hero == "brannoc":
			var pets := []
			for k in 3:       # Souche des deux camps, au repos puis en course
				var c: Node = m._add_creep(1200 + k, k % 2, Vector3(-41.3 + k * 1.6, 0, 0.8 - k), 2)
				c.net_yaw = PI - 0.5
				pets.append(c)
			m.gesture(1)
			await get_tree().create_timer(0.45).timeout
			await photo(dir + "/siffle.png")
			await get_tree().create_timer(0.8).timeout
			for c in pets:
				c.swing = 1.0
		f.swing = 1.0
		if m.args.has("tirs"):        # chaque projectile figé en vol, les éclats, l'ombre de Vesk, un creep qui tombe
			f.visible = false
			for k in 6:
				var hero: String = ["vesk", "orsane", "rikka", "seve", "quill", "tobrec"][k]
				var n := Node3D.new()
				add_child(n)
				n.position = Vector3(-43.6 + (k % 3) * 1.6, 2.1 - int(k / 3.0) * 0.9, 1.2)
				n.rotation.y = -PI / 2 + 0.3
				if hero == "tobrec":
					m.Model.prop(n, "tobrec", "Bombe", 0.5)
				else:
					m._missile(n, hero)
			cam.look_at_from_position(Vector3(-42, 1.75, 4.6), Vector3(-42, 1.6, 0))
			await get_tree().create_timer(0.35).timeout
			await photo(dir + "/pres.png")
			cam.look_at_from_position(Vector3(-41.2, 1.9, 5.6), Vector3(-42.4, 1.0, 0))
			m.shadow(1, Vector3(-39.2, 0, 0), true)
			l[0].visible = true
			l[0].fall()
			await get_tree().create_timer(0.3).timeout
			m.burst(Vector3(-40.6, 0.8, 1.5), Color("ffe2a8"), 0.35)
			m.burst(Vector3(-39.4, 1.0, -3), m.BLAST, 2.4)
			await get_tree().create_timer(0.08).timeout
			await photo(dir + "/tirs.png")
			get_tree().quit()
			return
		if f.info.has("shot"):
			m.knife(1, f.global_position + Vector3(0.6, 1.4, 0.4), Vector3(0.8, 0, 0.1).normalized(), 0.0, 8.0)
		if f.hero == "tobrec":
			m.fx("bomb", 0, 1, Vector3(-41, 0.4, 2.4), Vector3.ZERO, 2.0, 0)
		for k in 3:
			await get_tree().create_timer([0.05, 0.14, 0.2][k]).timeout
			await photo("%s/h%d.png" % [dir, k + 1])
		get_tree().quit()
		return
	var shots := {"creeps": [Vector3(-35, 2.6, 8), Vector3(-35, 1.0, -1)], "dessus": [Vector3(0, 125, 70), Vector3(0, 0, 6)],
		"village": [Vector3(-20, 9, 3), Vector3(2, 1, 1)], "carriere": [Vector3(-2, 9, -20), Vector3(-17, 2, -40)],
		"vigie": [Vector3(0, 9, 22), Vector3(18, 2, 41)], "brume": [Vector3(-28, 5, -24), Vector3(10, 1, -20)], "depart": [Vector3(-78, 6, 3), Vector3(-50, 2, 0)]}
	if m.map.id == "fort":
		shots = {"creeps": [Vector3(-35, 2.6, 8), Vector3(-35, 1, -1)], "dessus": [Vector3(0, 105, 62), Vector3(0, 0, 5)], "forge": [Vector3(-40, 9, -28), Vector3(-19, 2, -41)],
			"fort": [Vector3(-42, 12, -2), Vector3(0, 1, 0)], "cour": [Vector3(-27, 8, -5), Vector3(-10, 1, 12)], "marche": [Vector3(-2, 9, -22), Vector3(16, 1, -8)],
			"chapelle": [Vector3(2, 9, 27), Vector3(21, 2, 41)], "lac": [Vector3(-44, 7, -26), Vector3(-62, 0, -46)]}
	if m.map.id == "cratere":
		shots = {"creeps": [Vector3(-35, 2.6, 8), Vector3(-35, 1, -1)], "dessus": [Vector3(0, 95, 56), Vector3(0, 0, 5)], "coeur": [Vector3(-19, 8, 4), Vector3(2, 2, 0)],
			"lave": [Vector3(-17, 5, -34), Vector3(-11, 0, -20)], "nord": [Vector3(0, 6, 14), Vector3(0, 8, -30)], "depart": [Vector3(-62, 6, 3), Vector3(-30, 2, 0)]}
	if m.map.id == "port":
		m.clock = float(m.args.get("heure", 0))
		shots = {"creeps": [Vector3(-35, 2.6, 8), Vector3(-35, 1, -1)], "dessus": [Vector3(0, 100, 58), Vector3(0, 0, 4)], "pont": [Vector3(-19, 6, -7), Vector3(4, 0.5, 4)],
			"quai": [Vector3(-47, 8, 13), Vector3(-31, 2, 28)], "phare": [Vector3(47, 8, -10), Vector3(31, 3, -28)], "canal": [Vector3(-3, 3.2, 7.5), Vector3(1, 1, 30)], "depart": [Vector3(-73, 7, -30), Vector3(-35, 1, -5)]}
	if not m.map.id in ["base", "fort", "cratere", "port", "arene"]:
		for c in l + [alone, m.find_fighter(1), m.find_fighter(2)]:
			c.visible = false
		var h: float = maxf(m.map.half.x, m.map.half.y)
		m.env.fog_enabled = m.args.has("heure")
		m.clock = float(m.args.get("heure", 0))
		shots = {"dessus": [Vector3(0, h * 1.35, h * 0.95), Vector3(0, 0, h * 0.06)]}
		var b: Vector3 = m.map.bases[0]
		shots.depart = [b - b.normalized() * -9.0 + Vector3.UP * 6.0, b - b.normalized() * 22.0 + Vector3.UP * 2.0]
		for i in m.map.points.size():
			var p: Vector3 = m.map.points[i].pos
			var from: Vector3 = (b - p).normalized().rotated(Vector3.UP, 0.45) * 24.0
			shots["point%d" % i] = [Vector3(p.x + from.x, p.y + 8.0, p.z + from.z), p + Vector3.UP * 1.5]
		for t in m.map.things:
			if t.type == "manoir" and not shots.has("chambre"):
				var r := Basis(Vector3.UP, deg_to_rad(t.get("angle", 0.0)))
				var o: Vector3 = m.at(t.pos)
				shots.chambre = [o + r * Vector3(5.6, 6.3, -3.6), o + r * Vector3(-4.0, 4.4, 3.0)]
				shots.manoir = [o + r * Vector3(11, 4.5, 15), o + r * Vector3(0, 3.6, 0)]
				shots.salle = [o + r * Vector3(5.6, 2.4, 3.6), o + r * Vector3(-5.0, 1.8, -2.0)]
	if m.args.has("faucon"):       # le faucon d'Orsane en vol, vu de côté puis de dessus
		var n := Node3D.new()
		n.position = Vector3(-30, 6, -6)
		m.add_child(n)
		preload("res://scripts/model.gd").falcon(n, {"src": null})
		for k in 4:
			var b: Vector3 = n.get_child(0).global_position
			cam.look_at_from_position(b + (Vector3(0, -0.9, 4.2) if k < 2 else Vector3(-3.2, 0.6, -2.4)), b)
			await get_tree().create_timer(0.31).timeout
			await photo("%s/faucon%d.png" % [dir, k])
		get_tree().quit()
		return
	if m.args.has("butin"):        # un composant et un objet au sol
		m.loot.shown(1, Vector3(-30, 0, -6), "C")
		m.loot.shown(2, Vector3(-26, 0, -9), "LE")
		cam.look_at_from_position(Vector3(-37, 2.4, -2), Vector3(-28, 1.0, -7))
		await get_tree().create_timer(1.2).timeout
		await photo(dir + "/butin.png")
		get_tree().quit()
		return
	if m.args.has("monstres"):     # la tanière : enterrés, puis sortis, puis en plein coup
		m.env.fog_enabled = true
		var den: Vector3 = m.map.lair[0]
		var pack := []
		for k in 3:
			pack.append(m._add_creep(1200 + k, 2, m.lair_spot(k), 7 + k))
			pack[k].hidden = true
		var to := Basis(Vector3.UP, m.map.lair[1] + 0.5) * Vector3(0, 0, -1)
		for c in pack:
			c.net_yaw = atan2(-to.x, -to.z)
		for step in 4:
			var close: float = [12.0, 8.5, 8.5, 8.5][step]
			cam.look_at_from_position(den + to * close + Vector3.UP * [5.0, 2.6, 2.6, 2.6][step], den + Vector3.UP * [0.4, 1.3, 1.3, 1.3][step])
			if step == 1:
				for c in pack:
					c.hidden = false
			if step == 3:
				for c in pack:
					c.swing = 1.0
			await get_tree().create_timer([1.5, 0.16, 1.2, 0.55][step]).timeout
			await photo("%s/monstres%d.png" % [dir, step])
		get_tree().quit()
		return
	if m.args.has("vue"):          # --vue=x,y,z,x,y,z;… : d'où, et vers où
		shots = {}
		for v in m.args.vue.split(";"):
			var k: Array = Array(v.split(",")).map(func(t): return float(t))
			shots["vue%d" % shots.size()] = [Vector3(k[0], k[1], k[2]), Vector3(k[3], k[4], k[5])]
	if m.args.has("dedans") and m.map.id in ["chateau", "citadelle"]:     # visite du donjon et des remparts
		shots = {"salle": [Vector3(-8.3, 2.7, 2.4), Vector3(4, 1.5, -2.2)], "salle2": [Vector3(6.8, 3.0, -2.2), Vector3(-2.5, 1.2, 7)],
			"escalier": [Vector3(-13, 3.2, 17), Vector3(1, 3.2, 10.5)], "terrasse": [Vector3(7.6, 7.6, 7.4), Vector3(-5, 4.8, -4)],
			"creneaux": [Vector3(-6.5, 6.6, 2), Vector3(-30, 2.5, -4)], "cour": [Vector3(-31, 5.5, 22), Vector3(-4, 3, 0)],
			"ronde": [Vector3(-37.4, 6.8, 24), Vector3(-37.6, 5.2, 0)] if m.map.id == "chateau" else [Vector3(-33.4, 6.8, 27), Vector3(-33.6, 5.2, 0)]}
		var spots := {"salle": [[2, 0, 1.5], [4.5, 0, -2]], "salle2": [[-1, 0, 1.5], [1.5, 0, -2.5]], "escalier": [[-1.2, 2.3, 11.4], [4.6, 4.5, 11.4]], "terrasse": [[1, 4.5, 2], [-3, 4.5, -2.5]],
			"creneaux": [[-12, 0, 0], [-17, 0, 2]], "cour": [[-20, 0, 12], [-17, 0, 8]], "ronde": [[-37.6 if m.map.id == "chateau" else -33.6, 4.5, 14], [-37.6 if m.map.id == "chateau" else -33.6, 4.5, 4]]}
		shots.abris = [Vector3(-8.5, 12.5, 9.5), Vector3(0.3, 4.5, 0)]
		spots.abris = [[-5.0, 4.5, 5.2], [5.4, 4.5, 7.2]]
		shots.abris_pied = [Vector3(5.6, 6.9, 10.6), Vector3(0.5, 5.4, 0)]
		spots.abris_pied = [[5.2, 4.5, 7.4], [-3.2, 4.5, -3.2]]
		if m.map.id == "chateau":
			shots.banquet = [Vector3(-2.6, 2.5, 0.8), Vector3(0.6, 1.5, 7)]
			spots.banquet = [[2.6, 0, 3.2], [-6.6, 0, 5.0]]
		if m.map.id == "citadelle":
			shots.trone = [Vector3(-1.8, 2.2, 1.2), Vector3(0.3, 1.8, 8)]
			spots.trone = [[2.6, 0, 4.6], [-4, 0, -2.5]]
			shots.forge = [Vector3(1.8, 2.2, -1.2), Vector3(-0.3, 1.8, -8)]
			spots.forge = [[-2.6, 0, -4.6], [4, 0, 2.5]]
		if m.map.id == "chateau":
			shots.maison_bas = [Vector3(-16.2, 2.9, -14.0), Vector3(-27, 1.2, -20)]
			spots.maison_bas = [[-22, 0, -18.5], [-24, 0, -16.5]]
			shots.maison_haut = [Vector3(-16.2, 6.8, -21.5), Vector3(-26, 4.6, -15)]
			spots.maison_haut = [[-20.5, 4, -17.5], [-23.5, 4, -16]]
		for k in shots:
			for i in 2:
				var f: Node = m.find_fighter(1 + i)
				var q: Array = spots[k][i]
				f.net_pos = Vector3(q[0], q[1] + 0.03, q[2])
				f.global_position = f.net_pos
				f.visible = true
				f.shown = true
				var to: Vector3 = shots[k][0] - f.net_pos
				f.net_yaw = atan2(-to.x, -to.z) + (0.5 if i == 0 else -0.6)
			cam.look_at_from_position(shots[k][0], shots[k][1])
			await get_tree().create_timer(1.2).timeout
			await photo("%s/dedans_%s.png" % [dir, k])
		get_tree().quit()
		return
	if m.args.has("interieurs"):     # --interieurs : un bâtiment de chaque sorte, vu de dedans ; caméra, cible et deux héros en repère local
		var views := {
			"manoir": {"bas": [Vector3(-2.8, 2.7, 3.9), Vector3(3.6, 0.9, -2.4), [1.2, 0, 0.6], [0.2, 0, -3.2]], "haut": [Vector3(-3.5, 6.9, -4.0), Vector3(4.2, 4.6, 1.2), [1.4, 4, 2.6], [0.0, 4, 3.0]],
				"escalier": [Vector3(2.6, 2.5, 1.6), Vector3(-5.4, 1.9, 0.6), [-5.4, 2.2, 0.2], [-2.6, 0, 2.0]]},
			"guet": {"haut": [Vector3(-4.2, 7.3, 4.2), Vector3(2.0, 5.0, -2.0), [1.0, 4.5, -1.0], [3.0, 4.5, 2.4]]},
			"cloitre": {"galerie": [Vector3(3.6, 2.6, 14.0), Vector3(12, 1.9, 13.2), [8.0, 0, 13.6], [11.0, 0, 13.3]], "jardin": [Vector3(-1.5, 6.5, 14.0), Vector3(0.5, 0.8, -1), [-3, 0, 4.0], [5.0, 0, 7.2]]},
			"terrasse": {"haut": [Vector3(-9.5, 7.2, 5.6), Vector3(1, 2.4, -1), [-1.5, 2.2, 1.6], [4.9, 2.2, 4.9]], "tombeau": [Vector3(0.5, 4.3, 2.6), Vector3(-4, 3.0, -4), [-1.2, 2.2, -2.4], [-5.2, 2.2, -1.6]]},
			"porterie": {"passage": [Vector3(0.6, 2.2, 6.6), Vector3(0, 2.3, -2), [-1.4, 0, 1.0], [1.5, 0, -1.6]]}}
		var seen := []
		for t in m.map.things:
			var kind: String = t.get("interieur", "")
			if not views.has(t.type) or seen.has(t.type + kind):
				continue
			seen.append(t.type + kind)
			var b := Transform3D(Basis(Vector3.UP, deg_to_rad(t.get("angle", 0.0))), m.at(t.pos))
			for k in views[t.type]:
				var v: Array = views[t.type][k]
				for i in 2:
					var f: Node = m.find_fighter(1 + i)
					f.net_pos = b * (Vector3(v[2 + i][0], v[2 + i][1] + 0.03, v[2 + i][2]))
					f.global_position = f.net_pos
					f.visible = true
					f.shown = true
					var to: Vector3 = b * v[0] - f.net_pos
					f.net_yaw = atan2(-to.x, -to.z) + (0.5 if i == 0 else -0.6)
				cam.look_at_from_position(b * v[0], b * v[1])
				await get_tree().create_timer(1.2).timeout
				await photo("%s/%s_%s_%s.png" % [dir, m.map.id, kind if kind else t.type, k])
		get_tree().quit()
		return
	for k in shots:
		cam.look_at_from_position(shots[k][0], shots[k][1])
		await get_tree().create_timer(1.2).timeout
		if k == "creeps":
			for c in l: c.swing = 1.0
			await get_tree().create_timer(0.3).timeout
			await photo(dir + "/coup.png")
			await get_tree().create_timer(1.5).timeout
			for c in l: c.net_pos.z += 3.0
			await get_tree().create_timer(0.12).timeout
		await photo("%s/%s.png" % [dir, k])
	get_tree().quit()
func photo(p: String) -> void:
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(p)
