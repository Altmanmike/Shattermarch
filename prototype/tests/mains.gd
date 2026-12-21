extends Node
## Gros plans des mains et des armes d'un héros, dans sa pose d'attente : godot --path . res://tests/mains.tscn -- dossier heros [heros…]
const Bodies := preload("res://scripts/bodies.gd")
class Porteur extends Node3D:
	var swing := 0.0
	var body := Node3D.new()
	var weapon := Node3D.new()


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
	sun.rotation = Vector3(-0.8, 2.6, 0)
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 30
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0]
	DirAccess.make_dir_recursive_absolute(dir)
	for hero in args.slice(1):
		var p := Porteur.new()
		add_child(p)
		p.add_child(p.body)
		p.body.add_child(p.weapon)
		Bodies.build(null, p.body, p.weapon, hero, 0)
		for k in 20:
			await get_tree().process_frame
		var sk: Skeleton3D = p.find_children("*", "Skeleton3D", true, false)[0]
		# le héros regarde vers -Z
		for shot in [["corps", Vector3(0, 1.1, 0), Vector3(0.4, 1.4, -3.6)], ["corps_g", Vector3(0, 1.1, 0), Vector3(3.4, 1.4, -1.0)], ["corps_d", Vector3(0, 1.1, 0), Vector3(-3.4, 1.4, -1.0)]]:
			cam.look_at_from_position(shot[2], shot[1])
			await _snap("%s/%s_%s.png" % [dir, hero, shot[0]])
		for shot in [["dos", Vector3(0, 1.3, 0), Vector3(0.3, 1.7, 3.2)], ["dos_g", Vector3(0, 1.3, 0), Vector3(-2.6, 1.9, 2.0)], ["dos_d", Vector3(0, 1.3, 0), Vector3(2.6, 1.9, 2.0)], ["haut", Vector3(0, 1.3, 0), Vector3(0, 4.4, 0.3)]]:
			cam.look_at_from_position(shot[2], shot[1])
			await _snap("%s/%s_%s.png" % [dir, hero, shot[0]])
		for side in ["RightHand", "LeftHand"]:
			var i := sk.find_bone(side)
			var c: Vector3 = (sk.global_transform * sk.get_bone_global_pose(i)).origin
			var out := -1.0 if side == "RightHand" else 1.0      # la droite du héros est vers +X quand il regarde vers -Z ? on prend les deux côtés
			for j in 4:
				var d: Vector3 = [Vector3(0, 0.2, -1), Vector3(1, 0.2, 0), Vector3(-1, 0.2, 0), Vector3(0, 1, 0.1)][j].normalized()
				cam.look_at_from_position(c + d * 1.3, c)
				await _snap("%s/%s_%s_%d.png" % [dir, hero, side, j])
		p.queue_free()
	get_tree().quit()


func _snap(f: String) -> void:
	await get_tree().process_frame
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(f)
