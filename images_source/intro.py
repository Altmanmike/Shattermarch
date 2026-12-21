"""python intro.py [dossier] : pose les tableaux de l'introduction.
Prend chaque intro_<nom>.png (ou .jpg) du dossier (par défaut « Téléchargements/images pour shattermarch/intro »), le recadre en 16:9 et l'écrit
en 1920 x 1080 dans prototype/images/intro/. Lancer ensuite Godot avec --import."""
import glob, os, sys
from PIL import Image
ICI = os.path.dirname(os.path.abspath(__file__)); J = ICI + '/../prototype/images/intro/'; os.makedirs(J, exist_ok=True)
src = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser('~/Downloads/images pour shattermarch/intro')
NOMS = ['marche', 'brisure', 'continents', 'coeur', 'factions', 'heros1', 'heros2', 'heros3', 'bataille', 'appel']
vus = []
for f in sorted(glob.glob(src + '/intro_*.*')):
    n = os.path.splitext(os.path.basename(f))[0][6:]
    if n not in NOMS: print('nom inconnu, ignoré :', f); continue
    im = Image.open(f).convert('RGB'); w, h = im.size; k = max(1920 / w, 1080 / h); im = im.resize((round(w * k), round(h * k)), Image.LANCZOS)
    x, y = (im.width - 1920) // 2, (im.height - 1080) // 2; im.crop((x, y, x + 1920, y + 1080)).save(J + f'intro_{n}.jpg', quality=90); vus.append(n)
print('posés :', vus, '| manquent :', [n for n in NOMS if n not in vus])
