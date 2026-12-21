"""Pièces de décor Meshy -> prototype/models/decor_*.glb, allégées. blender -b --factory-startup -P decor.py
Pieds à z = 0, centrées. Couleur et relief sont lus par le shader « modele », qui les teinte selon la carte : le fichier n'a pas de texture."""
import bpy, os, sys
from mathutils import Vector as V
ICI = os.path.dirname(os.path.abspath(__file__)); S = ICI + '/sources/'; J = ICI + '/../prototype/models/'
PIECES = [('creneau', 1500), ('tourelle', 3200), ('tour_ronde', 3600), ('porte', 2000), ('fenetre', 900), ('cheminee', 1500), ('pilier', 700), ('moulin', 3500), ('ailes', 2500), ('tente', 2500),
    ('chariot', 3500), ('statue', 3500), ('tombeau', 2500), ('mine', 3000), ('rocher', 1000), ('aiguille', 900),
    ('sapin', 1400), ('arbre_mort', 2200), ('trone', 3000), ('forge', 3000), ('table', 2400), ('borne', 2600), ('etal', 4000)]
SEUL = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
for nom, tri in PIECES:
    if SEUL and nom not in SEUL: continue
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=S + (nom if os.path.exists(S + nom + '.glb') else 'd_' + nom) + '.glb'); o = max((x for x in bpy.context.scene.objects if x.type == 'MESH'), key=lambda x: len(x.data.vertices))
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for x in list(bpy.context.scene.objects):
        if x != o: bpy.data.objects.remove(x)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.0002); bpy.ops.object.mode_set(mode='OBJECT')
    n = sum(len(p.vertices) - 2 for p in o.data.polygons); d = o.modifiers.new('d', 'DECIMATE'); d.ratio = tri / n; bpy.ops.object.modifier_apply(modifier='d')
    bpy.ops.object.shade_smooth_by_angle(angle=.7)
    P = [v.co for v in o.data.vertices]; lo = V(map(min, zip(*P))); hi = V(map(max, zip(*P)))
    for v in o.data.vertices: v.co -= V(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
    o.data.materials.clear(); o.name = nom; print(nom, n, '->', len(o.data.polygons), 'taille', [round(x, 2) for x in hi - lo])
    if nom == 'tourelle': print('largeur du corps', [round(max(abs(p.x) for p in (v.co for v in o.data.vertices) if a < p.z < a + .1), 2) for a in (0, .2, .4, .6, .8, 1, 1.2)])
    if nom == 'tour_ronde': print('rayons', [round(max(p.xy.length for p in (v.co for v in o.data.vertices) if a < p.z < a + .15), 2) for a in (0, .4, .8, 1.1, 1.4, 1.7)])
    if nom == 'creneau': print('épaisseurs', [(round(a, 1), round(min(p.y for p in (v.co for v in o.data.vertices) if a < p.z < a + .12), 2), round(max(p.y for p in (v.co for v in o.data.vertices) if a < p.z < a + .12), 2)) for a in (0, .2, .4, .6, .8, 1, 1.2)])
    bpy.ops.export_scene.gltf(filepath=J + 'decor_' + nom + '.glb', export_tangents=True)
