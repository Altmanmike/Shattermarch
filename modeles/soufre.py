"""Les trois monstres de soufre : behemoth, rodeur, eclaireur -> prototype/models/*.glb
blender -b --factory-startup -P soufre.py [-- dossier des aperçus]      (après : python textures.py behemoth rodeur eclaireur)
Meshy a fourni marche et course du Béhémoth et du Rôdeur. Créés ici : les attentes, le coup du Béhémoth (celui de Meshy retombe sur le dos)
et toutes les animations de l'Éclaireur, livré sans aucune."""
import bpy, math, os, sys
from mathutils import Matrix, Vector as V
ICI = os.path.dirname(os.path.abspath(__file__)); S = ICI + '/sources/'; T = ICI + '/textures/'; J = ICI + '/../prototype/models/'
VUES = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else ''
TAU = math.tau

def mat(nom):
    m = bpy.data.materials.new(nom); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links; b = n['Principled BSDF']
    def im(k, gris=False):
        t = n.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{T}{nom}_{k}.png')
        if gris: t.image.colorspace_settings.name = 'Non-Color'
        return t
    l.new(im('couleur').outputs[0], b.inputs['Base Color']); s = n.new('ShaderNodeSeparateColor'); l.new(im('orm', True).outputs[0], s.inputs[0])
    l.new(s.outputs[1], b.inputs['Roughness']); l.new(s.outputs[2], b.inputs['Metallic'])
    r = n.new('ShaderNodeNormalMap'); l.new(im('relief', True).outputs[0], r.inputs[1]); l.new(r.outputs[0], b.inputs['Normal']); return m

class Bete:
    def __init__(s, nom, noms):
        bpy.ops.wm.read_factory_settings(use_empty=True); s.nom = nom; s.sc = bpy.context.scene; s.sc.render.fps = 24
        bpy.ops.import_scene.gltf(filepath=S + nom + '.glb')
        s.a = next(o for o in s.sc.objects if o.type == 'ARMATURE'); s.P = s.a.pose.bones
        corps = max((o for o in s.sc.objects if o.type == 'MESH'), key=lambda o: len(o.data.vertices)); corps.data.materials.clear(); corps.data.materials.append(mat(nom)); corps.name = 'Corps'
        for o in list(s.sc.objects):
            if o.type == 'MESH' and o != corps: bpy.data.objects.remove(o)
        s.corps = corps
        for x in list(bpy.data.actions):
            n = next((v for k, v in noms.items() if x.name.startswith(k)), None)
            if n: x.name = n
            else: bpy.data.actions.remove(x)
        if s.a.animation_data is None: s.a.animation_data_create()
        s.a.animation_data.action = None
        for t in list(s.a.animation_data.nla_tracks): s.a.animation_data.nla_tracks.remove(t)
        for b in s.P: b.rotation_mode = 'QUATERNION'
    def repos(s):
        for b in s.P: b.matrix_basis = Matrix()
        bpy.context.view_layer.update()
    def base(s, action, image):
        """Pose de départ prise dans une animation."""
        s.a.animation_data.action = bpy.data.actions[action]; s.sc.frame_set(image); d = {b.name: b.matrix_basis.copy() for b in s.P}; s.a.animation_data.action = None; return d
    def pose(s, f, gestes, depart=None, bouge=(0, 0, 0), racine=None):
        """Chaque geste : (os, axe du monde, degrés), appliqué autour de la tête de l'os, des parents vers les enfants."""
        s.repos()
        if depart:
            for b in s.P: b.matrix_basis = depart[b.name]
            bpy.context.view_layer.update()
        W = s.a.matrix_world; I = W.inverted()
        if racine: s.P[racine].matrix = I @ Matrix.Translation(bouge) @ W @ s.P[racine].matrix; bpy.context.view_layer.update()
        for n, axe, deg in gestes:
            w = W @ s.P[n].matrix; c = w.translation.copy()
            s.P[n].matrix = I @ Matrix.Translation(c) @ Matrix.Rotation(math.radians(deg), 4, axe) @ Matrix.Translation(-c) @ w; bpy.context.view_layer.update()
        for b in s.P: b.keyframe_insert('rotation_quaternion', frame=f); b.keyframe_insert('location', frame=f); b.keyframe_insert('scale', frame=f)
    def action(s, n, images):
        x = bpy.data.actions.new(n); s.a.animation_data.action = x
        for i in images: s.pose(**i)
        s.a.animation_data.action = None
    def au_sol(s, n, f):
        """Pose les pattes à z = 0, d'après la pose d'une image."""
        s.a.animation_data.action = bpy.data.actions[n]; s.sc.frame_set(f); dg = bpy.context.evaluated_depsgraph_get(); e = s.corps.evaluated_get(dg); m = e.to_mesh()
        z = sorted((e.matrix_world @ v.co).z for v in m.vertices); s.a.animation_data.action = None; s.a.location.z -= z[len(z) // 200]; bpy.context.view_layer.update(); print(s.nom, 'haut', round(z[-1] - z[0], 2))
    def ecrire(s):
        s.repos()
        for x in bpy.data.actions: t = s.a.animation_data.nla_tracks.new(); t.name = x.name; t.strips.new(x.name, int(x.frame_range[0]), x)
        bpy.ops.export_scene.gltf(filepath=J + s.nom + '.glb', export_animation_mode='NLA_TRACKS', export_tangents=True, export_optimize_animation_size=True)
        print(s.nom, os.path.getsize(J + s.nom + '.glb') // 1024, 'Ko', [(x.name, tuple(round(v) for v in x.frame_range)) for x in bpy.data.actions])
    def vues(s, l, loin):
        if not VUES: return
        sc = s.sc; cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = loin
        u = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); u.data.energy = 4; sc.collection.objects.link(u); u.rotation_euler = (.8, 0, -.5)
        w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.6, .6, .65, 1)
        bpy.ops.mesh.primitive_plane_add(size=30); sc.view_settings.view_transform = 'Standard'; sc.render.engine = 'BLENDER_EEVEE_NEXT'; sc.render.resolution_x = sc.render.resolution_y = 360
        for t in s.a.animation_data.nla_tracks: t.mute = True
        for j, (n, f) in enumerate(l):
            s.a.animation_data.action = bpy.data.actions[n]; sc.frame_set(f); d = V((-.9, -.75, .25)).normalized(); cam.location = V((0, 0, loin * .33)) + d * 9; cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
            sc.render.filepath = f'{VUES}/{s.nom}_{j}.png'; bpy.ops.render.render(write_still=True)

# ---- Béhémoth : voûté, poings presque au sol ; il lève les deux bras et les abat
b = Bete('behemoth', {'Walking': 'Marche', 'Running': 'Course'})
def souffle(k): return [('Spine02', 'X', 10 + 2 * k), ('Spine01', 'X', 6 + 2 * k), ('Head', 'X', -10 - 3 * k), ('LeftArm', 'X', -14 - k), ('RightArm', 'X', -14 - k), ('LeftArm', 'Y', -4 - k), ('RightArm', 'Y', 4 + k)]
b.action('Attente', [dict(f=f, gestes=souffle(math.sin(f / 72 * TAU))) for f in range(0, 73, 12)])
def coup(dos, bras, coude, ecart): return [('Spine02', 'X', dos * .5), ('Spine01', 'X', dos * .5), ('Head', 'X', -dos * .5)] + [(c + o, x, v * (1 if o != 'Arm' or x != 'Y' else (-1 if c == 'Left' else 1))) for c in ('Left', 'Right') for o, x, v in (('Arm', 'X', bras), ('Arm', 'Y', ecart), ('ForeArm', 'X', coude))]
b.action('Attaque', [dict(f=0, gestes=souffle(0)), dict(f=9, gestes=coup(-16, -105, -40, 10)), dict(f=13, gestes=coup(-20, -118, -44, 10)), dict(f=17, gestes=coup(48, -62, -8, -4)), dict(f=22, gestes=coup(50, -58, -8, -4)), dict(f=34, gestes=souffle(0))])
b.au_sol('Attente', 0); b.ecrire(); b.vues([('Attente', 0), ('Marche', 8), ('Course', 6), ('Attaque', 13), ('Attaque', 17), ('Attaque', 28)], 4.4)

# ---- Rôdeur : marche, course et morsure de Meshy ; attente ramassée, gueule basse
b = Bete('rodeur', {'Walking': 'Marche', 'Running': 'Course', 'wolf': 'Attaque'}); d = b.base('Marche', 0)
b.action('Attente', [dict(f=f, depart=d, gestes=[('chest', 'X', 3 + 1.5 * math.sin(f / 60 * TAU)), ('neck_01', 'X', 4 * math.sin(f / 60 * TAU)), ('neck_01', 'Z', 9 * math.sin(f / 60 * TAU)), ('tail1', 'Z', 14 * math.sin(f / 30 * TAU))]) for f in range(0, 61, 6)])
b.au_sol('Attente', 0); b.ecrire(); b.vues([('Attente', 0), ('Marche', 6), ('Course', 3), ('Course', 6), ('Attaque', 4), ('Attaque', 8)], 2.6)

# ---- Éclaireur : lézard à queue de cristal. Pattes en diagonale, corps qui ondule, queue qui fouette par-dessus le dos
b = Bete('eclaireur', {}); j = lambda n: 'joint_%02d' % n
PATTES = {'avg': (29, 28, 27, 0), 'ard': (14, 13, 12, 0), 'avd': (34, 33, 32, .5), 'arg': (9, 8, 7, .5)}
def lezard(p, ampli, leve, onde, queue=0.0, tete=0.0):
    g = [(j(3), 'Z', onde * math.sin(p)), (j(5), 'Z', -onde * math.sin(p)), (j(25), 'Z', onde * .6 * math.sin(p + .6)), (j(25), 'X', tete)]
    for k, n in enumerate((21, 20, 19, 18)): g += [(j(n), 'Z', onde * 1.1 * math.sin(p - 1 - .7 * k)), (j(n), 'X', queue)]
    for n, (h, m, c, ph) in PATTES.items():
        q = p + ph * TAU; haut = max(0, math.cos(q)); g += [(j(h), 'X', -ampli * math.sin(q) - leve * .4 * haut), (j(m), 'X', (-leve if n[1] == 'v' else leve) * haut), (j(c), 'X', ampli * .5 * math.sin(q))]
    return g
def allure(n, duree, ampli, leve, onde, saut, queue):
    b.action(n, [dict(f=round(i * duree / 8), gestes=lezard(i / 8 * TAU, ampli, leve, onde, queue), racine=j(1), bouge=(0, 0, saut * abs(math.sin(i / 8 * TAU)))) for i in range(9)])
b.action('Attente', [dict(f=f, gestes=lezard(f / 60 * TAU, 0, 0, 5, 1.5 * math.sin(f / 30 * TAU), 4 * math.sin(f / 60 * TAU)), racine=j(1), bouge=(0, 0, 0)) for f in range(0, 61, 6)])
allure('Marche', 20, 20, 24, 8, .01, 0); allure('Course', 12, 36, 36, 12, .05, 8)
b.action('Attaque', [dict(f=f, gestes=lezard(0, 0, 0, 0, q, t), racine=j(1), bouge=(0, y, 0)) for f, q, t, y in ((0, 0, 0, 0), (5, -9, -6, .06), (9, 24, 10, -.1), (12, 21, 8, -.08), (20, 0, 0, 0))])
b.au_sol('Attente', 0); b.ecrire(); b.vues([('Attente', 0), ('Marche', 2), ('Marche', 12), ('Course', 3), ('Attaque', 5), ('Attaque', 9)], 2.8)
