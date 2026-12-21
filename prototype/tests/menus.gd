extends Node
## Photos des menus : godot --path . --position 2080,90 res://tests/menus.tscn -- --dossier=shots/menus
## Portraits des héros (images/portraits) : ajouter --portraits

var m
var dir := ""


func _ready() -> void:
	get_window().unfocusable = true
	m = load("res://main.tscn").instantiate()
	add_child(m)
	await get_tree().process_frame
	dir = m.args.dossier
	DirAccess.make_dir_recursive_absolute(dir)
	if m.args.has("portraits"):
		await portraits()
		get_tree().quit()
		return
	var u = m.hud.menu
	if m.args.has("style"):       # --style=braise : les pages dans un style donné
		u.S.opt.menus = m.args.style
		u.UI.restyle()
		u.theme = u.UI.theme()
		m.hud.theme = u.UI.theme()
	if m.args.has("nu"):          # le décor du menu seul, sans ses panneaux (maquettes)
		u.open("accueil")
		await get_tree().create_timer(0.3).timeout
		for c in u.get_children():
			if c is CanvasItem:
				c.visible = false
		await shot("nu")
		get_tree().quit()
		return
	# une touche changée échange sa place avec celle qui l'avait
	u.open("reglages")
	u.waiting = "sauter"
	press(KEY_E)
	print("touche changée : ", u.S.keys.sauter == KEY_E and u.S.keys.c1 == KEY_SPACE, "  ", u.S.label("sauter"), " / ", u.S.label("c1"))
	u.waiting = "c1"
	press(KEY_E)
	print("remise : ", u.S.keys.sauter == KEY_SPACE and u.S.keys.c1 == KEY_E)
	press(KEY_ESCAPE)
	print("Échap revient à l'accueil : ", u.page == "accueil")
	if m.args.has("heros"):
		u.S.opt.heros = m.args.heros.split(",")[0]
		u.stage.present(u.S.opt.heros)
	for p in ["accueil", "jouer", "heros", "reglages", "aide"]:
		u.open(p)
		await shot(p)
	for h in (m.args.heros.split(",") if m.args.has("heros") else ["tobrec", "quill", "isaude"]):
		u.S.opt.heros = h
		u.stage.present(h)
		u.open("heros")
		await shot("heros_" + h)
		if h == "quill":
			u.holder.get_child(1).find_children("*", "Button", true, false)[2].pressed.emit()
			await shot("heros_clic")
	u.S.opt.carte = m.args.get("decor", "fort")
	u.open("jouer")
	await shot("jouer_" + u.S.opt.carte)
	u.open("accueil")
	await shot("accueil_" + u.S.opt.carte)
	get_tree().quit()


func press(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	m.hud.menu._input(e)


func shot(n: String) -> void:
	await get_tree().create_timer(0.8).timeout
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])


## Un portrait en buste par héros, pris dans un petit studio.
func portraits() -> void:
	m.hud.visible = false
	DirAccess.make_dir_recursive_absolute("res://images/portraits")
	var v := SubViewport.new()
	v.size = Vector2i(320, 276)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color("5c2438")
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color("f3d9d0")
	w.environment.ambient_light_energy = 0.5
	v.add_child(w)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 150, 0)
	sun.light_color = Color("ffe6c4")
	sun.light_energy = 1.5
	v.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 24
	v.add_child(cam)
	# hauteur des yeux et recul
	var frame := {"rugmar": [1.75, 3.6], "seve": [1.65, 3.2], "orsane": [1.5, 2.7], "vesk": [1.5, 2.6], "tobrec": [1.25, 2.9],
		"brannoc": [1.65, 3.0], "isaude": [2.12, 3.3], "quill": [1.55, 3.3], "hjarn": [1.95, 2.9], "rikka": [1.4, 2.5]}
	for h in m.D.HEROES:
		var who := Who.new()
		v.add_child(who)
		who.add_child(who.body)
		who.body.add_child(who.weapon)
		who.weapon.position = Vector3(0.72, 1.0, -0.25)
		preload("res://scripts/bodies.gd").build(m, who.body, who.weapon, h, 0)
		who.body.rotation.y = 0.8 if h == "isaude" else 0.35
		cam.look_at_from_position(Vector3(0, frame[h][0] + 0.05, -frame[h][1]), Vector3(0, frame[h][0] - 0.1, 0))
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png("res://images/portraits/%s.png" % h)
		who.queue_free()


class Who extends Node3D:
	var swing := 0.0
	var body := Node3D.new()
	var weapon := Node3D.new()
