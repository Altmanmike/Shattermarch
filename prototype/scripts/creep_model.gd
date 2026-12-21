extends Node3D
## Creep 3D animé : soldat, mage, lourd, créature de brume, Souche (la bête de Brannoc) et la monture d'Isaude. Un seul lecteur d'animations par creep, en pause au loin.

# taille, allure à laquelle la course est jouée normalement, vitesse du coup
const LOOKS := {
	"soldat": [0.88, 5.0, 1.5],
	"mage": [0.95, 5.0, 1.5],
	"lourd": [1.12, 5.0, 1.15],
	"bete": [1.15, 6.0, 1.0],
	"souche": [0.78, 7.0, 1.4],
	"behemoth": [1.2, 5.0, 1.05],
	"rodeur": [1.5, 6.5, 0.8],
	"eclaireur": [1.15, 6.5, 1.3],
	"monture": [0.95, 6.6, 1.0],
}
const FAR := 70.0
static var mats := {}

var who: Node3D
var look := ""
var ap: AnimationPlayer
var now := ""
var last := Vector3.ZERO
var speed := 0.0
var swing := 0.0
var busy := 0.0
var scene: Node3D
var collar: Node3D          # créature dressée : collier à la couleur du camp
var sk: Skeleton3D


static func available(k: String) -> bool:
	return ResourceLoader.exists("res://models/%s.glb" % k)


func setup(k: String, team: int, size := 1.0) -> void:
	look = k
	scene = load("res://models/%s.glb" % k).instantiate()
	scene.rotation.y = PI     # le modèle regarde vers +Z, le jeu vers -Z
	scene.scale = Vector3.ONE * float(LOOKS[k][0]) * size
	if k == "bete":             # origine au milieu du corps, et regard tourné de 26° dans le fichier
		scene.rotation.y -= 0.46
		scene.position.y = scene.scale.y
	add_child(scene)
	for mesh in scene.find_children("Corps*", "MeshInstance3D", true, false):
		mesh.material_override = _cloth(k, team, mesh.mesh.surface_get_material(0))
	for band in scene.find_children("Tissu*", "MeshInstance3D", true, false):
		band.material_override = _band(team)
	ap = scene.find_children("*", "AnimationPlayer", true, false)[0]
	for a in ["Attente", "Marche", "Course"]:
		ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	sk = scene.find_children("*", "Skeleton3D", true, false)[0]
	_play("Attente", 0.0)
	ap.seek(randf() * ap.current_animation_length)   # les soldats d'une vague ne bougent pas tous ensemble


static func _cloth(k: String, team: int, base: BaseMaterial3D) -> BaseMaterial3D:
	var plain := k in ["bete", "souche", "behemoth", "rodeur", "eclaireur"]     # pas de tissu dans la texture
	var id := k + ("" if plain else str(clampi(team, 0, 1)))
	if not mats.has(id):
		var t: BaseMaterial3D = base.duplicate()
		if not plain:
			t.albedo_texture = load("res://models/%s_equipe%d.png" % [k, clampi(team, 0, 1)])
		t.emission_enabled = true
		t.emission_texture = t.albedo_texture
		t.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		t.emission = Color.WHITE
		t.emission_energy_multiplier = 0.45 if k in ["behemoth", "rodeur", "eclaireur"] else 0.25     # laves et cristaux luisent
		mats[id] = t
	return mats[id]


## Position d'un point du dos (donné dans la pose de repos, en mètres du fichier) pendant l'animation.
func on_back(p: Vector3, bone := "Hips") -> Vector3:
	var i := sk.find_bone(bone)
	var to_sk := sk.global_transform.affine_inverse() * scene.global_transform
	return sk.global_transform * sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse() * (to_sk * p)


static func _band(team: int) -> StandardMaterial3D:
	var id := "bande%d" % clampi(team, 0, 1)
	if not mats.has(id):
		var t := StandardMaterial3D.new()
		t.albedo_color = preload("res://scripts/data.gd").TEAM_COLOR[clampi(team, 0, 1)]
		t.roughness = 0.95
		t.cull_mode = BaseMaterial3D.CULL_DISABLED
		mats[id] = t
	return mats[id]


func _ready() -> void:
	who = get_parent().get_parent()
	last = who.global_position


func _play(a: String, blend := 0.18) -> void:
	if now != a:
		now = a
		ap.play(a, blend)


func _process(delta: float) -> void:
	var step := (who.global_position - last) / maxf(delta, 0.001)
	last = who.global_position
	step.y = 0.0
	if step.length() < 25.0:
		speed = lerpf(speed, step.length(), minf(1.0, delta * 10.0))
	if collar:
		collar.global_position = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("neck_01")).origin
	var cam := get_viewport().get_camera_3d()
	var near := cam == null or cam.global_position.distance_to(last) < FAR
	ap.active = near
	if who.swing > swing + 0.2:
		_hit()
	swing = who.swing
	busy -= delta
	if not near or (busy > 0.0 and speed < 2.5):
		return
	busy = 0.0
	if speed < 0.4:
		_play("Attente")
		ap.speed_scale = 1.0
	elif speed < 3.0:
		_play("Marche")
		ap.speed_scale = clampf(speed / 1.6, 0.6, 1.8)
	else:
		_play("Course")
		ap.speed_scale = clampf(speed / float(LOOKS[look][1]), 0.6, 1.8)


## Mort : l'animation s'arrête net.
func freeze() -> void:
	ap.pause()
	set_process(false)


func _hit() -> void:
	if not ap.has_animation("Attaque"):
		return
	if look == "bete":
		# bond court vers la proie, puis retour
		var tw := create_tween()
		tw.tween_property(scene, "position", scene.position * Vector3(1, 1, 0) + Vector3(0, 0.25, -0.9), 0.12)
		tw.parallel().tween_property(scene, "rotation:x", 0.22, 0.12)
		tw.tween_property(scene, "position", scene.position * Vector3(1, 1, 0), 0.25)
		tw.parallel().tween_property(scene, "rotation:x", 0.0, 0.25)
		return
	now = "Attaque"
	ap.stop(true)
	ap.play("Attaque", 0.08)
	ap.speed_scale = LOOKS[look][2]
	busy = ap.current_animation_length / float(LOOKS[look][2])
