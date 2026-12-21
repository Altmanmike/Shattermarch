"""python musique.py [menu|match] : la musique, composée et jouée par calcul -> prototype/sons/mus_*.ogg (ffmpeg pour la compression).
« mus_calme » et « mus_combat » ont la même durée et le même tempo : le jeu les lance ensemble et monte la seconde pendant les combats."""
import subprocess, sys
from outils import *
DO = {'C': -9, 'D': -7, 'E': -5, 'F': -4, 'G': -2, 'A': 0, 'B': 2}
def hz(n):
    """'D4', 'Bb3', 'F#5' -> fréquence."""
    k = DO[n[0]] + n.count('#') - n[1:].count('b'); return 440 * 2 ** (k / 12 + int(n[-1]) - 4)
memo = {}
def joue(f, *a, k=4, **kw):
    """Garde quelques prises de chaque note, pour ne pas tout recalculer ni répéter exactement la même."""
    c = (f.__name__, a, tuple(sorted(kw.items()))); l = memo.setdefault(c, [])
    if len(l) < k: l.append(f(*a, **kw)); return l[-1]
    return l[alea.integers(len(l))]
class Piece:
    def __init__(s, bpm, mesures, temps=4):
        s.b = 60 / bpm; s.temps = temps; s.d = mesures * temps * s.b; s.n = int(s.d * F); s.pistes = {}
    def pose(s, piste, quand, x, v=1.0, pan=0.0, flou=.008):
        """« quand » en temps depuis le début ; ce qui dépasse la fin revient au début : la boucle n'a pas de couture."""
        p = s.pistes.setdefault(piste, np.zeros((s.n, 2))); i = int((quand * s.b + alea.uniform(-flou, flou)) * F) % s.n; g = np.stack([x * np.cos((pan + 1) * np.pi / 4), x * np.sin((pan + 1) * np.pi / 4)], 1) * v
        while len(g): m = min(len(g), s.n - i); p[i:i + m] += g[:m]; g = g[m:]; i = 0
    def mixe(s, volumes, echo=.3, d=2.6):
        x = sum(s.pistes[k] * v / (np.sqrt((s.pistes[k] ** 2).mean()) * 8 + 1e-9) for k, v in volumes.items() if k in s.pistes); y = np.zeros_like(x)
        for c in (0, 1):                      # salle tournante elle aussi : la queue de réverbération retombe sur le début
            r = bruit(d, 200, 4200, 2) * np.exp(-t(d) * 5.5 / d); r[:int(.012 * F)] = 0; z = np.zeros(s.n); z[:len(r)] = r; y[:, c] = np.fft.irfft(np.fft.rfft(x[:, c]) * np.fft.rfft(z), s.n)
        x = x + echo * y / np.sqrt((y ** 2).mean()) * np.sqrt((x ** 2).mean()); x = x / np.sqrt((x ** 2).mean()) * .16; return np.tanh(x * 1.1) / 1.1
def tambour(f=72, d=.7): x = t(d); return norme(onde(f * (1 + .9 * np.exp(-x * 30))) * np.exp(-x * 6.5) + .35 * bruit(d, 90, 900) * np.exp(-x * 26))
def cadre(f=190): return norme(coup(.22, f * 1.4, f, 17, .4) + .3 * bruit(.22, 900, 5000) * env(.22, .001, 30))
def tic(): return bruit(.06, 4500, 12000) * env(.06, .002, 60)
def timbale(f): x = t(1.6); return norme(sum(v * np.sin(2 * np.pi * f * r * x) * np.exp(-x * c) for r, v, c in ((1, 1, 2.2), (1.5, .5, 3), (1.98, .4, 4), (2.44, .25, 5))) + .4 * bruit(1.6, 60, 1500) * np.exp(-x * 30))
def luth(n, d=1.6): return corde(hz(n), d, .45, .9965)
def harpe(n, d=2.6): return corde(hz(n), d, .28, .9985)
ACC = {'Dm': 'D F A', 'C': 'C E G', 'Bb': 'Bb D F', 'F': 'F A C', 'Gm': 'G Bb D', 'A': 'A C# E', 'Am': 'A C E', 'G': 'G B D'}
def voix(acc, bas):
    """Trois notes de l'accord, rangées au-dessus de « bas »."""
    r = []
    for n in ACC[acc].split():
        o = 1
        while hz(n + str(o)) < hz(bas): o += 1
        r.append(n + str(o))
    return sorted(r, key=hz)
def chante(p, piste, f, notes, debut, v=1.0, pan=0.0, lie=.96, **kw):
    q = debut
    for n, l in notes:
        if n != '-': p.pose(piste, q, joue(f, hz(n), round(l * p.b * lie + .12, 3), k=2, **kw), v, pan, .012)
        q += l
def lire(s): return [(a.split(':')[0], float(a.split(':')[1])) for a in s.split()]
# --- menu : trois temps, harpe, cordes, puis une flûte qui raconte le thème
THEME = ['D5:2 A4:1', 'C5:1.5 Bb4:.5 A4:1', 'F4:1 G4:1 A4:1', 'G4:3', 'D5:2 E5:1', 'F5:1.5 E5:.5 D5:1', 'C5:1 A4:1 C5:1', 'D5:3',
         'F5:2 G5:1', 'A5:1.5 G5:.5 F5:1', 'E5:1 F5:1 G5:1', 'E5:2 C5:1', 'D5:1 F5:1 E5:1', 'D5:1.5 C5:.5 Bb4:1', 'A4:1 C#5:1 E5:1', 'D5:3']
SUITE = 'Dm F Bb C Dm Bb F Am F Dm C C Bb Gm A Dm'.split()
def menu():
    p = Piece(84, 48, 3)
    for m in range(48):
        a = SUITE[m % 16]; q = m * 3; g = voix(a, 'D3'); h = voix(a, 'A3')
        for i, n in enumerate((g[0], h[0], h[1], h[2], h[1], h[0])): p.pose('harpe', q + i * .5, joue(harpe, n), 1 if i == 0 else .62, -.35 + .12 * i)
        if m >= 4 and (m % 48) < 46:
            for i, n in enumerate(voix(a, 'A2')): p.pose('cordes', q, joue(archet, hz(n), round(3 * p.b + .5, 3), .5, .6, k=2, clair=1500), .8, (-.5, .1, .5)[i], .02)
        p.pose('basse', q, joue(archet, hz(voix(a, 'D2')[0] if a != 'Dm' else 'D2'), round(3 * p.b + .3, 3), .15, .5, k=2, voix=3, clair=600), 1, 0, .01)
        if m >= 32:
            p.pose('tambour', q, joue(tambour), .9); p.pose('tambour', q + 2, joue(cadre), .35, .3); p.pose('tambour', q + 1, joue(cadre), .25, -.3)
            for i, n in enumerate(voix(a, 'D4')): p.pose('voix', q, joue(choeur, hz(n), round(3 * p.b + .5, 3), k=2), .6, (-.6, 0, .6)[i], .03)
    for i, s in enumerate(THEME): chante(p, 'flute', flute, lire(s), (16 + i) * 3, 1, .15); chante(p, 'flute', flute, lire(s), (32 + i) * 3, .8, .15); chante(p, 'cor', cor, [(n[:-1] + str(int(n[-1]) - 1) if n != '-' else n, l) for n, l in lire(s)], (32 + i) * 3, .8, -.25)
    return p.mixe({'harpe': 1, 'cordes': .55, 'basse': .6, 'flute': .62, 'voix': .4, 'cor': .42, 'tambour': .55}, .42, 3.2)
# --- match : quatre temps, luth et cordes ; la couche de combat ajoute tambours, cordes hachées, cors et chœur
MARCHE = 'Dm Dm C C Bb Bb C C Dm F C Gm Bb C Dm Dm'.split()
AIR = ['A4:3 G4:1', 'F4:2 D4:2', 'E4:3 F4:1', 'G4:4', 'F4:3 G4:1', 'A4:2 Bb4:2', 'G4:2 E4:2', 'C5:4', 'D5:3 C5:1', 'A4:2 F4:2', 'G4:3 A4:1', 'Bb4:2 A4:1 G4:1', 'F4:2 G4:2', 'E4:2 C4:2', 'D4:4', '-:4']
def match():
    p = Piece(104, 32); c = Piece(104, 32)
    for m in range(32):
        a = MARCHE[m % 16]; q = m * 4; g = voix(a, 'A2'); h = voix(a, 'D3'); fond = voix(a, 'A1')[0] if a != 'Dm' else 'D2'
        for i, k in enumerate((0, 1, 2, 1, 0, 2, 1, 2)):
            if m % 8 != 7 or i < 5: p.pose('luth', q + i * .5, joue(luth, h[k] if i % 4 else g[0]), 1 if i % 4 == 0 else .6, -.3 if i % 2 else .3)
        for i, n in enumerate(g): p.pose('cordes', q, joue(archet, hz(n), round(4 * p.b + .6, 3), .7, .8, k=2, clair=1300), .8, (-.5, .1, .5)[i], .02)
        p.pose('tambour', q, joue(tambour, 66), .8); p.pose('tambour', q + 2.5, joue(cadre, 150), .35, .25)
        for i in range(8): p.pose('tic', q + i * .5, joue(tic), .5 if i % 2 else .25, .4)
        # combat
        for i in range(16):
            if i % 4 != 3 or m % 2: c.pose('hache', q + i * .25, joue(archet, hz(fond) * (2 if i % 8 in (3, 6) else 1), .2, .01, .06, k=4, voix=4, clair=2400), 1 if i % 4 == 0 else .6, -.2 + .4 * (i % 2), .004)
        for i, v in ((0, 1), (.75, .55), (1.5, .8), (2, 1), (2.75, .55), (3.25, .6), (3.5, .75)): c.pose('grands', q + i, joue(tambour, 58, .9), v, -.2 if i % 1 else .1, .004)
        for i, v in ((1, .8), (3, .9), (3.75, .4)): c.pose('grands', q + i, joue(cadre, 210), v, .35, .004)
        if m % 4 == 0: c.pose('timbale', q, joue(timbale, hz('D2')), 1)
        if m % 8 == 7:
            for i in range(8): c.pose('timbale', q + 2 + i * .25, joue(timbale, hz('A1')), .35 + .08 * i, .1, .004)
        for i, n in enumerate(voix(a, 'A3')): c.pose('voix', q, joue(choeur, hz(n), round(4 * p.b + .4, 3), .25, .5, k=2), .8, (-.6, 0, .6)[i], .02)
    for i, s in enumerate(AIR):
        chante(p, 'flute', flute, lire(s), (16 + i) * 4, .8, .2)
        for r in (0, 16): chante(c, 'cors', cor, [(n[:-1] + str(int(n[-1]) - 1) if n != '-' else n, l) for n, l in lire(s)], (r + i) * 4, 1, -.2); chante(c, 'cors', cor, lire(s), (r + i) * 4, .4 if r else .15, .3)
    return p.mixe({'luth': 1, 'cordes': .6, 'tambour': .42, 'tic': .12, 'flute': .42}, .35), c.mixe({'hache': .75, 'grands': 1, 'timbale': .6, 'voix': .5, 'cors': .7}, .28, 2.0)
def sortir(n, x):
    ecrire(n, x, .8); subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f'{J}{n}.wav', '-c:a', 'libvorbis', '-q:a', '5', f'{J}{n}.ogg'], check=True); os.remove(f'{J}{n}.wav')
if __name__ == '__main__':
    quoi = sys.argv[1:] or ['menu', 'match']
    if 'menu' in quoi: sortir('mus_menu', menu())
    if 'match' in quoi: a, b = match(); sortir('mus_calme', a); sortir('mus_combat', b)
