extends Node
## Photos des maisons, de la grue et du socle : godot --path . res://tests/maisons.tscn -- --carte=base --dossier=shots/maisons
var m: Node
var cam := Camera3D.new()


func _ready() -> void:
	get_window().unfocusable = true
	m = load("res://main.tscn").instantiate()
	add_child(m)
	var dir: String = m.args.get("dossier", "shots/maisons")
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(1.0).timeout
	await _snap(dir + "/socle.png")
	m.hud.visible = false
	m.hud.menu._backdrop(false)
	add_child(cam)
	cam.make_current()
	cam.fov = 55
	var k := 0
	for o in m.map.things:
		if o.type == "maison" and k < 3:
			var p := Vector3(o.pos[0], 0, o.pos[1])
			var a := deg_to_rad(o.get("angle", 0.0))
			var f := Vector3(sin(-a + PI), 0, cos(-a + PI)) if false else Vector3(-sin(a), 0, -cos(a))
			cam.look_at_from_position(p + f.rotated(Vector3.UP, 0.6) * 11.0 + Vector3.UP * 3.5, p + Vector3.UP * 2.0)
			await _snap("%s/maison%d.png" % [dir, k])
			cam.look_at_from_position(p - f.rotated(Vector3.UP, 0.5) * 11.0 + Vector3.UP * 3.5, p + Vector3.UP * 2.0)
			await _snap("%s/maison%db.png" % [dir, k])
			k += 1
	for b in m.map.points:
		if b.style == "carriere":
			cam.look_at_from_position(b.pos + Vector3(13, 6, 12), b.pos + Vector3(0, 4.0, 2))
			await _snap(dir + "/grue.png")
			cam.look_at_from_position(b.pos + Vector3(-9, 2, -11), b.pos + Vector3(0, 4.5, 3))
			await _snap(dir + "/grue2.png")
	get_tree().quit()


func _snap(f: String) -> void:
	await get_tree().create_timer(0.4).timeout
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(f)
