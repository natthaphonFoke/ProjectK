"""ลองโมเดลอาคารใหม่ทีละหลัง ไม่แตะ houses.glb
รันจากโฟลเดอร์หลักของโปรเจค: python tools/blender/try_model.py h_woodcutter
อ่าน tools/blender/trial/<ชื่อ>.py แล้วเขียน assets/models/trial/<ชื่อ>.glb เกมใช้ไฟล์นี้แทนหลังเดิมทันที ลบไฟล์แล้วหลังเดิมกลับมา
ในไฟล์โมเดลใช้ทุกอย่างของ house_kit ได้เลย กำหนดสีหลังคากับบานหน้าต่างด้วย ROOF='6f4a6e' และ SHUTTER='c9a24a'
ต้องมี Python 3.13 และ pip install bpy==5.3.1"""
import os, sys
import bpy
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', '..', 'assets', 'models', 'trial')
sys.path.insert(0, HERE)
import dabs, house_kit

if len(sys.argv) != 2 or not os.path.exists(os.path.join(HERE, 'trial', sys.argv[1] + '.py')):
    sys.exit('ใส่ชื่อโมเดลหนึ่งชื่อที่มีไฟล์ใน tools/blender/trial เช่น h_woodcutter')
name = sys.argv[1]
source = os.path.join(HERE, 'trial', name + '.py')
house_kit.R = dabs.start(9)
space = {k: v for k, v in vars(house_kit).items() if not k.startswith('__')}
for path in (os.path.join(HERE, 'trial', 'shared.py'), source):
    exec(compile(open(path, encoding='utf8').read(), path, 'exec'), space)

made = [o.name for o in bpy.data.objects]
if made != [name]:
    sys.exit(f'ต้องได้ชิ้นเดียวชื่อ {name} แต่ได้ {made} (ลืม h.done() หรือตั้งชื่อผิด)')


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
if not os.path.exists(target + '.import'):
    text = open(os.path.join(OUT, '..', 'houses.glb.import'), encoding='utf8').read()
    open(target + '.import', 'w', encoding='utf8', newline='\n').write('[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n' + text[text.index('[params]'):])
points = [v.co for v in bpy.data.objects[name].data.vertices]
print('กว้าง %.2f ถึง %.2f  หน้าไปหลัง %.2f ถึง %.2f  สูง %.2f ถึง %.2f' % tuple(f(p[k] for p in points) for k in (0, 1, 2) for f in (min, max)))
