extends Node3D
## Tir (couteau, graine, carreau, bombe). Même trajectoire partout, mais seul le serveur inflige des dégâts.

var m
var src = null
var team := 0
var vel: Vector3
var left := 17.0
var dmg := 0.0
var splash := 0.0
var tone := Color("ffe2a8")


func _physics_process(delta: float) -> void:
	var a := global_position
	var b := a + vel * delta
	for s in m.shields:
		if s.team != team and a.distance_to(s.pos) < 3.6 and vel.dot(s.dir) < 0.0:
			m.burst(a, Color.WHITE, 0.4)
			m.stats.blocked += 1
			queue_free()
			return
	var best = null
	var hit_at := b
	var r: Dictionary = m.ray(a, b, 1 | 4)
	if r:
		hit_at = r.position
		if r.collider.has_method("hurt") and r.collider.team != team:
			best = r.collider
	for f in m.targets(team):
		var c: Vector3 = f.global_position + Vector3.UP * 1.1
		var p := Geometry3D.get_closest_point_to_segment(c, a, hit_at)
		if p.distance_to(c) < 0.95:
			best = f
			hit_at = p
	if best or r:
		if m.server and dmg > 0.0:          # le tir d'un reflet ne blesse pas
			if splash > 0.0:
				m.blast(src, hit_at, splash, dmg, 1.5)
			elif best:
				best.hurt(dmg, src)
				if src.hero == "rikka" and best.get("pseudo") != null:
					src.W.steal(src, best)
		m.burst(hit_at, tone, 0.4)
		if splash <= 0.0:
			m.Sfx.at(m, "metal" if best == null or best is StaticBody3D else ("eclair_impact" if src.hero in ["seve", "quill"] else "choc"), hit_at, -7.0)
		queue_free()
		return
	if m.server:
		m.effects.pop_fakes(b, team)
	left -= vel.length() * delta
	if left <= 0.0:
		if m.server and splash > 0.0 and dmg > 0.0:
			m.blast(src, b, splash, dmg, 1.5)
		queue_free()
		return
	global_position = b
