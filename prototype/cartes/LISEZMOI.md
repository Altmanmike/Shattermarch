# Cartes

Un fichier JSON par carte. Le nom du fichier est l'identifiant : `--carte=base` au lancement du serveur.
Les joueurs reçoivent la carte du serveur, ils n'ont rien à choisir. Positions en mètres, `[x, z]`, le centre est `[0, 0]`.

- `demi_taille` : du centre au bord. `bases` : équipe 0 (Aurore), puis équipe 1 (Marée).
- `resume` : une ou deux phrases courtes, affichées sur la carte dans le menu.
- `tours_base` : `false` si la carte habille elle-même ses bases.
- `ambiance` : `automne`, `neige`, `cendre`, `obsidienne` (cendre, mais pierre noire), `cote`, `ete`, `ble`, `marais`, `ardoise`, `canyon`, `nuit`, `desert`, `couchant`, `jungle`, `sources` ou `recif` (couleurs dans `TONES`, en haut de `scripts/world.gd`).
- `essai` : `true` pour cacher la carte du menu.
- `defenseur` : équipe qui possède le territoire au départ. `capture` : durée du compte à rebours, en secondes.
- `maree` (facultatif) : secondes d'eau `basse` puis `haute`, pour les obstacles `eau`.
- `points` : 1 à 4 points à capturer. `style` : `ruine`, `village`, `carriere`, `forge`, `chapelle`, `cour`, `cratere`, `quai` ou `phare` (pour ces deux-là, la voie passe du côté z négatif du quai, et z positif du phare).
  `nu` : sans décor. `etage` : hauteur du point s'il se prend à l'étage, avec `acces` (pied et haut de chaque escalier) ; `rayon` : 9 m sinon.
- `voies` : trajet des soldats, écrit dans le sens équipe 0 vers équipe 1. `lourd_toutes_les` : 2 = une vague sur deux.
- `patrouilles` : trajet en boucle des créatures de brume. Un seul point = elles restent sur place.
- `taniere` : `pos` et `angle` (où ils regardent). Une seule par carte, près du milieu, sans jumelle : Béhémoth, Rôdeur et Éclaireur y sont enterrés.
  Trouver une place : `godot --headless --path . -- --server --port=24581 --tanieres=<carte>` (`tests/tanieres.gd`).
- `brume` : zones rectangulaires où l'on se cache. `chemins` : terre battue, décor seulement.
- `obstacles` : `rocher`, `maison`, `tour`, `muret`, `bloc`, `bosquet`, `rempart`, `etang` (glace, décor), `lave` (brûle les héros, se saute), `bateau`, `caisses`, `eau` (canal qui ralentit à marée haute ; laisser un vide entre deux pour faire un pont). `"miroir": true` ajoute le jumeau à l'opposé.

Bâtiments de `scripts/kit.gd` : `donjon`, `manoir`, `guet`, `courtine`, `porterie`, `terrasse` (à étage, avec escaliers), `moulin`, `tente`,
`palissade`, `champ`, `tombes`, `mine`, `statue`, `arche`, `chariot`, `cloitre`, `aiguille`, `menhir`. `camp` : 0 ou 1, couleur des tentes.
`"abris": true` sur un `donjon` pose des murs et des piliers sur sa terrasse ; `"salle": "trone"` remplace la salle à manger par le trône et la forge, `"banquet"` par des tables de fête. `"decor": "mausolee"` sur une `terrasse` ajoute quatre tombeaux où s'abriter.
`interieur` d'un `manoir` : `maison`, `taverne`, `bibliotheque` ou `armurerie` (meubles dans `scripts/meubles.gd`).
Un bâtiment en miroir est tourné d'un demi-tour.

Solambre ajoute : `pyramide`, `riad` (maison à toit plat ; `escalier`, `dome`, `nu`), `passerelle` (d'un toit à l'autre), `caravanserail`, `galion`, `vasques`,
`colosse`, `tete`, `fromager`, `squelette`, `etal`, `pont` (planches, décor). Styles de point : `bivouac`, `obelisque`.

Terrains particuliers :
- `tempete` : secondes de `calme` puis de `souffle`. Pendant la tempête, on ne voit plus un ennemi à plus de 18 m.
- `bassin` (`rayon`) : on y patauge ; `"soin": true` en fait une source chaude qui soigne.
- `geyser` : propulse à 6 m. Le placer à 14,5 m du milieu d'un plateau de `vasques`.
- `dune` : vraie bosse, on monte dessus ; la garder à l'écart des voies.
- `eau` sans `maree` : une rivière, toujours pleine.

## Continents

`../continents.json` : les 3 continents de 6 territoires, et les voisins. Produit, avec les images, par `../../cartes_outils/continents.py`.
Règles dans `scripts/war.gd` : on attaque un voisin, le vainqueur garde l'initiative, tenir les six gagne le continent.
Serveur : `--continent=brisemarche`. L'état est gardé dans `user://guerre.json`.

Le sol naturel est plat : le relief vient des rochers et des collines, qu'on contourne.
Après une modification : `godot --headless --fixed-fps 60 --path . -- --server --port=24578 --cartes` vérifie toutes les cartes.

`base.json` : la carte de base. `fort.json` : Fort-Givre, forteresse enneigée à 4 points. `cratere.json` : Le Cratère, volcan à 1 point. `port.json` : Port-Saumure, port à 2 points où l'eau monte et descend. `arene.json` : l'ancienne carte, gardée pour les tests de compétences.
