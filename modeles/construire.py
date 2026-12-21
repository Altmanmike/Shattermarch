"""blender -b --factory-startup -P construire.py : personnage + armes + pose d'attente -> prototype/models/*.glb"""
import bpy, math, os, sys
from mathutils import Matrix, Vector
ICI = os.path.dirname(os.path.abspath(__file__)); S = ICI + '/sources/'; T = ICI + '/textures/'; J = ICI + '/../prototype/models/'
VUES = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else ''
V = Vector
SELLE = (0, .02, 1.63)                         # point d'assise sur la monture d'Isaude, en mètres (repris dans model.gd)
LAME = Matrix.Rotation(math.radians(30), 4, 'X') @ Matrix.Rotation(math.radians(90), 4, 'Z') @ Matrix.Rotation(math.radians(180), 4, 'Y')   # pointe vers le haut et l'avant
GALOP = [('Spine02', 'X', 14), ('neck', 'X', -10), ('RightArm', 'X', 12), ('RightHand', 'X', 54), ('LeftForeArm', 'X', -8)]
# poses : (os, axe monde, degrés). Le personnage regarde vers -Y ; sa droite est -X.
H = {
 'rugmar': dict(attaque=('Weapon_Combo_1', 6, 32), poses=[
     ('RightArm', 'Y', 10), ('RightForeArm', 'X', -62), ('LeftArm', 'Y', -8), ('LeftArm', 'X', -18), ('LeftForeArm', 'X', -62), ('LeftForeArm', 'Z', -22),
     ('LeftUpLeg', 'Y', -5), ('RightUpLeg', 'Y', 5), ('RightHand', 'Y', -90), ('LeftHand', 'Y', 90)],
     armes=[('marteau', 'RightHand', 1.3, 6000, V((0, 0, .2)), Matrix.Rotation(math.radians(25), 4, 'X') @ Matrix.Rotation(math.radians(90), 4, 'Z')),
            ('herse', 'LeftHand', 1.1, 7000, V((0, 0, .04)), Matrix.Rotation(math.radians(180), 4, 'Z'))]),
 'seve': dict(poing=True, attaque=('mage_soell_cast_4', 8, 32), poses=[
     ('RightArm', 'Y', 12), ('RightArm', 'X', -12), ('RightForeArm', 'X', -60), ('LeftArm', 'Y', 4), ('LeftForeArm', 'X', -14),
     ('RightUpLeg', 'Y', 3)],
     armes=[('quenouille', 'RightHand', 1.9, 6000, V((0, 0, -.08)), Matrix.Rotation(math.radians(8), 4, 'X'))]),
 # arme à deux mains : la visée est créée ici, l'animation Meshy étant un tir à l'arc
 'orsane': dict(visee=True, poses=[('LeftUpLeg', 'Y', -4), ('RightUpLeg', 'Y', 4)],
     armes=[('arbalete', 'RightHand', 1.25, 8000, None, None), ('faucon', 'LeftShoulder', .40, 5000, None, None)]),
 'vesk': dict(poing=dict(rayon=.03, depart=.11, serre=.012), attaque=('Sword_Judgment', 44, 60), poses=[
     ('RightArm', 'Y', -10), ('RightArm', 'X', 12), ('RightForeArm', 'X', -72), ('LeftArm', 'Y', 10), ('LeftArm', 'X', 4), ('LeftForeArm', 'X', -58),
     ('LeftUpLeg', 'Y', -4), ('RightUpLeg', 'Y', 4)],
     armes=[('hamecon', 'RightHand', .62, 3500, V((0, 0, -.12)), LAME), ('hamecon', 'LeftHand', .62, 3500, V((0, 0, -.12)), LAME)],
     poids={'RightArm': .4, 'RightForeArm': .6, 'RightHand': 1, 'LeftArm': .4, 'LeftForeArm': .6, 'LeftHand': 1}),
 # la bombe repose sur la main ouverte ; le jeu la cache juste après le lancer
 'tobrec': dict(plat=True, barillet=True, attaque=('Female_Crouch_Pick_Throw_Forward', 48, 70), poses=[
     ('RightArm', 'Y', -4), ('RightForeArm', 'X', -78), ('RightHand', 'Y', 180), ('LeftArm', 'Y', 6), ('LeftForeArm', 'X', -30)],
     armes=[('bombe', 'RightHand', .44, 4000, V((0, -.02, .17)), Matrix())]),
 # « souffle » : geste des compétences, main gauche à la bouche, le reste du corps en garde
 'brannoc': dict(poing=True, poses=[('RightArm', 'Y', -6), ('RightForeArm', 'X', -66), ('LeftArm', 'Y', 6), ('LeftForeArm', 'X', -18), ('LeftUpLeg', 'Y', -3), ('RightUpLeg', 'Y', 3)],
     estoc=[(0, []), (6, [('Spine01', 'X', -6), ('RightArm', 'X', -75), ('RightForeArm', 'X', -25), ('RightHand', 'X', 55)]),
            (10, [('Spine01', 'X', 16), ('RightArm', 'X', -45), ('RightForeArm', 'X', 25), ('RightHand', 'X', 88)]),
            (14, [('Spine01', 'X', 18), ('RightArm', 'X', -28), ('RightForeArm', 'X', 28), ('RightHand', 'X', 92)]), (24, [])],
     souffle=('Stand_and_Drink', [60, 64, 68, 72, 75, 77, 78, 78, 78, 78, 78, 78, 78, 77, 75, 72, 68, 64, 60]),
     armes=[('baton', 'RightHand', 1.95, 5000, V((0, 0, .12)), Matrix.Rotation(math.radians(-90), 4, 'Z'))]),
 # cavalière : assise en selle, origine du fichier au point de contact avec la selle. « galop » et « charge » : poses en plus de l'attente.
 'isaude': dict(poing=True, cheval=True, poids={}, poses=[
     ('Spine02', 'X', 8), ('LeftUpLeg', 'X', -62), ('LeftUpLeg', 'Z', 30), ('LeftLeg', 'X', 74), ('LeftLeg', 'Y', 17), ('LeftFoot', 'X', -14),
     ('RightUpLeg', 'X', -62), ('RightUpLeg', 'Z', -30), ('RightLeg', 'X', 74), ('RightLeg', 'Y', -17), ('RightFoot', 'X', -14),
     ('RightArm', 'Y', -8), ('RightForeArm', 'X', -70), ('LeftArm', 'Y', 12), ('LeftArm', 'X', -22), ('LeftForeArm', 'X', -42), ('LeftForeArm', 'Z', -18)],
     galop=GALOP,
     estoc=[(0, []), (5, [('Spine01', 'X', -4), ('RightArm', 'X', 40), ('RightHand', 'X', 45)]),
            (9, [('Spine02', 'X', 18), ('RightArm', 'X', -58), ('RightForeArm', 'X', 50), ('RightHand', 'X', 74)]),
            (13, [('Spine02', 'X', 18), ('RightArm', 'X', -54), ('RightForeArm', 'X', 46), ('RightHand', 'X', 74)]), (22, [])],
     charge=[(0, GALOP), (3, GALOP), (15, GALOP)],
     armes=[('lance', 'RightHand', 2.6, 2500, V((0, 0, .32)), Matrix())]),
 # deux éventails, un par main. Coup : le bras droit balaie de l'intérieur vers l'extérieur. Geste : bras grands ouverts (Meshy).
 'quill': dict(poing=True, poses=[('RightArm', 'Y', 16), ('RightForeArm', 'X', -68), ('RightForeArm', 'Z', -14), ('LeftArm', 'Y', -16), ('LeftForeArm', 'X', -58), ('LeftForeArm', 'Z', 14),
     ('LeftUpLeg', 'Y', -3), ('RightUpLeg', 'Y', 3)],
     poids={'RightArm': .7, 'RightForeArm': .85, 'RightHand': 1, 'LeftArm': .7, 'LeftForeArm': .85, 'LeftHand': 1},
     estoc=[(0, []), (4, [('Spine01', 'Z', 16), ('RightArm', 'X', -30), ('RightArm', 'Z', 34), ('RightHand', 'Z', 30)]),
            (8, [('Spine01', 'Z', -14), ('Spine01', 'X', 6), ('RightArm', 'X', -48), ('RightArm', 'Z', -22), ('RightForeArm', 'X', 34), ('RightHand', 'X', 52)]),
            (11, [('Spine01', 'Z', -18), ('Spine01', 'X', 6), ('RightArm', 'X', -42), ('RightArm', 'Z', -34), ('RightForeArm', 'X', 30), ('RightHand', 'X', 48)]), (18, [])],
     souffle=('mage_soell_cast_1', [4, 10, 15, 20, 25, 30, 35, 40, 42, 44, 46, 52, 58, 64]), deux_bras=True,
     armes=[('eventail', 'RightHand', .78, 4500, V((0, 0, .145)), Matrix()), ('eventail', 'LeftHand', .78, 4500, V((0, 0, .145)), Matrix())]),
 # hallebarde tenue droite, fer vers l'avant et l'extérieur, pour qu'on le voie à plat. Coup : abattu de haut en bas, créé ici (celui de Meshy, à deux mains, retourne l'arme). Geste : il lève la hallebarde et en frappe le sol.
 'hjarn': dict(poing=dict(rayon=.038, depart=.118, serre=.014), poses=[('RightArm', 'Y', -17), ('RightForeArm', 'X', -62), ('LeftArm', 'Y', 14), ('LeftForeArm', 'X', -24)],
     estoc=[(0, []), (7, [('Spine01', 'X', -10), ('Spine01', 'Z', -8), ('RightArm', 'X', -92), ('RightForeArm', 'X', -10), ('RightHand', 'X', 74), ('LeftArm', 'X', -38)]),
            (11, [('Spine01', 'X', 18), ('Spine01', 'Z', 8), ('RightArm', 'X', -46), ('RightForeArm', 'X', 24), ('RightHand', 'X', 78), ('LeftArm', 'X', 6)]),
            (15, [('Spine01', 'X', 21), ('Spine01', 'Z', 9), ('RightArm', 'X', -28), ('RightForeArm', 'X', 24), ('RightHand', 'X', 80), ('LeftArm', 'X', 10)]), (28, [])],
     charge=[(0, []), (6, [('Spine01', 'X', -5), ('RightArm', 'X', -52), ('RightHand', 'X', 57), ('LeftArm', 'X', -30), ('LeftArm', 'Y', -20)]),
             (9, [('Spine01', 'X', -5), ('RightArm', 'X', -54), ('RightHand', 'X', 59), ('LeftArm', 'X', -34), ('LeftArm', 'Y', -24)]),
             (12, [('Spine01', 'X', 9), ('RightArm', 'X', 6), ('RightForeArm', 'X', 24), ('RightHand', 'X', -39), ('LeftArm', 'X', -10), ('LeftArm', 'Y', -14)]),
             (19, [('Spine01', 'X', 8), ('RightArm', 'X', 6), ('RightForeArm', 'X', 22), ('RightHand', 'X', -36), ('LeftArm', 'X', -8), ('LeftArm', 'Y', -12)]), (27, [])],
     armes=[('hallebarde', 'RightHand', 2.45, 6000, V((0, 0, .2)), Matrix.Rotation(math.radians(52), 4, 'Z'))]),
 # pistolet-tirelire, canon vers -X dans le fichier. Geste : elle lance quelque chose de la main gauche.
 'rikka': dict(poing=dict(rayon=.036, depart=.118, serre=.014), poses=[('RightArm', 'Y', -8), ('RightForeArm', 'X', -66), ('LeftArm', 'Y', 10), ('LeftForeArm', 'X', -24)],
     estoc=[(0, []), (2, [('Spine01', 'Z', 8), ('RightArm', 'X', -46), ('RightForeArm', 'X', 38), ('RightHand', 'X', 8)]),
            (4, [('Spine01', 'X', -5), ('Spine01', 'Z', 8), ('RightArm', 'X', -56), ('RightForeArm', 'X', 26), ('RightHand', 'X', 2)]),
            (8, [('Spine01', 'Z', 6), ('RightArm', 'X', -44), ('RightForeArm', 'X', 36), ('RightHand', 'X', 8)]), (16, [])],
     charge=[(0, []), (5, [('Spine01', 'Z', 10), ('LeftArm', 'X', 12), ('LeftForeArm', 'X', -62)]), (9, [('Spine01', 'Z', -12), ('Spine01', 'X', 6), ('LeftArm', 'X', -62), ('LeftForeArm', 'X', 4)]),
             (14, [('Spine01', 'Z', -12), ('Spine01', 'X', 6), ('LeftArm', 'X', -58), ('LeftForeArm', 'X', 6)]), (23, [])],
     armes=[('pistolet', 'RightHand', .52, 7000, V((-.032, 0, .122)), Matrix.Rotation(math.radians(90), 4, 'Z'))]),
 # creeps. « images » : instants gardés dans l'attaque ; « estoc » : attaque créée ici
 'soldat': dict(poing=True, poses=[('RightArm', 'Y', -8), ('RightForeArm', 'X', -70), ('LeftArm', 'Y', 14), ('LeftForeArm', 'X', -15)],
     estoc=[(0, []), (6, [('RightArm', 'X', 35), ('RightHand', 'X', 45), ('Spine01', 'X', 4)]),
            (10, [('Spine01', 'X', 14), ('RightArm', 'X', -50), ('RightForeArm', 'X', 45), ('RightHand', 'X', 78)]),
            (14, [('Spine01', 'X', 12), ('RightArm', 'X', -48), ('RightForeArm', 'X', 42), ('RightHand', 'X', 80)]), (22, [])],
     armes=[('pique', 'RightHand', 2.3, 900, V((0, 0, .25)), Matrix())]),
 'mage': dict(attaque=('Charged_Spell_Cast_1', 0, 0), images=list(range(38, 56)) + list(range(72, 86)), armes=[], poids={},
     poses=[('RightArm', 'Y', -6), ('RightForeArm', 'X', -70), ('LeftArm', 'Y', 6), ('LeftForeArm', 'X', -55)]),
 'lourd': dict(attaque=('Charged_Ground_Slam', 0, 0), images=list(range(24, 46)) + list(range(56, 73, 2)), armes=[], poids={},
     poses=[('RightForeArm', 'X', -25), ('LeftForeArm', 'X', -25)]),
}
# arbalète : longueur 1,25 m, canon vers -X dans le fichier. Repères des mains, en mètres, canon vers -Y.
POIGNEE = V((0, .26, -.06)); AVANT = V((0, .04, -.05))
def visee(a, P, rel, pos, tangage, lacet, torse, recul=0.0):
    """Place l'arbalète devant le torse et amène les deux mains dessus."""
    maj = bpy.context.view_layer.update
    def tourner(n, deg, axe='Z'):
        b = P[n]; w = a.matrix_world @ b.matrix; c = w.translation.copy()
        b.matrix = a.matrix_world.inverted() @ Matrix.Translation(c) @ Matrix.Rotation(math.radians(deg), 4, axe) @ Matrix.Translation(-c) @ w; maj()
    for n in ('Spine02', 'Spine01'): tourner(n, -torse / 2)
    for n in ('neck', 'Head'): tourner(n, torse / 2)
    r = Matrix.Rotation(math.radians(lacet), 4, 'Z') @ Matrix.Rotation(math.radians(tangage + recul * 130), 4, 'X')
    w = Matrix.Translation(V(pos) + V((0, recul, 0))) @ r @ Matrix.Translation(-POIGNEE)
    av = (r @ V((0, -1, 0, 0))).to_3d()
    for cote, but, coude in (('Right', w @ POIGNEE - av * .075, V((-.7, .5, -1))), ('Left', w @ AVANT - av * .07 + V((0, 0, -.03)), V((.6, .1, -1)))):
        ep = a.matrix_world @ P[cote + 'Arm'].head; l1 = .292; l2 = .215
        d = but - ep; n = min(d.length, l1 + l2 - .004); u = d.normalized(); x = (l1 * l1 - l2 * l2 + n * n) / (2 * n); h = math.sqrt(max(0, l1 * l1 - x * x))
        k = (coude - u * coude.dot(u)).normalized(); c = ep + u * x + k * h; but = ep + u * n
        for os_, vers in ((cote + 'Arm', c), (cote + 'ForeArm', but)):
            b = P[os_]; m = a.matrix_world @ b.matrix; t = m.translation.copy(); q = m.col[1].to_3d().normalized().rotation_difference((vers - t).normalized())
            b.matrix = a.matrix_world.inverted() @ Matrix.Translation(t) @ q.to_matrix().to_4x4() @ Matrix.Translation(-t) @ m; maj()
    b = P['RightHand']; t = (a.matrix_world @ b.matrix).translation.copy()
    b.matrix = a.matrix_world.inverted() @ Matrix.Translation(t) @ (w.to_3x3() @ rel).to_4x4() @ Matrix.Scale(a.matrix_world.to_scale()[0], 4); maj()
    return w
BAS = dict(pos=(-.17, -.20, 1.12), tangage=-14, lacet=28, torse=12)
JOUE = dict(pos=(-.13, -.27, 1.40), tangage=0, lacet=0, torse=40)
def poing(a, P, corps, main='RightHand', rayon=.044, depart=.135, serre=0):
    """Referme une main, que Meshy livre ouverte, autour d'une tige verticale. Rend le centre de la prise (pose d'attente)."""
    g = corps.vertex_groups[main].index; b = P[main]
    w = a.matrix_world @ b.matrix; repos = corps.matrix_world.inverted() @ a.matrix_world @ b.bone.matrix_local
    long_ = w.col[1].to_3d().normalized(); long_.z = 0; long_.normalize()
    cote = V((0, 0, 1)).cross(long_)
    if (cote.x < 0) == (main == 'RightHand'): cote = -cote                    # vers la paume, donc vers le corps
    tete = w.translation.copy(); aller = w @ repos.inverted(); retour = aller.inverted()
    L = []
    for v in corps.data.vertices:
        if any(q.group == g and q.weight > .5 for q in v.groups):
            d = aller @ v.co - tete; L.append((v, d.dot(long_), d.dot(cote), d.z))
    doigts = [x for x in L if x[1] > depart + .02]; mil = sorted(x[2] for x in doigts)[len(doigts) // 2]
    pouce = lambda l, x: l > mil + .03 and x < .2             # le pouce est du côté de la paume
    l0 = sorted(x[2] for x in doigts if not pouce(x[2], x[1]))[len([x for x in doigts if not pouce(x[2], x[1])]) // 2]
    for v, x, l, z in L:
        if pouce(l, x) and x > depart - .05: l += .022 * min(1, (x - depart + .05) / .05); x -= .02
        elif x > depart:
            t = min((x - depart) / rayon, 3.7 if serre else 2.7); ro = rayon - (l - l0)
            if serre: ro = min(max(ro, rayon - serre / 3), rayon + serre)   # doigts déjà écartés dans le modèle : on les ramène contre la tige
            x, l = depart + ro * math.sin(t), l0 + rayon - ro * math.cos(t)
        v.co = retour @ (tete + long_ * x + cote * l + V((0, 0, z)))
    return tete + long_ * depart + cote * (l0 + rayon)
def barillet(a, corps):
    """Tobrec : le porteur de mines, soudé de travers au corps par Meshy, est découpé, remis droit derrière les épaules et fixé au dos."""
    import bmesh, numpy as np
    mm = corps.matrix_world @ Matrix(); A = V((-.32, .04, 1.288)); B = V((.13, .255, 1.288)); u = (B - A).normalized(); n = V((-u.y, u.x, 0)) * -1    # n : vers le corps
    im = bpy.data.images.load(T + 'tobrec_couleur.png'); L, H_ = im.size; px = np.empty(L * H_ * 4, dtype=np.float32); im.pixels.foreach_get(px); px = px.reshape(H_, L, 4)
    bm = bmesh.new(); bm.from_mesh(corps.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); uv = bm.loops.layers.uv.active; df = bm.verts.layers.deform.verify()
    def tissu(f):                                 # chemise claire : jamais le barillet
        q = sum((l[uv].uv for l in f.loops), V((0, 0))) / len(f.loops); c = px[int(q.y % 1 * (H_ - 1)), int(q.x % 1 * (L - 1)), :3]; return c.min() > .3 and c.max() - c.min() < .28
    def dedans(p):
        d = p - A; t = d.dot(u); r_ = (d - u * t).length
        if (p.xy - V((0, -.14))).length < .155 and p.z > 1.2: return False       # le casque
        return -.09 < t < .56 and r_ < (.258 - .1 * max(0, t) if d.dot(n) < .05 else .225 - .08 * max(0, t))
    pris = [f for f in bm.faces if sum(dedans(mm @ v.co) for v in f.verts) * 2 > len(f.verts) and not tissu(f)]
    neuf = bmesh.ops.split(bm, geom=pris)['geom']; bar = {x for x in neuf if isinstance(x, bmesh.types.BMVert)}
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not all(v in bar for v in f.verts) and any(dedans(mm @ v.co) for v in f.verts) and not tissu(f)], context='FACES')
    def nettoyer(faces):
        """Dents retirées du bord, puis seul le gros morceau est gardé."""
        faces = set(faces)
        for _ in range(4):
            x = [f for f in faces if sum(e.is_boundary for e in f.edges) >= 2]; faces -= set(x); bmesh.ops.delete(bm, geom=x, context='FACES')
        reste, gros = set(faces), set()
        while reste:
            q = [reste.pop()]; m = set(q)
            while q:
                for e in q.pop().edges:
                    for f in e.link_faces:
                        if f in reste: reste.discard(f); m.add(f); q.append(f)
            if len(m) > len(gros): gros = m
        bmesh.ops.delete(bm, geom=list(faces - gros), context='FACES'); return gros
    fb = {f for f in bm.faces if all(v in bar for v in f.verts)}; fc = set(bm.faces) - fb
    fb = nettoyer(fb); fc = nettoyer(fc); bar = {v for f in fb for v in f.verts}
    for _ in range(6):                            # bords adoucis
        d = {v: sum((e.other_vert(v).co for e in v.link_edges if e.is_boundary), V()) / 2 for v in bm.verts if sum(e.is_boundary for e in v.link_edges) == 2}
        for v, k in d.items(): v.co = v.co.lerp(k, .5)
    cuir = min((l for f in bm.faces for l in f.loops if l.vert not in bar), key=lambda l: (mm @ l.vert.co - V((0, .085, .98))).length)[uv].uv.copy()
    bord = [e for e in bm.edges if e.is_boundary]
    for f in bmesh.ops.holes_fill(bm, edges=bord, sides=0)['faces']:
        for l in f.loops: l[uv].uv = cuir
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    c = A + u * .25; g = corps.vertex_groups['Spine'].index
    m = Matrix.Translation(V((0, .255, 1.21))) @ Matrix.Rotation(-math.atan2(u.y, u.x), 4, 'Z') @ Matrix.Translation(-c); m = mm.inverted() @ m @ mm
    for v in bar: v.co = m @ v.co; v[df].clear(); v[df][g] = 1
    bm.to_mesh(corps.data); bm.free(); corps.data.update(); print('barillet', len(bar), 'points, trous restants', len(bord))
def paume(a, corps, g, seuil):
    """Points de la main droite dans la pose courante (hors poignet) : centre, normale vers le haut, hauteur du dessus."""
    import numpy as np
    bpy.context.view_layer.update(); e = corps.evaluated_get(bpy.context.evaluated_depsgraph_get()); w = a.matrix_world @ a.pose.bones['RightHand'].matrix; y = w.col[1].to_3d().normalized()
    q = [e.matrix_world @ v.co for v, o in zip(e.data.vertices, corps.data.vertices) if any(k.group == g and k.weight > .5 for k in o.groups)]
    q = np.array([p for p in q if seuil[0] < (p - w.translation).dot(y) < seuil[1]]); c = q.mean(0); n = V(np.linalg.svd(q - c)[2][2]); n = n if n.z > 0 else -n
    return V(c), n, q
def mat(nom):
    m = bpy.data.materials.new(nom); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links; b = n['Principled BSDF']
    def im(k, brut=True):
        x = n.new('ShaderNodeTexImage'); x.image = bpy.data.images.load(T + f'{nom}_{k}.png')
        if brut: x.image.colorspace_settings.name = 'Non-Color'
        return x
    l.new(im('couleur', False).outputs[0], b.inputs['Base Color'])
    s = n.new('ShaderNodeSeparateColor'); l.new(im('orm').outputs[0], s.inputs[0]); l.new(s.outputs[1], b.inputs['Roughness']); l.new(s.outputs[2], b.inputs['Metallic'])
    q = n.new('ShaderNodeNormalMap'); l.new(im('relief').outputs[0], q.inputs['Color']); l.new(q.outputs[0], b.inputs['Normal'])
    return m
SEUL = [x for x in sys.argv if x in H or x in ('bete', 'souche', 'monture')]
for nom, h in H.items():
    if SEUL and nom not in SEUL: continue
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.fps = 24
    bpy.ops.import_scene.gltf(filepath=S + nom + '.glb')
    a = next(o for o in sc.objects if o.type == 'ARMATURE')
    for o in list(sc.objects):
        if o.type == 'MESH' and len(o.data.vertices) < 100: bpy.data.objects.remove(o)
    corps = next(o for o in sc.objects if o.type == 'MESH'); corps.data.materials.clear(); corps.data.materials.append(mat(nom)); corps.name = 'Corps'
    for t in list(a.animation_data.nla_tracks): a.animation_data.nla_tracks.remove(t)
    A = {x.name.replace('_Armature', ''): x for x in bpy.data.actions}
    P = a.pose.bones
    if h.get('barillet'): barillet(a, corps)
    if h.get('cheval'):                     # l'origine devient le point d'assise, 11 cm sous l'os du bassin
        for b in P: b.matrix_basis = Matrix()
        a.animation_data.action = None; bpy.context.view_layer.update(); a.location -= (a.matrix_world @ P['Hips'].head) - V((0, 0, .11)); bpy.context.view_layer.update()
    def poser(f, plus=[]):
        """Pose de repos + réglages ; f = respiration de -1 à 1."""
        for b in P: b.matrix_basis = Matrix()
        bpy.context.view_layer.update()
        for os_, axe, deg in h['poses'] + [('Spine01', 'X', 1.2 * f), ('RightArm', 'Y', 1.2 * f), ('LeftArm', 'Y', -1.2 * f)] + plus:
            b = P[os_]; w = a.matrix_world @ b.matrix; c = w.translation.copy()
            b.matrix = a.matrix_world.inverted() @ Matrix.Translation(c) @ Matrix.Rotation(math.radians(deg), 4, axe) @ Matrix.Translation(-c) @ w
            bpy.context.view_layer.update()
        if h.get('visee'): return visee(a, P, rel, **{**BAS, 'pos': V(BAS['pos']) + V((0, 0, .008 * f))})
    if h.get('visee'):                      # main droite, doigts vers l'avant, par rapport à l'arme
        rel = Matrix.Rotation(math.radians(-90), 3, 'X') @ (a.matrix_world @ a.data.bones['RightHand'].matrix_local).to_3x3().normalized()
    if h.get('plat'):                       # la paume droite est mise à plat, face au ciel
        g = corps.vertex_groups['RightHand'].index
        for _ in range(3):
            poser(0); c, n, q = paume(a, corps, g, (.03, .3)); r = n.rotation_difference(V((0, 0, 1))); print('paume penchée de', round(math.degrees(r.angle), 1)); h['poses'].append(('RightHand', r.axis.copy(), math.degrees(r.angle)))
    # attente
    at = bpy.data.actions.new('Attente'); a.animation_data.action = at
    for i in range(5):
        poser([0, 1, 0, -1, 0][i])
        for b in P: b.rotation_mode = 'QUATERNION'; b.keyframe_insert('rotation_quaternion', frame=i * 18); b.keyframe_insert('location', frame=i * 18)
    poser(0); garde = {b.name: b.matrix_basis.to_quaternion() for b in P}
    prises = {m: poing(a, P, corps, m, **(h['poing'] if isinstance(h['poing'], dict) else {})) for m in {x[1] for x in h['armes']}} if h.get('poing') else {}
    # armes, placées dans la pose d'attente puis attachées à la main
    for f, os_, ech, tris, dec, rot in h['armes']:
        bpy.ops.import_scene.gltf(filepath=S + f + '.glb'); o = bpy.context.selected_objects[0]; o.name = f.capitalize()
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=1e-5); bpy.ops.object.mode_set(mode='OBJECT')
        d = o.modifiers.new('d', 'DECIMATE'); d.ratio = tris / len(o.data.polygons); bpy.ops.object.modifier_apply(modifier='d'); print(f, 'triangles', len(o.data.polygons))
        o.data.materials.clear(); o.data.materials.append(mat(f))
        if f == 'arbalete': o.data.transform(Matrix.Rotation(math.radians(90), 4, 'Z'))
        if h.get('visee'):
            g = 1 if f == 'arbalete' else 2; z = [v.co[g] for v in o.data.vertices]; s = ech / (max(z) - min(z))
            c = V([(min(v.co[i] for v in o.data.vertices) + max(v.co[i] for v in o.data.vertices)) / 2 for i in range(3)])
            if f == 'faucon': c.z = min(z)
            for v in o.data.vertices: v.co = (v.co - c) * s
            w = poser(0)
            if f == 'faucon': w = Matrix.Translation((a.matrix_world @ P['LeftArm'].head) + V((.03, .02, .045)))
            o.parent = a; o.parent_type = 'BONE'; o.parent_bone = os_; bpy.context.view_layer.update(); o.matrix_world = w; bpy.context.view_layer.update()
            continue
        z = [v.co.z for v in o.data.vertices]; mil = (min(z) + max(z)) / 2; ech /= max(z) - min(z)   # ech : hauteur en mètres
        for v in o.data.vertices: v.co.z -= mil
        prise = prises.get(os_)
        if prise:                                  # la tige, et non le milieu de l'objet, passe dans la main
            zp = -dec.z / ech; tige = [v.co for v in o.data.vertices if abs(v.co.z - zp) < .2]
            cx, cy = [(min(q[i] for q in tige) + max(q[i] for q in tige)) / 2 for i in (0, 1)]
            for v in o.data.vertices: v.co.x -= cx; v.co.y -= cy
        poser(0); m = a.matrix_world @ P[os_].matrix; main = m.translation + m.col[1].to_3d().normalized() * (.16 if nom == 'rugmar' else .08)
        if prise: main = prise
        if h.get('plat'):                          # posée au creux de la main
            c, n, q = paume(a, corps, g, (.03, .17)); main = V((c.x, c.y, sorted(q[:, 2])[int(len(q) * .9)] + h['armes'][0][2] / 2 - .012)); dec = V((0, 0, 0))
        w = Matrix.Translation(main) @ rot @ Matrix.Scale(ech, 4) @ Matrix.Translation(dec / ech * 1.0)
        o.parent = a; o.parent_type = 'BONE'; o.parent_bone = os_; bpy.context.view_layer.update(); o.matrix_world = w; bpy.context.view_layer.update()
    if h.get('galop'):
        for n, d in (('Running', 16), ('Walking', 26)):
            x = bpy.data.actions.new(n + '_selle'); a.animation_data.action = x
            for i in range(5):
                poser([0, 1.6, 0, -1.6, 0][i], h['galop'] if n == 'Running' else [])
                for b in P: b.rotation_mode = 'QUATERNION'; b.keyframe_insert('rotation_quaternion', frame=i * d // 4); b.keyframe_insert('location', frame=i * d // 4)
            A[n] = x
        a.animation_data.action = None
    # animations : bras qui tiennent une arme rapprochés de la garde, dérive des hanches retirée
    def cles(ac, os_): return [c for c in ac.fcurves if c.data_path == f'pose.bones["{os_}"].rotation_quaternion']
    from mathutils import Quaternion
    poids = {'RightArm': .6, 'RightForeArm': .85, 'RightHand': 1}
    if nom == 'rugmar': poids.update({'LeftArm': .75, 'LeftForeArm': .9, 'LeftHand': 1})
    poids = h.get('poids', poids)
    if h.get('visee'): poids = {c + o_: 1 for c in ('Right', 'Left') for o_ in ('Arm', 'ForeArm', 'Hand')}
    for n in ('Running', 'Walking'):
        for os_, k in poids.items():
            cs = sorted(cles(A[n], os_), key=lambda c: c.array_index)
            for i in range(min(len(c.keyframe_points) for c in cs)):
                q = Quaternion([c.keyframe_points[i].co[1] for c in cs]).slerp(garde[os_], k)
                for c in cs: c.keyframe_points[i].co[1] = q[c.array_index]; c.keyframe_points[i].interpolation = 'LINEAR'
    R = {}
    if h.get('visee'):
        deb, fin = 0, 30; a.animation_data.action = None
        for f, p, k in ((0, JOUE, .06), (2, JOUE, .08), (7, JOUE, 0), (20, JOUE, 0), (30, BAS, 0)):
            for b in P: b.matrix_basis = Matrix()
            bpy.context.view_layer.update(); visee(a, P, rel, recul=k, **p)
            R[f] = {b.name: (b.matrix_basis.to_quaternion(), b.location.copy()) for b in P}
    elif h.get('estoc'):
        deb, fin = 0, 0; a.animation_data.action = None
        for f, plus in h['estoc']: poser(0, plus); R[f] = {b.name: (b.matrix_basis.to_quaternion(), b.location.copy()) for b in P}
    else: src, deb, fin = h['attaque']; a.animation_data.action = A[src]
    for i, f in enumerate(h.get('images', range(deb, fin + 1)) if not R else ()):
        sc.frame_set(f); R[deb + i] = {b.name: (b.matrix_basis.to_quaternion(), b.location.copy()) for b in P}
    att = bpy.data.actions.new('Attaque'); a.animation_data.action = att
    for f, r in R.items():
        for b in P:
            b.rotation_quaternion = r[b.name][0]; b.location = (0, 0, 0)
            if b.name == 'Hips' and nom in ('lourd', 'mage'):   # corps entier : garder la hauteur, pas le déplacement
                q = a.data.bones['Hips'].matrix_local.to_3x3(); l = q @ r['Hips'][1]; l = a.matrix_world.to_3x3() @ l; l.x = l.y = 0
                b.location = q.inverted() @ (a.matrix_world.to_3x3().inverted() @ l)
            b.keyframe_insert('rotation_quaternion', frame=f - deb); b.keyframe_insert('location', frame=f - deb)
    final = {'Attente': at, 'Course': A['Running'], 'Marche': A['Walking'], 'Attaque': att}
    if h.get('charge'):
        so = bpy.data.actions.new('Souffle'); R = []
        for f, plus in h['charge']: poser(0, plus); R.append((f, {b.name: b.matrix_basis.to_quaternion() for b in P}))
        a.animation_data.action = so
        for f, r in R:
            for b in P: b.rotation_quaternion = r[b.name]; b.location = (0, 0, 0); b.keyframe_insert('rotation_quaternion', frame=f); b.keyframe_insert('location', frame=f)
        final['Souffle'] = so
    if h.get('souffle'):
        src, images = h['souffle']; R = []; a.animation_data.action = A[src]
        for f in images:
            sc.frame_set(f); R.append({b.name: b.matrix_basis.to_quaternion() for b in P})
        so = bpy.data.actions.new('Souffle'); a.animation_data.action = so
        for f, r in enumerate(R):
            for b in P:
                b.rotation_quaternion = r[b.name] if (b.name.startswith('Left') or h.get('deux_bras') and b.name.startswith('Right')) and 'Leg' not in b.name and 'Foot' not in b.name and 'Toe' not in b.name else garde[b.name]
                b.location = (0, 0, 0); b.keyframe_insert('rotation_quaternion', frame=f); b.keyframe_insert('location', frame=f)
        final['Souffle'] = so
    a.animation_data.action = None
    for n, x in final.items():
        x.name = n; t = a.animation_data.nla_tracks.new(); t.name = n; t.strips.new(n, int(x.frame_range[0]), x); t.mute = True
    for x in list(bpy.data.actions):
        if x not in final.values(): bpy.data.actions.remove(x)
    for t in a.animation_data.nla_tracks: t.mute = False
    bpy.ops.export_scene.gltf(filepath=J + nom + '.glb', export_animation_mode='NLA_TRACKS', export_tangents=True, export_optimize_animation_size=True)
    print(nom, os.path.getsize(J + nom + '.glb') // 1024, 'Ko')
    if VUES:
        corps.data.materials[0].node_tree.nodes['Principled BSDF']
        for x in corps.data.materials[0].node_tree.nodes:
            if x.type == 'TEX_IMAGE' and 'couleur' in x.image.filepath: x.image = bpy.data.images.load(J + nom + '_equipe%d.png' % (nom not in ('rugmar', 'vesk', 'mage', 'tobrec', 'brannoc', 'isaude', 'quill', 'hjarn', 'rikka')))
        cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = 3.2
        s = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); s.data.energy = 3; sc.collection.objects.link(s); s.rotation_euler = (1, 0, .5)
        w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.6, .6, .6, 1)
        sc.view_settings.view_transform = 'Standard'; sc.render.engine = 'BLENDER_EEVEE_NEXT'; sc.render.resolution_x = sc.render.resolution_y = 380
        if h.get('cheval'):                     # aperçu en selle
            avant = set(bpy.data.actions); bpy.ops.import_scene.gltf(filepath=J + 'monture.glb'); q = next(o for o in bpy.context.selected_objects if o.type == 'ARMATURE')
            for t in q.animation_data.nla_tracks: t.mute = True
            q.animation_data.action = next(x for x in bpy.data.actions if x not in avant and x.name.startswith('Attente')); q.location -= V(SELLE)
        for t in a.animation_data.nla_tracks: t.mute = True
        for j, (n, fr) in enumerate((('Attente', 0), ('Course', 0), ('Course', 8), ('Attaque', 1), ('Attaque', 12), ('Attaque', 22))):
            a.animation_data.action = final[n]; sc.frame_set(fr)
            if h.get('poing') and j in (0, 2, 4):
                c = (a.matrix_world @ P['RightHand'].matrix) @ V((0, .12 / a.matrix_world.to_scale()[0], 0)); cam.data.ortho_scale = .7
                for k, d in enumerate((V((-.5, -1, .25)), V((1, -.5, .2)))):
                    d.normalize(); cam.location = c + d * 5; cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = f'{VUES}/main_{nom}_{j}_{k}.png'; bpy.ops.render.render(write_still=True)
                cam.data.ortho_scale = 3.2
            for k, az in enumerate((20, 200)):
                r = math.radians(az); d = V((math.sin(r), -math.cos(r), .1)).normalized(); cam.data.ortho_scale = 4.4 if h.get('cheval') else 3.2; cam.location = V((0, 0, 0 if h.get('cheval') else 1.15)) + d * 8; cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
                sc.render.filepath = f'{VUES}/c_{nom}_{j}_{k}.png'; bpy.ops.render.render(write_still=True)
# créature de brume : quadrupède, trois animations Meshy gardées telles quelles ; le coup est un bond fait par le jeu
if not SEUL or 'bete' in SEUL:
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.fps = 24
    bpy.ops.import_scene.gltf(filepath=S + 'bete.glb')
    a = next(o for o in sc.objects if o.type == 'ARMATURE')
    for o in list(sc.objects):
        if o.type == 'MESH' and len(o.data.vertices) < 100: bpy.data.objects.remove(o)
    corps = next(o for o in sc.objects if o.type == 'MESH'); corps.data.materials.clear(); corps.data.materials.append(mat('bete')); corps.name = 'Corps'
    for t in list(a.animation_data.nla_tracks): a.animation_data.nla_tracks.remove(t)
    for x in list(bpy.data.actions):
        x.name = 'Attente' if 'idle' in x.name else ('Course' if 'Running' in x.name else 'Marche')
        t = a.animation_data.nla_tracks.new(); t.name = x.name; t.strips.new(x.name, int(x.frame_range[0]), x)
    a.animation_data.action = None
    bpy.ops.export_scene.gltf(filepath=J + 'bete.glb', export_animation_mode='NLA_TRACKS', export_tangents=True, export_optimize_animation_size=True)
    print('bete', os.path.getsize(J + 'bete.glb') // 1024, 'Ko')
# monture d'Isaude : squelette Meshy. Les pans de tissu, pris pour des bras, sont laissés en place ; attente créée ici.
if not SEUL or 'monture' in SEUL:
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.fps = 24
    bpy.ops.import_scene.gltf(filepath=S + 'monture.glb'); a = next(o for o in sc.objects if o.type == 'ARMATURE'); P = a.pose.bones
    for o in list(sc.objects):
        if o.type == 'MESH' and len(o.data.vertices) < 100: bpy.data.objects.remove(o)
    corps = next(o for o in sc.objects if o.type == 'MESH'); corps.data.materials.clear(); corps.data.materials.append(mat('monture')); corps.name = 'Corps'
    for t in list(a.animation_data.nla_tracks): a.animation_data.nla_tracks.remove(t)
    for x in bpy.data.actions:
        x.name = 'Course' if 'Running' in x.name else 'Marche'
        for c in list(x.fcurves):
            if any(k in c.data_path for k in ('Shoulder', 'Arm', 'Hand')): x.fcurves.remove(c)
    x = bpy.data.actions.new('Attente'); a.animation_data.action = x
    for i, (cou, tete, dos) in enumerate(((0, 0, 0), (3, -5, .6), (0, 4, 0), (-3, 3, -.6), (0, 0, 0))):
        for b in P: b.rotation_mode = 'QUATERNION'; b.matrix_basis = Matrix()
        bpy.context.view_layer.update()
        for n, axe, deg in (('Spine02', 'X', dos), ('neck', 'X', cou), ('Head', 'X', -cou), ('Head', 'Z', tete * 3)):
            w = a.matrix_world @ P[n].matrix; c = w.translation.copy()
            P[n].matrix = a.matrix_world.inverted() @ Matrix.Translation(c) @ Matrix.Rotation(math.radians(deg), 4, axe) @ Matrix.Translation(-c) @ w; bpy.context.view_layer.update()
        for b in P: b.keyframe_insert('rotation_quaternion', frame=i * 20); b.keyframe_insert('location', frame=i * 20)
    a.animation_data.action = None
    for b in P: b.matrix_basis = Matrix()
    for x in bpy.data.actions:
        t = a.animation_data.nla_tracks.new(); t.name = x.name; t.strips.new(x.name, int(x.frame_range[0]), x)
    bpy.ops.export_scene.gltf(filepath=J + 'monture.glb', export_animation_mode='NLA_TRACKS', export_tangents=True, export_optimize_animation_size=True)
    print('monture', os.path.getsize(J + 'monture.glb') // 1024, 'Ko')
# Souche, la bête de Brannoc : modèle Meshy sans squelette. Squelette, poids, animations et bande de tissu créés ici.
if not SEUL or 'souche' in SEUL:
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.fps = 24
    bpy.ops.import_scene.gltf(filepath=S + 'souche.glb'); o = next(x for x in sc.objects if x.type == 'MESH')
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bas = min(v.co.z for v in o.data.vertices)
    for v in o.data.vertices: v.co.z -= bas               # les pieds au sol ; hauteur 1,9
    o.data.materials.clear(); o.data.materials.append(mat('souche')); o.name = 'Corps'
    doux = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - a) / (b - a))))
    PATTES = {'PAvG': (1, -1), 'PAvD': (-1, -1), 'PArG': (1, 1), 'PArD': (-1, 1)}
    # bande de tissu : une tranche du tronc, un peu gonflée
    bpy.ops.object.duplicate(); t = bpy.context.active_object; t.name = 'Tissu'
    import bmesh
    bm = bmesh.new(); bm.from_mesh(t.data); bm.normal_update()
    for co, no in (((0, 0, 1.24), (0, 0, 1)), ((0, 0, .98), (0, 0, -1))):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no, clear_outer=True)
    for v in bm.verts: v.co += v.normal * .035
    bm.to_mesh(t.data); bm.free(); t.data.materials.clear()
    m = bpy.data.materials.new('Tissu'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.85, .42, .03, 1); m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = .9; t.data.materials.append(m)
    ad = bpy.data.armatures.new('Os'); a = bpy.data.objects.new('Os', ad); sc.collection.objects.link(a)
    bpy.context.view_layer.objects.active = a; bpy.ops.object.mode_set(mode='EDIT')
    def os_(n, tete, bout, parent=None):
        b = ad.edit_bones.new(n); b.head = tete; b.tail = bout; b.parent = parent; return b
    r = os_('Racine', (0, 0, 0), (0, 0, .2)); c = os_('Tronc', (0, .1, .85), (0, .1, 1.25), r)
    for n, (x, y) in PATTES.items(): os_(n, (.42 * x, .42 * y, .85), (.5 * x, .5 * y, .05), c)
    bpy.ops.object.mode_set(mode='OBJECT')
    for q in (o, t):
        for n in ('Tronc', *PATTES): q.vertex_groups.new(name=n)
        for v in q.data.vertices:
            k = 1 - doux(v.co.z, .45, .95); reste = 1.0
            for n, (x, y) in PATTES.items():
                w = k * doux(v.co.x * x, -.12, .12) * doux(v.co.y * y, -.12, .12)
                if w > .001: q.vertex_groups[n].add([v.index], w, 'REPLACE'); reste -= w
            if reste > .001: q.vertex_groups['Tronc'].add([v.index], reste, 'REPLACE')
        q.parent = a; q.modifiers.new('Os', 'ARMATURE').object = a
    P = a.pose.bones; a.animation_data_create()
    for b in P: b.rotation_mode = 'QUATERNION'
    from mathutils import Quaternion
    def pose(f, tangage=0, roulis=0, haut=0, avant=0, pattes=None):
        """Angles en degrés autour des axes du monde ; pattes : balancement de chacune vers l'avant."""
        for b in P: b.matrix_basis = Matrix()
        def tourne(n, axe, deg):
            m3 = a.data.bones[n].matrix_local.to_3x3(); P[n].rotation_quaternion = (m3.inverted() @ Matrix.Rotation(math.radians(deg), 3, axe) @ m3).to_quaternion() @ P[n].rotation_quaternion
        tourne('Tronc', 'X', tangage); tourne('Tronc', 'Y', roulis)
        P['Tronc'].location = a.data.bones['Tronc'].matrix_local.to_3x3().inverted() @ V((0, -avant, haut))
        for n, g in (pattes or {}).items(): tourne(n, 'X', g - tangage)
        for b in P: b.keyframe_insert('rotation_quaternion', frame=f); b.keyframe_insert('location', frame=f)
    def action(n, images):
        x = bpy.data.actions.new(n); a.animation_data.action = x
        for i in images: pose(**i)
        a.animation_data.action = None; k = a.animation_data.nla_tracks.new(); k.name = n; k.strips.new(n, 0, x); return x
    fixe = {n: 0 for n in PATTES}
    action('Attente', [dict(f=f, haut=h, tangage=g, pattes=fixe) for f, h, g in ((0, 0, 0), (18, -.025, 1.2), (36, 0, 0), (54, -.02, -1), (72, 0, 0))])
    def allure(n, duree, ampli, saut, galop):
        l = []
        for i in range(9):
            p = i / 8 * math.tau
            ph = dict(PAvG=0, PAvD=.6, PArG=math.pi, PArD=math.pi + .6) if galop else dict(PAvG=0, PArD=0, PAvD=math.pi, PArG=math.pi)
            l.append(dict(f=round(i * duree / 8), haut=abs(math.sin(p)) * saut, tangage=(7 if galop else 2) * math.sin(p + .5), roulis=0 if galop else 2.5 * math.sin(p), pattes={k: -ampli * math.sin(p + q) for k, q in ph.items()}))
        return action(n, l)
    allure('Marche', 24, 17, .03, False); allure('Course', 12, 32, .16, True)
    action('Attaque', [dict(f=0, pattes=fixe), dict(f=5, tangage=-14, avant=-.18, haut=.06, pattes={'PAvG': 14, 'PAvD': 14, 'PArG': 0, 'PArD': 0}),
        dict(f=9, tangage=20, avant=.5, haut=.02, pattes={'PAvG': -30, 'PAvD': -30, 'PArG': 22, 'PArD': 22}), dict(f=13, tangage=14, avant=.4, pattes={'PAvG': -22, 'PAvD': -22, 'PArG': 16, 'PArD': 16}), dict(f=20, pattes=fixe)])
    bpy.ops.export_scene.gltf(filepath=J + 'souche.glb', export_animation_mode='NLA_TRACKS', export_tangents=True, export_optimize_animation_size=True)
    print('souche', os.path.getsize(J + 'souche.glb') // 1024, 'Ko')
    if VUES:
        cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = 3
        s = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); s.data.energy = 3; sc.collection.objects.link(s); s.rotation_euler = (1, 0, .5)
        w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.6, .6, .6, 1)
        sc.view_settings.view_transform = 'Standard'; sc.render.engine = 'BLENDER_EEVEE_NEXT'; sc.render.resolution_x = sc.render.resolution_y = 380
        for k in a.animation_data.nla_tracks: k.mute = True
        for j, (n, fr) in enumerate((('Attente', 0), ('Marche', 6), ('Course', 3), ('Course', 9), ('Attaque', 5), ('Attaque', 9))):
            a.animation_data.action = bpy.data.actions[n]; sc.frame_set(fr)
            for k, az in enumerate((30, 90)):
                g = math.radians(az); d = V((math.sin(g), -math.cos(g), .15)).normalized(); cam.location = V((0, 0, .95)) + d * 8; cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
                sc.render.filepath = f'{VUES}/c_souche_{j}_{k}.png'; bpy.ops.render.render(write_still=True)
