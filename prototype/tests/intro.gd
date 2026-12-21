extends Node
## Photos de chaque tableau de l'introduction : godot --path . res://tests/intro.tscn -- dossier
func _ready() -> void:
	get_window().unfocusable = true
	var dir: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	var i: Control = preload("res://scripts/intro.gd").new()
	i.theme = preload("res://scripts/ui.gd").theme()
	add_child(i)
	for k in i.PAGES.size():
		await get_tree().create_timer(1.6).timeout
		i.busy = 0.0
		i._next()
		await get_tree().process_frame
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_png("%s/page%02d.png" % [dir, k])
		i.busy = 0.0
		i._next()
	get_tree().quit()
