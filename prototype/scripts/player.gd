extends Node
## Clavier et souris. Les touches se changent dans les réglages (settings.gd).

const S := preload("res://scripts/settings.gd")

var m
var f
var yaw := 0.0
var pitch := -0.15
var arm: SpringArm3D
var cam: Camera3D
var high := 1.9
var far := 5.2


func _ready() -> void:
	var ahead: Vector3 = -m.map.bases[f.team]        # au départ, on regarde vers le centre
	yaw = atan2(-ahead.x, -ahead.z)
	arm = SpringArm3D.new()
	if f.hero == "isaude":       # plus haut et plus loin : la queue de l'oiseau cacherait la vue
		high = 2.9
		far = 6.6
	arm.spring_length = far
	arm.collision_mask = 1
	arm.top_level = true
	var s := SphereShape3D.new()
	s.radius = 0.25
	arm.shape = s
	f.add_child(arm)
	cam = Camera3D.new()
	cam.fov = S.opt.fov
	arm.add_child(cam)
	cam.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(e: InputEvent) -> void:
	if m.over:
		return
	var locked := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if e is InputEventMouseMotion and locked:
		yaw -= e.relative.x * 0.0026 * S.opt.souris
		pitch = clampf(pitch - e.relative.y * 0.0022 * S.opt.souris * (-1.0 if S.opt.inverser else 1.0), -1.1, 0.7)
	elif e is InputEventMouseButton and e.pressed and not locked and not m.hud.busy():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			if m.hud.shop.visible:
				m.hud.toggle_shop()
			else:
				m.hud.open_menu("pause")
		elif e.physical_keycode == S.keys.boutique:
			m.hud.toggle_shop()
		elif e.physical_keycode == S.keys.fiche and not m.hud.shop.visible:
			m.hud.open_menu("fiche")
		elif e.physical_keycode == S.keys.fumee:
			m.send("blink")
		elif e.physical_keycode == S.keys.sauter:
			f.jump = true
			m.send("jump")
		else:
			for i in 4:
				if e.physical_keycode == S.keys["c%d" % i]:
					m.send("cast", str(i))


## Secousse de la caméra : explosions et coups au sol tout proches. Elle retombe vite.
static var jolt := 0.0
static func shake(m: Node, p: Vector3, power: float) -> void:
	if m.player == null or m.headless:
		return
	jolt = minf(1.0, jolt + power * clampf(1.0 - m.player.global_position.distance_to(p) / 22.0, 0.0, 1.0))


func _process(d: float) -> void:
	jolt = move_toward(jolt, 0.0, d * 2.6)
	var t := Time.get_ticks_msec() / 1000.0
	cam.h_offset = (sin(t * 47.0) + sin(t * 31.0) * 0.6) * jolt * jolt * 0.16
	cam.v_offset = (sin(t * 53.0 + 1.0) + sin(t * 23.0) * 0.5) * jolt * jolt * 0.16
	var side := Vector3.RIGHT.rotated(Vector3.UP, yaw) * 0.9
	arm.global_position = f.global_position + Vector3.UP * high + side
	arm.global_rotation = Vector3(pitch, yaw, 0)


func _physics_process(_d: float) -> void:
	if m.over:
		return
	var k := Vector3.ZERO
	k.x = float(S.down("droite")) - float(S.down("gauche"))
	k.z = float(S.down("reculer")) - float(S.down("avancer"))
	if m.hud.menu_open():
		k = Vector3.ZERO
	f.wish = k.normalized().rotated(Vector3.UP, yaw)
	f.attack = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	# vise le point sous le réticule
	var a := cam.global_position
	var look := -cam.global_transform.basis.z
	var to := a + look * 60.0
	var r: Dictionary = m.ray(a + look * (far + 0.3), to, 1 | 4)
	if r:
		to = r.position
	for e in m.targets(f.team):
		if not e.visible or (e.get("pseudo") != null and e.face().team == f.team):
			continue
		var c: Vector3 = e.global_position + Vector3.UP * 1.1
		var p := Geometry3D.get_closest_point_to_segment(c, a + look * (far + 0.3), to)
		if p.distance_to(c) < 1.0:
			to = p
	f.aim = (to - (f.global_position + Vector3.UP * 1.3)).normalized()
	m.order.rpc_id(1, Vector2(f.wish.x, f.wish.z), f.aim, f.attack)
