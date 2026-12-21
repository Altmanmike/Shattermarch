extends RefCounted
## Explications complètes des héros pour le menu. Les chiffres viennent du code : à corriger ici si l'équilibrage change.
## passive : [nom, texte] ; skills : un texte par compétence, dans l'ordre de data.gd.

const T := {
	"rugmar": {"passive": ["Pierre contre pierre", "À moins de 6 m d'un mur de son équipe, Rugmar subit 15 % de dégâts en moins."], "skills": [
		"Dresse devant toi un mur de 8 m de long et 3 m de haut, pendant 12 s. Il bloque les tirs et le passage. Les ennemis peuvent le détruire.",
		"Fonce tout droit. Le premier ennemi touché prend 90 dégâts et part en arrière. S'il heurte un mur, il est étourdi 1 s.",
		"Plante un grand bouclier pendant 5 s. Il arrête les tirs ennemis, mais ni les personnages ni les coups au corps à corps.",
		"Douze murs sortent de terre en cercle autour de toi, pendant 8 s. Tous ceux qui sont dedans y restent, alliés compris."]},
	"seve": {"passive": ["Sève en trop", "Les soins que la cible ne peut plus recevoir deviennent un bouclier, jusqu'à 250 points."], "skills": [
		"Relie les deux alliés que tu vises, ou un allié et toi, pendant 6 s. Ils partagent les dégâts, et chacun profite de la moitié des soins de l'autre.",
		"Fait pousser des racines au sol, pendant 6 s. Les alliés y récupèrent 45 vie par seconde, les ennemis y sont ralentis.",
		"Ramène aussitôt à côté de toi l'allié visé, jusqu'à 22 m. Parfait pour sauver quelqu'un.",
		"Pendant 5 s, les alliés qui étaient à moins de 20 m de toi au lancer ne peuvent pas descendre sous 1 point de vie."]},
	"orsane": {"passive": ["Souffle retenu", "Immobile depuis 1 s, ses tirs portent 60 % plus loin : 67 m au lieu de 42."], "skills": [
		"Envoie le faucon sur la zone visée. Les ennemis à moins de 24 m sont révélés 6 s, et les reflets et le masque de Quill sont dissipés.",
		"Tire un câble sur un mur ou un rocher, jusqu'à 28 m, et te hisse jusqu'à lui.",
		"Pose un piège qui dure 45 s. Le premier ennemi qui marche dessus est immobilisé 1,8 s, prend 40 dégâts et est révélé.",
		"Vise 0,7 s puis tire un carreau énorme : 300 dégâts à tous les ennemis sur la ligne, même derrière les murs."]},
	"vesk": {"passive": ["Né dans la brume", "La brume soigne Vesk de 18 vie par seconde, et ne l'étouffe jamais."], "skills": [
		"Laisse ton ombre sur place pendant 8 s. Appuie encore pour reprendre sa place, d'où que tu sois.",
		"Lâche un nuage de brume pendant 6 s. On y est caché de loin, toi comme les autres.",
		"Bondit sur un ennemi à moins de 7 m : 85 dégâts et silence 1 s. Dans le dos, les dégâts sont doublés.",
		"Bondit sur les ennemis les plus faibles à moins de 18 m, jusqu'à trois : 130 dégâts chacun. Chaque élimination ajoute une cible."]},
	"tobrec": {"passive": ["Encore une !", "Chaque mur ennemi détruit recharge aussitôt la Bombe, et avance le Mortier de 6 s."], "skills": [
		"Creuse un passage d'environ 16 m pendant 12 s. Toute ton équipe peut l'emprunter, dans les deux sens, même sous un mur.",
		"Pose un mortier pendant 20 s. Tout allié placé à côté peut tirer avec le clic : 120 dégâts en zone, jusqu'à 45 m.",
		"Colle une bombe sur un ennemi ou un mur proche. Elle explose après 2 s : 170 dégâts, et trois fois plus contre les murs.",
		"Lance une foreuse qui avance tout droit : 200 dégâts, projette les ennemis et détruit les murs ennemis sur sa route."]},
	"brannoc": {"passive": ["L'odeur du troupeau", "Les créatures de brume ignorent Brannoc et ses bêtes, sauf s'il les attaque. Sa bête Souche le suit, et revient 20 s après sa mort."], "skills": [
		"Souche bondit sur la cible visée, jusqu'à 24 m, la mord pour 55 dégâts et l'immobilise 1,5 s.",
		"Apprivoise pendant 40 s un creep ennemi ou une créature de brume sous la moitié de sa vie. Deux bêtes au maximum.",
		"Envoie Souche garder un endroit. Elle révèle les ennemis à moins de 10 m. Appuie encore pour la rappeler.",
		"Toutes tes bêtes enragent 10 s : plus rapides, 60 % de dégâts en plus, et leurs morsures les soignent."]},
	"isaude": {"passive": ["Élan", "Courir droit donne de l'élan, au maximum en 3 s : jusqu'à 40 % de vitesse en plus, et un prochain coup deux fois plus fort. Tourner le fait perdre."], "skills": [
		"Traverse les ennemis la lance en avant : 70 dégâts, et jusqu'à 180 avec tout ton élan.",
		"Un très grand saut, assez haut pour passer par-dessus les murs.",
		"Prend un allié proche en croupe pendant 6 s. Il continue à viser et à attaquer, et descend quand il veut en sautant.",
		"Pendant 8 s, élan au maximum : tu renverses les ennemis (110 dégâts), et les alliés proches courent plus vite."]},
	"quill": {"passive": ["Éclats", "Un ennemi qui brise un reflet est révélé pendant 3 s."], "skills": [
		"Envoie une copie de toi droit devant, pendant 10 s. Elle court, saute et tire, mais ne blesse personne.",
		"Prend l'apparence du dernier ennemi que tu as regardé, pendant 10 s. Les soldats aussi s'y trompent. Attaquer fait tomber le masque.",
		"Pose un faux mur, puis un faux mortier, puis un faux collet. Ils s'effacent quand un ennemi les touche.",
		"Deux reflets apparaissent à côté de chaque allié à moins de 15 m, pendant 8 s, et l'accompagnent."]},
	"hjarn": {"passive": ["Pied sûr", "Hjarn et les alliés à moins de 8 m ne glissent jamais sur la glace."], "skills": [
		"Gèle le sol visé pendant 8 s. Les ennemis y glissent sans pouvoir s'arrêter.",
		"Construit un pont de glace de 14 m pendant 12 s, assez haut pour passer par-dessus un mur. Il peut être détruit.",
		"Fige une zone de brume pendant 8 s : on n'y est plus caché. Les ennemis qui s'y trouvaient sont immobilisés 1 s.",
		"Pendant 8 s, les points à moins de 16 m ne peuvent plus changer de camp, et les compétences ennemies s'y rechargent deux fois moins vite."]},
	"rikka": {"passive": ["Doigts légers", "Chaque tir qui touche un héros lui vole 12 or, jusqu'à 750 par minute."], "skills": [
		"Pose une bourse piégée pendant 40 s. L'ennemi qui la ramasse gagne 75 or, mais il est révélé pendant 8 s.",
		"Endette l'ennemi visé pendant 8 s. S'il tombe, jusqu'à 375 or lui sont pris et partagés entre ses vainqueurs et toi.",
		"Ouvre une boutique pendant 10 s, n'importe où. Toute ton équipe peut y acheter.",
		"Pour 500 or, engage cinq soldats d'élite qui te suivent et se battent pendant 30 s."]},
}
