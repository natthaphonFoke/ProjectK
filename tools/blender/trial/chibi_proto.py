"""ต้นแบบตัวละคร Chibi Low-Poly สร้างใหม่จากศูนย์ (ทิ้งโครงตุ๊กตา person.py เดิมทั้งหมด)
4 ตัวอย่างตามภาพ G014-villagers.png และ G014-heroes.png:
  1. chibi_villager (ชาวบ้านชาย — G014-villagers #1)
  2. chibi_knight   (อัศวินหมวกกระบัง โล่ดวงอาทิตย์ ดาบ — G014-heroes #2)
  3. chibi_wizard   (จอมเวทเคราขาว หมวกปลายงอ ชุดคลุมลายดาว คทาคริสตัล — G014-heroes #5)
  4. chibi_dwarf    (คนแคระเคราเปียคู่ เกราะไหล่หมุด ค้อนศึกพาดบ่า — G014-heroes #8)

รันจากโฟลเดอร์หลักของโปรเจค: model-python tools/blender/trial/chibi_proto.py
ส่งออก: assets/incoming/chibi_proto.glb (ไม่ทับของเดิม ใช้สี vertex color แบบ matte ตรงสไตล์ภาพวาด)"""
import bpy, bmesh, math, os
import numpy as np
from mathutils import Vector, Matrix

OUT_GLB = os.path.abspath('assets/incoming/chibi_proto.glb')

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene

# ---- จานสีพาสเทลหม่นอบอุ่นตรงตาม G014-heroes.png และ G014-villagers.png
C = dict(
    skin=(248, 208, 174), skin_d=(228, 180, 146), blush=(236, 166, 152),
    eye=(36, 30, 28), mouth=(146, 92, 74),
    hair_br=(152, 106, 72), hair_ginger=(204, 126, 68), hair_white=(240, 238, 234),
    linen=(228, 214, 188), linen_d=(196, 180, 154),
    leather=(144, 98, 66), leather_d=(104, 72, 48), leather_l=(174, 122, 82),
    boot=(124, 88, 62), boot_sole=(84, 60, 44),
    pants=(132, 104, 82), pants_blue=(94, 118, 144),
    steel=(170, 184, 198), steel_l=(206, 216, 226), steel_d=(114, 128, 144),
    gold=(238, 194, 84), gold_d=(198, 152, 58),
    blue=(94, 134, 196), blue_d=(68, 102, 158), blue_l=(132, 172, 224),
    red=(216, 84, 68), red_d=(170, 58, 48),
    cyan=(122, 236, 250), cyan_l=(188, 250, 255),
    wood=(152, 108, 70), wood_d=(114, 78, 50),
    white=(246, 242, 234),
)

def lin(rgb, k=1.0):
    a = np.clip(np.array(rgb, np.float64) * k / 255.0, 0.0, 1.0)
    return tuple(np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4))

def get_mat():
    m = bpy.data.materials.get('chibi_matte')
    if m is None:
        m = bpy.data.materials.new('chibi_matte')
        m.use_nodes = True
        nodes, links = m.node_tree.nodes, m.node_tree.links
        vc = nodes.new('ShaderNodeVertexColor')
        vc.layer_name = 'Col'
        bsdf = nodes['Principled BSDF']
        bsdf.inputs['Roughness'].default_value = 0.85
        bsdf.inputs['Specular IOR Level'].default_value = 0.08
        links.new(vc.outputs['Color'], bsdf.inputs['Base Color'])
    return m

class Builder:
    def __init__(self, name, offset_x=0.0):
        self.name = name
        self.ox = offset_x
        self.V, self.F, self.COL, self.SM = [], [], [], []

    def add(self, pts, faces, col, light=1.0, smooth=False):
        b = len(self.V)
        self.V += [tuple(Vector(p) + Vector((self.ox, 0, 0))) for p in pts]
        c = lin(C[col] if isinstance(col, str) else col, light)
        for f in faces:
            self.F.append(tuple(b + i for i in f))
            self.COL.append(c)
            self.SM.append(smooth)

    def rings(self, rows, col, n=12, close=(True, True), light=None, sq=1.0, smooth=False):
        b = len(self.V)
        for i, row in enumerate(rows):
            c, rx, ry = row[:3]
            u, v = row[3:] if len(row) > 3 else (Vector((1, 0, 0)), Vector((0, 1, 0)))
            for k in range(n):
                t = math.tau * k / n
                ct, st = math.cos(t), math.sin(t)
                if sq != 1.0:
                    ct = math.copysign(abs(ct) ** sq, ct)
                    st = math.copysign(abs(st) ** sq, st)
                p = Vector(c) + u * rx * ct + v * ry * st
                self.V.append(tuple(p + Vector((self.ox, 0, 0))))
        lit = light or (lambda f: 1.0)
        rgb = C[col] if isinstance(col, str) else col
        for i in range(len(rows) - 1):
            l = lit((i + 0.5) / max(1, len(rows) - 1))
            cc = lin(rgb, l)
            for k in range(n):
                j = (k + 1) % n
                self.F.append((b + i * n + k, b + i * n + j, b + i * n + n + j, b + i * n + n + k))
                self.COL.append(cc); self.SM.append(smooth)
        for i, on in ((0, close[0]), (len(rows) - 1, close[1])):
            if on:
                l = lit(i / max(1, len(rows) - 1))
                f = tuple(b + i * n + k for k in (range(n) if i > 0 else reversed(range(n))))
                self.F.append(f); self.COL.append(lin(rgb, l)); self.SM.append(smooth)

    def ball(self, c, r, col, lat=6, n=12, z0=-1.0, z1=1.0, light=None, tilt=0.0, sq=1.0, smooth=False):
        r = (r, r, r) if isinstance(r, (int, float)) else r
        m = Matrix.Rotation(math.radians(tilt), 3, 'X')
        rows = []
        for i in range(lat + 1):
            a = math.asin(z0) + (math.asin(z1) - math.asin(z0)) * i / lat
            q = max(0.02, math.cos(a))
            sz = math.sin(a)
            if sq != 1.0:
                q = max(0.02, q ** (0.45 + 0.55 * sq))
                sz = math.copysign(abs(sz) ** sq, sz)
            rows.append((Vector(c) + m @ Vector((0, 0, r[2] * sz)), r[0] * q, r[1] * q, m @ Vector((1, 0, 0)), m @ Vector((0, 1, 0))))
        self.rings(rows, col, n, (True, True), light, sq, smooth)

    def box(self, c, size, col, rot=(0, 0, 0), light=1.0):
        sx, sy, sz = size[0] / 2, size[1] / 2, size[2] / 2
        m = Matrix.Rotation(math.radians(rot[2]), 3, 'Z') @ Matrix.Rotation(math.radians(rot[1]), 3, 'Y') @ Matrix.Rotation(math.radians(rot[0]), 3, 'X')
        pts = [Vector(c) + m @ Vector((dx, dy, dz)) for dx in (-sx, sx) for dy in (-sy, sy) for dz in (-sz, sz)]
        faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        self.add(pts, faces, col, light, False)

    def limb(self, pts, col, n=8, light=None, sq=1.0, smooth=False):
        rows = []
        for i, (p, r) in enumerate(pts):
            a = Vector(pts[max(0, i - 1)][0])
            b = Vector(pts[min(len(pts) - 1, i + 1)][0])
            d = (b - a).normalized()
            ref = Vector((0, 1, 0)) if abs(d.y) < 0.92 else Vector((1, 0, 0))
            u = d.cross(ref).normalized()
            rx, ry = (r, r) if isinstance(r, (int, float)) else r
            rows.append((Vector(p), rx, ry, u, u.cross(d)))
        self.rings(rows, col, n, (True, True), light, sq, smooth)

    def tuft(self, p0, p1, r0, r1, col, n=5, light=1.0):
        p0, p1 = Vector(p0), Vector(p1)
        mid = p0.lerp(p1, 0.48)
        self.limb([(p0, r0), (mid, r0 * 0.86), (p1, max(0.005, r1))], col, n, lambda f: light * (0.90 + 0.14 * (1 - f)))

    def finish(self):
        me = bpy.data.meshes.new(self.name)
        me.from_pydata(self.V, [], self.F)
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
        col_attr = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
        flat = []
        for poly, c in zip(me.polygons, self.COL):
            for _ in poly.loop_indices:
                flat.extend((c[0], c[1], c[2], 1.0))
        col_attr.data.foreach_set('color', flat)
        me.polygons.foreach_set('use_smooth', self.SM)
        me.materials.append(get_mat())
        ob = bpy.data.objects.new(self.name, me)
        sc.collection.objects.link(ob)
        return ob

# =====================================================================
# ส่วนประกอบ Chibi พื้นฐาน (สัดส่วนใหม่จากศูนย์: หัวโต 40%, ตัวป้อม, แขนกาง, ขาแยก!)
# =====================================================================
def chibi_head(b, hc, brow_col='hair_br', brow_tilt=4, smile=True, skin='skin', skin_d='skin_d'):
    """หัว Chibi ทรงหน้ากลมคางมน (squircle) ตาเม็ดถั่ว คิ้วชัด จมูกสีเนื้อเล็ก หูน่ารัก"""
    # คอ
    b.rings([(hc + Vector((0, 0.005, -0.22)), 0.068, 0.062), (hc + Vector((0, 0.005, -0.14)), 0.072, 0.066)], skin_d, 10)
    # หัว squircle (แก้มเต็ม คางมน ไม่เป็นลูกบอล)
    b.ball(hc, (0.190, 0.166, 0.178), skin, lat=7, n=14, light=lambda f: 0.90 + 0.12 * min(1, f * 2.2), sq=0.76, smooth=True)
    # จมูกปุ่มสีเนื้อเล็กๆ
    b.ball(hc + Vector((0, -0.166, -0.022)), (0.018, 0.020, 0.015), skin_d, lat=4, n=8, smooth=True)
    for d in (-1, 1):
        # ตาเม็ดถั่วดำคมชัด
        b.ball(hc + Vector((d * 0.066, -0.156, 0.006)), (0.017, 0.010, 0.026), 'eye', lat=5, n=8, smooth=True)
        # คิ้วหนาชัดเจนแบบ Low-Poly
        b.box(hc + Vector((d * 0.066, -0.156, 0.052)), (0.052, 0.016, 0.018), brow_col, (0, d * brow_tilt, 0), 0.96)
        # แก้มชมพูอ่อนแนบผิว
        b.ball(hc + Vector((d * 0.106, -0.142, -0.036)), (0.026, 0.008, 0.016), 'blush', lat=4, n=8, smooth=True)
        # หูกลมน่ารัก
        b.ball(hc + Vector((d * 0.190, 0.004, -0.012)), (0.026, 0.032, 0.038), skin, lat=4, n=8, smooth=True)
    if smile:
        # รอยยิ้มอบอุ่นบางๆ
        b.limb([(hc + Vector((-0.026, -0.160, -0.062)), 0.006),
                (hc + Vector((0.0, -0.164, -0.070)), 0.006),
                (hc + Vector((0.026, -0.160, -0.062)), 0.006)], 'mouth', 6)

def chibi_boots_and_legs(b, pants='pants', boot='boot', cuff='leather_l', spread=0.105, armored=False):
    """ขายืนแยกมั่นคง + บูตหนาแบบ Low-Poly"""
    for d in (-1, 1):
        x = d * spread
        # กางเกง/ขา
        b.limb([((x, 0.0, 0.28), 0.072), ((x, 0.0, 0.15), 0.062)], pants, 10, lambda f: 0.88 + 0.14 * f, sq=0.82)
        if armored:
            # สนับเข่าและเกราะหน้าแข้งอัศวิน
            b.ball((x, -0.052, 0.195), (0.044, 0.034, 0.042), 'steel_l', 4, 8, sq=0.72)
            b.box((x, -0.038, 0.165), (0.068, 0.030, 0.018), 'gold', (0, 0, 0), 1.06)
        # พื้นบูต + ตัวบูต + ขอบพับบูต
        b.ball((x, -0.032, 0.024), (0.068, 0.104, 0.028), 'boot_sole', 4, 10, sq=0.72)
        b.ball((x, -0.028, 0.066), (0.066, 0.098, 0.048), boot, 5, 10, sq=0.74)
        b.limb([((x, 0.0, 0.070), 0.064), ((x, 0.0, 0.145), 0.066)], boot, 10, sq=0.80)
        b.limb([((x, 0.0, 0.132), 0.074), ((x, 0.0, 0.168), 0.078)], cuff, 10, lambda f: 0.94 + 0.08 * f, sq=0.80)

def chibi_arm(b, p0, p1, p2, sleeve_col, cuff_col, hand_col='skin', r=0.060):
    """แขน Chibi หนานุ่มแยกออกข้างตัว มีข้อมือและมือป้อมพร้อมนิ้วโป้ง"""
    p0, p1, p2 = Vector(p0), Vector(p1), Vector(p2)
    b.limb([(p0, r * 1.08), (p1, r * 0.98), (p1.lerp(p2, 0.72), r * 0.92)], sleeve_col, 8, lambda f: 0.90 + 0.12 * (1 - f), sq=0.84)
    c0, c1 = p1.lerp(p2, 0.65), p1.lerp(p2, 0.88)
    b.limb([(c0, r * 1.04), (c1, r * 1.06)], cuff_col, 8, sq=0.84)
    # มือป้อม + นิ้วโป้ง
    b.ball(p2, (0.052, 0.056, 0.054), hand_col, 5, 8, sq=0.78, smooth=True)
    side = -1 if p2.x > 0 else 1
    b.ball(p2 + Vector((side * 0.036, -0.028, 0.010)), (0.022, 0.026, 0.022), hand_col, 4, 6, smooth=True)

# =====================================================================
# ตัวที่ 1: ชาวบ้านชาย (G014-villagers.png #1)
# =====================================================================
def make_villager(ox):
    b = Builder('chibi_villager', ox)
    chibi_boots_and_legs(b, 'pants', 'boot', 'leather_l', spread=0.102)
    # เสื้อทูนิคผ้าลินินสีครีมอบอุ่น ป้อมไหล่กว้าง คอผ่าตัว V
    b.rings([
        ((0, 0, 0.225), 0.194, 0.148),
        ((0, 0, 0.300), 0.180, 0.140),
        ((0, 0, 0.380), 0.168, 0.132),
        ((0, 0, 0.480), 0.178, 0.136),
        ((0, 0, 0.560), 0.182, 0.134),
        ((0, 0, 0.610), 0.112, 0.095),
    ], 'linen', 12, light=lambda f: 0.88 + 0.14 * f, sq=0.76)
    # ขอบคอเสื้อ V-neck
    b.box((0, -0.132, 0.565), (0.072, 0.020, 0.068), 'skin_d', (0, 0, 0), 0.96)
    b.box((-0.044, -0.134, 0.575), (0.024, 0.022, 0.080), 'linen_d', (0, 22, 0), 0.94)
    b.box((0.044, -0.134, 0.575), (0.024, 0.022, 0.080), 'linen_d', (0, -22, 0), 0.94)
    # เข็มขัดหนัง + หัวเข็มขัดเงิน + ปลายสายเข็มขัดห้อย
    b.rings([((0, 0, 0.335), 0.178, 0.142), ((0, 0, 0.392), 0.178, 0.142)], 'leather', 12, sq=0.76)
    b.box((0, -0.148, 0.364), (0.062, 0.024, 0.060), 'steel_l', (0, 0, 0), 1.06)
    b.box((0, -0.152, 0.364), (0.028, 0.022, 0.028), 'leather_d', (0, 0, 0), 0.85)
    b.box((-0.058, -0.148, 0.312), (0.032, 0.018, 0.075), 'leather', (0, 12, 0), 0.92)
    # แขนกางออกธรรมชาติ
    chibi_arm(b, (-0.185, 0.0, 0.535), (-0.248, -0.010, 0.425), (-0.272, -0.022, 0.310), 'linen', 'linen_d', 'skin', 0.060)
    chibi_arm(b, (0.185, 0.0, 0.535), (0.248, -0.010, 0.425), (0.272, -0.022, 0.310), 'linen', 'linen_d', 'skin', 0.060)
    # หัว Chibi + ทรงผมน้ำตาลช่อหน้าม้ายุ่งน่ารัก (G014-villagers #1)
    hc = Vector((0, -0.004, 0.790))
    chibi_head(b, hc, 'hair_br', brow_tilt=3, smile=True)
    b.ball(hc + Vector((0, 0.022, 0.032)), (0.206, 0.188, 0.184), 'hair_br', 6, 12, -0.10, 1.0, lambda f: 0.88 + 0.16 * f, -10, sq=0.78)
    b.ball(hc + Vector((0, 0.075, -0.028)), (0.182, 0.135, 0.130), 'hair_br', 5, 10, sq=0.78)
    # ช่อหน้าม้า 6 ช่อ + ปอยผมชี้ด้านข้าง/ด้านบน
    for x0, z0, x1, z1, r0 in (
        (-0.140, 0.088, -0.155, -0.008, 0.050),
        (-0.082, 0.112, -0.102, 0.038, 0.052),
        (-0.020, 0.122, -0.045, 0.045, 0.054),
        (0.042, 0.120, 0.022, 0.042, 0.052),
        (0.102, 0.106, 0.118, 0.024, 0.048),
        (0.148, 0.080, 0.162, -0.012, 0.046),
    ):
        b.tuft(hc + Vector((x0, -0.128, z0)), hc + Vector((x1, -0.172, z1)), r0, 0.010, 'hair_br', 5)
    # ปอยผมตั้งยุ่งๆ แบบธรรมชาติ (เอียงด้านข้างไม่เหมือนหูแมว)
    b.tuft(hc + Vector((0.02, 0.01, 0.172)), hc + Vector((0.12, 0.03, 0.228)), 0.044, 0.010, 'hair_br', 5)
    b.tuft(hc + Vector((-0.04, 0.03, 0.170)), hc + Vector((0.03, 0.05, 0.222)), 0.040, 0.010, 'hair_br', 5)
    return b.finish()

# =====================================================================
# ตัวที่ 2: อัศวินหมวกกระบัง + โล่ดวงอาทิตย์ + ดาบ (G014-heroes.png #2)
# =====================================================================
def make_knight(ox):
    b = Builder('chibi_knight', ox)
    chibi_boots_and_legs(b, 'steel_d', 'steel', 'steel_l', spread=0.108, armored=True)
    # เสื้อเกราะแผ่นเหล็ก Low-Poly ขอบทอง + กระโปรงเกราะเอว (tassets)
    b.rings([
        ((0, 0, 0.280), 0.190, 0.150),
        ((0, 0, 0.360), 0.178, 0.142),
        ((0, 0, 0.460), 0.196, 0.154),
        ((0, 0, 0.560), 0.194, 0.148),
        ((0, 0, 0.615), 0.126, 0.106),
    ], 'steel', 10, light=lambda f: 0.86 + 0.18 * f, sq=0.72)
    # ขอบคอทอง + ขอบเอวทอง + อกสันกลาง
    b.rings([((0, 0, 0.578), 0.158, 0.128), ((0, 0, 0.614), 0.132, 0.110)], 'gold', 10, sq=0.74)
    b.rings([((0, 0, 0.348), 0.186, 0.150), ((0, 0, 0.396), 0.186, 0.150)], 'leather_d', 10, sq=0.74)
    b.box((0, -0.158, 0.372), (0.058, 0.024, 0.056), 'gold', (0, 0, 0), 1.08)
    # แผ่นเกราะสะโพกขอบทอง 4 ชิ้น
    for dx in (-0.095, 0.095):
        b.box((dx, -0.144, 0.295), (0.115, 0.028, 0.115), 'steel_l', (0, 0, -16 if dx > 0 else 16), 1.02)
        b.box((dx, -0.148, 0.242), (0.120, 0.032, 0.022), 'gold', (0, 0, -16 if dx > 0 else 16), 1.08)
    # ผ้าคลุมหลังสีน้ำเงิน
    b.box((0, 0.165, 0.380), (0.310, 0.036, 0.410), 'blue', (-8, 0, 0), 0.92)
    # เกราะไหล่ใหญ่ขอบทอง (iconic chunky knight pauldrons!)
    for d in (-1, 1):
        b.ball((d * 0.215, 0.0, 0.545), (0.115, 0.112, 0.092), 'steel_l', 5, 8, -0.25, 1.0, lambda f: 0.90 + 0.14 * f, sq=0.74)
        b.rings([((d * 0.215, 0.0, 0.515), 0.118, 0.115), ((d * 0.215, 0.0, 0.538), 0.118, 0.115)], 'gold', 8, sq=0.74)
    # แขนเกราะ: ขวาถือดาบชี้เฉียงลงหน้า ซ้ายถือโล่ดวงอาทิตย์
    chibi_arm(b, (-0.215, 0.0, 0.520), (-0.268, -0.040, 0.415), (-0.295, -0.115, 0.335), 'steel_d', 'gold', 'steel_l', 0.062)
    chibi_arm(b, (0.215, 0.0, 0.520), (0.268, -0.025, 0.420), (0.295, -0.065, 0.340), 'steel_d', 'gold', 'steel_l', 0.062)
    # ดาบอัศวินในมือขวา (ชี้เฉียงออกขวาหน้าตาม G014-heroes #2)
    sh = Vector((-0.295, -0.115, 0.335))
    sd = Vector((-0.65, -0.55, -0.52)).normalized()
    b.limb([(sh - sd * 0.14, 0.022), (sh + sd * 0.04, 0.022)], 'leather', 6)
    b.ball(sh - sd * 0.16, 0.034, 'gold', 4, 6)
    b.box(sh + sd * 0.05, (0.045, 0.20, 0.042), 'gold', (32, -36, 38), 1.08)
    b.limb([(sh + sd * 0.06, (0.016, 0.048)), (sh + sd * 0.44, (0.012, 0.042)), (sh + sd * 0.56, (0.004, 0.005))], 'steel_l', 4, lambda f: 1.04)
    # โล่กลมดวงอาทิตย์ทองบนแขนซ้าย (G014-heroes #2)
    sc_pt = Vector((0.335, -0.075, 0.365))
    u_sh, v_sh = Vector((0.25, 0.97, 0)).normalized(), Vector((0, 0, 1))
    n_sh = u_sh.cross(v_sh).normalized()
    b.rings([(sc_pt - n_sh * 0.025, 0.185, 0.185, u_sh, v_sh), (sc_pt, 0.182, 0.182, u_sh, v_sh)], 'steel_l', 12)
    b.rings([(sc_pt, 0.158, 0.158, u_sh, v_sh), (sc_pt + n_sh * 0.016, 0.156, 0.156, u_sh, v_sh)], 'blue', 12)
    b.rings([(sc_pt + n_sh * 0.016, 0.062, 0.062, u_sh, v_sh), (sc_pt + n_sh * 0.032, 0.046, 0.046, u_sh, v_sh)], 'gold', 10)
    for i in range(8):
        a = math.tau * i / 8.0
        p0 = sc_pt + n_sh * 0.022 + (u_sh * math.cos(a) + v_sh * math.sin(a)) * 0.056
        p1 = sc_pt + n_sh * 0.018 + (u_sh * math.cos(a) + v_sh * math.sin(a)) * 0.142
        b.tuft(p0, p1, 0.020, 0.004, 'gold', 4, 1.08)
    # หัว + หมวกเกราะกระบังตะแกรงเปิดเห็นตาชัดๆ + พู่แดงใหญ่ (ตาม G014-heroes #2!)
    hc = Vector((0, -0.004, 0.790))
    chibi_head(b, hc, 'hair_br', brow_tilt=0, smile=False)
    b.ball(hc + Vector((0, 0.012, 0.026)), (0.214, 0.194, 0.194), 'steel', 6, 12, -0.22, 1.0, lambda f: 0.88 + 0.16 * f, 0, sq=0.78)
    b.rings([(hc + Vector((0, 0.008, 0.048)), 0.218, 0.198), (hc + Vector((0, 0.008, 0.072)), 0.218, 0.198)], 'gold', 12, sq=0.78)
    # กระบังตะแกรงด้านบนเหนือตา เปิดช่องเห็นตาและแก้มชัดๆ
    b.box(hc + Vector((0, -0.178, 0.092)), (0.206, 0.052, 0.062), 'steel_l', (-8, 0, 0), 1.06)
    for vx in (-0.068, -0.034, 0.0, 0.034, 0.068):
        b.box(hc + Vector((vx, -0.204, 0.092)), (0.014, 0.014, 0.048), 'steel_d', (-8, 0, 0), 0.70)
    # การ์ดคางและแก้มสองข้าง
    b.box(hc + Vector((0, -0.168, -0.106)), (0.195, 0.048, 0.044), 'steel', (0, 0, 0), 0.96)
    for d in (-1, 1):
        b.box(hc + Vector((d * 0.175, -0.078, -0.032)), (0.036, 0.092, 0.135), 'steel', (0, 0, 0), 0.96)
    # พู่หงอนแดงโค้งสง่าบนยอดหมวก
    for i in range(6):
        t = i / 5.0
        b.tuft(hc + Vector((0, -0.04 + 0.20 * t, 0.215 + 0.05 * math.sin(t * 2.8))),
               hc + Vector((0, 0.02 + 0.28 * t, 0.310 + 0.04 * math.sin(t * 2.8) - 0.16 * t)),
               0.052, 0.018, 'red', 5, 1.04)
    return b.finish()

# =====================================================================
# ตัวที่ 3: จอมเวทเคราขาว + หมวกปลายงอ + คทาคริสตัล (G014-heroes.png #5)
# =====================================================================
def make_wizard(ox):
    b = Builder('chibi_wizard', ox)
    # รองเท้าโผล่ใต้ชายชุดคลุม
    for d in (-1, 1):
        b.ball((d * 0.100, -0.035, 0.042), (0.066, 0.100, 0.044), 'boot', 4, 8, sq=0.76)
    # ชุดคลุมยาวผ่าหน้าสีน้ำเงินทรง Low-Poly บานสวย
    b.rings([
        ((0, 0, 0.060), 0.258, 0.208),
        ((0, 0, 0.180), 0.232, 0.186),
        ((0, 0, 0.320), 0.198, 0.158),
        ((0, 0, 0.420), 0.182, 0.145),
        ((0, 0, 0.540), 0.188, 0.144),
        ((0, 0, 0.610), 0.120, 0.102),
    ], 'blue', 12, light=lambda f: 0.86 + 0.16 * f, sq=0.80)
    # แถบผ่าหน้าสีน้ำเงินอ่อน + เข็มขัดหนัง + ดาวฟ้าอ่อนชายกระโปรง
    b.box((0, -0.178, 0.225), (0.095, 0.055, 0.310), 'blue_l', (9, 0, 0), 0.96)
    b.box((0, -0.162, 0.480), (0.088, 0.040, 0.180), 'blue_d', (0, 0, 0), 0.94)
    b.rings([((0, 0, 0.355), 0.194, 0.154), ((0, 0, 0.405), 0.194, 0.154)], 'leather', 12, sq=0.80)
    b.box((0, -0.160, 0.380), (0.056, 0.022, 0.054), 'gold', (0, 0, 0), 1.06)
    for ang in (-52, -24, 24, 52):
        ra = math.radians(ang)
        b.box((0.246 * math.sin(ra), -0.198 * math.cos(ra), 0.130), (0.036, 0.018, 0.036), 'blue_l', (0, 45, -ang), 1.12)
    # แขนเสื้อคลุมกว้าง
    chibi_arm(b, (-0.192, 0.0, 0.535), (-0.258, -0.025, 0.425), (-0.285, -0.095, 0.340), 'blue', 'blue_l', 'skin', 0.068)
    chibi_arm(b, (0.192, 0.0, 0.535), (0.258, -0.012, 0.425), (0.282, -0.024, 0.310), 'blue', 'blue_l', 'skin', 0.068)
    # คทาไม้คดยอดคริสตัลฟ้าเรืองแสงในมือขวา (G014-heroes #5)
    sx, sy = -0.295, -0.105
    b.limb([((sx, sy, 0.01), 0.024), ((sx + 0.01, sy, 0.34), 0.026), ((sx - 0.01, sy - 0.01, 0.66), 0.028), ((sx + 0.02, sy - 0.02, 0.80), 0.024)], 'wood', 6)
    # ง่ามไม้โอบคริสตัลฟ้า
    b.tuft((sx + 0.01, sy - 0.02, 0.78), (sx - 0.05, sy - 0.04, 0.89), 0.022, 0.008, 'wood_d', 5)
    b.tuft((sx + 0.02, sy - 0.02, 0.78), (sx + 0.07, sy - 0.01, 0.88), 0.022, 0.008, 'wood_d', 5)
    # ผลึกคริสตัลฟ้าเหลี่ยมคม
    b.rings([
        ((sx + 0.01, sy - 0.02, 0.80), 0.012, 0.012),
        ((sx + 0.01, sy - 0.02, 0.89), 0.062, 0.056),
        ((sx + 0.01, sy - 0.02, 0.99), 0.006, 0.006),
    ], 'cyan', 6, light=lambda f: 1.04 + 0.14 * f)
    # หัว + คิ้วขาวหนา + เคราขาวยาวฟู + หมวกจอมเวทปีกกว้างปลายงอ!
    hc = Vector((0, -0.004, 0.790))
    chibi_head(b, hc, 'hair_white', brow_tilt=-4, smile=False)
    # หนวดและเคราขาวยาวเป็นช่อ Low-Poly
    b.ball(hc + Vector((0, -0.105, -0.125)), (0.148, 0.102, 0.118), 'hair_white', 5, 10, sq=0.78)
    for d in (-1, 1):
        b.tuft(hc + Vector((d * 0.018, -0.168, -0.052)), hc + Vector((d * 0.115, -0.156, -0.095)), 0.036, 0.012, 'hair_white', 5)
    b.tuft(hc + Vector((0, -0.140, -0.125)), hc + Vector((0, -0.165, -0.340)), 0.110, 0.018, 'hair_white', 6)
    b.tuft(hc + Vector((-0.075, -0.125, -0.115)), hc + Vector((-0.095, -0.148, -0.265)), 0.058, 0.014, 'hair_white', 5)
    b.tuft(hc + Vector((0.075, -0.125, -0.115)), hc + Vector((0.095, -0.148, -0.265)), 0.058, 0.014, 'hair_white', 5)
    # หมวกจอมเวทปีกกว้างแปดเหลี่ยมปลายงอ
    b.rings([
        (hc + Vector((0, 0, 0.088)), 0.195, 0.185),
        (hc + Vector((0, 0, 0.048)), 0.365, 0.345),
        (hc + Vector((0, 0, 0.074)), 0.365, 0.345),
        (hc + Vector((0, 0, 0.112)), 0.195, 0.185),
    ], 'blue', 10, (False, False))
    b.rings([
        (hc + Vector((0, 0.008, 0.095)), 0.200, 0.190),
        (hc + Vector((0, 0.016, 0.195)), 0.155, 0.148),
        (hc + Vector((0.025, 0.036, 0.300)), 0.100, 0.096),
        (hc + Vector((0.075, 0.082, 0.405)), 0.048, 0.046),
        (hc + Vector((0.125, 0.135, 0.445)), 0.008, 0.008),
    ], 'blue', 8, light=lambda f: 0.90 + 0.14 * f)
    b.rings([(hc + Vector((0, 0.008, 0.102)), 0.206, 0.196), (hc + Vector((0, 0.010, 0.142)), 0.192, 0.182)], 'blue_d', 8, (False, False))
    return b.finish()

# =====================================================================
# ตัวที่ 4: คนแคระค้อนศึก + เคราเปียคู่ + เกราะไหล่หมุด (G014-heroes.png #8)
# =====================================================================
def make_dwarf(ox):
    b = Builder('chibi_dwarf', ox)
    # คนแคระตัวเตี้ยล่ำกว่าเล็กน้อย (กว้างและบึกบึน)
    chibi_boots_and_legs(b, 'pants_blue', 'boot', 'leather_d', spread=0.118)
    # เสื้อกั๊กหนังบึกบึนทับเสื้อสีน้ำเงิน
    b.rings([
        ((0, 0, 0.205), 0.222, 0.168),
        ((0, 0, 0.285), 0.208, 0.160),
        ((0, 0, 0.365), 0.200, 0.155),
        ((0, 0, 0.460), 0.214, 0.162),
        ((0, 0, 0.540), 0.212, 0.156),
        ((0, 0, 0.590), 0.132, 0.112),
    ], 'leather', 10, light=lambda f: 0.88 + 0.14 * f, sq=0.74)
    # ชายเสื้อฟ้าโผล่ใต้เสื้อกั๊ก
    b.rings([((0, 0, 0.185), 0.226, 0.172), ((0, 0, 0.228), 0.220, 0.166)], 'pants_blue', 10, sq=0.74)
    # เข็มขัดใหญ่หัวเข็มขัดเหล็กบึกบึน
    b.rings([((0, 0, 0.310), 0.212, 0.166), ((0, 0, 0.372), 0.212, 0.166)], 'leather_d', 10, sq=0.74)
    b.box((0, -0.172, 0.342), (0.078, 0.028, 0.072), 'steel_l', (0, 0, 0), 1.06)
    b.box((0, -0.176, 0.342), (0.036, 0.024, 0.034), 'leather_d', (0, 0, 0), 0.82)
    # เกราะไหล่เหล็กมีหมุดฝั่งซ้าย (+X) ตาม G014-heroes #8!
    b.ball((0.232, 0.0, 0.525), (0.125, 0.120, 0.098), 'steel', 5, 8, -0.25, 1.0, lambda f: 0.90 + 0.14 * f, sq=0.74)
    for ang in (-45, 0, 45):
        ra = math.radians(ang)
        b.ball((0.232 + 0.105 * math.cos(ra), 0.105 * math.sin(ra), 0.510), 0.020, 'steel_l', 3, 6)
    # แขนล่ำ (ซ้ายห้อยเท่ๆ ใส่ปลอกแขนหนัง ขวายกจับค้อนศึกพาดบ่า!)
    chibi_arm(b, (0.225, 0.0, 0.500), (0.282, -0.015, 0.395), (0.305, -0.028, 0.285), 'skin', 'leather_d', 'skin', 0.072)
    chibi_arm(b, (-0.225, 0.0, 0.500), (-0.295, -0.035, 0.545), (-0.255, -0.075, 0.635), 'skin', 'leather_d', 'skin', 0.072)
    # ค้อนศึกใหญ่พาดบ่าขวา (G014-heroes #8!)
    h_hand = Vector((-0.255, -0.075, 0.635))
    h_dir = Vector((0.88, 0.34, 0.34)).normalized()
    b.limb([(h_hand - h_dir * 0.12, 0.026), (h_hand + h_dir * 0.66, 0.028)], 'wood', 6)
    h_top = h_hand + h_dir * 0.60
    b.box(h_top, (0.165, 0.165, 0.27), 'steel', (14, 24, -18), 1.02)
    b.box(h_top + Vector((0, 0, 0.125)), (0.185, 0.185, 0.045), 'steel_l', (14, 24, -18), 1.08)
    b.box(h_top - Vector((0, 0, 0.125)), (0.185, 0.185, 0.045), 'steel_l', (14, 24, -18), 0.94)
    # หัวคนแคระ + ผมส้มถัก + คิ้วหนาเข้ม + เคราเปียคู่ยาวผูกปลอกเหล็ก!
    hc = Vector((0, -0.004, 0.745))
    chibi_head(b, hc, 'hair_ginger', brow_tilt=-10, smile=False)
    b.ball(hc + Vector((0, 0.018, 0.036)), (0.206, 0.186, 0.174), 'hair_ginger', 5, 10, 0.02, 1.0, lambda f: 0.90 + 0.14 * f, -8, sq=0.78)
    # เคราส้มหนามาก + หนวดหนา + เปียเคราคู่ยาวลงมาบนหน้าอก
    b.ball(hc + Vector((0, -0.108, -0.115)), (0.168, 0.112, 0.125), 'hair_ginger', 5, 10, sq=0.76)
    for d in (-1, 1):
        b.tuft(hc + Vector((d * 0.016, -0.172, -0.048)), hc + Vector((d * 0.125, -0.155, -0.088)), 0.042, 0.016, 'hair_ginger', 5)
        # เปียเครา 3 ข้อ + ห่วงรัดเหล็ก + ปลายพู่
        for i in range(3):
            b.ball(hc + Vector((d * 0.068, -0.166 - 0.008 * i, -0.155 - 0.052 * i)), (0.044, 0.040, 0.038), 'hair_ginger', 4, 6, sq=0.78)
        b.rings([(hc + Vector((d * 0.068, -0.182, -0.285)), 0.034, 0.034), (hc + Vector((d * 0.068, -0.182, -0.312)), 0.032, 0.032)], 'steel_l', 8)
        b.tuft(hc + Vector((d * 0.068, -0.182, -0.308)), hc + Vector((d * 0.068, -0.186, -0.375)), 0.034, 0.010, 'hair_ginger', 5)
    return b.finish()

make_villager(-1.8)
make_knight(-0.6)
make_wizard(0.6)
make_dwarf(1.8)

bpy.ops.export_scene.gltf(filepath=OUT_GLB, export_materials='EXPORT', export_vertex_color='ACTIVE')
print('chibi_proto exported ->', OUT_GLB, '| objects:', [o.name for o in bpy.data.objects])
