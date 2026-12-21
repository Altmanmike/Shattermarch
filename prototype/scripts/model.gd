extends Node3D
## Personnage 3D animé (Rugmar, Sève, Orsane, Vesk, Tobrec, Brannoc, Isaude, Quill, Hjarn, Rikka). Observe le héros qui le porte : vitesse et coup donné.
## Les fichiers viennent de ../modeles (voir construire.py).

const HEROES := ["rugmar", "seve", "orsane", "vesk", "tobrec", "brannoc", "isaude", "quill", "hjarn", "rikka"]
const UPPER := ["Spine", "Spine01", "Spine02", "neck", "Head", "head_end", "headfront", "LeftShoulder", "LeftArm", "LeftForeArm",
	"LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand"]
const SADDLE := Vector3(0, 1.63, -0.02)      # point d'assise sur la monture d'Isaude (voir SELLE dans construire.py)
const RUN_FROM := 3.4         # vitesse (m/s) à partir de laquelle il court
const Gestes := preload("res://scripts/gestes.gd")
const Posture := preload("res://scripts/posture.gd")
static var mats := {}
static var props := {}

var who: Node3D               # héros ou reflet
var tree: AnimationTree
var pas := preload("res://scripts/vitesse.gd").new()
var vel := Vector3.ZERO
var swing := 0.0
var bomb: Node3D              # bombe de Tobrec, ou dague de Vesk, tenue en main
var bomb_t := 0.0
var bomb_back := 0.7
var has_call := false
var mount: Node3D             # monture d'Isaude ; la cavalière suit son dos
var rider: Node3D
var hero := ""
var post: Node                # posture.gd : gestes, allure, saut, chocs
var vy := 0.0
var back := false
var life := 0.0
var off := 0.0                # temps passé en l'air
var pace := [1.6, 5.6, 1.0, 0.6]      # vitesse naturelle de la marche et de la course, puis leur durée
static var paces := {}


static func available(hero: String) -> bool:
	return hero in HEROES and ResourceLoader.exists("res://models/%s.glb" % hero)


func setup(hero_: String, team: int) -> void:
	hero = hero_
	var s: Node3D = load("res://models/%s.glb" % hero).instantiate()
	s.rotation.y = PI         # le modèle regarde vers +Z, le jeu vers -Z
	add_child(s)
	for mesh in s.find_children("Corps*", "MeshInstance3D", true, false):
		mesh.material_override = _cloth(hero, team, mesh.mesh.surface_get_material(0))
	var ap: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]
	for a in ["Attente", "Course", "Marche"]:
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
	for a in ["Attente", "Marche", "Course", "Attaque"]:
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
	t.add_node("allure", AnimationNodeBlend2.new())
	t.connect_node("allure", 0, "Marche")
	t.connect_node("allure", 1, "Course")
	t.connect_node("pas", 0, "allure")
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
	post = Posture.new()
	post.setup(hero, sk, ap.get_animation("Attente"), s)
	sk.add_child(post)
	if hero == "isaude":          # c'est sa monture qui court
		return
	if not paces.has(hero):
		var w := _pace(sk, ap.get_animation("Marche"), s)
		var r := _pace(sk, ap.get_animation("Course"), s)
		paces[hero] = [w[0], r[0], w[1], r[1]]
	pace = paces[hero]


## Vitesse à laquelle une foulée avance vraiment : celle du pied posé au sol, mesurée dans l'animation.
static func _pace(sk: Skeleton3D, a: Animation, s: Node3D) -> Array:
	var tracks := {}
	for k in a.get_track_count():
		if a.track_get_type(k) == Animation.TYPE_ROTATION_3D:
			tracks[String(a.track_get_path(k).get_concatenated_subnames())] = k
	var to := Transform3D()
	var n: Node3D = sk
	while n != s:
		to = n.transform * to
		n = n.get_parent()
	to = Transform3D(Basis.from_scale(s.scale), Vector3.ZERO) * to
	var feet := []
	for f in 41:
		var row := []
		for foot in ["LeftToeBase", "RightToeBase"]:
			var x := Transform3D()
			var i := sk.find_bone(foot)
			while i >= 0:
				var r := sk.get_bone_rest(i)
				var name_ := sk.get_bone_name(i)
				if tracks.has(name_):
					r.basis = Basis(a.rotation_track_interpolate(tracks[name_], a.length * f / 40.0)).scaled(r.basis.get_scale())
				x = r * x
				i = sk.get_bone_parent(i)
			row.append((to * x).origin)
		feet.append(row)
	var l := []
	for f in 40:                  # à chaque instant, le pied le plus bas porte le corps
		var low := 0 if feet[f][0].y < feet[f][1].y else 1
		l.append(Vector2(feet[f + 1][low].x - feet[f][low].x, feet[f + 1][low].z - feet[f][low].z).length() / (a.length / 40.0))
	l.sort()
	return [maxf(0.8, l[24]), a.length]


## Saut et réception : rien sous les pieds depuis un court instant.
func _sky(delta: float) -> void:
	var up := false
	if who is CollisionObject3D and who.is_inside_tree():
		var q := PhysicsRayQueryParameters3D.create(who.global_position + Vector3.UP * 0.4, who.global_position + Vector3.DOWN * 0.45, who.collision_mask, [who.get_rid()])
		up = who.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	elif who.get("flying") != null:
		up = who.flying
	if up:
		if off < 0.06 and off + delta >= 0.06 and vy > 2.0:
			_noise("saut", -10.0)
		off += delta
	elif off > 0.0:
		if off > 0.25:
			post.land = clampf(off * 1.1, 0.4, 1.0)
			_noise("reception", -7.0)
		off = 0.0
	post.air = move_toward(post.air, 1.0 if off > 0.06 else 0.0, delta * 8.0)
	post.rise = lerpf(post.rise, 1.0 if vy > 0.5 else 0.0, minf(1.0, delta * 7.0))
	post.land = move_toward(post.land, 0.0, delta * 4.0)


## Geste d'une compétence : le « Souffle » du modèle, ou celui de gestes.gd.
func gesture(skill := 0) -> void:
	if has_call and skill in Gestes.SOUFFLE.get(hero, []):
		tree.set("parameters/geste/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	elif Gestes.G.has(hero):
		post.play(Gestes.G[hero][skill])


## Il tombe. Le corps est une copie posée par match.gd.
func die() -> void:
	post.play(Gestes.MORT)


func _ready() -> void:
	who = get_parent().get_parent()
	pas.last = who.global_position


func _process(delta: float) -> void:
	pas.feed(who.global_position, delta)
	vy = pas.now.y
	vel = Vector3(pas.now.x, 0, pas.now.z)
	if mount:
		rider.global_position = mount.on_back(SADDLE)
	var sp := vel.length()
	# jambes tournées vers la marche ; au-delà du côté, il recule
	var here: Vector3 = get_parent().global_basis.inverse() * vel
	var way := atan2(-here.x, -here.z) if sp > 0.8 else 0.0
	if absf(way) > 2.0:
		back = true
	elif absf(way) < 1.45:
		back = false
	if back:
		way = wrapf(way + PI, -PI, PI)
	post.twist = lerp_angle(post.twist, clampf(way, -1.15, 1.15), minf(1.0, delta * 9.0))
	var run := smoothstep(RUN_FROM - 0.5, RUN_FROM + 0.5, sp)
	post.move = clampf(sp / 5.0, 0.0, 1.0)
	tree.set("parameters/bouge/blend_amount", clampf(sp / 1.6, 0.0, 1.0))
	tree.set("parameters/allure/blend_amount", run)
	var beat := (-1.0 if back else 1.0) * clampf(sp / lerpf(pace[0], pace[1], run), 0.35, 1.9)      # le pied ne glisse pas
	tree.set("parameters/pas/scale", beat)
	var foot := floori(post.phase / PI)
	post.phase += delta * beat * TAU / lerpf(pace[2], pace[3], run)
	if foot != floori(post.phase / PI) and sp > 1.2 and off < 0.05:
		_step(sp)
	_sky(delta)
	var hp = who.get("hp")
	if hp != null:
		if hp < life - 12.0:
			post.shock = clampf((life - hp) / 90.0, 0.35, 1.0)
		life = hp
	post.shock = move_toward(post.shock, 0.0, delta * 3.5)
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


## Bruit fait par le héros lui-même : ses propres pas sont plus discrets que ceux des autres, qu'il faut entendre venir.
func _noise(n: String, db: float, pitch := 1.0) -> void:
	var m = who.get("m")
	if m == null or not who.visible or m.headless:
		return
	preload("res://scripts/sfx.gd").at(m, n, who.global_position, db - (5.0 if who == m.player else 0.0), pitch, 32.0)


func _step(sp: float) -> void:
	var m = who.get("m")
	if m == null:
		return
	var p: Vector3 = who.global_position
	var hard := p.y > 0.3
	for b in m.bastions:
		hard = hard or Vector2(b.pos.x - p.x, b.pos.z - p.z).length() < b.r
	for b in m.map.bases:
		hard = hard or Vector2(b.x - p.x, b.z - p.z).length() < 11.0
	var heavy: bool = who.get("hero") in ["rugmar", "hjarn", "tobrec"]
	_noise("pas_lourd" if heavy else ("pas_pierre" if hard else "pas_herbe"), lerpf(-17.0, -9.0, clampf(sp / 7.0, 0.0, 1.0)), 0.8 if hero == "isaude" else 1.0)
