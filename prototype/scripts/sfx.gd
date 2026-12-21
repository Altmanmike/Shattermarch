extends RefCounted
## Sons du jeu. Les fichiers sont fabriqués par ../sons/construire.py. Rien ne se joue sur un serveur.

const MAX := 28               # sons en même temps
const QUIET := 0.05           # deux sons identiques plus rapprochés que ça n'en font qu'un
static var bank := {}
static var last := {}
static var live := 0
static var wind: AudioStreamPlayer


static func _sound(n: String) -> AudioStream:
	if not bank.has(n):
		var f := "res://sons/%s.wav" % n
		bank[n] = load(f) if ResourceLoader.exists(f) else null
	return bank[n]


static func _ready_for(n: String) -> bool:
	if DisplayServer.get_name() == "headless" or live >= MAX or _sound(n) == null:
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if now - last.get(n, -1.0) < QUIET:
		return false
	last[n] = now
	return true


## Son placé dans le monde.
static func at(m: Node, n: String, p: Vector3, db := 0.0, pitch := 1.0) -> void:
	if not m.is_inside_tree() or not _ready_for(n):
		return
	var s := AudioStreamPlayer3D.new()
	s.stream = _sound(n)
	s.volume_db = db
	s.pitch_scale = pitch * randf_range(0.93, 1.07)
	s.unit_size = 9.0
	s.max_distance = 75.0
	m.add_child(s)
	s.global_position = p
	_run(s)


## Son de l'interface, entendu partout pareil.
static func ui(m: Node, n: String, db := 0.0, pitch := 1.0) -> void:
	if not m.is_inside_tree() or not _ready_for(n):
		return
	var s := AudioStreamPlayer.new()
	s.stream = _sound(n)
	s.volume_db = db
	s.pitch_scale = pitch
	m.get_tree().root.add_child(s)
	_run(s)


static func _run(s: Node) -> void:
	live += 1
	s.tree_exiting.connect(func(): live -= 1)
	s.finished.connect(s.queue_free)
	s.play()


## Vent en fond, une seule fois pour tout le jeu.
static func ambience(m: Node) -> void:
	if DisplayServer.get_name() == "headless" or is_instance_valid(wind) or _sound("vent") == null:
		return
	wind = AudioStreamPlayer.new()
	var loop: AudioStreamWAV = _sound("vent").duplicate()
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = int(loop.get_length() * loop.mix_rate)
	wind.stream = loop
	wind.volume_db = -14.0
	wind.autoplay = true
	m.get_tree().root.add_child.call_deferred(wind)


static func volume(v: float) -> void:
	AudioServer.set_bus_mute(0, v <= 0.001)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.001)))
