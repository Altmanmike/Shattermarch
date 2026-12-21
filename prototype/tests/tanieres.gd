extends Node
## Cherche où poser la tanière d'une carte : près du milieu, loin des voies et des points, à distance voisine des deux bases.
## godot --headless --path . -- --server --port=24581 --tanieres[=carte,carte]

var m


func _ready() -> void:
	for f in DirAccess.get_files_at("res://cartes"):
		var id := f.get_basename()
		if f.ends_with(".json") and (m.args.tanieres == "" or id in m.args.tanieres.split(",")):
			m.load_map(id)
			await get_tree().physics_frame
			await get_tree().physics_frame
			find(id)
	get_tree().quit()


func find(id: String) -> void:
	var tool: Node = load("res://tests/cartes.gd").new()     # son quadrillage
	tool.m = m
	var d: Array = [tool.flood(m.map.bases[0]), tool.flood(m.map.bases[1])]
	var found := []
	for c in d[0]:
		if not d[1].has(c):
			continue
		var p := Vector3(c.x, 0, c.y)
		if not m.inside(p, 8.0) or m.map.points.any(func(b): return Vector2(b.pos.x - p.x, b.pos.z - p.z).length() < b.r + 8.0) or not far(p):
			continue
		var gap := absf(d[0][c] - d[1][c])
		found.append([p.length() + gap * 0.5, c, gap])
	found.sort_custom(func(a, b): return a[0] < b[0])
	var best := []
	for e in found:
		var p := Vector3(e[1].x, 0, e[1].y)
		if room(p) and best.all(func(b): return Vector2(b[1]).distance_to(Vector2(e[1])) > 8.0):
			best.append(e)
			if best.size() == 4:
				break
	print(id, "  ", best)
	tool.free()


func far(p: Vector3) -> bool:
	for l in m.map.lanes.map(func(v): return v.path) + m.map.patrols.map(func(v): return v.path + [v.path[0]]):
		for i in range(1, l.size()):
			if Geometry3D.get_closest_point_to_segment(p, l[i - 1], l[i]).distance_to(p) < 9.0:
				return false
	return not m.map.pools.any(func(q): return Vector2(q.x - p.x, q.z - p.z).length() < q.y + 6.0) and not m.map.lava.any(func(q): return Vector2(q.x - p.x, q.z - p.z).length() < q.y + 6.5) \
		and not m.map.water.any(func(r): return r.grow(6.0).has_point(Vector2(p.x, p.z))) and not m.map.geysers.any(func(q): return q.distance_to(p) < 9.0)


func room(p: Vector3) -> bool:
	for r in [0.0, 2.2, 4.4, 6.4]:
		for k in 12:
			if not m.is_free(p + Vector3(cos(TAU * k / 12), 0, sin(TAU * k / 12)) * r + Vector3.UP * 0.1):
				return false
	return true
