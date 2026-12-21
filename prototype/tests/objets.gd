extends Node
## Photos des objets de compétences et des chemins : godot --path . res://tests/objets.tscn -- --carte=chateau --dossier=shots/objets
var m: Node
var cam := Camera3D.new()
var dir := ""


func _ready() -> void:
	get_window().unfocusable = true
	m = load("res://main.tscn").instantiate()
	add_child(m)
	m.hud.visible = false
	m.hud.menu._backdrop(false)
	dir = m.args.get("dossier", "shots/objets")
	DirAccess.make_dir_recursive_absolute(dir)
	add_child(cam)
	cam.make_current()
	cam.fov = 50
	var b: Vector3 = m.map.bases[0]
	var o := b + Vector3(3, 0.06, 0)
	var l: Array = m.map.lanes[0].path
	var a: Vector3 = l[0].lerp(l[1], 0.2)
	var d: Vector3 = (l[1] - l[0]).normalized()
	cam.look_at_from_position(a - d * 9.0 + Vector3.UP * 3.4, a + d * 8.0 + Vector3.UP * 0.8)
	await _snap("chemin", 1.2)
	var r: Array = m.map.roads[mini(1, m.map.roads.size() - 1)]
	var e: Vector3 = (r[1] - r[0]).normalized()
	cam.look_at_from_position(r[0] - e * 1.0 + Vector3.UP * 3.2, r[0] + e * 15.0 + Vector3.UP * 0.8)
	await _snap("chemin2", 0.3)
	cam.look_at_from_position(b + Vector3(15, 7, 11), b + Vector3(-1, 1.6, 0))
	await _snap("base", 0.3)
	var p: Vector3 = m.map.points[0].pos
	cam.look_at_from_position(p + Vector3(16, 9, 19), p + Vector3(0, 3.5, 0))
	await _snap("point", 0.3)
	if m.args.has("chemins"):
		get_tree().quit()
		return
	m._add_fighter(1, 0, "tobrec", "T")
	m.find_fighter(1).net_pos = Vector3(0, -30, 0)
	var fx: Node = m.effects
	var f := Vector3(0, 0, -1)
	for k in [["mortar", Vector3(-4.5, 0, 0)], ["purse", Vector3(-1.8, 0, 1)], ["snare", Vector3(0.6, 0, 1)], ["tunnel", Vector3(4.3, 0, 0)], ["drill", Vector3(0, 0, -5)]]:
		fx.add(k[0], 0, 1, o + k[1], Vector3(0.4, 0, 1).normalized() if k[0] != "tunnel" else Vector3(0, 0, -30), 0.0 if k[0] == "drill" else 30.0, 0)
	for x in fx.list:
		x.t = 30.0
		if x.kind == "drill":
			x.dir = Vector3.ZERO
	cam.look_at_from_position(o + Vector3(0, 4.2, 9.5), o + Vector3(0, 0.6, 0))
	await _snap("objets", 0.7)
	_wipe()
	fx.add("roots", 0, 1, o + Vector3(-5.5, 0, 0), f, 30.0, 0)
	fx.add("freeze", 0, 1, o + Vector3(8, 0, -3), f, 30.0, 0)
	m.wall(900, 1, o + Vector3(0, 0, -6), f, Vector3(8, 3, 0.8), 300.0, 20.0, false)
	m.shield(0, o + Vector3(0.5, 0, 3), Vector3(0, 0, 1), 20.0)
	cam.look_at_from_position(o + Vector3(0, 6, 13), o + Vector3(0, 0.8, 0))
	await _snap("pouvoirs", 1.0)
	_wipe()
	for n in m.get_children():
		if n is StaticBody3D and n.collision_layer == 4:
			n.visible = false
	for x in m.shields:
		x.node.visible = false
	for k in 5:
		var n := Node3D.new()
		m.add_child(n)
		n.position = o + Vector3(-2.4 + k * 1.2, 1.4, 0)
		n.rotation.y = -PI / 2 + 0.5
		m._missile(n, ["seve", "orsane", "rikka", "quill", "vesk"][k])
	cam.look_at_from_position(o + Vector3(0, 1.9, 4.6), o + Vector3(0, 1.4, 0))
	await _snap("tirs", 0.3)
	for n in m.get_children():
		if n is Node3D and n.position.distance_to(o) < 4.0 and n.position.y > 1.3:
			n.visible = false
	m.wall(901, 0, o + Vector3(0, 0, 0), Vector3(1, 0, 0.3), Vector3(3, 3.4, 14), 300.0, 20.0, true)
	cam.look_at_from_position(o + Vector3(4, 5, 13), o + Vector3(0, 1.4, 0))
	await _snap("pont", 0.8)
	get_tree().quit()


func _wipe() -> void:
	for x in m.effects.list:
		x.node.queue_free()
	m.effects.list.clear()


func _snap(n: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])
