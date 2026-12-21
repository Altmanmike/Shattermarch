# Prompt Gemini 2026 : décors, textures, icônes et écrans

La suite de `prompt-gemini-2026.md` (héros, creeps et objets), avec le même style et les mêmes couleurs.

Comment s'en servir :

1. Ouvre une **nouvelle conversation** Gemini et joins deux ou trois de tes meilleures fiches de héros : les décors doivent avoir l'air du même jeu.
2. Colle le cadre, puis fais l'image 1. Une fois qu'elle te plaît, **joins-la à chaque message suivant**.
3. Une image par message. Télécharge en pleine taille, en PNG, sans capture d'écran.
4. Donne au fichier le nom indiqué, puis mets tout dans un zip dans tes Téléchargements.

Fais les images dans l'ordre : les premières changent le plus le jeu. Tu peux t'arrêter à la fin de n'importe quelle partie.

## Le cadre (à coller en premier)

```text
Tu es directeur artistique sur Shattermarch, un jeu d'action fantasy en ligne vu à la troisième personne. Les héros existent déjà : je te les joins. Nous créons maintenant les décors, les textures, les icônes et les écrans, une image par message. Garde ces règles pour toute la conversation.

STYLE
- Jeu 3D haut de gamme, textures peintes à la main, volumes sculptés par la lumière, formes un peu exagérées et de guingois. Même finition que les héros joints. Créations entièrement originales : aucun élément d'un jeu ou d'un film existant.
- Pas de contour noir, pas de bande dessinée, pas de photoréalisme, pas de low poly.
- Règle 70/30 : 70 % de surfaces calmes, 30 % de détails. Les décors sont toujours plus calmes et moins saturés que les héros, pour qu'on voie les joueurs.
- Matières : pierre usée, bois sombre, fer noirci, cuivre rouge, tuile, feutre épais, brume gris perle.

COULEURS D'ÉQUIPE
- Safran #F6B73C et turquoise #4CC3CF sont réservés aux deux équipes. Ne les utilise jamais ailleurs, sauf si je le demande.

Aucun texte, aucun logo, aucune signature, sauf si je le demande. Réponds seulement « prêt ».
```

## Partie 1 : le style des décors et les textures (9 images)

### Image 1 : planche de style des décors → `decor_style.png`

```text
Crée la planche de style des décors de Shattermarch, en 16:9.
Un coin de cour de château à hauteur d'homme : un mur de pierre avec son créneau, une porte en bois ferrée, un toit de tuiles, un tonneau, une charrette, un arbre, de l'herbe et un chemin de terre. Lumière chaude de fin d'après-midi, ombres douces et colorées, brume gris perle au fond.
Le but est de fixer la finition : grosses pierres aux bords usés, coups de pinceau visibles de près, grandes zones calmes.
```

**Textures.** Une matière par image. Je rendrai moi-même les bords raccordables s'il reste une couture. Colle ce prompt en remplaçant la dernière ligne :

```text
Crée une texture de jeu carrée, qui se répète sans couture dans les deux sens. Vue parfaitement de face, à plat, sans perspective, éclairage neutre et égal, aucune ombre portée, aucun objet, aucun bord, aucun détail unique qui se remarquerait en se répétant. Peinte à la main, dans le style de la planche jointe.
MATIÈRE : (une ligne du tableau)
```

| Image | Fichier | Matière |
|---|---|---|
| 2 | `tex_pierre_claire.png` | mur de château en grosses pierres beiges, joints sombres, bords usés, un peu de mousse |
| 3 | `tex_pierre_noire.png` | mur en blocs d'obsidienne et de basalte noir bleuté, cassures brillantes, sans rouge |
| 4 | `tex_bois.png` | planches de bois sombre usées, larges, clous en fer noirci |
| 5 | `tex_tuiles.png` | toit de tuiles en écailles, gris moyen neutre (je le recolore pour chaque carte) |
| 6 | `tex_paves.png` | sol de pavés irréguliers, gris moyen neutre, un peu de terre entre les pierres |
| 7 | `tex_herbe.png` | herbe courte vue de dessus, touffes douces, gris-vert moyen, sans fleurs |
| 8 | `tex_terre.png` | chemin de terre battue, petits cailloux, traces légères |
| 9 | `tex_roche.png` | falaise en grandes strates sculptées, gris moyen neutre |

## Partie 2 : les modèles 3D des décors (24 images)

Chaque image sert à fabriquer un modèle 3D dans Meshy, comme pour les héros. **Un seul objet par image.**

Je te demande surtout des morceaux, pas des bâtiments entiers : on entre dans le château et les manoirs, et un modèle d'un seul bloc serait plein à l'intérieur. Je pose les morceaux sur les murs du jeu, sans toucher aux passages.

Colle ce prompt en remplaçant la dernière ligne :

```text
Crée l'image d'un seul élément de décor, prêt à être transformé en modèle 3D. Format carré, objet entier et centré, vue de trois quarts légèrement plongeante, fond gris clair uni, lumière neutre et douce, aucune ombre forte, aucun autre objet, aucun sol, aucun personnage. Silhouette simple et lisible de loin, formes épaisses, pas de pièce fine ni de partie transparente. Style de la planche jointe.
OBJET : (une ligne du tableau)
```

| Image | Fichier | Objet |
|---|---|---|
| 10 | `d_creneau.png` | un tronçon de parapet de château : muret épais et deux créneaux de pierre usée |
| 11 | `d_tourelle.png` | une tourelle carrée de donjon, pierre usée, toit pointu de tuiles un peu tordu |
| 12 | `d_tour_ronde.png` | une grosse tour ronde de rempart, plus large en bas, couronne crénelée |
| 13 | `d_porte.png` | un portail de château : arche de pierre seule, herse de fer relevée, ouverture vide |
| 14 | `d_fenetre.png` | une fenêtre médiévale, encadrement de pierre, petits carreaux de verre chaud éclairés |
| 15 | `d_cheminee.png` | une grande cheminée intérieure en pierre sculptée, foyer vide |
| 16 | `d_pilier.png` | un pilier carré de grande salle, base et chapiteau sculptés |
| 17 | `d_moulin.png` | un moulin à vent rond en pierre et en bois, toit pointu, SANS ses ailes |
| 18 | `d_ailes.png` | les quatre ailes du même moulin, seules, vues de face, toile et bois |
| 19 | `d_tente.png` | une tente de campagne en feutre épais blanc cassé, mât de bois, ouverture fermée |
| 20 | `d_chariot.png` | un chariot de bois à quatre roues chargé de foin |
| 21 | `d_statue.png` | une statue de guerrier anonyme en pierre fendue, appuyé sur son épée, sur un socle |
| 22 | `d_tombeau.png` | un tombeau de pierre avec un gisant couché, les mains sur son épée |
| 23 | `d_mine.png` | une entrée de mine : rocher, étais de bois, trou noir |
| 24 | `d_rocher.png` | un gros rocher en strates, sommet plat, un peu de mousse |
| 25 | `d_aiguille.png` | une aiguille d'obsidienne noire aux cassures nettes |
| 26 | `d_sapin.png` | un grand sapin stylisé, quatre étages de branches épaisses, feuillage en masses pleines |
| 27 | `d_arbre.png` | un arbre rond au tronc tordu, feuillage en grosses masses pleines |
| 28 | `d_arbre_mort.png` | un arbre calciné, tronc fendu, branches épaisses |
| 29 | `d_trone.png` | le Trône de Cendre : siège de pierre grise, dossier en éventail de lames |
| 30 | `d_forge.png` | une forge : foyer de pierre et grande hotte de fer noirci |
| 31 | `d_mobilier.png` | une longue table de banquet en bois épais avec ses deux bancs, sans rien dessus |
| 32 | `d_borne.png` | le totem d'un point à capturer : mât sculpté, socle de pierre, grand anneau de cuivre, sans drapeau |
| 33 | `d_boutique.png` | l'étal du marchand : comptoir, auvent de feutre, coffres et lanternes, sans marchand |

## Partie 3 : les icônes (12 images)

Aujourd'hui, toutes les icônes du jeu sont dessinées par le code avec des formes simples. Je découpe les planches moi-même.

### Image 34 : les composants et objets de la boutique → `ic_objets.png`

Ce sont les neuf objets vendus en ce moment dans le jeu.

```text
Crée une planche de 9 icônes de jeu, en grille de 3 par 3, format carré, cases égales séparées par une large marge, fond de chaque case bordeaux très sombre #2B1620. Chaque objet est peint à la main, vu de trois quarts, lumière venant du haut à gauche, remplit 80 % de sa case et se reconnaît à 40 pixels. Aucun texte, aucun cadre.
Ligne 1 : une vieille lame émoussée ; un éclat de cristal de brume gris perle ; une plaque d'armure rivetée.
Ligne 2 : un cœur d'ambre rouge ; une longue plume de coursier ; une lame gravée de runes lumineuses.
Ligne 3 : un marteau de siège qui casse une pierre ; une botte d'où sort de la fumée ; une énorme cuirasse de géant.
```

**Images 35 à 44 : les compétences des héros**, une planche de quatre par héros. Joins la fiche du héros, puis colle son bloc.

### Image 35 : Rugmar → `ic_rugmar.png`

```text
Crée une planche de 4 icônes de compétences, en grille de 2 par 2, format carré, cases égales séparées par une large marge, fond de chaque case très sombre et uni. Une seule action par icône, peinte à la main, grande forme claire sur fond foncé, lisible à 40 pixels, remplit 85 % de la case. Aucun texte, aucun cadre. Les quatre icônes forment une famille, en pierre rosée et bordeaux.
Haut gauche : un pan de mur qui surgit du sol. Haut droite : un bélier de pierre qui charge. Bas gauche : un grand bouclier en herse qui arrête des flèches. Bas droite : un cercle de remparts vu de haut.
```

### Image 36 : Sève → `ic_seve.png`

```text
Crée une planche de 4 icônes de compétences, en grille de 2 par 2, format carré, cases égales séparées par une large marge, fond de chaque case très sombre et uni. Une seule action par icône, peinte à la main, grande forme claire sur fond foncé, lisible à 40 pixels, remplit 85 % de la case. Aucun texte, aucun cadre. Les quatre icônes forment une famille, en vert feuille et bois clair.
Haut gauche : deux cœurs reliés par une liane. Haut droite : des racines qui soignent en sortant du sol. Bas gauche : une main de bois qui ramène quelqu'un. Bas droite : un cercle de ronces qui protège une flamme.
```

### Image 37 : Orsane → `ic_orsane.png`

```text
Crée une planche de 4 icônes de compétences, en grille de 2 par 2, format carré, cases égales séparées par une large marge, fond de chaque case très sombre et uni. Une seule action par icône, peinte à la main, grande forme claire sur fond foncé, lisible à 40 pixels, remplit 85 % de la case. Aucun texte, aucun cadre. Les quatre icônes forment une famille, en rouge carmin et gris plume.
Haut gauche : un faucon en piqué, œil perçant. Haut droite : un grappin et sa corde tendue. Bas gauche : un piège à mâchoires posé au sol. Bas droite : un énorme carreau d'arbalète qui traverse un mur.
```

### Image 38 : Vesk → `ic_vesk.png`

```text
Crée une planche de 4 icônes de compétences, en grille de 2 par 2, format carré, cases égales séparées par une large marge, fond de chaque case très sombre et uni. Une seule action par icône, peinte à la main, grande forme claire sur fond foncé, lisible à 40 pixels, remplit 85 % de la case. Aucun texte, aucun cadre. Les quatre icônes forment une famille, en bleu nuit et blanc os.
Haut gauche : une silhouette qui échange sa place avec son ombre. Haut droite : un masque qui disparaît dans la brume. Bas gauche : deux dagues courbes dans un dos. Bas droite : trois traînées de lame qui bondissent.
```

### Image 39 : Tobrec → `ic_tobrec.png`

```text
Crée une planche de 4 icônes de compétences, en grille de 2 par 2, format carré, cases égales séparées par une large marge, fond de chaque case très sombre et uni. Une seule action par icône, peinte à la main, grande forme claire sur fond foncé, lisible à 40 pixels, remplit 85 % de la case. Aucun texte, aucun cadre. Les quatre icônes forment une famille, en rouge brique et cuir.
Haut gauche : une galerie creusée sous terre. Haut droite : un mortier qui tire. Bas gauche : une bombe ronde collée à un mur, mèche allumée. Bas droite : une foreuse géante.
```

### Image 40 : Brannoc → `ic_brannoc.png`

```text
Crée une planche de 4 icônes de compétences, en grille de 2 par 2, format carré, cases égales séparées par une large marge, fond de chaque case très sombre et uni. Une seule action par icône, peinte à la main, grande forme claire sur fond foncé, lisible à 40 pixels, remplit 85 % de la case. Aucun texte, aucun cadre. Les quatre icônes forment une famille, en vert mousse et bois.
Haut gauche : un sifflet de bois et une bête qui bondit. Haut droite : une main posée sur la tête d'une bête. Bas gauche : une bête de garde aux yeux ouverts dans la nuit. Bas droite : une meute enragée.
```

### Image 41 : Isaude → `ic_isaude.png`

```text
Crée une planche de 4 icônes de compétences, en grille de 2 par 2, format carré, cases égales séparées par une large marge, fond de chaque case très sombre et uni. Une seule action par icône, peinte à la main, grande forme claire sur fond foncé, lisible à 40 pixels, remplit 85 % de la case. Aucun texte, aucun cadre. Les quatre icônes forment une famille, en bleu profond et blanc.
Haut gauche : une lance lancée au galop. Haut droite : une monture à plumes qui saute un mur. Bas gauche : deux cavaliers sur la même monture. Bas droite : une charge qui renverse tout.
```

### Image 42 : Quill → `ic_quill.png`

```text
Crée une planche de 4 icônes de compétences, en grille de 2 par 2, format carré, cases égales séparées par une large marge, fond de chaque case très sombre et uni. Une seule action par icône, peinte à la main, grande forme claire sur fond foncé, lisible à 40 pixels, remplit 85 % de la case. Aucun texte, aucun cadre. Les quatre icônes forment une famille, en violet et argent miroir.
Haut gauche : un visage et son reflet. Haut droite : un masque lisse sans visage. Bas gauche : un faux mur qui se fissure comme un miroir. Bas droite : une galerie de miroirs.
```

### Image 43 : Hjarn → `ic_hjarn.png`

```text
Crée une planche de 4 icônes de compétences, en grille de 2 par 2, format carré, cases égales séparées par une large marge, fond de chaque case très sombre et uni. Une seule action par icône, peinte à la main, grande forme claire sur fond foncé, lisible à 40 pixels, remplit 85 % de la case. Aucun texte, aucun cadre. Les quatre icônes forment une famille, en lilas et blanc glace.
Haut gauche : une plaque de glace sur le sol. Haut droite : un pont de glace en arche. Bas gauche : un cristal qui fige un nuage de brume. Bas droite : une tour prise dans un bloc de glace.
```

### Image 44 : Rikka → `ic_rikka.png`

```text
Crée une planche de 4 icônes de compétences, en grille de 2 par 2, format carré, cases égales séparées par une large marge, fond de chaque case très sombre et uni. Une seule action par icône, peinte à la main, grande forme claire sur fond foncé, lisible à 40 pixels, remplit 85 % de la case. Aucun texte, aucun cadre. Les quatre icônes forment une famille, en vert émeraude et cuivre.
Haut gauche : une bourse piégée entrouverte. Haut droite : un parchemin de dette cacheté de cire. Bas gauche : un petit étal de marché pliant. Bas droite : un contrat signé et cinq casques de soldats.
```

### Image 45 : les petits signes → `ic_signes.png`

```text
Crée une planche de 12 pictogrammes, en grille de 4 par 3, format 4:3, cases égales séparées par une large marge, fond noir uni. Formes pleines, blanc cassé, légèrement gravées, très simples, lisibles à 20 pixels. Aucun texte, aucun cadre.
Dans l'ordre : une pièce ; une épée ; un bouclier ; un cœur ; une botte ; un crâne ; un drapeau ; un sablier ; un sac ; une tour ; une goutte de brume ; une couronne.
```

## Partie 4 : les écrans (7 images, puis une par carte)

### Image 46 : le logo → `logo.png`

```text
Crée le logo du jeu. Le seul texte est exactement : SHATTERMARCH. Lettres épaisses de pierre taillée et de fer noirci, une fissure traverse le mot en son milieu et de la brume gris perle en sort. Le côté gauche de la fissure est éclairé en safran #F6B73C, le côté droit en turquoise #4CC3CF. Format 3:1, centré, fond noir uni. Lisible en tout petit. Aucun autre mot, aucun décor.
```

### Image 47 : le fond du menu → `fond_menu.png`

```text
Crée le fond du menu principal, en 16:9, la plus grande taille possible. Vue large depuis une colline au lever du jour : un château au loin, des remparts brisés, deux camps de tentes face à face, l'un aux bannières safran, l'autre aux bannières turquoise, et une mer de brume gris perle entre les deux. Le tiers gauche est calme et sombre, pour y poser les boutons. Aucun personnage au premier plan, aucun texte.
```

### Image 48 : l'affiche → `affiche.png`

Joins les fiches des dix héros.

```text
Crée l'illustration principale du jeu, en 16:9. Les héros joints chargent les uns contre les autres au pied d'un château : cinq à gauche avec leur tissu safran, cinq à droite avec leur tissu turquoise, la brume au milieu. Respecte exactement leurs visages, costumes et armes. Composition en V, Rugmar et Hjarn au premier plan. Le haut de l'image reste calme, pour le logo. Aucun texte.
```

### Images 49 et 50 : les cartes des continents → `continent_brisemarche.png`, `continent_givrombre.png`

Joins `prototype/images/continents/brisemarche.png`, puis `givrombre.png`. Si Gemini déplace les côtes, ne t'acharne pas : le jeu a besoin des formes exactes, et je peux n'en reprendre que les couleurs et les reliefs.

```text
Habille cette carte de jeu vue de dessus, en parchemin peint à la main : reliefs, forêts, rivières, côtes. Garde EXACTEMENT la forme des côtes et des six territoires de l'image jointe, au même endroit et à la même taille, et le même format. Aucun texte, aucune ville nommée, aucune rose des vents.
AMBIANCE : (continent 1) terres vertes et dorées, douces, médiévales. / (continent 2) terres froides, neige, roche noire et lave.
```

### Image 51 : le fond de la boutique → `fond_boutique.png`

```text
Crée le fond de l'écran de la boutique, en 16:9. Intérieur de l'étal d'un marchand de guerre, vu de face : étagères de bois sombre, lanternes, armes rangées sur les côtés. Le centre, soit 70 % de l'image, est une grande planche de bois et de feutre bordeaux, calme et sombre, pour y poser les objets. Aucun personnage, aucun texte.
```

### Image 52 : les cadres de l'interface → `cadres.png`

```text
Crée une planche d'éléments d'interface, en 16:9, fond noir uni, éléments bien séparés, vus de face, parfaitement droits, sans perspective : un grand panneau rectangulaire vide, un bouton large au repos, le même bouton allumé, une case d'objet carrée vide, une longue barre vide, un anneau rond vide pour un portrait. Bois sombre, fer noirci, fins liserés de cuivre rouge. Coins travaillés, côtés simples, pour pouvoir être étirés. Intérieur de chaque élément uni et sombre. Aucun texte.
```

### Images 53 à 64 : un écran de chargement par carte

```text
Crée l'écran de chargement d'une carte du jeu, en 16:9. Grand paysage peint, sans personnage au premier plan, un chemin qui mène le regard vers le lieu. Le bas de l'image est sombre et calme, pour y écrire le nom. Aucun texte.
LIEU : (une ligne du tableau)
```

| Fichier | Lieu |
|---|---|
| `charge_base.png` | la carte de départ : un village et une carrière dans une campagne d'automne |
| `charge_moulins.png` | des moulins dans des champs de blé mûr |
| `charge_chateau.png` | un grand château d'été au toit violet |
| `charge_abbaye.png` | une abbaye en ruine dans un marais vert et brumeux |
| `charge_ville.png` | une ville fortifiée aux toits d'ardoise bleue |
| `charge_port.png` | un port sur la côte, phare et canal à marée basse |
| `charge_guet.png` | deux tours de guet en bois dans un col enneigé |
| `charge_necropole.png` | une nécropole sous la lune, flammes bleues |
| `charge_fort.png` | un fort dans la neige au crépuscule |
| `charge_mines.png` | des mines dans un canyon orange |
| `charge_citadelle.png` | une citadelle noire aux toits rouge sombre, entourée de lave |
| `charge_cratere.png` | un cratère volcanique couvert de cendre |

## Corrections prêtes à coller

- « Trop détaillé. Garde la même forme, mais enlève la moitié des détails et agrandis les zones calmes. »
- « Trop réaliste. Reviens au style peint à la main de la planche jointe. »
- « Il y a du safran ou du turquoise là où je n'en veux pas. Remplace-les par du cuivre rouge ou de l'étain. »
- « Montre l'objet entier et seul, sans sol ni ombre, sur un fond gris clair uni. »
