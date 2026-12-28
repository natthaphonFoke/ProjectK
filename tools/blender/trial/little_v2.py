"""โมเดลชาวบ้านและฮีโร่สไตล์ Chibi Low-Poly (little_v2) ตามภาพอ้างอิง G014-heroes.png, G014-villagers.png และ G014-jobs-1/2/3.png
รันจากโฟลเดอร์หลักของโปรเจค: model-python tools/blender/trial/little_v2.py
ส่งออกไปที่ assets/incoming/little_v2.glb (ไม่ทับ assets/models/little.glb ของเดิม เพื่อให้ Claude ตรวจและสลับใช้ได้ทันที)
ใช้โครงกระดูก ท่าแอนิเมชัน 11 ท่า ชื่อชิ้นส่วน 42 ชิ้น และช่องสี person.gdshader ตรงกับ little.glb 100%"""
import bpy, bmesh, math, os, sys
import numpy as np
from mathutils import Vector, Matrix

OUT_GLB = os.path.abspath('assets/incoming/little_v2.glb')

CF, GROUND, S = 290, 1037, 0.95 / 890
SIDE = 712
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.fps = 24

COLORS = ['skin', 'cloth', 'trousers', 'hair', 'boots', 'leather', 'wood', 'iron', 'straw', 'eye', 'cheek', 'accent', 'white', 'felt']
def tone(name, light=1.0): return ((COLORS.index(name) + 0.5) / 16.0, light)
def world(x, y, row): return ((x - CF) * S, -(y - SIDE) * S, (GROUND - row) * S)
def mix(x, a, b): return max(0.0, min(1.0, (x - a) / (b - a)))
def mixw(a, b, k): return {g: a.get(g, 0) * (1 - k) + b.get(g, 0) * k for g in set(a) | set(b)}

V, F, UV, W = [], [], [], []

def rings(rows, color, weight, n=12, close=(True, True), light=None, sq=1.0):
    """sq < 1.0 ทำหน้าตัดเป็นสี่เหลี่ยมมน (squircle) ให้ดูเป็น Chibi Low-Poly อบอุ่น"""
    b = len(V)
    for i, row in enumerate(rows):
        c, rx, ry = row[:3]
        u, v = row[3:] if len(row) > 3 else (Vector((1, 0, 0)), Vector((0, 1, 0)))
        for k in range(n):
            t = 2 * math.pi * k / n
            ct, st = math.cos(t), math.sin(t)
            if sq != 1.0:
                ct = math.copysign(abs(ct) ** sq, ct)
                st = math.copysign(abs(st) ** sq, st)
            p = Vector(c) + u * rx * ct + v * ry * st
            V.append(tuple(p))
            W.append(weight(p, i / max(1, len(rows) - 1)))
    lit = light or (lambda f: 1.0)
    for i in range(len(rows) - 1):
        for k in range(n):
            j = (k + 1) % n
            F.append((b + i * n + k, b + i * n + j, b + i * n + n + j, b + i * n + n + k))
            a, z = lit(i / max(1, len(rows) - 1)), lit((i + 1) / max(1, len(rows) - 1))
            UV.append([tone(color, a), tone(color, a), tone(color, z), tone(color, z)])
    for i, on in ((0, close[0]), (len(rows) - 1, close[1])):
        if on:
            F.append(tuple(b + i * n + k for k in range(n)))
            UV.append([tone(color, lit(i / max(1, len(rows) - 1)))] * n)

def ball(c, r, color, weight, lat=7, n=12, z0=-1, z1=1, light=None, tilt=None, sq=1.0):
    rows = []
    for i in range(lat + 1):
        a = math.asin(z0) + (math.asin(z1) - math.asin(z0)) * i / lat
        q = max(0.02, math.cos(a))
        sz = math.sin(a)
        if sq != 1.0:
            q = max(0.02, q ** (0.5 + 0.5 * sq))
            sz = math.copysign(abs(sz) ** sq, sz)
        o = Vector((0, 0, r[2] * sz))
        m = Matrix.Rotation(math.radians(tilt or 0), 3, 'X')
        rows.append((Vector(c) + m @ o, r[0] * q, r[1] * q, m @ Vector((1, 0, 0)), m @ Vector((0, 1, 0))))
    rings(rows, color, weight, n, light=light, sq=sq)

def limb(points, color, weight, n=8, light=None):
    rows = []
    for i, (p, r) in enumerate(points):
        a = Vector(points[max(0, i - 1)][0])
        b = Vector(points[min(len(points) - 1, i + 1)][0])
        d = (b - a).normalized()
        ref = Vector((0, 1, 0)) if abs(d.y) < 0.92 else Vector((1, 0, 0))
        u = d.cross(ref).normalized()
        rows.append((Vector(p), r, r, u, u.cross(d)))
    rings(rows, color, weight, n, light=light)

def tuft(p0, p1, r0, r1, color, weight, n=5, lit=1.0):
    """ช่อผม/หงอน/เคราปลายแหลมแบบ Low-Poly (แทนลูกบอลเรียงเม็ด)"""
    p0, p1 = Vector(p0), Vector(p1)
    mid = p0.lerp(p1, 0.45)
    limb([(p0, r0), (mid, r0 * 0.88), (p1, max(0.004, r1))], color, weight, n, lambda f: lit * (0.90 + 0.14 * (1 - f)))

def box_t(center, size, color, weight, light=1.0, rot=None):
    cx, cy, cz = center
    sx, sy, sz = size[0] / 2, size[1] / 2, size[2] / 2
    m = rot or Matrix.Identity(3)
    b = len(V)
    for dx in (-sx, sx):
        for dy in (-sy, sy):
            for dz in (-sz, sz):
                p = Vector((cx, cy, cz)) + m @ Vector((dx, dy, dz))
                V.append(tuple(p))
                W.append(weight(p, 0.5))
    faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    for f in faces:
        F.append(tuple(b + i for i in f))
        UV.append([tone(color, light)] * 4)

HEAD = lambda p, f=0: {'head': 1}
SPINE = lambda p, f=0: {'spine': 1}
def cloth(p, f=0):
    up = mix(p.z, 0.44, 0.60)
    low = (1 - mix(p.z, 0.24, 0.44)) * 0.75
    c = mix(p.x, -0.10, 0.10)
    return {'spine': up, 'hips': (1 - up) * (1 - low), 'thighL': (1 - up) * low * c, 'thighR': (1 - up) * low * (1 - c)}

def rows_of(t): return [((0, y, z), x, d) for z, x, d, y in t]
def front_arc(z, x, y, w, o=0.006, segs=6):
    return [Vector((x * math.sin(t), -(y + o) * math.cos(t), z)) for t in [w * (k / segs - 0.5) * 2 for k in range(segs + 1)]]

# =====================================================================
# 1. BODY — สัดส่วน Chibi Low-Poly ตาม G014-villagers & G014-heroes
# =====================================================================
for s, d in (('R', -1), ('L', 1)):
    hip = Vector(world(290 + d * 54, 720, 635))
    knee = Vector(world(290 + d * 68, 712, 800))
    foot = Vector(world(290 + d * 80, 700, 985))
    def wl(p, f, s=s):
        k = mix(-p.z, -0.29, -0.21)
        return {'thigh' + s: 1 - k, 'shin' + s: k}
    # ขาป้อมน่ารักสไตล์ Chibi
    limb([(hip, 0.080), (hip.lerp(knee, 0.5), 0.075), (knee, 0.068), (knee.lerp(foot, 0.5), 0.062), (foot, 0.060)], 'trousers', wl, 10, lambda f: 1.0 - 0.22 * f)
    # บูตหนังขอบพับแบบ Low-Poly พร้อมพื้นรองเท้าชัด
    wsh = lambda p, f, s=s: {'shin' + s: 1}
    limb([(foot + Vector((0, 0, 0.125)), 0.076), (foot + Vector((0, 0, 0.098)), 0.080), (foot + Vector((0, 0, 0.082)), 0.068)], 'leather', wsh, 10, lambda f: 0.94 + 0.06 * f)
    limb([(foot + Vector((0, 0, 0.086)), 0.068), (foot + Vector((0, 0, 0.045)), 0.066), (foot, 0.066), (foot - Vector((0, 0, 0.032)), 0.064)], 'boots', wsh, 10)
    ball(foot + Vector((0, -0.042, -0.012)), (0.068, 0.106, 0.054), 'boots', wsh, 5, 10, light=lambda f: 0.80 + 0.20 * f, sq=0.78)

# ลำตัวเสื้อทูนิค Chibi (ทรงป้อมอบอุ่น หน้าตัด squircle มนสวย)
rings(rows_of([
    (0.258, 0.174, 0.146, 0), (0.268, 0.198, 0.168, 0), (0.335, 0.190, 0.160, 0),
    (0.425, 0.176, 0.150, 0), (0.505, 0.170, 0.144, -0.003), (0.585, 0.164, 0.138, -0.004),
    (0.665, 0.154, 0.128, -0.002), (0.728, 0.134, 0.112, 0), (0.772, 0.096, 0.084, 0), (0.808, 0.066, 0.060, 0)
]), 'cloth', cloth, 14, light=lambda f: 0.82 + 0.18 * min(1, f * 2), sq=0.84)
# คอเสื้อเปิดรูปตัว V สีอ่อน + คอสีเนื้อ
rings(rows_of([(0.734, 0.138, 0.118, -0.004), (0.768, 0.112, 0.096, -0.004), (0.790, 0.082, 0.072, -0.002)]), 'white', SPINE, 12, (False, False), lambda f: 0.94 + 0.06 * f, sq=0.88)
rings(rows_of([(0.775, 0.064, 0.058, -0.004), (0.835, 0.068, 0.062, -0.004)]), 'skin', HEAD, 10, (False, False))
# เข็มขัดหนังหนาพร้อมหัวเข็มขัดเหลี่ยมเหล็ก + กระเป๋าคาดเอวข้างขวา (ตาม G014-villagers)
rings(rows_of([(0.448, 0.178, 0.154, 0), (0.456, 0.186, 0.162, 0), (0.498, 0.184, 0.160, 0), (0.506, 0.174, 0.150, 0)]), 'leather', cloth, 14, sq=0.84)
box_t((0.0, -0.168, 0.478), (0.054, 0.022, 0.052), 'iron', cloth, 1.06)
box_t((0.0, -0.172, 0.478), (0.026, 0.020, 0.026), 'leather', cloth, 0.78)
box_t((-0.152, -0.088, 0.432), (0.064, 0.044, 0.074), 'leather', cloth, 0.96, Matrix.Rotation(math.radians(-26), 3, 'Z'))
box_t((-0.162, -0.106, 0.452), (0.016, 0.012, 0.016), 'straw', cloth, 1.05, Matrix.Rotation(math.radians(-26), 3, 'Z'))

# แขนป้อมน่ารัก + ข้อมือพับ + มือ Chibi
for s, d in (('R', -1), ('L', 1)):
    a = Vector(world(290 + d * 102, 690, 338))
    b = Vector(world(290 + d * 150, 662, 500))
    c = Vector(world(290 + d * 204, 704, 612))
    def wa(p, f, s=s):
        k = mix(-p.z, -0.62, -0.55)
        t = 1 - mix(-p.z, -0.76, -0.70)
        return {'spine': t * 0.35 * (1 - k), 'arm' + s: (1 - t * 0.35) * (1 - k), 'fore' + s: k}
    limb([(a + Vector((-d * 0.03, 0, 0.015)), 0.040), (a, 0.062), (a.lerp(b, 0.5), 0.064), (b, 0.062), (b.lerp(c, 0.5), 0.060), (c, 0.062)], 'cloth', wa, 10, lambda f: 1.0 - 0.12 * f)
    cuff0 = b.lerp(c, 0.78)
    limb([(cuff0, 0.066), (c, 0.068)], 'leather', lambda p, f, s=s: {'fore' + s: 1}, 10, lambda f: 0.92)
    e = c + (c - b).normalized() * 0.032
    ball(e, (0.050, 0.048, 0.048), 'skin', lambda p, f, s=s: {'fore' + s: 1}, 5, 10, sq=0.84)

# หัว Chibi ทรงหน้ากลมมนคางนุ่ม (squircle) + จมูกสีเนื้อเล็กน่ารัก + ตาเม็ดถั่ว + คิ้วชัด!
HC = Vector((0, -0.008, 0.912))
ball(HC, (0.168, 0.152, 0.156), 'skin', HEAD, 8, 16, light=lambda f: 0.88 + 0.12 * min(1, f * 2.4), sq=0.84)
# จมูกปุ่มสีเนื้อเล็กๆ น่ารัก (ไม่ใช้จมูกบอลแดงใหญ่!)
ball(HC + Vector((0, -0.154, -0.022)), (0.017, 0.018, 0.015), 'skin', HEAD, 4, 8, light=lambda f: 0.96)
for d in (-1, 1):
    # ตาเม็ดถั่วดำคมชัด
    ball(HC + Vector((d * 0.058, -0.142, 0.004)), (0.016, 0.010, 0.025), 'eye', HEAD, 5, 8)
    # คิ้วหนาน่ารักแบบ Low-Poly
    box_t(HC + Vector((d * 0.056, -0.138, 0.046)), (0.044, 0.014, 0.016), 'hair', HEAD, 0.96, Matrix.Rotation(math.radians(-d * 6), 3, 'Z'))
    # แก้มชมพูอ่อนแนบผิวไม่ปูด
    ball(HC + Vector((d * 0.094, -0.124, -0.034)), (0.024, 0.009, 0.015), 'cheek', HEAD, 4, 8)
    # หูกลมน่ารัก
    ball(HC + Vector((d * 0.164, 0.002, -0.010)), (0.022, 0.028, 0.034), 'skin', HEAD, 4, 8)

PARTS = {'body': (0, len(V))}
def part(name):
    a = max(b for _, b in PARTS.values())
    PARTS[name] = (a, len(V))

def hair_cap(r, z0=-0.06, color='hair', push=(0, 0.014, 0.018), tilt=-12):
    ball(HC + Vector(push), r, color, HEAD, 6, 14, z0, 1.0, lambda f: 0.86 + 0.16 * f, tilt, sq=0.84)

# =====================================================================
# 2. ทรงผมและหนวดแบบแกะเป็นช่อ Low-Poly (ตาม G014-villagers & G014-heroes)
# =====================================================================
# hair_short: ผมสั้นหน้าม้าแฉกปอยผม (ตามชาวบ้านชายและฮีโร่ 1)
hair_cap((0.180, 0.168, 0.164), -0.08)
ball(HC + Vector((0, 0.055, -0.030)), (0.160, 0.124, 0.115), 'hair', HEAD, 5, 12, sq=0.82)
# ช่อผมหน้าม้า 5 ช่อ + จอนข้าง 2 ช่อ + ปอยผมตั้งยอดหัว (เก็บโคนช่อให้ไม่ทะลุขอบหมวก)
for dx, dz, tx, tz, r0 in (
    (-0.108, 0.072, -0.118, 0.008, 0.040),
    (-0.054, 0.082, -0.060, 0.028, 0.042),
    (0.004, 0.086, -0.008, 0.032, 0.044),
    (0.062, 0.080, 0.070, 0.026, 0.041),
    (0.114, 0.070, 0.122, 0.008, 0.038),
):
    tuft(HC + Vector((dx, -0.120, dz)), HC + Vector((tx, -0.150, tz)), r0, 0.010, 'hair', HEAD, 5)
for d in (-1, 1):
    tuft(HC + Vector((d * 0.148, -0.062, 0.042)), HC + Vector((d * 0.154, -0.078, -0.055)), 0.038, 0.012, 'hair', HEAD, 5)
    tuft(HC + Vector((d * 0.04, 0.02, 0.148)), HC + Vector((d * 0.095, 0.045, 0.180)), 0.034, 0.008, 'hair', HEAD, 5)
part('hair_short')

# hair_bun: ผมแสกกลางมัดหางม้า/มวยสูงน่ารัก (ตามชาวบ้านหญิง #2 & #6 ใน G014-villagers)
hair_cap((0.180, 0.168, 0.164), -0.04)
ball(HC + Vector((0, 0.052, -0.025)), (0.158, 0.120, 0.112), 'hair', HEAD, 5, 12, sq=0.82)
for d in (-1, 1):
    tuft(HC + Vector((d * 0.025, -0.122, 0.105)), HC + Vector((d * 0.125, -0.140, 0.018)), 0.048, 0.016, 'hair', HEAD, 5)
    tuft(HC + Vector((d * 0.148, -0.058, 0.042)), HC + Vector((d * 0.156, -0.072, -0.065)), 0.038, 0.012, 'hair', HEAD, 5)
# หางม้า/มวยสูงด้านหลังพร้อมยางรัดผม
rings([(HC + Vector((0, 0.125, 0.110)), 0.046, 0.046), (HC + Vector((0, 0.138, 0.120)), 0.048, 0.048)], 'accent', HEAD, 10, (False, False))
ball(HC + Vector((0, 0.165, 0.135)), (0.078, 0.074, 0.072), 'hair', HEAD, 5, 10, sq=0.85)
tuft(HC + Vector((0, 0.185, 0.105)), HC + Vector((0.02, 0.225, -0.065)), 0.064, 0.018, 'hair', HEAD, 6)
part('hair_bun')

# hair_long: ผมยาวสยายเป็นลอนสวย (ตามฮีโร่ 3 เจ้าหญิงผมทองใน G014-heroes!)
hair_cap((0.182, 0.170, 0.166), -0.06)
for d in (-1, 1):
    tuft(HC + Vector((d * 0.022, -0.122, 0.106)), HC + Vector((d * 0.132, -0.142, 0.012)), 0.050, 0.016, 'hair', HEAD, 5)
    # ปอยผมข้างแก้มยาวลงมาถึงไหล่
    tuft(HC + Vector((d * 0.158, -0.042, 0.045)), HC + Vector((d * 0.172, -0.060, -0.220)), 0.048, 0.022, 'hair', lambda p, f: mixw({'head': 1}, {'spine': 1}, 0.35), 6)
rings([
    ((0, 0.070, 0.56), 0.145, 0.058),
    ((0, 0.078, 0.66), 0.172, 0.075),
    ((0, 0.072, 0.78), 0.184, 0.095),
    ((0, 0.055, 0.92), 0.182, 0.118),
], 'hair', lambda p, f: mixw({'spine': 1}, {'head': 1}, 0.42 + 0.58 * f), 12, light=lambda f: 0.84 + 0.16 * f, sq=0.82)
part('hair_long')

# hair_braids: ผมเปียคู่/แกละคู่ (ตามเด็กหญิงใน G014-villagers และคนเลี้ยงแกะใน G014-jobs-2)
hair_cap((0.180, 0.168, 0.164), -0.04)
for d in (-1, 1):
    tuft(HC + Vector((d * 0.022, -0.122, 0.104)), HC + Vector((d * 0.125, -0.140, 0.016)), 0.048, 0.015, 'hair', HEAD, 5)
    for i in range(4):
        ball(HC + Vector((d * (0.170 - 0.004 * i), -0.018 - 0.012 * i, -0.048 - 0.054 * i)), (0.040, 0.038, 0.038), 'hair', lambda p, f, i=i: mixw({'head': 1}, {'spine': 1}, 0.14 * i), 4, 8, sq=0.82)
    tuft(HC + Vector((d * 0.156, -0.062, -0.255)), HC + Vector((d * 0.165, -0.078, -0.335)), 0.032, 0.012, 'hair', SPINE, 5)
    ball(HC + Vector((d * 0.156, -0.062, -0.252)), (0.024, 0.024, 0.022), 'accent', SPINE, 4, 8)
part('hair_braids')

# beard: เคราคนแคระ/จอมเวท Low-Poly หนาฟูพร้อมเปียเคราคู่ผูกห่วงทอง (ตามฮีโร่ 5 & 8 ใน G014-heroes!)
ball(HC + Vector((0, -0.088, -0.110)), (0.132, 0.092, 0.118), 'hair', HEAD, 5, 10, light=lambda f: 0.86 + 0.14 * f, sq=0.78)
for d in (-1, 1):
    tuft(HC + Vector((d * 0.014, -0.154, -0.052)), HC + Vector((d * 0.095, -0.145, -0.085)), 0.032, 0.012, 'hair', HEAD, 5)
    # เปียเคราคู่ยาวลงมาถึงหน้าอกพร้อมปลอกรัดทอง
    tuft(HC + Vector((d * 0.055, -0.146, -0.145)), HC + Vector((d * 0.062, -0.168, -0.305)), 0.044, 0.016, 'hair', lambda p, f: mixw({'head': 1}, {'spine': 1}, 0.35), 6)
    rings([(HC + Vector((d * 0.060, -0.162, -0.245)), 0.030, 0.030), (HC + Vector((d * 0.061, -0.165, -0.268)), 0.028, 0.028)], 'straw', SPINE, 8, (False, False))
part('beard')

# =====================================================================
# 3. หมวกชาวบ้าน & อาชีพแบบ Low-Poly (ตาม G014-heroes & G014-jobs)
# =====================================================================
def brim(z, r0, r1, h, color, sag=0.024, sides=8):
    rings([(HC + Vector((0, 0, z)), r0, r0), (HC + Vector((0, 0, z - sag)), r1, r1), (HC + Vector((0, 0, z - sag + h)), r1, r1), (HC + Vector((0, 0, z + h * 1.6)), r0, r0)], color, HEAD, sides, (False, False))

# hat_straw: หมวกฟางแปดเหลี่ยม Low-Poly (ตามฮีโร่ 7 ใน G014-heroes และชาวนาใน G014-jobs-3!)
brim(0.078, 0.176, 0.315, 0.018, 'straw', 0.036, sides=8)
rings([(HC + Vector((0, 0, 0.072)), 0.186, 0.180), (HC + Vector((0, 0, 0.150)), 0.152, 0.146), (HC + Vector((0, 0, 0.222)), 0.076, 0.074)], 'straw', HEAD, 8, (False, True), lambda f: 0.88 + 0.14 * f)
rings([(HC + Vector((0, 0, 0.082)), 0.190, 0.184), (HC + Vector((0, 0, 0.114)), 0.180, 0.174)], 'leather', HEAD, 8, (False, False))
part('hat_straw')

# hat_knit: หมวกไหมพรมคนตัดไม้ (ตามคนตัดไม้ใน G014-jobs-2!)
hair_cap((0.186, 0.176, 0.184), -0.02, 'felt', (0, 0.012, 0.032), -10)
rings([(HC + Vector((0, 0.010, 0.032)), 0.184, 0.176), (HC + Vector((0, 0.010, 0.040)), 0.198, 0.190), (HC + Vector((0, 0.010, 0.080)), 0.198, 0.190), (HC + Vector((0, 0.010, 0.088)), 0.184, 0.176)], 'felt', HEAD, 12, light=lambda f: 0.85)
part('hat_knit')

# hat_hunter: หมวกพรานขอบพับปีก + ขนนกชัด (ตามพรานใน G014-jobs-1!)
rings([(HC + Vector((0, 0.01, 0.052)), 0.180, 0.174), (HC + Vector((0, -0.008, 0.062)), 0.212, 0.236), (HC + Vector((0, 0.004, 0.090)), 0.188, 0.194), (HC + Vector((0, 0.024, 0.168)), 0.142, 0.140), (HC + Vector((0, 0.044, 0.238)), 0.056, 0.088), (HC + Vector((0, 0.058, 0.264)), 0.014, 0.038)], 'felt', HEAD, 10)
rings([(HC + Vector((0, 0.006, 0.058)), 0.194, 0.204), (HC + Vector((0, 0.006, 0.082)), 0.190, 0.196)], 'leather', HEAD, 10, (False, False))
tuft(HC + Vector((0.165, 0.035, 0.115)), HC + Vector((0.265, 0.145, 0.305)), 0.036, 0.008, 'white', HEAD, 5)
part('hat_hunter')

# hat_miner: หมวกคนเหมืองเหล็กพร้อมไฟฉายหน้าผากเด่น (ตามคนขุดเหมืองใน G014-jobs-2!)
hair_cap((0.192, 0.184, 0.178), -0.04, 'iron', (0, 0.010, 0.018), -6)
brim(0.028, 0.186, 0.228, 0.018, 'iron', 0.020, sides=10)
box_t(HC + Vector((0, -0.192, 0.098)), (0.058, 0.038, 0.058), 'iron', HEAD, 0.90)
ball(HC + Vector((0, -0.212, 0.098)), (0.028, 0.014, 0.028), 'straw', HEAD, 4, 8, light=lambda f: 1.15)
part('hat_miner')

# apron (ผ้ากันเปื้อนช่าง/แม่ครัวมีกระเป๋า) & scarf
b = len(V)
ap = [(0.268, 0.200, 0.170, 0.85), (0.36, 0.190, 0.162, 0.85), (0.45, 0.184, 0.162, 0.80), (0.52, 0.180, 0.158, 0.62), (0.62, 0.162, 0.138, 0.55), (0.70, 0.144, 0.122, 0.42)]
for z, x, y, w in ap:
    for p in front_arc(z, x, y, w, 0.008):
        V.append(tuple(p)); W.append(cloth(p))
for i in range(len(ap) - 1):
    for k in range(6):
        F.append((b + i * 7 + k, b + i * 7 + k + 1, b + i * 7 + 8 + k, b + i * 7 + 7 + k))
        UV.append([tone('white', 0.92 + 0.02 * i)] * 4)
box_t((0.0, -0.176, 0.372), (0.102, 0.022, 0.078), 'leather', cloth, 0.92)
part('apron')

rings(rows_of([(0.736, 0.124, 0.110, -0.004), (0.750, 0.148, 0.132, -0.006), (0.788, 0.142, 0.128, -0.006), (0.806, 0.112, 0.102, -0.004)]), 'accent', SPINE, 12)
tuft((0.055, -0.138, 0.745), (0.068, -0.148, 0.615), 0.036, 0.022, 'accent', SPINE, 5)
part('scarf')

# hood, mask, bandage (โจรและคนเจ็บ)
def make_hood(r, color, tip, trim=None, lit=lambda f: 0.72 + 0.28 * f, sides=12):
    X, Y = Vector((1, 0, 0)), Vector((0, 0, 1))
    c = HC + Vector((0, 0.012, 0.006))
    rows = []
    for i in range(9):
        t = math.radians(8 + 15.0 * i)
        q = math.sin(t)
        y = math.cos(t)
        rows.append((c + Vector((0, r * y, tip * max(0, y) ** 2 + 0.008)), r * q * 1.03, r * q * 1.04, X, Y))
    y = rows[-1][0]
    rows += [(y + Vector((0, -0.012, 0)), r * 0.82, r * 0.83, X, Y), (y + Vector((0, 0.004, 0)), r * 0.68, r * 0.68, X, Y)]
    rings(rows, color, HEAD, sides, (True, False), lit, sq=0.88)
    if trim:
        rings([(y + Vector((0, 0.014, 0)), r * 0.93, r * 0.94, X, Y), (y + Vector((0, -0.012, 0)), r * 0.92, r * 0.93, X, Y), (y + Vector((0, -0.018, 0)), r * 0.82, r * 0.83, X, Y)], trim, HEAD, sides, (False, False), sq=0.88)

make_hood(0.204, 'felt', 0.05)
rings(rows_of([(0.688, 0.164, 0.142, 0.004), (0.738, 0.190, 0.164, 0.006), (0.782, 0.180, 0.158, 0.008), (0.822, 0.148, 0.134, 0.014)]), 'felt', SPINE, 12, (False, True), lambda f: 0.74 + 0.26 * f)
part('hood')

b = len(V)
mk = [(0.745, 0.096, 0.122), (0.800, 0.138, 0.140), (0.848, 0.168, 0.154), (0.888, 0.172, 0.158)]
for z, x, y in mk:
    for p in front_arc(z, x, y, 1.05, 0.008):
        V.append(tuple(p)); W.append({'head': 1})
for i in range(3):
    for k in range(6):
        F.append((b + i * 7 + k, b + i * 7 + k + 1, b + i * 7 + 8 + k, b + i * 7 + 7 + k))
        UV.append([tone('accent', 0.78 + 0.09 * i)] * 4)
part('mask')

rings([(HC + Vector((0, 0.004, 0.048)), 0.172, 0.158), (HC + Vector((0, 0.004, 0.056)), 0.182, 0.168), (HC + Vector((0, 0.006, 0.094)), 0.178, 0.164), (HC + Vector((0, 0.006, 0.102)), 0.166, 0.152)], 'white', HEAD, 14, sq=0.84)
ball(HC + Vector((0.162, -0.02, 0.074)), (0.024, 0.032, 0.028), 'white', HEAD, 4, 8, light=lambda f: 0.88)
part('bandage')

# =====================================================================
# 4. HERO GEAR — ตรงตาม G014-heroes.png ทุกอาชีพ (Low-Poly Chibi คมชัด!)
# =====================================================================
def sheet_cloth(rows, color, weight, n=10, light=lambda f, k: 1.0):
    for flip in (0, 1):
        b = len(V)
        for z, w, x, y, o in rows:
            for k in range(n + 1):
                t = w * (k / n - 0.5) * 2
                q = 1.0 - 0.018 * flip
                fold = 0.015 * math.sin(k * 2.2) * min(1.0, (0.80 - z) * 2.4)
                p = Vector((x * q * math.sin(t), o + (y + fold) * q * math.cos(t), z))
                V.append(tuple(p)); W.append(weight(p, 0))
        for i in range(len(rows) - 1):
            for k in range(n):
                f = (b + i * (n + 1) + k, b + i * (n + 1) + k + 1, b + (i + 1) * (n + 1) + k + 1, b + (i + 1) * (n + 1) + k)
                F.append(f if flip else f[::-1])
                l = light(i / max(1, len(rows) - 1), k) * (0.74 if flip else 1.0)
                UV.append([tone(color, l)] * 4)

# cape: ผ้าคลุมไหล่ Low-Poly ขอบทอง + ปกบ่า + เข็มกลัดทอง
w_cape = lambda p, f: mixw({'hips': 1}, {'spine': 1}, mix(p.z, 0.28, 0.64))
sheet_cloth([
    (0.778, 1.65, 0.144, 0.118, 0.0),
    (0.710, 1.50, 0.192, 0.156, 0.014),
    (0.575, 1.36, 0.218, 0.194, 0.032),
    (0.430, 1.26, 0.244, 0.228, 0.052),
    (0.285, 1.20, 0.268, 0.260, 0.070),
    (0.185, 1.15, 0.288, 0.282, 0.084),
], 'felt', w_cape, 10, lambda f, k: 1.0 - 0.20 * f + 0.05 * (k % 2))
sheet_cloth([(0.222, 1.17, 0.282, 0.276, 0.078), (0.178, 1.15, 0.292, 0.286, 0.086)], 'straw', w_cape, 10, lambda f, k: 1.04)
rings(rows_of([(0.682, 0.188, 0.164, 0.004), (0.724, 0.180, 0.156, 0.002), (0.768, 0.162, 0.142, 0.0), (0.812, 0.114, 0.104, 0.004)]), 'felt', SPINE, 12, (False, True), lambda f: 0.88 + 0.12 * f)
rings(rows_of([(0.674, 0.192, 0.168, 0.004), (0.692, 0.190, 0.166, 0.004)]), 'straw', SPINE, 12, (False, False))
box_t((0, -0.152, 0.752), (0.044, 0.020, 0.044), 'straw', SPINE, 1.08)
box_t((0, -0.162, 0.752), (0.022, 0.014, 0.022), 'accent', SPINE, 1.08)
part('cape')

# robe: ชุดคลุมยาวแหวกหน้า Low-Poly ขอบทอง + ดาวทองชายกระโปรง + กระเป๋าสะพายข้าง (ตามฮีโร่ 5 & 6 ใน G014-heroes!)
rings(rows_of([
    (0.090, 0.252, 0.222, 0), (0.102, 0.262, 0.230, 0),
    (0.205, 0.238, 0.206, 0), (0.340, 0.206, 0.178, 0), (0.478, 0.188, 0.164, 0)
]), 'felt', cloth, 12, (False, False), lambda f: 0.78 + 0.22 * f, sq=0.88)
rings(rows_of([(0.088, 0.258, 0.228, 0), (0.098, 0.268, 0.236, 0), (0.136, 0.260, 0.228, 0), (0.142, 0.252, 0.220, 0)]), 'straw', cloth, 12, (False, False), sq=0.88)
# แผงผ้าแหวกหน้าสีขาวขอบทอง (stole)
b = len(V)
stole_rows = [(0.128, 0.256, 0.230), (0.250, 0.226, 0.200), (0.380, 0.196, 0.174), (0.495, 0.186, 0.166), (0.615, 0.168, 0.148), (0.725, 0.140, 0.122)]
for z, x, y in stole_rows:
    for p in front_arc(z, x, y, 0.34, 0.010, 4):
        V.append(tuple(p)); W.append(cloth(p))
for i in range(len(stole_rows) - 1):
    for k in range(4):
        F.append((b + i * 5 + k, b + i * 5 + k + 1, b + (i + 1) * 5 + k + 1, b + (i + 1) * 5 + k))
        UV.append([tone('straw' if k in (0, 3) else 'white', 0.94 + 0.01 * i)] * 4)
# ดาวทองประดับชายชุดคลุม + กระเป๋าสะพายข้างหนัง (ตามฮีโร่ 5 & 6)
for ang in (-58, -28, 28, 58):
    ra = math.radians(ang)
    ball((0.246 * math.sin(ra), -0.222 * math.cos(ra), 0.185), (0.022, 0.014, 0.022), 'straw', cloth, 3, 6)
limb([(Vector((0.11, -0.140, 0.72)), 0.016), (Vector((0.0, -0.172, 0.58)), 0.016), (Vector((-0.16, -0.145, 0.42)), 0.016)], 'leather', SPINE, 6)
box_t((-0.175, -0.115, 0.365), (0.072, 0.052, 0.092), 'leather', cloth, 0.96, Matrix.Rotation(math.radians(-22), 3, 'Z'))
part('robe')

# pauldrons: เกราะไหล่ Low-Poly ขอบทอง + ปลอกแขนเหล็ก + สายสะพายหนัง (ตามฮีโร่ 1, 2, 7, 8)
for s, d in (('R', -1), ('L', 1)):
    a = Vector(world(290 + d * 102, 690, 338))
    b_el = Vector(world(290 + d * 150, 662, 500))
    c_ha = Vector(world(290 + d * 204, 704, 612))
    g = lambda p, f, s=s: {'spine': 0.55, 'arm' + s: 0.45}
    for i, (r, z, dx) in enumerate(((0.104, 0.022, 0.012), (0.094, -0.024, 0.032))):
        ball(a + Vector((d * dx, 0, z)), (r, r * 0.98, r * 0.70), 'iron', g, 4, 8, -0.15, 1.0, lambda f: 0.84 + 0.16 * f, sq=0.80)
        rings([(a + Vector((d * dx, 0, z - 0.010)), r * 1.04, r * 1.02), (a + Vector((d * dx, 0, z + 0.010)), r * 1.04, r * 1.02)], 'straw', g, 8, (False, False), sq=0.80)
    # ปลอกแขนเหล็ก Low-Poly
    wf = lambda p, f, s=s: {'fore' + s: 1}
    p1, p2 = b_el.lerp(c_ha, 0.25), b_el.lerp(c_ha, 0.88)
    limb([(p1, 0.074), (p2, 0.070)], 'iron', wf, 8, lambda f: 0.88 + 0.12 * f)
    limb([(p2 - (p2 - p1) * 0.14, 0.076), (p2, 0.075)], 'straw', wf, 8)
part('pauldrons')

# breastplate: เกราะอกอัศวิน Low-Poly ขอบทอง + กระโปรงเกราะเอว + ตราอก (ตามฮีโร่ 2 ใน G014-heroes!)
rings(rows_of([
    (0.495, 0.184, 0.162, 0), (0.506, 0.194, 0.172, 0),
    (0.600, 0.192, 0.168, -0.008), (0.688, 0.176, 0.152, -0.004),
    (0.742, 0.144, 0.124, 0), (0.754, 0.130, 0.114, 0)
]), 'iron', cloth, 10, light=lambda f: 0.84 + 0.16 * f, sq=0.78)
rings(rows_of([(0.726, 0.154, 0.132, -0.002), (0.756, 0.138, 0.120, -0.002)]), 'straw', SPINE, 10, (False, False), sq=0.78)
rings(rows_of([(0.492, 0.194, 0.172, 0), (0.516, 0.196, 0.174, 0)]), 'straw', cloth, 10, (False, False), sq=0.78)
# แผ่นกระโปรงเกราะเอว Low-Poly แนบสะโพก
for ang in (-38, 38, -142, 142):
    rad = math.radians(ang)
    px, py = 0.172 * math.sin(rad), -0.152 * math.cos(rad)
    m = Matrix.Rotation(-rad, 3, 'Z')
    box_t((px, py, 0.382), (0.102, 0.020, 0.136), 'iron', cloth, 0.94, m)
    box_t((px, py, 0.316), (0.104, 0.024, 0.020), 'straw', cloth, 1.06, m)
# ตราเพชรทองกลางอก
box_t((0, -0.178, 0.628), (0.056, 0.018, 0.056), 'straw', SPINE, 1.08, Matrix.Rotation(math.radians(45), 3, 'Y'))
box_t((0, -0.186, 0.628), (0.028, 0.014, 0.028), 'accent', SPINE, 1.08, Matrix.Rotation(math.radians(45), 3, 'Y'))
part('breastplate')

# helm: หมวกเกราะอัศวินมีกระบังตะแกรง (Visor) + พู่แดงใหญ่ (ตามฮีโร่ 2 ใน G014-heroes!)
hair_cap((0.194, 0.184, 0.182), -0.16, 'iron', (0, 0.010, 0.018), -4)
rings([(HC + Vector((0, 0.008, 0.014)), 0.196, 0.186), (HC + Vector((0, 0.008, 0.042)), 0.198, 0.188)], 'straw', HEAD, 10, (False, False), sq=0.82)
# กระบังตะแกรงด้านหน้า (curved steel visor with dark eye slits)
box_t(HC + Vector((0, -0.166, 0.050)), (0.186, 0.048, 0.028), 'iron', HEAD, 1.06)
box_t(HC + Vector((0, -0.164, -0.056)), (0.180, 0.046, 0.034), 'iron', HEAD, 0.96)
box_t(HC + Vector((0, -0.156, 0.000)), (0.156, 0.018, 0.084), 'eye', HEAD, 0.45)
for vx in (-0.060, -0.030, 0.0, 0.030, 0.060):
    box_t(HC + Vector((vx, -0.178, 0.000)), (0.015, 0.026, 0.092), 'iron', HEAD, 1.08)
# พู่หงอนแดงโค้งสง่าบนยอดหมวก
for i in range(6):
    t = i / 5.0
    tuft(HC + Vector((0, -0.06 + 0.24 * t, 0.195 + 0.06 * math.sin(t * 2.8))),
         HC + Vector((0, -0.01 + 0.30 * t, 0.255 + 0.05 * math.sin(t * 2.8) - 0.14 * t)),
         0.038, 0.018, 'accent', HEAD, 5)
part('helm')

# circlet: รัดเกล้าทองมียอดแหลมและอัญมณี (ตามฮีโร่ 1 & 3 ใน G014-heroes!)
rings([(HC + Vector((0, 0.004, 0.068)), 0.176, 0.164), (HC + Vector((0, 0.004, 0.074)), 0.188, 0.176), (HC + Vector((0, 0.004, 0.102)), 0.186, 0.174), (HC + Vector((0, 0.004, 0.108)), 0.174, 0.162)], 'straw', HEAD, 12, sq=0.84)
tuft(HC + Vector((0, -0.172, 0.088)), HC + Vector((0, -0.178, 0.155)), 0.032, 0.006, 'straw', HEAD, 4)
box_t(HC + Vector((0, -0.186, 0.092)), (0.032, 0.016, 0.032), 'accent', HEAD, 1.10, Matrix.Rotation(math.radians(45), 3, 'Y'))
part('circlet')

# hat_wizard: หมวกจอมเวทแปดเหลี่ยมปลายงอ + ปีกกว้าง (ตามฮีโร่ 5 ใน G014-heroes!)
brim(0.074, 0.170, 0.320, 0.020, 'felt', 0.042, sides=8)
rings([
    (HC + Vector((0, 0.006, 0.072)), 0.182, 0.172),
    (HC + Vector((0, 0.012, 0.165)), 0.142, 0.135),
    (HC + Vector((0.014, 0.028, 0.265)), 0.092, 0.088),
    (HC + Vector((0.042, 0.072, 0.355)), 0.052, 0.050),
    (HC + Vector((0.086, 0.135, 0.405)), 0.022, 0.022),
    (HC + Vector((0.122, 0.185, 0.382)), 0.006, 0.006),
], 'felt', HEAD, 8, light=lambda f: 0.86 + 0.14 * f)
rings([(HC + Vector((0, 0.006, 0.082)), 0.188, 0.178), (HC + Vector((0, 0.008, 0.118)), 0.174, 0.166)], 'straw', HEAD, 8, (False, False))
part('hat_wizard')

# cowl: ฮู้ดปลายแหลม Low-Poly + ผ้าคลุมบ่าขอบทอง (ตามฮีโร่ 4 พราน & 6 นักบวชใน G014-heroes!)
make_hood(0.212, 'felt', 0.090, 'straw', lambda f: 0.82 + 0.18 * f, sides=10)
rings(rows_of([
    (0.662, 0.194, 0.170, 0.004), (0.718, 0.186, 0.162, 0.004),
    (0.774, 0.170, 0.148, 0.006), (0.818, 0.140, 0.126, 0.010)
]), 'felt', SPINE, 12, (False, True), lambda f: 0.84 + 0.16 * f, sq=0.86)
rings(rows_of([(0.656, 0.198, 0.174, 0.004), (0.676, 0.196, 0.172, 0.004)]), 'straw', SPINE, 12, (False, False), sq=0.86)
box_t((0, -0.166, 0.728), (0.038, 0.018, 0.038), 'straw', SPINE, 1.08, Matrix.Rotation(math.radians(45), 3, 'Y'))
part('cowl')

# shield: โล่กลมลายดวงอาทิตย์ 8 แฉก (ตามฮีโร่ 2 อัศวินใน G014-heroes!)
c_ha = Vector(world(290 + 204, 704, 612))
k_sh = Vector(world(290 + 150, 662, 500)).lerp(c_ha, 0.72) + Vector((0.058, 0, 0))
g_sh = lambda p, f: {'foreL': 1}
U_SH, V_SH = Vector((0, 1, 0)), Vector((0, 0, 1))
rings([(k_sh + Vector((0.0, 0, 0)), 0.192, 0.192, U_SH, V_SH), (k_sh + Vector((0.024, 0, 0)), 0.188, 0.188, U_SH, V_SH)], 'iron', g_sh, 12)
rings([(k_sh + Vector((0.022, 0, 0)), 0.168, 0.168, U_SH, V_SH), (k_sh + Vector((0.036, 0, 0)), 0.164, 0.164, U_SH, V_SH)], 'felt', g_sh, 12)
# ดวงอาทิตย์ทอง 8 แฉกกลางโล่
rings([(k_sh + Vector((0.036, 0, 0)), 0.068, 0.068, U_SH, V_SH), (k_sh + Vector((0.050, 0, 0)), 0.052, 0.052, U_SH, V_SH)], 'straw', g_sh, 10)
for i in range(8):
    a = math.tau * i / 8.0
    p0 = k_sh + Vector((0.042, 0.062 * math.cos(a), 0.062 * math.sin(a)))
    p1 = k_sh + Vector((0.040, 0.148 * math.cos(a), 0.148 * math.sin(a)))
    tuft(p0, p1, 0.020, 0.005, 'straw', g_sh, 4, 1.08)
part('shield')

# quiver: กระบอกธนูหนังขอบทอง + ลูกธนู 6 ดอก (ตามฮีโร่ 4 ใน G014-heroes)
limb([(Vector((-0.02, 0.162, 0.45)), 0.044), (Vector((-0.056, 0.170, 0.60)), 0.050), (Vector((-0.094, 0.172, 0.755)), 0.056)], 'leather', SPINE, 8)
limb([(Vector((-0.088, 0.171, 0.735)), 0.060), (Vector((-0.096, 0.172, 0.762)), 0.060)], 'straw', SPINE, 8)
limb([(Vector((-0.09, 0.155, 0.75)), 0.015), (Vector((-0.11, -0.135, 0.68)), 0.015), (Vector((0.12, -0.156, 0.48)), 0.015)], 'leather', SPINE, 6)
for i in range(6):
    ang = i * math.tau / 6.0
    p = Vector((-0.094 + 0.028 * math.cos(ang), 0.172 + 0.028 * math.sin(ang), 0.755))
    limb([(p, 0.006), (p + Vector((-0.030, 0.006, 0.12)), 0.006)], 'wood', SPINE, 5)
    tuft(p + Vector((-0.028, 0.006, 0.105)), p + Vector((-0.036, 0.008, 0.155)), 0.018, 0.006, 'white' if i % 2 else 'accent', SPINE, 4)
part('quiver')

# ---- ก๊อบลิน & ออร์ค (ปรับเข้ากับหัว Chibi ใหม่)
for d in (-1, 1):
    rings([(HC + Vector((d * 0.155, 0.010, 0.020)), 0.032, 0.048, Vector((0, 1, 0)), Vector((0, 0, 1))),
           (HC + Vector((d * 0.225, 0.020, 0.052)), 0.022, 0.052, Vector((0, 1, 0)), Vector((0, 0, 1))),
           (HC + Vector((d * 0.300, 0.040, 0.092)), 0.012, 0.032, Vector((0, 1, 0)), Vector((0, 0, 1))),
           (HC + Vector((d * 0.375, 0.062, 0.130)), 0.004, 0.006, Vector((0, 1, 0)), Vector((0, 0, 1)))], 'skin', HEAD, 6)
limb([(HC + Vector((0, -0.154, -0.004)), 0.032), (HC + Vector((0, -0.210, -0.022)), 0.026), (HC + Vector((0, -0.252, -0.054)), 0.012)], 'skin', HEAD, 6)
limb([(HC + Vector((0.042, -0.152, -0.072)), 0.011), (HC + Vector((0.044, -0.166, -0.044)), 0.003)], 'white', HEAD, 5)
for d in (-1, 1):
    ball(HC + Vector((d * 0.060, -0.154, 0.026)), (0.028, 0.014, 0.028), 'straw', HEAD, 4, 8)
    ball(HC + Vector((d * 0.060, -0.166, 0.024)), (0.011, 0.008, 0.016), 'eye', HEAD, 4, 6)
part('goblin')

for d in (-1, 1):
    limb([(HC + Vector((d * 0.112, -0.010, 0.115)), 0.036), (HC + Vector((d * 0.165, -0.018, 0.178)), 0.028), (HC + Vector((d * 0.182, -0.042, 0.236)), 0.006)], 'white', HEAD, 6)
    limb([(HC + Vector((d * 0.062, -0.144, -0.088)), 0.018), (HC + Vector((d * 0.068, -0.172, -0.052)), 0.014), (HC + Vector((d * 0.062, -0.180, -0.014)), 0.003)], 'white', HEAD, 5)
    box_t(HC + Vector((d * 0.062, -0.158, 0.062)), (0.078, 0.024, 0.026), 'hair', HEAD, 0.90)
for i in range(12):
    a = math.tau * i / 12
    p = Vector((0.180 * math.sin(a), 0.154 * math.cos(a), 0.755))
    tuft(p, p + Vector((0.082 * math.sin(a), 0.072 * math.cos(a), -0.12)), 0.042, 0.008, 'hair', SPINE, 5)
part('ogre')

STYLES = [k for k in PARTS if k != 'body']

# =====================================================================
# 5. TOOLS & HERO WEAPONS — Low-Poly คมชัดตาม G014-heroes.png!
# =====================================================================
T = lambda p, f=0: {'tool': 1}
def pipe_t(a, b, r0, r1, col, n=6, lit=1.0):
    limb([(Vector(a), r0), (Vector(b), r1)], col, T, n, lambda f: lit)

# rake, axe, pick, bow, bread, bowl, ladle, lute, club
pipe_t((0, 0, -0.02), (0, 0, 0.78), 0.016, 0.016, 'wood', 6)
box_t((0, 0, 0.0), (0.28, 0.026, 0.028), 'wood', T, 0.96)
for i in range(7):
    box_t((-0.12 + 0.04 * i, -0.035, 0.0), (0.014, 0.075, 0.014), 'iron', T, 0.92)
part('rake')

pipe_t((0, 0, -0.04), (0, 0, 0.54), 0.018, 0.016, 'wood', 6)
box_t((0, 0.05, 0.02), (0.026, 0.12, 0.11), 'iron', T, 1.02)
box_t((0, 0.11, 0.02), (0.010, 0.03, 0.13), 'iron', T, 1.12)
part('axe')

pipe_t((0, 0, -0.04), (0, 0, 0.54), 0.018, 0.016, 'wood', 6)
box_t((0, 0, 0.02), (0.034, 0.06, 0.05), 'iron', T, 0.92)
for d in (-1, 1):
    pipe_t((0, 0, 0.02), (0, d * 0.21, 0.08), 0.020, 0.005, 'iron', 6, 1.05)
part('pick')

bow_pts = [(Vector((0, -0.10 * math.sin(math.pi * i / 8), -0.04 + 0.88 * i / 8)), 0.016 - 0.005 * abs(i - 4) / 4) for i in range(9)]
limb(bow_pts, 'wood', T, 6, lambda f: 0.96)
pipe_t((0, 0, -0.04), (0, 0, 0.84), 0.005, 0.005, 'white', 4)
part('bow')

ball((0, 0, 0), (0.095, 0.068, 0.052), 'straw', T, 5, 10, light=lambda f: 0.88 + 0.12 * f)
part('bread')
ball((0, 0, 0), (0.072, 0.072, 0.055), 'wood', T, 4, 8, -0.9, 0.1)
ball((0, 0, 0.005), (0.060, 0.060, 0.012), 'straw', T, 3, 8)
part('bowl')
pipe_t((0, 0, 0.0), (0, 0, 0.40), 0.010, 0.010, 'wood', 6)
ball((0, 0, 0.0), (0.034, 0.034, 0.026), 'wood', T, 4, 8)
part('ladle')
ball((0, 0.02, 0), (0.088, 0.056, 0.116), 'wood', T, 5, 8)
box_t((0, -0.012, 0.20), (0.030, 0.018, 0.22), 'wood', T, 0.92)
box_t((0, 0.012, 0.325), (0.036, 0.018, 0.06), 'wood', T, 0.92)
box_t((0, -0.035, 0.0), (0.050, 0.008, 0.050), 'iron', T, 0.72)
part('lute')

pipe_t((0, 0, -0.10), (0, 0, 0.12), 0.064, 0.054, 'wood', 6)
pipe_t((0, 0, 0.12), (0, 0, 0.52), 0.052, 0.022, 'wood', 6)
for d in (-1, 1):
    for z in (-0.05, 0.05):
        pipe_t((d * 0.052, 0, z), (d * 0.095, 0, z), 0.012, 0.003, 'iron', 5)
part('club')

# sword: ดาบอัศวิน Low-Poly คมกริบ + กระบังมือทอง (ตามฮีโร่ 2)
rings([
    (Vector((0, 0, -0.40)), 0.004, 0.004),
    (Vector((0, 0, -0.26)), 0.014, 0.048),
    (Vector((0, 0, 0.06)), 0.018, 0.050),
    (Vector((0, 0, 0.31)), 0.020, 0.052),
], 'iron', T, 4, light=lambda f: 0.98 + 0.08 * f)
box_t((0, 0, 0.33), (0.036, 0.22, 0.036), 'straw', T, 1.08)
pipe_t((0, 0, 0.34), (0, 0, 0.49), 0.018, 0.018, 'leather', 6)
box_t((0, 0, 0.51), (0.044, 0.044, 0.044), 'straw', T, 1.08)
part('sword')

# great_axe: ง้าว/ขวานศึกยอดหอกพร้อมพู่แดง (ตามฮีโร่ 1 ใน G014-heroes!)
pipe_t((0, 0, -0.18), (0, 0, 0.74), 0.022, 0.020, 'wood', 6)
pipe_t((0, 0, -0.16), (0, 0, -0.42), 0.028, 0.004, 'iron', 4, 1.10)
box_t((0, 0, -0.04), (0.044, 0.072, 0.092), 'iron', T, 0.96)
# ใบขวานโค้งใหญ่ด้านหน้า + เงี่ยงหลัง + พู่แดงผูกคอ
box_t((0, 0.105, -0.04), (0.022, 0.13, 0.16), 'iron', T, 1.04)
box_t((0, 0.175, -0.04), (0.010, 0.048, 0.23), 'iron', T, 1.14)
pipe_t((0, -0.03, -0.04), (0, -0.15, -0.06), 0.024, 0.005, 'iron', 4, 1.05)
tuft((0, 0.02, 0.04), (0, 0.08, 0.22), 0.032, 0.012, 'accent', T, 4)
part('great_axe')

# staff: คทาคริสตัลเหลี่ยมเพชร + วงแหวนดวงอาทิตย์ทอง (รวมเสน่ห์ฮีโร่ 3, 5, 6 ใน G014-heroes!)
limb([(Vector((0, 0, -0.26)), 0.020), (Vector((0, 0, 0.20)), 0.022), (Vector((0, 0, 0.68)), 0.025)], 'wood', T, 6)
rings([(Vector((0, 0, -0.24)), 0.036, 0.036), (Vector((0, 0, -0.28)), 0.042, 0.042)], 'straw', T, 8)
# คริสตัลทรงเพชรเหลี่ยมคมกลางวงแหวนดวงอาทิตย์ทอง
rings([
    (Vector((0, 0, -0.30)), 0.006, 0.006),
    (Vector((0, 0, -0.40)), 0.056, 0.056),
    (Vector((0, 0, -0.52)), 0.006, 0.006),
], 'accent', T, 6, light=lambda f: 1.08)
for k in range(8):
    a0, a1 = math.tau * k / 8, math.tau * (k + 1) / 8
    p0 = Vector((0, 0.092 * math.cos(a0), -0.40 + 0.092 * math.sin(a0)))
    p1 = Vector((0, 0.092 * math.cos(a1), -0.40 + 0.092 * math.sin(a1)))
    pipe_t(p0, p1, 0.012, 0.012, 'straw', 5, 1.08)
    pa = Vector((0, 0.096 * math.cos(a0), -0.40 + 0.096 * math.sin(a0)))
    pb = Vector((0, 0.146 * math.cos(a0), -0.40 + 0.146 * math.sin(a0)))
    pipe_t(pa, pb, 0.011, 0.003, 'straw', 4, 1.12)
part('staff')

# scythe: หอก/เคียวศึกพร้อมธงสีเด่น (ใช้กับฮีโร่ 7)
limb([(Vector((0, -0.02, 0.70)), 0.020), (Vector((0, 0.012, 0.30)), 0.021), (Vector((0, 0, -0.10)), 0.021), (Vector((0, -0.012, -0.44)), 0.024)], 'wood', T, 6)
rings([(Vector((0, -0.012, z)), 0.036, 0.036) for z in (-0.36, -0.45)], 'straw', T, 8)
rings([(Vector((0, 0.02 + 0.60 * math.sin(1.25 * q), -0.41 - 0.10 * math.sin(3.0 * q) + 0.30 * q * q)), 0.014 * (1 - 0.75 * q), 0.082 * (1 - q) ** 0.55 + 0.003, Vector((1, 0, 0)), Vector((0, -math.sin(0.95 * q - 0.25), math.cos(0.95 * q - 0.25)))) for q in [i / 8 for i in range(9)]], 'iron', T, 6, light=lambda f: 0.94 + 0.08 * f)
tuft((0, 0.02, -0.34), (0, 0.10, -0.14), 0.032, 0.010, 'accent', T, 4)
part('scythe')

# hammer: ค้อนศึกคนแคระทรงกล่องเหลี่ยมใหญ่บึกบึน (ตามฮีโร่ 8 ใน G014-heroes!)
pipe_t((0, 0, -0.10), (0, 0, 0.74), 0.026, 0.024, 'wood', 6)
rings([(Vector((0, 0, z)), 0.038, 0.038) for z in (0.68, 0.74)], 'straw', T, 8)
box_t((0, 0, -0.02), (0.165, 0.36, 0.165), 'iron', T, 0.98)
for y in (-0.175, 0.175):
    box_t((0, y, -0.02), (0.185, 0.042, 0.185), 'iron', T, 1.10)
box_t((0, 0, -0.02), (0.180, 0.085, 0.180), 'straw', T, 1.05)
part('hammer')

# mug
limb([(Vector((0, 0, -0.055)), 0.050), (Vector((0, 0, 0.0)), 0.054), (Vector((0, 0, 0.055)), 0.050)], 'wood', T, 8)
ball(Vector((0, 0, 0.062)), (0.050, 0.050, 0.026), 'white', T, 4, 8)
for a, b in (((0, 0.050, 0.035), (0, 0.092, 0.022)), ((0, 0.092, 0.022), (0, 0.092, -0.022)), ((0, 0.092, -0.022), (0, 0.050, -0.035))):
    limb([(Vector(a), 0.011), (Vector(b), 0.011)], 'wood', T, 5)
part('mug')

# =====================================================================
# 6. BUILD MESHES (Crisp Low-Poly Chibi Shading!), SKELETON & ANIMATIONS
# =====================================================================
SMOOTH_PARTS = {'body'}  # ผิวหน้า/ตัวเรียบนุ่ม ส่วนผม หมวก ชุดเกราะ และอาวุธเป็น Low-Poly คมสวยเหมือน G014!
def build_mesh(name, a, b):
    fs = [(f, u) for f, u in zip(F, UV) if a <= f[0] < b]
    me = bpy.data.meshes.new(name)
    me.from_pydata(V[a:b], [], [tuple(i - a for i in f) for f, _ in fs])
    uv_l = me.uv_layers.new(name='UVMap')
    idx = 0
    for _, u in fs:
        for x, y in u:
            uv_l.data[idx].uv = (x, 1.0 - y)
            idx += 1
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    if name in SMOOTH_PARTS:
        me.polygons.foreach_set('use_smooth', [len(p.vertices) == 4 for p in me.polygons])
    else:
        me.polygons.foreach_set('use_smooth', [False] * len(me.polygons))
    return me

OBS = {}
for k, (a, b) in PARTS.items():
    OBS[k] = bpy.data.objects.new(k, build_mesh(k, a, b))
    sc.collection.objects.link(OBS[k])

mt = bpy.data.materials.new('little_v2')
for o in OBS.values():
    o.data.materials.append(mt)

ad = bpy.data.armatures.new('rig')
rig = bpy.data.objects.new('rig', ad)
sc.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
J = dict(hips=((290, 712, 610), (290, 712, 540), None), spine=((290, 712, 540), (290, 708, 300), 'hips'), head=((290, 712, 285), (290, 712, 150), 'spine'))
for s, d in (('R', -1), ('L', 1)):
    J['arm' + s] = ((290 + d * 106, 668, 330), (290 + d * 150, 656, 500), 'spine')
    J['fore' + s] = ((290 + d * 150, 656, 500), (290 + d * 213, 708, 630), 'arm' + s)
    J['thigh' + s] = ((290 + d * 52, 720, 630), (290 + d * 68, 712, 800), 'hips')
    J['shin' + s] = ((290 + d * 68, 712, 800), (290 + d * 88, 692, 1000), 'thigh' + s)
for k, (a, c, par) in J.items():
    e = ad.edit_bones.new(k); e.head = world(*a); e.tail = world(*c); e.parent = ad.edit_bones[par] if par else None
e = ad.edit_bones.new('tool'); e.head = (0, 0, 0); e.tail = (0, 0, 0.2)
bpy.ops.object.mode_set(mode='OBJECT')

for n, ob in OBS.items():
    for k in ad.bones.keys():
        ob.vertex_groups.new(name=k)
    a, b = PARTS[n]
    for i in range(a, b):
        for k, v in W[i].items():
            if v > 0.001:
                ob.vertex_groups[k].add([i - a], v, 'REPLACE')
    ob.parent = rig
    md = ob.modifiers.new('a', 'ARMATURE')
    md.object = rig

SRC = open('tools/blender/person.py', encoding='utf8').read()
anim_code = SRC[SRC.index('# animation:'):SRC.index('bpy.ops.export_scene.gltf')]
exec(anim_code)

bpy.ops.export_scene.gltf(filepath=OUT_GLB, export_materials='NONE', export_animation_mode='NLA_TRACKS', export_force_sampling=True)
print('little_v2 (Chibi Low-Poly) exported ->', OUT_GLB, '| faces:', len(F), '| parts:', len(PARTS))
