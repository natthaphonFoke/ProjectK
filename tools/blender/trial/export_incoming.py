"""Export new concept building models from tools/blender/trial/<name>.py
into assets/incoming/fantasy_buildings/<name>.glb (+ .glb.import) so Claude
can review and integrate them into sim/building_types.gd and houses.py without
triggering trial-override warnings on unregistered building types.

Usage: model-python tools/blender/trial/export_incoming.py h_church [h_hospital ...]
"""
import os, sys
import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER_DIR = os.path.dirname(HERE)
OUT = os.path.join(BLENDER_DIR, '..', '..', 'assets', 'incoming', 'fantasy_buildings')
os.makedirs(OUT, exist_ok=True)
sys.path.insert(0, BLENDER_DIR)
import dabs, house_kit

names = sys.argv[1:]
if not names:
    sys.exit('Usage: export_incoming.py <name> [<name> ...]')

import_tpl = open(os.path.join(BLENDER_DIR, '..', '..', 'assets', 'models', 'houses.glb.import'), encoding='utf8').read()
import_body = '[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n' + import_tpl[import_tpl.index('[params]'):]

for name in names:
    source = os.path.join(HERE, name + '.py')
    if not os.path.exists(source):
        sys.exit(f'Missing script: {source}')
    house_kit.R = dabs.start(9)
    house_kit.TOPS.clear()
    space = {k: v for k, v in vars(house_kit).items() if not k.startswith('__')}
    for path in (os.path.join(HERE, 'shared.py'), source):
        exec(compile(open(path, encoding='utf8').read(), path, 'exec'), space)

    made = [o.name for o in bpy.data.objects]
    if made != [name]:
        sys.exit(f'Expected single object {name}, got {made}')

    def mark(title, at=(0, 0, 0)):
        node = bpy.data.objects.new(title, None)
        node.location = at
        bpy.context.scene.collection.objects.link(node)

    for i, (x, up, z) in enumerate(house_kit.TOPS.get(name, [])):
        mark(f'smoke_{i}', (x, -z, up))
    if 'ROOF' in space and 'SHUTTER' in space:
        mark('roof_' + space['ROOF'])
        mark('shutter_' + space['SHUTTER'])

    target = os.path.join(OUT, name + '.glb')
    bpy.ops.export_scene.gltf(filepath=target, export_materials='NONE')

    points = [v.co for v in bpy.data.objects[name].data.vertices]
    print(f'[{name}] bounds X: {min(p[0] for p in points):.2f}..{max(p[0] for p in points):.2f} '
          f'Y: {min(p[1] for p in points):.2f}..{max(p[1] for p in points):.2f} '
          f'Z: {min(p[2] for p in points):.2f}..{max(p[2] for p in points):.2f}')
