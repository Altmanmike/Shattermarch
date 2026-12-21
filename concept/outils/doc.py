import re, base64
B = 'C:/xampp/htdocs/Claude projects/Brisemarche/'
p = B + 'concept/index.html'
s = open(p, encoding='utf8').read()

# ---------- page en ligne : état réel du prototype
def r(a, b):
    global s
    assert s.count(a) == 1, (s.count(a), a)
    s = s.replace(a, b)
# ---------- document PDF
sys_path = B + 'concept/outils'
import sys; sys.path.insert(0, sys_path)
import portraits
svgs = list(portraits.P.values())
assert len(svgs) == 10, len(svgs)
shot = base64.b64encode(open(B + 'prototype/shots/t2.png', 'rb').read()).decode()
import sys; sys.dont_write_bytecode = True; sys.path.insert(0, B + 'concept')
import heros
SK = {
 'Rugmar': [('Passif', "Résiste mieux près d'un mur allié."), ('A', 'Dresse un mur de pierre de 8 m.'), ('E', "Charge, projette l'ennemi et l'étourdit contre un mur."), ('R', 'Bouclier planté qui arrête les tirs.'), ('F', 'Arène : un anneau de pierre enferme tout le monde.')],
 'Sève': [('Passif', 'Les soins en excès deviennent un bouclier.'), ('A', 'Lie deux alliés : dégâts et soins partagés.'), ('E', 'Racines : soignent les siens, ralentissent les autres.'), ('R', 'Tire un allié hors du danger.'), ('F', 'Cercle : pendant 5 s, aucun allié proche ne meurt.')],
 'Orsane': [('Passif', 'Immobile une seconde, son tir porte plus loin.'), ('A', 'Faucon : révèle les ennemis, même dans la brume.'), ('E', 'Carreau-grappin pour se hisser.'), ('R', 'Collet : piège qui immobilise.'), ('F', 'Carreau géant qui traverse les murs.')],
 'Vesk': [('Passif', 'La brume le soigne.'), ('A', 'Laisse une ombre, puis échange sa place avec elle.'), ('E', 'Poche de brume qui le cache.'), ('R', 'Frappe : dégâts doublés dans le dos.'), ('F', 'Chasse : bondit sur trois ennemis.')],
 'Tobrec': [('Passif', 'Chaque mur détruit recharge ses bombes.'), ('A', 'Tunnel de 16 m pour son équipe.'), ('E', 'Mortier que tout allié peut tirer.'), ('R', 'Bombe collante.'), ('F', 'Foreuse géante qui perce tout droit.')],
 'Brannoc': [('Passif', 'Odeur de brume : les créatures de brume ne l’attaquent jamais les premières.'), ('A', 'Siffle : sa bête Souche saute sur la cible et s’y accroche 1,5 seconde.'), ('E', 'Dresse une créature de brume ou un creep ennemi blessé ; il combat pour lui pendant 40 secondes, deux au maximum.'), ('R', 'Poste Souche en sentinelle : elle mord les intrus et les révèle à l’équipe.'), ('F', 'Grande meute : pendant 10 secondes, toutes ses bêtes grossissent, accélèrent et se soignent en mordant.')],
 'Isaude': [('Passif', 'Élan : courir droit accélère jusqu’à +40 % ; le coup suivant consomme l’élan en dégâts.'), ('A', 'Percée : traverse une ligne ennemie à la lance, selon l’élan accumulé.'), ('E', 'Bond : saute par-dessus un mur ou une ruine sans perdre son élan.'), ('R', 'En croupe : emporte un allié 6 secondes ; il peut tirer pendant la course.'), ('F', 'Chevauchée : 8 secondes d’élan maximal, elle renverse tout et entraîne les alliés derrière elle.')],
 'Quill': [('Passif', 'Éclat : celui qui détruit un reflet est révélé pendant 3 secondes.'), ('A', 'Reflet : envoie une copie de lui qui court, saute et vise comme un vrai joueur.'), ('E', 'Masque : prend l’apparence du dernier ennemi vu, jusqu’à sa prochaine attaque ou 10 secondes.'), ('R', 'Faux-semblant : pose l’image d’un mur, d’un mortier ou d’un collet ; elle s’efface au toucher.'), ('F', 'Galerie des miroirs : chaque allié proche reçoit deux reflets pendant 8 secondes.')],
 'Hjarn': [('Passif', 'Pas sûr : lui et ses alliés proches ne glissent jamais.'), ('A', 'Nappe : 10 m de sol gelé où les ennemis glissent sans pouvoir s’arrêter.'), ('E', 'Pont de glace : une arche de 14 m qui passe au-dessus des murs pendant 12 secondes. Elle peut être brisée.'), ('R', 'Gel de brume : fige une zone de brume ; plus personne ne s’y cache, les ennemis y sont immobilisés 1 seconde.'), ('F', 'Grand hiver : pendant 8 secondes, le bastion ne peut plus être capturé et les recharges ennemies vont deux fois moins vite.')],
 'Rikka': [('Passif', 'Doigts légers : chaque attaque vole 5 or, 300 par minute au maximum.'), ('A', 'Bourse piégée : l’ennemi qui la ramasse gagne 30 or, mais reste marqué et visible 8 secondes.'), ('E', 'Dette : désigne une cible ; si elle tombe dans les 8 secondes, l’équipe lui prend 150 or de plus.'), ('R', 'Étal : ouvre une boutique pendant 10 secondes, n’importe où sur la carte.'), ('F', 'Contrat : dépense 500 or pour engager cinq soldats d’élite pendant 30 secondes.')],
}
# nom, rôle, taille, compétences, apparence, caractère
H = [(h[0], h[1], h[2], SK[h[0]], h[5] + f'</p><p><b>Arme.</b> {h[9][0].upper() + h[9][1:]}. <b>Couleur dominante.</b> {h[6][0].upper() + h[6][1:]}.</p><p><b>Tissu d\'équipe.</b> {h[7][0].upper() + h[7][1:]}. <b>De dos.</b> {h[8][0].upper() + h[8][1:]}.', h[10][0].upper() + h[10][1:] + '.', h[4]) for h in heros.H]
K = [('Aurore', '#F6B73C'), ('Marée', '#4CC3CF'), ('Bordeaux', '#34101D'), ('Corail', '#E98672'), ('Abricot', '#FBD9AE'), ('Brume', '#D5E6E4'), ('Olive', '#75814F'), ('Pierre', '#9A8378')]
heroes = ''.join(('<h3>Deuxième vague</h3>' if i == 5 else '') + f'''<article class="h"><svg viewBox="0 0 200 206">{svgs[i]}</svg><div><h3>{n} <small>{ro}, {t}</small></h3>
<p class="idee">{idee}</p><p><b>Apparence.</b> {v}</p><p><b>Caractère.</b> {c}</p>
<p class="k">{' '.join(f'<b>{a}</b> {b}' for a, b in k)}</p></div></article>''' for i, (n, ro, t, k, v, c, idee) in enumerate(H))
sw = ''.join(f'<div><i style="background:{c}"></i><b>{n}</b><br>{c}</div>' for n, c in K)
import sys; sys.path.insert(0, B + 'concept')
import objets as O
nom = lambda k: O.S[k][0]
def rows(l): return ''.join('<tr>' + ''.join(f'<td>{c}</td>' for c in r) + '</tr>' for r in l)
objets = f'''<h2>L'or et les objets</h2>
<p>L'or vient surtout de l'issue des combats de bastion, des éliminations partagées entre tous ceux qui ont aidé, et des creeps. Un joueur moyen gagne 9 000 pièces par match, de quoi finir deux grands objets et deux sous-objets. Tout repart à zéro au match suivant.</p>
<ul><li><b>Trois niveaux :</b> 2 composants + {O.SUB_FEE} or = 1 sous-objet. 2 sous-objets + {O.TOP_FEE} or = 1 grand objet.</li>
<li><b>Deux recettes par grand objet :</b> l'effet reste le même, les statistiques viennent des sous-objets choisis.</li>
<li><b>Six types :</b> arme, magie, armure, soutien, mobilité, siège.</li>
<li><b>Limites :</b> six emplacements, trois objets à activer au maximum, jamais deux fois le même grand objet.</li></ul>
<h3>Les 12 composants</h3><table class="t"><tr><th>Nom</th><th>Type</th><th>Statistique</th><th>Prix</th><th>Apparence</th></tr>{rows((f'<b>{n}</b>', O.TYPES[t], O.STATS[st][0].format(O.STATS[st][1]), p, a) for n, t, p, st, a in O.C.values())}</table>
<h3>Les 18 sous-objets</h3><table class="t"><tr><th style="width:19%">Nom</th><th>Type</th><th style="width:23%">Composants</th><th>Effet</th><th>Prix</th><th style="width:20%">Apparence</th></tr>{rows((f'<b>{v[0]}</b>', O.TYPES[v[1]], ' + '.join(O.C[c][0] for c in v[2].split()), v[3], O.sub_price(k), v[4]) for k, v in O.S.items())}</table>
<h2 style="break-before:page;margin-top:0">Les 36 grands objets</h2><p>Le prix dépend de la recette. « Actif » : l'objet se déclenche avec une touche.</p>''' + ''.join(f'''<h3>{tn}</h3><table class="t" style="break-inside:avoid"><tr><th style="width:17%">Nom</th><th style="width:27%">Effet</th><th style="width:17%">Recette 1</th><th style="width:17%">Recette 2</th><th>Apparence</th></tr>{rows((f'<b>{t[0]}</b>' + ('<br>Actif' if t[6] else ''), t[5], f'{nom(t[2])} + {nom(t[3])}, {O.top_price(t[2], t[3])}&nbsp;or', f'{nom(t[2])} + {nom(t[4])}, {O.top_price(t[2], t[4])}&nbsp;or', t[7]) for t in O.T if t[1] == tk)}</table>''' for tk, tn in O.TYPES.items()) + '<h2>Exemples d\'équipement</h2><table class="t"><tr><th>Héros</th><th>Première voie</th><th>Seconde voie</th></tr>' + rows((f'<b>{b[0]}</b>', f'<b>{b[1]} :</b> ' + ', '.join(b[2]), f'<b>{b[3]} :</b> ' + ', '.join(b[4])) for b in O.BUILDS) + '</table>'
html = f'''<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8"><title>Shattermarch, document de concept</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Alegreya+Sans:wght@400;500;700;800&family=Grenze+Gotisch:wght@600;700&display=swap">
<style>@page{{size:A4;margin:16mm 16mm 15mm}}*{{box-sizing:border-box}}
body{{margin:0;font:11.5pt/1.42 "Alegreya Sans",Calibri,sans-serif;color:#2a0d17;-webkit-print-color-adjust:exact}}
h1,h2,h3{{font-family:"Grenze Gotisch",Georgia,serif;line-height:1.08;margin:0;break-after:avoid}}
h1{{font-size:58pt}}h2{{font-size:25pt;margin:20pt 0 7pt;color:#8c1b28}}h3{{font-size:16pt;margin:9pt 0 3pt}}h3 small{{font:500 11pt "Alegreya Sans";color:#6d4450}}
p{{margin:0 0 6pt}}ul{{margin:0 0 6pt;padding-left:15pt}}li{{margin-bottom:3pt}}
.top{{background:linear-gradient(#e98672,#fbd9ae);padding:20pt 22pt 16pt;border-radius:6pt}}.top p{{font-size:15pt;line-height:1.3;max-width:120mm;margin:4pt 0 0}}
img{{width:60%;margin:8pt auto 3pt!important;border-radius:4pt;display:block;margin:8pt 0 3pt}}.cap{{font-size:9.5pt;color:#6d4450}}
.h{{display:grid;grid-template-columns:34mm 1fr;gap:7mm;padding:6pt 0;border-top:1pt solid #d8bfb8;break-inside:avoid;align-items:center}}.h svg{{width:100%;background:#f4e6df;border-radius:4pt}}.h h3{{margin-top:0}}.h p{{margin-bottom:2.5pt;font-size:10.4pt;line-height:1.32}}.h .idee{{font-weight:700;font-size:12pt}}.k b{{color:#8c1b28;margin-left:2pt}}.h .k{{font-size:9.8pt;margin:0}}
.sw{{display:grid;grid-template-columns:repeat(8,1fr);gap:5pt;font-size:9pt;line-height:1.25}}.sw i{{display:block;height:16mm;border-radius:3pt;margin-bottom:3pt}}
table{{width:100%;border-collapse:collapse;margin:4pt 0 8pt;break-inside:avoid}}td,th{{text-align:left;padding:4pt 6pt 4pt 0;border-bottom:.7pt solid #d8bfb8;vertical-align:top}}th{{color:#8c1b28}}.t{{font-size:9.3pt;line-height:1.3;break-inside:auto}}.t tr{{break-inside:avoid}}.t td,.t th{{padding:3pt 6pt 3pt 0}}
.c{{columns:2;column-gap:9mm}}.c>div{{break-inside:avoid}}</style></head><body>
<div class="top"><h1>Shattermarch</h1><p>Deux armées de héros se disputent un continent, territoire par territoire, jusqu'à le verrouiller.</p></div>
<h2>Le jeu en bref</h2>
<p>Jeu d'action fantasy en ligne, vu à la troisième personne, caméra derrière le héros. Deux équipes s'affrontent sur une carte à bastions. Tous les héros sont joués par des humains, l'IA ne pilote que les creeps. L'or gagné pendant le match sert à fabriquer des objets. Chaque victoire donne un territoire, et les territoires font tomber un continent.</p>
<div class="c"><div><h3>Un match</h3><ul><li>40 contre 40 visé, jamais moins de 10 contre 10.</li><li>Environ 25 minutes, 1 000 sceaux par équipe.</li><li>Tenir plus de bastions vide les sceaux ennemis, chaque mort en coûte aussi.</li><li>Le match se perd à zéro sceau.</li></ul></div>
<div><h3>La conquête</h3><ul><li>Un continent : six territoires autour d'un centre scellé.</li><li>Le centre s'ouvre quand une équipe tient trois territoires.</li><li>Trois territoires et le centre verrouillent le continent, en 4 à 12 matchs.</li><li>Trois continents : Brisemarche (forêts, ruines et brume), Cendrelune (volcans), Hivernasse (glaciers).</li></ul></div></div>
<img src="data:image/png;base64,{shot}"><p class="cap">Prototype jouable. Cette image montre la disposition et la caméra. Les cubes et les sphères sont provisoires : ce n'est pas le style voulu.</p>
<h2>Où en est le jeu</h2>
<ul><li><b>Jouable :</b> matchs en réseau de 10 contre 10 à 20 contre 20, dix héros, trois bastions, creeps, brume, or et quatre objets, sous Godot 4.6.</li>
<li><b>À venir :</b> vrais personnages et décors, planeur, terrain à creuser, caravanes, nouvel arbre d'objets, carte du continent, puis dix héros de plus.</li></ul>
<h2 style="break-before:page;margin-top:0">Direction artistique</h2>
<p><b>Références.</b> Dota 2 pour les personnages, Enshrouded pour les décors et l'ambiance. Elles fixent le niveau de finition ; tous les designs restent originaux.</p>
<p><b>Intention.</b> Une fantasy riche et peinte à la main, dans la lumière d'une fin de journée qui ne finit pas. Le monde est brisé et chaud ; la brume est froide, belle et dangereuse.</p>
<div class="sw">{sw}</div>
<ul style="margin-top:8pt"><li><b>Personnages :</b> une seule grande forme exagérée par héros, reconnaissable de dos et en noir. Textures peintes à la main, trois matières au maximum, sans contour noir.</li>
<li><b>Détails :</b> 70 % de surfaces calmes, 30 % de détails sur la tête, les épaules et l'arme. Chaque héros a sa couleur dominante, jamais le brun ni le gris.</li>
<li><b>Décors :</b> nature dense, ruines anciennes envahies par la végétation, pierre usée, bois, mousse et métal crédibles, grande profondeur.</li>
<li><b>Lumière :</b> soleil bas, ciel corail vers abricot, rayons visibles dans l'air, ombres bordeaux, brume volumétrique épaisse dans les vallées.</li>
<li><b>Équipes :</b> safran pour Aurore, turquoise pour Marée, en une grande zone de tissu visible de face et de dos, environ 20 % du personnage. Rien d'autre ne porte ces teintes : les métaux sont en cuivre rouge, en étain ou en fer noirci.</li>
<li><b>Lisibilité :</b> un héros se reconnaît à sa silhouette, de dos et de loin. Les effets alliés sont discrets, les dangers ennemis très marqués.</li>
<li><b>À éviter :</b> photoréalisme, cartoon enfantin, low poly, gore, néons, sangles et poches décoratives, ressemblance avec un personnage existant.</li></ul>
<h2>Les dix héros</h2><p>Tous sont jouables dans le prototype. Compétences sur A, E et R, ultime sur F. Les portraits sont de simples repères de silhouette ; en cas de différence, le texte fait foi.</p>{heroes}
<h2>Creeps et créatures</h2>
<p><b>Soldat de voie, 1,40 m.</b> Un pion, en groupe de trois. Corps en cloche de feutre raide à la couleur de l'équipe, sans visage, petit casque rond en étain, pique deux fois plus haute que lui. Il doit paraître modeste à côté d'un héros.</p>
<p><b>Soldat engagé par Rikka, 1,70 m.</b> Même famille, en plus large, avec un grand bouclier rond en cuivre rouge en forme de pièce et une plume au casque.</p>
<p><b>Créature de brume, 1,60 m au garrot.</b> On ne la voit jamais en entier. Tête étroite en os pâle, sans yeux, fendue d'ouvertures d'où sort une brume gris perle. Pattes avant très hautes, dos qui s'efface en fumée. Elle garde les vallées et n'appartient à aucune équipe. Dressée par Brannoc, elle porte un large collier d'équipe et une cloche d'étain.</p>
<h2>La carte</h2>
<ul><li><b>Bastion :</b> place ronde de 18 m, tour centrale carrée portant une bannière, quatre pans de ruine et quatre piliers autour. Un anneau au sol prend la couleur de l'équipe qui tient le lieu.</li>
<li><b>Voies :</b> trois chemins de terre claire relient les bases aux bastions. Blocs de ruine servant d'abri.</li>
<li><b>Vallée de brume :</b> creux entre deux voies, nappe pâle à hauteur de tête. On y est caché, mais on n'y survit pas longtemps.</li>
<li><b>Base :</b> disque de pierre à la couleur de l'équipe, deux tours à toit pointu et une boutique-forge.</li>
<li><b>Lointain :</b> hautes falaises de pierre rosée, sapins olive et roux, collines corail.</li></ul>
{objets}
</body></html>'''
open(r'doc.html', 'w', encoding='utf8').write(html)
print('ok')
