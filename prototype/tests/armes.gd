extends Node
## Photos des tirs, des impacts, des coups et de l'explosion : godot --path . res://tests/armes.tscn -- --carte=chateau --dossier=shots/armes
var m: Node
var cam := Camera3D.new()
var dir := ""


func _ready() -> void:
	get_window().unfocusable = true
	m = load("res://main.tscn").instantiate()
	add_child(m)
	m.hud.visible = false
	m.hud.menu._backdrop(false)
	dir = m.args.get("dossier", "shots/armes")
	DirAccess.make_dir_recursive_absolute(dir)
	add_child(cam)
	cam.fov = 45
	cam.make_current()
	var o: Vector3 = m.map.bases[0] + Vector3(3, 0, 0)
	var l := ["seve", "orsane", "vesk", "quill", "rikka", "tobrec", "rugmar", "brannoc", "isaude", "hjarn"]
	for k in l.size():
		var f: Node = m._add_fighter(1 + k, k % 2, l[k], "Test")
		f.net_pos = o + (Vector3(-7, 0, -5 + k * 2.2) if k < 6 else Vector3(-6 + (k - 6) * 4.2, 0, -14))
		f.global_position = f.net_pos
		f.net_yaw = -PI / 2 if k < 6 else PI
		f.shown = true
	cam.look_at_from_position(o + Vector3(1, 5.5, 13), o + Vector3(-1, 1.0, 0))
	await wait(1.5)
	for k in 6:
		var p: Vector3 = o + Vector3(-6, 1.4, -5 + k * 2.2)
		m.knife(1 + k, p, Vector3.RIGHT, 0.0, 60.0)
	await wait(0.14)
	await photo("tirs1")
	await wait(0.08)
	await photo("tirs2")
	cam.look_at_from_position(o + Vector3(0, 1.9, 5.5), o + Vector3(0, 1.2, 0))
	for k in 6:                      # impacts, à la couleur de chacun
		for n in m.get_children():
			if n.get("splash") != null:
				n.queue_free()
		m.knife(1 + k, o + Vector3(-3.6, 1.4, 0), Vector3.RIGHT, 0.0, 60.0)
		await wait(0.09)
		await photo("vol_" + l[k])
	for k in 5:
		m.burst(o + Vector3(-3 + k * 1.5, 1.4, 0), [Color("a8e07a"), Color("fff0cf"), Color("7fe6f2"), Color("e6c8f2"), Color("ff9a62")][k], 0.35)
	await wait(0.05)
	await photo("impacts")
	await wait(0.5)
	cam.look_at_from_position(o + Vector3(0, 3.6, 11), o + Vector3(0, 1.6, 0))
	m.burst(o + Vector3(0, 0.6, 0), m.BLAST, 3.2)
	var last := 0.0
	for t in [0.05, 0.15, 0.35, 0.7, 1.2, 2.0]:
		await wait(t - last)
		last = t
		await photo("boum%d" % int(t * 100))
	m.sparks(o + Vector3(-2, 0.4, 0), Color("6a5040"), 1.6, true)
	m.slam(o + Vector3(3, 0, 0), 2.8)
	await wait(0.3)
	await photo("fumee")
	for k in 4:
		var f: Node = m.find_fighter(7 + k)
		f.net_pos = o + Vector3(-5 + k * 3.6, 0, 1)
		f.global_position = f.net_pos
		f.net_yaw = 0.3
	cam.look_at_from_position(o + Vector3(1.5, 4.2, 10), o + Vector3(0.3, 1.1, 0))
	await wait(0.8)
	for k in 4:
		m.find_fighter(7 + k).swing = 1.0
	last = 0.0
	for t in [0.12, 0.2, 0.28, 0.36]:
		await wait(t - last)
		last = t
		await photo("coup%d" % int(t * 100))
	# coût : le temps de la carte graphique, au calme puis avec six explosions à la fois
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	cam.look_at_from_position(o + Vector3(0, 3.6, 11), o + Vector3(0, 1.6, 0))
	for heavy in [false, true]:
		await wait(0.6)
		if heavy:
			for k in 6:
				m.burst(o + Vector3(-5 + k * 2, 0.6, 0), m.BLAST, 2.4)
		var top := 0.0
		var sum := 0.0
		for k in 24:
			await get_tree().process_frame
			var g := RenderingServer.viewport_get_measured_render_time_gpu(vp)
			top = maxf(top, g)
			sum += g / 24.0
		print("COUT %s : moyenne %.1f ms, pire %.1f ms" % ["six explosions" if heavy else "au calme", sum, top])
	get_tree().quit()


func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func photo(n: String) -> void:
	await get_tree().process_frame
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])
