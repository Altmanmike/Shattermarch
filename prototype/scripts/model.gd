extends Node3D
## Personnage 3D animé (Rugmar, Sève, Orsane, Vesk, Tobrec, Brannoc, Isaude, Quill, Hjarn, Rikka). Observe le héros qui le porte : vitesse et coup donné.
## Les fichiers viennent de ../modeles (voir construire.py).

const HEROES := ["rugmar", "seve", "orsane", "vesk", "tobrec", "brannoc", "isaude", "quill", "hjarn", "rikka"]
const GESTURES := {"brannoc": [0, 3], "isaude": [0, 3], "quill": [0, 1, 2, 3], "hjarn": [0, 1, 2, 3], "rikka": [0, 1, 2, 3]}   # compétences accompagnées du geste « Souffle »
const UPPER := ["Spine", "Spine01", "Spine02", "neck", "Head", "head_end", "headfront", "LeftShoulder", "LeftArm", "LeftForeArm",
	"LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand"]
const SADDLE := Vector3(0, 1.63, -0.02)      # point d'assise sur la monture d'Isaude (voir SELLE dans construire.py)
const RUN := 5.6              # vitesse (m/s) à laquelle la course est jouée normalement
static var mats := {}
static var props := {}

var who: Node3D               # héros ou reflet
var tree: AnimationTree
var last := Vector3.ZERO
var vel := Vector3.ZERO
var swing := 0.0
var bomb: Node3D              # bombe de Tobrec, ou dague de Vesk, tenue en main
var bomb_t := 0.0
var bomb_back := 0.7
var has_call := false
var mount: Node3D             # monture d'Isaude ; la cavalière suit son dos
var rider: Node3D


static func available(hero: String) -> bool:
	return hero in HEROES and ResourceLoader.exists("res://models/%s.glb" % hero)


func setup(hero: String, team: int) -> void:
	var s: Node3D = load("res://models/%s.glb" % hero).instantiate()
	s.rotation.y = PI         # le modèle regarde vers +Z, le jeu vers -Z
	add_child(s)
	for mesh in s.find_children("Corps*", "MeshInstance3D", true, false):
		mesh.material_override = _cloth(hero, team, mesh.mesh.surface_get_material(0))
	var ap: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]
	for a in ["Attente", "Course"]:
		ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	if hero == "isaude":
		rider = s
		s.scale = Vector3.ONE * 0.95
	elif hero == "hjarn":     # le plus grand des dix
		s.scale = Vector3.ONE * 1.12
	# ce qu'il lance quitte sa main un court instant
	if hero in ["tobrec", "vesk"]:
		bomb = s.find_children("Bombe*" if hero == "tobrec" else "Hamecon*", "MeshInstance3D", true, false)[0]
		bomb_back = 0.7 if hero == "tobrec" else 0.4
	_animate(s, ap)


## Pose une arme d'un héros, à la taille voulue (hauteur en mètres), centrée : projectile, bombe collée…
static func prop(parent: Node3D, hero: String, part: String, height: float) -> bool:
	if not available(hero):
		return false
	var id := hero + part
	if not props.has(id):
		var s: Node3D = load("res://models/%s.glb" % hero).instantiate()
		props[id] = s.find_children(part + "*", "MeshInstance3D", true, false)[0].mesh
		s.free()
	var b := MeshInstance3D.new()
	b.mesh = props[id]
	var box: AABB = props[id].get_aabb()
	b.scale = Vector3.ONE * height / box.size.y
	b.position = -box.get_center() * b.scale.x
	parent.add_child(b)
	return true


## Silhouette translucide d'un héros, immobile : l'ombre de Vesk.
static func ghost(parent: Node3D, hero: String) -> bool:
	if not available(hero):
		return false
	var s: Node3D = load("res://models/%s.glb" % hero).instantiate()
	s.rotation.y = PI
	var k := StandardMaterial3D.new()
	k.albedo_color = Color(0.3, 0.8, 0.88, 0.4)
	k.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	k.emission_enabled = true
	k.emission = Color(0.2, 0.6, 0.7)
	k.emission_energy_multiplier = 0.7
	for n in s.find_children("*", "MeshInstance3D", true, false):
		n.material_override = k
	parent.add_child(s)
	var ap: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]
	ap.get_animation("Attente").loop_mode = Animation.LOOP_LINEAR
	ap.play("Attente")
	return true


## Le faucon d'Orsane quitte son épaule le temps de survoler une zone : il tourne en rond, penché vers le centre, en battant des ailes.
static func falcon(n: Node3D, e: Dictionary) -> void:
	if not ResourceLoader.exists("res://models/faucon_vol.glb"):
		return
	var s: Node3D = load("res://models/faucon_vol.glb").instantiate()
	var wings: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	s.scale = Vector3.ONE * 1.6
	s.position = Vector3(4.5, 5.5, 0)
	s.rotation = Vector3(0.08, PI, -0.4)     # la tête dans le sens du virage, l'aile intérieure plus basse
	n.add_child(s)
	var flap := s.create_tween().set_loops()
	for k in [["haut", 1.0, 0.16], ["haut", 0.0, 0.12], ["bas", 1.0, 0.14], ["bas", 0.0, 0.16]]:
		flap.tween_property(wings, "blend_shapes/" + k[0], k[1], k[2]).set_trans(Tween.TRANS_SINE)
	var bob := s.create_tween().set_loops()
	bob.tween_property(s, "position:y", 5.8, 0.29).set_trans(Tween.TRANS_SINE)
	bob.tween_property(s, "position:y", 5.5, 0.29).set_trans(Tween.TRANS_SINE)
	var turn := n.create_tween().set_loops()
	turn.tween_property(n, "rotation:y", TAU, 2.6).as_relative()
	if e.src:
		for home in e.src.body.find_children("Faucon*", "MeshInstance3D", true, false):
			home.visible = false
			n.tree_exiting.connect(func():
				if is_instance_valid(home):
					home.visible = true)


static func _cloth(hero: String, team: int, base: BaseMaterial3D) -> BaseMaterial3D:
	var k := hero + str(clampi(team, 0, 1))
	if not mats.has(k):
		mats[k] = base.duplicate()
		mats[k].albedo_texture = load("res://models/%s_equipe%d.png" % [hero, clampi(team, 0, 1)])
		# un peu de lumière propre : le héros doit rester lisible à contre-jour
		mats[k].emission_enabled = true
		mats[k].emission_texture = mats[k].albedo_texture
		mats[k].emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mats[k].emission = Color.WHITE
		mats[k].emission_energy_multiplier = 0.08 if hero == "hjarn" else 0.3     # tout blanc : il perdrait ses plis
		if hero == "hjarn":
			mats[k].albedo_color = Color(0.86, 0.86, 0.88)
	return mats[k]


## Jambes : attente ou course. Le coup ne prend que le haut du corps, on peut donc frapper en courant.
func _animate(s: Node3D, ap: AnimationPlayer) -> void:
	var t := AnimationNodeBlendTree.new()
	for a in ["Attente", "Course", "Attaque"]:
		var n := AnimationNodeAnimation.new()
		n.animation = a
		t.add_node(a, n)
	t.add_node("pas", AnimationNodeTimeScale.new())
	t.add_node("vite", AnimationNodeTimeScale.new())
	t.add_node("bouge", AnimationNodeBlend2.new())
	var hit := AnimationNodeOneShot.new()
	hit.fadein_time = 0.06
	hit.fadeout_time = 0.2
	hit.filter_enabled = true
	var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
	var root := ap.get_node(ap.root_node)
	for b in UPPER:
		hit.set_filter_path(NodePath("%s:%s" % [root.get_path_to(sk), b]), true)
	t.add_node("coup", hit)
	t.connect_node("pas", 0, "Course")
	t.connect_node("vite", 0, "Attaque")
	t.connect_node("bouge", 0, "Attente")
	t.connect_node("bouge", 1, "pas")
	t.connect_node("coup", 0, "bouge")
	t.connect_node("coup", 1, "vite")
	if ap.has_animation("Souffle"):       # second geste, pour certaines compétences
		var n := AnimationNodeAnimation.new()
		n.animation = "Souffle"
		t.add_node("Souffle", n)
		var call_ := AnimationNodeOneShot.new()
		call_.fadein_time = 0.12
		call_.fadeout_time = 0.25
		call_.filter_enabled = true
		for b in UPPER:
			call_.set_filter_path(NodePath("%s:%s" % [root.get_path_to(sk), b]), true)
		t.add_node("geste", call_)
		t.connect_node("geste", 0, "coup")
		t.connect_node("geste", 1, "Souffle")
		t.connect_node("output", 0, "geste")
		has_call = true
	else:
		t.connect_node("output", 0, "coup")
	tree = AnimationTree.new()
	tree.tree_root = t
	ap.get_parent().add_child(tree)
	tree.anim_player = tree.get_path_to(ap)
	tree.active = true
	tree.set("parameters/vite/scale", 1.6)


## Geste d'une compétence : Brannoc siffle, Isaude pointe sa lance, Quill ouvre les bras, Hjarn frappe le sol de sa hallebarde, Rikka lance de la main gauche.
func gesture() -> void:
	if has_call:
		tree.set("parameters/geste/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func _ready() -> void:
	who = get_parent().get_parent()
	last = who.global_position


func _process(delta: float) -> void:
	var step := (who.global_position - last) / maxf(delta, 0.001)
	last = who.global_position
	step.y = 0.0
	if step.length() < 25.0:  # au-delà, c'est une téléportation
		vel = vel.lerp(step, minf(1.0, delta * 10.0))
	if mount:
		rider.global_position = mount.on_back(SADDLE)
	var sp := vel.length()
	var back := -1.0 if vel.dot(-get_parent().global_transform.basis.z) < -0.3 * sp else 1.0
	tree.set("parameters/bouge/blend_amount", clampf(sp / 2.5, 0.0, 1.0))
	tree.set("parameters/pas/scale", back * clampf(sp / RUN, 0.4, 2.0))
	if who.swing > swing + 0.2:
		tree.set("parameters/coup/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
		bomb_t = bomb_back
		_slash()
	swing = who.swing
	if bomb:
		bomb_t -= delta
		bomb.visible = bomb_t <= 0.0 or bomb_t > bomb_back - (0.18 if bomb_back > 0.5 else 0.08)   # partie, puis une autre sort du sac


## Sillage de l'arme, pour ceux qui frappent de près : [rayon, hauteur, couleur, inclinaison, sens].
const SLASH := {"rugmar": [2.7, 1.1, Color("ffb04a"), 0.7, 1.0], "brannoc": [2.9, 1.2, Color("ffcf6a"), 0.55, 1.0], "isaude": [3.3, 1.7, Color("9fd4ff"), 0.4, -1.0], "hjarn": [3.1, 1.2, Color("6fd0ff"), 0.6, 1.0]}
func _slash() -> void:
	if not SLASH.has(who.get("hero")) or who.get("m") == null:      # un reflet ou un creep n'a pas de héros
		return
	var k: Array = SLASH[who.hero]
	preload("res://scripts/eclats.gd").slash(who.m, who.global_position + Vector3.UP * k[1], get_parent().global_rotation.y, k[0], k[2], k[3], k[4])
