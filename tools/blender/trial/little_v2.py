"""โมเดลชาวบ้านและฮีโร่รุ่นปรับปรุง (little_v2): ใช้โครงกระดูก ท่าทาง ช่องสี และชื่อชิ้นส่วนเดียวกับ little.py 100%
รันจากโฟลเดอร์หลักของโปรเจค: model-python tools/blender/trial/little_v2.py
ส่งออกไปที่ assets/incoming/little_v2.glb (ไม่ทับ assets/models/little.glb ของเดิม เพื่อให้ Claude ตรวจและสลับใช้ได้ทันที)
ปรับปรุงตามภาพอ้างอิง G011-people-fighters.jpg, G011-people-mages.jpg และ G011-people-villagers.jpg"""
import bpy, bmesh, math, os, sys
import numpy as np
from mathutils import Vector, Matrix

OUT_GLB = os.path.abspath('assets/incoming/little_v2.glb')

# ---- ใช้ค่าพิกัด โครงกระดูก และแอนิเมชันเดียวกับ person.py โดยไม่ต้องพึ่ง cv2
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

def rings(rows, color, weight, n=14, close=(True, True), light=None):
    b = len(V)
    for i, row in enumerate(rows):
        c, rx, ry = row[:3]
        u, v = row[3:] if len(row) > 3 else (Vector((1, 0, 0)), Vector((0, 1, 0)))
        for k in range(n):
            t = 2 * math.pi * k / n
            p = Vector(c) + u * rx * math.cos(t) + v * ry * math.sin(t)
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

def ball(c, r, color, weight, lat=8, n=14, z0=-1, z1=1, light=None, tilt=None):
    rows = []
    for i in range(lat + 1):
        a = math.asin(z0) + (math.asin(z1) - math.asin(z0)) * i / lat
        q = max(0.02, math.cos(a))
        o = Vector((0, 0, r[2] * math.sin(a)))
        m = Matrix.Rotation(math.radians(tilt or 0), 3, 'X')
        rows.append((Vector(c) + m @ o, r[0] * q, r[1] * q, m @ Vector((1, 0, 0)), m @ Vector((0, 1, 0))))
    rings(rows, color, weight, n, light=light)

def limb(points, color, weight, n=10, light=None):
    rows = []
    for i, (p, r) in enumerate(points):
        a = Vector(points[max(0, i - 1)][0])
        b = Vector(points[min(len(points) - 1, i + 1)][0])
        d = (b - a).normalized()
        ref = Vector((0, 1, 0)) if abs(d.y) < 0.92 else Vector((1, 0, 0))
        u = d.cross(ref).normalized()
        rows.append((Vector(p), r, r, u, u.cross(d)))
    rings(rows, color, weight, n, light=light)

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
# 1. BODY (ชาวบ้านและฮีโร่พื้นฐาน: บูตมีพับขอบ เข็มขัดหัวทอง กระเป๋าเอว ปกเสื้อ คิ้ว)
# =====================================================================
for s, d in (('R', -1), ('L', 1)):
    hip = Vector(world(290 + d * 52, 720, 630))
    knee = Vector(world(290 + d * 68, 712, 800))
    foot = Vector(world(290 + d * 80, 700, 985))
    def wl(p, f, s=s):
        k = mix(-p.z, -0.29, -0.21)
        return {'thigh' + s: 1 - k, 'shin' + s: k}
    limb([(hip, 0.076), (hip.lerp(knee, 0.5), 0.071), (knee, 0.063), (knee.lerp(foot, 0.5), 0.056), (foot, 0.054)], 'trousers', wl, 12, lambda f: 1.0 - 0.24 * f)
    # บูตมีพับขอบหนัง + พื้นรองเท้าชัดขึ้น
    wsh = lambda p, f, s=s: {'shin' + s: 1}
    limb([(foot + Vector((0, 0, 0.115)), 0.068), (foot + Vector((0, 0, 0.095)), 0.072), (foot + Vector((0, 0, 0.080)), 0.064)], 'leather', wsh, 12, lambda f: 0.92 + 0.08 * f)
    limb([(foot + Vector((0, 0, 0.085)), 0.063), (foot + Vector((0, 0, 0.045)), 0.061), (foot, 0.060), (foot - Vector((0, 0, 0.032)), 0.058)], 'boots', wsh, 12)
    ball(foot + Vector((0, -0.036, -0.012)), (0.063, 0.102, 0.052), 'boots', wsh, 6, 12, light=lambda f: 0.78 + 0.22 * f)

# เสื้อทูนิคมีปกคอผ้าขาวและชายเสื้อพริ้ว
rings(rows_of([
    (0.262, 0.168, 0.142, 0), (0.270, 0.192, 0.164, 0), (0.335, 0.184, 0.158, 0),
    (0.425, 0.170, 0.148, 0), (0.505, 0.162, 0.142, -0.003), (0.585, 0.156, 0.136, -0.004),
    (0.665, 0.145, 0.124, -0.002), (0.725, 0.126, 0.106, 0), (0.768, 0.094, 0.082, 0), (0.802, 0.062, 0.058, 0)
]), 'cloth', cloth, 22, light=lambda f: 0.80 + 0.20 * min(1, f * 2))
# ปกคอเสื้อเชิ้ตขาว + ชายเสื้อกุ๊นขอบ
rings(rows_of([(0.728, 0.132, 0.112, -0.004), (0.760, 0.110, 0.094, -0.004), (0.782, 0.084, 0.072, -0.002)]), 'white', SPINE, 18, (False, False), lambda f: 0.94 + 0.06 * f)
rings(rows_of([(0.264, 0.194, 0.166, 0), (0.284, 0.191, 0.163, 0)]), 'leather', cloth, 22, (False, False), lambda f: 0.88)
# เข็มขัดหนัง + หัวเข็มขัดทองเหลือง + กระเป๋าคาดเอวข้างขวา
rings(rows_of([(0.452, 0.172, 0.152, 0), (0.458, 0.179, 0.159, 0), (0.496, 0.177, 0.157, 0), (0.502, 0.168, 0.148, 0)]), 'leather', cloth, 22)
box_t((0.0, -0.162, 0.477), (0.044, 0.020, 0.046), 'straw', cloth, 1.05)
box_t((0.0, -0.165, 0.477), (0.022, 0.018, 0.024), 'leather', cloth, 0.78)
# กระเป๋าหนังข้างเอวขวา (ตามภาพ G011 ชาวบ้านและนักรบ)
box_t((-0.145, -0.085, 0.435), (0.062, 0.042, 0.072), 'leather', cloth, 0.96, Matrix.Rotation(math.radians(-26), 3, 'Z'))
ball(Vector((-0.156, -0.104, 0.452)), (0.010, 0.010, 0.010), 'straw', cloth, 4, 6)

# แขน + ปลายแขนเสื้อพับ + มือ
for s, d in (('R', -1), ('L', 1)):
    a = Vector(world(290 + d * 100, 690, 338))
    b = Vector(world(290 + d * 150, 662, 500))
    c = Vector(world(290 + d * 205, 704, 614))
    def wa(p, f, s=s):
        k = mix(-p.z, -0.62, -0.55)
        t = 1 - mix(-p.z, -0.76, -0.70)
        return {'spine': t * 0.35 * (1 - k), 'arm' + s: (1 - t * 0.35) * (1 - k), 'fore' + s: k}
    limb([(a + Vector((-d * 0.03, 0, 0.015)), 0.036), (a, 0.056), (a.lerp(b, 0.5), 0.059), (b, 0.057), (b.lerp(c, 0.5), 0.057), (c, 0.060)], 'cloth', wa, 12, lambda f: 1.0 - 0.12 * f)
    # ปลายแขนเสื้อพับขอบหนัง/ขาว
    cuff0 = b.lerp(c, 0.80)
    limb([(cuff0, 0.064), (c, 0.066)], 'leather', lambda p, f, s=s: {'fore' + s: 1}, 12, lambda f: 0.92)
    e = c + (c - b).normalized() * 0.03
    ball(e, (0.046, 0.046, 0.046), 'skin', lambda p, f, s=s: {'fore' + s: 1}, 6, 10)

# หัว: แก้มป่อง จมูก ตา คิ้วอบอุ่น และหู
HC = Vector((0, -0.006, 0.895))
ball(HC, (0.148, 0.138, 0.138), 'skin', HEAD, 12, 22, light=lambda f: 0.86 + 0.14 * min(1, f * 2.5))
ball(HC + Vector((0, -0.140, -0.022)), (0.021, 0.021, 0.019), 'cheek', HEAD, 5, 8)
for d in (-1, 1):
    ball(HC + Vector((d * 0.052, -0.1275, 0.004)), (0.014, 0.009, 0.022), 'eye', HEAD, 6, 8)
    # คิ้วน่ารักเหนือตา
    limb([(HC + Vector((d * 0.034, -0.126, 0.036)), 0.007), (HC + Vector((d * 0.068, -0.118, 0.033)), 0.006)], 'hair', HEAD, 5, lambda f: 0.92)
    ball(HC + Vector((d * 0.084, -0.1045, -0.035)), (0.026, 0.012, 0.017), 'cheek', HEAD, 4, 8)
    ball(HC + Vector((d * 0.146, 0.004, -0.005)), (0.018, 0.026, 0.032), 'skin', HEAD, 5, 8)

PARTS = {'body': (0, len(V))}
def part(name):
    a = max(b for _, b in PARTS.values())
    PARTS[name] = (a, len(V))

def cap(r, z0, color, push=(0, 0.012, 0.012), tilt=-14, lat=7, light=None):
    ball(HC + Vector(push), r, color, HEAD, lat, 22, z0, 1, light, tilt)

def fringe(k, n=6, z=0.075, spread=1.0):
    for i in range(n):
        t = (i - (n - 1) / 2) / (n / 2) * spread
        ball(HC + Vector((0.115 * math.sin(t * 1.2), -0.118 * math.cos(t * 1.1), z - 0.018 * abs(t) - k * (i % 2) * 0.01)), (0.034, 0.026, 0.034), 'hair', HEAD, 5, 8)

# ---- ทรงผมและหนวด (คงชื่อครบ)
cap((0.160, 0.152, 0.150), -0.05, 'hair'); ball(HC + Vector((0, 0.05, -0.03)), (0.142, 0.108, 0.10), 'hair', HEAD, 7, 16); fringe(1); part('hair_short')
cap((0.160, 0.152, 0.150), -0.02, 'hair'); fringe(0, 5, 0.082); ball(HC + Vector((0, 0.05, -0.03)), (0.142, 0.108, 0.105), 'hair', HEAD, 7, 16); ball(HC + Vector((0, 0.12, 0.115)), (0.068, 0.064, 0.062), 'hair', HEAD, 7, 12); rings([(HC + Vector((0, 0.094, 0.092)), 0.056, 0.056), (HC + Vector((0, 0.104, 0.102)), 0.058, 0.058)], 'accent', HEAD, 12, (False, False)); part('hair_bun')
cap((0.161, 0.153, 0.151), -0.05, 'hair'); fringe(1, 5, 0.080)
rings([((0, 0.062, 0.60), 0.075, 0.040), ((0, 0.068, 0.64), 0.112, 0.058), ((0, 0.068, 0.72), 0.142, 0.075), ((0, 0.058, 0.82), 0.158, 0.095), ((0, 0.045, 0.92), 0.158, 0.112)], 'hair', lambda p, f: mixw({'spine': 1}, {'head': 1}, 0.45 + 0.55 * f), 18, light=lambda f: 0.82 + 0.18 * f); part('hair_long')
cap((0.160, 0.152, 0.150), -0.02, 'hair'); fringe(0, 5, 0.082)
for d in (-1, 1):
    for i in range(5):
        ball(HC + Vector((d * (0.150 - 0.004 * i), -0.015 - 0.012 * i, -0.055 - 0.052 * i)), (0.036 - 0.002 * i, 0.036 - 0.002 * i, 0.034), 'hair', lambda p, f, i=i: mixw({'head': 1}, {'spine': 1}, 0.12 * i), 5, 8)
    ball(HC + Vector((d * 0.133, -0.068, -0.300)), (0.022, 0.022, 0.022), 'accent', lambda p, f: {'spine': 0.5, 'head': 0.5}, 4, 8)
part('hair_braids')
# หนวดเคราหนาแบบนักรบ/ช่างตีเหล็ก
ball(HC + Vector((0, -0.070, -0.098)), (0.118, 0.086, 0.108), 'hair', HEAD, 8, 16, light=lambda f: 0.84 + 0.16 * f)
for d in (-1, 1):
    ball(HC + Vector((d * 0.036, -0.144, -0.048)), (0.040, 0.020, 0.018), 'hair', HEAD, 4, 8)
    ball(HC + Vector((d * 0.068, -0.115, -0.125)), (0.032, 0.026, 0.042), 'hair', HEAD, 4, 8)
part('beard')

# ---- หมวกชาวบ้านรุ่นปรับปรุง
def brim(z, r0, r1, h, color, sag=0.02):
    rings([(HC + Vector((0, 0, z)), r0, r0), (HC + Vector((0, 0, z - sag)), r1, r1), (HC + Vector((0, 0, z - sag + h)), r1, r1), (HC + Vector((0, 0, z + h * 1.6)), r0, r0)], color, HEAD, 22, (False, False))

# hat_straw: หมวกฟางปีกกว้างพร้อมริบบิ้นและปลายหางด้านหลัง
brim(0.062, 0.150, 0.272, 0.014, 'straw', 0.030)
ball(HC + Vector((0, 0.004, 0.056)), (0.158, 0.152, 0.132), 'straw', HEAD, 6, 20, 0, 1)
rings([(HC + Vector((0, 0.004, 0.066)), 0.164, 0.158), (HC + Vector((0, 0.004, 0.096)), 0.160, 0.154)], 'accent', HEAD, 20)
for d in (-1, 1):
    limb([(HC + Vector((d * 0.03, 0.155, 0.078)), 0.014), (HC + Vector((d * 0.065, 0.215, 0.025)), 0.012)], 'accent', HEAD, 5)
part('hat_straw')

# hat_knit
cap((0.170, 0.162, 0.166), -0.02, 'accent', (0, 0.016, 0.020), -10)
rings([(HC + Vector((0, 0.012, 0.030)), 0.168, 0.160), (HC + Vector((0, 0.012, 0.038)), 0.182, 0.174), (HC + Vector((0, 0.012, 0.072)), 0.182, 0.174), (HC + Vector((0, 0.012, 0.080)), 0.168, 0.160)], 'white', HEAD, 20)
ball(HC + Vector((0, 0.03, 0.208)), (0.044, 0.044, 0.042), 'white', HEAD, 6, 10)
part('hat_knit')

# hat_hunter: หมวกพรานขอบพับ + ขนนกเด่น
rings([(HC + Vector((0, 0.01, 0.045)), 0.166, 0.160), (HC + Vector((0, -0.004, 0.052)), 0.188, 0.212), (HC + Vector((0, 0.002, 0.076)), 0.172, 0.178), (HC + Vector((0, 0.02, 0.145)), 0.132, 0.130), (HC + Vector((0, 0.036, 0.206)), 0.062, 0.092), (HC + Vector((0, 0.048, 0.232)), 0.014, 0.042)], 'felt', HEAD, 20)
rings([(HC + Vector((0, 0.006, 0.052)), 0.176, 0.186), (HC + Vector((0, 0.006, 0.072)), 0.174, 0.180)], 'leather', HEAD, 20, (False, False))
for i in range(7):
    ball(HC + Vector((0.152 + 0.014 * i, 0.045 + 0.024 * i, 0.10 + 0.032 * i)), (0.009, 0.024 - 0.002 * i, 0.030), 'accent' if i < 2 else 'white', HEAD, 4, 6)
part('hat_hunter')

# hat_miner: หมวกคนเหมืองพร้อมป้ายตะเกียงทองเหลืองด้านหน้า
cap((0.176, 0.168, 0.166), -0.02, 'leather', (0, 0.016, 0.014), -8)
rings([(HC + Vector((0, 0.01, 0.018)), 0.176, 0.168), (HC + Vector((0, 0.01, 0.024)), 0.190, 0.182), (HC + Vector((0, 0.01, 0.052)), 0.188, 0.180), (HC + Vector((0, 0.01, 0.058)), 0.174, 0.166)], 'iron', HEAD, 20)
box_t(HC + Vector((0, -0.172, 0.088)), (0.048, 0.034, 0.048), 'straw', HEAD, 1.05)
ball(HC + Vector((0, -0.190, 0.088)), (0.018, 0.012, 0.018), 'accent', HEAD, 4, 8)
part('hat_miner')

# apron (มีกระเป๋าหน้าท้องและสายผูก) & scarf
b = len(V)
ap = [(0.275, 0.192, 0.164, 0.85), (0.36, 0.182, 0.156, 0.85), (0.45, 0.178, 0.158, 0.80), (0.52, 0.174, 0.154, 0.62), (0.62, 0.155, 0.133, 0.55), (0.69, 0.138, 0.117, 0.42)]
for z, x, y, w in ap:
    for p in front_arc(z, x, y, w, 0.008):
        V.append(tuple(p)); W.append(cloth(p))
for i in range(len(ap) - 1):
    for k in range(6):
        F.append((b + i * 7 + k, b + i * 7 + k + 1, b + i * 7 + 8 + k, b + i * 7 + 7 + k))
        UV.append([tone('white', 0.90 + 0.02 * i)] * 4)
box_t((0.0, -0.168, 0.375), (0.095, 0.024, 0.075), 'leather', cloth, 0.92)
part('apron')

rings(rows_of([(0.735, 0.114, 0.100, -0.004), (0.745, 0.136, 0.122, -0.006), (0.782, 0.132, 0.118, -0.006), (0.798, 0.102, 0.094, -0.004)]), 'accent', SPINE, 18)
ball((0.052, -0.130, 0.695), (0.032, 0.020, 0.076), 'accent', SPINE, 6, 8)
ball((0.022, -0.134, 0.715), (0.026, 0.018, 0.058), 'accent', SPINE, 5, 8)
part('scarf')

# hood, mask, bandage (โจรและคนเจ็บ คงชื่อครบ)
def make_hood(r, color, tip, trim=None, lit=lambda f: 0.66 + 0.34 * f):
    X, Y = Vector((1, 0, 0)), Vector((0, 0, 1))
    c = HC + Vector((0, 0.012, 0.004))
    rows = []
    for i in range(10):
        t = math.radians(6 + 13.4 * i)
        q = math.sin(t)
        y = math.cos(t)
        rows.append((c + Vector((0, r * y, tip * max(0, y) ** 2 + 0.006)), r * q * 1.02, r * q * 1.03, X, Y))
    y = rows[-1][0]
    rows += [(y + Vector((0, -0.010, 0)), r * 0.80, r * 0.81, X, Y), (y + Vector((0, 0.004, 0)), r * 0.66, r * 0.66, X, Y)]
    rings(rows, color, HEAD, 22, (True, False), lit)
    if trim:
        rings([(y + Vector((0, 0.014, 0)), r * 0.92, r * 0.93, X, Y), (y + Vector((0, -0.010, 0)), r * 0.91, r * 0.92, X, Y), (y + Vector((0, -0.016, 0)), r * 0.80, r * 0.81, X, Y)], trim, HEAD, 22, (False, False))

make_hood(0.182, 'felt', 0.03)
rings(rows_of([(0.690, 0.150, 0.128, 0.004), (0.735, 0.176, 0.152, 0.006), (0.775, 0.168, 0.148, 0.008), (0.815, 0.140, 0.128, 0.014)]), 'felt', SPINE, 18, (False, True), lambda f: 0.7 + 0.3 * f)
part('hood')

b = len(V)
mk = [(0.735, 0.086, 0.112), (0.790, 0.124, 0.128), (0.835, 0.150, 0.142), (0.872, 0.1535, 0.1455)]
for z, x, y in mk:
    for p in front_arc(z, x, y, 1.05, 0.006):
        V.append(tuple(p)); W.append({'head': 1})
for i in range(3):
    for k in range(6):
        F.append((b + i * 7 + k, b + i * 7 + k + 1, b + i * 7 + 8 + k, b + i * 7 + 7 + k))
        UV.append([tone('accent', 0.78 + 0.09 * i)] * 4)
part('mask')

rings([(HC + Vector((0, 0.004, 0.046)), 0.1555, 0.1475), (HC + Vector((0, 0.004, 0.052)), 0.166, 0.158), (HC + Vector((0, 0.006, 0.088)), 0.160, 0.153), (HC + Vector((0, 0.006, 0.094)), 0.148, 0.142)], 'white', HEAD, 22)
ball(HC + Vector((0.145, -0.02, 0.07)), (0.022, 0.03, 0.026), 'white', HEAD, 5, 8, light=lambda f: 0.85)
part('bandage')

# =====================================================================
# 2. HERO GEAR — ปรับรายละเอียดเต็มระดับตาม G011-people-fighters & mages
# =====================================================================
def sheet_cloth(rows, color, weight, n=14, light=lambda f, k: 1.0):
    for flip in (0, 1):
        b = len(V)
        for z, w, x, y, o in rows:
            for k in range(n + 1):
                t = w * (k / n - 0.5) * 2
                q = 1.0 - 0.018 * flip
                fold = 0.016 * math.sin(k * 2.2) * min(1.0, (0.80 - z) * 2.4)
                p = Vector((x * q * math.sin(t), o + (y + fold) * q * math.cos(t), z))
                V.append(tuple(p))
                W.append(weight(p, 0))
        for i in range(len(rows) - 1):
            for k in range(n):
                f = (b + i * (n + 1) + k, b + i * (n + 1) + k + 1, b + (i + 1) * (n + 1) + k + 1, b + (i + 1) * (n + 1) + k)
                F.append(f if flip else f[::-1])
                l = light(i / max(1, len(rows) - 1), k) * (0.72 if flip else 1.0)
                UV.append([tone(color, l)] * 4)

# cape: ผ้าคลุมไหล่มีจีบลึก + ปกผ้าคลุมบ่า + ขอบทองด้านล่าง + เข็มกลัดทองอัญมณีที่หน้าอก
w_cape = lambda p, f: mixw({'hips': 1}, {'spine': 1}, mix(p.z, 0.28, 0.64))
sheet_cloth([
    (0.778, 1.65, 0.134, 0.110, 0.0),
    (0.715, 1.52, 0.178, 0.145, 0.014),
    (0.585, 1.36, 0.205, 0.184, 0.032),
    (0.440, 1.26, 0.232, 0.220, 0.050),
    (0.295, 1.20, 0.258, 0.252, 0.068),
    (0.185, 1.15, 0.278, 0.275, 0.082),
], 'felt', w_cape, 14, lambda f, k: 1.0 - 0.22 * f + 0.06 * (k % 2))
# ขอบทองที่ชายผ้าคลุม
sheet_cloth([
    (0.220, 1.17, 0.272, 0.268, 0.078),
    (0.178, 1.15, 0.282, 0.279, 0.084),
], 'straw', w_cape, 14, lambda f, k: 1.02)
# ผ้าคลุมบ่าชั้นบน (shoulder mantle) + เข็มกลัดทองอัญมณี
rings(rows_of([
    (0.680, 0.176, 0.154, 0.004), (0.718, 0.170, 0.148, 0.002),
    (0.758, 0.156, 0.136, 0.0), (0.796, 0.132, 0.118, 0.002), (0.816, 0.106, 0.098, 0.004)
]), 'felt', SPINE, 20, (False, True), lambda f: 0.86 + 0.14 * f)
rings(rows_of([(0.674, 0.180, 0.158, 0.004), (0.692, 0.178, 0.156, 0.004)]), 'straw', SPINE, 20, (False, False))
ball((0, -0.142, 0.752), (0.030, 0.015, 0.030), 'straw', SPINE, 6, 10)
ball((0, -0.152, 0.752), (0.016, 0.010, 0.016), 'accent', SPINE, 5, 8)
part('cape')

# robe: ชุดคลุมยาวหลายชั้น + แผงผ้าขาวพาดกลาง + ขอบทอง + หนังสือเวทและขวดยาห้อยเอว (ตาม G011-people-mages)
rings(rows_of([
    (0.095, 0.242, 0.214, 0), (0.104, 0.252, 0.222, 0),
    (0.200, 0.230, 0.198, 0), (0.335, 0.198, 0.172, 0), (0.475, 0.180, 0.158, 0)
]), 'felt', cloth, 22, (False, False), lambda f: 0.76 + 0.24 * f)
# แถบขอบทองชายชุดคลุม
rings(rows_of([
    (0.092, 0.248, 0.220, 0), (0.100, 0.258, 0.228, 0),
    (0.138, 0.250, 0.220, 0), (0.144, 0.242, 0.212, 0)
]), 'straw', cloth, 22, (False, False))
# แผงผ้าคล้องคอ/ชายเสื้อกลางสีขาวกุ๊นขอบทองด้านหน้า (stole/tabard)
b = len(V)
stole_rows = [(0.130, 0.246, 0.222), (0.250, 0.218, 0.194), (0.380, 0.188, 0.168), (0.490, 0.178, 0.158), (0.610, 0.160, 0.140), (0.720, 0.132, 0.114)]
for z, x, y in stole_rows:
    for p in front_arc(z, x, y, 0.34, 0.010, 4):
        V.append(tuple(p)); W.append(cloth(p))
for i in range(len(stole_rows) - 1):
    for k in range(4):
        F.append((b + i * 5 + k, b + i * 5 + k + 1, b + (i + 1) * 5 + k + 1, b + (i + 1) * 5 + k))
        UV.append([tone('straw' if k in (0, 3) else 'white', 0.94 + 0.01 * i)] * 4)
# หนังสือเวทปกหนังคาดทองห้อยเอวซ้าย + ขวดยาสองใบห้อยเอวขวา
box_t((0.155, -0.095, 0.385), (0.042, 0.088, 0.112), 'leather', cloth, 0.95, Matrix.Rotation(math.radians(22), 3, 'Z'))
box_t((0.155, -0.095, 0.385), (0.028, 0.078, 0.098), 'white', cloth, 1.0, Matrix.Rotation(math.radians(22), 3, 'Z'))
box_t((0.172, -0.105, 0.385), (0.016, 0.028, 0.028), 'straw', cloth, 1.08, Matrix.Rotation(math.radians(22), 3, 'Z'))
for dx, col in ((-0.125, 'accent'), (-0.165, 'white')):
    ball(Vector((dx, -0.130, 0.390)), (0.024, 0.024, 0.032), col, cloth, 5, 8)
    limb([(Vector((dx, -0.130, 0.418)), 0.010), (Vector((dx, -0.130, 0.440)), 0.012)], 'wood', cloth, 6)
part('robe')

# pauldrons: เกราะไหล่เหล็ก 3 ชั้นขอบทอง + ปลอกแขนเหล็กสองข้าง + สายสะพายหนังพาดอก (ตาม G011-people-fighters)
for s, d in (('R', -1), ('L', 1)):
    a = Vector(world(290 + d * 100, 690, 338))
    b_el = Vector(world(290 + d * 150, 662, 500))
    c_ha = Vector(world(290 + d * 205, 704, 614))
    g = lambda p, f, s=s: {'spine': 0.55, 'arm' + s: 0.45}
    # เกราะไหล่ 3 ชั้นซ้อนกัน
    for i, (r, z, dx) in enumerate(((0.096, 0.022, 0.010), (0.088, -0.018, 0.026), (0.078, -0.056, 0.042))):
        ball(a + Vector((d * dx, 0, z)), (r, r * 0.98, r * 0.68), 'iron', g, 5, 14, -0.15, 1.0, lambda f: 0.80 + 0.20 * f)
        rings([(a + Vector((d * dx, 0, z - 0.008)), r * 1.03, r * 1.00), (a + Vector((d * dx, 0, z + 0.008)), r * 1.03, r * 1.00)], 'straw', g, 14, (False, False))
    # ปลอกแขนเหล็ก (vambrace) ที่ปลายแขน
    wf = lambda p, f, s=s: {'fore' + s: 1}
    p1, p2 = b_el.lerp(c_ha, 0.25), b_el.lerp(c_ha, 0.88)
    limb([(p1, 0.068), (p1.lerp(p2, 0.5), 0.067), (p2, 0.065)], 'iron', wf, 10, lambda f: 0.86 + 0.14 * f)
    limb([(p2 - (p2 - p1) * 0.12, 0.071), (p2, 0.070)], 'straw', wf, 10)
# สายสะพายหนังพาดเฉียงอก
limb([(Vector((-0.11, -0.135, 0.72)), 0.018), (Vector((0.0, -0.162, 0.61)), 0.018), (Vector((0.12, -0.155, 0.48)), 0.018)], 'leather', SPINE, 6)
part('pauldrons')

# breastplate: เกราะอกเหล็กมีคอเกราะทอง + กระโปรงเกราะเอว (tassets) + ตราอกเด่น
rings(rows_of([
    (0.495, 0.176, 0.156, 0), (0.505, 0.186, 0.166, 0),
    (0.600, 0.184, 0.162, -0.006), (0.685, 0.168, 0.146, -0.004),
    (0.738, 0.136, 0.118, 0), (0.748, 0.124, 0.108, 0)
]), 'iron', cloth, 22, light=lambda f: 0.82 + 0.18 * f)
# ขอบคอเกราะทอง (gorget) + ขอบเอวทอง
rings(rows_of([(0.722, 0.146, 0.126, -0.002), (0.752, 0.132, 0.114, -0.002)]), 'straw', SPINE, 20, (False, False))
rings(rows_of([(0.492, 0.186, 0.166, 0), (0.514, 0.188, 0.168, 0)]), 'straw', cloth, 22, (False, False))
# แผ่นกระโปรงเกราะเอว (tassets) 4 แผ่นรอบสะโพก
for ang in (-42, 42, -135, 135):
    rad = math.radians(ang)
    px, py = 0.162 * math.sin(rad), -0.146 * math.cos(rad)
    m = Matrix.Rotation(-rad, 3, 'Z')
    box_t((px, py, 0.382), (0.098, 0.018, 0.135), 'iron', cloth, 0.94, m)
    box_t((px, py, 0.318), (0.100, 0.022, 0.018), 'straw', cloth, 1.05, m)
# ตราโล่ทอง + อัญมณีกลางอก
ball((0, -0.170, 0.625), (0.044, 0.016, 0.052), 'straw', SPINE, 6, 10)
ball((0, -0.182, 0.625), (0.022, 0.012, 0.026), 'accent', SPINE, 5, 8)
part('breastplate')

# helm: หมวกเกราะอัศวินปีกบาน + กันจมูก + ขอบหมุดทอง + หงอนพู่ยาว (ตาม G011-people-fighters)
cap((0.176, 0.168, 0.168), -0.06, 'iron', (0, 0.012, 0.014), -6, 8, lambda f: 0.84 + 0.16 * f)
# ปีกหมวกเกราะบานออกเล็กน้อย + แถบขอบทอง
brim(0.024, 0.170, 0.214, 0.016, 'iron', 0.022)
rings([(HC + Vector((0, 0.010, 0.022)), 0.178, 0.170), (HC + Vector((0, 0.010, 0.050)), 0.182, 0.174)], 'straw', HEAD, 22, (False, False))
# แผ่นกันจมูก (nasal bar) และกันแก้ม
box_t(HC + Vector((0, -0.174, -0.005)), (0.024, 0.018, 0.088), 'iron', HEAD, 1.04)
for d in (-1, 1):
    box_t(HC + Vector((d * 0.155, -0.055, -0.035)), (0.022, 0.068, 0.095), 'iron', HEAD, 0.90)
# หงอนพู่ขนม้าโค้งใหญ่เด่นชัด
for i in range(9):
    t = i / 8.0
    ball(HC + Vector((0, -0.075 + 0.29 * t, 0.192 + 0.072 * math.sin(t * 2.9) - 0.09 * t)), (0.026, 0.046, 0.054), 'accent', HEAD, 5, 8)
part('helm')

# circlet: มงกุฎรัดเกล้าทองมียอดแหลม 3 แฉกและอัญมณีเด่น
rings([(HC + Vector((0, 0.004, 0.062)), 0.158, 0.150), (HC + Vector((0, 0.004, 0.068)), 0.170, 0.162), (HC + Vector((0, 0.004, 0.092)), 0.168, 0.160), (HC + Vector((0, 0.004, 0.098)), 0.156, 0.148)], 'straw', HEAD, 22)
# แฉกมงกุฎด้านหน้า 3 ยอด
for dx, dz, r in ((0.0, 0.128, 0.022), (-0.064, 0.114, 0.016), (0.064, 0.114, 0.016)):
    ball(HC + Vector((dx, -0.156 + abs(dx) * 0.25, dz)), (r, 0.014, r * 1.45), 'straw', HEAD, 5, 8)
ball(HC + Vector((0, -0.168, 0.090)), (0.024, 0.014, 0.030), 'accent', HEAD, 5, 8)
part('circlet')

# hat_wizard: หมวกจอมเวทปลายงอ + ปีกกว้าง + เข็มขัดหมวกทองหัวเข็มขัด + ดาวทองประดับ
brim(0.072, 0.152, 0.290, 0.016, 'felt', 0.036)
rings([
    (HC + Vector((0, 0.006, 0.070)), 0.162, 0.154),
    (HC + Vector((0, 0.010, 0.155)), 0.126, 0.120),
    (HC + Vector((0.008, 0.024, 0.245)), 0.084, 0.080),
    (HC + Vector((0.028, 0.062, 0.325)), 0.050, 0.048),
    (HC + Vector((0.062, 0.116, 0.378)), 0.026, 0.026),
    (HC + Vector((0.092, 0.162, 0.365)), 0.008, 0.008),
], 'felt', HEAD, 20, light=lambda f: 0.85 + 0.15 * f)
rings([(HC + Vector((0, 0.006, 0.080)), 0.169, 0.161), (HC + Vector((0, 0.008, 0.114)), 0.155, 0.148)], 'straw', HEAD, 20, (False, False))
box_t(HC + Vector((0, -0.156, 0.096)), (0.048, 0.022, 0.044), 'straw', HEAD, 1.08)
ball(HC + Vector((0, -0.168, 0.096)), (0.020, 0.012, 0.020), 'accent', HEAD, 5, 8)
# ดาวทองประดับบนหมวกจอมเวท
for sx, sy, sz in ((-0.085, -0.092, 0.185), (0.075, -0.078, 0.235), (-0.032, -0.064, 0.285)):
    ball(HC + Vector((sx, sy, sz)), (0.018, 0.014, 0.018), 'straw', HEAD, 4, 6)
part('hat_wizard')

# cowl: ฮู้ดคลุมศีรษะปลายแหลมพร้อมผ้าคลุมบ่ากุ๊นขอบทอง + จี้ดวงอาทิตย์กลางอก (ตาม G011-people-mages & fighters)
make_hood(0.188, 'felt', 0.065, 'straw', lambda f: 0.80 + 0.20 * f)
rings(rows_of([
    (0.665, 0.182, 0.160, 0.004), (0.715, 0.174, 0.152, 0.004),
    (0.768, 0.160, 0.140, 0.006), (0.810, 0.132, 0.120, 0.010)
]), 'felt', SPINE, 20, (False, True), lambda f: 0.82 + 0.18 * f)
rings(rows_of([(0.660, 0.186, 0.164, 0.004), (0.678, 0.184, 0.162, 0.004)]), 'straw', SPINE, 20, (False, False))
# จี้ดาวทอง + อัญมณีกลางอก
ball((0, -0.155, 0.722), (0.028, 0.014, 0.028), 'straw', SPINE, 5, 8)
ball((0, -0.164, 0.722), (0.015, 0.010, 0.015), 'accent', SPINE, 4, 8)
part('cowl')

# shield: โล่อัศวินทรง Heater Shield (ยอดโค้ง ปลายล่างแหลม) มีขอบเหล็ก ลายแบ่งสี และปุ่มกลางทอง!
c_ha = Vector(world(290 + 205, 704, 614))
k_sh = Vector(world(290 + 150, 662, 500)).lerp(c_ha, 0.72) + Vector((0.056, 0, 0))
g_sh = lambda p, f: {'foreL': 1}
def heater_outline(scale=1.0):
    pts = [
        (0.0, -0.22), (0.095, -0.15), (0.145, -0.04), (0.162, 0.08),
        (0.155, 0.17), (0.08, 0.19), (0.0, 0.195), (-0.08, 0.19),
        (-0.155, 0.17), (-0.162, 0.08), (-0.145, -0.04), (-0.095, -0.15),
    ]
    return [(y * scale, z * scale) for y, z in pts]
def add_shield_layer(scale, x0, x1, color, light=1.0):
    outline = heater_outline(scale)
    n = len(outline)
    b = len(V)
    for x in (x0, x1):
        for y, z in outline:
            p = k_sh + Vector((x, y, z))
            V.append(tuple(p)); W.append(g_sh(p, 0))
    for i in range(n):
        j = (i + 1) % n
        F.append((b + i, b + j, b + n + j, b + n + i))
        UV.append([tone(color, light * 0.90)] * 4)
    F.append(tuple(b + i for i in range(n))); UV.append([tone(color, light * 0.80)] * n)
    F.append(tuple(b + n + i for i in range(n - 1, -1, -1))); UV.append([tone(color, light)] * n)

add_shield_layer(1.06, 0.0, 0.022, 'iron', 0.95)
add_shield_layer(0.92, 0.020, 0.034, 'felt', 1.0)
# กากบาททองและปุ่มกลางโล่
box_t(k_sh + Vector((0.036, 0.0, 0.01)), (0.012, 0.25, 0.034), 'straw', g_sh, 1.06)
box_t(k_sh + Vector((0.036, 0.0, -0.01)), (0.012, 0.034, 0.34), 'straw', g_sh, 1.06)
ball(k_sh + Vector((0.042, 0.0, 0.01)), (0.022, 0.048, 0.048), 'straw', g_sh, 5, 10)
ball(k_sh + Vector((0.056, 0.0, 0.01)), (0.012, 0.024, 0.024), 'accent', g_sh, 4, 8)
part('shield')

# quiver: กระบอกลูกธนูหนังขอบทองเหลือง + สายสะพาย + ลูกธนู 7 ดอก
limb([(Vector((-0.02, 0.152, 0.45)), 0.042), (Vector((-0.052, 0.160, 0.60)), 0.048), (Vector((-0.088, 0.162, 0.745)), 0.054)], 'leather', SPINE, 12)
limb([(Vector((-0.082, 0.161, 0.725)), 0.058), (Vector((-0.090, 0.162, 0.752)), 0.058)], 'straw', SPINE, 12)
limb([(Vector((-0.085, 0.145, 0.75)), 0.015), (Vector((-0.11, -0.125, 0.68)), 0.015), (Vector((0.12, -0.148, 0.48)), 0.015)], 'leather', SPINE, 6)
for i in range(7):
    ang = i * 2 * math.pi / 7.0
    rr = 0.028 if i < 6 else 0.0
    p = Vector((-0.088 + rr * math.cos(ang), 0.162 + rr * math.sin(ang), 0.745))
    limb([(p, 0.006), (p + Vector((-0.028, 0.006, 0.115)), 0.006)], 'wood', SPINE, 5)
    ball(p + Vector((-0.032, 0.007, 0.130)), (0.013, 0.018, 0.034), 'accent' if i % 2 else 'white', SPINE, 4, 6)
part('quiver')

# ---- ก๊อบลิน & ออร์ค (คงรายละเอียดจาก little.py ครบ)
for d in (-1, 1):
    rings([(HC + Vector((d * 0.135, 0.010, 0.020)), 0.030, 0.046, Vector((0, 1, 0)), Vector((0, 0, 1))),
           (HC + Vector((d * 0.200, 0.020, 0.050)), 0.020, 0.050, Vector((0, 1, 0)), Vector((0, 0, 1))),
           (HC + Vector((d * 0.275, 0.040, 0.090)), 0.012, 0.032, Vector((0, 1, 0)), Vector((0, 0, 1))),
           (HC + Vector((d * 0.350, 0.062, 0.128)), 0.003, 0.006, Vector((0, 1, 0)), Vector((0, 0, 1)))], 'skin', HEAD, 8, light=lambda f: 0.96 - 0.12 * f)
    rings([(HC + Vector((d * 0.165, -0.018, 0.032)), 0.006, 0.026, Vector((0, 1, 0)), Vector((0, 0, 1))),
           (HC + Vector((d * 0.270, 0.022, 0.084)), 0.004, 0.012, Vector((0, 1, 0)), Vector((0, 0, 1)))], 'cheek', HEAD, 6, light=lambda f: 0.8)
limb([(HC + Vector((0, -0.138, -0.004)), 0.030), (HC + Vector((0, -0.190, -0.022)), 0.026), (HC + Vector((0, -0.232, -0.052)), 0.012)], 'skin', HEAD, 8, lambda f: 0.98)
limb([(HC + Vector((0.040, -0.138, -0.070)), 0.010), (HC + Vector((0.042, -0.152, -0.044)), 0.003)], 'white', HEAD, 5)
for d in (-1, 1):
    ball(HC + Vector((d * 0.056, -0.140, 0.030)), (0.027, 0.014, 0.027), 'straw', HEAD, 5, 8)
    ball(HC + Vector((d * 0.056, -0.152, 0.028)), (0.010, 0.008, 0.015), 'eye', HEAD, 4, 6)
rings([(HC + Vector((0, 0.010, 0.118)), 0.110, 0.108), (HC + Vector((0, 0.012, 0.150)), 0.066, 0.064), (HC + Vector((0, 0.012, 0.166)), 0.012, 0.012)], 'accent', HEAD, 14)
part('goblin')

for d in (-1, 1):
    limb([(HC + Vector((d * 0.100, -0.010, 0.110)), 0.034), (HC + Vector((d * 0.150, -0.018, 0.170)), 0.026), (HC + Vector((d * 0.165, -0.040, 0.225)), 0.006)], 'white', HEAD, 8, lambda f: 0.95)
    limb([(HC + Vector((d * 0.058, -0.130, -0.085)), 0.017), (HC + Vector((d * 0.064, -0.158, -0.050)), 0.013), (HC + Vector((d * 0.058, -0.166, -0.012)), 0.003)], 'white', HEAD, 6)
    limb([(HC + Vector((d * 0.020, -0.146, 0.060)), 0.016), (HC + Vector((d * 0.090, -0.126, 0.072)), 0.017)], 'hair', HEAD, 6)
    rings([(HC + Vector((d * 0.140, 0.008, 0.010)), 0.024, 0.030, Vector((0, 1, 0)), Vector((0, 0, 1))),
           (HC + Vector((d * 0.188, 0.018, 0.020)), 0.010, 0.022, Vector((0, 1, 0)), Vector((0, 0, 1)))], 'skin', HEAD, 8, light=lambda f: 0.9)
ball(HC + Vector((0, -0.156, -0.012)), (0.040, 0.030, 0.030), 'skin', HEAD, 5, 8, light=lambda f: 0.92)
for i in range(15):
    a = 2 * math.pi * i / 15
    p = Vector((0.165 * math.sin(a), 0.142 * math.cos(a), 0.752))
    limb([(p, 0.040), (p + Vector((0.055 * math.sin(a), 0.050 * math.cos(a), -0.055)), 0.030), (p + Vector((0.078 * math.sin(a), 0.070 * math.cos(a), -0.115)), 0.004)], 'hair', SPINE, 6, lambda f, q=0.80 + 0.2 * (i % 2): q)
part('ogre')

STYLES = [k for k in PARTS if k != 'body']

# =====================================================================
# 3. TOOLS & HERO WEAPONS (ครบทุกชิ้นตาม VillagerView3D.TOOLS + อัปเกรดอาวุธฮีโร่)
# =====================================================================
T = lambda p, f=0: {'tool': 1}
def pipe_t(a, b, r0, r1, col, n=8, lit=1.0):
    limb([(Vector(a), r0), (Vector(b), r1)], col, T, n, lambda f: lit)

# rake
pipe_t((0, 0, -0.02), (0, 0, 0.78), 0.016, 0.016, 'wood', 8)
box_t((0, 0, 0.0), (0.28, 0.026, 0.028), 'wood', T, 0.96)
for i in range(7):
    box_t((-0.12 + 0.04 * i, -0.035, 0.0), (0.014, 0.075, 0.014), 'iron', T, 0.92)
part('rake')

# axe
pipe_t((0, 0, -0.04), (0, 0, 0.54), 0.018, 0.016, 'wood', 8)
box_t((0, 0.05, 0.02), (0.026, 0.12, 0.11), 'iron', T, 1.02)
box_t((0, 0.11, 0.02), (0.010, 0.03, 0.13), 'iron', T, 1.12)
part('axe')

# pick
pipe_t((0, 0, -0.04), (0, 0, 0.54), 0.018, 0.016, 'wood', 8)
box_t((0, 0, 0.02), (0.034, 0.06, 0.05), 'iron', T, 0.92)
for d in (-1, 1):
    pipe_t((0, 0, 0.02), (0, d * 0.21, 0.08), 0.020, 0.005, 'iron', 6, 1.05)
part('pick')

# bow
bow_pts = [(Vector((0, -0.09 * math.sin(math.pi * i / 10), -0.04 + 0.88 * i / 10)), 0.015 - 0.005 * abs(i - 5) / 5) for i in range(11)]
limb(bow_pts, 'wood', T, 7, lambda f: 0.95)
pipe_t((0, 0, -0.04), (0, 0, 0.84), 0.004, 0.004, 'white', 5)
part('bow')

# bread, bowl, ladle, lute
ball((0, 0, 0), (0.095, 0.068, 0.052), 'straw', T, 6, 12, light=lambda f: 0.86 + 0.14 * f)
part('bread')
ball((0, 0, 0), (0.072, 0.072, 0.055), 'wood', T, 5, 10, -0.9, 0.1)
ball((0, 0, 0.005), (0.060, 0.060, 0.012), 'straw', T, 3, 10)
part('bowl')
pipe_t((0, 0, 0.0), (0, 0, 0.40), 0.010, 0.010, 'wood', 6)
ball((0, 0, 0.0), (0.034, 0.034, 0.026), 'wood', T, 4, 8)
part('ladle')
ball((0, 0.02, 0), (0.088, 0.056, 0.116), 'wood', T, 6, 10)
box_t((0, -0.012, 0.20), (0.030, 0.018, 0.22), 'wood', T, 0.92)
box_t((0, 0.012, 0.325), (0.036, 0.018, 0.06), 'wood', T, 0.92)
box_t((0, -0.035, 0.0), (0.050, 0.008, 0.050), 'iron', T, 0.72)
part('lute')

# club
pipe_t((0, 0, -0.10), (0, 0, 0.12), 0.064, 0.054, 'wood', 8)
pipe_t((0, 0, 0.12), (0, 0, 0.52), 0.052, 0.022, 'wood', 8)
for d in (-1, 1):
    for z in (-0.05, 0.05):
        pipe_t((d * 0.052, 0, z), (d * 0.095, 0, z), 0.012, 0.003, 'iron', 5)
part('club')

# sword: ดาบอัศวินมีร่องดาบ กระบังมือทองโค้ง และหัวดาบทอง
rings([
    (Vector((0, 0, -0.38)), 0.004, 0.004),
    (Vector((0, 0, -0.26)), 0.012, 0.042),
    (Vector((0, 0, 0.05)), 0.016, 0.046),
    (Vector((0, 0, 0.31)), 0.018, 0.048),
], 'iron', T, 8, light=lambda f: 0.96 + 0.08 * f)
box_t((0, 0, 0.33), (0.034, 0.22, 0.034), 'straw', T, 1.06)
for d in (-1, 1):
    ball((0, d * 0.112, 0.322), (0.020, 0.020, 0.020), 'straw', T, 4, 8)
pipe_t((0, 0, 0.34), (0, 0, 0.49), 0.018, 0.017, 'leather', 8)
ball((0, 0, 0.51), (0.028, 0.028, 0.028), 'straw', T, 5, 10)
part('sword')

# great_axe: ขวานศึกสองคมขอบโค้งใหญ่ + คอทอง + ยอดแหลม
pipe_t((0, 0, -0.16), (0, 0, 0.72), 0.022, 0.020, 'wood', 8)
pipe_t((0, 0, -0.24), (0, 0, -0.12), 0.004, 0.024, 'iron', 6, 1.08)
box_t((0, 0, 0.01), (0.046, 0.080, 0.085), 'iron', T, 0.95)
for z in (-0.06, 0.08):
    rings([(Vector((0, 0, z)), 0.034, 0.034), (Vector((0, 0, z + 0.025)), 0.034, 0.034)], 'straw', T, 10)
for d in (-1, 1):
    box_t((0, d * 0.095, 0.01), (0.022, 0.11, 0.13), 'iron', T, 1.02)
    box_t((0, d * 0.162, 0.01), (0.010, 0.045, 0.20), 'iron', T, 1.12)
ball((0, 0, 0.73), (0.028, 0.028, 0.026), 'straw', T, 4, 8)
part('great_axe')

# staff: คทาจอมเวท/นักบวชยอดวงแหวนดวงอาทิตย์ทอง + ลูกแก้วคริสตัล (ตาม G011-people-mages!)
limb([(Vector((0, 0, -0.28)), 0.019), (Vector((0, 0, 0.20)), 0.021), (Vector((0, 0, 0.68)), 0.024)], 'wood', T, 8)
rings([(Vector((0, 0, -0.25)), 0.032, 0.032), (Vector((0, 0, -0.29)), 0.036, 0.036)], 'straw', T, 10)
# วงแหวนทอง astrolabe รอบลูกแก้ว
for k in range(12):
    a0, a1 = 2 * math.pi * k / 12, 2 * math.pi * (k + 1) / 12
    p0 = Vector((0, 0.088 * math.cos(a0), -0.39 + 0.088 * math.sin(a0)))
    p1 = Vector((0, 0.088 * math.cos(a1), -0.39 + 0.088 * math.sin(a1)))
    pipe_t(p0, p1, 0.011, 0.011, 'straw', 6, 1.08)
for ang in (0, 45, 90, 135, 180, 225, 270, 315):
    ra = math.radians(ang)
    p0 = Vector((0, 0.092 * math.cos(ra), -0.39 + 0.092 * math.sin(ra)))
    p1 = Vector((0, 0.140 * math.cos(ra), -0.39 + 0.140 * math.sin(ra)))
    pipe_t(p0, p1, 0.010, 0.002, 'straw', 5, 1.10)
ball(Vector((0, 0, -0.39)), (0.048, 0.048, 0.056), 'accent', T, 7, 12)
part('staff')

# scythe: เคียวสงคราม
limb([(Vector((0, -0.02, 0.70)), 0.020), (Vector((0, 0.012, 0.30)), 0.021), (Vector((0, 0, -0.10)), 0.021), (Vector((0, -0.012, -0.44)), 0.024)], 'wood', T, 8)
limb([(Vector((0, 0.01, 0.16)), 0.013), (Vector((0, 0.115, 0.13)), 0.015)], 'wood', T, 6)
rings([(Vector((0, -0.012, z)), 0.036, 0.036) for z in (-0.36, -0.45)], 'straw', T, 10)
rings([(Vector((0, 0.02 + 0.60 * math.sin(1.25 * q), -0.41 - 0.10 * math.sin(3.0 * q) + 0.30 * q * q)), 0.014 * (1 - 0.75 * q), 0.082 * (1 - q) ** 0.55 + 0.003, Vector((1, 0, 0)), Vector((0, -math.sin(0.95 * q - 0.25), math.cos(0.95 * q - 0.25)))) for q in [i / 9 for i in range(10)]], 'iron', T, 8, light=lambda f: 0.92 + 0.08 * f)
part('scythe')

# hammer: ค้อนสงครามคาดวงแหวนทอง + ยอดแหลม
limb([(Vector((0, 0, 0.72)), 0.026), (Vector((0, 0, 0.30)), 0.022), (Vector((0, 0, -0.02)), 0.024)], 'wood', T, 8)
rings([(Vector((0, 0, z)), 0.034, 0.034) for z in (0.69, 0.75)], 'straw', T, 10)
pipe_t((0, 0, -0.10), (0, 0, -0.22), 0.024, 0.004, 'iron', 6, 1.08)
Y_AX = (Vector((1, 0, 0)), Vector((0, 0, 1)))
rings([(Vector((0, y, -0.02)), r, r, *Y_AX) for y, r in ((-0.215, 0.072), (-0.195, 0.098), (-0.110, 0.098), (-0.090, 0.074), (0.090, 0.074), (0.110, 0.098), (0.195, 0.098), (0.215, 0.072))], 'iron', T, 8)
for y in (-0.155, 0.155):
    rings([(Vector((0, y + d, -0.02)), 0.106, 0.106, *Y_AX) for d in (-0.018, 0.018)], 'straw', T, 8)
rings([(Vector((0, 0, z)), 0.052, 0.052) for z in (-0.105, 0.065)], 'leather', T, 8)
part('hammer')

# mug
limb([(Vector((0, 0, -0.055)), 0.050), (Vector((0, 0, 0.0)), 0.054), (Vector((0, 0, 0.055)), 0.050)], 'wood', T, 9)
ball(Vector((0, 0, 0.062)), (0.050, 0.050, 0.026), 'white', T, 5, 9)
for a, b in (((0, 0.050, 0.035), (0, 0.092, 0.022)), ((0, 0.092, 0.022), (0, 0.092, -0.022)), ((0, 0.092, -0.022), (0, 0.050, -0.035))):
    limb([(Vector(a), 0.011), (Vector(b), 0.011)], 'wood', T, 5)
part('mug')

# =====================================================================
# 4. BUILD MESHES, SKELETON, ANIMATIONS & EXPORT (100% ตรงกับ little.glb)
# =====================================================================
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
    if name == 'body' or name in STYLES:
        me.polygons.foreach_set('use_smooth', [len(p.vertices) == 4 for p in me.polygons])
    return me

OBS = {}
for k, (a, b) in PARTS.items():
    OBS[k] = bpy.data.objects.new(k, build_mesh(k, a, b))
    sc.collection.objects.link(OBS[k])

# วัสดุเปล่ามาตรฐาน (ในเกมถูกแทนด้วย person.gdshader ทันที)
mt = bpy.data.materials.new('little_v2')
mt.use_nodes = True
for o in OBS.values():
    o.data.materials.append(mt)

# โครงกระดูกชุดเดียวกับ person.py / little.py เป๊ะทุกข้อต่อ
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

# แอนิเมชันทั้ง 11 ท่าจาก person.py เป๊ะ (idle, walk, work, chop, shoot, eat, sit, sing, play, supper, cook)
SRC = open('tools/blender/person.py', encoding='utf8').read()
anim_code = SRC[SRC.index('# animation:'):SRC.index('bpy.ops.export_scene.gltf')]
exec(anim_code)

bpy.ops.export_scene.gltf(filepath=OUT_GLB, export_materials='NONE', export_animation_mode='NLA_TRACKS', export_force_sampling=True)
print('little_v2 exported ->', OUT_GLB, '| faces:', len(F), '| parts:', len(PARTS))
