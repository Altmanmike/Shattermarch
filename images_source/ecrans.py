"""Grandes images peintes -> prototype/images : écrans (logo, fonds, chargements), signes blancs, cadres, continents. python ecrans.py"""
import glob, os, numpy as np
from PIL import Image, ImageFilter
ICI = os.path.dirname(os.path.abspath(__file__)) + '/'; E = ICI + 'ecrans/'; J = ICI + '../prototype/images/'
lire = lambda n: Image.open(E + n + '.png').convert('RGB')
def sans_noir(im, bas=.03, haut=.16):
    """Fond noir -> transparent ; les couleurs gardent leur éclat."""
    a = np.asarray(im, float) / 255; m = a.max(2); k = np.clip((m - bas) / (haut - bas), 0, 1); k = k * k * (3 - 2 * k)
    return Image.fromarray((np.dstack([np.clip(a / np.maximum(k, .35)[..., None], 0, 1), k]) * 255).astype('uint8'))
# logo : rogné ; l'intérieur sombre des lettres reste plein grâce à un masque élargi puis lissé
im = lire('logo'); a = np.asarray(im.convert('L'), float); y, x = np.nonzero(a > 40); b = (max(0, x.min() - 12), max(0, y.min() - 12), min(im.width, x.max() + 12), min(im.height, y.max() + 12))
m = Image.fromarray(((a > 26) * 255).astype('uint8')).filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9)).filter(ImageFilter.GaussianBlur(1.5)); l = sans_noir(im); l.putalpha(Image.fromarray(np.maximum(np.asarray(l.split()[3]), np.asarray(m)))); c = im.convert('RGBA'); c.putalpha(l.split()[3]); c.crop(b).save(J + 'ecrans/logo.png'); print('logo', c.crop(b).size)
for n in ['fond_menu', 'affiche', 'fond_boutique'] + [os.path.basename(p)[:-4] for p in glob.glob(E + 'charge_*.png')]: lire(n).save(J + f'ecrans/{n}.jpg', quality=93)
for n in ('brisemarche', 'givrombre', 'solambre'): lire('continent_' + n).resize((1000, 560), Image.LANCZOS).save(J + f'continents/{n}_peint.png')
# signes : blanc sur noir -> blanc et transparence
im = lire('ic_signes'); a = np.asarray(im, float); W, H = im.size
blanc = a.min(2) > 250
def cases(v, n):
    r = []; d = None
    for i, t in enumerate(list(v) + [True]):
        if not t and d is None: d = i
        elif t and d is not None:
            if i - d > 60: r.append((d, i))
            d = None
    assert len(r) == n, r; return r
for i, n in enumerate('piece epee bouclier coeur botte crane drapeau sablier sac tour goutte couronne'.split()):
    X = cases(blanc.mean(0) > .9, 4); Y = cases(blanc.mean(1) > .9, 3); x, y = X[i % 4], Y[i // 4]
    g = np.asarray(im.crop((x[0] + 5, y[0] + 5, x[1] - 5, y[1] - 5)).convert('L').resize((128, 128), Image.LANCZOS), float); k = np.clip((g - 30) / 190, 0, 1) * 255
    Image.fromarray(np.dstack([np.full((128, 128, 3), 255.0), k]).astype('uint8')).save(J + f'signes/{n}.png')
# cadres : chaque élément est un bloc séparé du fond noir
im = lire('cadres'); a = np.asarray(im.convert('L'), float) > 14; p = np.asarray(Image.fromarray((a * 255).astype('uint8')).filter(ImageFilter.MaxFilter(7))) > 0
vu = np.zeros(p.shape, bool); L = []
for y0 in range(0, p.shape[0], 8):
    for x0 in range(0, p.shape[1], 8):
        if p[y0, x0] and not vu[y0, x0]:
            q = [(y0, x0)]; vu[y0, x0] = True; ys, xs = [], []
            while q:
                y, x = q.pop(); ys.append(y); xs.append(x)
                for dy, dx in ((4, 0), (-4, 0), (0, 4), (0, -4)):
                    u, v = y + dy, x + dx
                    if 0 <= u < p.shape[0] and 0 <= v < p.shape[1] and p[u, v] and not vu[u, v]: vu[u, v] = True; q.append((u, v))
            if len(ys) > 150: L.append((min(xs), min(ys), max(xs) + 1, max(ys) + 1))
L.sort(key=lambda r: (r[1] // 60, r[0])); print('cadres', L)
if len(L) == 6:
    for n, r, h in zip(('panneau', 'anneau', 'bouton', 'bouton_on', 'case', 'barre'), sorted(L, key=lambda r: (0 if r[1] < 250 else 1 if r[1] < 520 else 2, r[0])), (None, 256, 64, 64, 96, 40)):
        r = (r[0] + 6, r[1] + 6, r[2] - 6, r[3] - 6) if n != 'anneau' else r; c = im.crop(r).convert('RGBA'); w = c.size
        if n == 'panneau': c = c.resize((w[0] * 2 // 3, w[1] * 2 // 3), Image.LANCZOS)
        elif h: c = c.resize((round(w[0] * h / w[1]), h), Image.LANCZOS)
        if n == 'anneau':
            k = np.asarray(c).copy(); yy, xx = np.mgrid[0:c.height, 0:c.width]; d = np.hypot(xx - c.width / 2, yy - c.height / 2) / (c.height / 2); lum = k[..., :3].max(2); k[..., 3] = np.where(d < .74, 0, np.where(d > .9, np.clip((lum.astype(float) - 14) * 12, 0, 255), 255)); c = Image.fromarray(k)
        if n == 'barre':                       # pointes en biseau : le noir des coins devient transparent
            k = np.asarray(c).copy(); xx = np.minimum(np.arange(c.width), c.width - 1 - np.arange(c.width))[None]; lum = k[..., :3].max(2).astype(float); k[..., 3] = np.where(xx < 22, np.clip((lum - 12) * 14, 0, 255), 255); c = Image.fromarray(k)
        c.save(J + f'cadres/{n}.png'); print('  ', n, c.size)
        if n == 'case': c.resize((48, 48), Image.LANCZOS).save(J + 'cadres/case_fine.png')            # versions fines, pour l'interface de match
        if n == 'panneau': c.resize((c.width // 2, c.height // 2), Image.LANCZOS).save(J + 'cadres/panneau_fin.png')
