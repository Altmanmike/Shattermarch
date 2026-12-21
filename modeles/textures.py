"""Extrait les textures des GLB Meshy, les réduit, et fait la version de tissu de chaque équipe."""
import io, json, os, struct, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
ICI = os.path.dirname(os.path.abspath(__file__)); S = ICI + '/sources/'; T = ICI + '/textures/'; J = ICI + '/../prototype/models/'
os.makedirs(T, exist_ok=True)
def lire(f):
    b = open(S + f + '.glb', 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); o = 28 + n
    m = j['materials'][0]; p = m['pbrMetallicRoughness']
    for k, t in (('couleur', p['baseColorTexture']), ('orm', p.get('metallicRoughnessTexture')), ('relief', m.get('normalTexture'))):
        if t is None:                               # texture absente : matière mate, surface lisse
            yield k, Image.new('RGB', (64, 64), (255, 205, 0) if k == 'orm' else (128, 128, 255)); continue
        v = j['bufferViews'][j['images'][j['textures'][t['index']]['source']]['bufferView']]; a = o + v.get('byteOffset', 0)
        yield k, Image.open(io.BytesIO(b[a:a + v['byteLength']])).convert('RGB')
def maille(f):
    """Sommets, coordonnées de texture et triangles du plus gros objet d'un fichier."""
    b = open(S + f + '.glb', 'rb').read(); m = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + m]); o = 28 + m
    def lit(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = {5123: '<u2', 5125: '<u4', 5126: '<f4'}[a['componentType']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]
        return np.frombuffer(b, t, a['count'] * c, o + v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
    p = max((q for x in j['meshes'] for q in x['primitives']), key=lambda q: j['accessors'][q['indices']]['count'])
    P = lit(p['attributes']['POSITION']).astype(float); U = lit(p['attributes']['TEXCOORD_0']); T = lit(p['indices']).reshape(-1, 3)
    return P, U, T
def col(f, n):
    """Masque du grand col de Quill, dessiné dans la texture à partir des triangles : tout ce qui entoure la tête sans être la tête."""
    P, U, T = maille(f)
    P = (P - P.min(0)) / (P[:, 1].max() - P[:, 1].min()); P[:, 0] -= (P[:, 0].max() + P[:, 0].min()) / 2      # hauteur 1, y vers le haut
    h = P[P[:, 1] > .88]; zc = np.median(h[:, 2]); c = P[T].mean(1)
    print('col : tête z', round(zc, 3), 'x', h[:, 0].min().round(3), h[:, 0].max().round(3), 'z', h[:, 2].min().round(3), h[:, 2].max().round(3))
    garde = (c[:, 1] > COL[0]) & ((np.abs(c[:, 0]) > COL[1]) | (c[:, 2] < COL[2]))
    im = Image.new('L', (n, n)); d = ImageDraw.Draw(im)
    for t in T[garde]: d.polygon([tuple(U[k] * n) for k in t], fill=255, outline=255)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(1.5)), float) / 255
COL = (.845, .062, .035)                            # hauteur minimale, demi-largeur de la tête, profondeur en deçà de laquelle c'est le col
def pixels(u, n):
    """Pixels couverts par un triangle de la texture (débordant d'un pixel ou deux, contre les coutures) et leurs poids ; None s'il est plat."""
    lo = np.maximum(np.floor(u.min(0)).astype(int) - 2, 0); hi = np.minimum(np.ceil(u.max(0)).astype(int) + 3, n)
    x, y = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1])); d = (u[1, 1] - u[2, 1]) * (u[0, 0] - u[2, 0]) + (u[2, 0] - u[1, 0]) * (u[0, 1] - u[2, 1])
    if abs(d) < 1e-9: return None
    l0 = ((u[1, 1] - u[2, 1]) * (x - u[2, 0]) + (u[2, 0] - u[1, 0]) * (y - u[2, 1])) / d; l1 = ((u[2, 1] - u[0, 1]) * (x - u[2, 0]) + (u[0, 0] - u[2, 0]) * (y - u[2, 1])) / d
    k = np.minimum(np.minimum(l0, l1), 1 - l0 - l1) > -1.5 / max(1, np.sqrt(abs(d)))     # déborde d'un pixel ou deux, contre les coutures
    return (slice(lo[1], hi[1]), slice(lo[0], hi[0])), k, np.stack([l0, l1, 1 - l0 - l1], -1)
def chapeau(im, f, cible):
    """Teinte le dessus du bord du chapeau de Rikka, vert chez Meshy ; un liseré vert reste tout autour."""
    P, U, T = maille(f); n = im.size[0]; P = (P - P.min(0)) / (P[:, 1].max() - P[:, 1].min()); m = np.zeros((n, n))
    bord = P[(P[:, 1] > .78) & (P[:, 1] < .93)]; c = (bord.max(0) + bord.min(0)) / 2; R = (bord.max(0) - bord.min(0))[0] / 2
    print('chapeau : centre', c.round(3), 'rayon', R.round(3))
    for t in T:
        q = P[t]; no = np.cross(q[1] - q[0], q[2] - q[0])
        if q[:, 1].min() < .78 or no[1] < .55 * np.linalg.norm(no): continue
        r = pixels(U[t] * n - .5, n)
        if r is None: continue
        s, k, w = r; w = w @ q; d = np.hypot(w[..., 0] - c[0], w[..., 2] - c[2]) / R
        m[s] = np.maximum(m[s], k * np.clip((.86 - d) / .012, 0, 1))
    a = np.asarray(im, float) / 255; g = a.mean(2); pli = np.clip(g / np.median(g[m > .5]), .6, 1.35)
    mx = a.max(2); t = np.where(mx == a[..., 0], (a[..., 1] - a[..., 2]) / (mx - a.min(2) + 1e-6), 2) * 60; m = m * np.clip((t - 30) / 5, 0, 1)      # ni la peau, ni les cheveux, ni les tiroirs
    m = m * (np.abs(a - np.array([int(cible[i:i + 2], 16) for i in (0, 2, 4)]) / 255).sum(2) > .25)     # la calotte est déjà teinte
    c = np.array([int(cible[i:i + 2], 16) for i in (0, 2, 4)]) / 255; neuf = np.clip(c * .9 * (.55 + .45 * pli[..., None]), 0, 1)
    return Image.fromarray(((a * (1 - m[..., None]) + neuf * m[..., None]) * 255).astype('uint8'))
def etole(im, f, cible):
    """Peint l'étole de Hjarn dans son dos (sa fiche la veut devant et derrière) : pointe du mantelet, dos, puis longue bande jusqu'à l'ourlet.
    La ceinture reste par-dessus. Positions en mètres, calculées pour chaque pixel à partir des triangles."""
    P, U, T = maille(f); n = im.size[0]
    P = (P - [(P[:, 0].max() + P[:, 0].min()) / 2, P[:, 1].min(), 0]) * 1.995 / (P[:, 1].max() - P[:, 1].min())
    a = np.asarray(im, float) / 255; gris = a.mean(2); sombre = np.asarray(Image.fromarray((gris * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(3))) < 130; bord = np.full((n, n), -1.0); zone = np.zeros((n, n), int)
    for t in T:
        q = P[t]; no = np.cross(q[1] - q[0], q[2] - q[0])
        if no[2] > -.15 * np.linalg.norm(no) or np.abs(q[:, 0]).min() > .25: continue        # seulement ce qui regarde vers l'arrière
        r = pixels(U[t] * n - .5, n)
        if r is None: continue
        s, k, w = r
        w = w @ q; X = np.abs(w[..., 0]); Y = w[..., 1]
        v = 1.478 + 1.15 * X; manteau = np.minimum(np.minimum(.172 - X, (Y - v) * .66), 1.742 - Y)
        bande = np.minimum(LARGE - X, (Y - .315 - 1.25 * X) * .62)
        b = np.where(Y > v, manteau, np.where(Y > 1.328, np.where(sombre[s], bande, -1), np.where(Y > 1.243, -1, bande)))
        z = np.where(Y > v, 1, np.where(Y > 1.28, 2, 3))
        m = k & (b > bord[s]); bord[s] = np.where(m, b, bord[s]); zone[s] = np.where(m, z, zone[s])
    c = np.array([int(cible[i:i + 2], 16) for i in (0, 2, 4)]) / 255; k = np.clip(bord / .003 + .5, 0, 1)
    for z in (1, 2, 3):
        m = (zone == z) & (k > 0); pli = np.clip(gris / np.median(gris[m]), .55, 1.25) ** (.5 if z == 2 else 1.3)
        lis = np.clip(1 - np.abs(bord - .016) / .005, 0, 1)                                  # fin liseré clair, comme devant
        neuf = np.clip((c * (1 - .35 * lis[..., None]) + .35 * lis[..., None]) * np.clip(pli, 0, 1.15)[..., None], 0, 1)
        a = np.where(m[..., None], a * (1 - k[..., None]) + neuf * k[..., None], a)
    return Image.fromarray((a * 255).astype('uint8'))
LARGE = .135                                        # demi-largeur de l'étole
def teinte(im, cible, plus=None, motifs=False):
    a = np.asarray(im, float) / 255; mx = a.max(2); mn = a.min(2); d = mx - mn + 1e-6; r, g, b = a[..., 0], a[..., 1], a[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, 9) * 60; s = d / (mx + 1e-6)
    # tissu safran : teinte 28-50°, saturé, clair
    k = np.clip((h - 26) / 4, 0, 1) * np.clip((52 - h) / 4, 0, 1) * np.clip((s - .48) / .12, 0, 1) * np.clip((mx - .36) / .12, 0, 1)
    c = np.array([int(cible[i:i + 2], 16) for i in (0, 2, 4)]) / 255
    lum = mx[..., None] / .80                       # le tissu de Meshy a une valeur moyenne de 0,8
    if motifs:                                      # l'orangé varie peu en valeur : on suit le vert, où se lisent plis et broderies
        lum = (g / np.median(g[k > .9]))[..., None] ** 1.2
    neuf = np.clip(c * np.minimum(lum, 1.35 if motifs else 1.15), 0, 1)
    if plus is not None:                            # tissu foncé à éclaircir : garde les plis, pas la couleur
        g = a.mean(2); g = g / max(.02, np.median(g[plus > .5])); pli = np.clip(c * np.clip(.35 + .5 * g, .3, 1.15)[..., None], 0, 1)
        p = plus * (1 - k) * np.clip((.45 - mx) / .1, 0, 1); a = a * (1 - p[..., None]) + pli * p[..., None]
    return Image.fromarray(((a * (1 - k[..., None]) + neuf * k[..., None]) * 255).astype('uint8'))
HEROS = ('rugmar', 'seve', 'orsane', 'vesk', 'tobrec', 'brannoc', 'isaude', 'monture', 'quill', 'hjarn', 'rikka')
CREEPS = ('soldat', 'mage', 'lourd')                # tissu d'équipe aussi, textures plus petites
AUTRES = ('marteau', 'herse', 'quenouille', 'arbalete', 'faucon', 'hamecon', 'bombe', 'pique', 'bete', 'baton', 'souche', 'lance', 'eventail', 'hallebarde', 'pistolet', 'behemoth', 'rodeur', 'eclaireur', 'creneau', 'tourelle', 'tour_ronde') + tuple('d_' + x for x in 'porte fenetre cheminee pilier moulin ailes tente chariot statue tombeau mine rocher aiguille sapin arbre_mort trone forge table borne etal'.split())
for f in sys.argv[1:] or HEROS + CREEPS + AUTRES:
    for k, im in lire(f):
        n = 2048 if k == 'couleur' and f in HEROS else (512 if k != 'couleur' and f in CREEPS + ('pique',) else 1024)
        im = im.resize((n, n), Image.LANCZOS)
        if f in HEROS + CREEPS and k == 'couleur':
            for e, c in enumerate(('f0ac2c', '35b4c2')): 
                t = teinte(im, c, col(f, n) if f == 'quill' else None, f in ('hjarn', 'rikka'))
                (etole(t, f, c) if f == 'hjarn' else chapeau(t, f, c) if f == 'rikka' else t).save(f'{J}{f}_equipe{e}.png')
            im = im.resize((16, 16))                # remplacée en jeu par la version d'équipe
        im.save(f'{T}{f}_{k}.png')
