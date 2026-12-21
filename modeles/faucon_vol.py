"""Le faucon d'Orsane en vol -> prototype/models/faucon_vol.glb. blender -b --factory-startup -P faucon_vol.py [-- dossier des aperçus]
Meshy l'a livré debout, ailes tombantes et sans squelette. Ici : ailes ouvertes à l'horizontale, oiseau couché (tête vers l'avant),
et deux formes, « haut » et « bas » (ailes levées, ailes baissées), que le jeu fait alterner pour le battement."""
import bpy, math, os, sys
from mathutils import Matrix, Vector as V
ICI = os.path.dirname(os.path.abspath(__file__)); S = ICI + '/sources/'; T = ICI + '/textures/'; J = ICI + '/../prototype/models/'
VUES = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else ''
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
bpy.ops.import_scene.gltf(filepath=S + 'faucon.glb')
o = max((x for x in sc.objects if x.type == 'MESH'), key=lambda x: len(x.data.vertices))
for x in list(sc.objects):
    if x != o: bpy.data.objects.remove(x)
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
d = o.modifiers.new('d', 'DECIMATE'); d.ratio = 7000 / sum(len(p.vertices) - 2 for p in o.data.polygons); bpy.ops.object.modifier_apply(modifier='d')
doux = lambda x, p, q: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - p) / (q - p))))
P = [v.co.copy() for v in o.data.vertices]
lo = V(map(min, zip(*P))); hi = V(map(max, zip(*P)))
EPAULE = .3 * hi.z                               # hauteur des épaules, debout
def aile(p):
    """Part d'aile d'un point (0 : corps, 1 : aile)."""
    return doux(abs(p.x), .12, .3) * doux(p.z, lo.z + .12, lo.z + .35)
tip = [p for p in P if abs(p.x) > .7]
pente = math.atan2(-sum(p.z for p in tip) / len(tip) + EPAULE, sum(abs(p.x) for p in tip) / len(tip) - .18)
print('ailes tombantes de', round(math.degrees(pente)), 'degrés')
def forme(battement):
    out = []
    for p in P:
        w = aile(p)
        if w <= 0:
            out.append(p.copy()); continue
        s = 1 if p.x > 0 else -1
        pivot = V((.18 * s, 0, EPAULE))
        ouvre = Matrix.Rotation(-pente * s * 1.02, 3, 'Y')                 # ailes à l'horizontale
        q = pivot + ouvre @ (p - pivot)
        q = pivot + (Matrix.Rotation(math.radians(battement) * doux(abs(p.x), .2, .9) * s, 3, 'Z') @ (q - pivot))     # battement, plus fort au bout
        out.append(p.lerp(q, w))
    couche = Matrix.Rotation(math.radians(90), 3, 'X')                   # la tête vers -Y, le ventre vers le bas
    return [couche @ (q - V((0, 0, (lo.z + hi.z) / 2))) for q in out]
base = forme(0)
for v, q in zip(o.data.vertices, base): v.co = q
o.shape_key_add(name='Base')
for nom, b in (('haut', 34), ('bas', -30)):
    k = o.shape_key_add(name=nom)
    for i, q in enumerate(forme(b)): k.data[i].co = q
m = bpy.data.materials.new('faucon'); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links; b_ = n['Principled BSDF']
def im(k, gris=False):
    t = n.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(f'{T}faucon_{k}.png')
    if gris: t.image.colorspace_settings.name = 'Non-Color'
    return t
l.new(im('couleur').outputs[0], b_.inputs['Base Color']); s_ = n.new('ShaderNodeSeparateColor'); l.new(im('orm', True).outputs[0], s_.inputs[0]); l.new(s_.outputs[1], b_.inputs['Roughness'])
r = n.new('ShaderNodeNormalMap'); l.new(im('relief', True).outputs[0], r.inputs[1]); l.new(r.outputs[0], b_.inputs['Normal'])
o.data.materials.clear(); o.data.materials.append(m); o.name = 'Faucon'
bpy.ops.export_scene.gltf(filepath=J + 'faucon_vol.glb', export_morph=True, export_tangents=True)
print('faucon_vol', os.path.getsize(J + 'faucon_vol.glb') // 1024, 'Ko')
if VUES:
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = 2.8
    u = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); u.data.energy = 4; sc.collection.objects.link(u); u.rotation_euler = (.6, 0, .4)
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.6, .65, .75, 1)
    sc.view_settings.view_transform = 'Standard'; sc.render.engine = 'BLENDER_EEVEE_NEXT'; sc.render.resolution_x = sc.render.resolution_y = 340
    ks = o.data.shape_keys.key_blocks
    for j, (h, b, d) in enumerate(((0, 0, V((-.6, -1, .7))), (1, 0, V((-.6, -1, .7))), (0, 1, V((-.6, -1, .7))), (0, 0, V((0, 0, 1))), (1, 0, V((0, -1, 0.05))), (0, 1, V((0, -1, 0.05))))):
        ks['haut'].value = h; ks['bas'].value = b; d = d.normalized(); cam.location = d * 6; cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = f'{VUES}/vol_{j}.png'; bpy.ops.render.render(write_still=True)
