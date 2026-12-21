"""Instruments et filtres communs aux bruitages (bruitages.py) et à la musique (musique.py). Tout est calculé : aucun enregistrement, aucun droit d'auteur."""
import os, wave
import numpy as np
ICI = os.path.dirname(os.path.abspath(__file__)); J = ICI + '/../prototype/sons/'; os.makedirs(J, exist_ok=True)
F = 44100
alea = np.random.default_rng(11)
def t(d): return np.arange(int(d * F)) / F
def norme(x): return x / (np.abs(x).max() + 1e-9)
def filtre(x, bas=0, haut=0, pente=4):
    """Passe-haut à « bas » Hz, passe-bas à « haut » Hz."""
    s = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / F) + 1e-9
    if bas: s = s / (1 + (bas / f) ** pente)
    if haut: s = s / (1 + (f / haut) ** pente)
    return np.fft.irfft(s, len(x))
def bruit(d, bas, haut, pente=4): return norme(filtre(alea.standard_normal(int(d * F)), bas, haut, pente))
def env(d, monte=.004, chute=6.0):
    x = t(d); return np.minimum(1, x / monte) * np.exp(-x * chute) * np.minimum(1, (d - x) / .012).clip(0)
def bosse(d, p=1.5, pic=.5):
    """Monte jusqu'à « pic » (part de la durée), puis redescend."""
    x = t(d) / d; return np.where(x < pic, x / pic, (1 - x) / (1 - pic)).clip(0, 1) ** p
def onde(f, d=None):
    """Sinus dont la fréquence peut être un tableau."""
    f = np.full(int(d * F), float(f)) if np.isscalar(f) else f; return np.sin(2 * np.pi * np.cumsum(f) / F)
def glisse(f0, f1, d, courbe=1.0): x = (t(d) / d) ** courbe; return f0 * (f1 / f0) ** x
def balaye(d, f0, f1, large=.5, courbe=1.0):
    """Souffle dont la couleur glisse de f0 à f1 : bruit multiplié par une porteuse, donc vraiment mobile."""
    b = filtre(alea.standard_normal(int(d * F)), 0, max(f0, f1) * large * .5); f = glisse(f0, f1, d, courbe)
    p = 2 * np.pi * np.cumsum(f) / F; c = filtre(alea.standard_normal(int(d * F)), 0, max(f0, f1) * large * .5); return norme(b * np.sin(p) + c * np.cos(p))
def mets(*l):
    """Mélange : (début en secondes, volume, son)."""
    n = max(int(a * F) + len(s) for a, _, s in l); x = np.zeros(n)
    for a, v, s in l: i = int(a * F); x[i:i + len(s)] += v * s
    return x
def modes(f, d, l, chute=8.0, monte=.001):
    """Corps frappé : partiels (rapport, volume), les aigus s'éteignent plus vite."""
    x = t(d); return norme(sum(v * np.sin(2 * np.pi * f * r * x + alea.random() * 6) * np.exp(-x * chute * r ** .7) for r, v in l) * np.minimum(1, x / monte))
FER = ((1, 1), (1.47, .5), (2.09, .7), (2.76, .6), (3.9, .4), (5.4, .45), (6.8, .3), (8.93, .25), (11.3, .15))
BOIS = ((1, 1), (2.3, .5), (3.9, .25), (5.2, .12))
CLOCHE = ((.5, .5), (1, 1), (1.19, .6), (1.5, .4), (2, .7), (2.51, .3), (2.66, .3), (3.01, .3), (4.16, .2))
CRISTAL = ((1, 1), (2.32, .5), (4.25, .4), (6.63, .25), (9.38, .15))
def coup(d=.3, f0=160, f1=45, chute=14, clic=.5):
    """Choc sourd : la hauteur tombe très vite, avec un claquement au départ."""
    x = t(d); f = f1 + (f0 - f1) * np.exp(-x * 38); return norme(onde(f) * np.exp(-x * chute) * np.minimum(1, x / .001) + clic * bruit(d, 400, 5000) * np.exp(-x * 90))
def grains(d, n, fait, dense=1.0):
    """Beaucoup de petits sons au hasard dans la durée : gravats, feuilles, glace, pièces."""
    x = np.zeros(int((d + .6) * F))
    for _ in range(n):
        s = fait(); i = int(alea.random() ** dense * d * F); s = s[:len(x) - i]; x[i:i + len(s)] += s * alea.uniform(.3, 1)
    return norme(x)
def salle(x, force=.25, d=.9, clair=5000):
    """Réverbération par convolution."""
    r = bruit(d, 180, clair, 2) * np.exp(-t(d) * 5.5 / d); n = len(x) + len(r); y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(r, n), n)
    z = np.zeros(n); z[:len(x)] = x; return z + force * norme(y) * np.abs(x).max()
def sature(x, k=2.0): return np.tanh(norme(x) * k) / np.tanh(k)
def corde(f, d, clair=.5, chute=.996):
    """Corde pincée (Karplus-Strong), calculée par paquets d'une période."""
    n = max(2, int(round(F / f))); m = int(d * F); b = filtre(alea.uniform(-1, 1, n * 4), 0, 2500 + 9000 * clair)[:n]; b = b - b.mean(); y = np.zeros(m + n); y[:n] = b
    for i in range(n, m, n):
        p = y[i - n:i]; q = chute * .5 * (p + np.roll(p, 1)); q = (.35 + .4 * clair) * chute * p + (.65 - .4 * clair) * q; y[i:i + n] = q[:len(y[i:i + n])]
    y = y[:m] * np.minimum(1, (d - t(d)[:m]) / .05).clip(0); return norme(y)
def adsr(d, a, r): x = t(d); return np.minimum(1, x / a) * np.minimum(1, (d - x) / r).clip(0)
def archet(f, d, a=.18, r=.3, voix=5, clair=2600, vib=.0035):
    """Ensemble de cordes : plusieurs dents de scie un peu désaccordées."""
    x = t(d); y = np.zeros(len(x))
    for k in range(voix):
        g = f * (1 + alea.uniform(-.0035, .0035)) * (1 + vib * np.sin(2 * np.pi * alea.uniform(4.6, 5.8) * x + alea.random() * 6)); p = np.cumsum(g) / F + alea.random(); y += 2 * (p % 1) - 1
    return norme(filtre(y, f * .7, clair, 3)) * adsr(d, a, r)
def cor(f, d, a=.07, r=.2, clair=1.0):
    """Cuivre : plus il souffle fort, plus il brille."""
    x = t(d); e = adsr(d, a, r); y = np.zeros(len(x))
    for h in range(1, 13):
        if f * h < 9000: y += np.sin(2 * np.pi * np.cumsum(f * h * (1 + .003 * np.sin(2 * np.pi * 5 * x) * np.minimum(1, x))) / F) / h ** .9 * e ** (1 + h * .35 / clair)
    return norme(y)
def flute(f, d, a=.06, r=.12):
    x = t(d); v = 1 + .006 * np.sin(2 * np.pi * 5.2 * x) * np.minimum(1, x / .4); p = 2 * np.pi * np.cumsum(f * v) / F
    y = np.sin(p) + .28 * np.sin(2 * p) + .1 * np.sin(3 * p) + .1 * filtre(alea.standard_normal(len(x)), f * .8, f * 3); return norme(y) * adsr(d, a, r)
def choeur(f, d, a=.5, r=.6, voyelle=((700, 110, 1), (1150, 130, .6), (2700, 200, .25))):
    """Voix d'hommes tenues : dents de scie dans les formants d'une voyelle."""
    x = t(d); y = np.zeros(len(x))
    for k in range(7):
        g = f * (1 + alea.uniform(-.006, .006)) * (1 + .005 * np.sin(2 * np.pi * alea.uniform(4.5, 6) * x + alea.random() * 6)); y += 2 * ((np.cumsum(g) / F + alea.random()) % 1) - 1
    s = np.fft.rfft(y); q = np.fft.rfftfreq(len(y), 1 / F); s *= sum(v * np.exp(-((q - c) / w) ** 2) for c, w, v in voyelle) + .02; return norme(np.fft.irfft(s, len(y))) * adsr(d, a, r)
def ecrire(n, x, v=1.0, dire=True):
    """Mono (n,) ou stéréo (n, 2)."""
    x = x / np.abs(x).max() * v
    with wave.open(f'{J}{n}.wav', 'wb') as w: w.setnchannels(1 if x.ndim == 1 else 2); w.setsampwidth(2); w.setframerate(F); w.writeframes((x * 32767).astype('<i2').tobytes())
    if dire: print(f'{n:14s} {len(x) / F:5.2f} s  niveau {np.sqrt((x ** 2).mean()):.3f}')
def boucle(x, f=2.0):
    """Fond la fin dans le début, pour une ambiance qui tourne sans couture."""
    m = int(f * F); n = len(x) - m; k = np.linspace(0, 1, m)
    if x.ndim == 2: k = k[:, None]
    z = x[:n].copy(); z[:m] = z[:m] * np.sqrt(k) + x[n:] * np.sqrt(1 - k); return z
