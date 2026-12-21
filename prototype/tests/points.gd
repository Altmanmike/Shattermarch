extends Node
## Photos du décor de chaque point d'une carte : godot --path . res://tests/points.tscn -- --carte=port --dossier=shots/points
func _ready() -> void:
	get_window().unfocusable = true
	var m: Node = load("res://main.tscn").instantiate()
	add_child(m)
	m.hud.visible = false
	m.hud.menu._backdrop(false)
	var dir: String = m.args.get("dossier", "shots/points")
	DirAccess.make_dir_recursive_absolute(dir)
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	cam.fov = 58
	await get_tree().create_timer(0.8).timeout
	var k := 0
	for b in m.map.points:
		var o: Vector3 = b.pos
		var out: Vector3 = Vector3(o.x, 0, o.z).normalized() if Vector2(o.x, o.z).length() > 1.0 else Vector3(0.6, 0, 0.8)
		cam.look_at_from_position(o + out.rotated(Vector3.UP, 0.5) * float(m.args.get("loin", "17")) + Vector3.UP * float(m.args.get("haut", "8")), o + Vector3.UP * 2.0)
		await get_tree().create_timer(0.5).timeout
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [dir, b.style, k])
		k += 1
	if m.args.has("lien"):
		m._add_fighter(1, 0, "seve", "A")
		m._add_fighter(2, 0, "rugmar", "B")
		for f in m.fighters:
			f.shown = true
			f.visible = true
		for j in 2:
			var f: Node = m.find_fighter(1 + j)
			f.net_pos = m.map.bases[0] + Vector3(6, 0, -2 + j * 6)
			f.global_position = f.net_pos
		await get_tree().create_timer(0.3).timeout
		print("LIEN ", m.links.size(), " ", m.links[0].node.visible if m.links.size() else "")
		m.linked(1, 2, 20.0)
		m.effects.add("aim", 1, 2, m.map.bases[0] + Vector3(4, 1.4, 6), Vector3(0.3, 0, -1).normalized(), 20.0, 0)
		cam.look_at_from_position(m.map.bases[0] + Vector3(14, 3.5, 4), m.map.bases[0] + Vector3(5, 1.3, 1))
		await get_tree().create_timer(0.5).timeout
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png(dir + "/lien.png")
	get_tree().quit()
