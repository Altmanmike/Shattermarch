"""Écrit prompt-gemini-2026.md. Les objets viennent de objets.py."""
import os, sys
ICI = os.path.dirname(os.path.abspath(__file__))
C = os.path.dirname(ICI)
sys.path.insert(0, C)
sys.dont_write_bytecode = True
import objets as O
from heros import H, CONSIGNES

msgs = []
def msg(titre, corps): msgs.append((titre, corps.strip()))

msg('Le cadre (à coller en premier)', '''
Tu es directeur artistique sur Shattermarch, un jeu d'action fantasy en ligne de 2026 : 40 contre 40, vue à la troisième personne, caméra derrière le héros. Nous allons créer ensemble les héros, les creeps et les objets, une image par message. Garde ces règles pour toute la conversation.

STYLE
- Personnage de jeu 3D haut de gamme, textures peintes à la main, volumes sculptés par la lumière. Niveau de finition de Dota 2, ambiance d'Enshrouded, mais créations entièrement originales : aucun personnage, costume, créature ou logo existant.
- Pas de contour noir, pas de rendu bande dessinée, pas d'illustration plate, pas de photoréalisme, pas de low poly.
- Formes exagérées et asymétriques. Chaque héros est construit sur UNE grande forme simple, reconnaissable de dos, en noir, à 60 pixels de haut.
- Règle 70/30 : 70 % de surfaces calmes, 30 % de détails, regroupés sur la tête, les épaules et l'arme. Les jambes sont simples et plus sombres.
- Trois matières au maximum par personnage. Les sangles, poches, boucles et rivets décoratifs sont interdits s'ils ne servent à rien.
- Chaque héros a sa couleur dominante. Le brun et le gris ne dominent jamais.
- Visages marqués et différents : âges, corpulences et origines variés. Pas de visage de mannequin.

COULEURS D'ÉQUIPE
- Aurore : safran #F6B73C. Marée : turquoise #4CC3CF. Ces deux teintes, et tout ce qui leur ressemble (or, laiton, jaune, cyan), sont interdites ailleurs : métal, yeux, magie et brume compris. Pour le métal, utilise du cuivre rouge, de l'étain ou du fer noirci.
- Le tissu d'équipe forme une seule grande zone continue, visible de face ET de dos, soit environ 20 % du personnage.
- Entre Aurore et Marée, seule cette zone change de couleur. Tout le reste est identique.

FORMAT D'UNE FICHE DE HÉROS
- Image 16:9, fond gris clair uni, lumière neutre et douce, aucune ombre portée forte.
- Trois grandes vues du même personnage, à la même échelle, sans se chevaucher : face, profil, dos. Pose neutre, bras écartés à 30 degrés, les deux pieds à plat. Aucune partie transparente ni fantôme. L'équipement est le même sur les trois vues : ce qui est dans le dos de face est dans le dos de dos.
- À droite, trois petites vignettes : le visage, l'arme seule, la version Marée de dos.
- Aucun texte, aucune flèche, aucun logo, aucun effet magique sur les trois grandes vues.

AVANT DE ME MONTRER UNE IMAGE, vérifie : la silhouette de dos est-elle unique ? La couleur d'équipe se voit-elle de dos ? Y a-t-il une arme en double ? Si un point échoue, recommence.

Réponds seulement « prêt ».
''')

msg('Image 1 : planche de style', '''
Crée la planche de style de Shattermarch, en 16:9, sans texte.
À gauche, cinq matières sur des sphères : pierre rosée usée, cuivre rouge, fer noirci, feutre épais, brume gris perle.
À droite, un buste de guerrier anonyme de trois quarts, qui montre la finition voulue : volumes sculptés, coups de pinceau visibles de près, aucun contour noir, grande zone calme et détails concentrés. Son écharpe est safran #F6B73C.
En dessous, le même buste avec l'écharpe turquoise #4CC3CF, sans aucune autre différence.
''')

for n, (nom, role, taille, forme, idee, app, coul, eq, dos, arme, car, non) in enumerate(H, 2):
    msg(f'Image {n} : {nom}', f'''
Crée la fiche de {nom}, {role}, version Aurore, selon le format de fiche.
IDÉE FORTE : {idee}
GRANDE FORME : {forme}. Taille : {taille}.
APPARENCE : {app}{CONSIGNES.get(nom, '')}
COULEUR DOMINANTE : {coul}.
TISSU D'ÉQUIPE : {eq}.
DE DOS, ON DOIT VOIR D'ABORD : {dos}.
ARME : {arme}.
CARACTÈRE, visible dans la posture : {car}.
INTERDITS : {non}.
''')

msg('Image 12 : les dix héros ensemble', '''
Aligne les dix héros validés, de dos, à la même échelle, sur fond gris clair, en 16:9, sans texte : Rugmar, Sève, Orsane, Vesk, Tobrec, Brannoc avec Souche, Isaude montée, Quill, Hjarn, Rikka.
En dessous, les mêmes en silhouettes noires pleines, dans le même ordre.
Ensuite, dis-moi quelles sont les deux silhouettes les plus proches et propose une correction pour les écarter.
''')
msg('Image 13 : les soldats de voie', '''
Crée les soldats contrôlés par le jeu. Ils doivent se lire en un instant et ne jamais voler l'attention aux héros : formes simples, peu de détails, contraste faible, taille inférieure à celle des héros. Fond gris clair, 16:9, sans texte, face et dos pour chacun.
1. SOLDAT DE VOIE, 1,40 m : un pion. Corps en cloche de feutre raide, sans visage, petit casque rond en étain, pique deux fois plus haute que lui. Toute la cloche est à la couleur d'équipe. Montre-le en safran puis en turquoise.
2. SOLDAT ENGAGÉ par Rikka, 1,70 m : même famille, mais plus large, avec un grand bouclier rond en cuivre rouge en forme de pièce et une plume au casque. Le bouclier permet de le distinguer du soldat de voie à 30 mètres. Montre-le en safran puis en turquoise.
En bas, une rangée de cinq soldats de voie vus de loin, pour vérifier qu'un groupe reste lisible.
''')
msg('Image 14 : la créature de brume', '''
Crée la créature de brume, 1,60 m au garrot, 16:9, fond gris clair, sans texte : face, profil et dos.
IDÉE FORTE : on ne voit jamais l'animal en entier, car la brume fait partie de son corps.
Grande forme basse et longue, en croissant. Avant du corps solide : tête étroite sans yeux, en os poreux, ouverte par de longues fentes qui laissent sortir une brume gris perle. Pattes avant très hautes, dos qui s'efface en fumée, arrière-train presque invisible. Deux matières seulement : os pâle et brume.
Elle inquiète par son silence. Ni sang, ni bave, ni crocs apparents.
À droite, deux vignettes : la même créature dans une vallée, où seule la tête se voit ; puis dressée par Brannoc, avec un large collier de tissu safran et une cloche d'étain.
INTERDITS : loup, taureau, dragon, mousse verte, cornes, yeux lumineux.
''')

FORMES = {'arme': ('triangle', 'rouge sombre'), 'magie': ('losange', 'prune'), 'armure': ('hexagone', 'gris ardoise'),
          'soutien': ('cercle', 'vert mousse'), 'mobilite': ('ovale étiré', 'corail'), 'siege': ('carré', 'brun brûlé')}
regle = '''RÈGLES DES ICÔNES
- Grille régulière de cases carrées, marges égales, aucun texte ni chiffre. Un seul objet par case, vu de trois quarts, éclairé depuis le haut à gauche.
- L'objet remplit 80 % de la case et se reconnaît à 48 pixels : une grande forme, deux ou trois matières, pas de petits ornements.
- Rendu d'objet 3D peint à la main, sans contour noir.
- Le type se lit au fond de la case, par sa forme ET sa couleur : ''' + ', '.join(f'{O.TYPES[k]} = {f} {c}' for k, (f, c) in FORMES.items()) + '''.
- Ni safran ni turquoise, réservés aux équipes.'''
def liste(l): return '\n'.join(f'{i}. {n} ({O.TYPES[t]}) : {a}' for i, (n, t, a) in enumerate(l, 1))

msg('Image 15 : les 12 composants', f'''
Crée les icônes des 12 composants de la boutique : grille de 4 colonnes sur 3 lignes, dans cet ordre.
NIVEAU 1 : objets bruts, usés, trouvés par terre. Matières mates, aucune lueur.

{liste([(v[0], v[1], v[4]) for v in O.C.values()])}

{regle}
''')
S = [(v[0], v[1], v[4]) for v in O.S.values()]
for p, (a, b) in enumerate(((0, 9), (9, 18))):
    msg(f'Image {16 + p} : sous-objets, planche {p + 1} sur 2', f'''
Crée les icônes de 9 sous-objets : grille de 3 sur 3, dans cet ordre.
NIVEAU 2 : deux composants assemblés à la main par un bon artisan. Plus propre que le niveau 1, une seule petite zone brillante, aucune lueur magique.

{liste(S[a:b])}

Reprends exactement les règles des icônes de l'image 15.
''')
for p, (k, nom) in enumerate(O.TYPES.items()):
    l = [t for t in O.T if t[1] == k]
    f, c = FORMES[k]
    lignes = '\n'.join(f'{i}. {t[0]} : {t[7]}. Effet en jeu : {t[5]}' for i, t in enumerate(l, 1))
    msg(f'Image {18 + p} : grands objets, {nom}', f'''
Crée les icônes des 6 grands objets de type {nom} : grille de 3 colonnes sur 2 lignes, dans cet ordre. Fond de case : {f} {c}.
NIVEAU 3 : objets uniques et précieux. Silhouette plus audacieuse, une matière rare, et UNE zone de lumière qui montre l'effet de l'objet. Les six doivent rester très différents entre eux.

{lignes}

Reprends exactement les règles des icônes de l'image 15.
''')

out = ['''# Prompt Gemini 2026 : héros, creeps et objets

Comment s'en servir :

1. Ouvre une **nouvelle conversation** Gemini. N'y joins pas le PDF : ses anciennes descriptions contrediraient celles-ci.
2. Copie les blocs un par un, dans l'ordre. Attends l'image avant de passer au suivant.
3. À partir de l'image 2, **joins la planche de style validée** à chaque message : c'est ce qui garde un style constant.
4. Pour l'image 12, joins les dix fiches validées. Pour les images 16 à 23, joins l'image 15.
''']
for t, c in msgs:
    out.append(f'## {t}\n\n```text\n{c}\n```\n')
out.append('''## Corrections prêtes à coller

```text
Garde tout à l'identique et change uniquement ceci :
```

- Trop dessiné : `Retire les contours noirs. Les formes doivent être séparées par la lumière et l'ombre, comme un modèle 3D peint.`
- Trop chargé : `Enlève la moitié des détails sous la poitrine. Garde-les seulement sur la tête, les épaules et l'arme.`
- Trop banal : `Pousse la grande forme de 30 %, quitte à perdre en réalisme. La silhouette doit se reconnaître en noir.`
- Vues différentes : `Les trois vues doivent montrer le même équipement aux mêmes endroits. Reprends la vue de face comme référence.`
- Équipe peu visible : `Agrandis le tissu d'équipe dans le dos en une seule zone continue, et retire cette teinte partout ailleurs.`

## Pour passer en 3D

```text
Reprends ce personnage à l'identique, seul, en pied, de face, pose neutre, bras écartés à 45 degrés, mains vides, fond blanc uni, lumière plate sans ombre. Aucun effet, aucun texte.
```
''')
open(os.path.join(C, 'prompt-gemini-2026.md'), 'w', encoding='utf8', newline='\n').write('\n'.join(out))
txt = '\n'.join(out)
noms = [v[0] for v in O.C.values()] + [v[0] for v in O.S.values()] + [t[0] for t in O.T]
print('messages', len(msgs), 'objets', sum(n in txt for n in noms), '/', len(noms), 'plus long', max(len(c) for _, c in msgs))
print([n for n in noms if n not in txt])
import re
print(re.findall(r'^\d+\. .*(?:doré|d’or|laiton|jaun|turquoise|cyan).*$', txt, re.M))
