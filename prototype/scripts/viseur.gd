extends RefCounted
## Les viseurs au choix du joueur (Réglages). Chaque trait a un liseré sombre : on le voit sur la neige comme dans le noir.

const KINDS := {"cercle": "Cercle", "point": "Point", "croix": "Croix", "croix_point": "Croix et point", "chevron": "Chevron", "losange": "Losange", "crochets": "Crochets", "anneau": "Anneau coupé"}
const COLORS := {"blanc": Color("ffffff"), "or": Color("ffc83c"), "turquoise": Color("5fe6f2"), "vert": Color("7dff6a"), "rouge": Color("ff5a4a"), "rose": Color("ff7ae0")}


static func draw(ci: CanvasItem, c: Vector2, kind: String, color: String, size := 1.0) -> void:
	var ink: Color = COLORS.get(color, Color.WHITE)
	for pass_ in 2:               # d'abord le liseré, puis le trait
		var k: Color = Color(0, 0, 0, 0.55) if pass_ == 0 else ink
		var w := (4.0 if pass_ == 0 else 2.0) * maxf(size, 0.8)
		var dot := func(r: float): ci.draw_circle(c, r * size + (1.2 if pass_ == 0 else 0.0), k, true, -1, true)
		match kind:
			"point":
				dot.call(3.4)
			"croix", "croix_point":
				for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
					ci.draw_line(c + d * 5.0 * size, c + d * 14.0 * size, k, w)
				if kind == "croix_point":
					dot.call(1.8)
			"chevron":
				ci.draw_polyline([c + Vector2(-10, 11) * size, c, c + Vector2(10, 11) * size], k, w, true)
			"losange":
				ci.draw_polyline([c + Vector2(0, -11) * size, c + Vector2(11, 0) * size, c + Vector2(0, 11) * size, c + Vector2(-11, 0) * size, c + Vector2(0, -11) * size], k, w, true)
				dot.call(1.8)
			"crochets":
				for s in [-1.0, 1.0]:
					ci.draw_polyline([c + Vector2(7 * s, -11) * size, c + Vector2(13 * s, -11) * size, c + Vector2(13 * s, 11) * size, c + Vector2(7 * s, 11) * size], k, w, true)
				dot.call(2.0)
			"anneau":
				for i in 4:
					ci.draw_arc(c, 12.0 * size, i * PI / 2 + 0.35, (i + 1) * PI / 2 - 0.35, 10, k, w, true)
				dot.call(1.8)
			_:
				ci.draw_arc(c, 11.0 * size, 0, TAU, 28, Color(k, k.a * 0.75), w * 0.8, true)
				dot.call(2.4)


## Bouton carré qui montre le viseur.
class Pick extends Button:
	var kind := ""
	var color := ""
	var size_ := 1.0

	func _draw() -> void:
		preload("res://scripts/viseur.gd").draw(self, size / 2.0, kind, color, size_)
