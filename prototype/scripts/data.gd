extends RefCounted
## Toutes les valeurs d'équilibrage du prototype sont ici.

const PORT := 24565
const PATIENCE := 30000       # millisecondes sans réponse avant de croire un joueur parti
const MIN_TEAM := 10          # joueurs humains requis par équipe pour lancer un match
const MAX_TEAM := 20

const TEAM_NAME := ["Aurore", "Marée", "Brume"]
const TEAM_COLOR := [Color("f6b73c"), Color("4cc3cf"), Color("b9d4d2")]

# Territoire : l'attaquant qui tient la majorité des points fait avancer le compte à rebours
# (durée dans le fichier de la carte) ; le défenseur qui la reprend le fait reculer.
const ALL_POINTS := 1.5       # vitesse du compte à rebours quand l'attaquant tient tous les points
const TAKE_BACK := 2.0        # vitesse à laquelle le défenseur le fait reculer
const TIME_LIMIT := 900.0     # au bout de ce temps, le défenseur garde le territoire (sauf capture en cours)
const MAP := "base"
const RESPAWN := 8.0
const VOTE := 22.0             # entre deux batailles d'un continent, le temps de voter
const WADE := 0.62            # vitesse dans le canal à marée haute (Port-Saumure)
const GEYSER_R := 1.8
const GEYSER_LIFT := 16.5     # vitesse vers le haut : environ 6 m, de quoi atteindre un étage
const BATH := 35.0             # vie par seconde dans une source chaude
const STORM_SIGHT := 18.0      # distance à laquelle on voit un ennemi en pleine tempête de sable
const BASTION_R := 9.0
const FIGHT_R := 15.0
const LAVA := 90.0             # dégâts par seconde, pour les héros seulement
const MIST_AIR := 30.0        # secondes supportables dans la brume

const GOLD_SCALE := 2.5       # match court : l'or tombe plus vite que dans le concept
const GOLD_SEC := 2.0
const GOLD_KILL := 200.0
const GOLD_WIN := 150.0
const GOLD_LOSS := 60.0
const GOLD_BOUNTY := 50.0

# Les seules IA du jeu : soldats de voie (équipes 0 et 1) et créatures de brume (2)
const WAVE_EVERY := 25.0
const CREEP_CAP := 24         # par équipe
# « reach » : portée, « rate » : secondes entre deux coups, « wind » : élan avant le coup,
# « splash » : rayon touché autour de la cible, « siege » : multiplicateur contre les murs
const CREEP := {"hp": 260.0, "atk": 20.0, "speed": 4.2, "gold": 18.0, "sight": 10.0, "wind": 0.25}
const MAGE := {"hp": 170.0, "atk": 27.0, "speed": 4.2, "gold": 24.0, "sight": 13.0, "reach": 11.0, "rate": 1.7, "wind": 0.4}
const HEAVY := {"hp": 760.0, "atk": 46.0, "speed": 3.6, "gold": 45.0, "sight": 10.0, "reach": 2.8, "rate": 2.4, "wind": 0.65, "splash": 2.8, "siege": 3.0}
const BEAST := {"hp": 520.0, "atk": 38.0, "speed": 5.0, "gold": 45.0, "sight": 8.0}
const PATROL_PACE := 0.4      # part de sa vitesse qu'une créature utilise en patrouille
const BEAST_EVERY := 60.0
# Les trois monstres de soufre, enterrés dans une seule tanière par carte. Ils surgissent ensemble et n'attaquent que les héros.
const BEHEMOTH := {"name": "Béhémoth", "hp": 2600.0, "atk": 95.0, "speed": 4.6, "gold": 150.0, "sight": 16.0, "reach": 3.6, "rate": 2.6, "wind": 0.6, "splash": 3.6, "tall": 3.5, "deep": 2.75}
const RODEUR := {"name": "Rôdeur", "hp": 1100.0, "atk": 60.0, "speed": 7.2, "gold": 90.0, "sight": 16.0, "reach": 2.9, "rate": 1.0, "wind": 0.15, "tall": 2.2, "deep": 1.5}
const ECLAIREUR := {"name": "Éclaireur", "hp": 620.0, "atk": 42.0, "speed": 7.6, "gold": 70.0, "sight": 17.0, "reach": 12.0, "rate": 1.6, "wind": 0.3, "tall": 2.0, "deep": 1.5}
# Butin : chance qu'un creep tué par un héros laisse un objet de la boutique (soldat, bête, mage, lourd, puis les monstres de la tanière)
const LOOT := {0: 0.025, 1: 0.12, 5: 0.03, 6: 0.08, 7: 1.0, 8: 0.5, 9: 0.4}
const LAIR_EVERY := 180.0     # secondes avant leur retour, une fois les trois morts
const LAIR_WAKE := 8.5        # distance à laquelle un héros les réveille
const LAIR_LEASH := 22.0      # ils ne s'éloignent pas plus de leur tanière
# Créatures dirigées par un héros : Souche (Brannoc), reflet (Quill), soldat engagé (Rikka)
const PET := {"hp": 600.0, "atk": 34.0, "speed": 7.4, "gold": 25.0, "sight": 9.0}
const COPY := {"hp": 200.0, "atk": 0.0, "speed": 6.6, "gold": 0.0, "sight": 18.0}
const ELITE := {"hp": 420.0, "atk": 34.0, "speed": 6.0, "gold": 18.0, "sight": 11.0}
const CONTRACT := 500.0

# « shot » : attaque à distance (vitesse du projectile), « splash » : rayon d'explosion
# Type de chaque héros : nom, petit signe (images/signes), couleur, et ce qu'on attend de lui
const TYPES := {
	"tank": ["Tank", "bouclier", Color("8fb4e8"), "Encaisse les coups et tient les points."],
	"support": ["Support", "coeur", Color("8fd97c"), "Soigne et protège ses alliés."],
	"tireur": ["Tireur", "cible", Color("f6b73c"), "Inflige ses dégâts de loin."],
	"assassin": ["Assassin", "crane", Color("c890e8"), "Surgit, élimine une cible isolée et repart."],
	"combattant": ["Combattant", "epee", Color("f08a5a"), "Se bat au contact et poursuit l'ennemi."],
	"siege": ["Siège", "tour", Color("e06a5a"), "Détruit les murs et déloge les défenseurs."],
	"controle": ["Contrôle", "goutte", Color("7fd8e0"), "Trompe et gêne l'ennemi."],
}

const HEROES := {
	"rugmar": {"name": "Rugmar", "type": "tank", "role": "Rempart", "hp": 900.0, "atk": 62.0, "pow": 0.0, "armor": 28.0, "speed": 6.3,
		"rate": 0.85, "range": 3.4,
		"skills": [["Mur", 11.0, "mur de 8 m"], ["Charge", 9.0, "projette, étourdit"], ["Bouclier", 14.0, "arrête les tirs"], ["Arène", 55.0, "enferme tout le monde"]],
		"desc": "Encaisse et façonne le terrain. Résiste mieux près d'un mur allié."},
	"seve": {"name": "Sève", "type": "support", "role": "Lieuse", "hp": 680.0, "atk": 34.0, "pow": 0.0, "armor": 14.0, "speed": 6.5,
		"rate": 0.7, "range": 15.0, "shot": 34.0,
		"skills": [["Lien", 12.0, "deux alliés partagent"], ["Racines", 13.0, "soigne et ralentit"], ["Appel", 14.0, "ramène un allié"], ["Cercle", 60.0, "nul ne meurt, 5 s"]],
		"desc": "Soigne en reliant les alliés. Ses soins en excès deviennent un bouclier."},
	"orsane": {"name": "Orsane", "type": "tireur", "role": "Œil-long", "hp": 560.0, "atk": 70.0, "pow": 0.0, "armor": 8.0, "speed": 6.4,
		"rate": 1.1, "range": 42.0, "shot": 62.0,
		"skills": [["Faucon", 16.0, "révèle les ennemis"], ["Grappin", 12.0, "se hisse au loin"], ["Collet", 12.0, "piège au sol"], ["Carreau", 55.0, "traverse les murs"]],
		"desc": "Tue de très loin. Immobile une seconde, son tir porte plus loin."},
	"vesk": {"name": "Vesk", "type": "assassin", "role": "Passe-brume", "hp": 620.0, "atk": 40.0, "pow": 0.0, "armor": 10.0, "speed": 7.0,
		"rate": 0.55, "range": 17.0, "shot": 40.0,
		"skills": [["Ombre", 12.0, "échange de place"], ["Brume", 14.0, "se cache"], ["Frappe", 8.0, "double dans le dos"], ["Chasse", 50.0, "bondit sur trois"]],
		"desc": "Se cache et frappe dans le dos. La brume le soigne."},
	"tobrec": {"name": "Tobrec", "type": "siege", "role": "Artificier", "hp": 720.0, "atk": 46.0, "pow": 0.0, "armor": 18.0, "speed": 6.2,
		"rate": 1.0, "range": 20.0, "shot": 26.0, "splash": 2.6,
		"skills": [["Tunnel", 18.0, "passage de 16 m"], ["Mortier", 20.0, "tout allié y tire"], ["Bombe", 10.0, "collée, 2 s"], ["Foreuse", 60.0, "perce tout droit"]],
		"desc": "Perce les murs. Chaque mur détruit recharge ses bombes."},
	"brannoc": {"name": "Brannoc", "type": "combattant", "role": "Meneur", "wave2": true, "hp": 760.0, "atk": 48.0, "pow": 0.0, "armor": 18.0, "speed": 6.4,
		"rate": 0.85, "range": 3.6,
		"skills": [["Siffle", 10.0, "Souche saute et s'accroche"], ["Dresse", 12.0, "creep blessé, 40 s"], ["Sentinelle", 10.0, "Souche garde et révèle"], ["Meute", 55.0, "bêtes enragées, 10 s"]],
		"desc": "Se bat avec sa bête Souche. Les créatures de brume l'ignorent."},
	"isaude": {"name": "Isaude", "type": "combattant", "role": "Cavalière", "wave2": true, "hp": 700.0, "atk": 56.0, "pow": 0.0, "armor": 16.0, "speed": 6.5,
		"rate": 0.9, "range": 4.2,
		"skills": [["Percée", 10.0, "traverse, selon l'élan"], ["Bond", 9.0, "saute les murs"], ["En croupe", 14.0, "emporte un allié, 6 s"], ["Chevauchée", 55.0, "renverse tout, 8 s"]],
		"desc": "Courir droit donne de l'élan : plus de vitesse, puis un coup plus fort."},
	"quill": {"name": "Quill", "type": "controle", "role": "Faiseur de reflets", "wave2": true, "hp": 580.0, "atk": 38.0, "pow": 0.0, "armor": 10.0, "speed": 6.6,
		"rate": 0.6, "range": 18.0, "shot": 38.0,
		"skills": [["Reflet", 10.0, "envoie une copie de lui"], ["Masque", 16.0, "devient un ennemi, 10 s"], ["Leurre", 8.0, "faux mur, mortier, collet"], ["Galerie", 60.0, "deux reflets par allié"]],
		"desc": "Trompe l'ennemi. Briser un reflet révèle celui qui a frappé."},
	"hjarn": {"name": "Hjarn", "type": "tank", "role": "Garde-givre", "wave2": true, "hp": 840.0, "atk": 54.0, "pow": 0.0, "armor": 22.0, "speed": 6.1,
		"rate": 1.0, "range": 4.0,
		"skills": [["Nappe", 12.0, "sol gelé, on y glisse"], ["Pont", 16.0, "arche par-dessus les murs"], ["Gel", 14.0, "fige une zone de brume"], ["Grand hiver", 60.0, "bastion imprenable, 8 s"]],
		"desc": "Gèle le terrain. Ses alliés proches ne glissent jamais."},
	"rikka": {"name": "Rikka", "type": "tireur", "role": "Tire-or", "wave2": true, "hp": 600.0, "atk": 40.0, "pow": 0.0, "armor": 10.0, "speed": 6.7,
		"rate": 0.6, "range": 19.0, "shot": 42.0,
		"skills": [["Bourse", 10.0, "piège qui révèle"], ["Dette", 14.0, "prime sur une cible, 8 s"], ["Étal", 28.0, "boutique de 10 s"], ["Contrat", 60.0, "500 or : cinq soldats"]],
		"desc": "Chaque attaque vole de l'or à l'ennemi."},
}

const COMPONENTS := {
	"L": {"name": "Lame émoussée", "cost": 500, "stat": "atk", "val": 12.0, "txt": "+12 attaque"},
	"E": {"name": "Éclat de brume", "cost": 500, "stat": "pow", "val": 15.0, "txt": "+15 pouvoir"},
	"P": {"name": "Plaque rivetée", "cost": 500, "stat": "armor", "val": 10.0, "txt": "+10 armure"},
	"C": {"name": "Cœur d'ambre", "cost": 500, "stat": "hp", "val": 180.0, "txt": "+180 vie"},
	"F": {"name": "Plume de coursier", "cost": 400, "stat": "speed", "val": 0.35, "txt": "+5 % vitesse"},
}
const FEE := 1200
const ITEMS := {
	"LE": {"name": "Lame runique", "txt": "Après une compétence, l'attaque suivante fait +40 %."},
	"LP": {"name": "Brise-rempart", "txt": "+50 % de dégâts contre les murs."},
	"EF": {"name": "Pas-de-fumée", "txt": "Touche 1 (&) : téléportation de 8 m, 40 s de recharge."},
	"PC": {"name": "Cuirasse du géant", "txt": "Sous 30 % de vie, dégâts subis -25 %."},
}
const SLOTS := 6


## Prix restant d'un objet en tenant compte des composants déjà possédés.
static func price(id: String, bag: Array) -> int:
	if COMPONENTS.has(id):
		return COMPONENTS[id].cost
	var total := FEE
	for c in id:
		if not bag.has(c):
			total += COMPONENTS[c].cost
	return total
