"""ไอคอนของหน้าจอเกม (T082): ฉากเล็กบนแผ่นพื้นสามมิติ ปั้นและถ่ายใน Blender ทั้งหมด แล้วลงเส้นขอบเข้ม
รัน: python tools/ui/icons.py [ชื่อ,ชื่อ]        ต้องมี bpy numpy pillow (ดู tools/blender/README.md) แล้ว godot --headless --path . --import
ผล: assets/ui/pictures ภาพกว้าง 256 สูง 320 ส่วนล่าง 256x256 คือที่ของวงกลมขาวบนปุ่ม ของที่สูงโผล่พ้นขอบบนได้
แกนของ Blender: z ขึ้น หน้าอาคารหันไป -y กล้องมองจากขวาหน้า แผ่นพื้นกว้าง 2 หน่วย"""
import math, os, random, re, sys, tempfile
import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
OUT, MODELS = os.path.join(ROOT, 'assets/ui/pictures'), os.path.join(ROOT, 'assets/models')
WIDE, HIGH, ZOOM = 256, 320, 2
SETTINGS = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=true\nprocess/fix_alpha_border=true\ndetect_3d/compress_to=0\n'
LINE = np.array([0.155, 0.115, 0.125], np.float32)
ROUND = 40
R = random.Random(1)

GRASS, GRASS_DARK, SOIL = (122, 176, 74), (78, 134, 56), (80, 60, 50)
DIRT, SAND, ROCK, ROCK_DARK = (190, 138, 104), (226, 196, 142), (142, 146, 154), (96, 100, 112)
WATER, WATER_LIGHT, WATER_DARK = (22, 124, 168), (76, 186, 214), (12, 74, 112)
STRAW, STRAW_LIGHT, STRAW_DARK = (246, 194, 70), (255, 224, 122), (214, 150, 46)
WOOD, WOOD_DARK, WOOD_LIGHT = (164, 108, 66), (110, 68, 42), (206, 154, 100)
PINE, PINE_DARK, PINE_LIGHT = (30, 112, 92), (16, 76, 70), (58, 146, 110)
LEAF, LEAF_LIGHT, LEAF_DARK = (92, 164, 54), (148, 204, 72), (50, 116, 48)
PINK, PINK_LIGHT, PINK_DARK = (240, 122, 148), (255, 168, 184), (196, 82, 116)
RED, GOLD, STEEL, WHITE, CREAM = (214, 66, 56), (248, 190, 56), (176, 186, 200), (250, 250, 248), (250, 236, 206)


def linear(color):
    c = np.array(color, np.float64) / 255
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def mixed(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


class Clay:
    """เนื้อปั้นก้อนเดียว สีอยู่ที่หน้า hard ลบเหลี่ยมให้เอง soft ผิวเนียน"""

    def __init__(self):
        self.points, self.faces, self.colors, self.smooth = [], [], [], []
        self.moves = [Matrix()]

    def add(self, points, faces, color, smooth=False, jitter=0.0):
        base = len(self.points)
        self.points += [self.moves[-1] @ Vector(p) for p in points]
        self.faces += [[base + i for i in f] for f in faces]
        for _ in faces:
            k = 1 + R.uniform(-jitter, jitter)
            self.colors.append(tuple(c * k for c in color))
            self.smooth.append(smooth)

    def box(self, at, size, color, turn=0.0, tilt=(0.0, 0.0), top=None, jitter=0.0):
        """at คือกลางฐาน"""
        w, d, h = (s / 2 for s in size)
        m = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Rotation(tilt[0], 4, 'X') @ Matrix.Rotation(tilt[1], 4, 'Y')
        p = [m @ Vector((x * w, y * d, z * 2 * h)) for z in (0, 1) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        self.add(p, [(3, 2, 1, 0), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], color, jitter=jitter)
        self.add(p[4:], [(0, 1, 2, 3)], top or color, jitter=jitter)

    def cone(self, at, r0, r1, high, color, sides=16, smooth=True, tilt=(0.0, 0.0), turn=0.0, top=None):
        m = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Rotation(tilt[0], 4, 'X') @ Matrix.Rotation(tilt[1], 4, 'Y')
        # ของกลมต้องกลมจริง เส้นขอบเข้มจะฟ้องทุกเหลี่ยม
        sides = max(sides, ROUND) if smooth and sides >= 8 else sides
        ring = lambda r, z: [m @ Vector((r * math.cos(math.tau * i / sides), r * math.sin(math.tau * i / sides), z)) for i in range(sides)]
        a, b = ring(r0, 0), ring(max(r1, 0.0005), high)
        self.add(a + b, [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)], color, smooth)
        self.add(b, [tuple(range(sides))], top or color)
        self.add(a, [tuple(reversed(range(sides)))], color)

    def rod(self, a, b, r, color, r1=None, sides=10):
        a, b = Vector(a), Vector(b)
        way = b - a
        self.moves.append(self.moves[-1] @ Matrix.Translation(a) @ way.to_track_quat('Z', 'Y').to_matrix().to_4x4())
        self.cone((0, 0, 0), r, r if r1 is None else r1, way.length, color, sides)
        self.moves.pop()

    def ball(self, at, size, color, rough=0.0, detail=2, jitter=0.0, smooth=True, turn=0.0):
        """ก้อนกลมหรือรี rough คือผิวตะปุ่มตะป่ำ"""
        points, faces = sphere(min(detail + 1, 4) if smooth else detail)
        size = (size,) * 3 if isinstance(size, (int, float)) else size
        off = (R.uniform(0, 9), R.uniform(0, 9), R.uniform(0, 9))
        made = []
        spin = Matrix.Rotation(turn, 3, 'Z')
        for p in points:
            k = 1 + rough * lump(p, off)
            made.append(Vector(at) + spin @ Vector((p[0] * size[0] * k, p[1] * size[1] * k, p[2] * size[2] * k)))
        self.add(made, faces, color, smooth, jitter)

    def stroke(self, points, r, color):
        """เส้นหนาเรียบต่อกันตลอด ปลายมน"""
        for i, at in enumerate(points):
            self.ball(at, r, color, detail=2)
            if i:
                self.rod(points[i - 1], at, r, color)

    def lathe(self, profile, color, m=Matrix(), sides=48):
        """กลึงเส้น (รัศมี, สูง) รอบแกนตั้ง ไล่จากล่างขึ้นบนด้านนอก"""
        base = [m @ Vector((r * math.cos(math.tau * i / sides), r * math.sin(math.tau * i / sides), z)) for r, z in profile for i in range(sides)]
        faces = [(k * sides + i, k * sides + (i + 1) % sides, (k + 1) * sides + (i + 1) % sides, (k + 1) * sides + i) for k in range(len(profile) - 1) for i in range(sides)]
        self.add(base, faces, color, True)

    def blade(self, at, high, wide, color, lean=0.25):
        t, k = R.uniform(0, math.tau), R.uniform(-lean, lean)
        side = Vector((math.cos(t), math.sin(t), 0)) * wide / 2
        a = Vector(at)
        tip = a + Vector((k * high, R.uniform(-lean, lean) * high, high))
        self.add([a - side, a + side, tip], [(0, 1, 2)], color)

    def wall(self, outline, thick, color, m=Matrix(), side=None):
        """แผ่นหนาจากเส้นรอบรูป (x z) หันหน้าไป -y"""
        n = len(outline)
        f = [m @ Vector((x, -thick / 2, z)) for x, z in outline]
        b = [m @ Vector((x, thick / 2, z)) for x, z in outline]
        self.add(f, [tuple(range(n))], color)
        self.add(b, [tuple(reversed(range(n)))], color)
        self.add(f + b, [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)], side or color)

    def make(self, bevel=0.018):
        mesh = bpy.data.meshes.new('clay')
        mesh.from_pydata([tuple(p) for p in self.points], [], self.faces)
        paint = mesh.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
        flat = np.concatenate([np.tile([*linear(c), 1.0], (len(f), 1)) for c, f in zip(self.colors, self.faces)]).astype(np.float32)
        paint.data.foreach_set('color', flat.ravel())
        mesh.polygons.foreach_set('use_smooth', self.smooth)
        mesh.materials.append(clay_paint())
        thing = bpy.data.objects.new('clay', mesh)
        bpy.context.scene.collection.objects.link(thing)
        if bevel:
            edge = thing.modifiers.new('bevel', 'BEVEL')
            edge.width, edge.segments, edge.limit_method, edge.angle_limit = bevel, 2, 'ANGLE', math.radians(50)
        return thing


_spheres = {}


def sphere(detail):
    if detail not in _spheres:
        import bmesh
        b = bmesh.new()
        bmesh.ops.create_icosphere(b, subdivisions=detail, radius=1.0)
        b.verts.ensure_lookup_table()
        _spheres[detail] = ([tuple(p.co) for p in b.verts], [tuple(p.index for p in f.verts) for f in b.faces])
        b.free()
    return _spheres[detail]


def lump(p, off):
    x, y, z = (c + o for c, o in zip(p, off))
    return (math.sin(x * 3.1 + y * 1.7) * math.sin(y * 2.9 - z * 2.1) + 0.5 * math.sin(z * 5.3 + x * 4.1) * math.sin(y * 6.1)) * 0.8


# ---------- สี ----------
def clay_paint():
    paint = bpy.data.materials.get('clay')
    if paint is None:
        paint = bpy.data.materials.new('clay')
        paint.use_nodes = True
        nodes, links = paint.node_tree.nodes, paint.node_tree.links
        color = nodes.new('ShaderNodeVertexColor')
        color.layer_name = 'Col'
        base = nodes['Principled BSDF']
        base.inputs['Roughness'].default_value = 0.62
        base.inputs['Specular IOR Level'].default_value = 0.25
        links.new(color.outputs['Color'], base.inputs['Base Color'])
    return paint


# ลำดับเดียวกับ PALETTE ใน view3d/painted/house.gdshader แต่สดกว่า เพราะไอคอนเล็กต้องอ่านออก
PALETTE = [(170, 90, 74), (252, 248, 240), (166, 112, 76), (178, 172, 164), (120, 130, 152), (48, 58, 78), (60, 142, 122), (112, 74, 50), (192, 146, 98), (102, 164, 64), (244, 130, 154),
           (246, 188, 70), (232, 208, 160), (74, 76, 88), (216, 70, 60), (240, 188, 84), (120, 204, 252), (178, 142, 128), (134, 114, 106)]


def house_paint(roof, shutter):
    name = f'house {roof} {shutter}'
    paint = bpy.data.materials.get(name)
    if paint is None:
        colors = list(PALETTE)
        colors[0], colors[6] = roof, shutter
        strip = bpy.data.images.new(name, 32, 1, float_buffer=True, is_data=True)
        texels = np.ones((32, 4), np.float32)
        for i, c in enumerate(colors):
            texels[i, :3] = linear(c)
        strip.pixels.foreach_set(texels.ravel())
        paint = bpy.data.materials.new(name)
        paint.use_nodes = True
        nodes, links = paint.node_tree.nodes, paint.node_tree.links
        where, split, slot, join, picture = (nodes.new('ShaderNode' + n) for n in ('UVMap', 'SeparateXYZ', 'Math', 'CombineXYZ', 'TexImage'))
        where.uv_map = 'UVMap'
        slot.operation, slot.inputs[1].default_value = 'MULTIPLY', 0.5
        picture.image, picture.interpolation, picture.extension = strip, 'Closest', 'EXTEND'
        links.new(where.outputs[0], split.inputs[0])
        links.new(split.outputs[0], slot.inputs[0])
        links.new(slot.outputs[0], join.inputs[0])
        links.new(join.outputs[0], picture.inputs[0])
        base = nodes['Principled BSDF']
        base.inputs['Roughness'].default_value = 0.7
        base.inputs['Specular IOR Level'].default_value = 0.2
        links.new(picture.outputs['Color'], base.inputs['Base Color'])
    return paint


_files = {}


def model(name, at=(0, 0, 0), size=None, high=None, turn=0.0, roof=(170, 90, 74), shutter=(60, 142, 122), file='houses', scale=None):
    """โมเดลจริงของเกม ย่อให้ฐานกว้างไม่เกิน size และสูงไม่เกิน high ตั้งที่ at"""
    if file not in _files:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=f'{MODELS}/{file}.glb')
        _files[file] = {o.name.split('.')[0]: o for o in set(bpy.data.objects) - before if o.type == 'MESH'}
        for o in set(bpy.data.objects) - before:
            for c in list(o.users_collection):
                c.objects.unlink(o)
    source = _files[file][name]
    mesh = source.data.copy()
    thing = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(thing)
    mesh.transform(source.matrix_world)
    a = np.empty(len(mesh.vertices) * 3, np.float32)
    mesh.vertices.foreach_get('co', a)
    a = a.reshape(-1, 3)
    low, top = a.min(0), a.max(0)
    k = scale or min((size or 9e9) / max(top[0] - low[0], top[1] - low[1]), (high or 9e9) / top[2])
    thing.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Scale(k, 4)
    mesh.materials.clear()
    mesh.materials.append(house_paint(roof, shutter))
    return thing


# ---------- ชิ้นส่วนที่ใช้ซ้ำ ----------
def slab(c, top=GRASS, side=SOIL, size=2.0, thick=0.16):
    h = size / 2
    c.box((0, 0, -thick), (size, size, thick), side, top=top)


def tufts(c, count, colors, high=0.10, wide=0.05, keep=None, size=0.96, lean=0.35):
    for _ in range(count):
        x, y = R.uniform(-size, size), R.uniform(-size, size)
        if keep and not keep(x, y):
            continue
        c.blade((x, y, 0), high * R.uniform(0.6, 1.25), wide, R.choice(colors), lean)


def lawn(c, keep=None, count=420):
    slab(c)
    tufts(c, count, [GRASS, GRASS_DARK, (154, 204, 92), (98, 158, 64)], 0.11, 0.06, keep)


def pine(c, x, y, high, wide):
    c.cone((x, y, 0), 0.05, 0.04, high * 0.2, WOOD_DARK)
    layers = 5
    for i in range(layers):
        t = i / layers
        z, r = high * (0.13 + 0.80 * t), wide * (1 - t) ** 0.85 + 0.035
        sides = 11
        points, h = [], high * 0.36 * (1 - t * 0.35)
        for k in range(sides * 2):
            a = math.tau * k / (sides * 2) + i
            q = r * (1.0 if k % 2 == 0 else 0.74)
            points.append((x + q * math.cos(a), y + q * math.sin(a), z - (0.05 if k % 2 == 0 else 0.0)))
        tip = len(points)
        points.append((x, y, z + h))
        color = mixed(PINE_DARK, PINE_LIGHT, t * 0.9 + 0.05)
        c.add(points, [(k, (k + 1) % tip, tip) for k in range(tip)], color, jitter=0.12)
        c.add(points[:tip], [tuple(reversed(range(tip)))], PINE_DARK)


def tree(c, x, y, high, wide, colors, trunk=WOOD_DARK, count=90, flat=0.92):
    """พุ่มกลมจากกระจุกใบ colors คือ เข้ม กลาง สว่าง"""
    c.cone((x, y, 0), 0.06, 0.045, high - wide * 0.6, trunk)
    middle = Vector((x, y, high - wide * 0.55))
    c.ball(middle, (wide * 0.86, wide * 0.86, wide * 0.8 * flat), colors[0], 0.06)
    for i in range(count):
        z = 1 - 2 * (i + 0.5) / count
        if z < -0.75:
            continue
        a, r = i * 2.39996, math.sqrt(1 - z * z)
        p = middle + Vector((r * math.cos(a) * wide, r * math.sin(a) * wide, z * wide * flat)) * 0.80
        light = 0.5 + z * 0.55 + R.uniform(-0.18, 0.18)
        color = mixed(colors[0], colors[1], min(light * 2, 1)) if light < 0.5 else mixed(colors[1], colors[2], min(light * 2 - 1, 1))
        c.ball(p, wide * R.uniform(0.16, 0.25), color, 0.22, 1, 0.05, False, R.uniform(0, 3))


def crag(c, x, y, high, wide, seed=0.0, colors=(ROCK_DARK, ROCK, (196, 200, 206))):
    """ผาหินยอดแหลม"""
    rings, sides, points = 10, 19, []
    for i in range(rings):
        t = i / (rings - 1)
        for k in range(sides):
            a = math.tau * k / sides + seed
            q = wide * (1 - t) ** 1.25 * (1 + 0.20 * math.sin(k * 1.6 + seed * 5) + 0.12 * math.sin(k * 2.9 + i * 0.7 + seed) + R.uniform(-0.09, 0.09)) + 0.012
            points.append((x + q * math.cos(a), y + q * math.sin(a), high * t * (1 + 0.07 * math.sin(k * 1.9 + seed))))
    for i in range(rings - 1):
        for k in range(sides):
            f = (i * sides + k, i * sides + (k + 1) % sides, (i + 1) * sides + (k + 1) % sides, (i + 1) * sides + k)
            tone = R.random() * 0.7 + i / rings * 0.45
            color = mixed(colors[0], colors[1], min(tone * 2, 1)) if tone < 0.5 else mixed(colors[1], colors[2], min(tone * 2 - 1, 1))
            c.add([points[j] for j in f], [(0, 1, 2), (0, 2, 3)], color, jitter=0.08)


def boulder(c, x, y, r, color=ROCK, z=0.0):
    c.ball((x, y, z + r * 0.45), (r, r * 0.86, r * 0.72), color, 0.16, 2, 0.10, False, R.uniform(0, 3))


def flower(c, x, y, z, color, r=0.055):
    c.rod((x, y, 0), (x, y, z), 0.012, GRASS_DARK, sides=5)
    for k in range(5):
        a = math.tau * k / 5
        c.ball((x + r * math.cos(a), y + r * math.sin(a), z), (r * 0.72, r * 0.72, r * 0.5), color, detail=1)
    c.ball((x, y, z + r * 0.35), r * 0.5, GOLD, detail=1)


def arrow_up(c, at, size, color, down=False):
    """ลูกศรหนาหันหากล้อง"""
    s = -1 if down else 1
    shape = [(-0.17, -0.5), (0.17, -0.5), (0.17, 0.02), (0.44, 0.02), (0, 0.55), (-0.44, 0.02), (-0.17, 0.02)]
    shape = [(x * size, z * size * s) for x, z in shape]
    c.wall(shape if s > 0 else shape[::-1], size * 0.24, color, Matrix.Translation(at) @ Matrix.Rotation(math.radians(45), 4, 'Z'), mixed(color, (40, 20, 10), 0.35))


def bed(c, wide, color, dark, light, z=0.012, keep=None, grit=26):
    """แถบทางแนว x บนแผ่น ขอบไม่ตรงเป๊ะ"""
    n = 9
    edge = lambda s: [(-1.0 + 2.0 * i / n, s * (wide + 0.05 * math.sin(i * 2.4 + s)), z) for i in range(n + 1)]
    a, b = edge(-1), edge(1)
    c.add(a + b, [(i, i + 1, n + 2 + i, n + 1 + i) for i in range(n)], color)
    for _ in range(grit):
        x, y = R.uniform(-0.93, 0.93), R.uniform(-wide * 0.85, wide * 0.85)
        c.ball((x, y, z), (R.uniform(0.03, 0.07), R.uniform(0.02, 0.05), 0.012), R.choice([dark, light]), detail=1)


# ---------- ภาพ ----------
# แผ่นที่ไม่มีของตั้งอยู่ ยกขึ้นมากลางวงกลม
FLAT = -0.20
ICONS = {}


def icon(*names, **options):
    def keep(make):
        for name in names:
            ICONS[name] = (make, options, name)
        return make
    return keep


@icon('tile_road', lift=FLAT)
def _(c, name):
    lawn(c, lambda x, y: abs(y) > 0.40)
    bed(c, 0.36, DIRT, (158, 110, 80), (216, 168, 130))


@icon('tile_homes')
def _(c, name):
    lawn(c, lambda x, y: max(abs(x), abs(y)) > 0.80, 300)
    model('h_townhouse', (0, 0.02, 0), 1.62, 2.35, roof=(206, 92, 66), shutter=(60, 142, 130))


@icon('tile_wood')
def _(c, name):
    lawn(c)
    for x, y, h, w in ((-0.55, 0.50, 1.55, 0.40), (0.42, 0.52, 1.95, 0.44), (-0.12, -0.02, 1.70, 0.44), (0.62, -0.30, 1.30, 0.36), (-0.52, -0.55, 1.15, 0.34)):
        pine(c, x, y, h, w)


@icon('tile_wheat', lift=FLAT * 0.7, fine=0.22)
def _(c, name):
    slab(c, STRAW)
    for _ in range(1500):
        x, y = R.uniform(-0.97, 0.97), R.uniform(-0.97, 0.97)
        h = R.uniform(0.24, 0.40)
        c.blade((x, y, 0), h, 0.07, R.choice([STRAW, STRAW, STRAW_LIGHT, STRAW_DARK]), 0.22)


@icon('tile_city')
def _(c, name):
    lawn(c, lambda x, y: max(abs(x), abs(y)) > 0.78, 300)
    model('h_castle', (0, 0, 0), 1.72, 2.4, roof=(66, 110, 190), shutter=(214, 70, 60))


@icon('tile_land')
def _(c, name):
    lawn(c)
    crag(c, -0.02, 0.10, 1.50, 0.72, 0.4)
    crag(c, 0.52, -0.22, 0.72, 0.36, 2.0)
    crag(c, -0.56, -0.12, 0.62, 0.34, 3.3)
    for x, y, r in ((-0.15, -0.72, 0.14), (0.72, -0.72, 0.10), (-0.80, -0.62, 0.09)):
        boulder(c, x, y, r)


@icon('tile_decor')
def _(c, name):
    lawn(c)
    tree(c, 0.12, 0.22, 1.55, 0.62, (PINK_DARK, PINK, PINK_LIGHT))
    for _ in range(16):
        x, y = R.uniform(-0.85, 0.85), R.uniform(-0.88, 0.85)
        if math.hypot(x - 0.12, y - 0.22) > 0.30:
            flower(c, x, y, R.uniform(0.10, 0.18), R.choice([WHITE, GOLD, RED, PINK_LIGHT]), 0.055)


@icon('tile_gift')
def _(c, name):
    lawn(c, lambda x, y: max(abs(x), abs(y)) > 0.66, 300)
    c.box((0, 0, 0), (1.10, 1.10, 0.78), RED)
    c.box((0, 0, 0.78), (1.24, 1.24, 0.24), (232, 84, 70))
    for a, b in (((0.24, 1.12, 0.79), (0.24, 1.27, 0.25)), ((1.12, 0.24, 0.79), (1.27, 0.24, 0.25))):
        c.box((0, 0, 0), a, GOLD)
        c.box((0, 0, 0.785), b, (255, 210, 88))
    for s in (-1, 1):
        for i in range(9):
            t = i / 8 * math.pi
            p = (s * (0.10 + 0.34 * math.sin(t)), -s * 0.05, 1.06 + 0.34 * (1 - math.cos(t)) / 2 + 0.10 * math.sin(t))
            c.ball(p, (0.085, 0.13, 0.075), GOLD, detail=1)
    c.ball((0, 0, 1.10), 0.12, (255, 210, 88))


# ===== ทาง
def stones(c, x0, x1, y0, y1, colors, step=0.27, gap=0.035, high=0.05):
    """หินปูเรียงสลับแถว"""
    y, row = y0, 0
    while y < y1 - 0.05:
        deep = min(step * R.uniform(0.85, 1.1), y1 - y)
        x = x0 - (step * 0.5 if row % 2 else 0)
        while x < x1 - 0.02:
            w = step * R.uniform(0.9, 1.45)
            a, b = max(x, x0), min(x + w, x1)
            if b - a > 0.07:
                c.box(((a + b) / 2, y + deep / 2, 0), (b - a - gap, deep - gap, high * R.uniform(0.7, 1.2)), R.choice(colors), jitter=0.06)
            x += w
        y, row = y + deep, row + 1


PAVING = [(196, 192, 184), (178, 176, 174), (212, 204, 190), (166, 168, 172)]


@icon('card_road_0', lift=FLAT)
def _(c, name):
    lawn(c, lambda x, y: abs(y) > 0.36)
    bed(c, 0.30, (214, 164, 128), DIRT, DIRT, grit=0)


@icon('card_road_1', lift=FLAT)
def _(c, name):
    # ทางไม้: กระดานขวางชิดกัน คานเตี้ยสองข้าง
    lawn(c, lambda x, y: abs(y) > 0.54)
    bed(c, 0.44, DIRT, (158, 110, 80), (216, 168, 130))
    x = -0.97
    while x < 0.90:
        w = min(R.uniform(0.17, 0.22), 0.97 - x)
        c.box((x + w / 2, 0, 0.0), (w - 0.020, R.uniform(0.90, 0.95), R.uniform(0.070, 0.080)), WOOD_DARK, top=R.choice([WOOD_LIGHT, WOOD, mixed(WOOD, WOOD_LIGHT, 0.55)]), jitter=0.04)
        x += w
    for s in (-1, 1):
        c.box((0, s * 0.40, 0.0), (1.95, 0.085, 0.125), WOOD_DARK, top=mixed(WOOD_DARK, WOOD, 0.35))


def ivory(c, wide):
    """แผ่นหินขาวนวลหลายเหลี่ยมเข้ารูปกัน"""
    lawn(c, lambda x, y: abs(y) > wide + 0.10)
    c.box((0, 0, 0), (2.0, wide * 2 + 0.06, 0.012), (150, 124, 100))
    lanes = max(2, round(wide / 0.17))
    rows = 7
    mid = {}
    for i in range(-1, rows + 1):
        for k in range(-1, lanes + 1):
            mid[i, k] = (-0.97 + (i + 0.5) * 1.94 / rows + R.uniform(-0.055, 0.055), -wide + (k + 0.5) * 2 * wide / lanes + R.uniform(-0.055, 0.055))
    for i in range(rows):
        for k in range(lanes):
            a = mid[i, k]
            poly = [(-0.97, -wide), (0.97, -wide), (0.97, wide), (-0.97, wide)]
            for b in mid.values():
                if b == a:
                    continue
                dx, dy = b[0] - a[0], b[1] - a[1]
                far = math.hypot(dx, dy)
                gap = 0.011
                side = lambda p: ((p[0] - (a[0] + b[0]) / 2) * dx + (p[1] - (a[1] + b[1]) / 2) * dy) / far + gap
                out = []
                for n, p in enumerate(poly):
                    q = poly[(n + 1) % len(poly)]
                    u, v = side(p), side(q)
                    if u <= 0:
                        out.append(p)
                    if u * v < 0:
                        t = u / (u - v)
                        out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
                poly = out
            if len(poly) > 2:
                n = len(poly)
                tone = R.choice([(222, 220, 208), (214, 212, 200), (229, 227, 216)])
                c.add([(x, y, 0.0) for x, y in poly] + [(x, y, 0.055) for x, y in poly], [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)], mixed(tone, (150, 146, 138), 0.45))
                c.add([(x, y, 0.055) for x, y in poly], [list(range(n))], tone)


@icon('card_road_2', lift=FLAT, bevel=0.030)
def _(c, name):
    # ทางหิน: ก้อนสีเทาเรียงแถวขวางทาง ทางเท้าแผ่นหินสองข้าง (street.gdshaderinc)
    lawn(c, lambda x, y: abs(y) > 0.66)
    c.box((0, 0, 0), (1.96, 1.16, 0.012), (84, 82, 86))
    x = -0.97
    while x < 0.90:
        deep = min(R.uniform(0.19, 0.25), 0.97 - x)
        cuts = [-0.40, *(-0.40 + 0.80 * (n + R.uniform(-0.28, 0.28)) / 4 for n in (1, 2, 3)), 0.40]
        for a, b in zip(cuts, cuts[1:]):
            tone = R.choice([(128, 124, 120), (144, 139, 133), (158, 152, 145), (150, 132, 116)])
            c.box((x + deep / 2, (a + b) / 2, 0), (deep - 0.034, b - a - 0.034, R.uniform(0.050, 0.065)), mixed(tone, (84, 82, 86), 0.45), top=tone, turn=R.uniform(-0.09, 0.09))
        x += deep
    for side in (-1, 1):
        for n in range(4):
            tone = R.choice([(204, 192, 176), (194, 183, 168), (212, 201, 186)])
            c.box((-0.97 + 0.485 * (n + 0.5), side * 0.50, 0), (0.470, 0.165, 0.062), mixed(tone, (130, 122, 116), 0.5), top=tone)


@icon('card_road_3', lift=FLAT)
def _(c, name):
    ivory(c, 0.74)


@icon('card_road_4', lift=FLAT)
def _(c, name):
    ivory(c, 0.95)


PROP_CARDS = {
    'fence_wood': ('p_fence_wood', 1.72, 1.35, 0.0, (142, 88, 66), (88, 118, 92)),
    'fence_stone': ('p_fence_stone', 1.74, 1.35, 0.0, (142, 88, 66), (88, 118, 92)),
    'flower_planter': ('p_flower_planter', 1.74, 1.25, math.radians(14), (139, 123, 180), (201, 124, 136)),
    'rose_arch': ('p_rose_arch', 1.56, 2.05, math.radians(10), (142, 88, 66), (88, 118, 92)),
    'signpost': ('p_signpost', 1.25, 2.05, math.radians(-15), (142, 88, 66), (88, 118, 92)),
    'barrels_cluster': ('p_barrels_cluster', 1.45, 1.45, math.radians(10), (142, 88, 66), (88, 118, 92)),
    'vegetable_patch': ('p_vegetable_patch', 1.76, 1.45, math.radians(12), (198, 108, 58), (104, 139, 82)),
    'wattle_garden': ('p_wattle_garden', 1.74, 1.28, math.radians(12), (144, 124, 178), (184, 116, 74)),
    'beehive_garden': ('p_beehive_garden', 1.52, 1.48, math.radians(12), (142, 88, 66), (88, 118, 92)),
    'laundry_line': ('p_laundry_line', 1.70, 1.85, math.radians(12), (142, 88, 66), (88, 118, 92)),
    'firewood_stump': ('p_firewood_stump', 1.54, 1.48, math.radians(15), (142, 88, 66), (88, 118, 92)),
    'crates_sacks': ('p_crates_sacks', 1.55, 1.48, math.radians(12), (142, 88, 66), (88, 118, 92)),
    'wagon': ('p_wagon', 1.76, 1.55, math.radians(18), (142, 88, 66), (88, 118, 92)),
    'notice_board': ('p_notice_board', 1.62, 1.85, math.radians(10), (158, 88, 70), (77, 118, 114)),
    'market_stall': ('p_market_stall', 1.72, 1.85, math.radians(14), (200, 150, 78), (88, 126, 100)),
    'festival_arch': ('p_festival_arch', 1.76, 2.15, math.radians(8), (168, 88, 72), (82, 130, 118)),
    'campfire_camp': ('p_campfire_camp', 1.66, 1.45, math.radians(12), (142, 88, 66), (88, 118, 92)),
    'hero_statue': ('p_hero_statue', 1.60, 3.30, math.radians(24), (134, 138, 143), (134, 138, 143)),
}


@icon(*('card_' + n for n in PROP_CARDS))
def _(c, name):
    kind = name[5:]
    file, size, high, turn, roof, shutter = PROP_CARDS[kind]
    lawn(c, lambda x, y: max(abs(x), abs(y)) > 0.72, 240)
    model(file, (0, 0, 0), size, high, turn=turn, roof=roof, shutter=shutter, file='props/' + file)


# ===== อาคาร
def _hexes(path, pattern):
    text = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', path), encoding='utf8').read()
    return {k.lower(): tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) for k, v in re.findall(pattern, text)}


# สีหลังคาตามประเภทอาคารอ่านจากเกม ภาพในเมนูจึงตรงกับของจริงเสมอ อาคารที่สร้างได้ตั้งแต่เป็นหมู่บ้านใช้ภาพเลเวล 2
ROOFS = _hexes('view3d/building_models.gd', r'BuildingTypes\.(\w+): Color\("(\w{6})"\)')
VILLAGE = _hexes('tools/blender/works.py', r"@work\('(\w+)','(\w{6})'\)")


def works(kind, at, size, high, name, file, shutter):
    """อาคารหนึ่งหลังบนรูปในเมนู"""
    if kind in VILLAGE:
        return model('l2_' + kind, at, size, high, roof=ROOFS[kind], shutter=VILLAGE[kind], file='levels')
    return model(name, at, size, high, roof=ROOFS[kind], shutter=shutter, file=file)


HOUSES = {
    'storehouse': (70, 140, 170), 'tavern': (70, 150, 100), 'training_yard': (214, 70, 60), 'arena': (74, 120, 168),
    'woodcutter': (110, 170, 90), 'quarry': (90, 140, 180), 'hunter': (100, 160, 90),
    'bakery': (244, 176, 64), 'pasture': (120, 170, 90), 'weaver': (100, 124, 214), 'mine': (120, 140, 160),
    'smithy': (110, 184, 214), 'school': (242, 182, 72), 'chapel': (164, 124, 214), 'watchtower': (62, 122, 196),
    'castle': (214, 70, 60), 'fountain': (90, 190, 224)}


@icon(*('card_' + n for n in HOUSES))
def _(c, name):
    kind = name[5:]
    wide = {'castle': 1.84, 'pasture': 1.86, 'training_yard': 1.86, 'arena': 1.90}.get(kind, 1.70)
    lawn(c, lambda x, y: max(abs(x), abs(y)) > 0.84, 260)
    works(kind, (0, 0, 0), wide, 2.45, 'h_' + kind, 'houses', HOUSES[kind])


@icon('card_rampart')
def _(c, name):
    lawn(c, lambda x, y: abs(y) > 0.40 or abs(x) > 0.9, 260)
    paint = dict(roof=(70, 136, 150), shutter=(214, 160, 70), file='walls', scale=0.205)
    c.box((0, 0, 0), (0.34, 1.9, 0.012), DIRT, top=DIRT)
    for part in ('w2_gate', 'w2_open'):
        model(part, (0, 0.06, 0), **paint)
    for side in (-1, 1):
        model('w2_wall', (side * 0.79, 0.06, 0), **paint)


@icon('card_fishery')
def _(c, name):
    slab(c, WATER, WATER_DARK)
    for _ in range(16):
        c.box((R.uniform(-0.85, 0.85), R.uniform(-0.92, -0.36), 0.0), (R.uniform(0.14, 0.30), 0.03, 0.012), WATER_LIGHT)
    c.box((0, 0.25, 0.0), (2.0, 1.48, 0.04), GRASS, top=GRASS)
    for _ in range(180):
        x, y = R.uniform(-0.95, 0.95), R.uniform(-0.42, 0.95)
        if abs(x) > 0.72 or y > 0.72:
            c.blade((x, y, 0.04), R.uniform(0.10, 0.20), 0.06, R.choice([GRASS_DARK, (148, 198, 86)]))
    works('fishery', (0, 0.08, 0.03), 1.70, 2.35, 'h_fishery', 'trial/h_fishery', (168, 88, 72))


@icon('card_orchard')
def _(c, name):
    lawn(c, lambda x, y: max(abs(x), abs(y)) > 0.86, 260)
    works('orchard', (0, 0, 0), 1.84, 2.35, 'h_orchard', 'trial/h_orchard', (166, 86, 68))


SHOPS = {'kitchen': (93, 124, 88), 'carver': (108, 124, 102),
    'tailor': (76, 124, 120), 'armory': (156, 72, 66),
    'herbalist': (164, 107, 72), 'bell_hall': (79, 127, 140), 'guard_hall': (200, 160, 80), 'infirmary': (156, 102, 82), 'guild_hall': (79, 104, 122), 'potion_shop': (164, 107, 72)}
SHOP_FILES = {'herbalist': 'apothecary_2x2', 'bell_hall': 'bellhouse', 'guard_hall': 'guardhouse', 'infirmary': 'hospital', 'guild_hall': 'guild_hall', 'potion_shop': 'apothecary'}


@icon(*('card_' + n for n in SHOPS))
def _(c, name):
    lawn(c, lambda x, y: max(abs(x), abs(y)) > 0.86, 240)
    kind = name[5:]
    name = 'h_' + SHOP_FILES.get(kind, kind)
    works(kind, (0, 0, 0), 1.80, 2.40, name, 'trial/' + name, SHOPS[kind])


@icon('card_theater')
def _(c, name):
    lawn(c, lambda x, y: max(abs(x), abs(y)) > 0.86, 240)
    works('theater', (0, 0, 0), 1.84, 2.45, 'h_theater', 'trial/h_theater', (200, 164, 80))


@icon('card_farm', 'scene_windmill', fine=0.42)
def _(c, name):
    slab(c, STRAW)
    for _ in range(1300):
        x, y = R.uniform(-0.97, 0.97), R.uniform(-0.97, 0.97)
        if max(abs(x), abs(y + 0.05)) > 0.42:
            c.blade((x, y, 0), R.uniform(0.20, 0.34), 0.07, R.choice([STRAW, STRAW, STRAW_LIGHT, STRAW_DARK]), 0.22)
    if name == 'card_farm':
        works('farm', (0, 0, 0), 1.90, 2.3, '', '', None)
        return
    k = 0.44
    at = Vector((-0.10, 0.28, 0))
    model('h_farm_mill', at, scale=k, roof=ROOFS['farm'], shutter=(168, 90, 74))
    sails = model('farm_sails', at + Vector((0, -1.60, 3.73)) * k, scale=k, roof=(232, 176, 70), shutter=(168, 90, 74))
    sails.matrix_world = Matrix.Translation(at + Vector((0, -1.60, 3.73)) * k) @ Matrix.Rotation(math.radians(24), 4, 'Y') @ Matrix.Scale(k, 4)


@icon('card_homes')
def _(c, name):
    lawn(c, lambda x, y: y < -0.45 or x > 0.86, 300)
    model('l2_fan_hat', (-0.34, -0.10, 0), 1.20, 1.7, roof=(196, 92, 60), shutter=(79, 138, 134), file='levels')
    model('l2_st_s_gable', (0.58, 0.40, 0), 0.80, 1.3, roof=(196, 92, 60), shutter=(91, 123, 102), file='levels')
    tree(c, 0.62, -0.60, 0.72, 0.30, (LEAF_DARK, LEAF, LEAF_LIGHT), count=60)


# ===== แปลงบ้านและบ่อน้ำกลางหมู่บ้าน (T137)
def whole(file, parts, k):
    """วางชิ้นของแปลงครบตามที่ปั้นไว้ ย่อเท่ากันทุกชิ้น"""
    for part in parts:
        model(part, (0, 0, 0), file=file, scale=k, roof=(153, 102, 89), shutter=(95, 138, 128))


@icon('tile_homestead', lift=FLAT * 0.4)
def _(c, name):
    lawn(c, lambda x, y: max(abs(x), abs(y)) > 0.84, 300)
    model('hut_logs', (0, 0.10, 0), 1.72, 2.0, file='homestead_a', roof=(153, 102, 89), shutter=(95, 138, 128))


@icon('card_homestead', lift=FLAT * 0.6)
def _(c, name):
    slab(c)
    c.box((0.0, -0.10, 0), (1.10, 1.30, 0.010), DIRT)
    tufts(c, 260, [GRASS, GRASS_DARK, (154, 204, 92)], 0.10, 0.05, lambda x, y: max(abs(x), abs(y)) > 0.88)
    whole('homestead_d', ['hut_cross', 'hut_large', 'hut_little', 'fence_front', 'laundry', 'table', 'crates', 'ground_stones'], 0.325)


# แปลงบ้านทุกแบบ (T160) การ์ดอาคารแสดงแบบที่คลิกจริงและแบบที่จะได้เมื่ออัปเกรด card_homestead คือแบบ d
HOME_PARTS = {
    'homestead_a': 'hut_logs hut_boards hut_small fence_back fence_front crates laundry ground_stones',
    'homestead_b': 'hut_large hut_little fence_left cart crates laundry ground_stones',
    'homestead_c': 'hut_main hut_side hut_wing fence_left campfire table laundry ground_stones',
    'house1_lv2': 'house1 hay_cart laundry right_yard_goods back_goods bush_a bush_b ground_chips ground_paving',
    'house2_lv2': 'house_main cottage_left barn_right laundry planter_box bush_a bush_b ground_chips ground_paving',
    'house3_lv2': 'house_main wing_right campfire laundry bush_a bush_b ground_chips ground_paving',
    'house4_lv2': 'house_main cottage_thatch shed_front_right picnic_table laundry wheelbarrow back_well bush_a bush_b ground_chips ground_paving',
}


@icon('card_homestead_a', 'card_homestead_b', 'card_homestead_c', 'card_house1_lv2', 'card_house2_lv2', 'card_house3_lv2', 'card_house4_lv2', lift=FLAT * 0.6)
def _(c, name):
    file = name.removeprefix('card_')
    is_better = file.endswith('_lv2')
    slab(c)
    wide = 1.78 if is_better else 1.30
    c.box((0.0, 0.0 if is_better else -0.10, 0), (wide if is_better else 1.10, wide, 0.010), DIRT, top=DIRT)
    tufts(c, 260, [GRASS, GRASS_DARK, (154, 204, 92)], 0.10, 0.05, lambda x, y: max(abs(x), abs(y)) > 0.89)
    for part in HOME_PARTS[file].split():
        model(part, (0, 0, 0), file=file, scale=0.312 if is_better else 0.325, roof=(86, 103, 117) if is_better else (153, 102, 89), shutter=(95, 138, 128))


@icon('card_village_well', lift=FLAT * 0.6)
def _(c, name):
    slab(c)
    c.cone((0, 0, 0), 0.90, 0.90, 0.010, DIRT)
    tufts(c, 300, [GRASS, GRASS_DARK, (154, 204, 92)], 0.10, 0.05, lambda x, y: math.hypot(x, y) > 1.0)
    whole('village_well', ['trough', 'buckets', 'bench', 'ground_court', 'ground_stones'], 0.50)
    model('well', (0, 0, 0), file='village_well', scale=0.72)


@icon('card_lumber_camp', lift=FLAT * 0.6)
def _(c, name):
    slab(c)
    c.box((0.0, 0.0, 0), (1.84, 1.84, 0.010), DIRT, top=DIRT)
    tufts(c, 260, [GRASS, GRASS_DARK, (154, 204, 92)], 0.10, 0.05, lambda x, y: max(abs(x), abs(y)) > 0.90)
    for part in ('cabin', 'timber_pile', 'firewood', 'stump', 'sawhorse', 'handcart', 'wagon', 'fence_left', 'fence_right', 'fence_back', 'ground_chips'):
        model(part, (0, 0, 0), file='lumber_camp', scale=0.325, roof=(63, 125, 92), shutter=(95, 138, 128))


@icon('card_stone_yard', lift=FLAT * 0.6)
def _(c, name):
    slab(c)
    c.box((0.0, 0.0, 0), (1.84, 1.84, 0.010), DIRT, top=DIRT)
    tufts(c, 260, [GRASS, GRASS_DARK, (154, 204, 92)], 0.10, 0.05, lambda x, y: max(abs(x), abs(y)) > 0.90)
    for part in ('shop', 'bench_tools', 'bench_slab', 'bench_block', 'stump', 'crane', 'pile_big', 'pile_small', 'boulders', 'wagon', 'handcart', 'fence_left', 'fence_right', 'fence_back', 'ground_rubble'):
        model(part, (0, 0, 0), file='stone_yard', scale=0.325, roof=(106, 95, 66), shutter=(95, 138, 128))


def level_two(c, file, parts, roof):
    """การ์ดของโรงเลเวล 2 แปลง 4x4 ช่อง (T150)"""
    slab(c)
    c.box((0.0, 0.0, 0), (1.84, 1.84, 0.010), DIRT, top=DIRT)
    tufts(c, 260, [GRASS, GRASS_DARK, (154, 204, 92)], 0.10, 0.05, lambda x, y: max(abs(x), abs(y)) > 0.90)
    for part in ('house', 'shed_front', 'shed_long', 'crane', 'handcart', 'gate', 'fence_piers', 'fence_left', 'fence_right', 'fence_back', 'ground_paving') + parts:
        model(part, (0, 0, 0), file=file, scale=0.244, roof=roof, shutter=(95, 138, 128))


@icon('card_lumber_camp_2', lift=FLAT * 0.6)
def _(c, name):
    level_two(c, 'lumber_camp_2', ('wing', 'timber_pile', 'boards_a', 'boards_b', 'boards_c', 'log_rack', 'sawhorse', 'bench_slab'), (63, 125, 92))


@icon('card_stone_yard_2', lift=FLAT * 0.6)
def _(c, name):
    level_two(c, 'stone_yard_2', ('pile_big', 'pile_slabs', 'pile_small', 'boulders', 'wagon', 'stump', 'bench_block'), (107, 74, 53))


@icon('card_warehouse', lift=FLAT * 0.6)
def _(c, name):
    slab(c)
    c.box((0.0, 0.0, 0), (1.84, 1.84, 0.010), DIRT, top=DIRT)
    tufts(c, 260, [GRASS, GRASS_DARK, (154, 204, 92)], 0.10, 0.05, lambda x, y: max(abs(x), abs(y)) > 0.90)
    for part in ('warehouse', 'balance_scale', 'bush_a', 'bush_b', 'cargo_wagon', 'clerk_desk', 'front_goods', 'handcart', 'side_crates', 'side_goods_right', 'back_left', 'back_right', 'gate', 'fence_piers', 'fence_left', 'fence_right', 'fence_back', 'ground_chips', 'ground_paving'):
        model(part, (0, 0, 0), file='warehouse', scale=0.244, roof=(90, 143, 176), shutter=(95, 138, 128))


# แปลงของ T163: ไฟล์ ย่อเท่าไร (6x6 ช่องเล็กกว่า 4x4) และสีหลังคา
WIDE_PLOTS = {
    'card_market_square': ('market_6x6', 0.163, (176, 91, 62), 'central_market_hall arch_north arch_south arch_east arch_west stall_nw stall_wl_n stall_wl_s stall_er_s table_l1 table_l2 table_r1 table_r2 umbrella_se umbrella_sw covered_wagon cargo_ne barrels_nw barrels_se notice_board bush_ne bush_se bush_sw ground_paving'),
    'card_meeting_hall': ('town_hall_6x6', 0.163, (158, 71, 56), 'town_hall_pavilion corner_tree lamp_ne lamp_nw lamp_se lamp_sw notice_board supply_cart supply_crates water_trough bush_nw bush_se bush_sw ground_paving'),
    'card_ore_mine': ('ore_mine', 0.244, (90, 83, 76), 'mine_tunnel mine_smithy_shed mine_gateway ore_crane minecart_a minecart_b ore_bin_coal ore_bin_copper ore_bin_iron ore_handcart pick_barrel anvil_stump timber_stack bush_a bush_b fence_back_l fence_back_r fence_front_l fence_front_r ground_tracks ground_rubble ground_paving'),
}


@icon(*WIDE_PLOTS, lift=FLAT * 0.6)
def _(c, name):
    file, scale, roof, parts = WIDE_PLOTS[name]
    slab(c)
    c.box((0.0, 0.0, 0), (1.84, 1.84, 0.010), DIRT, top=DIRT)
    tufts(c, 260, [GRASS, GRASS_DARK, (154, 204, 92)], 0.10, 0.05, lambda x, y: max(abs(x), abs(y)) > 0.90)
    for part in parts.split():
        model(part, (0, 0, 0), file=file, scale=scale, roof=roof, shutter=(95, 138, 128))


@icon('card_upgrade')
def _(c, name):
    lawn(c, lambda x, y: max(abs(x), abs(y)) > 0.80, 260)
    model('l2_fan_tower', (-0.10, 0.10, 0), 1.35, 2.3, roof=(196, 92, 60), shutter=(79, 138, 134), file='levels')
    arrow_up(c, (0.66, -0.66, 0.62), 0.95, (150, 290, 130))


# ===== เขตงาน
def stakes(c, color=RED, high=0.34):
    spots = [(-0.86, -0.86), (0.86, -0.86), (0.86, 0.86), (-0.86, 0.86)]
    for x, y in spots:
        c.rod((x, y, 0), (x, y, high), 0.05, WHITE)
        c.cone((x, y, high - 0.10), 0.056, 0.056, 0.10, color)
    for a, b in ((0, 1), (1, 2), (3, 0), (2, 3)):
        c.rod((*spots[a], high - 0.05), (*spots[b], high - 0.05), 0.018, (255, 236, 190), sides=6)


def axe(c, at, turn, tilt, size=1.0, head=STEEL):
    c.moves.append(Matrix.Translation(at) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Rotation(tilt, 4, 'Y') @ Matrix.Scale(size, 4))
    c.rod((0, 0, 0), (0, 0, 1.05), 0.055, WOOD, 0.045)
    c.wall([(-0.10, 0.78), (0.10, 0.80), (0.42, 0.62), (0.46, 0.86), (0.42, 1.12), (0.10, 0.98), (-0.10, 1.00)], 0.11, head)
    c.moves.pop()


def pick(c, at, turn, tilt, size=1.0):
    c.moves.append(Matrix.Translation(at) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Rotation(tilt, 4, 'Y') @ Matrix.Scale(size, 4))
    c.rod((0, 0, 0), (0, 0, 1.10), 0.055, WOOD, 0.05)
    c.wall([(-0.60, 0.80), (-0.28, 0.97), (0, 1.02), (0.28, 0.97), (0.60, 0.80), (0.30, 1.10), (0, 1.17), (-0.30, 1.10)], 0.11, STEEL)
    c.moves.pop()


@icon('card_zone_wood')
def _(c, name):
    lawn(c)
    stakes(c)
    pine(c, -0.42, 0.42, 1.65, 0.42)
    pine(c, 0.40, 0.56, 1.30, 0.36)
    c.cone((0.30, -0.56, 0), 0.27, 0.23, 0.30, WOOD_DARK, 12, top=(236, 196, 138))
    axe(c, (0.72, -0.30, 0.34), math.radians(45), math.radians(-34), 1.0)


@icon('card_zone_hunt')
def _(c, name):
    lawn(c)
    stakes(c, (236, 158, 52))
    pine(c, -0.50, 0.50, 1.55, 0.40)
    pine(c, 0.16, 0.68, 1.20, 0.33)
    # คันธนูกับลูกธนูปักพื้น
    turn = math.radians(45)
    c.moves.append(Matrix.Translation((0.36, -0.36, 0.04)) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Rotation(math.radians(-14), 4, 'Y'))
    bow = [(-0.10 + 0.34 * math.cos(a), 0, 0.72 + 0.66 * math.sin(a)) for a in [math.radians(d) for d in range(-90, 91, 15)]]
    for a, b in zip(bow, bow[1:]):
        c.rod(a, b, 0.052, WOOD_DARK)
    c.rod(bow[0], bow[-1], 0.016, WHITE, sides=6)
    c.rod((-0.42, 0, 0.72), (0.52, 0, 0.72), 0.030, (236, 196, 138))
    c.moves.append(Matrix.Translation((0.50, 0, 0.72)) @ Matrix.Rotation(math.radians(90), 4, 'Y'))
    c.cone((0, 0, 0), 0.085, 0.004, 0.20, STEEL)
    c.moves.pop()
    for side in (-1, 1):
        c.wall([(-0.44, 0.72), (-0.26, 0.72), (-0.36, 0.72 + 0.12 * side), (-0.52, 0.72 + 0.12 * side)], 0.03, RED)
    c.moves.pop()


@icon('card_works')
def _(c, name):
    lawn(c, lambda x, y: y < -0.10 or abs(x) > 0.84, 340)
    stakes(c, (52, 122, 196), 0.40)
    model('h_bakery', (-0.10, 0.20, 0), 1.24, 1.85, roof=(62, 122, 186), shutter=(244, 184, 66))
    # ป้ายไม้หน้าร้าน
    c.rod((0.56, -0.56, 0), (0.56, -0.56, 0.98), 0.05, WOOD_DARK)
    c.rod((0.60, -0.56, 0.90), (0.06, -0.56, 0.90), 0.036, WOOD_DARK)
    c.box((0.24, -0.56, 0.62), (0.50, 0.07, 0.36), WOOD)
    c.cone((0.24, -0.60, 0.62), 0.11, 0.11, 0.03, (250, 206, 84), 16, tilt=(math.radians(90), 0))


@icon('card_zone_stone')
def _(c, name):
    lawn(c)
    stakes(c)
    crag(c, -0.30, 0.34, 0.92, 0.52, 1.1)
    for x, y, r in ((0.42, 0.42, 0.26), (0.10, -0.20, 0.22), (-0.52, -0.44, 0.17), (0.30, -0.62, 0.13)):
        boulder(c, x, y, r)
    pick(c, (0.62, -0.30, 0.06), math.radians(45), math.radians(-14), 0.98)


@icon('card_zone_clear')
def _(c, name):
    lawn(c)
    stakes(c, (150, 156, 166))
    for a, z in ((0, 0.04), (90, 0.05)):
        c.box((0, 0, z), (1.36, 0.32, 0.20), RED, math.radians(a), top=(240, 92, 80))


# ===== ปรับที่ดิน
def cliff_block(c, x0, x1, y0, y1, high):
    c.box(((x0 + x1) / 2, (y0 + y1) / 2, 0), (x1 - x0, y1 - y0, high - 0.10), (176, 128, 92), top=GRASS)
    c.box(((x0 + x1) / 2, (y0 + y1) / 2, high - 0.10), (x1 - x0 + 0.05, y1 - y0 + 0.05, 0.10), GRASS)
    for _ in range(26):
        z = R.uniform(0.04, max(0.05, high - 0.28))
        if R.random() < 0.5:
            c.box((R.uniform(x0 + 0.12, x1 - 0.12), y0, z), (R.uniform(0.12, 0.30), R.uniform(0.05, 0.10), R.uniform(0.07, 0.15)), R.choice([ROCK, (198, 150, 112), (150, 106, 78)]))
        else:
            c.box((x1, R.uniform(y0 + 0.12, y1 - 0.12), z), (R.uniform(0.05, 0.10), R.uniform(0.12, 0.30), R.uniform(0.07, 0.15)), R.choice([ROCK, (198, 150, 112), (150, 106, 78)]))
    for _ in range(90):
        c.blade((R.uniform(x0, x1), R.uniform(y0, y1), high), R.uniform(0.06, 0.13), 0.06, R.choice([GRASS_DARK, (154, 204, 92)]))


@icon('card_raise')
def _(c, name):
    lawn(c, lambda x, y: not (x < 0.42 and y > -0.42))
    cliff_block(c, -0.98, 0.40, -0.40, 0.98, 0.72)
    arrow_up(c, (0.34, -0.34, 1.32), 0.88, (150, 290, 130))


@icon('card_lower')
def _(c, name):
    lawn(c, lambda x, y: not (x < 0.42 and y > -0.42))
    cliff_block(c, -0.98, 0.40, -0.40, 0.98, 0.34)
    arrow_up(c, (0.10, -0.10, 1.16), 0.88, (350, 210, 90), True)


def pond(c, wide, z=0.0, color=WATER):
    n = 28
    rim = lambda k, h: [(wide * k * math.cos(math.tau * i / n) * (1 + 0.07 * math.sin(i * 1.3)), wide * k * math.sin(math.tau * i / n) * (1 + 0.07 * math.cos(i * 1.7)), h) for i in range(n)]
    a, b, d = rim(1.13, z + 0.012), rim(1.0, z + 0.03), rim(0.96, z + 0.02)
    c.add(a + b, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], SAND)
    c.add(d, [tuple(range(n))], color)
    for _ in range(9):
        t, r = R.uniform(0, math.tau), R.uniform(0.1, 0.72) * wide
        c.box((r * math.cos(t), r * math.sin(t), z + 0.022), (R.uniform(0.14, 0.30), 0.035, 0.012), WATER_LIGHT)


def spade(c, at, turn, tilt, size=1.0):
    c.moves.append(Matrix.Translation(at) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Rotation(tilt, 4, 'Y') @ Matrix.Scale(size, 4))
    c.rod((0, 0, 0.30), (0, 0, 1.20), 0.05, WOOD)
    c.rod((-0.17, 0, 1.22), (0.17, 0, 1.22), 0.055, WOOD_DARK)
    c.wall([(0, -0.16), (0.16, 0.0), (0.20, 0.34), (-0.20, 0.34), (-0.16, 0.0)], 0.07, STEEL)
    c.moves.pop()


@icon('card_dig')
def _(c, name):
    lawn(c, lambda x, y: math.hypot(x + 0.08, y) > 0.78)
    pond(c, 0.66)
    spade(c, (0.60, -0.60, 0.12), math.radians(45), math.radians(12), 1.15)


@icon('card_fill')
def _(c, name):
    slab(c, WATER, WATER_DARK)
    for _ in range(22):
        c.box((R.uniform(-0.85, 0.85), R.uniform(-0.9, 0.9), 0.0), (R.uniform(0.12, 0.30), 0.035, 0.012), WATER_LIGHT)
    c.ball((-0.10, 0.10, -0.06), (0.70, 0.66, 0.44), DIRT, 0.06, 3)
    c.ball((-0.12, 0.12, 0.22), (0.46, 0.42, 0.22), GRASS, 0.08, 3)
    for _ in range(60):
        t, r = R.uniform(0, math.tau), R.uniform(0, 0.34)
        c.blade((-0.12 + r * math.cos(t), 0.12 + r * math.sin(t), 0.36), R.uniform(0.08, 0.16), 0.06, R.choice([GRASS_DARK, (154, 204, 92)]))
    spade(c, (0.42, -0.42, 0.10), math.radians(45), math.radians(12), 1.10)


@icon('card_restore')
def _(c, name):
    lawn(c, lambda x, y: not (x < 0.42 and y > -0.42))
    cliff_block(c, -0.98, 0.40, -0.40, 0.98, 0.34)
    c.moves.append(Matrix.Translation((0.20, -0.30, 0.62)) @ Matrix.Rotation(math.radians(-32), 4, 'Z') @ Matrix.Rotation(math.radians(24), 4, 'Y'))
    c.box((0.0, 0.0, 0.16), (0.62, 0.52, 0.40), (238, 146, 150))
    c.box((0.52, 0.0, 0.16), (0.52, 0.55, 0.43), (92, 142, 196))
    c.box((0.52, 0.0, 0.16), (0.13, 0.56, 0.44), (240, 236, 224))
    c.moves.pop()


# ===== ของตกแต่ง
DECOR = {'flowerbed': ('q_flowerbed', 1.70, 9), 'park_seat': ('q_seat', 1.55, 9), 'park_lamp': ('q_lamp', 9, 2.35), 'topiary': ('q_topiary', 1.5, 2.1), 'banner': ('q_banner', 1.6, 2.3), 'well': ('q_well', 1.5, 1.95),
         'statue': ('q_statue', 1.5, 2.3), 'lighthouse': ('q_lighthouse', 1.6, 2.6), 'silk_arch': ('q_silkarch', 1.7, 2.1), 'crystal': ('q_crystal', 1.5, 2.1), 'windmill': ('q_windmill', 1.6, 2.2)}


@icon(*('card_' + n for n in DECOR))
def _(c, name):
    part, wide, high = DECOR[name[5:]]
    lawn(c, lambda x, y: max(abs(x), abs(y)) > (0.72 if name[5:] in ('flowerbed', 'silk_arch') else 0.52), 340)
    colors = dict(roof=(206, 92, 66), shutter=(60, 142, 130))
    made = model(part, (0, 0, 0), wide, high, **colors)
    if name == 'card_windmill':
        k = made.matrix_world.to_scale().x
        sails = model('q_sails', (0, 0, 0), scale=k, **colors)
        sails.matrix_world = Matrix.Translation(Vector((0, -0.62, 1.62)) * k) @ Matrix.Rotation(math.radians(20), 4, 'Y') @ Matrix.Scale(k, 4)


@icon('card_blossom_tree')
def _(c, name):
    lawn(c)
    tree(c, 0, 0.05, 1.85, 0.74, (PINK_DARK, PINK, PINK_LIGHT), count=120)
    for _ in range(26):
        x, y = R.uniform(-0.8, 0.8), R.uniform(-0.8, 0.8)
        c.ball((x, y, 0.03), (0.045, 0.035, 0.012), PINK_LIGHT, detail=1)


@icon('tile_grid', lift=FLAT)
def _(c, name):
    slab(c, (44, 62, 34), (52, 48, 44))
    for i in range(3):
        for j in range(3):
            x, y = (i - 1) * 0.665, (j - 1) * 0.665
            c.box((x, y, 0), (0.60, 0.60, 0.07), (108, 160, 66), top=(134, 190, 82))
            for _ in range(26):
                c.blade((x + R.uniform(-0.26, 0.26), y + R.uniform(-0.26, 0.26), 0.07), R.uniform(0.04, 0.09), 0.05, R.choice([GRASS_DARK, (154, 204, 92), (98, 158, 64)]))


# ===== ภาพประกอบในหน้าต่าง
@icon('tile_water', lift=FLAT)
def _(c, name):
    slab(c, WATER, WATER_DARK)
    for _ in range(46):
        x, y = R.uniform(-0.90, 0.90), R.uniform(-0.94, 0.94)
        c.box((x, y, 0), (min(R.uniform(0.12, 0.34), 1.9 - abs(x) * 2 + 0.1), 0.035, 0.014), R.choice([WATER_LIGHT, WATER_LIGHT, (180, 230, 240)]))


@icon('tile_stone', lift=FLAT * 0.6)
def _(c, name):
    lawn(c)
    for x, y, r in ((-0.30, 0.30, 0.42), (0.42, 0.20, 0.32), (0.06, -0.38, 0.34), (-0.62, -0.40, 0.20), (0.66, -0.52, 0.18)):
        boulder(c, x, y, r)


@icon('scene_lighthouse')
def _(c, name):
    slab(c, WATER, WATER_DARK)
    for _ in range(26):
        c.box((R.uniform(-0.85, 0.85), R.uniform(-0.9, 0.9), 0.0), (R.uniform(0.12, 0.30), 0.035, 0.012), WATER_LIGHT)
    c.ball((0, 0.05, -0.10), (0.84, 0.80, 0.30), SAND, 0.05, 3)
    for x, y, r in ((-0.62, -0.30, 0.16), (0.62, 0.10, 0.14), (0.20, -0.66, 0.12)):
        boulder(c, x, y, r)
    model('q_lighthouse', (0, 0.05, 0.16), 1.3, 2.5, roof=(214, 76, 62), shutter=(60, 142, 130))


@icon('scene_grove')
def _(c, name):
    lawn(c)
    for x, y, h, w in ((-0.50, 0.50, 1.45, 0.46), (0.48, 0.52, 1.25, 0.42), (-0.62, -0.42, 0.95, 0.34)):
        tree(c, x, y, h, w, (PINK_DARK, PINK, PINK_LIGHT))
    model('q_silkarch', (0.34, -0.36, 0), 1.0, 1.25, roof=(134, 112, 196), shutter=(244, 184, 66))


@icon('scene_cliff')
def _(c, name):
    lawn(c)
    crag(c, -0.24, 0.40, 1.75, 0.80, 0.8)
    crag(c, 0.60, 0.42, 1.10, 0.48, 2.6)
    model('h_mine', (0.10, -0.34, 0), 1.05, 1.2, roof=(206, 104, 62), shutter=(120, 140, 160))


@icon('scene_castle')
def _(c, name):
    ICONS['card_castle'][0](c, 'card_castle')


# ===== ของในคลัง ไม่มีแผ่นพื้น ภาพจัตุรัส ขยายให้เต็มกรอบเอง
@icon('wood', thing=True)
def _(c, name):
    for x, z in ((-0.36, 0.33), (0.36, 0.33), (0, 0.94)):
        a, b = (x, -0.85, z), (x, 0.85, z)
        c.rod(a, b, 0.34, WOOD_DARK, sides=18)
        for r, y, color in ((0.31, -0.87, (240, 200, 140)), (0.21, -0.885, (206, 150, 92)), (0.13, -0.90, (240, 200, 140)), (0.05, -0.915, (176, 118, 70))):
            c.rod((x, y, z), (x, y + 0.05, z), r, color, sides=18)


@icon('stone', thing=True)
def _(c, name):
    for x, y, z, w, d, h, t in ((-0.40, 0.05, 0, 0.92, 0.74, 0.56, 0.05), (0.50, 0.0, 0, 0.74, 0.70, 0.50, -0.08), (0.02, 0.05, 0.56, 0.86, 0.66, 0.50, 0.12)):
        c.box((x, y, z), (w, d, h), R.choice([(170, 176, 188), (152, 158, 172)]), t, top=(206, 210, 218))


@icon('wheat', thing=True)
def _(c, name):
    for i in range(23):
        a, r = i * 2.39996, 0.30 * math.sqrt(i / 22)
        x, y = r * math.cos(a), r * math.sin(a)
        top = (x * 2.6, y * 2.6, 1.25 + R.uniform(-0.12, 0.12))
        c.rod((x * 1.6, y * 1.6, -0.25), (x * 0.55, y * 0.55, 0.45), 0.030, STRAW_DARK, sides=5)
        c.rod((x * 0.55, y * 0.55, 0.45), top, 0.030, STRAW, sides=5)
        for k in range(5):
            c.ball((top[0] * (1 + k * 0.06), top[1] * (1 + k * 0.06), top[2] - 0.12 + k * 0.10), (0.075, 0.075, 0.085), R.choice([STRAW, STRAW_LIGHT]), detail=1)
    c.cone((0, 0, 0.36), 0.25, 0.25, 0.18, RED, 14)


@icon('meat', thing=True)
def _(c, name):
    c.moves.append(Matrix.Rotation(math.radians(45), 4, 'Z') @ Matrix.Rotation(math.radians(48), 4, 'Y'))
    c.ball((0, 0, 0), (0.60, 0.54, 0.74), (196, 96, 58), 0.04, 4)
    c.cone((0, 0, 0.45), 0.36, 0.12, 0.62, (196, 96, 58))
    c.rod((0, 0, 0.9), (0, 0, 1.45), 0.10, CREAM)
    for x in (-0.11, 0.11):
        c.ball((x, 0, 1.50), 0.15, CREAM)
    c.ball((0.10, -0.40, 0.02), (0.34, 0.20, 0.42), (236, 148, 104), detail=3)
    c.moves.pop()


@icon('fish', thing=True)
def _(c, name):
    c.moves.append(Matrix.Rotation(math.radians(38), 4, 'Z') @ Matrix.Rotation(math.radians(-18), 4, 'Y'))
    # ตัวปลาสีฟ้าเงิน ท้องสีครีม ครีบสีปะการังอ่อน
    c.ball((0.0, 0.0, 0.24), (0.94, 0.34, 0.44), (92, 152, 184), 0.02, 4)
    c.ball((0.04, -0.04, 0.04), (0.76, 0.28, 0.24), (222, 232, 234), 0.01, 3)
    # หางปลาแผ่สวย
    c.wall([(0.72, 0.24), (1.28, 0.62), (1.14, 0.24), (1.28, -0.14)], 0.08, (72, 128, 162))
    # ครีบหลังและครีบอก
    c.wall([(-0.18, 0.56), (0.28, 0.80), (0.48, 0.50)], 0.07, (204, 118, 92))
    c.wall([(-0.24, 0.08), (0.04, -0.16), (0.12, 0.08)], 0.06, (204, 118, 92))
    # ตาปลา
    for y in (-0.24, 0.24):
        c.ball((-0.56, y, 0.32), (0.10, 0.06, 0.10), WHITE, detail=2)
        c.ball((-0.59, y * 1.12, 0.33), (0.055, 0.04, 0.055), (34, 38, 46), detail=2)
    c.moves.pop()


@icon('fruit', thing=True)
def _(c, name):
    # แอปเปิลแดงฉ่ำ + ลูกแพร์ทองเล็กข้างๆ พร้อมก้านไม้และใบไม้เขียวสด
    c.ball((-0.12, -0.06, 0.44), (0.58, 0.56, 0.52), (210, 74, 62), 0.02, 4)
    c.ball((-0.34, -0.34, 0.58), (0.20, 0.18, 0.18), (242, 134, 96), detail=2)
    c.rod((-0.12, -0.06, 0.88), (-0.02, 0.02, 1.24), 0.055, WOOD_DARK, 0.04)
    c.ball((0.18, -0.08, 1.06), (0.34, 0.16, 0.09), LEAF, detail=2, turn=math.radians(22))
    # ลูกแพร์ทองเอียงซบด้านขวา
    c.ball((0.46, 0.16, 0.34), (0.34, 0.34, 0.32), (236, 184, 72), 0.02, 3)
    c.ball((0.48, 0.16, 0.62), (0.22, 0.22, 0.28), (244, 202, 92), 0.02, 3)
    c.rod((0.48, 0.16, 0.84), (0.54, 0.20, 1.06), 0.04, WOOD_DARK, 0.03)


@icon('bread', thing=True)
def _(c, name):
    c.ball((0, 0, 0.30), (0.98, 0.58, 0.46), (218, 138, 62), 0.03, 4)
    for x in (-0.52, 0.0, 0.52):
        k = math.sqrt(1 - (x / 0.98) ** 2)
        cut = [(i / 14 - 0.5) * 1.7 for i in range(15)]
        c.stroke([(x + t * 0.10, 0.52 * k * math.sin(t), 0.28 + 0.44 * k * math.cos(t)) for t in cut], 0.075, (252, 220, 160))


@icon('wool', thing=True)
def _(c, name):
    for i in range(46):
        z = 1 - 2 * (i + 0.5) / 46
        a, r = i * 2.39996, math.sqrt(1 - z * z)
        c.ball((r * math.cos(a) * 0.66, r * math.sin(a) * 0.60, z * 0.52), R.uniform(0.22, 0.29), mixed((226, 214, 196), (255, 252, 244), 0.5 + z * 0.5))


@icon('pelt', thing=True)
def _(c, name):
    # ผืนหนังขนกางออก มีขาสี่ข้างกับหาง ขอบเป็นปุยขน หลังสีเข้ม
    dark, mid, pale = (104, 72, 50), (166, 122, 82), (240, 222, 190)
    half = [(0.0, 1.62), (0.20, 1.58), (0.30, 1.36), (0.44, 1.26), (0.92, 1.42), (1.00, 1.18), (0.62, 0.92), (0.54, 0.62), (0.64, 0.36), (0.98, 0.10), (0.82, -0.12), (0.40, 0.04), (0.16, -0.02), (0.11, -0.42), (0.0, -0.56)]
    edge = half + [(-x, z) for x, z in reversed(half[1:-1])]
    c.wall(edge[::-1], 0.10, mid)
    for k in range(len(edge)):
        (x0, z0), (x1, z1) = edge[k], edge[(k + 1) % len(edge)]
        many = max(int(math.dist((x0, z0), (x1, z1)) / 0.085), 1)
        for i in range(many):
            t = i / many
            c.ball((x0 + (x1 - x0) * t, 0.0, z0 + (z1 - z0) * t), (0.085, 0.10, 0.085), pale, detail=2)
    c.ball((0, -0.04, 0.58), (0.24, 0.05, 0.92), dark, 0.03, 4)
    for x, z in ((0.30, 0.95), (0.34, 0.45), (0.62, 1.20), (0.66, 0.12), (0.30, 0.18)):
        for side in (-1, 1):
            c.rod((side * x, -0.09, z + 0.07), (side * (x + 0.03), -0.09, z - 0.07), 0.022, dark, sides=6)


@icon('cloth', thing=True)
def _(c, name):
    for i, color in enumerate(((66, 112, 176), (246, 232, 204), (206, 76, 70))):
        for k in range(2):
            c.box((0, 0, i * 0.30 + k * 0.14), (1.30 - i * 0.04, 0.96, 0.13), color)
        c.rod((-0.65 + i * 0.02, -0.46, i * 0.30 + 0.135), (0.65 - i * 0.02, -0.46, i * 0.30 + 0.135), 0.135, color)
    c.rod((-0.56, 0, 1.12), (0.56, 0, 1.12), 0.21, (248, 190, 70), sides=18)
    for x in (-0.60, 0.565):
        c.rod((x, 0, 1.12), (x + 0.035, 0, 1.12), 0.13, (206, 140, 40), sides=18)


@icon('ale', thing=True, turn=18)
def _(c, name):
    c.cone((0, 0, 0), 0.56, 0.50, 1.10, (190, 122, 66), 20)
    for i in range(14):
        a = math.tau * i / 14
        c.rod((0.56 * math.cos(a), 0.56 * math.sin(a), 0.03), (0.505 * math.cos(a), 0.505 * math.sin(a), 1.07), 0.028, (138, 84, 48), sides=5)
    for z, r in ((0.18, 0.575), (0.82, 0.54)):
        c.cone((0, 0, z), r, r - 0.008, 0.13, STEEL, 20)
    c.rod((0.50, 0, 0.88), (0.90, 0, 0.84), 0.085, (164, 102, 56))
    c.rod((0.90, 0, 0.84), (0.90, 0, 0.34), 0.085, (164, 102, 56))
    c.rod((0.90, 0, 0.34), (0.54, 0, 0.26), 0.085, (164, 102, 56))
    for p in ((0.90, 0, 0.84), (0.90, 0, 0.34)):
        c.ball(p, 0.095, (164, 102, 56))
    for i in range(20):
        a, r = i * 2.39996, 0.42 * math.sqrt(i / 19)
        c.ball((r * math.cos(a), r * math.sin(a), 1.14 + 0.10 * (1 - r / 0.42)), R.uniform(0.15, 0.21), (255, 250, 236))
    c.ball((-0.12, -0.52, 0.98), (0.13, 0.08, 0.20), (255, 250, 236))


@icon('ore', thing=True)
def _(c, name):
    c.ball((0, 0, 0.30), (0.86, 0.74, 0.62), (104, 108, 124), 0.18, 2, 0.12, False)
    c.ball((0.62, -0.44, 0.10), (0.34, 0.30, 0.26), (92, 96, 112), 0.16, 1, 0.12, False)
    for i in range(12):
        a, z = -0.80 + R.uniform(-1.3, 1.3), R.uniform(-0.1, 0.9)
        r = math.sqrt(max(0.0, 1 - z * z))
        p = Vector((r * math.cos(a) * 0.80, r * math.sin(a) * 0.68, 0.30 + z * 0.58))
        c.ball(p, (0.15, 0.15, 0.14), R.choice([(248, 150, 62), (255, 192, 96), (220, 112, 50)]), 0.2, 1, 0.1, False)


@icon('tools', thing=True)
def _(c, name):
    m = Matrix.Rotation(math.radians(45), 4, 'Z')
    c.moves.append(m @ Matrix.Translation((0, 0, 0.75)) @ Matrix.Rotation(math.radians(40), 4, 'Y') @ Matrix.Translation((0, -0.08, -0.75)))
    c.rod((0, 0, -0.10), (0, 0, 1.30), 0.075, WOOD)
    c.box((0.02, 0, 1.16), (0.74, 0.26, 0.28), STEEL)
    c.moves.pop()
    c.moves.append(m @ Matrix.Translation((0, 0, 0.75)) @ Matrix.Rotation(math.radians(-40), 4, 'Y') @ Matrix.Translation((0, 0.10, -0.75)))
    c.rod((0, 0, -0.10), (0, 0, 0.42), 0.085, RED)
    c.wall([(-0.07, 0.40), (0.07, 0.40), (0.09, 1.16), (0.24, 1.30), (0.24, 1.58), (0.11, 1.52), (0.11, 1.40), (-0.11, 1.40), (-0.11, 1.52), (-0.24, 1.58), (-0.24, 1.30), (-0.09, 1.16)], 0.12, STEEL)
    c.moves.pop()


@icon('water', thing=True, turn=16)
def _(c, name):
    """ถังเปล่ากับหยดน้ำ: น้ำใช้ในบ้าน"""
    c.moves.append(Matrix.Rotation(math.radians(-7), 4, 'Y'))
    c.cone((0, 0, 0), 0.46, 0.60, 0.86, WOOD, 20, top=(58, 38, 30))
    for i in range(18):
        a = math.tau * i / 18
        c.rod((0.44 * math.cos(a), 0.44 * math.sin(a), 0.02), (0.575 * math.cos(a), 0.575 * math.sin(a), 0.90), 0.108, R.choice([WOOD, (184, 122, 76), (148, 94, 56)]), sides=8)
    for z, r in ((0.14, 0.592), (0.60, 0.664)):
        c.cone((0, 0, z), r, r + 0.012, 0.11, STEEL, 24)
    c.cone((0, 0, 0.885), 0.50, 0.50, 0.02, (58, 38, 30), 20)
    # หูถังพับลงข้างหน้า
    last = None
    for i in range(13):
        t = math.pi * i / 12
        p = (0.70 * math.cos(t), -0.62 * math.sin(t), 0.84 - 0.30 * math.sin(t))
        if last:
            c.rod(last, p, 0.040, (92, 98, 112), sides=6)
        last = p
    c.moves.pop()
    # หยดน้ำ: ก้อนกลมต่อปลายแหลม
    c.ball((0.10, 0, 1.50), (0.44, 0.44, 0.44), WATER_LIGHT, detail=4)
    c.cone((0.10, 0, 1.68), 0.402, 0.02, 0.74, WATER_LIGHT, 28)
    c.ball((0.24, -0.36, 1.60), (0.12, 0.06, 0.18), (226, 248, 252), detail=3, turn=0.45)


@icon('coin', thing=True)
def _(c, name):
    for i in range(4):
        x, y = R.uniform(-0.05, 0.05), R.uniform(-0.05, 0.05)
        c.cone((x - 0.22, y + 0.18, i * 0.17), 0.60, 0.60, 0.15, R.choice([(244, 180, 48), (232, 164, 40)]), 26, top=(255, 214, 92))
    for i in range(2):
        c.cone((0.44, -0.44, i * 0.17), 0.52, 0.52, 0.15, (240, 174, 44), 26, top=(255, 214, 92))
    for x, y, z, r in ((-0.22, 0.18, 0.67, 0.42), (0.44, -0.44, 0.33, 0.36)):
        c.cone((x, y, z), r, r, 0.03, (240, 176, 50), 26, top=(255, 224, 120))


def person(c, x, y, coat, hat, skin=(248, 210, 176), size=1.0, hair=(134, 92, 62), nod=0.0, turn=0.0, long=False):
    """คนตัวเล็กไหล่มน หน้ากลม หมวกปีกอ่อน ไม่มีเหลี่ยม"""
    c.moves.append(Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(45 + turn), 4, 'Z') @ Matrix.Scale(size, 4))
    c.lathe([(0.0, 0.0), (0.30, 0.0), (0.37, 0.04), (0.385, 0.14), (0.36, 0.30), (0.31, 0.45), (0.23, 0.57), (0.12, 0.64), (0.0, 0.65)], coat)
    for s in (-1, 1):
        c.rod((s * 0.22, -0.03, 0.50), (s * 0.33, -0.10, 0.22), 0.095, mixed(coat, (60, 40, 50), 0.12), 0.085)
        c.ball((s * 0.22, -0.03, 0.50), 0.098, mixed(coat, (60, 40, 50), 0.12))
        c.ball((s * 0.335, -0.115, 0.18), 0.085, skin)
    # ผ้าพันคอ
    c.ball((0, -0.01, 0.60), (0.215, 0.205, 0.085), mixed(hat, (255, 250, 236), 0.45), detail=3)
    c.moves.append(c.moves[-1] @ Matrix.Translation((0, 0, 0.62)) @ Matrix.Rotation(math.radians(nod), 4, 'Y'))
    c.ball((0, 0, 0.34), (0.355, 0.33, 0.325), skin, detail=4)
    c.ball((0, 0.075, 0.40), (0.375, 0.315, 0.335), hair, detail=4)
    for s in (-1, 1):
        # ปอยผมข้างแก้ม แล้วตาและแก้ม
        c.ball((s * 0.31, -0.06, 0.29 if long else 0.36), (0.085, 0.13, 0.22 if long else 0.13), hair, detail=3)
        c.ball((s * 0.125, -0.305, 0.325), (0.040, 0.030, 0.056), (74, 50, 46), detail=3)
        c.ball((s * 0.213, -0.262, 0.235), (0.066, 0.030, 0.042), (244, 164, 146), detail=3)
    for i in range(17):
        a = (i / 16 - 0.5) * 1.9
        c.ball((0.066 * math.sin(a), -0.318, 0.235 - 0.045 * math.cos(a)), 0.010, (158, 92, 80))
    lean = Matrix.Translation((0, 0.07, 0.50)) @ Matrix.Rotation(math.radians(-15), 4, 'X') @ Matrix.Scale(0.94, 4)
    c.lathe([(0.20, -0.02), (0.42, -0.045), (0.525, -0.085), (0.545, -0.075), (0.50, -0.035), (0.38, 0.02), (0.315, 0.05), (0.30, 0.13), (0.265, 0.22), (0.18, 0.285), (0.08, 0.305), (0.0, 0.308)], hat, lean)
    c.lathe([(0.326, 0.035), (0.332, 0.05), (0.324, 0.10), (0.309, 0.115)], mixed(coat, (255, 246, 230), 0.25), lean)
    c.moves.pop()
    c.moves.pop()


@icon('people', thing=True, tilt=13.0)
def _(c, name):
    person(c, 0.31, 0.37, (92, 144, 192), (210, 160, 98), hair=(226, 178, 104), nod=-6, turn=14, long=True, size=0.95)
    person(c, -0.33, -0.33, (212, 98, 82), (244, 208, 120), nod=5, turn=-10)


@icon('card_demolish', thing=True)
def _(c, name):
    c.box((-0.38, 0, 0), (0.80, 0.86, 0.48), (252, 250, 244))
    c.box((0.40, 0, 0), (0.78, 0.88, 0.50), (240, 112, 120))
    c.box((0.02, 0, -0.005), (0.24, 0.90, 0.52), (72, 132, 196))


@icon('card_take_down', thing=True)
def _(c, name):
    """ค้อนไขว้กับยางลบ: การ์ดรื้อถอนในสมุดก่อสร้าง"""
    m = Matrix.Rotation(math.radians(45), 4, 'Z')
    c.moves.append(m @ Matrix.Translation((-0.42, 0, 0.75)) @ Matrix.Rotation(math.radians(-24), 4, 'Y') @ Matrix.Translation((0, 0, -0.75)))
    c.rod((0, 0, -0.16), (0, 0, 1.30), 0.085, WOOD)
    c.box((-0.02, 0, 1.14), (0.74, 0.28, 0.30), STEEL)
    c.moves.pop()
    c.moves.append(m @ Matrix.Translation((0.66, 0, 0.52)) @ Matrix.Rotation(math.radians(-38), 4, 'Y'))
    c.box((-0.25, 0, -0.17), (0.44, 0.36, 0.34), (240, 112, 120))
    c.box((0.02, 0, -0.18), (0.12, 0.38, 0.36), (72, 132, 196))
    c.box((0.26, 0, -0.17), (0.38, 0.36, 0.34), (252, 250, 244))
    c.moves.pop()


# ===== หน้าตาอารมณ์ และฤดู
FACE = Matrix.Rotation(math.radians(45), 4, 'Z')
MOODS = [(232, 92, 78), (244, 146, 74), (250, 200, 76), (184, 214, 82), (112, 202, 96)]


@icon(*(f'mood_{i}' for i in range(5)), thing=True, tilt=8)
def _(c, name):
    level = int(name[-1])
    c.moves.append(FACE)
    c.ball((0, 0, 0), (1.0, 0.62, 1.0), MOODS[level], detail=4)
    ink = (64, 40, 36)
    on = lambda x, z: -0.62 * math.sqrt(max(0.0, 1 - x * x - z * z))
    for s in (-1, 1):
        x, z = s * 0.36, 0.20
        if level == 4:
            arc = [(x + 0.17 * math.cos(i / 10 * math.pi), z - 0.02 + 0.17 * math.sin(i / 10 * math.pi)) for i in range(11)]
            c.stroke([(a, on(a, b), b) for a, b in arc], 0.05, ink)
        else:
            c.ball((x, on(x, z), z), (0.105, 0.05, 0.16), ink, detail=3)
        if level < 2:
            brow = [(x + i * 0.18, 0.52 + 0.02 * (1 - i * i) - i * s * (0.13 if level == 0 else 0.07)) for i in (-1, -0.5, 0, 0.5, 1)]
            c.stroke([(a, on(a, b), b) for a, b in brow], 0.045, ink)
        c.ball((s * 0.62, on(0.62, -0.16) + 0.02, -0.16), (0.15, 0.06, 0.10), mixed(MOODS[level], (240, 60, 70), 0.42), detail=3)
    bend = (-0.30, -0.16, 0.0, 0.20, 0.32)[level]
    if level == 4:
        # ปากอ้ายิ้มกว้าง ไล่ทีละแถวตามผิวโค้งของหน้า
        for i in range(12):
            b = -0.20 - i * 0.032
            wide = 0.40 * math.sqrt(max(0.0, 1 - (i / 11.6) ** 2))
            c.stroke([(k * wide / 4, on(k * wide / 4, b), b) for k in range(-4, 5)], 0.055, (140, 44, 48))
    else:
        lips = [(a * 0.06, -0.42 + bend * ((a / 6) ** 2 - 0.5)) for a in range(-6, 7)]
        c.stroke([(a, on(a, b), b) for a, b in lips], 0.05, ink)
    c.moves.pop()


def petal(c, turn, long, wide, color, thick=0.12, start=0.0):
    c.moves.append(FACE @ Matrix.Rotation(turn, 4, 'Y') @ Matrix.Translation((0, 0, start + long / 2)))
    c.ball((0, 0, 0), (wide / 2, thick, long / 2), color, detail=3)
    c.moves.pop()


@icon('season_0', thing=True, tilt=8)
def _(c, name):
    for i in range(5):
        petal(c, math.tau * i / 5, 0.92, 0.76, PINK_LIGHT if i % 2 else (250, 148, 172), 0.14, 0.05)
    c.moves.append(FACE)
    c.ball((0, -0.12, 0), (0.28, 0.16, 0.28), GOLD, detail=3)
    c.moves.pop()


@icon('season_1', thing=True, tilt=8)
def _(c, name):
    for i in range(12):
        c.moves.append(FACE @ Matrix.Rotation(math.tau * i / 12, 4, 'Y'))
        c.wall([(-0.15, 0.66), (0.15, 0.66), (0, 1.02 if i % 2 else 1.14)], 0.16, (250, 158, 50))
        c.moves.pop()
    c.moves.append(FACE)
    c.ball((0, -0.02, 0), (0.62, 0.30, 0.62), (255, 210, 70), detail=4)
    c.moves.pop()


@icon('season_2', thing=True, tilt=8)
def _(c, name):
    # ใบเมเปิล: ครึ่งขวา แล้วสะท้อนเป็นครึ่งซ้าย
    half = [(0, 1.05), (0.15, 0.70), (0.33, 0.80), (0.30, 0.42), (0.66, 0.60), (0.72, 0.42), (1.0, 0.36), (0.78, 0.06), (0.88, -0.08), (0.40, -0.32), (0.42, -0.50), (0.08, -0.40)]
    c.moves.append(FACE @ Matrix.Rotation(math.radians(12), 4, 'Y'))
    c.wall((half + [(-x, z) for x, z in half[:0:-1]])[::-1], 0.18, (236, 112, 52))
    c.rod((0, 0, -0.36), (0.05, 0, -0.95), 0.045, (150, 72, 40))
    for x, z in ((0, 0.72), (0.58, 0.32), (-0.58, 0.32)):
        c.rod((0, -0.10, -0.30), (x, -0.10, z), 0.022, (188, 78, 40), sides=6)
    c.moves.pop()


@icon('season_3', thing=True, tilt=8)
def _(c, name):
    for i in range(6):
        c.moves.append(FACE @ Matrix.Rotation(math.tau * i / 6, 4, 'Y'))
        c.rod((0, 0, 0), (0, 0, 1.0), 0.085, (134, 200, 240))
        c.ball((0, 0, 1.0), 0.10, (134, 200, 240))
        for s in (-1, 1):
            for z, k in ((0.42, 0.24), (0.70, 0.20)):
                c.rod((0, 0, z), (s * k, 0, z + k * 0.9), 0.062, (166, 220, 250))
        c.moves.pop()
    c.moves.append(FACE)
    c.ball((0, 0, 0), (0.20, 0.14, 0.20), (226, 244, 255), detail=3)
    c.moves.pop()


# ---------- ถ่าย ----------
# ===== ตราของแต่ละโหมด (T095)
@icon('mode_view', wide=2.98)
def _(c, name):
    """กล้องส่องทางบนเนินดอกไม้: ชมเมือง"""
    lawn(c, lambda x, y: math.hypot(x, y) > 0.42)
    for x, y, color in ((-0.70, -0.40, PINK), (-0.52, -0.70, GOLD), (0.66, 0.62, WHITE), (0.74, -0.62, PINK_LIGHT), (-0.74, 0.60, GOLD), (0.30, -0.80, WHITE)):
        flower(c, x, y, 0.13, color, 0.075)
    top = (0, 0, 1.02)
    for i in range(3):
        a = math.tau * i / 3 + 0.5
        c.rod((0.52 * math.cos(a), 0.52 * math.sin(a), 0), top, 0.055, WOOD, 0.045)
    c.ball(top, 0.12, WOOD_DARK)
    way = Vector((0.62, 0.42, 0.42)).normalized()
    at = Vector(top) + Vector((0, 0, 0.13))
    for a, b, r, r1, color in ((-0.70, -0.60, 0.12, 0.12, GOLD), (-0.60, -0.14, 0.095, 0.105, (54, 92, 150)), (-0.14, -0.04, 0.145, 0.145, GOLD),
                               (-0.04, 0.52, 0.135, 0.165, (64, 110, 176)), (0.52, 0.66, 0.205, 0.215, GOLD)):
        c.rod(at + way * a, at + way * b, r, color, r1, 20)


@icon('mode_build', wide=3.1)
def _(c, name):
    """บ้านกับค้อนใหญ่: สร้างเมือง"""
    lawn(c, lambda x, y: max(abs(x), abs(y)) > 0.72, 300)
    model('h_townhouse', (-0.12, 0.20, 0), 1.34, 1.95, roof=(206, 92, 66), shutter=(60, 142, 130))
    c.moves.append(Matrix.Translation((0.52, -0.62, 0.02)) @ Matrix.Rotation(math.radians(45), 4, 'Z') @ Matrix.Rotation(math.radians(24), 4, 'Y'))
    c.rod((0, 0, 0), (0, 0, 1.06), 0.075, WOOD, 0.065)
    c.box((0, 0, 0.94), (0.66, 0.30, 0.31), STEEL)
    c.box((0.31, 0, 0.92), (0.10, 0.35, 0.35), (206, 214, 226))
    c.moves.pop()


@icon('mode_adventure', wide=2.98)
def _(c, name):
    """ดาบปักยอดผา: ผจญภัย"""
    lawn(c, lambda x, y: math.hypot(x, y) > 0.62, 300)
    crag(c, 0.02, 0.10, 0.82, 0.66, 3.0)
    boulder(c, -0.62, -0.48, 0.20)
    boulder(c, 0.66, -0.40, 0.16)
    c.moves.append(Matrix.Translation((0.06, 0.0, 0.62)) @ Matrix.Rotation(math.radians(45), 4, 'Z') @ Matrix.Rotation(math.radians(8), 4, 'Y'))
    c.wall([(-0.10, 0.0), (0.10, 0.0), (0.115, 0.92), (-0.115, 0.92)], 0.075, (214, 224, 236))
    c.wall([(-0.022, 0.0), (0.022, 0.0), (0.022, 0.92), (-0.022, 0.92)], 0.10, (166, 180, 200))
    c.box((0, 0, 0.90), (0.62, 0.15, 0.115), GOLD)
    for s in (-1, 1):
        c.ball((s * 0.32, 0, 0.955), 0.085, GOLD)
    c.rod((0, 0, 1.0), (0, 0, 1.30), 0.062, RED)
    c.ball((0, 0, 1.36), 0.105, GOLD)
    c.moves.pop()


@icon('mode_talk', wide=3.1)
def _(c, name):
    """สองคนคุยกัน มีป้ายคำพูด: พูดคุย"""
    lawn(c, lambda x, y: abs(x + y) > 0.36, 320)
    person(c, 0.40, 0.40, (92, 144, 192), (210, 160, 98), size=0.86, hair=(226, 178, 104), turn=24, long=True)
    person(c, -0.40, -0.40, (212, 98, 82), (244, 208, 120), size=0.86, turn=-24)
    c.moves.append(Matrix.Translation((0.0, 0.0, 1.42)) @ Matrix.Rotation(math.radians(45), 4, 'Z'))
    shape = []
    for x, z, start in ((0.44, 0.60, 0), (-0.44, 0.60, 90), (-0.44, 0.22, 180), (0.44, 0.22, 270)):
        shape += [(x + 0.17 * math.cos(math.radians(start + 15 * i)), z + 0.17 * math.sin(math.radians(start + 15 * i))) for i in range(7)]
    c.wall(shape, 0.12, WHITE)
    c.wall([(-0.20, 0.10), (0.08, 0.10), (-0.22, -0.20)], 0.12, WHITE)
    for i in range(3):
        c.ball((-0.30 + i * 0.30, -0.075, 0.41), (0.082, 0.04, 0.082), ((72, 132, 196), GOLD, RED)[i], detail=3)
    c.moves.pop()


@icon('mode_care', wide=2.98)
def _(c, name):
    """สมุดบัญชีกับกองเหรียญหน้าศาลา: ดูแลเมือง"""
    slab(c, WOOD_LIGHT, WOOD_DARK)
    for i in range(5):
        c.box((-0.80 + i * 0.40, 0, 0.0), (0.385, 1.98, 0.02), R.choice([(206, 154, 100), (196, 142, 90), (214, 164, 110)]))
    c.moves.append(Matrix.Translation((-0.14, 0.22, 0.02)) @ Matrix.Rotation(math.radians(45), 4, 'Z') @ Matrix.Rotation(math.radians(38), 4, 'X') @ Matrix.Scale(1.12, 4))
    c.box((0, 0.0, 0.0), (1.42, 1.02, 0.10), (44, 104, 150))
    for s in (-1, 1):
        c.box((s * 0.335, 0.0, 0.09), (0.64, 0.92, 0.09), CREAM)
        for k in range(4):
            c.box((s * 0.335, 0.28 - k * 0.19, 0.175), (0.44 if k else 0.28, 0.055, 0.012), ((206, 84, 70), (120, 130, 150), (120, 130, 150), (86, 160, 86))[k])
    c.moves.pop()
    for x, y, n in ((0.56, -0.44, 4), (0.12, -0.70, 2), (0.74, 0.04, 1)):
        for i in range(n):
            c.cone((x + R.uniform(-0.02, 0.02), y + R.uniform(-0.02, 0.02), 0.02 + i * 0.12), 0.25, 0.25, 0.105, R.choice([(244, 180, 48), (232, 164, 40)]), 22, top=(255, 214, 92))
    c.rod((-0.78, -0.30, 0.10), (-0.36, -0.78, 0.10), 0.05, (206, 84, 70), 0.04)


def stage():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device, scene.cycles.samples, scene.cycles.use_denoising = 'CPU', 40, True
    scene.cycles.max_bounces, scene.cycles.diffuse_bounces = 3, 2
    scene.render.threads_mode, scene.render.threads = 'FIXED', max(1, (os.cpu_count() or 4) - 1)
    scene.render.film_transparent = True
    scene.render.resolution_x, scene.render.resolution_y = WIDE * ZOOM, HIGH * ZOOM
    scene.render.image_settings.file_format, scene.render.image_settings.color_mode, scene.render.image_settings.color_depth = 'PNG', 'RGBA', '16'
    scene.view_settings.view_transform = 'Standard'
    camera = bpy.data.objects.new('camera', bpy.data.cameras.new('camera'))
    camera.data.type = 'ORTHO'
    scene.collection.objects.link(camera)
    scene.camera = camera
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN'))
    sun.data.energy, sun.data.angle, sun.data.color = 3.7, 0.10, (1.0, 0.95, 0.86)
    sun.rotation_euler = Vector((-0.62, -0.95, 1.55)).to_track_quat('Z', 'Y').to_euler()
    scene.collection.objects.link(sun)
    world = bpy.data.worlds.new('sky')
    world.use_nodes = True
    world.node_tree.nodes['Background'].inputs[0].default_value = (0.62, 0.74, 1.0, 1)
    world.node_tree.nodes['Background'].inputs[1].default_value = 0.72
    scene.world = world


def aim(wide=3.30, lift=0.0, tilt=33.0):
    """wide คือกี่หน่วยเต็มความกว้างภาพ กลางแผ่นพื้นอยู่ใต้กลางวงกลมเล็กน้อย"""
    camera = bpy.context.scene.camera
    way = Vector((math.cos(math.radians(tilt)) / math.sqrt(2), -math.cos(math.radians(tilt)) / math.sqrt(2), math.sin(math.radians(tilt))))
    camera.rotation_euler = way.to_track_quat('Z', 'Y').to_euler()
    camera.data.ortho_scale = wide * HIGH / WIDE
    up = camera.rotation_euler.to_matrix() @ Vector((0, 1, 0))
    camera.location = way * 20 + up * (wide * (0.5 * HIGH / WIDE - 0.385) + lift)


def aim_at(things, turn=0.0, tilt=33.0):
    """ภาพจัตุรัส ของเต็มกรอบพอดี"""
    camera, scene = bpy.context.scene.camera, bpy.context.scene
    around = math.radians(-45 + turn)
    way = Vector((math.cos(math.radians(tilt)) * math.cos(around), math.cos(math.radians(tilt)) * math.sin(around), math.sin(math.radians(tilt))))
    camera.rotation_euler = way.to_track_quat('Z', 'Y').to_euler()
    back = camera.rotation_euler.to_matrix().transposed()
    seen = [back @ (o.matrix_world @ v.co) for o in things for v in o.data.vertices]
    low = Vector(min(p[i] for p in seen) for i in range(3))
    top = Vector(max(p[i] for p in seen) for i in range(3))
    camera.data.ortho_scale = max(top.x - low.x, top.y - low.y) * 1.07
    middle = (low + top) / 2
    camera.location = back.transposed() @ Vector((middle.x, middle.y, middle.z + 20))


def layer(kind):
    """วัสดุทับทั้งฉาก: normal ทิศผิว depth ความลึก ใช้หาเส้นขอบ"""
    paint = bpy.data.materials.get(kind)
    if paint is None:
        paint = bpy.data.materials.new(kind)
        paint.use_nodes = True
        nodes, links = paint.node_tree.nodes, paint.node_tree.links
        nodes.clear()
        glow, out = nodes.new('ShaderNodeEmission'), nodes.new('ShaderNodeOutputMaterial')
        links.new(glow.outputs[0], out.inputs[0])
        if kind == 'normal':
            where, half = nodes.new('ShaderNodeNewGeometry'), nodes.new('ShaderNodeVectorMath')
            half.operation = 'MULTIPLY_ADD'
            half.inputs[1].default_value, half.inputs[2].default_value = (0.5,) * 3, (0.5,) * 3
            links.new(where.outputs['Normal'], half.inputs[0])
            links.new(half.outputs[0], glow.inputs[0])
        else:
            far, span = nodes.new('ShaderNodeCameraData'), nodes.new('ShaderNodeMapRange')
            span.inputs[1].default_value, span.inputs[2].default_value = 14.0, 26.0
            links.new(far.outputs['View Z Depth'], span.inputs[0])
            links.new(span.outputs[0], glow.inputs[0])
    return paint


def shoot(kind=None):
    scene = bpy.context.scene
    path = os.path.join(tempfile.gettempdir(), f'icon_{os.getpid()}.png')
    scene.view_layers[0].material_override = layer(kind) if kind else None
    scene.cycles.samples, scene.cycles.use_denoising = (4, False) if kind else (40, True)
    scene.view_settings.view_transform = 'Raw' if kind else 'Standard'
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    picture = bpy.data.images.load(path)
    picture.colorspace_settings.name = 'Non-Color'
    a = np.empty(len(picture.pixels), np.float32)
    picture.pixels.foreach_get(a)
    bpy.data.images.remove(picture)
    os.remove(path)
    return a.reshape(scene.render.resolution_y, scene.render.resolution_x, 4)[::-1]


def smooth(a, r):
    """เบลอแบบละเอียด ไม่ปัดเป็นขั้นเหมือนภาพ 8 บิต"""
    reach = int(r * 3) + 1
    k = np.exp(-0.5 * (np.arange(-reach, reach + 1) / r) ** 2).astype(np.float32)
    for axis in (0, 1):
        a = sum(np.roll(a, i - reach, axis) * w for i, w in enumerate(k / k.sum()))
    return a


def slope(a):
    """เปลี่ยนเร็วแค่ไหนรอบจุดนั้น เป็นค่าต่อเนื่อง เส้นที่ได้จึงไม่ขาดเป็นจุด"""
    a = a if a.ndim == 3 else a[..., None]
    x, y = (np.roll(a, -1, 1) - np.roll(a, 1, 1)) / 2, (np.roll(a, -1, 0) - np.roll(a, 1, 0)) / 2
    return np.sqrt((x * x + y * y).sum(-1))


def ramp(a, low, high):
    a = np.clip((a - low) / (high - low), 0, 1)
    return a * a * (3 - 2 * a)


def grown(mask, r):
    """ขยายออกเป็นวงกลม ขอบเรียบไม่เป็นขั้น มุมจึงมนตามรูปของ"""
    out, reach = mask.copy(), int(r) + 1
    for y in range(-reach, reach + 1):
        for x in range(-reach, reach + 1):
            cover = min(1.0, r + 0.5 - math.hypot(x, y))
            if cover > 0:
                out = np.maximum(out, np.roll(mask, (y, x), (0, 1)) * cover)
    return out


def inked(color, normal, depth, rim=4, fine=1.0):
    """สีสดขึ้นนิด แล้วลงเส้นเข้ม: หนาที่ขอบนอก บางที่ของบังกันและรอยพับ"""
    alpha = color[..., 3]
    rgb = np.where(alpha[..., None] > 0.003, color[..., :3], 0)
    grey = rgb @ np.array([0.3, 0.59, 0.11], np.float32)
    rgb = grey[..., None] + (rgb - grey[..., None]) * 1.08
    rgb = np.clip(rgb, 0, 1)
    rgb = rgb * 0.82 + (rgb * rgb * (3 - 2 * rgb)) * 0.18
    solid = (alpha > 0.5).astype(np.float32)
    away = slope(smooth(depth[..., 0] * solid, 1.3))
    # พื้นเอียงก็ไกลออกไปเรื่อยๆ ตัดส่วนนั้นออก เหลือเฉพาะจุดที่ของชิ้นหนึ่งบังอีกชิ้น
    away = away - (1 - grown(1 - away, 5))
    jump = ramp(away, 0.0022, 0.0075) * solid
    fold = ramp(slope(smooth(normal[..., :3] * solid[..., None], 1.3)), 0.11, 0.26) * solid
    inner = np.clip(np.maximum(jump * 0.72, fold * 0.34) * fine, 0, 0.76)
    rgb = rgb * (1 - inner[..., None]) + LINE * inner[..., None]
    around = grown(np.clip(alpha, 0, 1), rim)
    body = np.clip(alpha, 0, 1)
    out = LINE * (1 - body[..., None]) + rgb * body[..., None]
    a = np.maximum(around, body)
    full = Image.fromarray((np.clip(np.dstack([out, a]), 0, 1) * 255).round().astype(np.uint8), 'RGBA')
    return shrunk(full, full.width // ZOOM, full.height // ZOOM)


def shrunk(im, w, h):
    """ย่อโดยไม่ให้สีของจุดโปร่งใสเลอะขอบ"""
    a = np.array(im).astype(np.float32)
    a[..., :3] *= a[..., 3:] / 255
    parts = [np.array(Image.fromarray(a[..., i]).resize((w, h), Image.LANCZOS)) for i in range(4)]
    a = np.stack(parts, -1)
    a[..., :3] = np.where(a[..., 3:] > 0.5, a[..., :3] * 255 / np.maximum(a[..., 3:], 0.5), 0)
    return Image.fromarray(np.clip(a, 0, 255).round().astype(np.uint8), 'RGBA')


def save(name, im):
    path = f'{OUT}/{name}.png'
    im.save(path, optimize=True)
    if not os.path.exists(path + '.import'):
        open(path + '.import', 'w').write(SETTINGS)


def main():
    chosen = sys.argv[1].split(',') if len(sys.argv) > 1 else list(ICONS)
    stage()
    keep = set(bpy.context.scene.collection.objects)
    for name in chosen:
        make, options, _ = ICONS[name]
        R.seed(name)
        clay = Clay()
        make(clay, name)
        if clay.faces:
            clay.make(options.get('bevel', 0.018))
        bpy.context.scene.render.resolution_y = (WIDE if options.get('thing') else HIGH) * ZOOM
        if options.get('thing'):
            bpy.context.view_layer.update()
            aim_at(set(bpy.context.scene.collection.objects) - keep, options.get('turn', 0.0), options.get('tilt', 33.0))
        else:
            aim(options.get('wide', 3.30), options.get('lift', 0.0), options.get('tilt', 33.0))
        save(name, inked(shoot(), shoot('normal'), shoot('depth'), options.get('rim', 4), options.get('fine', 1.0)))
        for thing in set(bpy.context.scene.collection.objects) - keep:
            bpy.data.objects.remove(thing)
        print('done', name, flush=True)


if __name__ == '__main__':
    main()
