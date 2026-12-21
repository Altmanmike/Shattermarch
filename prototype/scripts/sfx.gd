extends RefCounted
## Sons et musique. Les fichiers sont fabriqués par ../sons/bruitages.py et ../sons/musique.py. Rien ne se joue sur un serveur.
## Pour remplacer un son : même nom de fichier. « nom_v1.wav », « nom_v2.wav »… sont des variantes, tirées au hasard.

const MAX := 36               # sons en même temps
const QUIET := 0.05           # deux sons identiques plus rapprochés que ça n'en font qu'un
const AMBIANCES := {"neige": "vent", "obsidienne": "amb_braises", "cendre": "amb_braises", "cote": "amb_mer", "recif": "amb_mer", "nuit": "amb_nuit", "desert": "vent", "canyon": "vent",
	"couchant": "amb_nuit", "marais": "amb_nuit"}      # les autres : oiseaux
static var bank := {}
static var last := {}
static var live := 0
static var air: AudioStreamPlayer
static var air_name := ""
static var tunes := {}        # lecteurs de musique, par morceau
static var heat := 0.0        # ardeur du combat, de 0 à 1
static var playing := ""


## Pistes de mixage : musique et sons ont chacun leur réglage, un limiteur évite que tout sature dans la mêlée.
static func _buses() -> void:
	if AudioServer.get_bus_index("Musique") >= 0:
		return
	for n in ["Musique", "Sons"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, n)
		AudioServer.set_bus_send(i, "Master")
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, lim)


static func _file(n: String) -> AudioStream:
	for e in [".ogg", ".wav"]:
		if ResourceLoader.exists("res://sons/" + n + e):
			return load("res://sons/" + n + e)
	return null


static func _sound(n: String) -> AudioStream:
	if not bank.has(n):
		var l := []
		var one := _file(n)
		if one:
			l.append(one)
		var k := 1
		while true:
			var s := _file("%s_v%d" % [n, k])
			if s == null:
				break
			l.append(s)
			k += 1
		bank[n] = l
	return null if bank[n].is_empty() else bank[n].pick_random()


static func _ready_for(n: String) -> bool:
	if DisplayServer.get_name() == "headless" or live >= MAX:
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if now - last.get(n, -1.0) < QUIET:
		return false
	last[n] = now
	return true


## Son placé dans le monde.
static func at(m: Node, n: String, p: Vector3, db := 0.0, pitch := 1.0, far := 75.0) -> void:
	if not m.is_inside_tree() or not _ready_for(n):
		return
	var s := AudioStreamPlayer3D.new()
	s.stream = _sound(n)
	if s.stream == null:
		s.free()
		return
	s.bus = "Sons"
	s.volume_db = db
	s.pitch_scale = pitch * randf_range(0.95, 1.05)
	s.unit_size = 9.0
	s.max_distance = far
	s.attenuation_filter_cutoff_hz = 7000.0
	m.add_child(s)
	s.global_position = p
	_run(s)


## Son de l'interface, entendu partout pareil.
static func ui(m: Node, n: String, db := 0.0, pitch := 1.0) -> void:
	if not m.is_inside_tree() or not _ready_for(n):
		return
	var s := AudioStreamPlayer.new()
	s.stream = _sound(n)
	if s.stream == null:
		s.free()
		return
	s.bus = "Sons"
	s.volume_db = db
	s.pitch_scale = pitch
	m.get_tree().root.add_child(s)
	_run(s)


static func _run(s: Node) -> void:
	live += 1
	s.tree_exiting.connect(func(): live -= 1)
	s.finished.connect(s.queue_free)
	s.play()


## Fond sonore de la carte : oiseaux, mer, vent, nuit ou braises. Il change quand la carte change.
static func ambience(m: Node, tone := "") -> void:
	if DisplayServer.get_name() == "headless":
		return
	_buses()
	var n: String = "vent" if tone == "" else AMBIANCES.get(tone, "amb_oiseaux")
	if n == air_name and is_instance_valid(air):
		return
	air_name = n
	if is_instance_valid(air):
		air.queue_free()
	var loop: AudioStreamWAV = _sound(n).duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	air = AudioStreamPlayer.new()
	air.stream = loop
	air.bus = "Sons"
	air.volume_db = -13.0
	air.autoplay = true
	m.get_tree().root.add_child.call_deferred(air)


## Musique, appelée à chaque image : « menu », « match » ou rien. En match, deux couches jouent ensemble et la seconde monte avec « heat ».
static func music(m: Node, what: String, delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_buses()
	heat = move_toward(heat, 0.0, delta * 0.09)
	if what != playing:
		playing = what
		var start := []
		for n in {"menu": ["mus_menu"], "match": ["mus_calme", "mus_combat"]}.get(what, []):
			if not is_instance_valid(tunes.get(n)):
				var f := _file(n)
				if f == null:
					continue
				f.loop = true
				var s := AudioStreamPlayer.new()
				s.stream = f
				s.bus = "Musique"
				s.volume_db = -60.0
				m.get_tree().root.add_child(s)
				tunes[n] = s
			start.append(tunes[n])
		for s in start:               # ensemble, pour rester calés l'un sur l'autre
			s.play()
	var goal := {"mus_menu": 1.0 if what == "menu" else 0.0, "mus_calme": (1.0 - heat * 0.35) if what == "match" else 0.0, "mus_combat": smoothstep(0.15, 0.7, heat) if what == "match" else 0.0}
	for n in tunes:
		var s = tunes[n]
		if not is_instance_valid(s):
			continue
		var v := move_toward(db_to_linear(s.volume_db), goal[n], delta * (0.7 if goal[n] > 0.0 else 0.5))
		s.volume_db = linear_to_db(maxf(v, 0.001))
		if v <= 0.001 and what != "match" and n != "mus_menu" or v <= 0.001 and what != "menu" and n == "mus_menu":
			s.stop()


## Le combat s'échauffe : coup donné, reçu, explosion toute proche.
static func excite(k: float) -> void:
	heat = minf(1.0, heat + k)


static func volume(v: float, tunes_ := 1.0, sounds := 1.0) -> void:
	_buses()
	for k in [["Master", v], ["Musique", tunes_ * 0.8], ["Sons", sounds]]:
		var i := AudioServer.get_bus_index(k[0])
		AudioServer.set_bus_mute(i, k[1] <= 0.001)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(k[1], 0.001)))
