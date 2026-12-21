extends Node
## Aperçu des modèles 3D : godot --path . res://tests/modeles.tscn -- dossier
const Bodies := preload("res://scripts/bodies.gd")
class Porteur extends Node3D:
	var swing := 0.0
	var body := Node3D.new()
	var weapon := Node3D.new()
func _ready() -> void:
	var w := WorldEnvironment.new(); w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR; w.environment.background_color = Color("9fb0b5")
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; w.environment.ambient_light_color = Color.WHITE; w.environment.ambient_light_energy = 0.6
	add_child(w)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-0.8, 2.6, 0); sun.shadow_enabled = true; add_child(sun)
	var cam := Camera3D.new(); add_child(cam); cam.fov = 40
	var l := []
	for i in 8:
		var p := Porteur.new(); add_child(p); p.add_child(p.body); p.body.add_child(p.weapon)
		p.position = Vector3((i % 4) * 2.6 - 3.9, 0, 0 if i < 4 else 4)
		p.body.rotation.y = 0.0 if i % 4 < 2 else PI
		Bodies.build(null, p.body, p.weapon, ["rugmar", "orsane"][i % 2], 0 if i < 4 else 1)
		l.append(p)
	cam.look_at_from_position(Vector3(0, 4.2, -10), Vector3(0, 0.9, 1.5))
	var t := 0.0
	for k in 90:
		await get_tree().process_frame
		var d := get_process_delta_time(); t += d
		for i in range(4, 8): l[i].position.z += (-5.5 if i < 6 else 5.5) * d * (1 if t < 0.5 else 0)
		if k == 60:
			for i in 4: l[i].swing = 1.0
		if k == 10:
			var n := Node3D.new(); add_child(n); n.position = Vector3(0, -2.5, 6)
			preload("res://scripts/model.gd").falcon(n, {"src": l[1]})
		if k in [58, 72, 80]:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/g%d.png" % k)
	get_tree().quit()
