"""Dessine les continents (images/continents/*.png) et en déduit les voisins (continents.json).
Image : rouge = territoire (0 = mer, puis 40 par territoire), vert = relief, bleu = distance à la frontière, opaque.
python continents.py"""
import json, os
import numpy as np
from PIL import Image, ImageFilter
ICI = os.path.dirname(os.path.abspath(__file__)); J = ICI + '/../prototype/'
W, H = 1000, 560
C = [dict(id='brisemarche', nom='Brisemarche', texte="Le continent des bocages, des villes et des ports.", graine=5, t=[
        ('base', .19, .30, 0), ('moulins', .22, .70, 0), ('chateau', .47, .27, 0), ('abbaye', .51, .70, 1), ('ville', .76, .31, 1), ('port', .80, .70, 1)]),
     dict(id='givrombre', nom='Givrombre', texte="Glace au nord, lave au sud, et des tombes entre les deux.", graine=19, t=[
        ('guet', .24, .25, 0), ('necropole', .20, .68, 0), ('fort', .52, .24, 0), ('mines', .46, .70, 1), ('citadelle', .76, .68, 1), ('cratere', .80, .28, 1)]),
     dict(id='solambre', nom='Solambre', texte="Le continent du soleil : sables, jungle et cités de grès.", graine=43, t=[
        ('sources', .22, .27, 0), ('oasis', .30, .68, 0), ('souk', .49, .42, 0), ('pyramide', .60, .76, 1), ('jungle', .74, .26, 1), ('epaves', .84, .66, 1)])]
def bruit(g, pas, n=4):
    r = np.random.default_rng(g); out = np.zeros((H, W)); a = 1.0
    for o in range(n):
        c = max(6, int(pas / 2 ** o)); k = r.random((H // c + 3, W // c + 3))
        im = Image.fromarray((k * 255).astype('uint8')).resize(((W // c + 3) * c, (H // c + 3) * c), Image.BICUBIC)
        out += a * (np.asarray(im, float)[:H, :W] / 255 - .5); a *= .5
    return out
def loin(m, n=26):
    """Distance approchée (en pixels, au plus n) au bord d'une zone."""
    d = np.zeros(m.shape); e = m.copy()
    for i in range(n):
        d += e; f = e.copy(); f[1:] &= e[:-1]; f[:-1] &= e[1:]; f[:, 1:] &= e[:, :-1]; f[:, :-1] &= e[:, 1:]; e = f
    return d
L = []
for c in C:
    y, x = np.mgrid[0:H, 0:W].astype(float)
    dx = bruit(c['graine'], 150) * 95; dy = bruit(c['graine'] + 1, 150) * 95
    d = np.stack([np.hypot((x + dx) - u * W, ((y + dy) - v * H) * 1.05) for _, u, v, _ in c['t']]); i = d.argmin(0)
    cote = np.sqrt(((x - W / 2) / (W * .455)) ** 4 + ((y - H / 2) / (H * .43)) ** 4) + bruit(c['graine'] + 2, 110, 5) * .42
    terre = cote < .98
    idx = np.where(terre, i + 1, 0)
    bord = np.zeros((H, W))
    for k in range(7): bord += loin(idx == k)
    h = bruit(c['graine'] + 3, 90, 5); rel = h + .5 * np.clip(1 - cote, 0, .5)
    gy, gx = np.gradient(np.asarray(Image.fromarray(((rel + 1) * 100).astype('uint8')).filter(ImageFilter.GaussianBlur(2)), float))
    ombre = np.clip(.5 + (gx + gy) * .16, 0, 1)
    im = np.stack([idx * 40, ombre * 255, bord / 26 * 255], -1).astype('uint8')
    Image.fromarray(im).save(f"{J}images/continents/{c['id']}.png")
    liens = []
    for a in range(1, 7):
        for b in range(a + 1, 7):
            m = ((idx[:, 1:] == a) & (idx[:, :-1] == b)).sum() + ((idx[:, 1:] == b) & (idx[:, :-1] == a)).sum() + ((idx[1:] == a) & (idx[:-1] == b)).sum() + ((idx[1:] == b) & (idx[:-1] == a)).sum()
            if m > 50: liens.append([c['t'][a - 1][0], c['t'][b - 1][0]])
    ter = []
    for k, (n, u, v, camp) in enumerate(c['t']):
        yy, xx = np.nonzero(loin(idx == k + 1) >= 25); ter.append(dict(carte=n, pos=[round(float(xx.mean() / W), 3), round(float(yy.mean() / H), 3)], camp=camp))
        print(n, ter[-1]['pos'], int((idx == k + 1).sum()))
    L.append(dict(id=c['id'], nom=c['nom'], texte=c['texte'], territoires=ter, liens=liens)); print(c['nom'], liens)
json.dump(L, open(J + 'continents.json', 'w', encoding='utf8'), ensure_ascii=False, indent=1)
