"""Arbre d'objets de Shattermarch : source unique pour la page, le PDF et plus tard le jeu.
Lancer ce fichier vérifie les recettes et écrit objets.json."""
import json, os
from collections import Counter

TYPES = {'arme': 'Arme', 'magie': 'Magie', 'armure': 'Armure', 'soutien': 'Soutien', 'mobilite': 'Mobilité', 'siege': 'Siège'}
SUB_FEE, TOP_FEE = 300, 600
STATS = {'atk': ('+{} attaque', 12), 'vit': ('+{} % vitesse d’attaque', 8), 'crit': ('+{} % coup critique', 6), 'pow': ('+{} pouvoir', 15),
         'cd': ('−{} % recharge', 10), 'port': ('+{} % portée des compétences', 10), 'arm': ('+{} armure', 10), 'ten': ('−{} % durée des contrôles subis', 10),
         'hp': ('+{} vie', 180), 'reg': ('+{} vie par seconde', 4), 'spd': ('+{} % vitesse', 5), 'mur': ('+{} % dégâts aux murs', 15)}

# code: nom, type, prix, statistique, apparence
C = {
 'lame': ('Lame émoussée', 'arme', 500, 'atk', 'épée courte ébréchée, garde de cuivre rouge'),
 'dent': ('Dent de loup', 'arme', 450, 'vit', 'croc ivoire serti de fil de cuivre'),
 'oeil': ('Œil de faucon', 'arme', 500, 'crit', 'lentille de cuivre rouge à pupille fendue'),
 'ecla': ('Éclat de brume', 'magie', 500, 'pow', 'cristal pâle d’où sort une vapeur'),
 'sabl': ('Sablier fêlé', 'magie', 600, 'cd', 'sablier de bronze au verre fendu'),
 'encr': ('Encre de lune', 'magie', 450, 'port', 'flacon noir, encre argentée'),
 'plaq': ('Plaque rivetée', 'armure', 500, 'arm', 'plaque de fer à quatre gros rivets'),
 'cuir': ('Cuir ciré', 'armure', 450, 'ten', 'rouleau de cuir brun, sangle croisée'),
 'coeu': ('Cœur d’ambre', 'soutien', 500, 'hp', 'ambre rouge sombre en forme de cœur, veine claire'),
 'herb': ('Herbe de rosée', 'soutien', 400, 'reg', 'bouquet vert tendre perlé d’eau'),
 'plum': ('Plume de coursier', 'mobilite', 400, 'spd', 'longue plume ivoire à pointe de métal'),
 'clou': ('Clou de sapeur', 'siege', 400, 'mur', 'énorme clou forgé à tête carrée'),
}
# code: nom, type, composants, effet, apparence
S = {
 'sabre': ('Sabre dentelé', 'arme', 'lame dent', 'Chaque quatrième attaque inflige 30 dégâts de plus.', 'lame courbe garnie de crocs'),
 'point': ('Pointe du guetteur', 'arme', 'lame oeil', 'Un coup critique révèle la cible 2 s.', 'fer de lance percé d’une lentille'),
 'arc': ('Arc de chasse', 'arme', 'dent oeil', 'Portée d’attaque +8 %.', 'arc court en corne, corde tendue'),
 'prism': ('Prisme voilé', 'magie', 'ecla encr', 'Les compétences ralentissent de 10 % pendant 1 s.', 'prisme rempli de brume tournante'),
 'grim': ('Grimoire écorné', 'magie', 'ecla sabl', 'Lancer une compétence réduit les autres recharges de 0,5 s.', 'petit livre usé, marque-page de verre'),
 'lant': ('Lanterne noire', 'magie', 'sabl encr', 'Voit les ennemis dans la brume jusqu’à 8 m.', 'lanterne sombre à flamme argentée'),
 'cuira': ('Cuirasse de garde', 'armure', 'plaq coeu', 'Près d’un allié, dégâts subis −4 %.', 'plastron simple, clou d’ambre au centre'),
 'gamb': ('Gambison clouté', 'armure', 'plaq cuir', 'Chaque attaque reçue fait 6 dégâts de moins.', 'veste matelassée couverte de rivets'),
 'pend': ('Pendule d’ambre', 'armure', 'coeu sabl', 'Chaque compétence lancée rend 25 vie.', 'pendule dont le poids est un ambre'),
 'gourd': ('Gourde bénite', 'soutien', 'coeu herb', 'Hors combat, la régénération est doublée.', 'gourde de cuir à bouchon d’ambre'),
 'bours': ('Bourse d’herbes', 'soutien', 'herb encr', 'Soins donnés +8 %.', 'sacoche ouverte débordant de feuilles'),
 'talis': ('Talisman tressé', 'soutien', 'herb cuir', 'Bouclier de 100 au début de chaque combat de bastion.', 'tresse de cuir et d’herbe nouée en rond'),
 'cape': ('Cape huilée', 'mobilite', 'plum cuir', 'Ralentissements subis −30 %.', 'cape courte luisante, agrafe en plume'),
 'botte': ('Bottes ferrées', 'mobilite', 'plum clou', 'Sur les voies, vitesse +8 %.', 'bottes à semelles cloutées'),
 'epero': ('Éperons vifs', 'mobilite', 'plum dent', 'Après une élimination ou une aide, vitesse +15 % pendant 3 s.', 'éperons en croc, ruban ivoire'),
 'mante': ('Mantelet', 'siege', 'plaq clou', 'Tes murs et structures ont 20 % de vie en plus.', 'panneau de bois bardé de fer'),
 'pioch': ('Pioche lourde', 'siege', 'lame clou', 'Détruire un mur rapporte 40 or.', 'pioche massive au manche brûlé'),
 'poudr': ('Poudre grise', 'siege', 'ecla oeil', 'Le premier coup sur un ennemi inflige 25 dégâts de plus.', 'tonnelet fendu, poudre qui scintille'),
}
# nom, type, sous-objet clé, choix 1, choix 2, effet, actif ?, apparence
T = [
 ('Lame runique', 'arme', 'sabre', 'grim', 'prism', 'Après une compétence, l’attaque suivante fait +40 %.', 0, 'épée aux runes de brume incandescentes'),
 ('Crocs de sangsue', 'arme', 'sabre', 'gourd', 'cuira', 'Les attaques rendent 12 % des dégâts en vie.', 0, 'deux dagues rouges jointes en mâchoire'),
 ('Métronome', 'arme', 'arc', 'grim', 'pend', 'Chaque coup réduit les recharges de 0,3 s.', 0, 'balancier armé d’une lame à chaque bout'),
 ('Faux du bourreau', 'arme', 'point', 'sabre', 'pioch', '+25 % de dégâts contre une cible sous 30 % de vie.', 0, 'grande faux noire, tranchant corail'),
 ('Arbalète jumelle', 'arme', 'arc', 'point', 'sabre', 'Toutes les trois attaques, un second coup part à 50 %.', 0, 'deux arcs superposés sur un même fût'),
 ('Épine de givre', 'arme', 'point', 'prism', 'cape', 'Les attaques ralentissent de 20 % pendant 1 s.', 0, 'estoc de glace à poignée d’écorce'),
 ('Orbe d’écho', 'magie', 'grim', 'prism', 'poudr', 'Toutes les 25 s, une compétence se répète à 35 %.', 0, 'sphère contenant une sphère identique'),
 ('Sceptre des marées', 'magie', 'prism', 'lant', 'gourd', 'Les zones de tes compétences sont 20 % plus larges.', 0, 'sceptre à vague figée en verre'),
 ('Masque muet', 'magie', 'lant', 'point', 'cape', 'Toutes les 20 s, une compétence impose 1 s de silence.', 0, 'masque lisse sans bouche, trois larmes d’argent'),
 ('Couronne d’orage', 'magie', 'poudr', 'arc', 'lant', 'Une compétence qui touche frappe deux ennemis proches à 30 %.', 0, 'couronne brisée reliée par des éclairs pâles'),
 ('Codex interdit', 'magie', 'grim', 'pend', 'lant', 'Recharge de l’ultime −25 %.', 0, 'livre enchaîné, œil fermé sur la couverture'),
 ('Cendre vive', 'magie', 'poudr', 'prism', 'sabre', 'Les compétences brûlent 2 % de la vie max par seconde, 3 s.', 0, 'urne ouverte, braises en suspension'),
 ('Cuirasse du géant', 'armure', 'cuira', 'gamb', 'pend', 'Sous 30 % de vie, dégâts subis −25 %.', 0, 'plastron épais, ambre battant au centre'),
 ('Égide de brume', 'armure', 'gamb', 'talis', 'lant', 'Bloque une compétence ennemie toutes les 20 s.', 0, 'bouclier rond dont le centre est de la brume'),
 ('Haubert d’épines', 'armure', 'gamb', 'sabre', 'point', 'Renvoie 15 % des dégâts d’attaque reçus.', 0, 'cotte de mailles hérissée de ronces de fer'),
 ('Braise du phénix', 'armure', 'pend', 'talis', 'gourd', 'Revient à 35 % de vie après une mort, toutes les 5 min.', 0, 'œuf de braise dans un nid de bronze'),
 ('Heaume du veilleur', 'armure', 'cuira', 'cape', 'talis', 'Premier étourdissement de chaque combat annulé.', 0, 'heaume ouvert, veilleuse allumée au front'),
 ('Cœur de montagne', 'armure', 'pend', 'mante', 'gamb', 'Immobile depuis 1 s : dégâts subis −20 %.', 0, 'roche fendue laissant voir un cœur de métal rouge en fusion'),
 ('Calice de sève', 'soutien', 'bours', 'gourd', 'prism', 'Soins et boucliers donnés +15 %.', 0, 'coupe de bois vivant pleine de sève claire'),
 ('Étendard de fer', 'soutien', 'mante', 'talis', 'cuira', 'Alliés proches : +20 armure pendant 5 s.', 1, 'petit étendard sur hampe de fer torsadé'),
 ('Cloche d’alarme', 'soutien', 'lant', 'talis', 'bours', 'Révèle les ennemis à 20 m pendant 4 s.', 1, 'cloche fêlée, onde argentée'),
 ('Chaîne du serment', 'soutien', 'talis', 'gourd', 'sabre', 'Tu prends 10 % des dégâts de l’allié le plus proche, vous gagnez +10 armure.', 0, 'deux bracelets liés par une chaîne'),
 ('Encens des braves', 'soutien', 'bours', 'grim', 'talis', 'Quand un allié proche tombe, tes recharges baissent de 3 s.', 0, 'encensoir de cuivre, fumée en spirale'),
 ('Fiole partagée', 'soutien', 'gourd', 'cape', 'epero', 'Rend 200 vie à toi et à l’allié proche le plus blessé.', 1, 'fiole double à deux goulots'),
 ('Pas-de-fumée', 'mobilite', 'cape', 'prism', 'grim', 'Téléportation de 8 m.', 1, 'bottes légères qui laissent une traînée de fumée'),
 ('Harnais de siège', 'mobilite', 'botte', 'gamb', 'mante', 'Insensible aux ralentissements pendant 3 s.', 1, 'harnais de cuir à boucles de fer'),
 ('Cor de ralliement', 'mobilite', 'botte', 'bours', 'talis', 'Alliés proches : vitesse +20 % pendant 4 s.', 1, 'cor courbe cerclé de bronze'),
 ('Ailes de vigie', 'mobilite', 'cape', 'arc', 'epero', 'Le planeur peut être rouvert en plein vol.', 0, 'ailes de toile repliées sur une armature'),
 ('Bottes du traqueur', 'mobilite', 'epero', 'sabre', 'point', 'Toucher un ennemi donne 20 % de vitesse pendant 2 s.', 0, 'bottes fines, crocs au talon'),
 ('Semelles de marée', 'mobilite', 'epero', 'lant', 'botte', 'Dans la brume : vitesse +15 % et 15 s d’air en plus.', 0, 'sandales d’argent sur nappe de brume'),
 ('Brise-rempart', 'siege', 'pioch', 'mante', 'cuira', '+50 % de dégâts contre les murs.', 0, 'masse à tête de bélier en fer'),
 ('Tonneau du sapeur', 'siege', 'poudr', 'pioch', 'mante', 'Pose un tonneau qui explose : 250 dégâts, triplés sur les murs.', 1, 'tonneau cerclé, mèche allumée'),
 ('Truelle du bâtisseur', 'siege', 'mante', 'bours', 'gourd', 'Dresse un mur de 4 m pendant 10 s.', 1, 'truelle de cuivre rouge, mortier lumineux'),
 ('Grappin d’acier', 'siege', 'botte', 'pioch', 'arc', 'Se hisse vers un point à 15 m.', 1, 'grappin à trois griffes, corde enroulée'),
 ('Marteau tellurique', 'siege', 'pioch', 'gamb', 'pend', 'Toutes les 8 s, une attaque étourdit 0,5 s autour de la cible.', 0, 'marteau de roche fissurée, lueur intérieure'),
 ('Bannière de conquête', 'siege', 'mante', 'epero', 'point', 'Capture des bastions 20 % plus rapide, une seule par équipe.', 0, 'bannière déchirée sur hampe à pointe de cuivre rouge'),
]
BUILDS = [
 ('Rugmar', 'Muraille', ['Cuirasse du géant', 'Étendard de fer'], 'Harceleur', ['Marteau tellurique', 'Bottes du traqueur']),
 ('Sève', 'Guérisseuse', ['Calice de sève', 'Fiole partagée'], 'Gardienne', ['Chaîne du serment', 'Égide de brume']),
 ('Orsane', 'Tireuse', ['Arbalète jumelle', 'Faux du bourreau'], 'Éclaireuse', ['Ailes de vigie', 'Épine de givre']),
 ('Vesk', 'Assassin', ['Lame runique', 'Pas-de-fumée'], 'Fantôme', ['Semelles de marée', 'Masque muet']),
 ('Tobrec', 'Démolisseur', ['Brise-rempart', 'Tonneau du sapeur'], 'Incendiaire', ['Cendre vive', 'Sceptre des marées']),
 ('Brannoc', 'Chef de meute', ['Cor de ralliement', 'Métronome'], 'Traqueur', ['Faux du bourreau', 'Bottes du traqueur']),
 ('Isaude', 'Lancière', ['Harnais de siège', 'Faux du bourreau'], 'Convoyeuse', ['Étendard de fer', 'Cor de ralliement']),
 ('Quill', 'Trompeur', ['Masque muet', 'Pas-de-fumée'], 'Harceleur', ['Orbe d’écho', 'Lame runique']),
 ('Hjarn', 'Gardien', ['Cœur de montagne', 'Égide de brume'], 'Hiver', ['Sceptre des marées', 'Codex interdit']),
 ('Rikka', 'Voleuse', ['Arbalète jumelle', 'Bottes du traqueur'], 'Marchande', ['Bannière de conquête', 'Encens des braves']),
]

def sub_price(k): return sum(C[c][2] for c in S[k][2].split()) + SUB_FEE
def top_price(a, b): return sub_price(a) + sub_price(b) + TOP_FEE
def stats(subs):
    n = Counter(C[c][3] for k in subs for c in S[k][2].split())
    return ', '.join(STATS[s][0].format(STATS[s][1] * v) for s, v in n.items())

def check():
    pairs = [frozenset(v[2].split()) for v in S.values()]
    assert len(set(pairs)) == len(S), 'sous-objets en double'
    use = Counter(c for v in S.values() for c in v[2].split())
    assert all(use[c] == 3 for c in C), use
    tops = [frozenset((t[2], x)) for t in T for x in t[3:5]]
    dup = [tuple(p) for p, n in Counter(tops).items() if n > 1]
    assert not dup, dup
    assert all(len(p) == 2 for p in tops)
    used = Counter(k for p in tops for k in p)
    assert set(used) == set(S) and min(used.values()) >= 2, used
    assert Counter(t[1] for t in T) == Counter({k: 6 for k in TYPES})
    assert Counter(v[1] for v in S.values()) == Counter({k: 3 for k in TYPES})
    names = {t[0] for t in T}
    assert len(names) == len(T) and all(n in names for b in BUILDS for n in b[2] + b[4])
    pr = [top_price(t[2], x) for t in T for x in t[3:5]]
    return dict(composants=len(C), sous=len(S), grands=len(T), recettes=len(S) + len(tops), usages=dict(used),
                prix_sous=(min(map(sub_price, S)), max(map(sub_price, S))), prix_grands=(min(pr), max(pr), sum(pr) // len(pr)))

if __name__ == '__main__':
    print(check())
    data = {'types': TYPES, 'fees': [SUB_FEE, TOP_FEE], 'stats': STATS,
            'C': [[k, *v] for k, v in C.items()], 'S': [[k, v[0], v[1], v[2].split(), v[3], v[4]] for k, v in S.items()], 'T': [list(t) for t in T]}
    json.dump(data, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'objets.json'), 'w', encoding='utf8'), ensure_ascii=False, separators=(',', ':'))
