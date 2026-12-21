extends Node
## Photos des gestes et des allures : godot --fixed-fps 30 --path . res://tests/gestes.tscn -- dossier heros [heros…]
## Pour chaque héros : quatre compétences à deux instants, puis course, côté, recul, marche, saut, chute, choc et mort.
const Bodies := preload("res://scripts/bodies.gd")
const Model := preload("res://scripts/model.gd")
class Porteur extends Node3D:
	var swing := 0.0
	var hero := ""
	var hp := 100.0
	var flying := false
	var body := Node3D.new()
	var weapon := Node3D.new()
var cam := Camera3D.new()
var dir := ""


func _ready() -> void:
	get_window().unfocusable = true
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color("9fb0b5")
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color.WHITE
	w.environment.ambient_light_energy = 0.7
	add_child(w)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 2.5, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	floor_.mesh.size = Vector2(200, 200)
	add_child(floor_)
	add_child(cam)
	cam.fov = 32
	var args := OS.get_cmdline_user_args()
	dir = args[0]
	DirAccess.make_dir_recursive_absolute(dir)
	for hero in args.slice(1):
		var p := Porteur.new()
		p.hero = hero
		add_child(p)
		p.add_child(p.body)
		p.body.add_child(p.weapon)
		Bodies.build(null, p.body, p.weapon, hero, 0)
		var mo: Node
		for n in p.body.get_children():
			if n is Model:
				mo = n
		await _go(p, Vector3.ZERO, 0.4)
		print("%s : marche %.1f m/s, course %.1f m/s" % [hero, mo.pace[0], mo.pace[1]])
		var tall := 1.4 if hero == "isaude" else 1.0
		for k in 4:
			var steps: Array = Model.Gestes.G[hero][k]
			mo.gesture(k)
			var a := 0.28 if steps.is_empty() else float(steps[2][0])
			var b := 0.6 if steps.is_empty() else float(steps[mini(3, steps.size() - 2)][0])
			await _go(p, Vector3.ZERO, a)
			await _snap(p, "%s_%d0" % [hero, k], Vector3(-2.6, 1.0, -4.6) * tall)
			await _go(p, Vector3.ZERO, maxf(0.05, b - a))
			await _snap(p, "%s_%d1" % [hero, k], Vector3(-2.6, 1.0, -4.6) * tall)
			await _go(p, Vector3.ZERO, 1.6)
		for m in [["course", Vector3(0, 0, -6.2)], ["cote", Vector3(6.2, 0, 0)], ["recul", Vector3(0, 0, 6.2)], ["marche", Vector3(0, 0, -1.8)]]:
			await _go(p, m[1], 0.9)
			for k in 2:
				await _go(p, m[1], 0.17)
				await _snap(p, "%s_%s%d" % [hero, m[0], k], Vector3(-4.6, 0.8, -2.4) * tall if m[0] != "cote" else Vector3(-1.4, 0.9, -5.2) * tall)
		p.flying = true
		await _go(p, Vector3(0, 5, -5), 0.3)
		await _snap(p, hero + "_saut0", Vector3(-4.6, 0.4, -2.4) * tall)
		await _go(p, Vector3(0, -5, -5), 0.28)
		await _snap(p, hero + "_saut1", Vector3(-4.6, 0.4, -2.4) * tall)
		p.flying = false
		p.position.y = 0.0
		await _go(p, Vector3(0, 0, -1), 0.07)
		await _snap(p, hero + "_saut2", Vector3(-4.6, 0.8, -2.4) * tall)
		await _go(p, Vector3.ZERO, 1.0)
		p.hp -= 60.0
		await _go(p, Vector3.ZERO, 0.07)
		await _snap(p, hero + "_choc", Vector3(-4.6, 0.8, -2.4) * tall)
		await _go(p, Vector3.ZERO, 0.8)
		mo.die()
		await _go(p, Vector3.ZERO, 0.16)
		var tw := p.create_tween()
		tw.tween_property(p.body, "rotation:x", PI * 0.47, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(p.body, "position:y", 0.16, 0.42)
		await _go(p, Vector3.ZERO, 0.24)
		await _snap(p, hero + "_mort0", Vector3(-5, 1.0, -2) * tall)
		await _go(p, Vector3.ZERO, 0.6)
		await _snap(p, hero + "_mort1", Vector3(-5, 2.4, -2) * tall)
		for load_ in ["course", "geste"]:      # coût pour le processeur, par héros et par image
			mo.post.move = 1.0
			mo.post.twist = 0.8
			var t0 := Time.get_ticks_usec()
			for k in 400:
				if load_ == "geste" and mo.post.keys.is_empty():
					mo.post.play(Model.Gestes.MORT)
				mo.post._process_modification_with_delta(0.0)
			print("COUT %s : %d microsecondes" % [load_, (Time.get_ticks_usec() - t0) / 400])
		p.queue_free()
	get_tree().quit()


func _go(p: Node3D, v: Vector3, time: float) -> void:
	for k in maxi(1, roundi(time * 30.0)):
		p.position += v / 30.0
		await get_tree().process_frame


func _snap(p: Node3D, n: String, from: Vector3) -> void:
	var c := p.global_position + Vector3.UP * (1.5 if from.length() > 6.5 else 1.0)
	cam.look_at_from_position(c + from, c)
	cam.force_update_transform()
	RenderingServer.camera_set_transform(cam.get_camera_rid(), cam.global_transform)
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])
