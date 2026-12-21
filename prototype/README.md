# Shattermarch, prototype Godot 4.6

Combat en réseau, de 10 contre 10 à 20 contre 20. Tous les héros sont joués par des humains.
Les seules IA sont les creeps : soldats, mages et lourds sur les voies, créatures de brume en patrouille.

Un camp attaque, l'autre défend. Tenir la majorité des points fait avancer le compte à rebours de capture ;
au bout, tout le territoire change de camp. Le défenseur le fait reculer en reprenant la majorité.

- `Jouer.bat` : ouvre le jeu. « Entraînement » permet d'essayer seul contre les creeps.
- `Serveur.bat` : serveur dédié, sans affichage. Le match part quand chaque équipe a 10 joueurs.
- Les autres joueurs installent Godot 4.6.3, copient ce dossier et entrent l'adresse IP du serveur.
- Port UDP 24565 : à autoriser dans le pare-feu, et à rediriger sur la box pour jouer par Internet.

Dix héros : Rugmar, Sève, Orsane, Vesk, Tobrec, Brannoc, Isaude, Quill, Hjarn et Rikka.

## Code

- `scripts/data.gd` : toutes les valeurs d'équilibrage (équipes, or, héros, objets, creeps)
- `scripts/match.gd` : serveur, réseau, bastions, or ; `fighter.gd` : héros ; `creep.gd` : seule IA (soldats, bêtes, reflets)
- `scripts/effects.gd` : objets posés par les compétences (racines, tunnel, mortier, foreuse…)
- `cartes/` : une carte par fichier JSON, mode d'emploi dans `cartes/LISEZMOI.md` ; `scripts/world.gd` les construit
- `menu.gd` : menus (accueil, jouer, héros, réglages, aide, pause) ; `stage.gd` : héros présenté en 3D ; `ui.gd` : style commun
- `rendu.gd` + dossier `shaders/` : matières (pierre, bois, tuiles, sol), herbe, arbres, rochers ; tout le décor est fondu par zones de 26 m ; `eclats.gd` : explosions, ondes, cercles au sol
- `kit.gd` : bâtiments, dont ceux à étage ; `war.gd` : règles des continents ; `continent.gd` : leur carte (menu et fin de bataille)
- `tests/guerre.gd` (`--guerre --batailles=1`) : règles des continents ; `tests/guerre.sh 10 3 12` : batailles enchaînées ; `tests/heberge.sh` : la même chose en hébergeant comme depuis le menu
- `sfx.gd` : sons et musique. Bruitages : `../sons/bruitages.py [nom…]` ; musique : `../sons/musique.py [menu|match]` (ffmpeg). Tout est calculé, sans enregistrement. Pour remplacer un son, garder son nom : `rugmar_0.wav` = première compétence de Rugmar, `choc_v1.wav`, `choc_v2.wav`… = variantes tirées au hasard
- `settings.gd` : touches et graphismes, gardés dans `user://reglages.cfg`
- `skill_text.gd` : explications des compétences (à corriger quand l'équilibrage change) ; `icons.gd` : leurs icônes, dessinées par le code
- `shop.gd` : la boutique (essai : serveur avec `--min=1 --or=5600`, client avec `--shots=dossier --achats`) ; icônes des objets dans `icons.gd`
- `hud.gd` : interface en match ; `player.gd` : clavier et souris
- `tests/charge.sh 20 250` : match de test à 20 connexions. `tests/drone.gd` remplace les mains
  des joueurs pour ce test uniquement ; le jeu ne s'en sert jamais.
- `scripts/wave2.gd` : compétences de Brannoc, Isaude, Quill, Hjarn et Rikka ; `bodies.gd` : silhouettes
- `scripts/model.gd` : modèles 3D animés des dix héros ; `creep_model.gd` : ceux des creeps, de Souche et de la monture d'Isaude (`models/`, préparés dans `../modeles`)
- `tests/vues.tscn -- --carte=base --monstres` : photos de la tanière ; réglages des trois monstres dans `data.gd` (`BEHEMOTH`, `RODEUR`, `ECLAIREUR`, `LAIR_…`)
- `images/matieres/` : textures peintes (pierre, bois, tuiles, pavés, roche, herbe, terre) et leur relief, préparées par `../textures_source/matieres.py` ; `rendu.gd` les teinte aux couleurs de chaque carte. `models/decor_*.glb` (16 pièces ; teintes dans `PIECES` de `rendu.gd`) : `../modeles/decor.py`, posés par `rendu.gd` (`piece`) et `kit.gd`
- `images/icones/` : icônes peintes des objets et des compétences, découpées par `../images_source/icones.py` (y déposer `ic_<héros>.png`) ; sans image, `icons.gd` garde son dessin simple
- Apparence (Réglages) : 4 styles de menus dans `LOOKS` de `ui.gd` (Enluminure par défaut ; `--menus=braise` pour un essai) et 3 interfaces de match dans `hud.gd` (`--interface=commandement`)
- `butin.gd` : objets laissés par les creeps (chances dans `LOOT` de `data.gd`) ; `tests/vues.tscn -- --butin` ou `--faucon` (le faucon d'Orsane en vol, fait par `../modeles/faucon_vol.py`)
- `images/ecrans`, `signes`, `cadres`, `continents/*_peint.png` : images peintes, préparées par `../images_source/ecrans.py`. Écran de chargement d'une carte : déposer `charge_<carte>.png` dans `../images_source/ecrans/`, relancer le script puis `--import` ; sans image, l'affiche la remplace
- `tests/cartes.gd` (`--cartes`) : vérifie toutes les cartes ; `tests/capture.gd` (`--capture`) : la règle du territoire
- `tests/menus.tscn` : photos des menus ; avec `--portraits`, refait `images/portraits` (à lancer après un nouveau modèle, puis `--import`)
- `tests/effets.tscn` : photos des effets de combat (`--write-movie` pour les voir image par image)
- `tests/modeles.tscn` : aperçu des modèles ; `tests/vues.tscn` : photos de la carte et des creeps ; `--interieurs` photographie les bâtiments de dedans
- `tests/skills.gd` (`--skills`) : vérifie Sève, Orsane et Tobrec ; `tests/skills2.gd` (`--skills=2`) : les cinq autres.

## Effets des armes
`scripts/eclats.gd` et les shaders `boule` (feu, fumée), `trait` (traînées, étincelles), `impact`, `brulure` (trace au sol), `coup` (sillage des armes de mêlée). Couleur du tir de chaque héros : `MISSILE` dans `match.gd` ; sillages : `SLASH` dans `model.gd`.
Photos : `godot --path . res://tests/armes.tscn -- --carte=chateau --dossier=shots/armes` (affiche aussi le coût pour la carte graphique).

## Animations
Marche, course et attaque viennent de Meshy. `scripts/posture.gd` ajoute le reste par-dessus : pas de côté, recul, saut, réception, choc, et les gestes des 40 compétences décrits dans `scripts/gestes.gd` (poses en degrés, faciles à retoucher). La mort est posée par `_corpse` dans `match.gd`.
Photos : `godot --fixed-fps 30 --path . res://tests/gestes.tscn -- dossier rugmar vesk`.

## Objets modelés ici
`../modeles/objets.py [nom…]` (Blender) fabrique `models/obj_*.glb` : mortier, foreuse, bourse, collet, tunnel, racines, glace, mur, tirs, étendards, lanternes, puits… Posés par `thing` dans `rendu.gd`, shader `objet`. `ways_dress` habille les chemins ; les fanions prennent la couleur du point le plus proche. `vitesse.gd` mesure la vitesse des personnages, quelle que soit la cadence de l'écran.
Photos : `godot --path . res://tests/objets.tscn -- --carte=chateau --dossier=shots/objets` (`--chemins` : seulement les chemins).

## Introduction
`scripts/intro.gd` : l'histoire en dix tableaux (bouton « L'histoire » à l'accueil, jouée seule au premier lancement ; `intro_vue` dans les réglages). Images : `images/intro/intro_<nom>.jpg`, posées par `../images_source/intro.py` ; prompts dans `../concept/prompt-gemini-intro-2026.md`. Photos : `godot --path . res://tests/intro.tscn -- dossier`.
Décors des points modelés : phare, clocher, obélisque, tentes, feu, cristal, colonnes (`../modeles/objets.py`) ; `tests/points.tscn -- --carte=port` les photographie.
