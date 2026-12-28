"""ไอคอน 3D รุ่นปรับปรุงแนวภาพวาดพู่กัน (icons_v2) ตาม docs/ART_STYLE.md และ G013-icons.webp
รันจากโฟลเดอร์หลักของโปรเจค: model-python tools/blender/trial/icons_v2.py [ชื่อ,ชื่อ]
ส่งออกภาพ PNG ไปที่ assets/incoming/icons_v2/ (ไม่ทับ assets/ui/pictures/ ของเดิม เพื่อให้ Claude ตรวจและสลับใช้ได้ทันที)
ใช้แค่ bpy + numpy ใน model-python ไม่ต้องติดตั้ง Pillow เพิ่ม"""
import bpy, bmesh, math, os, random, sys, tempfile
import numpy as np
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'incoming', 'icons_v2')
MODELS = os.path.join(ROOT, 'assets', 'models')
TRIAL = os.path.join(MODELS, 'trial')
os.makedirs(OUT, exist_ok=True)

WIDE, HIGH, ZOOM = 256, 320, 2
# เส้นหมึกน้ำตาลเข้มอบอุ่นสไตล์นิทาน (แทนดำสนิทแข็งๆ)
INK = np.array([0.16, 0.115, 0.095], np.float32)
R = random.Random(1)

# โทนสีพาสเทลหม่นอบอุ่นตาม docs/ART_STYLE.md (ลดความสดพลาสติกลง)
GRASS, GRASS_DARK, SOIL = (118, 152, 74), (82, 114, 58), (94, 72, 58)
STONE_L, STONE_M, STONE_D = (206, 198, 184), (168, 162, 150), (124, 120, 112)
SAND, CREAM, PARCHMENT = (224, 200, 154), (242, 232, 210), (236, 222, 190)
WOOD_L, WOOD_M, WOOD_D = (188, 146, 98), (138, 94, 60), (92, 62, 42)
ROPE, WHEAT_L, WHEAT_M, WHEAT_D = (204, 174, 122), (236, 204, 110), (212, 170, 74), (176, 132, 52)
BREAD_TOP, BREAD_CRUST, BREAD_FLOUR = (212, 152, 82), (172, 108, 52), (244, 232, 204)
GOLD_L, GOLD_M, GOLD_D = (238, 200, 98), (210, 166, 64), (162, 120, 44)
STEEL_L, STEEL_M, STEEL_D = (164, 174, 184), (118, 128, 140), (74, 82, 94)
CLOTH_BLUE, CLOTH_RED, CLOTH_GREEN = (92, 122, 154), (178, 86, 74), (104, 134, 82)
ORE_ROCK, ORE_COPPER = (96, 98, 106), (192, 114, 68)
WOOL_L, WOOL_D = (238, 230, 214), (206, 194, 176)
MEAT_RED, MEAT_GLAZE, BONE = (168, 84, 72), (196, 116, 76), (238, 228, 208)
BLOOM_P, BLOOM_Y = (216, 128, 142), (232, 188, 94)

def linear(c):
    a = np.array(c, np.float64) / 255.0
    return np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)

def mixed(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))

_spheres = {}
def sphere(detail):
    if detail not in _spheres:
        b = bmesh.new()
        bmesh.ops.create_icosphere(b, subdivisions=detail, radius=1.0)
        b.verts.ensure_lookup_table()
        _spheres[detail] = ([tuple(p.co) for p in b.verts], [tuple(v.index for v in f.verts) for f in b.faces])
        b.free()
    return _spheres[detail]

def lump(p, off):
    x, y, z = (c + o for c, o in zip(p, off))
    return (math.sin(x * 3.1 + y * 1.7) * math.sin(y * 2.9 - z * 2.1) + 0.5 * math.sin(z * 5.3 + x * 4.1) * math.sin(y * 6.1)) * 0.8

class Clay:
    def __init__(self):
        self.points, self.faces, self.colors, self.smooth = [], [], [], []
        self.moves = [Matrix()]

    def add(self, points, faces, color, smooth=False, jitter=0.0):
        base = len(self.points)
        self.points += [self.moves[-1] @ Vector(p) for p in points]
        self.faces += [[base + i for i in f] for f in faces]
        for _ in faces:
            k = 1.0 + R.uniform(-jitter, jitter)
            self.colors.append(tuple(max(0, min(255, c * k)) for c in color))
            self.smooth.append(smooth)

    def box(self, at, size, color, turn=0.0, tilt=(0.0, 0.0), top=None, jitter=0.04):
        w, d, h = (s / 2 for s in size)
        m = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Rotation(tilt[0], 4, 'X') @ Matrix.Rotation(tilt[1], 4, 'Y')
        p = [m @ Vector((x * w, y * d, z * 2 * h)) for z in (0, 1) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        self.add(p, [(3, 2, 1, 0), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], color, jitter=jitter)
        self.add(p[4:], [(0, 1, 2, 3)], top or color, jitter=jitter)

    def rough_block(self, at, size, color, rough=0.08, turn=0.0, tilt=(0.0, 0.0), detail=2, jitter=0.05, exp=0.36):
        """ก้อนหิน/ไม้สกัดขอบมนขรุขระ (ทรงเหลี่ยมสกัด ไม่กลมเหมือนลูกบอล)"""
        pts, faces = sphere(detail)
        w, d, h = size[0] / 2, size[1] / 2, size[2] / 2
        off = (R.uniform(0, 9), R.uniform(0, 9), R.uniform(0, 9))
        m = Matrix.Translation(Vector(at) + Vector((0, 0, h))) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Rotation(tilt[0], 4, 'X') @ Matrix.Rotation(tilt[1], 4, 'Y')
        made = []
        for p in pts:
            sx = math.copysign(abs(p[0]) ** exp, p[0])
            sy = math.copysign(abs(p[1]) ** exp, p[1])
            sz = math.copysign(abs(p[2]) ** exp, p[2])
            k = 1.0 + rough * lump(p, off)
            made.append(m @ Vector((sx * w * k, sy * d * k, sz * h * k)))
        self.add(made, faces, color, smooth=False, jitter=jitter)

    def cone(self, at, r0, r1, high, color, sides=16, smooth=True, tilt=(0.0, 0.0), turn=0.0, top=None, jitter=0.03):
        m = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Rotation(tilt[0], 4, 'X') @ Matrix.Rotation(tilt[1], 4, 'Y')
        ring = lambda r, z: [m @ Vector((r * math.cos(math.tau * i / sides), r * math.sin(math.tau * i / sides), z)) for i in range(sides)]
        a, b = ring(r0, 0), ring(max(r1, 0.0005), high)
        self.add(a + b, [(i, (i + 1) % sides, sides + (i + 1) % sides, sides + i) for i in range(sides)], color, smooth, jitter=jitter)
        self.add(b, [tuple(range(sides))], top or color, jitter=jitter * 0.5)
        self.add(a, [tuple(reversed(range(sides)))], color, jitter=jitter * 0.5)

    def rod(self, a, b, r, color, r1=None, sides=10, jitter=0.03):
        a, b = Vector(a), Vector(b)
        way = b - a
        if way.length < 1e-5:
            return
        self.moves.append(self.moves[-1] @ Matrix.Translation(a) @ way.to_track_quat('Z', 'Y').to_matrix().to_4x4())
        self.cone((0, 0, 0), r, r if r1 is None else r1, way.length, color, sides, jitter=jitter)
        self.moves.pop()

    def ball(self, at, size, color, rough=0.0, detail=2, jitter=0.03, smooth=True, turn=0.0):
        pts, faces = sphere(detail)
        size = (size,) * 3 if isinstance(size, (int, float)) else size
        off = (R.uniform(0, 9), R.uniform(0, 9), R.uniform(0, 9))
        spin = Matrix.Rotation(turn, 3, 'Z')
        made = [Vector(at) + spin @ Vector((p[0] * size[0] * (1 + rough * lump(p, off)), p[1] * size[1] * (1 + rough * lump(p, off)), p[2] * size[2] * (1 + rough * lump(p, off)))) for p in pts]
        self.add(made, faces, color, smooth, jitter)

    def blade(self, at, high, wide, color, lean=0.25):
        t, k = R.uniform(0, math.tau), R.uniform(-lean, lean)
        side = Vector((math.cos(t), math.sin(t), 0)) * wide / 2
        a = Vector(at)
        tip = a + Vector((k * high, R.uniform(-lean, lean) * high, high))
        self.add([a - side, a + side, tip], [(0, 1, 2)], color)

    def make(self, bevel=0.015):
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
            edge.width, edge.segments, edge.limit_method, edge.angle_limit = bevel, 2, 'ANGLE', math.radians(52)
        return thing

def clay_paint():
    paint = bpy.data.materials.get('clay')
    if paint is None:
        paint = bpy.data.materials.new('clay')
        paint.use_nodes = True
        nodes, links = paint.node_tree.nodes, paint.node_tree.links
        color = nodes.new('ShaderNodeVertexColor')
        color.layer_name = 'Col'
        base = nodes['Principled BSDF']
        # ผิวด้านแบบสีน้ำ/กัวช์ ไม่มันเงาพลาสติก
        base.inputs['Roughness'].default_value = 0.86
        base.inputs['Specular IOR Level'].default_value = 0.08
        links.new(color.outputs['Color'], base.inputs['Base Color'])
    return paint

# สีอาคารโทนภาพวาดหม่นนุ่มตรงกับเกม
PALETTE = [
    (155, 92, 76), (238, 232, 218), (144, 102, 72), (168, 162, 152), (114, 124, 140),
    (52, 62, 80), (74, 128, 108), (104, 72, 50), (176, 134, 90), (96, 140, 64),
    (216, 128, 142), (226, 180, 78), (218, 198, 154), (72, 76, 86), (192, 76, 66),
    (220, 178, 86), (118, 192, 232), (166, 134, 118), (126, 108, 98),
]

def house_paint(roof, shutter):
    name = f'house_{roof}_{shutter}'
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
        base.inputs['Roughness'].default_value = 0.88
        base.inputs['Specular IOR Level'].default_value = 0.08
        links.new(picture.outputs['Color'], base.inputs['Base Color'])
    return paint

def import_trial_model(name, roof, shutter, at=(0, 0, 0), size=1.78, high=1.95):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(TRIAL, f'{name}.glb'))
    added = set(bpy.data.objects) - before
    target = None
    for o in added:
        if o.type == 'MESH' and o.name.startswith(name):
            target = o
        else:
            bpy.data.objects.remove(o, do_unlink=True)
    mesh = target.data
    mesh.transform(target.matrix_world)
    target.matrix_world = Matrix.Identity(4)
    a = np.empty(len(mesh.vertices) * 3, np.float32)
    mesh.vertices.foreach_get('co', a)
    a = a.reshape(-1, 3)
    low, top = a.min(0), a.max(0)
    k = min(size / max(top[0] - low[0], top[1] - low[1]), high / max(0.01, top[2]))
    target.matrix_world = Matrix.Translation(at) @ Matrix.Scale(k, 4)
    mesh.materials.clear()
    mesh.materials.append(house_paint(roof, shutter))
    return target

# ---------- ฉากและเรนเดอร์ ----------
def stage():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.max_bounces = 3
    scene.render.film_transparent = True
    scene.render.resolution_x, scene.render.resolution_y = WIDE * ZOOM, HIGH * ZOOM
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    scene.render.image_settings.color_depth = '8'
    scene.view_settings.view_transform = 'Standard'
    cam = bpy.data.objects.new('camera', bpy.data.cameras.new('camera'))
    cam.data.type = 'ORTHO'
    scene.collection.objects.link(cam)
    scene.camera = cam
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN'))
    sun.data.energy, sun.data.angle, sun.data.color = 3.2, 0.18, (1.0, 0.94, 0.84)
    sun.rotation_euler = Vector((-0.62, -0.95, 1.55)).to_track_quat('Z', 'Y').to_euler()
    scene.collection.objects.link(sun)
    world = bpy.data.worlds.new('sky')
    world.use_nodes = True
    world.node_tree.nodes['Background'].inputs[0].default_value = (0.68, 0.78, 0.96, 1)
    world.node_tree.nodes['Background'].inputs[1].default_value = 0.80
    scene.world = world

def aim_card(wide=3.20, lift=0.0, tilt=33.0):
    camera = bpy.context.scene.camera
    way = Vector((math.cos(math.radians(tilt)) / math.sqrt(2), -math.cos(math.radians(tilt)) / math.sqrt(2), math.sin(math.radians(tilt))))
    camera.rotation_euler = way.to_track_quat('Z', 'Y').to_euler()
    camera.data.ortho_scale = wide * HIGH / WIDE
    up = camera.rotation_euler.to_matrix() @ Vector((0, 1, 0))
    camera.location = way * 20 + up * (wide * (0.5 * HIGH / WIDE - 0.385) + lift)

def aim_thing(things, turn=0.0, tilt=30.0):
    camera = bpy.context.scene.camera
    around = math.radians(-45 + turn)
    way = Vector((math.cos(math.radians(tilt)) * math.cos(around), math.cos(math.radians(tilt)) * math.sin(around), math.sin(math.radians(tilt))))
    camera.rotation_euler = way.to_track_quat('Z', 'Y').to_euler()
    back = camera.rotation_euler.to_matrix().transposed()
    seen = [back @ (o.matrix_world @ v.co) for o in things if o.type == 'MESH' for v in o.data.vertices]
    low = Vector(min(p[i] for p in seen) for i in range(3))
    top = Vector(max(p[i] for p in seen) for i in range(3))
    camera.data.ortho_scale = max(top.x - low.x, top.y - low.y) * 1.12
    middle = (low + top) / 2
    camera.location = back.transposed() @ Vector((middle.x, middle.y, middle.z + 20))

def layer_mat(kind):
    paint = bpy.data.materials.get('l_' + kind)
    if paint is None:
        paint = bpy.data.materials.new('l_' + kind)
        paint.use_nodes = True
        nodes, links = paint.node_tree.nodes, paint.node_tree.links
        nodes.clear()
        glow, out = nodes.new('ShaderNodeEmission'), nodes.new('ShaderNodeOutputMaterial')
        links.new(glow.outputs[0], out.inputs[0])
        if kind == 'normal':
            w, h = nodes.new('ShaderNodeNewGeometry'), nodes.new('ShaderNodeVectorMath')
            h.operation = 'MULTIPLY_ADD'
            h.inputs[1].default_value, h.inputs[2].default_value = (0.5,) * 3, (0.5,) * 3
            links.new(w.outputs['Normal'], h.inputs[0])
            links.new(h.outputs[0], glow.inputs[0])
        else:
            far, span = nodes.new('ShaderNodeCameraData'), nodes.new('ShaderNodeMapRange')
            span.inputs[1].default_value, span.inputs[2].default_value = 14.0, 26.0
            links.new(far.outputs['View Z Depth'], span.inputs[0])
            links.new(span.outputs[0], glow.inputs[0])
    return paint

def shoot(kind=None):
    scene = bpy.context.scene
    path = os.path.join(tempfile.gettempdir(), f'ic2_{os.getpid()}.png')
    scene.view_layers[0].material_override = layer_mat(kind) if kind else None
    scene.cycles.samples, scene.cycles.use_denoising = (4, False) if kind else (32, True)
    scene.view_settings.view_transform = 'Raw' if kind else 'Standard'
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    pic = bpy.data.images.load(path)
    pic.colorspace_settings.name = 'Non-Color'
    a = np.empty(len(pic.pixels), np.float32)
    pic.pixels.foreach_get(a)
    bpy.data.images.remove(pic)
    os.remove(path)
    return a.reshape(scene.render.resolution_y, scene.render.resolution_x, 4)[::-1]

# ---------- ฟิลเตอร์เส้นหมึกสีน้ำตาลและย่อภาพด้วย numpy ล้วน ----------
def edge(a):
    out = np.zeros(a.shape[:2], np.float32)
    for axis in (0, 1):
        for way in (-1, 1):
            d = np.abs(a - np.roll(a, way, axis))
            out = np.maximum(out, d.max(-1) if d.ndim == 3 else d)
    return out

def dilate(mask, r):
    out = mask.copy()
    for _ in range(r):
        m = out
        out = np.maximum.reduce([m, np.roll(m, 1, 0), np.roll(m, -1, 0), np.roll(m, 1, 1), np.roll(m, -1, 1),
                                 np.roll(np.roll(m, 1, 0), 1, 1), np.roll(np.roll(m, 1, 0), -1, 1),
                                 np.roll(np.roll(m, -1, 0), 1, 1), np.roll(np.roll(m, -1, 0), -1, 1)])
    return out

def blur(mask, steps=2):
    out = mask.copy()
    for _ in range(steps):
        out = (out * 4 + np.roll(out, 1, 0) + np.roll(out, -1, 0) + np.roll(out, 1, 1) + np.roll(out, -1, 1)) / 8.0
    return out

def inked_painterly(color, normal, depth, rim=3, fine=1.0):
    alpha = color[..., 3]
    rgb = np.where(alpha[..., None] > 0.003, color[..., :3], 0.0)
    # ลายเกรนสีน้ำอ่อนๆ เพิ่มเนื้อสัมผัสไม่ให้ดูพลาสติก
    h, w = alpha.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    grain = (np.sin(xx * 0.28 + yy * 0.17) * np.cos(yy * 0.31 - xx * 0.19)) * 0.022
    rgb = np.clip(rgb + grain[..., None], 0.0, 1.0)
    # คุมโทนพาสเทลอบอุ่นแบบนิทาน
    grey = rgb @ np.array([0.30, 0.59, 0.11], np.float32)
    rgb = np.clip(grey[..., None] + (rgb - grey[..., None]) * 0.96, 0.0, 1.0)
    rgb = np.clip(rgb * np.array([1.02, 1.00, 0.96], np.float32), 0.0, 1.0)

    solid = (alpha > 0.5).astype(np.float32)
    jump = (edge(depth[..., 0] * solid) > 0.011).astype(np.float32) * solid
    fold = (edge(normal[..., :3]) > 0.36).astype(np.float32) * solid
    inner = np.clip(blur(jump, 2) * 0.95 * fine + blur(fold, 2) * 0.40 * fine, 0.0, 0.72)
    rgb = rgb * (1.0 - inner[..., None]) + INK * inner[..., None]

    around = blur(dilate(solid, rim), 2)
    body = np.clip(blur(solid, 1), 0.0, 1.0)
    out_rgb = INK * (1.0 - body[..., None]) + rgb * body[..., None]
    out_a = np.maximum(around, body)

    # ย่อ 2x แบบ premultiplied alpha ไม่ให้ขอบเลอะ
    rgba = np.dstack([out_rgb * out_a[..., None], out_a])
    rgba = rgba.reshape(h // ZOOM, ZOOM, w // ZOOM, ZOOM, 4).mean(axis=(1, 3))
    a_small = rgba[..., 3:]
    rgb_small = np.where(a_small > 0.005, rgba[..., :3] / np.maximum(a_small, 0.005), 0.0)
    return np.clip(np.dstack([rgb_small, a_small]), 0.0, 1.0)

def save_png(name, img_arr):
    h, w, _ = img_arr.shape
    flipped = img_arr[::-1].astype(np.float32).ravel()
    im = bpy.data.images.new('out_' + name, w, h, alpha=True)
    im.pixels.foreach_set(flipped)
    im.filepath_raw = os.path.join(OUT, f'{name}.png')
    im.file_format = 'PNG'
    im.save()
    bpy.data.images.remove(im)

# =====================================================================
# แบบไอคอนรุ่นใหม่ (อ้างอิง G013-icons.webp และสไตล์ภาพวาดพู่กัน)
# =====================================================================
def make_wood(c):
    """กองซุงมัดเชือก (ตาม G013-icons.webp ล่างซ้าย)"""
    # ซุง 6 ท่อนเรียงพีระมิด 3-2-1 มีเปลือกขรุขระและหน้าตัดวงปีสีอ่อน
    layout = [(-0.46, 0.0), (0.0, 0.0), (0.46, 0.0), (-0.23, 0.39), (0.23, 0.39), (0.0, 0.78)]
    for i, (x, z) in enumerate(layout):
        r = 0.22 * R.uniform(0.95, 1.04)
        col = mixed(WOOD_D, WOOD_M, R.uniform(0.15, 0.85))
        y0, y1 = -0.82 + R.uniform(-0.06, 0.06), 0.82 + R.uniform(-0.06, 0.06)
        # ลำต้นซุงหลายท่อนให้ดูเหมือนไม้ธรรมชาติ
        c.rod((x, y0, z), (x, y1, z), r, col, r * 0.96, sides=12, jitter=0.06)
        # หน้าตัดสีครีมอ่อน + วงปีกลางเข้ม
        for yy, diry in ((y0 - 0.012, -1), (y1 + 0.012, 1)):
            c.rod((x, yy, z), (x, yy + diry * 0.015, z), r * 0.86, SAND, r * 0.86, sides=12, jitter=0.02)
            c.rod((x, yy + diry * 0.010, z), (x, yy + diry * 0.022, z), r * 0.42, WOOD_L, r * 0.42, sides=10, jitter=0.02)
    # เชือกพันรัดกองซุง 3 รอบตรงกลาง
    ring_pts = [(-0.68, -0.02), (-0.52, -0.22), (0.52, -0.22), (0.68, -0.02), (0.50, 0.44), (0.24, 0.92), (0.0, 1.04), (-0.24, 0.92), (-0.50, 0.44)]
    for off_y in (-0.11, 0.0, 0.11):
        for a, b in zip(ring_pts, ring_pts[1:] + [ring_pts[0]]):
            c.rod((a[0], off_y, a[1]), (b[0], off_y + 0.02, b[1]), 0.045, ROPE, 0.045, sides=8, jitter=0.04)

def make_stone(c):
    """กองก้อนหินสกัดขอบมนขรุขระเรียงซ้อน (ตาม G013-icons.webp)"""
    blocks = [
        ((-0.52, -0.38, 0.0), (0.62, 0.56, 0.44), STONE_M, 0.08),
        ((0.12, -0.42, 0.0), (0.64, 0.56, 0.46), STONE_L, -0.06),
        ((-0.26, 0.20, 0.0), (0.64, 0.58, 0.48), STONE_L, -0.10),
        ((0.36, 0.16, 0.0), (0.60, 0.56, 0.45), STONE_D, 0.08),
        ((-0.22, -0.14, 0.44), (0.58, 0.54, 0.42), mixed(STONE_L, SAND, 0.18), 0.12),
        ((0.32, -0.10, 0.44), (0.56, 0.52, 0.40), STONE_M, -0.10),
        ((0.04, 0.06, 0.84), (0.56, 0.52, 0.42), mixed(STONE_L, SAND, 0.28), -0.14),
    ]
    for at, sz, col, turn in blocks:
        c.rough_block(at, sz, col, rough=0.075, turn=turn, tilt=(R.uniform(-0.04, 0.04), R.uniform(-0.04, 0.04)), detail=2, jitter=0.05, exp=0.34)

def make_wheat(c):
    """มัดรวงข้าวสาลีทองพริ้วบานสวย (ตาม G013-icons.webp)"""
    for i in range(30):
        ang = math.tau * i / 30.0 + R.uniform(-0.1, 0.1)
        rad = R.uniform(0.06, 0.30)
        x0, y0 = rad * math.cos(ang), rad * math.sin(ang)
        spread = R.uniform(2.2, 3.2)
        x1, y1 = x0 * spread, y0 * spread
        h = R.uniform(1.18, 1.56)
        c.rod((x0 * 1.5, y0 * 1.5, 0.0), (x0 * 0.55, y0 * 0.55, 0.52), 0.025, WHEAT_D, 0.022, 6)
        c.rod((x0 * 0.55, y0 * 0.55, 0.52), (x1, y1, h), 0.022, WHEAT_M, 0.016, 6)
        dir_v = Vector((x1 - x0 * 0.55, y1 - y0 * 0.55, h - 0.52)).normalized()
        for k in range(5):
            pt = Vector((x1, y1, h)) + dir_v * (k * 0.095)
            col = mixed(WHEAT_M, WHEAT_L, k / 4.0)
            c.ball(pt, (0.062 - k * 0.006, 0.062 - k * 0.006, 0.092), col, rough=0.07, detail=1)
    for dz in (-0.06, 0.0, 0.06):
        c.cone((0, 0, 0.50 + dz), 0.25, 0.25, 0.052, CLOTH_RED if dz == 0 else ROPE, sides=16, jitter=0.04)

def make_bread(c):
    """ขนมปังซาวโดว์อบกรอบ มีรอยบากสีครีมนวลชัดบนเปลือก"""
    c.ball((0, 0, 0.36), (0.90, 0.60, 0.44), BREAD_TOP, rough=0.04, detail=3, jitter=0.03)
    c.cone((0, 0, 0.02), 0.72, 0.82, 0.14, BREAD_CRUST, sides=20, jitter=0.03)
    # รอยบากโค้งพาดบนหลังก้อนขนมปังชัดเจน
    for dx in (-0.38, 0.0, 0.38):
        pts = []
        for s in range(7):
            t = (s / 6.0 - 0.5) * 2.0
            xx = dx + t * 0.16
            yy = t * 0.44
            zz = 0.36 + 0.44 * math.sqrt(max(0.05, 1.0 - (xx / 0.90) ** 2 - (yy / 0.60) ** 2)) + 0.015
            pts.append((xx, yy, zz))
        for a, b in zip(pts, pts[1:]):
            c.rod(a, b, 0.048, BREAD_FLOUR, 0.048, 8, jitter=0.02)
            c.rod((a[0], a[1], a[2] + 0.024), (b[0], b[1], b[2] + 0.024), 0.018, BREAD_CRUST, 0.018, 6)

def make_ale(c):
    """เหยือกไม้โรงเตี๊ยมแยกแผ่นไม้ คาดเหล็กหมุดทอง และฟองเบียร์ฟูนุ่ม"""
    n_staves = 14
    for i in range(n_staves):
        ang = math.tau * i / n_staves
        col = mixed(WOOD_D, WOOD_M, 0.3 + 0.5 * (i % 3) / 2.0)
        x0, y0 = 0.48 * math.cos(ang), 0.48 * math.sin(ang)
        x1, y1 = 0.43 * math.cos(ang), 0.43 * math.sin(ang)
        c.rod((x0, y0, 0.0), (x1, y1, 1.04), 0.125, col, 0.115, sides=6, jitter=0.04)
    for z, r in ((0.20, 0.57), (0.82, 0.53)):
        c.cone((0, 0, z), r, r, 0.11, STEEL_D, sides=20, jitter=0.02)
        for k in range(8):
            a = math.tau * k / 8
            c.ball(((r + 0.015) * math.cos(a), (r + 0.015) * math.sin(a), z + 0.055), 0.028, GOLD_M, detail=1)
    pts = [(0.48, 0, 0.84), (0.84, 0, 0.78), (0.88, 0, 0.48), (0.80, 0, 0.24), (0.50, 0, 0.22)]
    for a, b in zip(pts, pts[1:]):
        c.rod(a, b, 0.075, WOOD_D, 0.075, 8)
    # ฟองครีมฟูนุ่มเกาะเป็นพุ่มกลมแน่น (ไม่แตกเป็นก้อนโดด)
    c.ball((0, 0, 1.06), (0.52, 0.52, 0.24), CREAM, rough=0.10, detail=3)
    for k in range(10):
        a = math.tau * k / 10 + 0.2
        c.ball((0.36 * math.cos(a), 0.36 * math.sin(a), 1.06 + R.uniform(-0.02, 0.08)), R.uniform(0.16, 0.21), CREAM, rough=0.06, detail=2)
    for x, y, z, r in ((0.0, 0.0, 1.24, 0.22), (0.14, -0.10, 1.20, 0.18), (-0.16, 0.08, 1.20, 0.17)):
        c.ball((x, y, z), r, CREAM, rough=0.06, detail=2)
    for z, r in ((0.96, 0.11), (0.82, 0.08), (0.68, 0.055)):
        c.ball((-0.38, -0.34, z), r, CREAM, detail=2)

def make_tools(c):
    """ค้อนช่างตีเหล็กและประแจเหล็กตีมือคมชัดไขว้กัน (วางในระนาบ XZ กล้องมองตรง)"""
    # ค้อนช่างด้ามไม้พันหนัง (เฉียงล่างซ้าย -> บนขวา)
    c.rod((-0.66, 0, -0.60), (0.44, 0, 0.50), 0.078, WOOD_M, 0.072, 10)
    c.rod((-0.62, 0, -0.56), (-0.28, 0, -0.22), 0.088, WOOD_D, 0.088, 10)
    # หัวค้อนเหล็ก (วางขวางปลายด้ามด้านบนขวา 45 องศา)
    c.box((0.46, 0, 0.52), (0.64, 0.28, 0.30), STEEL_M, tilt=(0, math.radians(45)), top=STEEL_L, jitter=0.03)
    c.box((0.68, 0, 0.30), (0.12, 0.30, 0.32), STEEL_L, tilt=(0, math.radians(45)), jitter=0.02)
    # ประแจเหล็กตีมือไขว้ด้านหลัง (เฉียงล่างขวา -> บนซ้าย)
    c.rod((0.62, 0.22, -0.58), (-0.36, 0.22, 0.40), 0.068, STEEL_M, 0.064, 8)
    c.rod((0.30, 0.22, -0.26), (0.66, 0.22, -0.62), 0.084, CLOTH_RED, 0.080, 8)
    # หัวประแจปากตัว U ด้านบนซ้าย
    m = Matrix.Translation((-0.44, 0.22, 0.48)) @ Matrix.Rotation(math.radians(-45), 4, 'Y')
    c.box(m @ Vector((0.0, 0.0, -0.06)), (0.36, 0.14, 0.20), STEEL_L, tilt=(0, math.radians(-45)), jitter=0.02)
    c.box(m @ Vector((-0.14, 0.0, 0.14)), (0.12, 0.14, 0.26), STEEL_L, tilt=(0, math.radians(-45)), jitter=0.02)
    c.box(m @ Vector((0.14, 0.0, 0.14)), (0.12, 0.14, 0.26), STEEL_L, tilt=(0, math.radians(-45)), jitter=0.02)

def make_coin(c):
    """กองเหรียญทองยุคกลางมีขอบนูนและตรามงกุฎ/โล่นูน (ตาม G013-icons.webp)"""
    def one_coin(at, r=0.58, h=0.14, tilt=(0, 0), turn=0.0):
        c.cone(at, r, r, h, GOLD_M, sides=24, tilt=tilt, turn=turn, top=GOLD_L, jitter=0.02)
        m = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Rotation(tilt[0], 4, 'X') @ Matrix.Rotation(tilt[1], 4, 'Y')
        for k in range(20):
            a0, a1 = math.tau * k / 20, math.tau * (k + 1) / 20
            p0 = m @ Vector((r * 0.86 * math.cos(a0), r * 0.86 * math.sin(a0), h + 0.015))
            p1 = m @ Vector((r * 0.86 * math.cos(a1), r * 0.86 * math.sin(a1), h + 0.015))
            c.rod(p0, p1, 0.032, GOLD_L, 0.032, 6)
        c.box(m @ Vector((0, -0.04, h)), (r * 0.52, r * 0.58, 0.045), GOLD_D, turn=turn, tilt=tilt, top=GOLD_L, jitter=0.01)
        for dx in (-0.14, 0.0, 0.14):
            c.ball(m @ Vector((dx, 0.22, h + 0.035)), 0.055, GOLD_L, detail=1)

    one_coin((-0.26, 0.16, 0.0), 0.56, 0.13)
    one_coin((-0.24, 0.18, 0.14), 0.56, 0.13, turn=0.4)
    one_coin((-0.28, 0.14, 0.28), 0.56, 0.13, turn=-0.2)
    one_coin((0.36, -0.22, 0.0), 0.56, 0.13, turn=0.3)
    one_coin((0.34, -0.20, 0.14), 0.56, 0.13, turn=-0.1)
    one_coin((0.08, -0.06, 0.54), 0.58, 0.13, tilt=(math.radians(34), math.radians(-18)), turn=0.25)

def make_ore(c):
    """ก้อนแร่หินเข้มมีผลึกแร่ทองแดง/ทองโผล่เด่นชัด"""
    c.rough_block((0.0, 0.0, 0.0), (1.28, 1.12, 0.94), ORE_ROCK, rough=0.14, turn=0.3, detail=2, jitter=0.06, exp=0.52)
    c.rough_block((-0.44, -0.30, 0.0), (0.64, 0.58, 0.54), STEEL_D, rough=0.14, turn=-0.5, detail=2, jitter=0.06, exp=0.52)
    for pos, sz, col in (
        ((-0.28, -0.52, 0.34), (0.32, 0.28, 0.30), ORE_COPPER),
        ((0.28, -0.48, 0.44), (0.30, 0.28, 0.28), GOLD_M),
        ((-0.02, -0.44, 0.68), (0.34, 0.28, 0.26), ORE_COPPER),
        ((0.46, -0.22, 0.26), (0.28, 0.26, 0.26), GOLD_L),
        ((-0.46, -0.10, 0.54), (0.26, 0.26, 0.24), GOLD_M),
        ((0.22, 0.06, 0.78), (0.30, 0.26, 0.24), ORE_COPPER),
        ((0.52, 0.08, 0.44), (0.24, 0.24, 0.22), ORE_COPPER),
    ):
        c.rough_block(pos, sz, col, rough=0.12, turn=R.uniform(0, 3), detail=1, jitter=0.04, exp=0.45)

def make_card_woodcutter(c):
    """การ์ดโรงตัดไม้รุ่นใหม่ ใช้โมเดลกระท่อมมอส trial/h_woodcutter.glb!"""
    c.box((0, 0, -0.16), (2.0, 2.0, 0.16), SOIL, top=GRASS, jitter=0.03)
    for _ in range(240):
        x, y = R.uniform(-0.94, 0.94), R.uniform(-0.94, 0.94)
        c.blade((x, y, 0), R.uniform(0.06, 0.11), 0.055, R.choice([GRASS, GRASS_DARK, (138, 168, 82)]), 0.35)
    for x, y, col in ((-0.74, -0.72, BLOOM_Y), (-0.64, -0.80, BLOOM_P), (0.76, -0.68, BLOOM_P), (0.68, -0.82, BLOOM_Y)):
        c.ball((x, y, 0.04), 0.045, col, detail=1)
    import_trial_model('h_woodcutter', (125, 138, 78), (93, 114, 68), (0.0, 0.02, 0.0), size=1.78, high=1.92)

def make_card_storehouse(c):
    """การ์ดคลังสินค้ารุ่นใหม่ ใช้โมเดลโกดังผังตัว L trial/h_storehouse.glb!"""
    c.box((0, 0, -0.16), (2.0, 2.0, 0.16), SOIL, top=GRASS, jitter=0.03)
    for _ in range(180):
        x, y = R.uniform(-0.94, 0.94), R.uniform(-0.94, 0.94)
        c.blade((x, y, 0), R.uniform(0.05, 0.09), 0.05, R.choice([GRASS, GRASS_DARK]), 0.30)
    # แผ่นหินทางเดินหน้าประตู
    for x, y in ((-0.36, -0.84), (0.02, -0.86), (0.40, -0.82)):
        c.rough_block((x, y, -0.02), (0.28, 0.22, 0.05), STONE_L, rough=0.06, turn=R.uniform(-0.2, 0.2), detail=1)
    import_trial_model('h_storehouse', (95, 116, 136), (74, 96, 114), (0.02, 0.02, 0.0), size=1.82, high=1.98)

ICONS = {
    'wood': (make_wood, dict(thing=True, turn=-14, tilt=26, rim=3, fine=1.1)),
    'stone': (make_stone, dict(thing=True, turn=-8, tilt=28, rim=3, fine=1.1)),
    'wheat': (make_wheat, dict(thing=True, turn=0, tilt=22, rim=3, fine=1.0)),
    'bread': (make_bread, dict(thing=True, turn=-18, tilt=34, rim=3, fine=1.0)),
    'ale': (make_ale, dict(thing=True, turn=-20, tilt=22, rim=3, fine=1.0)),
    'tools': (make_tools, dict(thing=True, turn=-45, tilt=10, rim=3, fine=1.0)),
    'coin': (make_coin, dict(thing=True, turn=-10, tilt=32, rim=3, fine=1.1)),
    'ore': (make_ore, dict(thing=True, turn=-12, tilt=28, rim=3, fine=1.0)),
    'card_woodcutter': (make_card_woodcutter, dict(thing=False, wide=3.15, lift=-0.02, tilt=33.0, rim=3, fine=0.95)),
    'card_storehouse': (make_card_storehouse, dict(thing=False, wide=3.15, lift=0.04, tilt=33.0, rim=3, fine=0.95)),
}

def main():
    chosen = sys.argv[1].split(',') if len(sys.argv) > 1 else list(ICONS)
    stage()
    keep = set(bpy.context.scene.collection.objects)
    for name in chosen:
        fn, opts = ICONS[name]
        R.seed('v2_' + name)
        c = Clay()
        fn(c)
        if c.faces:
            c.make(opts.get('bevel', 0.012))
        bpy.context.scene.render.resolution_y = (WIDE if opts.get('thing') else HIGH) * ZOOM
        added = set(bpy.context.scene.collection.objects) - keep
        if opts.get('thing'):
            bpy.context.view_layer.update()
            aim_thing(added, opts.get('turn', 0.0), opts.get('tilt', 28.0))
        else:
            aim_card(opts.get('wide', 3.15), opts.get('lift', 0.0), opts.get('tilt', 33.0))
        img = inked_painterly(shoot(), shoot('normal'), shoot('depth'), opts.get('rim', 3), opts.get('fine', 1.0))
        save_png(name, img)
        for o in set(bpy.context.scene.collection.objects) - keep:
            bpy.data.objects.remove(o, do_unlink=True)
        print('icon_v2 done:', name, flush=True)

if __name__ == '__main__':
    main()
