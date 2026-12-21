# Modèles 3D des héros

- `sources/` : fichiers Meshy d'origine (personnage animé et armes).
- `textures.py` : réduit les textures et fait le tissu de chaque équipe (safran, turquoise).
- `construire.py` : allège les armes, les place dans les mains, crée la pose d'attente, coupe l'attaque.
- Résultat dans `prototype/models/`.

Refaire : `python textures.py`, puis `blender -b --factory-startup -P construire.py` (Blender 4.2),
puis `godot --headless --path ../prototype --import`.

Monstres de la tanière (`behemoth`, `rodeur`, `eclaireur`) : script à part, `soufre.py`, qui crée aussi les animations manquantes.

## Ajouter un héros

1. Dans Meshy : personnage en 10 000 triangles, squelette, puis « Merged Animations » avec Running, Walking et une attaque.
   Le tissu d'équipe doit être jaune safran, et rien d'autre de cette couleur.
2. Chaque arme à part, à la verticale.
3. Copier les fichiers dans `sources/`, ajouter le héros dans `textures.py`, dans `H` de `construire.py`
   et dans `HEROES` de `prototype/scripts/model.gd`.

Creeps : `soldat` (avec `pique`), `mage`, `lourd` et `bete` (créature de brume) suivent la même chaîne,
avec des textures plus petites ; réglages d'affichage dans `prototype/scripts/creep_model.gd`.

Souche, la bête de Brannoc, arrive de Meshy sans squelette : son squelette, ses animations et sa bande de tissu sont créés à la fin de
`construire.py`. Le même code peut servir pour un autre quadrupède.

Arme à manche (bâton, pique, quenouille) : mettre `poing=True` dans `H`. La tige passe alors dans la paume et les doigts, que Meshy
livre ouverts, se referment dessus.

Isaude est faite de deux fichiers : `monture` (à construire d'abord) et `isaude`, assise. `SELLE` donne le point d'assise, repris dans
`prototype/scripts/model.gd`, où la cavalière suit le dos de l'oiseau.

Couleur d'équipe ajoutée par `textures.py` là où Meshy n'en avait pas mis : l'étole dans le dos de Hjarn (`etole()`), le dessus du
chapeau de Rikka (`chapeau()`). `pixels()` donne la position de chaque pixel sur le modèle : utile pour peindre un autre motif.

Main à grands doigts écartés (Hjarn, Rikka) : `poing=dict(rayon=, depart=, serre=)` les ramène contre la tige.

Quill : son grand col, prune chez Meshy, est teinté à la couleur d'équipe par `col()` dans `textures.py`.

Orsane est un cas à part (`visee=True`) : arme à deux mains, pose et tir créés dans `construire.py`, faucon sur l'épaule.
Construire un seul héros : `blender -b --factory-startup -P construire.py -- <dossier des aperçus> orsane`.
