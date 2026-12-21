"""python construire.py : fabrique tous les sons du jeu par calcul -> prototype/sons/*.wav (aucun enregistrement, aucun droit d'auteur)"""
import os, sys, wave
import numpy as np
ICI = os.path.dirname(os.path.abspath(__file__)); J = ICI + '/../prototype/sons/'; os.makedirs(J, exist_ok=True)
F = 44100; alea = np.random.default_rng(7)
def t(d): return np.arange(int(d * F)) / F
def bruit(d, bas, haut):
    """Bruit filtré entre deux fréquences, bords doux."""
    n = int(d * F); s = np.fft.rfft(alea.standard_normal(n)); f = np.fft.rfftfreq(n, 1 / F) + 1e-9
    s *= 1 / (1 + (bas / f) ** 4) / (1 + (f / haut) ** 4); x = np.fft.irfft(s, n); return x / np.abs(x).max()
def env(d, monte=.004, chute=6.0):
    x = t(d); return np.minimum(1, x / monte) * np.exp(-x * chute) * np.minimum(1, (d - x) / .012).clip(0)
def note(f, d, harmoniques=((1, 1), (2, .4), (3, .2)), vib=0.0):
    x = t(d); p = 2 * np.pi * np.cumsum(f * (1 + vib * np.sin(2 * np.pi * 5.5 * x))) / F
    return sum(a * np.sin(h * p) for h, a in harmoniques)
def glisse(f0, f1, d):
    x = t(d); f = f0 * (f1 / f0) ** (x / d); return np.sin(2 * np.pi * np.cumsum(f) / F)
def mets(*l):
    """Mélange : (début en secondes, volume, son)."""
    n = max(int(a * F) + len(s) for a, _, s in l); x = np.zeros(n)
    for a, v, s in l: i = int(a * F); x[i:i + len(s)] += v * s
    return x
def salle(x, force=.25, d=.9):
    """Petite réverbération."""
    r = bruit(d, 200, 5000) * np.exp(-t(d) * 6); n = len(x) + len(r); y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(r, n), n)
    z = np.zeros(n); z[:len(x)] = x; return z + force * y / np.abs(y).max() * np.abs(x).max()
def cuivre(f, d): return note(f, d, [(h, 1 / h ** 1.15) for h in range(1, 9)], .004) * np.minimum(1, t(d) / .06) * np.minimum(1, (d - t(d)) / .18)
METAL = ((1, 1), (2.76, .7), (5.4, .45), (8.93, .25), (11.3, .15))
def sort_(base, d): return sum(note(base * k, d, ((1, 1), (2, .3))) * np.sin(np.pi * t(d) / d) ** 1.5 for k in (1, 1.5, 2, 2.52)) / 4
S = {
 'lance': (.5, bruit(.22, 700, 4200) * np.sin(np.pi * t(.22) / .22) ** 2),
 'dague': (.5, mets((0, .7, bruit(.2, 1800, 8000) * np.sin(np.pi * t(.2) / .2) ** 2), (.02, .25, note(2100, .22, METAL) * env(.22, .004, 18)))),
 'arbalete': (.75, mets((0, 1, bruit(.1, 150, 2500) * env(.1, .001, 45)), (0, .8, glisse(240, 80, .16) * env(.16, .001, 20)), (.02, .4, bruit(.25, 1200, 6000) * env(.25, .02, 14)))),
 'magie': (.45, salle(mets((0, .6, glisse(500, 1250, .28) * env(.28, .02, 9)), (.03, .4, glisse(760, 1900, .25) * env(.25, .02, 10)), (0, .15, bruit(.28, 3000, 9000) * env(.28, .05, 10))), .3, .5)),
 'elan': (.6, bruit(.26, 250, 1900) * np.sin(np.pi * t(.26) / .26) ** 2),
 'choc': (.8, mets((0, 1, glisse(170, 55, .18) * env(.18, .001, 18)), (0, .5, bruit(.09, 300, 3500) * env(.09, .001, 40)))),
 'metal': (.6, mets((0, .8, note(620, .4, METAL) * env(.4, .001, 13)), (0, .4, bruit(.05, 2000, 9000) * env(.05, .001, 70)))),
 'touche': (.35, mets((0, 1, note(1500, .06, ((1, 1), (2, .3))) * env(.06, .001, 60)))),
 'explosion': (.95, mets((0, 1, bruit(1.1, 25, 420) * env(1.1, .003, 4.5)), (0, .9, glisse(110, 32, .6) * env(.6, .002, 5)), (0, .35, bruit(.5, 400, 5000) * env(.5, .002, 11)))),
 'mur': (.8, mets(*[(a, v, mets((0, 1, bruit(.3, 60, 700) * env(.3, .002, 14)), (0, .7, glisse(120, 45, .25) * env(.25, .002, 14)))) for a, v in ((0, 1), (.09, .6), (.2, .45), (.3, .25))])),
 'or': (.4, mets((0, .7, note(2093, .3, ((1, 1), (2.4, .4), (4.1, .2))) * env(.3, .001, 16)), (.07, 1, note(2794, .4, ((1, 1), (2.4, .4), (4.1, .2))) * env(.4, .001, 12)))),
 'sort': (.5, salle(sort_(330, .55), .4, .7)),
 'ultime': (.85, salle(mets((0, 1, sort_(165, 1.1)), (.1, .7, cuivre(220, .8)), (.1, .5, cuivre(330, .8)), (0, .8, glisse(60, 130, .9) * env(.9, .2, 2))), .4, 1.2)),
 'capture': (.75, salle(mets((0, 1, cuivre(261.6, .32)), (.28, 1, cuivre(392, .75)), (.28, .6, cuivre(523.2, .75))), .35, 1.2)),
 'perte': (.7, salle(mets((0, 1, cuivre(311.1, .32)), (.28, 1, cuivre(207.6, .8)), (.28, .5, cuivre(246.9, .8))), .35, 1.2)),
 'victoire': (.85, salle(mets(*[(a, v, cuivre(f, d)) for a, f, d, v in ((0, 261.6, .25, 1), (.22, 329.6, .25, 1), (.44, 392, .25, 1), (.66, 523.2, 1.3, 1), (.66, 392, 1.3, .7), (.66, 659.2, 1.3, .6), (.66, 130.8, 1.3, .8))]), .4, 1.5)),
 'defaite': (.8, salle(mets(*[(a, v, cuivre(f, d)) for a, f, d, v in ((0, 392, .4, 1), (.36, 349.2, .4, 1), (.72, 311.1, .4, 1), (1.08, 261.6, 1.4, 1), (1.08, 155.6, 1.4, .8), (1.08, 130.8, 1.4, .8))]), .4, 1.5)),
 'debut': (.85, salle(mets((0, 1, cuivre(196, .5)), (.45, 1, cuivre(293.7, 1.2)), (.45, .6, cuivre(392, 1.2)), (0, .8, glisse(70, 45, .5) * env(.5, .002, 7)), (.45, .9, glisse(70, 45, .6) * env(.6, .002, 6))), .4, 1.5)),
 'victime': (.8, mets((0, 1, glisse(95, 45, .35) * env(.35, .002, 9)), (.08, .6, note(784, .35, ((1, 1), (2, .4))) * env(.35, .002, 10)), (.2, .8, note(1174.7, .5, ((1, 1), (2, .4))) * env(.5, .002, 8)))),
 'mort': (.8, salle(mets((0, 1, glisse(300, 70, .9) * env(.9, .01, 3.2)), (0, .5, bruit(.9, 80, 600) * env(.9, .01, 4))), .4, 1.0)),
 'clic': (.35, mets((0, 1, note(880, .05, ((1, 1), (3, .3))) * env(.05, .001, 70)), (0, .4, bruit(.02, 1500, 7000) * env(.02, .001, 150)))),
}
def vent():
    """Ambiance en boucle de 16 s : la fin est fondue dans le début."""
    d, f = 16, 2; x = bruit(d + f, 90, 650); y = bruit(d + f, 500, 1800); u = t(d + f)
    x = x * (.6 + .4 * np.sin(2 * np.pi * u / 8)) + .35 * y * (.5 + .5 * np.sin(2 * np.pi * u / 5.33 + 1))
    n, m = d * F, f * F; k = np.linspace(0, 1, m); z = x[:n].copy(); z[:m] = z[:m] * np.sqrt(k) + x[n:] * np.sqrt(1 - k); return z
S['vent'] = (.3, vent())
for n, (v, x) in S.items():
    x = x / np.abs(x).max() * v
    with wave.open(f'{J}{n}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(F); w.writeframes((x * 32767).astype('<i2').tobytes())
    print(f'{n:10s} {len(x) / F:5.2f} s  niveau {np.sqrt((x ** 2).mean()):.3f}  fin {abs(x[-40:]).max():.4f}')
