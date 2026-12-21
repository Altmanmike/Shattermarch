"""Découpe les planches d'icônes (objets 3 x 3, compétences 2 x 2) -> prototype/images/icones/<id>.png
python icones.py   Nouvelle planche ic_<heros>.png : rien à changer. Les cases sont trouvées d'après le cadre qui les sépare."""
import glob, os, numpy as np
from PIL import Image
ICI = os.path.dirname(os.path.abspath(__file__)); O = ICI + '/../prototype/images/icones/'
def bandes(a, n, seuil=12):
    """Début et fin de chaque case le long d'un axe : on cherche les lignes uniformes du cadre."""
    cadre = a[2:6, 2:6].mean((0, 1)); h = len(a); pareil = np.abs(a - cadre).max(2) < seuil; l = pareil.mean(1) > .97; out = []; d = None
    for i in range(h + 1):
        if i < h and not l[i]: d = i if d is None else d
        elif d is not None:
            if i - d > h / n / 2: out.append((d, i))
            d = None
    if len(out) != n and seuil > 3: return bandes(a, n, seuil - 3)      # cadre et cases presque de la même teinte
    if len(out) != n: out = [(round(h * k / n) + 14, round(h * (k + 1) / n) - 14) for k in range(n)]; print('   cases au jugé')
    return out
for p in sorted(glob.glob(ICI + '/ic_*.png')):
    nom = os.path.basename(p)[3:-4]; im = Image.open(p).convert('RGB'); a = np.asarray(im, float)
    noms = ['L', 'E', 'P', 'C', 'F', 'LE', 'LP', 'EF', 'PC'] if nom == 'objets' else [nom + str(i) for i in range(4)]; n = 3 if nom == 'objets' else 2
    Y = bandes(a, n); X = bandes(a.transpose(1, 0, 2), n); print(nom, X, Y)
    for i, k in enumerate(noms): x, y = X[i % n], Y[i // n]; im.crop((x[0] + 3, y[0] + 3, x[1] - 3, y[1] - 3)).resize((256, 256), Image.LANCZOS).save(f'{O}{k}.png')
