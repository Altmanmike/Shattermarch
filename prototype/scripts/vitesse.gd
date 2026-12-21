extends RefCounted
## Vitesse d'un personnage vu à l'écran. Il n'avance que 60 fois par seconde, alors que l'écran peut afficher 320 images :
## on mesure donc le chemin fait sur au moins un vingtième de seconde, jamais d'une image à l'autre.
const FENETRE := 0.05
var last := Vector3.ZERO
var time := 0.0
var goal := Vector3.ZERO      # dernière mesure
var now := Vector3.ZERO       # la même, adoucie


func feed(p: Vector3, delta: float) -> void:
	time += delta
	if time >= FENETRE:
		var v := (p - last) / time
		if v.length() < 40.0:    # au-delà, c'est une téléportation
			goal = v
		last = p
		time = 0.0
	now = now.lerp(goal, minf(1.0, delta * 14.0))
