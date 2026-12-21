"""python bruitages.py [nom…] : tous les bruitages -> prototype/sons/*.wav. Un nom suivi de _v1, _v2… : variantes, sfx.gd en tire une au hasard."""
import sys
from outils import *
A = alea.uniform
def caillou(): return coup(.12, A(300, 700), A(120, 260), A(28, 50), .8)
def feuille(): return bruit(.05, 2500, 9000) * env(.05, .002, 60)
def glacon(): return modes(A(1500, 4200), .25, CRISTAL, A(14, 26))
def piece(): return modes(A(2300, 3600), .35, ((1, 1), (2.4, .5), (4.1, .3), (5.9, .2)), A(9, 16))
def eclat(): return modes(A(700, 1900), .22, FER, A(14, 24))
def boum(d=1.6, grave=1.0):
    return sature(mets((0, 1, bruit(d, 22, 260) * env(d, .002, 3.4)), (0, 1.1, onde(glisse(130 * grave, 28, .8, .5)) * env(.8, .001, 4.2)), (0, .55, bruit(.7, 300, 6000) * env(.7, .001, 9)), (.03, .3, grains(d - .7, 26, caillou, 1.6))), 2.4)
def scintille(f, d, n=14): return grains(d, n, lambda: modes(f * alea.choice((1, 1.25, 1.5, 2, 2.5, 3)), .5, CRISTAL, 7), .8)
def monte(f0, f1, d): x = onde(glisse(f0, f1, d)) + .5 * onde(glisse(f0 * 1.5, f1 * 1.5, d)) + .3 * onde(glisse(f0 * 2.01, f1 * 2.01, d)); return norme(x * bosse(d, 1.2, .75))
def whoosh(d, f0, f1, pic=.45): return balaye(d, f0, f1, .9) * bosse(d, 1.8, pic)
def cri(f, d, saut=1.5):
    """Cri d'animal : fréquence qui grimpe puis casse, voix rauque."""
    x = t(d); g = f * (1 + (saut - 1) * bosse(d, .7, .3)) * (1 + .03 * filtre(alea.standard_normal(len(x)), 0, 60) * 8); y = np.zeros(len(x))
    for h in range(1, 9): y += np.sin(2 * np.pi * np.cumsum(g * h) / F) / h ** .7
    return sature((y + .25 * bruit(d, 800, 5000)) * bosse(d, .8, .25), 1.6)
def grogne(f, d): x = t(d); return sature(filtre((2 * ((np.cumsum(f * (1 + .15 * np.sin(2 * np.pi * 27 * x) + .1 * bosse(d))) / F) % 1) - 1) * bosse(d, .8, .35) + .3 * bruit(d, 100, 1200) * bosse(d, 1, .35), 60, 1400), 2)
S = {}
def son(n, v, fait, k=1):
    S[n] = (v, fait, k)
# --- armes
son('dague', .5, lambda: mets((0, .8, whoosh(.17, 2600 * A(.9, 1.1), 6200)), (.03, .22, modes(A(2300, 2900), .3, FER, 13))), 3)
son('arbalete', .8, lambda: mets((0, 1, coup(.16, 420, 95, 26, 1)), (.004, .7, corde(A(68, 76), .45, .7, .985) * env(.45, .001, 9)), (.01, .5, whoosh(.3, 5200, 1400, .15)), (0, .4, modes(310, .12, BOIS, 26))), 3)
son('lance', .5, lambda: whoosh(.24, 700 * A(.9, 1.1), 2600), 3)
son('graine', .42, lambda: mets((0, .7, onde(glisse(A(560, 620), 1500, .16)) * env(.16, .004, 16)), (0, .5, whoosh(.2, 1500, 3800)), (.04, .5, modes(A(1750, 1850), .4, CRISTAL, 10))), 3)
son('eventail', .5, lambda: mets((0, 1, whoosh(.2, 1500, 4600)), (.02, .35, grains(.12, 7, glacon))), 3)
son('monnaie', .5, lambda: mets((0, .8, coup(.12, 330, 110, 30, 1.2)), (.01, .8, piece()), (.05, .5, piece())), 3)
son('masse', .75, lambda: mets((0, 1, whoosh(.34, 190, 900)), (.1, .35, bruit(.24, 60, 300) * bosse(.24))), 3)
son('taille', .6, lambda: mets((0, 1, whoosh(.27, 480, 2600)), (.06, .2, modes(A(1500, 1900), .35, FER, 11))), 3)
son('bombe_jet', .6, lambda: mets((0, 1, whoosh(.32, 240, 850)), (.02, .35, bruit(.5, 3500, 11000) * (.5 + .5 * (bruit(.5, 5, 60))) * env(.5, .03, 4))), 2)
son('choc', .85, lambda: mets((0, 1, coup(.24, 210 * A(.9, 1.1), 58, 19, .9)), (0, .35, bruit(.07, 500, 4200) * env(.07, .001, 55))), 4)
son('metal', .6, lambda: mets((0, .8, modes(A(560, 900), .6, FER, 9)), (0, .7, bruit(.04, 1800, 9000) * env(.04, .001, 80)), (0, .4, coup(.12, 300, 120, 30))), 4)
son('touche', .4, lambda: mets((0, 1, coup(.07, 900, 420, 60, .5)), (0, .35, modes(1900, .09, BOIS, 45))))
son('explosion', .97, lambda: salle(boum(1.5, A(.9, 1.1)), .22, 1.6, 2600), 3)
son('mur', .85, lambda: mets((0, 1, boum(.9, .8)), (.05, .9, grains(.9, 46, caillou, 1.5))), 2)
son('coup_sol', .95, lambda: salle(mets((0, 1, sature(coup(.6, 120, 34, 7, .7), 2)), (.02, .55, grains(.5, 26, caillou, 1.7))), .2, 1.0, 2500), 2)
# --- pas, sauts, corps
son('pas_pierre', .3, lambda: mets((0, 1, coup(.09, A(190, 260), 90, 42, 1.1)), (.035, .4, bruit(.05, 900, 4500) * env(.05, .003, 60))), 5)
son('pas_herbe', .3, lambda: mets((0, .8, bruit(.11, 500, 3800) * env(.11, .012, 34)), (0, .7, coup(.09, 130, 65, 40, .2)), (.02, .4, feuille())), 5)
son('pas_lourd', .55, lambda: mets((0, 1, coup(.2, 125, 48, 20, .5)), (.02, .35, eclat()), (.03, .3, caillou())), 4)
son('saut', .35, lambda: mets((0, 1, whoosh(.2, 320, 1100)), (0, .5, bruit(.09, 400, 2500) * env(.09, .004, 40))), 2)
son('reception', .5, lambda: mets((0, 1, coup(.2, 150, 55, 20, .8)), (.02, .4, bruit(.16, 300, 2600) * env(.16, .005, 22))), 2)
son('corps', .7, lambda: mets((0, 1, coup(.3, 130, 42, 12, .5)), (.09, .6, coup(.22, 110, 45, 16, .4)), (.03, .4, bruit(.35, 250, 2200) * env(.35, .01, 11)), (.05, .2, eclat())), 2)
son('elan', .55, lambda: whoosh(.3, 260, 1500), 3)
# --- magie commune
son('magie', .45, lambda: salle(mets((0, .7, monte(420 * A(.9, 1.1), 1100, .24)), (.05, .5, scintille(1100, .2, 6)), (0, .3, whoosh(.3, 1800, 5200))), .3, .7), 2)
son('eclair_impact', .5, lambda: mets((0, 1, coup(.18, 480, 130, 22, 1)), (.01, .6, scintille(1400, .18, 8)), (0, .4, whoosh(.2, 4200, 1200, .1))), 3)
# --- compétences, dans l'ordre A E R F
son('rugmar_0', .9, lambda: mets((0, .8, bruit(1.0, 28, 180) * bosse(1.0, .8, .4)), (.1, .9, grains(.8, 60, caillou, .8)), (.75, 1, coup(.4, 130, 38, 10, .8))))
son('rugmar_1', .85, lambda: mets((0, .7, grogne(82, .7)), (.05, .8, whoosh(.8, 130, 900, .6)), *[(.12 * i, .6, coup(.15, 120, 46, 22, .4)) for i in range(6)]))
son('rugmar_2', .8, lambda: salle(mets((0, 1, modes(170, 1.4, FER, 3.2)), (0, .9, coup(.3, 150, 45, 14, .9)), (.03, .4, modes(690, .8, FER, 6))), .25, 1.0))
son('rugmar_3', 1.0, lambda: salle(mets((0, .8, grogne(68, 1.0)), (.5, 1, boum(1.6, .7)), (.5, .9, grains(1.5, 90, caillou, .9)), *[(.55 + .09 * i, .55, coup(.25, 115, 40, 15, .5)) for i in range(12)]), .25, 1.8, 2500))
son('seve_0', .55, lambda: salle(mets((0, .7, monte(392, 587, .5)), (.12, .6, corde(587, 1.1, .4)), (.24, .6, corde(880, 1.1, .4)), (.1, .3, scintille(1174, .6, 9))), .4, 1.0))
son('seve_1', .7, lambda: mets((0, .8, grains(.9, 42, lambda: modes(A(180, 420), .09, BOIS, 40), .8)), (0, .6, grains(1.0, 70, feuille, .8)), (0, .7, bruit(.8, 40, 220) * bosse(.8, 1, .35)), (.3, .35, corde(294, 1.2, .3))))
son('seve_2', .6, lambda: salle(mets((0, 1, monte(1100, 392, .4)[::-1] * .8), (.05, .7, whoosh(.5, 2600, 420, .75)), (.42, .8, corde(784, 1.0, .5)), (.44, .6, corde(1174, 1.0, .5))), .4, .9))
son('seve_3', .85, lambda: salle(mets((0, .9, choeur(196, 2.0)), (.1, .8, choeur(294, 1.9)), (.2, .7, choeur(392, 1.8)), (.1, .4, scintille(1174, 1.6, 30)), (0, .5, modes(98, 2.2, CLOCHE, 1.6))), .45, 2.0))
son('orsane_0', .6, lambda: mets((0, .8, cri(1750, .38, 1.35)), (.3, .6, cri(1600, .5, 1.3)), *[(.1 + .15 * i, .35, bruit(.12, 200, 1600) * bosse(.12)) for i in range(5)]))
son('orsane_1', .7, lambda: mets((0, 1, coup(.16, 420, 90, 26, 1)), (.03, .5, grains(.55, 40, lambda: modes(A(1500, 2300), .05, FER, 60), 1)), (.02, .5, whoosh(.55, 3600, 900, .3)), (.55, .8, modes(480, .5, FER, 9))))
son('orsane_2', .55, lambda: mets((0, .6, grains(.25, 6, lambda: modes(A(700, 1300), .08, FER, 40))), (.3, 1, modes(620, .45, FER, 11)), (.3, .8, coup(.1, 380, 140, 34, 1))))
son('orsane_3', .98, lambda: salle(mets((0, .5, monte(110, 440, .7)), (.7, 1, boum(.9, 1.4)), (.7, .8, corde(55, 1.2, .8, .99)), (.7, .7, whoosh(.9, 7000, 500, .08))), .3, 1.6))
son('vesk_0', .55, lambda: salle(mets((0, .9, whoosh(.45, 3200, 260, .7)), (.1, .5, onde(glisse(220, 82, .5)) * bosse(.5)), (.38, .4, modes(1240, .5, CRISTAL, 9))), .4, .9))
son('vesk_1', .7, lambda: mets((0, 1, coup(.14, 340, 110, 26, 1.2)), (.03, .9, bruit(1.3, 700, 5200) * env(1.3, .03, 3)), (.03, .5, bruit(1.0, 80, 500) * env(1.0, .02, 4))))
son('vesk_2', .7, lambda: mets((0, .8, whoosh(.18, 900, 4600)), (.13, .9, modes(1500, .4, FER, 10)), (.15, .9, coup(.18, 260, 70, 22, 1)), (.2, .8, whoosh(.16, 1400, 5200)), (.27, .8, modes(1850, .4, FER, 10))))
son('vesk_3', .85, lambda: salle(mets(*[(.14 * i, .8, mets((0, .8, whoosh(.18, 800, 5000)), (.09, .8, modes(1300 + 260 * i, .4, FER, 9)))) for i in range(4)], (.5, .9, coup(.4, 170, 42, 11, .8)), (0, .5, onde(glisse(70, 140, .7)) * bosse(.7))), .35, 1.0))
son('tobrec_0', .75, lambda: mets(*[(.18 * i, .9, mets((0, .8, coup(.16, 260, 80, 24, 1)), (.03, .7, grains(.14, 12, caillou)))) for i in range(5)], (0, .4, bruit(1.0, 40, 240) * bosse(1.0))))
son('tobrec_1', .75, lambda: mets((0, .9, coup(.3, 130, 44, 12, .6)), (.02, .6, modes(210, .8, FER, 7)), (.35, .7, modes(520, .25, FER, 15)), (.48, .7, modes(610, .3, FER, 13))))
son('tobrec_2', .6, lambda: mets((0, 1, coup(.12, 240, 90, 28, .8)), (.02, .5, modes(840, .2, FER, 20)), (.12, .45, bruit(.9, 3500, 12000) * (.6 + .4 * np.sign(onde(17, .9))) * adsr(.9, .05, .2)), *[(.15 + .16 * i, .4, modes(1750, .05, BOIS, 60)) for i in range(5)]))
son('tobrec_3', .95, lambda: mets((0, .5, grains(.3, 8, eclat)), (.25, 1, sature(filtre(onde(glisse(38, 92, 1.7, .6)) * (1 + .6 * onde(glisse(14, 46, 1.7, .6))) + .4 * bruit(1.7, 100, 1500) * (1 + .7 * onde(glisse(14, 46, 1.7, .6))), 30, 2600), 3) * adsr(1.7, .1, .4))))
son('brannoc_0', .6, lambda: mets((0, 1, (onde(glisse(1500, 2250, .22, .6)) + .12 * bruit(.22, 1500, 5000)) * adsr(.22, .02, .03)), (.27, 1, (onde(glisse(2250, 1650, .34)) + .12 * bruit(.34, 1500, 5000)) * adsr(.34, .02, .1)), (.5, .5, grogne(120, .5))))
son('brannoc_1', .55, lambda: salle(mets((0, .8, grogne(140, .6)), (.35, .6, corde(294, 1.0, .3)), (.5, .6, corde(370, 1.0, .3)), (.65, .7, corde(440, 1.2, .3))), .3, .9))
son('brannoc_2', .6, lambda: mets((0, 1, (onde(glisse(1900, 1450, .18)) + .1 * bruit(.18, 1500, 5000)) * adsr(.18, .01, .04)), (.2, .8, grogne(105, .5)), *[(.35 + .11 * i, .5, coup(.12, 120, 55, 26, .3)) for i in range(5)]))
son('brannoc_3', .95, lambda: salle(mets((0, .9, cor(98, 1.4, .15, .5)), (.05, .8, cor(147, 1.3, .15, .5)), (.4, .8, cri(290, 1.2, 1.7)), (.6, .6, cri(370, 1.0, 1.6)), (.3, .7, grogne(80, 1.2))), .4, 1.6))
son('isaude_0', .8, lambda: mets((0, .7, cri(820, .35, 1.5)), *[(.07 * i, .7, coup(.12, 150, 55, 26, .5)) for i in range(8)], (.1, .9, whoosh(.65, 300, 2600, .7)), (.6, .5, modes(1100, .5, FER, 9))))
son('isaude_1', .75, lambda: mets((0, .8, cri(700, .4, 1.6)), (.05, 1, whoosh(.6, 220, 1500, .35)), *[(.2 + .17 * i, .5, bruit(.14, 150, 1300) * bosse(.14)) for i in range(4)]))
son('isaude_2', .55, lambda: mets((0, .9, whoosh(.3, 400, 1500)), (.25, .8, coup(.2, 150, 60, 20, .6)), (.28, .4, modes(420, .2, BOIS, 20)), (.4, .5, cri(900, .22, 1.25))))
son('isaude_3', .95, lambda: salle(mets((0, .9, cor(196, .35)), (.3, .9, cor(294, .9)), (.3, .6, cor(392, .9)), *[(.1 * i, .7, coup(.14, 145, 50, 22, .5)) for i in range(14)], (.2, .6, cri(760, .5, 1.6))), .35, 1.4))
son('quill_0', .55, lambda: salle(mets((0, .8, whoosh(.25, 1500, 5200)), (.12, .7, scintille(1568, .5, 14)), (.1, .4, monte(1568, 784, .4)[::-1])), .4, 1.0))
son('quill_1', .6, lambda: salle(mets((0, .8, whoosh(.3, 4600, 900)), (.3, .6, whoosh(.3, 900, 4600)), (.1, .5, onde(glisse(233, 466, .7)) * bosse(.7)), (.12, .4, onde(glisse(330, 220, .7)) * bosse(.7)), (.55, .7, scintille(1865, .3, 10))), .4, 1.1))
son('quill_2', .5, lambda: salle(mets((0, .8, whoosh(.25, 1200, 3600)), (.2, .8, modes(932, .5, CRISTAL, 9)), (.32, .7, modes(1108, .5, CRISTAL, 9)), (.44, .6, modes(880, .7, CRISTAL, 7))), .4, .9))
son('quill_3', .85, lambda: salle(mets((0, .6, whoosh(.8, 600, 6200, .7)), (.1, .9, grains(1.4, 60, glacon, .7)), (.0, .6, choeur(233, 1.8)), (.1, .5, choeur(349, 1.7)), *[(.2 * i, .5, modes(466 * r, 1.0, CRISTAL, 4)) for i, r in enumerate((1, 1.19, 1.5, 1.78, 2.38))]), .5, 1.9))
son('hjarn_0', .65, lambda: mets((0, .8, whoosh(.7, 5200, 1600, .3)), (.05, .9, grains(.7, 44, glacon, .8)), (0, .4, bruit(.8, 2500, 9000) * env(.8, .05, 4))))
son('hjarn_1', .85, lambda: salle(mets((0, .8, bruit(1.0, 35, 240) * bosse(1.0, 1, .5)), (.05, 1, grains(.95, 70, glacon, .7)), (.1, .6, grains(.8, 24, caillou, .7)), (.95, .9, modes(330, 1.2, CRISTAL, 4))), .3, 1.2))
son('hjarn_2', .75, lambda: salle(mets((0, .6, whoosh(.5, 900, 5600, .8)), (.5, 1, grains(.25, 34, glacon, 1.5)), (.5, .8, coup(.22, 300, 80, 18, 1)), (.52, .6, modes(1320, 1.0, CRISTAL, 5))), .35, 1.2))
son('hjarn_3', .97, lambda: salle(mets((0, 1, sature(coup(.8, 110, 30, 5, .8), 2)), (.02, .9, grains(1.6, 110, glacon, 1.1)), (.1, .8, whoosh(2.0, 260, 1300, .3)), (.05, .7, choeur(110, 2.2)), (.05, .6, choeur(165, 2.2)), (0, .5, modes(220, 2.4, CLOCHE, 1.6))), .45, 2.2))
son('rikka_0', .6, lambda: mets((0, .5, whoosh(.25, 500, 1600)), (.22, .8, coup(.14, 170, 80, 26, .5)), (.22, .9, grains(.25, 14, piece, 1.3))))
son('rikka_1', .6, lambda: salle(mets((0, .7, piece()), (.12, .6, bruit(.16, 2500, 9000) * env(.16, .02, 20)), (.3, .9, modes(415, .8, CLOCHE, 6)), (.3, .5, coup(.16, 210, 80, 22, .7))), .25, .8))
son('rikka_2', .65, lambda: mets((0, .7, bruit(.35, 300, 2600) * bosse(.35, 1.4, .3)), (.2, .7, modes(260, .2, BOIS, 20)), (.32, .7, modes(300, .2, BOIS, 20)), (.5, .9, modes(1568, .9, CLOCHE, 5)), (.62, .9, modes(2093, 1.0, CLOCHE, 5))))
son('rikka_3', .85, lambda: salle(mets((0, .8, grains(.5, 26, piece, .9)), (.45, .9, cor(262, .25)), (.65, .9, cor(262, .15)), (.8, 1, cor(392, .8)), *[(1.0 + .16 * i, .6, mets((0, 1, coup(.12, 150, 65, 28, .6)), (.01, .3, eclat()))) for i in range(6)]), .3, 1.2))
# --- annonces et interface
son('or', .45, lambda: mets((0, .8, piece()), (.06, 1, piece()), (.13, .6, piece())), 3)
son('clic', .35, lambda: mets((0, 1, modes(620, .08, BOIS, 45)), (0, .4, bruit(.015, 1500, 7000) * env(.015, .001, 150))))
son('survol', .16, lambda: modes(980, .05, BOIS, 60))
son('butin', .6, lambda: salle(mets(*[(.07 * i, .8, corde(f, .8, .6)) for i, f in enumerate((587, 740, 880, 1174))], (.2, .4, scintille(1760, .4, 9))), .35, .9))
son('capture', .8, lambda: salle(mets((0, 1, cor(294, .3)), (.26, 1, cor(440, .9)), (.26, .7, cor(587, .9)), (.26, .6, cor(147, .9)), (0, .7, coup(.5, 95, 48, 7, .3)), (.26, .8, coup(.6, 95, 48, 6, .3))), .4, 1.4))
son('perte', .75, lambda: salle(mets((0, 1, cor(311, .32)), (.28, 1, cor(208, .9)), (.28, .6, cor(247, .9)), (.28, .8, coup(.7, 80, 40, 5, .3))), .4, 1.4))
son('victoire', .9, lambda: salle(mets(*[(a, v, cor(f, d)) for a, f, d, v in ((0, 294, .22, 1), (.2, 370, .22, 1), (.4, 440, .22, 1), (.62, 587, 2.0, 1), (.62, 440, 2.0, .8), (.62, 370, 2.0, .7), (.62, 147, 2.0, .9))], (.6, .6, choeur(294, 2.2, .2)), (.6, .5, choeur(440, 2.2, .2)), *[(.62 + .11 * i, .5, coup(.3, 95, 50, 9, .3)) for i in range(5)], (1.25, 1, coup(.9, 90, 44, 4, .4)), (.62, .5, modes(294, 2.4, CLOCHE, 1.8))), .45, 2.0))
son('defaite', .85, lambda: salle(mets(*[(a, v, archet(f, d, .1, .5)) for a, f, d, v in ((0, 440, .6, 1), (.5, 392, .6, 1), (1.0, 349, .6, 1), (1.5, 294, 2.2, 1), (1.5, 175, 2.2, .8), (1.5, 147, 2.2, .9), (1.5, 73.4, 2.2, .9))], (1.5, .5, modes(147, 2.5, CLOCHE, 1.6)), (1.5, .8, coup(1.0, 75, 38, 4, .3))), .45, 2.0))
son('debut', .9, lambda: salle(mets((0, 1, cor(196, .55, .1)), (.5, 1, cor(294, 1.6, .1)), (.5, .7, cor(392, 1.6, .1)), (.5, .7, cor(98, 1.6, .1)), *[(a, .9, coup(.6, 95, 45, 6, .4)) for a in (0, .5, .75, 1.0)]), .45, 1.8))
son('victime', .85, lambda: mets((0, 1, sature(coup(.45, 130, 40, 9, .8), 1.8)), (.05, .7, modes(880, .6, FER, 7)), (.1, .6, corde(587, .8, .6)), (.2, .8, corde(880, .9, .6))))
son('mort', .85, lambda: salle(mets((0, 1, coup(.8, 120, 32, 5, .5)), (.05, .6, choeur(110, 1.4, .1, .8, ((400, 90, 1), (800, 110, .4)))), (0, .5, modes(147, 1.8, CLOCHE, 2.2))), .45, 1.5))
# --- ambiances, en boucle
def oiseaux(d=24):
    x = bruit(d, 120, 700, 2) * .16 * (.6 + .4 * onde(1 / 8, d)); x = np.pad(x, (0, F * 2))
    for _ in range(26):
        f = A(2400, 5200); i = int(A(0, d - 1.5) * F); g = A(.05, .3)
        for k in range(alea.integers(2, 7)):
            e = A(.05, .12); y = onde(glisse(f * A(.9, 1.1), f * A(.8, 1.35), e)) * bosse(e, 1) * g; x[i:i + len(y)] += y; i += int((e + A(.03, .1)) * F)
    return boucle(x[:d * F])
def mer(d=24): x = t(d); return boucle(bruit(d, 60, 900, 2) * (.25 + .75 * np.sin(np.pi * x / 6) ** 4) + .35 * bruit(d, 900, 5000, 2) * np.sin(np.pi * x / 6 - .5) ** 8)
def vent(d=20): x = t(d); return boucle(bruit(d, 90, 520, 3) * (.55 + .45 * np.sin(2 * np.pi * x / 9)) + .5 * filtre(balaye(d, 420, 520, .12), 200, 900) * (.5 + .5 * np.sin(2 * np.pi * x / 6.7 + 1)) ** 2)
def grillons(d=20):
    x = t(d); y = bruit(d, 80, 420, 3) * .5
    for f, r, p in ((4300, 2.2, 0), (4750, 1.7, 1), (3900, 2.9, 2)): y += .1 * np.sin(2 * np.pi * f * x) * (np.sin(2 * np.pi * 30 * x) > 0) * (np.sin(2 * np.pi * r * x / 2 + p) > .1) * (.4 + .6 * np.sin(2 * np.pi * x / 10 + p) ** 2)
    return boucle(y)
def braises(d=20): return boucle(np.pad(bruit(d, 25, 180, 2) * .6, (0, 0)) + .5 * grains(d - .6, 160, lambda: bruit(.03, 800, 7000) * env(.03, .001, 120)))
for n, f in (('amb_oiseaux', oiseaux), ('amb_mer', mer), ('vent', vent), ('amb_nuit', grillons), ('amb_braises', braises)): son(n, .3, f)
if __name__ == '__main__':
    for n, (v, f, k) in S.items():
        if len(sys.argv) > 1 and not any(n.startswith(a) for a in sys.argv[1:]): continue
        for i in range(k): ecrire(n + (f'_v{i + 1}' if k > 1 else ''), f(), v, i == 0)
