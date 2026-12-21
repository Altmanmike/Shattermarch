"""blender -b --factory-startup -P objets.py [-- nom…] : objets des compétences, tirs et décor des chemins, modelés ici -> prototype/models/obj_*.glb
Couleurs peintes sur les sommets, arêtes éclaircies. UV : x = couleur du camp, y = lumière propre (lus par shaders/objet.gdshader)."""
import bpy, bmesh, math, os, random, sys
from mathutils import Matrix, Vector as V
ICI = os.path.dirname(os.path.abspath(__file__)); J = ICI + '/../prototype/models/'
random.seed(4); A = random.uniform
BOIS, BOIS2, FER, FER2, BRONZE, OR, CUIR, PIERRE, PIERRE2, TERRE, NOIR, GLACE, OS, FEUILLE, RACINE, ROUGE, TOILE = [tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)) for h in
    ('7a5236', '5a3b28', '55525c', '37353f', 'a8743a', 'f0b83c', '8a5a38', '938779', '7a6f66', '6b4d36', '17110f', 'a8d4ee', 'e8dcc4', '6f9c3e', '5c4a2c', 'b03a32', 'd8c8a4')]
def lin(c): return tuple(((x + .055) / 1.055) ** 2.4 if x > .04 else x / 12.92 for x in c)
class Objet:
    def __init__(s): s.bm = bmesh.new(); s.c = s.bm.loops.layers.float_color.new('Color'); s.u = s.bm.loops.layers.uv.new('UVMap')
    def ajoute(s, bm, m, c, bord=.02, camp=0, feu=0, varie=.07, arete=1.35):
        """Biseaute la forme, éclaircit ses arêtes, assombrit son dessous, puis la fond dans l'objet."""
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); clair = set()
        if bord:
            e = [x for x in bm.edges if len(x.link_faces) == 2 and x.calc_face_angle(0) > .5]
            if e: clair = set(bmesh.ops.bevel(bm, geom=e, offset=bord, segments=1, affect='EDGES', profile=.5, clamp_overlap=True)['faces'])
        k = 1 + A(-varie, varie); z = [v.co.z for v in bm.verts]; bas, haut = min(z), max(z); n = {}
        for v in bm.verts: n[v] = s.bm.verts.new(m @ v.co)
        for f in bm.faces:
            try: g = s.bm.faces.new([n[v] for v in f.verts])
            except ValueError: continue
            q = k * (arete if f in clair else 1)
            if camp == .5: q *= .9 + .1 * random.random()
            for l, o in zip(g.loops, f.loops):
                h = (o.vert.co.z - bas) / (haut - bas + 1e-6); t = q * (.78 + .22 * h); l[s.c] = (*[min(1, x * t) for x in lin(c)], 1); l[s.u].uv = (camp, 1 - feu)
        bm.free()
    def pave(s, dim, p, c, rot=(0, 0, 0), bord=.02, serre=1.0, **k):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts: w = serre if v.co.z > 0 else 1; v.co = V((v.co.x * dim[0] * w, v.co.y * dim[1] * w, v.co.z * dim[2]))
        s.ajoute(bm, pos(p, rot), c, min(bord, min(dim) * .3), **k)
    def tube(s, r0, r1, h, p, c, rot=(0, 0, 0), n=12, bord=.015, **k):
        bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r0, radius2=max(r1, .0001), depth=h); s.ajoute(bm, pos(p, rot), c, bord, **k)
    def boule(s, r, p, c, ech=(1, 1, 1), n=2, rot=(0, 0, 0), **k):
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=n, radius=r); s.ajoute(bm, pos(p, rot) @ Matrix.Diagonal((*ech, 1)), c, 0, **k)
    def anneau(s, R, r, p, c, rot=(0, 0, 0), n=20, m=6, **k):
        bm = bmesh.new(); g = [[bm.verts.new(((R + r * math.cos(b * math.tau / m)) * math.cos(a * math.tau / n), (R + r * math.cos(b * math.tau / m)) * math.sin(a * math.tau / n), r * math.sin(b * math.tau / m))) for b in range(m)] for a in range(n)]
        for a in range(n):
            for b in range(m): bm.faces.new((g[a][b], g[(a + 1) % n][b], g[(a + 1) % n][(b + 1) % m], g[a][(b + 1) % m]))
        s.ajoute(bm, pos(p, rot), c, 0, **k)
    def liane(s, pts, r0, r1, c, n=7, **k):
        """Tube le long d'une courbe, de plus en plus fin."""
        bm = bmesh.new(); L = []; pts = [V(p) for p in pts]
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); x = d.orthogonal().normalized() if i == 0 else (L[-1][1] - d * L[-1][1].dot(d)).normalized(); y = d.cross(x); r = r0 + (r1 - r0) * i / (len(pts) - 1)
            L.append(([bm.verts.new(p + (x * math.cos(a * math.tau / n) + y * math.sin(a * math.tau / n)) * r) for a in range(n)], x))
        for (a, _), (b, _) in zip(L, L[1:]):
            for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        bm.faces.new(L[0][0][::-1]); bm.faces.new(L[-1][0]); s.ajoute(bm, Matrix(), c, 0, **k)
    def cristal(s, r, h, p, c=GLACE, rot=(0, 0, 0), **k):
        bm = bmesh.new(); n = 6; a0 = A(0, 1); b = [bm.verts.new((r * .75 * math.cos(a0 + i * math.tau / n), r * .75 * math.sin(a0 + i * math.tau / n), 0)) for i in range(n)]
        m = [bm.verts.new((r * A(.9, 1.1) * math.cos(a0 + i * math.tau / n), r * A(.9, 1.1) * math.sin(a0 + i * math.tau / n), h * A(.6, .74))) for i in range(n)]; t = bm.verts.new((r * A(-.2, .2), r * A(-.2, .2), h))
        for i in range(n): j = (i + 1) % n; bm.faces.new((b[i], b[j], m[j], m[i])); bm.faces.new((m[i], m[j], t))
        bm.faces.new(b[::-1]); s.ajoute(bm, pos(p, rot), c, r * .07, arete=1.5, **k)
    def tissu(s, large, haut, p, nx=8, nz=10, pointe=.0, c=(1, 1, 1), franges=0):
        """Pan de tissu à deux faces, accroché par le haut ; le jeu le fait onduler  (transparence .5 : c'est à ça que le shader reconnaît le tissu)."""
        for cote in (1, -1):
            g = [[s.bm.verts.new(V(p) + V(((i / nx - .5) * large, .012 * cote, -j / nz * haut - (pointe * (1 - abs(i / nx * 2 - 1)) * (j / nz)) + (franges * (i % 2) if j == nz else 0)))) for i in range(nx + 1)] for j in range(nz + 1)]
            for j in range(nz):
                for i in range(nx):
                    q = (g[j][i], g[j + 1][i], g[j + 1][i + 1], g[j][i + 1]); f = s.bm.faces.new(q if cote > 0 else q[::-1]); bord = i in (0, nx - 1) or j in (0, nz - 1); x, z = (i + .5) / nx - .5, (j + .5) / nz - .42; motif = abs(x) * 2.2 + abs(z) * 1.7 < .42 and abs(x) * 2.2 + abs(z) * 1.7 > .2
                    for l in f.loops: l[s.c] = (*(lin((.95, .9, .78)) if bord or motif else c), .5); l[s.u].uv = (0 if bord or motif else 1, 1)
    def fini(s, nom, sol=False):
        bpy.ops.wm.read_factory_settings(use_empty=True); me = bpy.data.meshes.new(nom)
        if sol: b = min(v.co.z for v in s.bm.verts); [setattr(v.co, 'z', v.co.z - b) for v in s.bm.verts]
        s.bm.to_mesh(me); o = bpy.data.objects.new(nom, me); bpy.context.scene.collection.objects.link(o); me.color_attributes.active_color_index = 0; me.color_attributes.render_color_index = 0
        bpy.ops.export_scene.gltf(filepath=f'{J}obj_{nom}.glb', export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_animations=False, export_materials='NONE')
        z = [v.co for v in me.vertices]; print('OBJET', nom, len(me.polygons), 'faces', [round(max(v[i] for v in z) - min(v[i] for v in z), 2) for i in range(3)], os.path.getsize(f'{J}obj_{nom}.glb') // 1024, 'Ko')
def pos(p, rot): return Matrix.Translation(V(p)) @ (Matrix.Rotation(rot[2], 4, 'Z') @ Matrix.Rotation(rot[1], 4, 'Y') @ Matrix.Rotation(rot[0], 4, 'X'))
P = math.pi
# Blender : Z vers le haut, l'avant du jeu (-Z) est +Y ici.
def mortier(o):
    for x in (-.52, .52):
        o.pave((.16, 1.5, .34), (x, 0, .42), BOIS); o.pave((.18, .16, .36), (x, .55, .42), FER); o.pave((.18, .16, .36), (x, -.55, .42), FER); o.pave((.14, .5, .5), (x, .02, .72), BOIS2, serre=.6)
        for y in (-.45, .45):
            o.tube(.3, .3, .1, (x * 1.32, y, .3), BOIS2, (0, P / 2, 0), 14); o.anneau(.3, .035, (x * 1.32, y, .3), FER, (0, P / 2, 0), 16, 5); o.tube(.08, .06, .18, (x * 1.36, y, .3), BRONZE, (0, P / 2, 0), 8)
    for y in (-.6, 0, .6): o.pave((1.0, .16, .12), (0, y, .34), BOIS2)
    r = (-.62, 0, 0); m = pos((0, 0, .85), r)
    def le_long(h): return tuple(m @ V((0, 0, h)))
    o.boule(.34, le_long(-.18), BRONZE, n=2); o.tube(.34, .29, .5, le_long(.05), BRONZE, r, 16); o.tube(.27, .3, .75, le_long(.62), BRONZE, r, 16)
    for h, q in ((-.05, .37), (.28, .345), (.62, .32), (1.0, .36)): o.tube(q, q, .09, le_long(h), FER2 if h < .9 else OR, r, 16)
    o.tube(.22, .22, .03, le_long(1.045), NOIR, r, 14, 0); o.tube(.07, .07, 1.2, (0, 0, .85), FER, (0, P / 2, 0), 8)
    o.pave((.72, .05, .3), (0, .79, .42), (1, 1, 1), camp=1); o.pave((.72, .05, .3), (0, -.79, .42), (1, 1, 1), camp=1)
    for p in ((-.95, .75, .16), (-.7, .95, .16), (-.82, .84, .4)): o.boule(.17, p, FER2, n=2); o.tube(.04, .04, .1, (p[0], p[1], p[2] + .18), OR, n=6)
def foreuse(o):
    o.tube(1.25, 1.35, 2.2, (0, -1.1, 1.55), FER, (P / 2, 0, 0), 18, .05); o.tube(1.42, 1.42, .22, (0, -.1, 1.55), BRONZE, (P / 2, 0, 0), 18, .03); o.tube(1.38, 1.38, .22, (0, -2.1, 1.55), BRONZE, (P / 2, 0, 0), 18, .03); o.tube(1.38, 1.38, .5, (0, -1.1, 1.55), (1, 1, 1), (P / 2, 0, 0), 18, .02, camp=1)
    for k in range(12):
        for y in (-.1, -2.1): o.boule(.07, (1.44 * math.cos(k * P / 6), y, 1.55 + 1.44 * math.sin(k * P / 6)), OR, n=1)
    for x in (-1.25, 1.25):
        o.pave((.5, 3.0, .7), (x, -1.0, .42), FER2, bord=.12)
        for k in range(8): o.pave((.56, .16, .8), (x, -2.3 + k * .37, .42), BOIS2, bord=.03)
        o.tube(.13, .13, 1.0, (x * .55, -2.0, 3.0), BRONZE, n=10); o.tube(.2, .16, .2, (x * .55, -2.0, 3.5), FER2, n=10)
    o.tube(.42, .42, .14, (0, -2.26, 1.7), OR, (P / 2, 0, 0), 14)
    for k in range(8): o.pave((.12, .14, .2), (.46 * math.cos(k * P / 4), -2.26, 1.7 + .46 * math.sin(k * P / 4)), OR, (0, -k * P / 4 + P / 2, 0))
    o.boule(.26, (0, -1.2, 2.95), OR, n=2, feu=1); o.tube(.3, .34, .12, (0, -1.2, 2.86), BRONZE, n=12)
def meche(o):
    """La pointe de la foreuse, à part : elle tourne. L'axe est +Y, la base à l'origine."""
    o.tube(1.3, .02, 3.0, (0, 1.5, 0), FER, (-P / 2, 0, 0), 20, 0); o.tube(1.42, 1.42, .3, (0, 0, 0), BRONZE, (P / 2, 0, 0), 20, .04)
    for q in range(3):
        n = 34
        for i in range(n):
            u = i / n; r = 1.34 * (1 - u) + .03; a = q * math.tau / 3 + u * 9.5; o.pave((.34 * (1 - u) + .05, .2, .3 * (1 - u) + .06), (r * math.cos(a), .1 + u * 2.85, r * math.sin(a)), (.78, .76, .8), (.35, -a, 0), bord=.02, varie=.03)
def bourse(o):
    o.boule(.34, (0, 0, .27), CUIR, (1.05, .95, .82), 3); o.boule(.22, (.05, -.02, .5), CUIR, (1, 1, .8), 2); o.anneau(.135, .035, (.03, 0, .64), OR, n=14); o.tube(.1, .22, .2, (.03, 0, .77), CUIR, n=9, bord=.02)
    o.liane([(.16, -.02, .64), (.3, -.1, .55), (.36, -.16, .38), (.34, -.2, .25)], .022, .018, OR); o.boule(.045, (.34, -.2, .22), OR, n=1)
    o.pave((.16, .02, .16), (0, -.335, .3), OR, (0, P / 4, 0)); o.pave((.09, .03, .09), (0, -.34, .3), ROUGE, (0, P / 4, 0))
    for i in range(13): a = A(0, math.tau); r = A(.32, .62); o.tube(.075, .075, .022, (r * math.cos(a), r * math.sin(a), .02 + A(0, .03)), OR, (A(-.3, .3), A(-.3, .3), 0), 10, .006)
def collet(o):
    o.anneau(.62, .05, (0, 0, .07), FER2, n=26); o.tube(.24, .2, .07, (0, 0, .06), FER, n=12); o.tube(.1, .1, .04, (0, 0, .11), (1, 1, 1), n=10, camp=1); o.pave((1.24, .1, .05), (0, 0, .05), FER); o.pave((.1, 1.24, .05), (0, 0, .05), FER)
    for s in (-1, 1):
        for k in range(9): a = (k + .5) * P / 9; x, y = .62 * math.cos(a), .62 * math.sin(a) * s; o.tube(.05, .004, .3, (x * .97, y * .97, .22), (.8, .8, .84), (0, .3 * -math.cos(a), 0), 5, 0)
        o.liane([(.7 * s, 0, .06), (.8 * s, .14, .16), (.66 * s, .24, .06)], .035, .035, FER)
    for k in range(6): o.anneau(.07, .02, (-.72 - k * .1, .1 * math.sin(k * 1.3), .05), FER, (P / 2 * (k % 2), 0, A(-.4, .4)), 9, 5)
    o.tube(.05, .03, .26, (-1.36, 0, .12), BOIS, n=7)
def trou(o):
    for k in range(18):
        a = k * math.tau / 18; r = A(1.35, 1.6); o.boule(A(.24, .42), (r * math.cos(a), r * math.sin(a), A(0, .08)), TERRE, (1.2, 1, A(.55, .8)), 2, (0, 0, a))
    for k in range(9): a = A(0, math.tau); o.boule(A(.07, .16), (A(1.7, 2.1) * math.cos(a), A(1.7, 2.1) * math.sin(a), .05), PIERRE2, n=1)
    o.tube(1.32, 1.32, .06, (0, 0, .05), NOIR, n=22, bord=0)
    for a in range(4):
        c = a * P / 2; o.pave((1.9, .22, .16), (1.12 * math.cos(c), 1.12 * math.sin(c), .3), BOIS, (0, A(-.03, .03), c + P / 2), bord=.03)
    for x in (-.32, .32): o.pave((.1, .1, 1.7), (x, .95, .7), BOIS2, (.2, 0, 0))
    for z in (.35, .7, 1.05, 1.4): o.pave((.7, .08, .08), (0, .98 - z * .2 + .12, z), BOIS)
    o.pave((.06, .06, 1.5), (1.25, -.7, .75), BOIS2); o.tissu(.5, .34, (1.5, -.7, 1.45), 4, 3)
def racine(o):
    """Une racine qui sort de terre et se recourbe vers le centre (+Y)."""
    pts = [(0, -.3 + .18 * i, 0) for i in range(2)] + [(.08 * math.sin(i * 1.3), .05 + .16 * i - .012 * i * i, .24 * i - .017 * i * i) for i in range(1, 8)]; o.liane(pts, .2, .02, RACINE, 8)
    o.liane([(.05, .1, .1), (.3, .12, .42), (.42, .3, .72), (.36, .46, .86)], .09, .015, RACINE, 6); o.liane([(-.04, 0, .05), (-.3, -.1, .3), (-.46, .02, .62)], .08, .015, RACINE, 6)
    for i in range(2, 8): p = V(pts[i + 1]); a = i * 2.1; o.tube(.045, .003, .17, tuple(p + V((math.cos(a) * .12, -.05, .05))), OS, (A(-.4, .4), math.cos(a) * 1.2, 0), 5, 0)
    for p in ((.36, .46, .9), (-.46, .02, .66), (.06, .86, 1.28), (.3, .16, .5), (-.2, -.06, .28)):
        for k in range(3): a = k * 2.1 + A(0, 1); o.boule(.12, (p[0] + .1 * math.cos(a), p[1] + .1 * math.sin(a), p[2] + .04), FEUILLE, (1, .5, .16), 1, (A(-.4, .4), A(-.4, .4), a), varie=.2)
def glace(o):
    """Bouquet de cristaux, environ 1 de haut."""
    o.cristal(.17, 1.0, (0, 0, -.05), rot=(A(-.08, .08), A(-.08, .08), 0))
    for k in range(6): a = k * math.tau / 6 + A(-.3, .3); h = A(.35, .72); o.cristal(A(.08, .13), h, (.17 * math.cos(a), .17 * math.sin(a), -.05), rot=(-.5 * math.sin(a) * A(.6, 1), .5 * math.cos(a) * A(.6, 1), 0))
    for k in range(7): a = A(0, math.tau); r = A(.25, .5); o.cristal(.05, A(.1, .2), (r * math.cos(a), r * math.sin(a), -.02), rot=(A(-.6, .6), A(-.6, .6), 0))
def mur(o):
    """Mur de Rugmar : 8 m de long, 3 de haut, 0,8 d'épaisseur. Le faux mur de Quill est le même."""
    z = 0
    for r, h in enumerate((.62, .56, .54, .52, .46)):
        x = -4.0
        while x < 3.99:
            l = min(A(.75, 1.35), 4 - x); l = 4 - x if 4 - x - l < .5 else l; o.pave((l - .03, .8 - .05 * (r % 2) + A(-.04, .04), h - .03), (x + l / 2, A(-.02, .02), z + h / 2), PIERRE if (r + int(x * 3)) % 3 else PIERRE2, (0, 0, A(-.02, .02)), bord=.05, varie=.14); x += l
        z += h
    for x in (-3.7, -1.25, 1.25, 3.7):
        o.pave((.44, 1.0, 2.75), (x, 0, 1.37), PIERRE2, serre=.86, bord=.05); o.pave((.5, 1.04, .12), (x, 0, .9), FER); o.pave((.48, .98, .12), (x, 0, 2.1), FER)
        for y in (-1, 1): o.boule(.055, (x - .14, .52 * y, .9), OR, n=1); o.boule(.055, (x + .14, .52 * y, .9), OR, n=1)
        o.pave((.6, 1.05, .22), (x, 0, 2.86), PIERRE); o.tube(.34, .02, .34, (x, 0, 3.12), PIERRE2, (0, 0, P / 4), 4)
    o.pave((8.06, .92, .2), (0, 0, 2.62), (1, 1, 1), camp=1, bord=.03)
    for x in (-2.48, 0, 2.48):
        for y in (-1, 1): o.pave((.62, .07, .62), (x, .42 * y, 1.6), FER, (0, P / 4, 0)); o.pave((.42, .09, .42), (x, .42 * y, 1.6), (1, 1, 1), (0, P / 4, 0), camp=1)
def carreau(o):
    """Tirs : la pointe vers +Y."""
    o.tube(.026, .026, 1.0, (0, -.05, 0), BOIS, (P / 2, 0, 0), 7, 0); o.tube(.075, .002, .28, (0, .58, 0), (.8, .8, .85), (-P / 2, 0, 0), 4, 0); o.tube(.04, .05, .08, (0, .42, 0), BRONZE, (P / 2, 0, 0), 8); o.anneau(.03, .012, (0, -.18, 0), OR, (P / 2, 0, 0), 10, 5)
    for k in range(3):
        a = k * math.tau / 3
        for i in range(4): o.pave((.012, .1, .1 - .012 * i), (.075 * math.cos(a), -.3 - i * .075, .075 * math.sin(a)), ROUGE, (.35, -a + P / 2, 0), bord=0, varie=.2)
def graine(o):
    o.boule(.13, (0, .02, 0), (.75, .95, .4), (.85, 1.35, .85), 2, feu=.85); o.tube(.05, .002, .16, (0, .22, 0), RACINE, (-P / 2, 0, 0), 6, 0)
    for k in range(5): a = k * math.tau / 5; o.boule(.17, (.11 * math.cos(a), -.16, .11 * math.sin(a)), FEUILLE, (.42, 1.1, .1), 2, (.45, -a + P / 2, 0), varie=.25)
def lame(o):
    for k, (x, h) in enumerate(((0, .52), (.12, .36), (-.12, .36))): o.cristal(.06, h, (x, -.2 + abs(x), 0), (.72, .42, .86), (-P / 2, 0, -x * 2.4), feu=.35)
    o.tube(.05, .05, .1, (0, -.2, 0), OR, (P / 2, 0, 0), 8)
def ecu(o):
    o.tube(.17, .17, .035, (0, 0, 0), (.92, .5, .26), n=18, bord=.01); o.anneau(.15, .014, (0, 0, .018), OR, n=18, m=5); o.anneau(.15, .014, (0, 0, -.018), OR, n=18, m=5); o.pave((.1, .1, .052), (0, 0, 0), OR, (0, 0, P / 4))
def etendard(o):
    """Mât de 5 m et bannière qui pend. Le tissu regarde vers +Y et -Y."""
    o.tube(.34, .24, .3, (0, 0, .15), PIERRE2, n=8, bord=.04); o.tube(.075, .055, 5.0, (0, 0, 2.6), BOIS2, n=8); o.tube(.05, .05, 1.5, (0, .02, 4.7), BOIS2, (0, P / 2, 0), 7)
    for x in (-.77, .77): o.boule(.08, (x, .02, 4.7), OR, n=1)
    o.tube(.09, .002, .36, (0, 0, 5.26), OR, n=6, bord=0); o.anneau(.09, .025, (0, 0, 4.7), OR, n=10)
    for z in (.6, 1.6): o.anneau(.075, .02, (0, 0, z), FER, n=10, m=5)
    o.tissu(1.3, 2.5, (0, .14, 4.66), pointe=.42)
def fanion(o):
    """Petit drapeau de bord de chemin, 2,3 m."""
    o.tube(.045, .035, 2.3, (0, 0, 1.15), BOIS2, n=7); o.boule(.06, (0, 0, 2.34), OR, n=1); o.tissu(.72, .44, (.38, 0, 2.24), 7, 4)
def lanterne(o):
    o.pave((.3, .3, .2), (0, 0, .1), PIERRE2, bord=.04); o.pave((.13, .13, 2.5), (0, 0, 1.35), BOIS, bord=.025); o.pave((.09, .8, .09), (0, .3, 2.5), BOIS); o.pave((.07, .5, .07), (0, .2, 2.28), BOIS2, (.75, 0, 0)); o.anneau(.05, .014, (0, .6, 2.42), FER, (0, P / 2, 0), 8, 5)
    o.tube(.15, .03, .13, (0, .6, 2.3), FER2, n=6); o.tube(.1, .1, .24, (0, .6, 2.11), (1, .78, .36), n=6, bord=0, feu=1); o.tube(.13, .13, .04, (0, .6, 1.98), FER2, n=6)
    for k in range(6): a = k * P / 3; o.pave((.018, .018, .26), (.115 * math.cos(a), .6 + .115 * math.sin(a), 2.11), FER2, bord=0)
    o.pave((.17, .17, .05), (0, 0, .75), FER)
def bordure(o):
    """Pierres plates de bord de chemin, sur 3 m le long de X."""
    x = -1.5
    while x < 1.45: l = A(.28, .62); o.pave((l - .04, A(.26, .4), A(.12, .22)), (x + l / 2, A(-.07, .07), A(.03, .08)), PIERRE if random.random() < .6 else PIERRE2, (A(-.08, .08), A(-.08, .08), A(-.2, .2)), bord=.045, varie=.16); x += l
def puits(o):
    for r in range(4):
        n = 11
        for k in range(n):
            a = (k + .5 * (r % 2)) * math.tau / n; o.pave((.86, .4, .29), (1.38 * math.cos(a), 1.38 * math.sin(a), .15 + r * .29), PIERRE if (k + r) % 3 else PIERRE2, (0, 0, a + P / 2), bord=.045, varie=.14)
    for k in range(12): a = k * math.tau / 12; o.pave((.84, .56, .14), (1.4 * math.cos(a), 1.4 * math.sin(a), 1.22), PIERRE, (0, 0, a + P / 2), bord=.035, varie=.12)
    o.tube(1.2, 1.2, .04, (0, 0, .8), (.16, .33, .38), n=22, bord=0)
    for x in (-1.36, 1.36): o.pave((.2, .24, 2.3), (x, 0, 2.3), BOIS, bord=.03); o.pave((.16, .9, .14), (x, .0, 3.2), BOIS2)
    o.tube(.11, .11, 2.6, (0, 0, 2.35), BOIS2, (0, P / 2, 0), 9); o.tube(.17, .17, .5, (0, 0, 2.35), TOILE, (0, P / 2, 0), 10); o.pave((.06, .5, .07), (1.56, .2, 2.35), FER); o.liane([(0, 0, 2.3), (0, .02, 1.8), (0, 0, 1.5)], .025, .025, TOILE)
    o.tube(.17, .22, .34, (0, 0, 1.32), BOIS, n=11); o.anneau(.2, .02, (0, 0, 1.4), FER, n=12, m=5)
    for s in (-1, 1):
        for i in range(4):
            for k in range(7): o.pave((.47, .46, .07), (-1.32 + k * .44, s * (.17 + i * .29), 4.02 - i * .25), (.6, .27, .2), (-s * .72, 0, A(-.03, .03)), bord=.02, varie=.16)
    o.pave((3.3, .16, .14), (0, 0, 4.17), BOIS2)
def tonneaux(o):
    for p, h in (((0, 0), .95), ((.72, .16), .85)):
        o.tube(.3, .36, h / 2, (*p, h / 4), BOIS, n=12); o.tube(.36, .3, h / 2, (*p, h * .75), BOIS, n=12)
        for z in (.14, h / 2, h - .12): o.anneau(.335 if z != h / 2 else .365, .022, (*p, z), FER, n=16, m=5)
        o.tube(.28, .28, .03, (*p, h), BOIS2, n=12)
    o.pave((.62, .62, .56), (.2, -.72, .28), BOIS, (0, 0, .3), bord=.03)
    for z in (.05, .51): o.pave((.68, .68, .08), (.2, -.72, z), BOIS2, (0, 0, .3))
    o.boule(.26, (.86, -.6, .2), TOILE, (1, 1, .85), 2)
CREPI = (1, 1, 1); TOIT = (.92, .92, .92)
def toit(o, L, D, h0, h, deb=.45, k=1.0):
    """Toit à deux pans le long de X, en rangées de tuiles (UV.x = .5 : couleur des toits de la carte)."""
    pente = math.atan2(h, D / 2 + deb); long = math.hypot(D / 2 + deb, h); n = int(long / .32) + 1
    for s in (-1, 1):
        for i in range(n):
            u = (i + .5) / n; y = s * (D / 2 + deb) * (1 - u); z = h0 - deb * math.tan(pente) + (h + deb * math.tan(pente)) * u
            x = -L / 2 - .3
            while x < L / 2 + .29:
                l = min(A(.5, .8), L / 2 + .3 - x); o.pave((l - .02, long / n + .06, .07), (x + l / 2, y, z + .03), TOIT, (-s * pente + A(-.03, .03), 0, 0), bord=.02, camp=.5, varie=.13); x += l
    o.pave((L + .75, .22, .18), (0, 0, h0 + h + .07), TOIT, bord=.04, camp=.5)
    for x in (-1, 1):
        for s in (-1, 1): o.pave((.06, long + .1, .2), (x * (L / 2 + .33), s * (D / 2 + deb) / 2, h0 + h / 2 - .05), BOIS2, (-s * pente, 0, 0))
def pignon(o, x, D, h0, h):
    bm = bmesh.new(); q = ((0, -D / 2, 0), (0, D / 2, 0), (0, 0, h)); bm.faces.new([bm.verts.new(p) for p in q]); bm.faces.new([bm.verts.new((p[0] + .001, p[1], p[2])) for p in q][::-1]); o.ajoute(bm, pos((x, 0, h0), (0, 0, 0)), CREPI, 0, camp=1)
    for s in (-1, 1): o.pave((.12, math.hypot(D / 2, h) - .1, .14), (x + .03 * (1 if x > 0 else -1), s * D / 4, h0 + h / 2), BOIS2, (-s * math.atan2(h, D / 2), 0, 0))
    o.pave((.12, .12, h - .1), (x + .03 * (1 if x > 0 else -1), 0, h0 + h / 2), BOIS2)
def fenetre(o, x, y, z, face, w=.8, h=1.0):
    """Fenêtre sur la façade dont la normale est (0, face) : vitre éclairée, croisillon, volets, appui."""
    r = (0, 0, 0) if face else (0, 0, P / 2); f = face or 1
    def at(dx, dy, dz): return (x + dx, y + dy * f, z + dz) if face else (x + dy * f, y + dx, z + dz)
    o.pave((w + .2, .12, h + .2), at(0, .02, 0), BOIS2, r); o.pave((w, .06, h), at(0, .07, 0), (1, .76, .42), r, bord=0, feu=.6)
    o.pave((.06, .1, h), at(0, .1, 0), BOIS2, r); o.pave((w, .1, .06), at(0, .1, .1), BOIS2, r); o.pave((w + .35, .26, .09), at(0, .12, -h / 2 - .08), BOIS2, r)
    for s in (-1, 1):
        o.pave((w / 2, .06, h + .04), at(s * (w * .75 + .06), .1, 0), (.25, .42, .38), r, bord=.015, varie=.12)
        for k in range(3): o.pave((w / 2 - .06, .03, .04), at(s * (w * .75 + .06), .14, -h / 2 + .2 + k * .3), BOIS2, r, bord=0)
    o.pave((w + .2, .24, .2), at(0, .2, -h / 2 - .22), BOIS, r)
    for k in range(5): o.boule(.08, at(-w / 2 + .1 + k * (w - .2) / 4, .22, -h / 2 - .08), random.choice(((.85, .25, .3), (.95, .8, .3), (.9, .45, .6), FEUILLE)), n=1)
def maison(o, etage=False):
    """Maison de village : 6 x 5, murs de 3,2. Façade (porte) vers -Y. Crépi : UV.x = 1, couleur des maisons de la carte."""
    L, D, H = 6.0, 5.0, 3.2
    o.pave((L + .3, D + .3, .55), (0, 0, .27), PIERRE2, bord=.06)
    for x in (-1, 1):
        for y in (-1, 1): o.pave((.6, .6, .6), (x * (L / 2 - .15), y * (D / 2 - .15), .3), PIERRE, bord=.06)
    if etage:
        o.pave((L, D, 1.6), (0, 0, 1.3), PIERRE, bord=.05)
        x = -L / 2
        for r in range(3):
            x = -L / 2 - .1 * (r % 2)
            while x < L / 2: l = min(A(.6, 1.1), L / 2 - x); o.pave((l - .03, D + .06, .5), (x + l / 2, 0, .75 + r * .5), PIERRE if random.random() < .6 else PIERRE2, bord=.05, varie=.14); x += l
        o.pave((L + .5, D + .5, .25), (0, 0, 2.2), BOIS2); z0, Lh, Dh = 2.3, L + .4, D + .4
        o.pave((Lh, Dh, 1.7), (0, 0, z0 + .85), CREPI, bord=.02, camp=1)
    else:
        o.pave((L, D, H - .55), (0, 0, .55 + (H - .55) / 2), CREPI, bord=.02, camp=1); z0, Lh, Dh = .55, L, D
    top = z0 + (1.7 if etage else H - .55)
    for x in (-Lh / 2, Lh / 2):
        for y in (-Dh / 2, Dh / 2): o.pave((.24, .24, top - z0), (x, y, (z0 + top) / 2), BOIS2, bord=.03)
    for y in (-Dh / 2, Dh / 2):
        o.pave((Lh + .1, .2, .2), (0, y, top - .05), BOIS2); o.pave((Lh + .1, .2, .18), (0, y, z0 + .09), BOIS2)
        for x in (-Lh / 4, Lh / 4): o.pave((.18, .16, top - z0), (x, y, (z0 + top) / 2), BOIS2)
        for x in (-Lh * 3 / 8, Lh * 3 / 8): o.pave((.14, .14, math.hypot(Lh / 4, top - z0) - .1), (x, y, (z0 + top) / 2), BOIS2, (0, (1 if x > 0 else -1) * math.atan2(Lh / 4, top - z0), 0))
    for x in (-Lh / 2, Lh / 2):
        o.pave((.2, Dh + .1, .2), (x, 0, top - .05), BOIS2)
        o.pave((.14, .14, math.hypot(Dh / 2, top - z0) - .1), (x, -Dh / 4, (z0 + top) / 2), BOIS2, (math.atan2(Dh / 2, top - z0), 0, 0))
        pignon(o, x, Dh, top, 2.3)
    toit(o, Lh, Dh, top, 2.3)
    o.pave((.75, .75, 1.6), (Lh / 4, Dh / 4, top + 1.7), PIERRE, bord=.06); o.pave((.9, .9, .18), (Lh / 4, Dh / 4, top + 2.55), PIERRE2); o.pave((.5, .5, .06), (Lh / 4, Dh / 4, top + 2.65), NOIR, bord=0)
    y = -Dh / 2 - .02
    o.pave((1.35, .2, 2.25), (-.2, y, z0 + 1.1 - (.0 if not etage else 1.75) + (1.75 if etage else 0) - (z0 - .55) * 0), BOIS2) if False else None
    zp = .55; o.pave((1.3, .2, 2.15), (-.3, -D / 2 - .03, zp + 1.07), BOIS2); o.pave((1.05, .12, 1.95), (-.3, -D / 2 - .07, zp + .98), BOIS, bord=.02)
    for k in range(4): o.pave((.02, .14, 1.9), (-.3 - .39 + k * .26, -D / 2 - .1, zp + .98), BOIS2, bord=0)
    o.boule(.05, (.05, -D / 2 - .16, zp + 1.0), OR, n=1); o.pave((1.6, .55, .18), (-.3, -D / 2 - .3, .1), PIERRE, bord=.05)
    o.pave((1.7, .5, .1), (-.3, -D / 2 - .25, zp + 2.35), BOIS2, (-.35, 0, 0))
    o.tube(.11, .14, .3, (-1.2, -D / 2 - .3, .15), BOIS, n=9); o.boule(.17, (-1.2, -D / 2 - .3, .38), FEUILLE, (1, 1, .6), 1)
    if etage:
        for x in (-1.9, 0, 1.9): fenetre(o, x, -Dh / 2 - .02, z0 + .95, -1)
        fenetre(o, 1.6, -D / 2 - .02, 1.45, -1, .6, .7)
        for y in (-1, 1): fenetre(o, Lh / 2 + .02, y * 1.1, z0 + .95, 0); fenetre(o, -Lh / 2 - .02, y * 1.1, z0 + .95, 0)
        for x in (-1.5, 1.5): fenetre(o, x, Dh / 2 + .02, z0 + .95, 1)
        fenetre(o, -1.6, D / 2 + .02, 1.45, 1, .6, .7)
    else:
        for x in (1.6,): fenetre(o, x, -D / 2 - .02, 1.75, -1)
        fenetre(o, -1.4, D / 2 + .02, 1.75, 1); fenetre(o, 1.4, D / 2 + .02, 1.75, 1); fenetre(o, L / 2 + .02, 0, 1.75, 0)
    for k in range(3): o.pave((A(.4, .7), A(.4, .6), A(.3, .5)), (L / 2 + .6 + A(0, .3), -D / 2 + .5 + k * .7, .2), BOIS, (0, 0, A(-.3, .3)), bord=.03)
def maison2(o): maison(o, True)
def grue(o):
    """Grue de chantier en bois : mât à quatre pieds (emprise 1,2), flèche vers -Y, treuil à manivelle, bloc pendu à 5,6 m du mât."""
    for x in (-1, 1):
        for y in (-1, 1): o.pave((.26, .26, 6.9), (x * .36, y * .36, 3.45), BOIS, (y * .035, -x * .035, 0), bord=.03)
    for z in (.4, 2.3, 4.2, 6.1):
        for r in (0, P / 2): o.pave((1.05, .16, .16), (0, 0, z), BOIS2, (0, 0, r)) if False else None
        for x in (-1, 1): o.pave((.12, .95 - z * .02, .14), (x * (.36 - z * .012), 0, z), BOIS2); o.pave((.95 - z * .02, .12, .14), (0, x * (.36 - z * .012), z), BOIS2)
    for z in (1.35, 3.25, 5.15):
        for s in (-1, 1): o.pave((.09, 1.25, .1), (s * .34, 0, z), BOIS2, (s * .95, 0, 0)); o.pave((1.25, .09, .1), (0, s * .34, z), BOIS2, (0, s * .95, 0))
    for x in (-1, 1):
        for y in (-1, 1): o.pave((.5, .5, .25), (x * .42, y * .42, .12), PIERRE2, bord=.05)
    o.pave((.5, 10.0, .45), (0, -3.6, 6.85), BOIS, bord=.05); o.pave((.56, .56, .6), (0, 1.3, 6.85), PIERRE, bord=.06)
    for y in (-.6, -2.8, -5.0): o.anneau(.27, .04, (0, y, 6.85), FER, (P / 2, 0, 0), 10, 5)
    o.pave((.18, .18, 3.2), (0, 0, 8.3), BOIS2); o.pave((.1, .1, 6.6), (0, -2.9, 8.4), FER2, (math.atan2(5.6, 2.7) + .03, 0, 0)); o.pave((.1, .1, 2.3), (0, .7, 8.4), FER2, (-math.atan2(1.4, 1.8), 0, 0))
    o.tube(.35, .35, .2, (0, -8.4, 6.75), BOIS2, (0, P / 2, 0), 14); o.tube(.1, .1, .3, (0, -8.4, 6.75), FER, (0, P / 2, 0), 8)
    for x in (-.4, .4): o.pave((.1, .7, .9), (x, -8.4, 6.75), BOIS, bord=.02)
    o.tube(.02, .02, 2.55, (0, -8.73, 5.3), TOILE, n=5, bord=0); o.anneau(.11, .03, (0, -8.73, 3.98), FER, (P / 2, 0, 0), 10, 5); o.liane([(0, -8.73, 3.9), (.12, -8.73, 3.7), (0, -8.73, 3.55)], .035, .035, FER)
    for s in (-1, 1): o.liane([(0, -8.73, 3.72), (s * .55, -8.73, 3.05)], .02, .02, TOILE, 5)
    o.pave((1.25, 1.25, .95), (0, -8.73, 2.55), PIERRE, (0, 0, .3), bord=.07)
    o.tube(.42, .42, 1.1, (0, .9, 1.2), BOIS2, (0, P / 2, 0), 14); o.tube(.46, .46, .08, (.55, .9, 1.2), BOIS, (0, P / 2, 0), 14); o.tube(.46, .46, .08, (-.55, .9, 1.2), BOIS, (0, P / 2, 0), 14)
    for k in range(5): o.anneau(.43, .03, (-.4 + k * .2, .9, 1.2), TOILE, (0, P / 2, 0), 14, 4)
    for x in (-.7, .7): o.pave((.14, .9, 1.4), (x, .9, .7), BOIS); o.pave((.06, .06, .45), (x * 1.08, .9, 1.42), FER)
    o.pave((.06, .06, .5), (x * 1.08, 1.1, 1.62), FER, (.9, 0, 0)) if False else None
    o.liane([(0, .9, 1.62), (0, .3, 4.0), (0, .05, 7.3)], .025, .025, TOILE, 5); o.liane([(0, .05, 7.3), (0, -4.0, 7.15), (0, -8.4, 7.05)], .02, .02, TOILE, 5)
    for k in range(5): o.pave((A(.6, 1.0), A(.6, 1.0), A(.4, .7)), (A(-1.4, 1.6) + (2 if k % 2 else -2), A(-1, 1.5), .25), PIERRE, (0, 0, A(0, 3)), bord=.06, varie=.14)
    o.pave((.9, .3, .15), (1.4, .8, .05), BOIS2, (0, 0, .4)); o.tube(.05, .05, 1.0, (1.5, -.6, .5), BOIS, (0, 0, 0), 6); o.pave((.36, .1, .24), (1.5, -.6, 1.0), FER, (0, 0, .3))
def socle(o):
    """Socle des héros dans les menus : rayon 1,3, haut de 0,26 ; runes lumineuses tout autour."""
    SOMBRE, SOMBRE2 = (.36, .3, .33), (.25, .2, .23)
    o.tube(1.46, 1.5, .1, (0, 0, .05), SOMBRE2, n=64, bord=.03); o.tube(1.32, 1.4, .14, (0, 0, .17), SOMBRE, n=64, bord=.04); o.tube(1.24, 1.26, .06, (0, 0, .27), SOMBRE2, n=64, bord=.02)
    for k in range(24):
        a = k * math.tau / 24; o.pave((.2, .05, .06), (1.375 * math.cos(a), 1.375 * math.sin(a), .17), OR, (0, 0, a + P / 2), bord=0, feu=.45 if k % 2 else .2)
    for k in range(12): a = k * math.tau / 12 + .13; o.pave((.36, .4, .03), (1.06 * math.cos(a), 1.06 * math.sin(a), .29), SOMBRE, (0, 0, a), bord=.02, varie=.15)
    o.anneau(.9, .022, (0, 0, .3), OR, n=48, m=5, feu=.1); o.anneau(.55, .016, (0, 0, .3), OR, n=40, m=5, feu=.1)
    for k in range(8):
        a = k * math.tau / 8; o.pave((.035, .3, .02), (.72 * math.cos(a), .72 * math.sin(a), .305), OR, (0, 0, a + P / 2), bord=0, feu=.1)
        o.boule(.05, (1.42 * math.cos(a + .13), 1.42 * math.sin(a + .13), .1), FEUILLE, (1.4, .9, .4), 1, (0, 0, a))
    o.tube(.5, .5, .02, (0, 0, .3), SOMBRE2, n=40, bord=0)
def phare(o):
    """Phare : rayon 2,1 à la base, 9 m de corps, lanterne au sommet. Bandes rouges : UV.x = .5 (couleur des toits)."""
    for k in range(8):
        r0 = 2.15 - .2 * k / 2; r1 = 2.15 - .2 * (k + 1) / 2; o.tube(r0, r1, 1.12, (0, 0, .56 + k * 1.12), (.95, .92, .86) if k // 2 % 2 == 0 else (.7, .22, .18), n=28, bord=.02, varie=.04)
        for a in range(0, 28, 1):
            if k % 2 == 1: pass
    for z in (2.24, 4.48, 6.72): o.tube(2.0 - z * .09 + .04, 2.0 - z * .09 + .04, .1, (0, 0, z), PIERRE2, n=28, bord=.02)
    o.tube(2.45, 2.45, .5, (0, 0, .25), PIERRE2, n=28, bord=.05); o.pave((1.1, .2, 2.1), (0, -2.12, 1.05), BOIS2, (.1, 0, 0)); o.pave((1.25, .22, .18), (0, -2.16, 2.15), PIERRE2)
    for z in (3.5, 6.0): fenetre(o, 0, -1.92 + z * .09 - .1, z, -1, .45, .7)
    o.tube(1.95, 1.95, .25, (0, 0, 9.08), PIERRE2, n=28, bord=.04)
    for k in range(20): a = k * math.tau / 20; o.pave((.06, .06, .7), (1.85 * math.cos(a), 1.85 * math.sin(a), 9.55), FER2, bord=0)
    o.anneau(1.85, .04, (0, 0, 9.9), FER2, n=28, m=5)
    o.tube(.85, .85, 1.25, (0, 0, 9.83), (1, .9, .6), n=8, bord=0, feu=1)
    for k in range(8): a = (k + .5) * math.tau / 8; o.pave((.08, .08, 1.3), (.88 * math.cos(a), .88 * math.sin(a), 9.83), FER2, bord=0)
    o.tube(1.3, .06, 1.15, (0, 0, 11.05), (.7, .22, .18), n=8, bord=.03); o.boule(.14, (0, 0, 11.7), OR, n=1)
def clocher(o):
    """Clocher de chapelle : 2,6 x 2,6, 8 m, flèche de 3,4 m (UV.x = .5 : couleur des toits)."""
    o.pave((3.0, 3.0, .6), (0, 0, .3), PIERRE2, bord=.06)
    for r in range(13):
        z = .6 + r * .58; s = 2.62 - r * .012
        for f in range(4):
            x = -s / 2 - .05 * (r % 2)
            while x < s / 2 - .05:
                l = min(A(.55, .95), s / 2 - x); m = pos((0, 0, z + .29), (0, 0, f * P / 2)); o.pave((l - .03, .16, .55), tuple(m @ V((x + l / 2, -s / 2 + .06, 0))), PIERRE if random.random() < .6 else PIERRE2, (0, 0, f * P / 2), bord=.04, varie=.14); x += l
    for f in range(4):
        m = pos((0, 0, 0), (0, 0, f * P / 2)); o.pave((1.05, .3, 2.3), tuple(m @ V((0, -1.3, 5.9))), NOIR, (0, 0, f * P / 2), bord=0)
        for k in range(4): o.pave((1.0, .14, .08), tuple(m @ V((0, -1.38, 5.1 + k * .5))), BOIS2, (.5, 0, f * P / 2))
        o.pave((1.4, .4, .3), tuple(m @ V((0, -1.36, 7.2))), PIERRE2, (0, 0, f * P / 2)); o.pave((.9, .28, .14), tuple(m @ V((0, -1.4, 4.7))), PIERRE2, (0, 0, f * P / 2))
    o.boule(.42, (0, 0, 6.2), BRONZE, (1, 1, 1.15), 2); o.tube(.5, .36, .45, (0, 0, 5.85), BRONZE, n=16)
    o.pave((3.05, 3.05, .35), (0, 0, 8.0), PIERRE2, bord=.05)
    o.tube(2.1, .05, 3.6, (0, 0, 9.95), TOIT, (0, 0, P / 4), 4, .04, camp=.5)
    for k in range(4): a = k * P / 2; o.tube(.22, .02, .9, (1.35 * math.cos(a), 1.35 * math.sin(a), 8.6), PIERRE, n=4, bord=.02)
    o.tube(.04, .04, 1.0, (0, 0, 12.1), FER2, n=6); o.pave((.5, .05, .05), (0, 0, 12.3), FER2); o.boule(.08, (0, 0, 12.62), OR, n=1)
    fenetre(o, 0, -1.32, 2.6, -1, .5, 1.1)
def obelisque(o):
    """Socle 2,6 x 1, aiguille de 1,5 x 8, pointe d'or de 1,4."""
    o.pave((2.9, 2.9, .45), (0, 0, .22), PIERRE2, bord=.07); o.pave((2.4, 2.4, .55), (0, 0, .72), PIERRE, bord=.06)
    o.pave((1.55, 1.55, 8.0), (0, 0, 4.9), (.86, .7, .52), serre=.72, bord=.05)
    for z, w in ((2.6, 1.42), (4.4, 1.27), (6.2, 1.13)): o.pave((w + .08, w + .08, .2), (0, 0, z), (.6, .36, .22), bord=.03, camp=.5)
    for f in range(4):
        m = pos((0, 0, 0), (0, 0, f * P / 2))
        for k in range(6):
            z = 1.3 + k * 1.15; w = 1.52 - (z - .9) * .053; g = random.choice(((.18, .3, .06), (.3, .12, .06), (.12, .28, .06), (.22, .22, .06)))
            o.pave(g, tuple(m @ V((A(-.25, .25) * w, -w / 2, z))), (.6, .45, .3), (0, 0, f * P / 2), bord=.01)
    o.tube(1.05 * .7, .02, 1.4, (0, 0, 9.6), OR, (0, 0, P / 4), 4, .03, feu=.25)
def tente(o):
    """Tente rayée de bivouac : 5,2 x 3, 2,3 de murs, toit en pente. Bandes : UV.x = 1 (couleur du camp) ou .5."""
    for k in range(9):
        x = -2.6 + (k + .5) * 5.2 / 9; c = (.93, .88, .76) if k % 2 else (1, 1, 1)
        o.pave((5.2 / 9 + .01, 3.0, 2.2), (x, 0, 1.1), c, bord=.01, camp=0 if k % 2 else .5, varie=.03)
    for s in (-1, 1):
        for k in range(9):
            x = -2.6 + (k + .5) * 5.2 / 9; c = (.93, .88, .76) if k % 2 else (1, 1, 1)
            o.pave((5.2 / 9 + .01, math.hypot(1.7, 1.3) + .2, .06), (x, s * .82, 2.85), c, (s * -math.atan2(1.3, 1.7), 0, 0), bord=0, camp=0 if k % 2 else .5, varie=.03)
    for x in (-2.65, 2.65): pignon(o, x, 3.2, 2.2, 1.35)
    for x in (-2.75, 0, 2.75): o.tube(.06, .06, 3.9, (x, 0, 1.95), BOIS2, n=6)
    for x in (-2.9, 2.9):
        for s in (-1, 1): o.liane([(x * .95, s * 1.55, 2.15), (x * 1.1, s * 2.1, .02)], .015, .015, TOILE, 4); o.pave((.06, .06, .3), (x * 1.1, s * 2.1, .1), BOIS2)
    o.pave((1.2, .06, 1.8), (0, -1.53, .9), NOIR, bord=0); o.pave((.7, .08, 1.9), (-.55, -1.58, .95), (.9, .84, .7), (0, 0, .35), bord=0)
    for k in range(3): o.pave((A(.4, .6), A(.4, .6), A(.35, .5)), (2.0 + A(-.3, .3), -2.0 + k * .4, .2), BOIS, (0, 0, A(-.3, .3)), bord=.03)
def feu(o):
    """Feu de camp : un cercle de pierres et des bûches. Les flammes sont un effet du jeu."""
    for k in range(9): a = k * math.tau / 9; o.boule(A(.2, .28), (.95 * math.cos(a), .95 * math.sin(a), .1), PIERRE2, (1.2, 1, .75), 1, (0, 0, a), varie=.15)
    for k in range(5): a = k * math.tau / 5; o.tube(.09, .07, 1.3, (.25 * math.cos(a), .25 * math.sin(a), .32), BOIS2, (.85 * math.cos(a + P / 2) * 0 + .9, 0, a + P / 2), 7)
    o.boule(.5, (0, 0, .02), (.35, .12, .04), (1, 1, .2), 2, feu=.8)
    for k in range(4): a = k * P / 2 + .4; o.tube(.13, .13, .6, (1.5 * math.cos(a), 1.5 * math.sin(a), .3), BOIS, n=9)
def cristal(o):
    """Grand cristal de feu en losange (couleur : UV.x = 1, lumière propre)."""
    bm = bmesh.new(); n = 6; v = [bm.verts.new((.75 * math.cos(i * math.tau / n), .75 * math.sin(i * math.tau / n), 1.3)) for i in range(n)]; h = bm.verts.new((0, 0, 3.9)); b = bm.verts.new((0, 0, .15))
    for i in range(n): j = (i + 1) % n; bm.faces.new((v[i], v[j], h)); bm.faces.new((v[j], v[i], b))
    o.ajoute(bm, Matrix(), (1, 1, 1), .03, camp=1, feu=.75, arete=1.6)
    for k in range(5): a = k * math.tau / 5 + .3; o.cristal(A(.12, .2), A(.5, 1.0), (.95 * math.cos(a), .95 * math.sin(a), .5), (1, 1, 1), (-.55 * math.sin(a), .55 * math.cos(a), 0), camp=1, feu=.6)
    o.pave((2.1, 2.1, .9), (0, 0, .45), NOIR, (0, 0, P / 4), bord=.08); o.pave((2.4, 2.4, .2), (0, 0, .1), (.2, .17, .2), (0, 0, P / 4), bord=.05)
def colonne(o):
    """Colonne cannelée brisée de 1,3 x 4,5 (le jeu l'écrase à la bonne hauteur)."""
    o.pave((1.45, 1.45, .35), (0, 0, .17), PIERRE2, bord=.06); o.tube(.62, .66, .22, (0, 0, .45), PIERRE, n=20, bord=.04)
    for k in range(4):
        z = .56 + k * .95; o.tube(.52, .52, .93, (0, 0, z + .47), PIERRE, n=20, bord=.02, varie=.06)
        for f in range(10): a = f * math.tau / 10; o.pave((.07, .05, .8), (.52 * math.cos(a), .52 * math.sin(a), z + .47), PIERRE2, (0, 0, a + P / 2), bord=0)
    for k in range(7): a = A(0, math.tau); o.cristal(.25, A(.2, .45), (.25 * math.cos(a), .25 * math.sin(a), 4.35), PIERRE, (A(-.3, .3), A(-.3, .3), 0))
    for k in range(4): o.boule(.12, (A(-.6, .6), A(-.6, .6), 4.4), FEUILLE, (1.3, 1.3, .4), 1)
TOUS = [mortier, foreuse, meche, bourse, collet, trou, racine, glace, mur, carreau, graine, lame, ecu, etendard, fanion, lanterne, bordure, tonneaux, puits, maison, maison2, grue, socle, phare, clocher, obelisque, tente, feu, cristal, colonne]
veut = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
for f in TOUS:
    if not veut or f.__name__ in veut: o = Objet(); f(o); o.fini(f.__name__)
