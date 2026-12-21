# Prompt Gemini 2026 : les dix tableaux de l'introduction

L'introduction du jeu raconte l'histoire de la Marche en dix tableaux, avec un texte sous chacun (bouton « L'histoire » à l'accueil ; elle se joue aussi d'elle-même au premier lancement). Pour l'instant, elle utilise les écrans de chargement : ces dix images la rendront vraiment à elle.

Comment s'en servir :

1. Ouvre une **nouvelle conversation** Gemini. Joins deux ou trois de tes meilleures fiches de héros et un ou deux écrans de chargement : l'introduction doit avoir l'air du même jeu.
2. Colle le cadre, puis fais l'image 1. Une fois qu'elle te plaît, **joins-la à chaque message suivant**.
3. Pour les tableaux 6, 7 et 8 (les héros), **joins aussi la fiche de chaque héros montré** : sans elle, Gemini les invente.
4. Une image par message. Télécharge en pleine taille, en PNG, sans capture d'écran.
5. Donne au fichier le nom indiqué et range tout dans `Téléchargements/images pour shattermarch/intro`. Je lance ensuite `images_source/intro.py`, qui recadre et pose les images dans le jeu.

Le bas de chaque image est couvert par le texte : garde-le calme et un peu sombre, sans visage ni détail important dans le quart inférieur.

## Le cadre (à coller en premier)

```text
Tu es directeur artistique sur Shattermarch, un jeu d'action fantasy en ligne vu à la troisième personne. Nous peignons les dix tableaux de son introduction, qui raconte l'histoire du monde. Je joins des images du jeu et des fiches de héros : reprends exactement leur finition et l'apparence des héros. Une image par message.

FORMAT
- 16:9, la plus grande taille possible.
- Composition de cinéma, avec un premier plan, un plan moyen et un lointain. Le sujet principal tient dans les deux tiers du haut.
- Le quart inférieur reste calme et plutôt sombre (sol, brume, ombre) : un texte s'y affichera.

STYLE
- Illustration de jeu haut de gamme, peinte à la main, lumière dramatique et douce, volumes sculptés, formes un peu exagérées. Même finition que les images jointes. Créations entièrement originales : aucun élément d'un jeu ou d'un film existant.
- Pas de contour noir, pas de bande dessinée, pas de photoréalisme.
- La brume est gris perle, jamais verte ni violette.

COULEURS D'ÉQUIPE
- Safran #F6B73C pour l'Aurore, turquoise #4CC3CF pour la Marée. Ne les utilise que pour ces deux camps.

Aucun texte, aucun logo, aucune signature, aucune bordure. Réponds seulement « prêt ».
```

## Les dix tableaux

### Image 1 : Avant la Brisure → `intro_marche.png`

```text
Tableau 1 de l'introduction : la Marche avant la Brisure, un royaume uni et prospère.
Vue large depuis une colline au lever du soleil : une grande route pavée serpente à travers des bocages, des villages aux toits de tuiles, des moulins, jusqu'à un port lointain plein de voiles. Au centre, sur un piton, une cité royale blanche coiffée d'une couronne de tours dorées. Bannières blanches et or (sans safran ni turquoise : les deux camps n'existent pas encore). Ciel clair, lumière dorée, aucune brume. Une impression de paix, presque trop parfaite.
```

### Image 2 : La Brisure → `intro_brisure.png`

```text
Tableau 2 de l'introduction : la nuit de la Brisure.
La même terre, la nuit : le sol se fend en trois immenses failles lumineuses qui partent de la cité royale. Les tours dorées s'effondrent, une couronne d'or tombe dans le gouffre central. Des colonnes de brume gris perle jaillissent des failles et noient déjà les vallées. Éclairs, ciel déchiré, lune pâle. Toute petite au premier plan, une famille de paysans regarde, de dos, sur un rocher. Dramatique mais pas gore.
```

### Image 3 : Trois continents → `intro_continents.png`

```text
Tableau 3 de l'introduction : les trois continents nés de la Brisure, vus de très haut, comme une carte vivante peinte.
Trois terres séparées par des failles remplies de mer et de brume. À gauche, Brisemarche la verte : bocages, villes et ports. En haut à droite, Givrombre : glaciers au nord, volcans et coulées de lave au sud, une plaine de tombes entre les deux. En bas, Solambre la dorée : dunes, jungle et cités de grès. Au centre de chacun, une tache de brume plus dense qui luit doucement. Vue d'oiseau légèrement inclinée, nuages au premier plan.
```

### Image 4 : Cœur-de-Brume → `intro_coeur.png`

```text
Tableau 4 de l'introduction : un Cœur-de-Brume.
Au fond d'une vallée noyée de brume gris perle, une ancienne cathédrale à moitié engloutie. En son centre, un cœur de cristal laiteux grand comme une maison bat lentement d'une lumière froide, entouré de chaînes brisées. Des silhouettes de créatures de brume (loups faits de fumée, aux yeux pâles) rôdent à la lisière. Tout au fond du cristal, à peine visible, l'éclat d'une couronne d'or. Atmosphère de mystère, lumière bleutée et argentée.
```

### Image 5 : L'Aurore et la Marée → `intro_factions.png`

```text
Tableau 5 de l'introduction : les deux camps face à face.
Une large vallée coupée par une rivière. À gauche, sur une crête au lever du soleil, l'armée de l'Aurore : tentes, bannières et étendards safran #F6B73C, un camp ordonné autour d'un trône vide sous un dais. À droite, sur la crête opposée dans la lumière bleutée du soir, l'armée de la Marée : bannières turquoise #4CC3CF, un camp libre et désordonné de navires tirés à terre et de tentes de toile. Au milieu, dans la vallée, un point à capturer : un cercle de pierre avec un drapeau blanc qui attend son camp. On ne voit pas les visages des soldats, seulement les deux camps.
```

### Image 6 : Rugmar, Sève et Orsane → `intro_heros1.png`

Joins les fiches de **Rugmar**, **Sève** et **Orsane**.

```text
Tableau 6 de l'introduction : trois héros de l'Aurore, exactement comme sur les fiches jointes (mêmes visages, tenues, armes et couleurs).
Sur les remparts d'un bastion au crépuscule : Rugmar au centre, debout comme une tour, son rempart de pierre rosée sur le dos, la herse à la main ; Sève à sa gauche, une main posée sur un soldat blessé, des lianes de lumière verte les relient ; Orsane à droite, accroupie sur un créneau, l'arbalète épaulée, son faucon qui s'envole de son bras. Plan large à hauteur d'homme, poses héroïques mais naturelles, chacun avec sa silhouette bien lisible. Tissus d'équipe safran.
```

### Image 7 : Vesk, Tobrec et Brannoc → `intro_heros2.png`

Joins les fiches de **Vesk**, **Tobrec** et **Brannoc**.

```text
Tableau 7 de l'introduction : trois héros de la Marée, exactement comme sur les fiches jointes (mêmes visages, tenues, armes et couleurs).
À l'entrée d'une vallée de brume gris perle : Vesk à moitié fondu dans la brume, ses deux lames-hameçons à la main ; Tobrec au premier plan, hilare, une bombe allumée posée sur sa paume, son barillet de bombes sur le dos ; Brannoc un peu en retrait, appuyé sur son bâton de berger, sa bête Souche (une souche d'arbre sur quatre pattes) à ses pieds. Des créatures de brume les regardent passer sans attaquer. Lumière froide du soir. Tissus d'équipe turquoise.
```

### Image 8 : Isaude, Quill, Hjarn et Rikka → `intro_heros3.png`

Joins les fiches d'**Isaude**, **Quill**, **Hjarn** et **Rikka**.

```text
Tableau 8 de l'introduction : quatre héros, exactement comme sur les fiches jointes (mêmes visages, tenues, armes et couleurs). Deux portent le safran #F6B73C (Isaude et Hjarn), deux le turquoise #4CC3CF (Quill et Rikka).
Une place de ville marchande en pleine bataille, de nuit, éclairée par des lanternes : Isaude couchée sur son échassier de guerre lancé au galop, la lance basse ; Hjarn qui plante sa hallebarde, le sol gèle autour de lui en glace blanche et lavande (jamais cyan) ; en face, Quill entouré de trois reflets de lui-même, son visage-miroir reflète la scène ; Rikka sur un étal renversé, sous son immense chapeau-boutique, des pièces de cuivre rouge qui volent (jamais dorées). Mouvement, diagonales, lisibilité de chaque silhouette.
```

### Image 9 : Point par point → `intro_bataille.png`

```text
Tableau 9 de l'introduction : la bataille pour un point.
Vue en plongée sur un point de capture : un grand cercle pavé au sommet d'une colline, un totem de bois sculpté cerclé de cuivre au centre, un drapeau qui passe du turquoise au safran. Tout autour, deux petites armées s'affrontent : soldats, mages et un lourd de chaque camp sur les chemins, des héros au cœur de la mêlée, une explosion orangée, des tirs lumineux. Lumière d'après-midi, poussière dorée. L'image doit faire comprendre d'un coup d'œil qu'on se bat pour tenir ce cercle.
```

### Image 10 : La guerre commence → `intro_appel.png`

```text
Tableau 10 de l'introduction : l'appel.
Un héros seul, vu de dos, debout au bord d'une falaise à l'aube, sa cape à moitié safran et à moitié turquoise (le joueur n'a pas encore choisi son camp). Devant lui, tout le continent de Brisemarche s'étend jusqu'à l'horizon : bastions, villages, chemins, vallées pleines de brume, et au loin la lueur du Cœur-de-Brume. Grand ciel lumineux, rayons de soleil, sentiment d'aventure et de promesse. C'est la dernière image avant le jeu : elle doit donner envie de commencer.
```

## Ce que je fais quand tu as les images

Dépose-les dans `Téléchargements/images pour shattermarch/intro` et dis-le-moi. Je les recadre, les pose dans le jeu et vérifie que le texte reste lisible. S'il en manque, l'introduction garde ses images actuelles pour ces tableaux.
