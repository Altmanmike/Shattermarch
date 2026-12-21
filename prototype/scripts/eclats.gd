extends RefCounted
## Éclats, fumées, ondes et cercles au sol des combats. L'affichage seulement.

const Rendu := preload("res://scripts/rendu.gd")
enum { ZONE, ONDE, BOUCLIER, GLACE, DANGER }
static var dot: GradientTexture2D
static var glow: StandardMaterial3D
static var spark: ShaderMaterial


## Cercle posé au sol, de rayon r. Son éclat se règle par « shader_parameter/power ».
static func zone(parent: Node, r: float, p: Vector3, c: Color, kind := ZONE) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	var m := PlaneMesh.new()
	m.size = Vector2.ONE * r * 2.0
	i.mesh = m
	i.material_override = Rendu.matter("zone", {"tint": c, "kind": kind, "size": r, "power": 1.0})
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.position = p
	parent.add_child(i)
	return i


static func field(parent: Node, s: Vector2, p: Vector3, c: Color) -> void:
	var i := MeshInstance3D.new()
	var m := QuadMesh.new()
	m.size = s
	i.mesh = m
	i.material_override = Rendu.matter("zone", {"tint": c, "kind": BOUCLIER, "size": s.x / 2.0})
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.position = p
	parent.add_child(i)


## Onde qui s'élargit puis s'efface.
static func wave(m: Node, r: float, p: Vector3, c: Color, time := 0.35) -> void:
	var i := zone(m, r, p, c, ONDE)
	i.scale = Vector3(0.15, 1, 0.15)
	var tw := i.create_tween().set_parallel()
	tw.tween_property(i, "scale", Vector3.ONE, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(i.material_override, "shader_parameter/power", 0.0, time * 1.25).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(i.queue_free)


static func flash(m: Node, p: Vector3, c: Color, power: float, wide: float, time := 0.25) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = power
	l.omni_range = wide
	l.position = p
	m.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, time)
	tw.tween_callback(l.queue_free)


static func _soft() -> GradientTexture2D:
	if dot == null:
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.62))
		dot = GradientTexture2D.new()
		dot.gradient = g
		dot.fill = GradientTexture2D.FILL_RADIAL
		dot.fill_from = Vector2(0.5, 0.5)
		dot.fill_to = Vector2(1.0, 0.5)
		dot.width = 64
		dot.height = 64
	return dot


static func _skin() -> StandardMaterial3D:
	if glow == null:
		glow = StandardMaterial3D.new()
		glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		glow.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		glow.billboard_keep_scale = true
		glow.vertex_color_use_as_albedo = true
		glow.vertex_color_is_srgb = true
		glow.albedo_texture = _soft()
		glow.albedo_color = Color(2.2, 2.2, 2.2)
	return glow


## Boule de feu qui tourne en fumée (heat 1), ou simple fumée (heat 0).
static func puff(m: Node, p: Vector3, size: float, time: float, heat: float, c := Color("54473f"), rise := 0.6, wait := 0.0) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size * 2.0
	i.mesh = q
	i.material_override = Rendu.matter("boule", {"age": 0.0, "heat": heat, "seed": randf() * 7.0, "smoke": c})
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.position = p
	i.scale = Vector3.ONE * 0.5
	m.add_child(i)
	i.visible = wait <= 0.0
	var tw := i.create_tween().set_parallel()
	tw.tween_callback(i.show).set_delay(wait)
	tw.tween_property(i.material_override, "shader_parameter/age", 1.0, time).set_delay(wait)
	tw.tween_property(i, "scale", Vector3.ONE, time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT).set_delay(wait)
	tw.tween_property(i, "position:y", p.y + rise * size, time).set_delay(wait)
	tw.chain().tween_callback(i.queue_free)
	return i


static func sparks(m: Node, p: Vector3, c: Color, size: float, smoke := false) -> void:
	if smoke:
		for k in 5:
			var a := (k + randf()) * TAU / 5.0
			puff(m, p + Vector3(cos(a) * 0.55, 0.12 * k, sin(a) * 0.55) * size, size * randf_range(0.6, 0.9), randf_range(1.1, 1.9), 0.0, c.lightened(0.12), 0.7)
		return
	_shower(m, p, c, clampi(int(8 + size * 12), 6, 40), 0.35 + 0.12 * size, 1.5 + size, 5.0 + size * 3.2, Vector2(0.05 + size * 0.02, 0.5), -12.0)
	_shower(m, p, c, clampi(int(4 + size * 5), 3, 16), 0.6 + 0.2 * size, 0.5, 1.6 + size * 1.4, Vector2(0.07, 0.07), -2.5)     # poussière brillante, plus lente


## Gerbe de traits de lumière, chacun couché sur sa trajectoire. « bit » : largeur et longueur.
static func _shower(m: Node, p: Vector3, c: Color, amount: int, life: float, slow: float, fast: float, bit: Vector2, fall: float, dir := Vector3.UP, spread := 180.0) -> CPUParticles3D:
	var n := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = bit
	q.material = _streak()
	n.mesh = q
	n.one_shot = true
	n.explosiveness = 0.96
	n.amount = amount
	n.lifetime = life
	n.lifetime_randomness = 0.5
	n.particle_flag_align_y = true
	n.direction = dir
	n.spread = spread
	n.gravity = Vector3(0, fall, 0)
	n.initial_velocity_min = slow
	n.initial_velocity_max = fast
	n.damping_min = 2.0
	n.damping_max = 5.0
	n.color = c
	var grow := Curve.new()
	grow.add_point(Vector2(0, 1.0))
	grow.add_point(Vector2(0.4, 0.8))
	grow.add_point(Vector2(1, 0.0))
	n.scale_amount_min = 0.5
	n.scale_amount_max = 1.4
	n.scale_amount_curve = grow
	m.add_child(n)
	n.global_position = p
	n.emitting = true
	m.get_tree().create_timer(life + 0.3).timeout.connect(n.queue_free)
	return n


static func _streak() -> ShaderMaterial:
	if spark == null:
		spark = Rendu.matter("trait", {"tint": Color.WHITE, "gain": 2.6})
	return spark


## Étoile d'un choc, face à la caméra.
static func star(m: Node, p: Vector3, c: Color, size: float, time := 0.2) -> void:
	var i := _card(m, p, size * 2.0, "impact", {"tint": c, "seed": randf() * 9.0, "age": 0.0})
	var tw := i.create_tween()
	tw.tween_property(i.material_override, "shader_parameter/age", 1.0, time)
	tw.tween_callback(i.queue_free)


static func _card(m: Node, p: Vector3, wide: float, id: String, values: Dictionary) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * wide
	i.mesh = q
	i.material_override = Rendu.matter(id, values)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.position = p
	m.add_child(i)
	return i


## Trace noire au sol sous une explosion, s'il y a un sol à moins de 2,5 m. Les plus vieilles cèdent la place.
static func scorch(m: Node, p: Vector3, r: float) -> void:
	var hit: Dictionary = m.ray(p + Vector3.UP * 0.6, p + Vector3.DOWN * 2.5, 1)
	if hit.is_empty() or hit.normal.y < 0.6:
		return
	var i := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * r * 2.0
	i.mesh = q
	i.material_override = Rendu.matter("brulure", {"age": 0.0, "seed": randf() * 9.0})
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(i)
	i.global_position = hit.position + hit.normal * (0.1 + randf() * 0.03)
	i.quaternion = Quaternion(Vector3.UP, hit.normal) * Quaternion(Vector3.UP, randf() * TAU)
	i.add_to_group("traces")
	var old: Array = m.get_tree().get_nodes_in_group("traces")
	if old.size() > 14:
		old[0].queue_free()
	var tw := i.create_tween()
	tw.tween_property(i.material_override, "shader_parameter/age", 1.0, 9.0)
	tw.tween_callback(i.queue_free)


## Morceaux de terre et de pierre projetés, qui retombent.
static func debris(m: Node, p: Vector3, size: float, c: Color) -> void:
	var n := _shower(m, p, Color.WHITE, clampi(int(size * 6), 6, 18), 1.1, 2.0 + size, 4.5 + size * 2.4, Vector2.ONE, -16.0, Vector3.UP, 62.0)
	var b := BoxMesh.new()
	b.size = Vector3(0.13, 0.17, 0.1) * (0.7 + size * 0.2)
	var s := StandardMaterial3D.new()
	s.albedo_color = c
	s.roughness = 1.0
	b.material = s
	n.mesh = b
	n.particle_flag_align_y = false
	n.particle_flag_rotate_y = true
	n.damping_min = 0.0
	n.damping_max = 0.5


## Sillage d'une arme de mêlée devant un héros. « tilt » incline le croissant.
static func slash(m: Node, p: Vector3, yaw: float, r: float, c: Color, tilt := 0.0, sens := 1.0) -> void:
	var i := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * r * 2.0
	i.mesh = q
	i.material_override = Rendu.matter("coup", {"tint": c, "age": 0.0, "sens": sens})
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(i)
	i.global_position = p
	i.rotation = Vector3(0.45, yaw, 0)      # l'avant relevé : le croissant se voit bien depuis la caméra, dans le dos du héros
	i.rotate_object_local(Vector3.BACK, tilt)
	var tw := i.create_tween()
	tw.tween_interval(0.06)
	tw.tween_property(i.material_override, "shader_parameter/age", 1.0, 0.42)
	tw.tween_callback(i.queue_free)


## Feu qui brûle sans fin : flammes, braises et un peu de fumée, avec une lumière qui vacille.
static func fire(parent: Node3D, p: Vector3, size: float) -> void:
	var n := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.55 * size
	q.material = _skin()
	n.mesh = q
	n.amount = int(26 * size)
	n.lifetime = 0.75
	n.direction = Vector3.UP
	n.spread = 12.0
	n.initial_velocity_min = 0.8 * size
	n.initial_velocity_max = 1.7 * size
	n.gravity = Vector3(0, 1.2, 0)
	n.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	n.emission_sphere_radius = 0.3 * size
	n.angle_max = 360.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.45, 0.9))
	g.set_color(1, Color(0.75, 0.12, 0.02, 0.0))
	g.add_point(0.35, Color(1.0, 0.5, 0.12, 0.85))
	n.color_ramp = g
	var c := Curve.new()
	c.add_point(Vector2(0, 0.6))
	c.add_point(Vector2(0.3, 1.0))
	c.add_point(Vector2(1, 0.15))
	n.scale_amount_curve = c
	n.position = p
	parent.add_child(n)
	embers(parent, p + Vector3.UP * 0.4 * size, Color("ffb050"), size)
	var l := OmniLight3D.new()
	l.light_color = Color("ff9a50")
	l.omni_range = 6.0 * size
	l.position = p + Vector3.UP * 0.8 * size
	parent.add_child(l)
	var tw := l.create_tween().set_loops()
	for k in 6:
		tw.tween_property(l, "light_energy", randf_range(1.8, 3.2) * size, randf_range(0.07, 0.16))
	var t := Timer.new()
	t.wait_time = 0.35
	t.autostart = true
	t.timeout.connect(func():
		if parent.is_inside_tree() and parent.get_viewport().get_camera_3d() and parent.get_viewport().get_camera_3d().global_position.distance_to(p) < 60.0:
			puff(parent, p + Vector3.UP * 1.3 * size, 0.5 * size, 2.2, 0.0, Color("6a625e"), 2.5))
	parent.add_child(t)


## Braises qui montent en dansant.
static func embers(parent: Node3D, p: Vector3, c: Color, size := 1.0) -> void:
	var n := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.07
	q.material = _skin()
	n.mesh = q
	n.amount = int(14 * size)
	n.lifetime = 2.4
	n.direction = Vector3.UP
	n.spread = 30.0
	n.initial_velocity_min = 0.6
	n.initial_velocity_max = 1.6
	n.gravity = Vector3(0, 0.25, 0)
	n.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	n.emission_sphere_radius = 0.5 * size
	n.tangential_accel_min = -1.0
	n.tangential_accel_max = 1.0
	n.color = c
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	n.color_ramp = g
	n.position = p
	parent.add_child(n)


## Explosion : éclair, onde, boules de feu, débris, braises, anneau de poussière, colonne de fumée et trace au sol.
static func blast(m: Node, p: Vector3, size: float) -> void:
	flash(m, p + Vector3.UP, Color("ffb060"), 12.0, size * 6.0, 0.35)
	star(m, p + Vector3.UP * 0.3, Color("ffb45a"), size * 1.7, 0.16)
	wave(m, size * 1.6, Vector3(p.x, maxf(p.y - 0.4, 0.09), p.z), Color(1.0, 0.8, 0.55, 0.8), 0.35)
	scorch(m, p, size * 1.25)
	_shower(m, p, Color("ffb24a"), clampi(int(size * 12), 12, 36), 0.8, 4.0, 7.0 + size * 3.5, Vector2(0.09, 0.8), -14.0, Vector3.UP, 85.0)
	debris(m, p, size, Color("4a3b33"))
	puff(m, p + Vector3.UP * 0.5, size * 1.15, 1.0, 1.0, Color("4a3f3a"), 0.8)
	for k in 5:                   # le feu bourgeonne tout autour
		var a := (k + randf() * 0.7) * TAU / 5.0
		puff(m, p + Vector3(cos(a) * 0.5, 0.2 + randf() * 0.6, sin(a) * 0.5) * size, size * randf_range(0.6, 0.85), randf_range(0.8, 1.2), 0.95, Color("4a3f3a"), 0.9)
	var big := size > 2.6         # une bombe lancée à chaque seconde ne doit pas boucher la vue : moins de poussière, plus brève
	var dust := 7 if big else 4
	for k in dust:                # la poussière chassée au ras du sol
		var a := (k + randf()) * TAU / dust
		var d := Vector3(cos(a), 0, sin(a))
		var i := puff(m, p + d * size * 0.5, size * (0.75 if big else 0.5), randf_range(0.9, 1.4) if big else randf_range(0.5, 0.75), 0.0, Color("a08c74"), 0.2)
		i.create_tween().tween_property(i, "position", p + d * size * 1.45 + Vector3.UP * 0.25, 0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	for k in 3 if big else 1:     # puis la fumée monte
		var i := puff(m, p + Vector3(randf_range(-0.3, 0.3), 0.7 + k * 0.45, randf_range(-0.3, 0.3)) * size, size * (0.75 + k * 0.12), (2.0 if big else 1.3) + k * 0.3, 0.0, Color("5a504b"), 1.5, 0.22 + k * 0.1)
		i.sorting_offset = -1.0


## Traînée lumineuse derrière un projectile, tourné vers -Z.
static func trail(k: Node3D, c: Color, long := 2.6, wide := 0.34, ragged := 0.0) -> void:
	var i := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(wide, long)
	i.mesh = q
	i.material_override = Rendu.matter("trait", {"tint": c, "ragged": ragged, "gain": 2.2})
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.position = Vector3(0, 0, long / 2 - 0.1)
	i.rotation.x = -PI / 2
	k.add_child(i)


## Halo doux autour d'un projectile.
static func halo(k: Node3D, c: Color, size: float) -> void:
	var i := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	i.mesh = q
	var s: StandardMaterial3D = _skin().duplicate()
	s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	s.albedo_color = Color(c.r * 1.5, c.g * 1.5, c.b * 1.5, 0.55)
	i.material_override = s
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.add_child(i)


## Poussière de lumière semée le long du vol ; elle reste en l'air derrière le tir.
static func shed(k: Node3D, c: Color, amount := 14, fall := -1.0, bit := 0.09) -> void:
	var n := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * bit
	q.material = _skin()
	n.mesh = q
	n.amount = amount
	n.lifetime = 0.45
	n.local_coords = false
	n.direction = Vector3.UP
	n.spread = 180.0
	n.initial_velocity_min = 0.2
	n.initial_velocity_max = 1.1
	n.gravity = Vector3(0, fall, 0)
	n.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	n.emission_sphere_radius = 0.09
	n.color = c
	var grow := Curve.new()
	grow.add_point(Vector2(0, 1.0))
	grow.add_point(Vector2(1, 0.0))
	n.scale_amount_min = 0.5
	n.scale_amount_max = 1.5
	n.scale_amount_curve = grow
	k.add_child(n)


## Mèche allumée : étincelles, et un filet de fumée qui reste derrière.
static func fuse(m: Node, k: Node3D) -> void:
	halo(k, Color("ff9a40"), 0.8)
	shed(k, Color("ffb04a"), 26, -3.0, 0.11)
	var t := Timer.new()
	t.wait_time = 0.045
	t.autostart = true
	t.timeout.connect(func(): puff(m, k.global_position + Vector3.UP * 0.2, randf_range(0.22, 0.34), 0.8, 0.0, Color("8a817c"), 1.2))
	k.add_child(t)
