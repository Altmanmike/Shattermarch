extends Node3D
## Le héros présenté dans le menu, debout devant la carte choisie. Se fait tourner à la souris.

const Bodies := preload("res://scripts/bodies.gd")

var m
var swing := 0.0              # lu par model.gd, comme chez un vrai héros
var body: Node3D
var weapon: Node3D
var cam: Camera3D
var turn := 0.0
var front := 0.0
var shift := -0.85            # décalage du héros vers la droite de l'écran
var tall := 1.0
var fill: DirectionalLight3D  # lumière d'appoint quand la carte, et son soleil, sont cachés


func setup(match_node) -> void:
	m = match_node
	cam = Camera3D.new()
	cam.fov = 38
	add_child(cam)
	var key := SpotLight3D.new()
	key.light_color = Color("ffe9cf")
	key.light_energy = 5.0
	key.spot_range = 12
	key.spot_angle = 35
	add_child(key)
	key.position = Vector3(-4.5, 4.5, 3.5)
	key.basis = Basis.looking_at(Vector3(0, 1.1, 0) - key.position)
	var rim := OmniLight3D.new()
	rim.light_color = Color("8fd8e2")
	rim.light_energy = 1.6
	rim.omni_range = 5
	rim.position = Vector3(1.8, 2.6, -1.4)
	add_child(rim)
	fill = DirectionalLight3D.new()
	fill.light_color = Color("ffdcb0")
	fill.light_energy = 0.9
	fill.rotation_degrees = Vector3(-28, -125, 0)
	fill.visible = false
	add_child(fill)
	m.cone(self, 1.15, 1.3, 0.22, Vector3(0, 0.11, 0), Color("4a3338"))
	m.cone(self, 1.18, 1.18, 0.03, Vector3(0, 0.225, 0), Color("f6b73c")).material_override = m.mat(Color("f6b73c"), true)
	m.cone(self, 1.06, 1.06, 0.03, Vector3(0, 0.232, 0), Color("5c4047"))
	for n in find_children("*", "MeshInstance3D", false, false):
		n.mesh.radial_segments = 56
	place()


func place() -> void:
	var ahead: Vector3 = -m.map.bases[0].normalized()
	position = m.map.bases[0] + ahead * 13.5
	rotation.y = atan2(-ahead.z, ahead.x)
	front = atan2(1.0, -0.12)
	cam.make_current()
	_aim()


func _aim() -> void:
	var far := 5.6 * tall
	cam.look_at_from_position(global_position + basis * Vector3(-far, 1.75, 0.5), global_position + Vector3(0, 1.1 * tall, 0))
	cam.h_offset = shift * tall + (-0.35 if tall == 1.35 and shift > 0.0 else 0.0)     # place pour Souche


func present(hero: String) -> void:
	if body:
		body.queue_free()
	body = Node3D.new()
	body.position.y = 0.24
	add_child(body)
	weapon = Node3D.new()
	weapon.position = Vector3(0.72, 1.0, -0.25)
	body.add_child(weapon)
	Bodies.build(m, body, weapon, hero, 0)
	if hero == "brannoc":         # jamais sans Souche
		var pet := preload("res://scripts/creep_model.gd").new()
		pet.setup("souche", 0)
		pet.position = Vector3(1.7, -0.24, 0.5)
		pet.rotation.y = 0.2
		body.add_child(pet)
	tall = {"rugmar": 1.08, "isaude": 1.42, "hjarn": 1.2, "brannoc": 1.35}.get(hero, 1.0)
	turn = 0.7 if hero == "isaude" else 0.0     # de trois quarts : la tête de l'oiseau la cacherait
	body.rotation.y = front + turn


## Montre le geste d'une compétence : un coup, ou le geste propre au héros.
func strike(hero := "", n := 1) -> void:
	if n in preload("res://scripts/model.gd").GESTURES.get(hero, []):
		for c in body.get_children():
			if c.has_method("gesture"):
				c.gesture()
	else:
		swing = 1.0


func _process(delta: float) -> void:
	swing = maxf(0.0, swing - delta * 4.0)
	if body:
		body.rotation.y = lerp_angle(body.rotation.y, front + turn, minf(1.0, delta * 10.0))
		weapon.rotation.x = -swing * 1.7
	_aim()
