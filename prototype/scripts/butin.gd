extends Node
## Butin : de temps en temps, un creep tué par un héros laisse un objet de la boutique au sol. Le premier héros qui passe dessus le prend.
## Les trois monstres de la tanière en lâchent bien plus souvent, et le Béhémoth un objet complet.

const D := preload("res://scripts/data.gd")
const Creep := preload("res://scripts/creep.gd")
const LIFE := 45.0            # secondes au sol avant de disparaître
const REACH := 1.8

var m
var loots := {}               # id -> {pos, item, t, node}
var next_id := 1


## Serveur : un creep vient de mourir sous les coups d'un héros.
func roll(p: Vector3, kind: int) -> void:
	if randf() >= float(D.LOOT.get(kind, 0.0)):
		return
	var item: String = D.ITEMS.keys().pick_random() if kind == Creep.BEHEMOTH else _component()
	var id := next_id
	next_id += 1
	loots[id] = {"pos": p, "item": item, "t": LIFE}
	shown.rpc(id, p, item)


func _component() -> String:
	var l: Array = D.COMPONENTS.keys()
	return l[randi() % l.size()]


func _physics_process(delta: float) -> void:
	if not m.server or not m.started or m.over:
		return
	for id in loots.keys():
		var l: Dictionary = loots[id]
		l.t -= delta
		if l.t <= 0.0:
			loots.erase(id)
			gone.rpc(id)
			continue
		for f in m.fighters:
			if f.dead or Vector2(f.global_position.x - l.pos.x, f.global_position.z - l.pos.z).length() > REACH or absf(f.global_position.y - l.pos.y) > 2.0:
				continue
			if _take(f, l.item):
				loots.erase(id)
				gone.rpc(id)
				break


## Dans le sac s'il y a de la place ; deux composants qui forment un objet s'assemblent tout seuls, sans le prix de la recette.
func _take(f, item: String) -> bool:
	if f.bag.has(item) and D.ITEMS.has(item):
		return false
	var next: Array = f.bag.duplicate()
	next.append(item)
	if next.size() > D.SLOTS:
		if f.peer > 0 and int(f.get_meta("full_told", 0)) + 4000 < Time.get_ticks_msec():
			f.set_meta("full_told", Time.get_ticks_msec())
			m.say.rpc_id(f.peer, "Sac plein : %s reste au sol" % _name(item), Color("ffb08a"))
		return false
	var before: float = f.max_hp()
	f.bag = next
	if not f.dead:
		f.hp += maxf(0.0, f.max_hp() - before)
	m.stats.loot += 1
	if f.peer > 0:
		m.say.rpc_id(f.peer, "Butin : %s" % _name(item), Color("ffe08a"), "or")
	return true


static func _name(item: String) -> String:
	return D.ITEMS[item].name if D.ITEMS.has(item) else D.COMPONENTS[item].name


# ============================== affichage =====================================
@rpc("authority", "call_local", "reliable")
func shown(id: int, p: Vector3, item: String) -> void:
	if m.server and not loots.has(id):
		return
	if m.headless:
		return
	var n := Node3D.new()
	n.position = Vector3(p.x, m.floor_at(p) + 0.05, p.z)
	m.add_child(n)
	var big := D.ITEMS.has(item)
	var tint := Color("ffd24a") if big else Color("7fe6ee")
	var ring := MeshInstance3D.new()          # cercle lumineux au sol
	var tor := TorusMesh.new()
	tor.inner_radius = 0.55
	tor.outer_radius = 0.72
	ring.mesh = tor
	ring.material_override = m.mat(tint, true)
	n.add_child(ring)
	var beam := MeshInstance3D.new()          # rai de lumière : on le voit de loin
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.06
	cyl.bottom_radius = 0.32
	cyl.height = 3.2
	beam.mesh = cyl
	beam.position.y = 1.6
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.albedo_color = Color(tint, 0.35)
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = glow
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(beam)
	var pic := Sprite3D.new()                 # l'icône de l'objet, qui flotte face à la caméra
	var f := "res://images/icones/%s.png" % item
	if ResourceLoader.exists(f):
		pic.texture = load(f)
	pic.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pic.pixel_size = (0.0042 if big else 0.0032)
	pic.position.y = 1.2
	pic.shaded = false
	n.add_child(pic)
	var frame := Sprite3D.new()
	n.add_child(frame)
	var light := OmniLight3D.new()
	light.light_color = tint
	light.light_energy = 1.4
	light.omni_range = 4.0
	light.position.y = 1.0
	n.add_child(light)
	var tw := n.create_tween().set_loops()
	tw.tween_property(pic, "position:y", 1.45, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(pic, "position:y", 1.2, 0.9).set_trans(Tween.TRANS_SINE)
	n.create_tween().set_loops().tween_property(ring, "rotation:y", TAU, 3.0).as_relative()
	m.sparks(n.position + Vector3.UP, tint, 0.9)
	loots[id] = {"pos": p, "item": item, "t": LIFE, "node": n}


@rpc("authority", "call_local", "reliable")
func gone(id: int) -> void:
	if m.server:
		return
	var l = loots.get(id)
	if l and is_instance_valid(l.get("node")):
		m.sparks(l.node.position + Vector3.UP, Color("ffe08a"), 0.7)
		if l.t > 0.3:
			preload("res://scripts/sfx.gd").at(m, "butin", l.node.position, -4.0)
		l.node.queue_free()
	loots.erase(id)
