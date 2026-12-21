extends SkeletonModifier3D
## Dernière retouche du squelette, après les animations : gestes des compétences, allure, pas de côté, saut, choc, chute.
## model.gd remplit les variables ; les poses viennent de gestes.gd.

const Gestes := preload("res://scripts/gestes.gd")
const AXES := {"X": Vector3(1, 0, 0), "Y": Vector3(0, 0, -1), "Z": Vector3(0, 1, 0)}
const HAUT := ["Spine", "Spine01", "Spine02", "neck", "Head", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand"]
static var cache := {}        # poses déjà calculées, par héros

var hero := ""
var sk: Skeleton3D
var turn := Basis()           # des axes du personnage à ceux du squelette
var idx := {}
var garde := {}               # rotation de chaque os dans l'attente
var move := 0.0               # 0 : immobile, 1 : en pleine course
var twist := 0.0              # écart entre le regard et la marche, en radians
var air := 0.0                # 0 : au sol, 1 : en l'air
var rise := 0.0               # 1 : il monte, 0 : il retombe
var shock := 0.0              # coup reçu, retombe à 0
var land := 0.0               # réception, retombe à 0
var phase := 0.0              # où en est la foulée, en radians
var keys: Array = []
var t := 0.0
var rider := false            # en selle : les jambes ne bougent pas


func setup(hero_: String, skeleton: Skeleton3D, idle: Animation, root: Node3D) -> void:
	hero = hero_
	sk = skeleton
	rider = hero == "isaude"
	var b := Basis()
	var n: Node3D = sk
	while n != root:
		b = n.transform.basis * b
		n = n.get_parent()
	turn = b.orthonormalized().inverse()
	for i in sk.get_bone_count():
		var name_ := sk.get_bone_name(i)
		idx[name_] = i
		garde[name_] = sk.get_bone_rest(i).basis.get_rotation_quaternion()
	for k in idle.get_track_count():
		if idle.track_get_type(k) == Animation.TYPE_ROTATION_3D:
			garde[String(idle.track_get_path(k).get_concatenated_subnames())] = idle.rotation_track_interpolate(k, 0.0)


func play(steps: Array) -> void:
	keys = steps
	t = 0.0


## Ajoute une pose à un jeu de rotations locales : chaque rotation se fait autour d'un axe du personnage, à l'endroit de l'os.
func _add(q: Dictionary, pose: Array, k := 1.0) -> void:
	for p in pose:
		var i: int = idx.get(p[0], -1)
		if i < 0 or (rider and ("Leg" in p[0] or "Foot" in p[0])):
			continue
		var up := Quaternion.IDENTITY
		var j := sk.get_bone_parent(i)
		while j >= 0:
			up = q[sk.get_bone_name(j)] * up
			j = sk.get_bone_parent(j)
		var axis: Vector3 = turn * AXES[p[1]]
		var r := Quaternion(axis.normalized(), deg_to_rad(p[2] * k))
		q[p[0]] = (up.inverse() * r * up * q[p[0]]).normalized()


func _solve(pose: Array) -> Dictionary:
	var id := hero + str(pose.hash())
	if not cache.has(id):
		var q := garde.duplicate()
		_add(q, pose)
		cache[id] = q
	return cache[id]


func _process_modification_with_delta(delta: float) -> void:
	var q := {}
	for n in idx:
		q[n] = sk.get_bone_pose_rotation(idx[n])
	var hip := Vector3.ZERO
	var look: Dictionary = Gestes.ALLURE.get(hero, {})
	if move > 0.01 and not look.is_empty():
		_add(q, look.pose, move * (1.0 - air))
		var side := sin(phase) * move * (1.0 - air)
		_add(q, [["Spine02", "Y", look.roule * side], ["Head", "Y", -look.roule * 0.6 * side]])
		hip.y += absf(cos(phase)) * look.saute * move * (1.0 - air)
	if absf(twist) > 0.01 and not rider:        # les jambes vont où il va, le buste reste vers ce qu'il vise
		var d := rad_to_deg(twist)
		_add(q, [["Hips", "Z", d], ["Spine02", "Z", -d * 0.5], ["Spine01", "Z", -d * 0.5]])
	if air > 0.01:
		var up := _solve(Gestes.MONTE)
		var down := _solve(Gestes.TOMBE)
		for n in q:
			if "Leg" in n or "Foot" in n or n in ["Spine01", "LeftArm"]:
				if not (rider and n != "Spine01"):
					q[n] = q[n].slerp(down[n].slerp(up[n], rise), air)
	if land > 0.01 and not rider:
		_add(q, Gestes.FLECHI + [["Spine01", "X", 16], ["Head", "X", -10]], land * 0.8)
		hip.y -= 0.17 * land
	if not keys.is_empty():
		t += delta
		var last: float = keys[-1][0]
		if t >= last:
			keys = []
		else:
			var i := 0
			while i < keys.size() - 2 and t >= keys[i + 1][0]:
				i += 1
			var a := _solve(keys[i][1])
			var b := _solve(keys[i + 1][1])
			var k := smoothstep(0.0, 1.0, (t - keys[i][0]) / (keys[i + 1][0] - keys[i][0]))
			var w := smoothstep(0.0, 0.1, t) * smoothstep(last, last - 0.22, t)
			var legs := w * (1.0 - smoothstep(0.1, 0.4, move)) * (1.0 - air)
			for n in q:
				var leg: bool = "Leg" in n or "Foot" in n
				if leg or n in HAUT:
					q[n] = q[n].slerp(a[n].slerp(b[n], k), legs if leg else w)
			if not rider:                  # genoux pliés : le bassin descend d'autant
				hip.y -= lerpf(_low(keys[i][1]), _low(keys[i + 1][1]), k) * legs
	if shock > 0.01:
		_add(q, Gestes.COUP, shock)
	for n in q:
		sk.set_bone_pose_rotation(idx[n], q[n])
	if hip != Vector3.ZERO:
		var s := sk.global_basis.get_scale().y
		sk.set_bone_pose_position(idx.Hips, sk.get_bone_pose_position(idx.Hips) + turn * hip / s)


## De combien descend le bassin quand les genoux plient, en mètres.
func _low(pose: Array) -> float:
	if pose.is_empty() or pose[0][0] != "LeftUpLeg":
		return 0.0
	return {-78: 0.42, -42: 0.17, -44: 0.12}.get(pose[0][2], 0.1)
