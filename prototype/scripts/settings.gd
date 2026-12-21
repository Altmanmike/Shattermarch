extends RefCounted
## Réglages du joueur : touches, souris, graphismes, derniers choix. Gardés dans user://reglages.cfg.

const FILE := "user://reglages.cfg"
## action : [nom affiché, touche physique par défaut] (positions d'un clavier QWERTY : W = Z en AZERTY)
const ACTIONS := {
	"avancer": ["Avancer", KEY_W], "reculer": ["Reculer", KEY_S], "gauche": ["Aller à gauche", KEY_A], "droite": ["Aller à droite", KEY_D],
	"sauter": ["Sauter", KEY_SPACE], "c0": ["Compétence 1", KEY_Q], "c1": ["Compétence 2", KEY_E], "c2": ["Compétence 3", KEY_R],
	"c3": ["Compétence ultime", KEY_F], "fumee": ["Pas-de-fumée (objet)", KEY_1], "boutique": ["Boutique", KEY_B], "fiche": ["Mes compétences", KEY_H],
	"scores": ["Scores (maintenir)", KEY_TAB],
}
const DEFAULTS := {"ecran": "droite", "plein_ecran": false, "vsync": true, "fps_max": 0, "echelle": 1.0, "ombres": 2, "lissage": 1, "ssao": true, "herbe": true,
	"fov": 72.0, "souris": 1.0, "inverser": false, "voir_fps": false, "intro_vue": false, "volume": 0.7, "musique": 0.6, "sons": 1.0, "menus": "enluminure", "interface": "combinee", "viseur": "cercle", "viseur_couleur": "blanc", "viseur_taille": 1.0,
	"pseudo": "Joueur", "ip": "127.0.0.1", "carte": "base", "heros": "rugmar"}
const PRESETS := {
	"Léger": {"echelle": 0.7, "ombres": 0, "lissage": 0, "ssao": false, "herbe": false},
	"Moyen": {"echelle": 0.85, "ombres": 1, "lissage": 1, "ssao": false, "herbe": true},
	"Beau": {"echelle": 1.0, "ombres": 2, "lissage": 1, "ssao": true, "herbe": true},
	"Maximum": {"echelle": 1.0, "ombres": 3, "lissage": 2, "ssao": true, "herbe": true},
}

static var keys := {}
static var opt := {}
static var placed := ""      # écran où la fenêtre a déjà été mise : ensuite, le joueur la déplace librement
static var keep := true       # faux pendant les tests : rien n'est lu ni écrit


static func start(use_file: bool) -> void:
	keep = use_file
	if not keys.is_empty():
		return
	opt = DEFAULTS.duplicate()
	for a in ACTIONS:
		keys[a] = ACTIONS[a][1]
	var f := ConfigFile.new()
	if not keep or f.load(FILE) != OK:
		return
	for a in keys:
		keys[a] = int(f.get_value("touches", a, keys[a]))
	for o in opt:
		var v = f.get_value("options", o, opt[o])
		if typeof(v) == typeof(opt[o]):
			opt[o] = v


static func save() -> void:
	if not keep:
		return
	var f := ConfigFile.new()
	for a in keys:
		f.set_value("touches", a, keys[a])
	for o in opt:
		f.set_value("options", o, opt[o])
	f.save(FILE)


## Nom de la touche tel qu'il est imprimé sur le clavier du joueur.
static func label(a: String) -> String:
	if keys[a] == KEY_SPACE:
		return "Espace"
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(keys[a])
	var k := DisplayServer.keyboard_get_keycode_from_physical(keys[a])
	var t := OS.get_keycode_string(k if k != KEY_NONE else keys[a])
	return "&" if t == "Ampersand" else t


static func down(a: String) -> bool:
	return Input.is_physical_key_pressed(keys[a])


## Change une touche ; si elle servait déjà, les deux actions échangent la leur.
static func bind(a: String, code: int) -> void:
	for b in keys:
		if keys[b] == code:
			keys[b] = keys[a]
	keys[a] = code
	save()


## Met la fenêtre au milieu de l'écran de gauche ou de droite. Sans effet avec un seul écran.
static func _to_screen(side: String) -> void:
	if DisplayServer.get_screen_count() < 2:
		return
	var best := 0
	for i in DisplayServer.get_screen_count():
		var x := DisplayServer.screen_get_position(i).x
		var y := DisplayServer.screen_get_position(best).x
		if (x > y) if side == "droite" else (x < y):
			best = i
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var area := DisplayServer.screen_get_usable_rect(best)
	var size := DisplayServer.window_get_size()
	DisplayServer.window_set_position(area.position + (area.size - size) / 2)


static func apply(m: Node) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if keep:
		if placed != opt.ecran:
			placed = opt.ecran
			_to_screen(opt.ecran)
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		if full != opt.plein_ecran:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if opt.plein_ecran else DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if opt.vsync else DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = opt.fps_max
	preload("res://scripts/sfx.gd").volume(opt.volume if keep else 0.0, opt.musique, opt.sons)
	var v: Viewport = m.get_viewport()
	v.scaling_3d_scale = opt.echelle
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][opt.lissage]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 8192][opt.ombres], true)
	if m.sun:
		m.sun.shadow_enabled = opt.ombres > 0
		m.env.ssao_enabled = opt.ssao
		m.env.glow_enabled = opt.echelle > 0.7
		for n in m.get_tree().get_nodes_in_group("herbe"):
			n.visible = opt.herbe
	if m.player and m.player.has_node("Commandes"):
		var c: Node = m.player.get_node("Commandes")
		if c.get("cam"):
			c.cam.fov = opt.fov
