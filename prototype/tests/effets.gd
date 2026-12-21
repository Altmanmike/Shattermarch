extends Node
## Photos des effets de combat : godot --path . --position 2080,90 res://tests/effets.tscn -- --carte=chateau --dossier=shots/effets
func _ready() -> void:
	get_window().unfocusable = true
	var m: Node = load("res://main.tscn").instantiate()
	add_child(m)
	m.hud.visible = false
	var dir: String = m.args.get("dossier", "shots/effets")
	DirAccess.make_dir_recursive_absolute(dir)
	var o: Vector3 = m.map.bases[0] * 0.55 if not m.args.has("pos") else Vector3(float(m.args.pos.split(",")[0]), 0, float(m.args.pos.split(",")[1]))
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	cam.look_at_from_position(o + Vector3(0, 5, 13), o + Vector3(0, 1.0, 0))
	for t in 2:
		var f: Node = m._add_fighter(1 + t, t, ["rugmar", "rikka"][t], "Test")
		f.net_pos = o + Vector3(-6 + t * 12, 0, 2)
		f.global_position = f.net_pos
		f.net_yaw = PI
		f.shown = true
	await get_tree().create_timer(1.2).timeout
	var fx: Node = m.effects
	for s in [["roots", -7, -3], ["ice", 4, -3], ["shell", 7, 3]]:
		fx.add(s[0], 0, 1, o + Vector3(s[1], 0, s[2]), Vector3.FORWARD, 9.0, 0)
	m.shield(0, o + Vector3(-5, 0, 5), Vector3(0, 0, 1), 9.0)
	m.wall(900, 1, o + Vector3(9, 0, -4), Vector3(0.4, 0, 1), Vector3(8, 3, 0.8), 300.0, 20.0, false)
	await get_tree().create_timer(0.8).timeout
	if not OS.has_feature("movie"):
		await photo(dir + "/zones.png")
	m.burst(o + Vector3(-1, 0.8, 1), m.BLAST, 3.0)
	m.gesture(1, 3)
	m.gesture(2, 0)
	m.knife(2, o + Vector3(5, 1.6, 4), Vector3(-1, 0, 0.1).normalized(), 0.0, 20.0)
	if OS.has_feature("movie"):   # avec --write-movie, Godot garde lui-même chaque image
		await get_tree().create_timer(2.0).timeout
		get_tree().quit()
		return
	var shots := []           # on garde les images en mémoire : les écrire tout de suite ralentirait la scène
	for k in 4:
		await get_tree().create_timer([0.06, 0.1, 0.15, 0.4][k]).timeout
		await RenderingServer.frame_post_draw
		shots.append(get_viewport().get_texture().get_image())
	for k in 4:
		shots[k].save_png("%s/blast%d.png" % [dir, k])
	get_tree().quit()
func photo(p: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(p)
