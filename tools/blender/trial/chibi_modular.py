"""Complete modular Chibi Low-Poly villager, hero, and monster kit built from G015 Sheets 1-5.
Drop-in compatible with assets/models/little.glb (exact 43 part names, 12-bone rig, 11 NLA poses,
and person.gdshader 14-slot UV palette).
Usage (repo root): model-python tools/blender/trial/chibi_modular.py
Exports: assets/incoming/chibi_modular.glb
"""
import bpy
import bmesh
import math
import os
import tempfile
import numpy as np
from mathutils import Vector, Matrix

# Reset scene cleanly
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.fps = 24

# Palette matching view3d/painted/person.gdshader (UV.x picks slot, UV.y is painted light in Godot)
COLORS = [
    'skin', 'cloth', 'trousers', 'hair', 'boots', 'leather', 'wood',
    'iron', 'straw', 'eye', 'cheek', 'accent', 'white', 'felt',
]


def tone(name, light=1.0):
    """Return Blender UV (u, v) so after glTF V-flip, Godot reads UV.x = slot, UV.y = light."""
    return ((COLORS.index(name) + 0.5) / 16.0, 1.0 - max(0.0, min(1.0, light)))


# Global mesh builder buffers
V, F, UV, W = [], [], [], []
PARTS = {}
# รัศมีที่นับเป็นชิ้นใหญ่ และมุมระหว่างหน้าที่เกินนี้ยังเป็นสันคม
BIG = 0.10
CREASE = math.radians(52)


def part(name):
    start = max((b for _, b in PARTS.values()), default=0)
    PARTS[name] = (start, len(V))


def mix(v, a, b):
    return min(1.0, max(0.0, (v - a) / (b - a))) if b != a else 0.0


def mixw(a, b, k):
    return {g: a.get(g, 0.0) * (1.0 - k) + b.get(g, 0.0) * k for g in set(a) | set(b)}


def spow(x, p):
    return math.copysign(abs(x) ** p, x)


# Bone weight helpers for Chibi proportions (total height ~1.02)
HEAD = lambda p, f=0.0: {'head': 1.0}
SPINE = lambda p, f=0.0: {'spine': 1.0}
HIPS = lambda p, f=0.0: {'hips': 1.0}
TOOL = lambda p, f=0.0: {'tool': 1.0}


def torso_w(p, f=0.0):
    up = mix(p.z, 0.36, 0.48)
    low = (1.0 - mix(p.z, 0.25, 0.37)) * 0.45
    c = mix(p.x, -0.10, 0.10)
    return {
        'spine': up,
        'hips': (1.0 - up) * (1.0 - low),
        'thighL': (1.0 - up) * low * c,
        'thighR': (1.0 - up) * low * (1.0 - c),
    }


def robe_w(p, f=0.0):
    up = mix(p.z, 0.34, 0.45)
    leg = (1.0 - mix(p.z, 0.08, 0.32)) * 0.65
    c = mix(p.x, -0.12, 0.12)
    return {
        'spine': up,
        'hips': (1.0 - up) * (1.0 - leg),
        'thighL': (1.0 - up) * leg * c,
        'thighR': (1.0 - up) * leg * (1.0 - c),
    }


def cape_w(p, f=0.0):
    return mixw({'hips': 1.0}, {'spine': 1.0}, mix(p.z, 0.22, 0.48))


# Core low-poly procedural primitives
def rings(rows, color, weight, n=10, close=(True, True), light=None, power=2.0, phase=0.0):
    """Loft closed rings along custom cross-sections.
    row: (center, rx, ry) or (center, rx, ry, u_axis, v_axis)
    """
    # ชิ้นใหญ่ที่เห็นขอบชัด (หัว ผม หมวก ลำตัว) เพิ่มเหลี่ยมเป็นสองเท่า จุดเดิมยังอยู่ที่เดิม
    if n >= 8 and max(max(row[1], row[2]) for row in rows) > BIG:
        n *= 2
    b = len(V)
    e = 2.0 / power
    m = len(rows)
    for i, row in enumerate(rows):
        c, rx, ry = row[:3]
        u, v = row[3:] if len(row) > 3 else (Vector((1, 0, 0)), Vector((0, 1, 0)))
        c = Vector(c)
        frac = i / max(1, m - 1)
        for k in range(n):
            t = 2.0 * math.pi * k / n + phase
            p = c + u * (rx * spow(math.cos(t), e)) + v * (ry * spow(math.sin(t), e))
            V.append(tuple(p))
            W.append(weight(p, frac))
    lit = light or (lambda f: 1.0)
    for i in range(m - 1):
        fa = lit(i / max(1, m - 1))
        fb = lit((i + 1) / max(1, m - 1))
        for k in range(n):
            j = (k + 1) % n
            F.append((b + i * n + k, b + i * n + j, b + (i + 1) * n + j, b + (i + 1) * n + k))
            UV.append([tone(color, fa), tone(color, fa), tone(color, fb), tone(color, fb)])
    for i, on in ((0, close[0]), (m - 1, close[1])):
        if on:
            fl = lit(i / max(1, m - 1))
            ring = [b + i * n + k for k in range(n)]
            if i == 0:
                ring.reverse()
            F.append(tuple(ring))
            UV.append([tone(color, fl)] * n)


def ellipsoid(c, r, color, weight, lat=5, n=10, z0=-1.0, z1=1.0, light=None,
              tilt=0.0, rot_z=0.0, power=2.0, vpower=2.0, phase=0.0):
    """Faceted super-ellipsoid (great for chunky squircle heads, cheeks, pom-poms)."""
    rows = []
    c = Vector(c)
    m = Matrix.Rotation(math.radians(rot_z), 3, 'Z') @ Matrix.Rotation(math.radians(tilt), 3, 'X')
    u = m @ Vector((1, 0, 0))
    v = m @ Vector((0, 1, 0))
    ev = 2.0 / vpower
    a0, a1 = math.asin(max(-1.0, min(1.0, z0))), math.asin(max(-1.0, min(1.0, z1)))
    for i in range(lat + 1):
        a = a0 + (a1 - a0) * i / lat
        q = max(0.03, abs(math.cos(a)) ** ev)
        sz = spow(math.sin(a), ev)
        o = Vector((0, 0, r[2] * sz))
        rows.append((c + m @ o, r[0] * q, r[1] * q, u, v))
    rings(rows, color, weight, n=n, light=light, power=power, phase=phase)


def limb(points, color, weight, n=8, light=None, power=2.0, close=(True, True)):
    """Loft a tube along [(pos, r) or (pos, rx, ry)]."""
    rows = []
    m = len(points)
    for i, pt in enumerate(points):
        p = Vector(pt[0])
        rx = pt[1]
        ry = pt[2] if len(pt) > 2 else rx
        a = Vector(points[max(0, i - 1)][0])
        b = Vector(points[min(m - 1, i + 1)][0])
        d = (b - a)
        d = d.normalized() if d.length > 1e-6 else Vector((0, 0, 1))
        ref = Vector((0, 1, 0)) if abs(d.y) < 0.92 else Vector((1, 0, 0))
        u = d.cross(ref).normalized()
        v = d.cross(u).normalized()
        rows.append((p, rx, ry, u, v))
    rings(rows, color, weight, n=n, close=close, light=light, power=power)


def box(c, s, color, weight, rot=(0.0, 0.0, 0.0), light=1.0, bevel=0.0):
    """Axis-aligned or rotated box (optional simple top/bottom taper via bevel)."""
    b = len(V)
    c = Vector(c)
    rm = Matrix.Rotation(math.radians(rot[2]), 3, 'Z') @ Matrix.Rotation(math.radians(rot[1]), 3, 'Y') @ Matrix.Rotation(math.radians(rot[0]), 3, 'X')
    for x in (-1, 1):
        for y in (-1, 1):
            for z in (-1, 1):
                k = 1.0 - bevel if z > 0 else 1.0
                p = c + rm @ Vector((x * s[0] * 0.5 * k, y * s[1] * 0.5 * k, z * s[2] * 0.5))
                V.append(tuple(p))
                W.append(weight(p, 0.5 + 0.5 * z))
    faces = ((0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5))
    for f in faces:
        F.append(tuple(b + i for i in f))
        UV.append([tone(color, light)] * 4)


def prism(pts_xy, z0, z1, color, weight, mat=None, light=1.0):
    """Extrude a 2D polygon [(x, y), ...] from z0 to z1 with optional 4x4 transform mat."""
    b = len(V)
    n = len(pts_xy)
    mat = mat or Matrix.Identity(4)
    for z in (z0, z1):
        for x, y in pts_xy:
            p = mat @ Vector((x, y, z))
            V.append(tuple(p))
            W.append(weight(p, 0.0 if z == z0 else 1.0))
    for i in range(n):
        j = (i + 1) % n
        F.append((b + i, b + j, b + n + j, b + n + i))
        UV.append([tone(color, light)] * 4)
    F.append(tuple(b + i for i in reversed(range(n))))
    UV.append([tone(color, light * 0.90)] * n)
    F.append(tuple(b + n + i for i in range(n)))
    UV.append([tone(color, light)] * n)


def slab_sheet(grid_pts, color, weight, thickness=0.014, light_fn=None):
    """Solid double-sided thin curved sheet from a 2D grid of Vector points [row][col]."""
    nr = len(grid_pts)
    nc = len(grid_pts[0])
    # Compute smooth per-vertex outward normal
    norms = [[Vector((0, 0, 0)) for _ in range(nc)] for _ in range(nr)]
    for i in range(nr):
        for j in range(nc):
            du = grid_pts[i][min(nc - 1, j + 1)] - grid_pts[i][max(0, j - 1)]
            dv = grid_pts[min(nr - 1, i + 1)][j] - grid_pts[max(0, i - 1)][j]
            nrm = du.cross(dv)
            norms[i][j] = nrm.normalized() if nrm.length > 1e-6 else Vector((0, -1, 0))
    b0 = len(V)
    for i in range(nr):
        for j in range(nc):
            p = grid_pts[i][j] + norms[i][j] * (thickness * 0.5)
            V.append(tuple(p))
            W.append(weight(p, i / max(1, nr - 1)))
    b1 = len(V)
    for i in range(nr):
        for j in range(nc):
            p = grid_pts[i][j] - norms[i][j] * (thickness * 0.5)
            V.append(tuple(p))
            W.append(weight(p, i / max(1, nr - 1)))
    lit = light_fn or (lambda i, j: 1.0)
    # Front and back faces
    for i in range(nr - 1):
        for j in range(nc - 1):
            l = lit(i / max(1, nr - 1), j / max(1, nc - 1))
            a0 = b0 + i * nc + j
            F.append((a0, a0 + 1, a0 + nc + 1, a0 + nc))
            UV.append([tone(color, l)] * 4)
            a1 = b1 + i * nc + j
            F.append((a1, a1 + nc, a1 + nc + 1, a1 + 1))
            UV.append([tone(color, l * 0.78)] * 4)
    # Stitch all 4 perimeter rims
    for j in range(nc - 1):
        l0 = lit(0.0, j / max(1, nc - 1)) * 0.88
        F.append((b0 + j, b1 + j, b1 + j + 1, b0 + j + 1))
        UV.append([tone(color, l0)] * 4)
        o = (nr - 1) * nc + j
        l1 = lit(1.0, j / max(1, nc - 1)) * 0.88
        F.append((b0 + o, b0 + o + 1, b1 + o + 1, b1 + o))
        UV.append([tone(color, l1)] * 4)
    for i in range(nr - 1):
        l = lit(i / max(1, nr - 1), 0.0) * 0.88
        o = i * nc
        F.append((b0 + o, b0 + o + nc, b1 + o + nc, b1 + o))
        UV.append([tone(color, l)] * 4)
        o2 = i * nc + (nc - 1)
        F.append((b0 + o2, b1 + o2, b1 + o2 + nc, b0 + o2 + nc))
        UV.append([tone(color, l)] * 4)


def rows_of(t):
    return [((0.0, y, z), x, d) for z, x, d, y in t]


# ==============================================================================
# 1. BASE BODY — Exact Sheet 1 Orthographic Turnaround (Height = 1.02)
# ==============================================================================
HC = Vector((0.0, -0.005, 0.815))  # Head center: chin ~0.62, top ~1.015

# Legs & rolled-cuff chunky leather boots (wide-set sturdy stance)
for s, d in (('R', -1), ('L', 1)):
    lx = d * 0.088
    def wl(p, f, s=s):
        k = mix(-p.z, -0.195, -0.145)
        return {'thigh' + s: 1.0 - k, 'shin' + s: k}
    wshin = lambda p, f, s=s: {'shin' + s: 1.0}

    # Trousers (thigh to knee)
    rings([
        ((lx, -0.004, 0.165), 0.062, 0.060),
        ((lx, -0.003, 0.215), 0.068, 0.065),
        ((lx, -0.002, 0.295), 0.072, 0.068),
    ], 'trousers', wl, n=8, light=lambda f: 0.80 + 0.20 * f, power=2.3, phase=math.pi / 8)

    # Boot upper shaft
    rings([
        ((lx, -0.006, 0.040), 0.062, 0.066),
        ((lx, -0.006, 0.115), 0.064, 0.066),
        ((lx, -0.005, 0.155), 0.066, 0.066),
    ], 'boots', wshin, n=8, light=lambda f: 0.82 + 0.16 * f, power=2.4, phase=math.pi / 8)

    # Boot chunky rolled top cuff (Sheet 1 wide leather cuff)
    rings([
        ((lx, -0.005, 0.122), 0.072, 0.073),
        ((lx, -0.005, 0.142), 0.080, 0.080),
        ((lx, -0.005, 0.172), 0.082, 0.080),
        ((lx, -0.005, 0.178), 0.070, 0.070),
    ], 'leather', wshin, n=8, light=lambda f: 0.86 + 0.14 * f, power=2.5, phase=math.pi / 8)

    # Boot blocky foot + toe box + thick dark sole
    rings([
        ((lx, -0.028, 0.000), 0.068, 0.095),
        ((lx, -0.028, 0.022), 0.070, 0.098),
        ((lx, -0.025, 0.056), 0.065, 0.090),
        ((lx, -0.016, 0.074), 0.056, 0.070),
    ], 'boots', wshin, n=8, light=lambda f: 0.72 + 0.28 * f, power=2.8, phase=math.pi / 8)

# Faceted trapezoidal medieval tunic (Sheet 1)
rings(rows_of([
    (0.268, 0.168, 0.118, 0.000),
    (0.275, 0.176, 0.124, 0.000),
    (0.335, 0.164, 0.118, 0.000),
    (0.390, 0.154, 0.112, -0.002),
    (0.465, 0.158, 0.115, -0.003),
    (0.535, 0.160, 0.114, -0.002),
    (0.575, 0.136, 0.100, 0.000),
    (0.592, 0.082, 0.072, 0.000),
]), 'cloth', torso_w, n=12, light=lambda f: 0.82 + 0.18 * min(1.0, f * 1.8), power=2.6, phase=math.pi / 12)

# Tunic collar rim + front V-neck cutout detail (Sheet 1)
rings(rows_of([
    (0.578, 0.088, 0.078, -0.002),
    (0.594, 0.084, 0.074, -0.002),
    (0.602, 0.072, 0.064, -0.002),
]), 'cloth', SPINE, n=10, light=lambda f: 0.90 + 0.10 * f, power=2.2)
prism([(-0.028, 0.0), (0.028, 0.0), (0.000, -0.068)], -0.008, 0.010, 'skin', SPINE,
      mat=Matrix.Translation((0.0, -0.102, 0.585)) @ Matrix.Rotation(math.radians(82), 4, 'X'), light=0.88)

# Chunky leather belt + rectangular iron buckle + angled hanging belt tongue (Sheet 1)
rings(rows_of([
    (0.368, 0.163, 0.120, -0.002),
    (0.372, 0.168, 0.125, -0.002),
    (0.410, 0.168, 0.125, -0.002),
    (0.414, 0.162, 0.119, -0.002),
]), 'leather', torso_w, n=12, light=lambda f: 0.85 + 0.15 * f, power=2.6, phase=math.pi / 12)

# Iron buckle frame (4 crisp bars around center)
for cx, cz, sx, sz in (
    (0.000, 0.411, 0.052, 0.011),
    (0.000, 0.371, 0.052, 0.011),
    (-0.021, 0.391, 0.011, 0.048),
    (0.021, 0.391, 0.011, 0.048),
    (-0.006, 0.391, 0.020, 0.008),
):
    box((cx, -0.128, cz), (sx, 0.014, sz), 'iron', torso_w, light=0.96)

# Hanging leather belt tongue on left of buckle (Sheet 1)
box((0.058, -0.126, 0.335), (0.028, 0.012, 0.088), 'leather', torso_w, rot=(4, 14, 0), light=0.88, bevel=0.18)

# Neck
rings([
    ((0.0, -0.003, 0.578), 0.062, 0.058),
    ((0.0, -0.003, 0.635), 0.056, 0.054),
], 'skin', lambda p, f: mixw({'spine': 1.0}, {'head': 1.0}, f), n=8, light=lambda f: 0.78 + 0.14 * f)

# Chunky A-pose sleeves & mitten hands with thumbs (Sheet 1)
for s, d in (('R', -1), ('L', 1)):
    sh = Vector((d * 0.142, 0.000, 0.542))
    el = Vector((d * 0.212, -0.006, 0.440))
    wr = Vector((d * 0.268, -0.014, 0.354))
    hd = Vector((d * 0.295, -0.018, 0.305))

    def wa(p, f, s=s):
        k = mix(-p.z, -0.455, -0.415)
        t = 1.0 - mix(-p.z, -0.560, -0.510)
        return {'spine': t * 0.30 * (1.0 - k), 'arm' + s: (1.0 - t * 0.30) * (1.0 - k), 'fore' + s: k}
    wfore = lambda p, f, s=s: {'fore' + s: 1.0}

    # Tapered faceted sleeve with subtle cuff rim
    limb([
        (sh + Vector((-d * 0.025, 0, 0.008)), 0.052, 0.050),
        (sh, 0.062, 0.058),
        (el, 0.058, 0.055),
        (wr + Vector((-d * 0.010, 0.001, 0.014)), 0.052, 0.050),
        (wr, 0.056, 0.054),
    ], 'cloth', wa, n=8, light=lambda f: 0.94 - 0.12 * f, power=2.2)

    # Mitten palm
    arm_dir = (hd - wr).normalized()
    limb([
        (wr - arm_dir * 0.006, 0.042, 0.036),
        (wr.lerp(hd, 0.45), 0.046, 0.038),
        (hd, 0.038, 0.030),
        (hd + arm_dir * 0.024, 0.024, 0.020),
    ], 'skin', wfore, n=8, light=lambda f: 0.94 - 0.08 * f, power=2.5)

    # Distinct inner thumb (Sheet 1)
    th0 = wr.lerp(hd, 0.45) + Vector((-d * 0.032, -0.014, -0.004))
    th1 = th0 + Vector((-d * 0.028, -0.012, -0.028))
    limb([(th0, 0.018), (th1, 0.013)], 'skin', wfore, n=6, light=lambda f: 0.92)

# Faceted Squircle Chibi Head (Sheet 1 exact proportions & flat facets)
ellipsoid(HC, (0.168, 0.158, 0.198), 'skin', HEAD, lat=6, n=12,
          light=lambda f: 0.78 + 0.18 * min(1.0, f * 2.0), power=2.45, vpower=2.25, phase=math.pi / 12)

# Faceted ears on sides
for d in (-1, 1):
    ellipsoid(HC + Vector((d * 0.170, 0.008, -0.022)), (0.026, 0.032, 0.044), 'skin', HEAD,
              lat=4, n=6, light=lambda f: 0.80 + 0.12 * f, power=2.2)
    ellipsoid(HC + Vector((d * 0.172, -0.006, -0.024)), (0.013, 0.016, 0.022), 'skin', HEAD,
              lat=3, n=6, light=lambda f: 0.64)

# Face: vertical dark oval eyes, angled brows, button nose, subtle smile (clean Sheet 1 look)
for d in (-1, 1):
    # Eyes
    ellipsoid(HC + Vector((d * 0.056, -0.154, -0.004)), (0.017, 0.013, 0.028), 'eye', HEAD,
              lat=4, n=8, light=lambda f: 0.95)
    # Angled eyebrows
    box(HC + Vector((d * 0.058, -0.154, 0.044)), (0.042, 0.016, 0.014), 'hair', HEAD,
        rot=(0, -d * 8, -d * 10), light=0.82)

# Cute button nose
ellipsoid(HC + Vector((0.0, -0.165, -0.042)), (0.022, 0.024, 0.019), 'skin', HEAD,
          lat=4, n=6, light=lambda f: 0.86)

# Gentle carved smile (curved 5-point tube)
smile_pts = []
for k in range(5):
    u = (k - 2) / 2.0
    smile_pts.append((HC + Vector((u * 0.034, -0.159 + 0.006 * u * u, -0.086 + 0.010 * u * u)), 0.0055))
limb(smile_pts, 'eye', HEAD, n=6, light=lambda f: 0.85)

part('body')


# ==============================================================================
# 2. SHEET 2 — HAIR, BEARD, VILLAGER HATS, HERO HEADWEAR & MONSTERS
# ==============================================================================
def hair_dome(r=(0.182, 0.172, 0.190), z0=-0.12, color='hair', push=(0.0, 0.012, 0.018),
              tilt=-12.0, lat=5, n=12, light=None):
    ellipsoid(HC + Vector(push), r, color, HEAD, lat=lat, n=n, z0=z0, z1=1.0,
              light=light or (lambda f: 0.82 + 0.18 * f), tilt=tilt, power=2.35, vpower=2.15, phase=math.pi / 12)


def tuft(base, tip, r0, r1=0.005, color='hair', w=HEAD, light=0.95):
    mid = base.lerp(tip, 0.55) + Vector((0, -0.010, 0.008))
    limb([(base, r0), (mid, r0 * 0.72), (tip, r1)], color, w, n=5, light=lambda f: light * (0.86 + 0.14 * f))


# 2.1 hair_short (Sheet 2: chunky spiky swept bangs + back volume + sideburns)
hair_dome((0.184, 0.174, 0.194), -0.10, 'hair', (0.0, 0.014, 0.022), -14)
ellipsoid(HC + Vector((0.0, 0.068, -0.038)), (0.168, 0.125, 0.138), 'hair', HEAD, lat=4, n=10,
          light=lambda f: 0.78 + 0.18 * f, power=2.3)
# 6 chunky swept bangs across forehead (roots tuck cleanly under hat brims/ribbons!)
bangs = [
    ((-0.112, -0.100, 0.104), (-0.150, -0.145, 0.048), 0.036),
    ((-0.062, -0.120, 0.112), (-0.105, -0.172, 0.060), 0.040),
    ((-0.010, -0.126, 0.115), (-0.045, -0.180, 0.064), 0.042),
    ((0.044, -0.124, 0.112), (0.015, -0.178, 0.062), 0.040),
    ((0.092, -0.110, 0.106), (0.092, -0.166, 0.052), 0.038),
    ((0.126, -0.082, 0.098), (0.152, -0.126, 0.038), 0.035),
]
for a, b, rad in bangs:
    tuft(HC + Vector(a), HC + Vector(b), rad, 0.008)
# Crown cowlick tufts (angled gently so hats enclose cleanly without poking through)
tuft(HC + Vector((0.02, 0.00, 0.175)), HC + Vector((0.075, 0.015, 0.205)), 0.036, 0.008)
tuft(HC + Vector((-0.04, 0.01, 0.172)), HC + Vector((-0.088, 0.015, 0.200)), 0.034, 0.008)
# Sideburns
for d in (-1, 1):
    tuft(HC + Vector((d * 0.162, -0.035, 0.040)), HC + Vector((d * 0.164, -0.052, -0.055)), 0.028, 0.008)
part('hair_short')

# 2.2 hair_bun (Sheet 2: parted sweeping bangs + cheek locks + big faceted bun + band)
hair_dome((0.182, 0.172, 0.188), -0.08, 'hair', (0.0, 0.012, 0.018), -12)
ellipsoid(HC + Vector((0.0, 0.064, -0.030)), (0.164, 0.120, 0.132), 'hair', HEAD, lat=4, n=10, light=lambda f: 0.80 + 0.16 * f)
# Parted bangs + face-framing locks
for d in (-1, 1):
    tuft(HC + Vector((d * 0.018, -0.132, 0.148)), HC + Vector((d * 0.125, -0.155, 0.055)), 0.048, 0.014)
    tuft(HC + Vector((d * 0.142, -0.092, 0.075)), HC + Vector((d * 0.148, -0.105, -0.095)), 0.034, 0.008)
# Bun hair tie + large faceted bun on upper back
bun_c = HC + Vector((0.0, 0.125, 0.168))
rings([
    (bun_c + Vector((0, -0.038, -0.042)), 0.066, 0.062),
    (bun_c + Vector((0, -0.020, -0.022)), 0.068, 0.064),
], 'accent', HEAD, n=10)
ellipsoid(bun_c, (0.086, 0.082, 0.078), 'hair', HEAD, lat=4, n=10, light=lambda f: 0.84 + 0.16 * f, power=2.2)
part('hair_bun')

# 2.3 hair_long (Sheet 2: center-parted flowing low-poly mane to shoulders)
hair_dome((0.184, 0.174, 0.192), -0.10, 'hair', (0.0, 0.014, 0.020), -12)
for d in (-1, 1):
    tuft(HC + Vector((d * 0.016, -0.134, 0.148)), HC + Vector((d * 0.138, -0.148, 0.032)), 0.050, 0.016)
    # Framing side curtains down to chest
    limb([
        (HC + Vector((d * 0.156, -0.058, 0.065)), 0.046, 0.044),
        (HC + Vector((d * 0.168, -0.046, -0.055)), 0.048, 0.044),
        (HC + Vector((d * 0.172, -0.024, -0.168)), 0.046, 0.038),
        (HC + Vector((d * 0.155, -0.010, -0.228)), 0.022, 0.020),
    ], 'hair', lambda p, f: mixw({'head': 1.0}, {'spine': 1.0}, f * 0.65), n=7, light=lambda f: 0.94 - 0.14 * f)
# Back flowing faceted hair cape
rings([
    ((0.0, 0.082, 0.545), 0.152, 0.072),
    ((0.0, 0.095, 0.605), 0.176, 0.088),
    ((0.0, 0.090, 0.695), 0.186, 0.102),
    ((0.0, 0.072, 0.790), 0.184, 0.112),
    ((0.0, 0.048, 0.875), 0.174, 0.118),
], 'hair', lambda p, f: mixw({'spine': 1.0}, {'head': 1.0}, 0.35 + 0.65 * f), n=12,
    light=lambda f: 0.78 + 0.22 * f, power=2.4)
part('hair_long')

# 2.4 hair_braids (Sheet 2: parted crown + twin braided segmented tails with ties)
hair_dome((0.182, 0.172, 0.190), -0.08, 'hair', (0.0, 0.012, 0.018), -12)
ellipsoid(HC + Vector((0.0, 0.066, -0.032)), (0.164, 0.118, 0.130), 'hair', HEAD, lat=4, n=10, light=lambda f: 0.80 + 0.16 * f)
for d in (-1, 1):
    tuft(HC + Vector((d * 0.018, -0.132, 0.148)), HC + Vector((d * 0.132, -0.150, 0.048)), 0.048, 0.014)
    # 5 interlocking faceted braid beads
    for i in range(5):
        bx = d * (0.165 - 0.008 * i)
        by = -0.038 - 0.014 * i
        bz = -0.055 - 0.052 * i
        rad = 0.040 - 0.003 * i
        w = lambda p, f, i=i: mixw({'head': 1.0}, {'spine': 1.0}, min(1.0, i * 0.18))
        ellipsoid(HC + Vector((bx, by, bz)), (rad, rad * 0.92, rad * 0.95), 'hair', w,
                  lat=3, n=6, tilt=14 * (1 if i % 2 else -1), light=lambda f, i=i: 0.94 - 0.05 * (i % 2))
    # Colored ribbon tie + tassel tip
    tie_p = HC + Vector((d * 0.132, -0.098, -0.290))
    ellipsoid(tie_p, (0.024, 0.024, 0.018), 'accent', lambda p, f: {'head': 0.3, 'spine': 0.7}, lat=3, n=8)
    tuft(tie_p + Vector((0, 0, -0.010)), tie_p + Vector((0, -0.008, -0.056)), 0.024, 0.006, 'hair',
         lambda p, f: {'head': 0.25, 'spine': 0.75})
part('hair_braids')

# 2.5 beard (Sheet 2 & Sheet 5 Hammer Warrior: bold faceted full beard + mustache)
for d in (-1, 1):
    limb([
        (HC + Vector((0.0, -0.168, -0.068)), 0.028, 0.022),
        (HC + Vector((d * 0.065, -0.156, -0.082)), 0.032, 0.024),
        (HC + Vector((d * 0.115, -0.128, -0.105)), 0.016, 0.014),
    ], 'hair', HEAD, n=6, light=lambda f: 0.96 - 0.08 * f)
rings([
    (HC + Vector((0.0, -0.105, -0.242)), 0.028, 0.024),
    (HC + Vector((0.0, -0.112, -0.192)), 0.095, 0.062),
    (HC + Vector((0.0, -0.102, -0.125)), 0.145, 0.086),
    (HC + Vector((0.0, -0.082, -0.068)), 0.164, 0.098),
], 'hair', lambda p, f: mixw({'spine': 0.35, 'head': 0.65}, {'head': 1.0}, f), n=10,
    light=lambda f: 0.78 + 0.22 * f, power=2.4)
part('beard')


# Helper for hat brims
def hat_brim(z, r0, r1, h, color, sag=0.026, n=14, light=None):
    rings([
        (HC + Vector((0, 0, z)), r0, r0 * 0.96),
        (HC + Vector((0, 0, z - sag)), r1, r1 * 0.96),
        (HC + Vector((0, 0, z - sag + h)), r1, r1 * 0.96),
        (HC + Vector((0, 0, z + h * 1.4)), r0, r0 * 0.96),
    ], color, HEAD, n=n, close=(False, False), light=light or (lambda f: 0.88 + 0.12 * f))


# 2.6 hat_straw (Sheet 2: wide farmer straw hat + red ribbon band + spacious domed crown)
hat_brim(0.100, 0.188, 0.335, 0.018, 'straw', sag=0.040, n=14)
ellipsoid(HC + Vector((0.0, 0.008, 0.098)), (0.205, 0.198, 0.168), 'straw', HEAD, lat=4, n=14, z0=0.0, z1=1.0,
          light=lambda f: 0.86 + 0.14 * f, power=2.1)
rings([
    (HC + Vector((0.0, 0.008, 0.106)), 0.210, 0.202),
    (HC + Vector((0.0, 0.008, 0.144)), 0.202, 0.194),
], 'accent', HEAD, n=14, close=(False, False))
part('hat_straw')

# 2.7 hat_knit (Sheet 2: green domed knit beanie + thick white folded cuff + pom-pom)
ellipsoid(HC + Vector((0.0, 0.014, 0.072)), (0.206, 0.198, 0.195), 'felt', HEAD, lat=5, n=12, z0=-0.02, z1=1.0,
          tilt=-6, light=lambda f: 0.84 + 0.16 * f, power=2.2)
rings([
    (HC + Vector((0.0, 0.012, 0.068)), 0.204, 0.196),
    (HC + Vector((0.0, 0.012, 0.078)), 0.222, 0.214),
    (HC + Vector((0.0, 0.012, 0.130)), 0.220, 0.212),
    (HC + Vector((0.0, 0.012, 0.138)), 0.202, 0.194),
], 'white', HEAD, n=12, light=lambda f: 0.90 + 0.10 * f, power=2.2)
ellipsoid(HC + Vector((0.0, 0.025, 0.278)), (0.056, 0.056, 0.052), 'white', HEAD, lat=4, n=8,
          light=lambda f: 0.90 + 0.10 * f)
part('hat_knit')

# 2.8 hat_hunter (Sheet 2: crisp Robin-Hood pointed green cap + folded brim + angled white feather)
rings([
    (HC + Vector((0.0, 0.008, 0.090)), 0.198, 0.215),
    (HC + Vector((0.0, -0.018, 0.108)), 0.212, 0.268),
    (HC + Vector((0.0, 0.004, 0.155)), 0.186, 0.228),
    (HC + Vector((0.0, 0.036, 0.222)), 0.122, 0.175),
    (HC + Vector((0.0, 0.088, 0.272)), 0.044, 0.108),
    (HC + Vector((0.0, 0.125, 0.286)), 0.010, 0.034),
], 'felt', HEAD, n=12, light=lambda f: 0.82 + 0.18 * f, power=2.4)
rings([
    (HC + Vector((0.0, -0.014, 0.084)), 0.206, 0.228),
    (HC + Vector((0.0, -0.024, 0.105)), 0.226, 0.276),
    (HC + Vector((0.0, -0.010, 0.134)), 0.210, 0.242),
], 'felt', HEAD, n=12, close=(False, False), light=lambda f: 0.70 + 0.14 * f, power=2.4)
limb([
    (HC + Vector((0.185, 0.015, 0.125)), 0.010, 0.014),
    (HC + Vector((0.235, 0.045, 0.195)), 0.016, 0.038),
    (HC + Vector((0.278, 0.075, 0.268)), 0.014, 0.042),
    (HC + Vector((0.305, 0.095, 0.318)), 0.004, 0.014),
], 'white', HEAD, n=6, light=lambda f: 0.92 + 0.08 * f)
part('hat_hunter')

# 2.9 hat_miner (Sheet 2: spacious leather miner helmet + iron brim/arch + glowing headlamp)
ellipsoid(HC + Vector((0.0, 0.012, 0.082)), (0.212, 0.204, 0.186), 'leather', HEAD, lat=5, n=12, z0=-0.02, z1=1.0,
          tilt=-4, light=lambda f: 0.86 + 0.14 * f, power=2.2)
hat_brim(0.082, 0.208, 0.252, 0.022, 'iron', sag=0.012, n=12, light=lambda f: 0.84 + 0.14 * f)
for i in range(7):
    a = math.radians(-78 + i * 26)
    p = HC + Vector((0.0, 0.012 + 0.208 * math.sin(a), 0.086 + 0.190 * math.cos(a)))
    box(p, (0.048, 0.060, 0.022), 'iron', HEAD, rot=(-math.degrees(a), 0, 0), light=0.90)
lamp_p = HC + Vector((0.0, -0.210, 0.142))
rings([
    (lamp_p + Vector((0, 0.024, 0)), 0.052, 0.052, Vector((1, 0, 0)), Vector((0, 0, 1))),
    (lamp_p + Vector((0, -0.022, 0)), 0.056, 0.056, Vector((1, 0, 0)), Vector((0, 0, 1))),
], 'iron', HEAD, n=10, light=lambda f: 0.86)
ellipsoid(lamp_p + Vector((0, -0.024, 0)), (0.040, 0.018, 0.040), 'straw', HEAD, lat=3, n=10, light=lambda f: 1.0)
part('hat_miner')


# Helper for pointed medieval hoods (`hood` and `cowl` — Sheet 2 & Sheet 5 Gothic arch framing face!)
def build_hood(color, trim=None):
    # Custom pointed-peak hood loft from back point to overhanging Gothic front opening
    n = 12
    c = HC + Vector((0.0, 0.015, 0.018))
    # Profiles from back tail (+Y) to overhanging front brim (-Y): (y_off, z_off, rx, rz, peak_lift)
    prof = [
        (0.245, 0.058, 0.020, 0.022, 0.015),
        (0.205, 0.044, 0.135, 0.155, 0.040),
        (0.120, 0.024, 0.205, 0.212, 0.048),
        (0.005, 0.012, 0.222, 0.220, 0.048),
        (-0.115, 0.002, 0.208, 0.204, 0.045),
        (-0.205, -0.008, 0.184, 0.178, 0.042),   # cozy overhanging hood brow!
        (-0.180, -0.016, 0.154, 0.145, 0.020),   # inner hood fold right above eyebrows
    ]

    def hood_ring(y_off, z_off, rx, rz, peak):
        pts = []
        for k in range(n):
            a = 2.0 * math.pi * k / n
            sx, cz = math.sin(a), math.cos(a)  # cz=+1 is top peak, cz=-1 is chin
            # Pointed Gothic top peak + gently angled cheeks
            top_k = max(0.0, cz) ** 2.2
            x = rx * spow(sx, 0.88) * (1.0 - 0.18 * top_k)
            z = rz * cz + peak * top_k
            # Pull forehead lip forward slightly at the top for cozy shadow over brow!
            y = y_off - (0.026 * top_k if y_off < -0.10 else 0.0)
            pts.append(c + Vector((x, y, z + z_off)))
        return pts

    ring_pts = [hood_ring(*pr) for pr in prof]
    b = len(V)
    for i, rpts in enumerate(ring_pts):
        for p in rpts:
            V.append(tuple(p))
            W.append(HEAD(p))
    for i in range(len(ring_pts) - 1):
        l0 = 0.72 + 0.26 * (i / (len(ring_pts) - 1))
        l1 = 0.72 + 0.26 * ((i + 1) / (len(ring_pts) - 1))
        for k in range(n):
            j = (k + 1) % n
            F.append((b + i * n + k, b + i * n + j, b + (i + 1) * n + j, b + (i + 1) * n + k))
            UV.append([tone(color, l0), tone(color, l0), tone(color, l1), tone(color, l1)])
    F.append(tuple(b + k for k in reversed(range(n))))
    UV.append([tone(color, 0.75)] * n)

    if trim:
        t_rings = [
            hood_ring(-0.196, -0.008, 0.190, 0.184, 0.044),
            hood_ring(-0.212, -0.008, 0.186, 0.180, 0.044),
            hood_ring(-0.204, -0.012, 0.160, 0.152, 0.026),
        ]
        tb = len(V)
        for rpts in t_rings:
            for p in rpts:
                V.append(tuple(p))
                W.append(HEAD(p))
        for i in range(len(t_rings) - 1):
            for k in range(n):
                j = (k + 1) % n
                F.append((tb + i * n + k, tb + i * n + j, tb + (i + 1) * n + j, tb + (i + 1) * n + k))
                UV.append([tone(trim, 0.96)] * 4)

    # Draped shoulder capelet collar
    rings(rows_of([
        (0.515, 0.195, 0.148, 0.008),
        (0.555, 0.205, 0.155, 0.006),
        (0.605, 0.180, 0.138, 0.004),
        (0.640, 0.135, 0.115, 0.006),
    ]), color, SPINE, n=12, close=(False, True), light=lambda f: 0.78 + 0.22 * f, power=2.4)
    if trim:
        rings(rows_of([
            (0.510, 0.200, 0.152, 0.008),
            (0.528, 0.204, 0.155, 0.008),
        ]), trim, SPINE, n=12, close=(False, False), light=lambda f: 0.96, power=2.4)
        ellipsoid((0.0, -0.145, 0.578), (0.024, 0.016, 0.024), trim, SPINE, lat=3, n=8, light=lambda f: 1.0)


# 2.10 hood (Sheet 2: outlaw hood + shoulder capelet)
build_hood('felt', trim=None)
part('hood')

# 2.11 mask (Sheet 2: dark lower-face outlaw mask with side straps)
grid = []
for rz, rx, ry in (
    (-0.145, 0.125, 0.146),
    (-0.105, 0.162, 0.168),
    (-0.062, 0.174, 0.174),
    (-0.030, 0.172, 0.172),
):
    row = []
    for j in range(7):
        ang = math.radians(-68 + j * (136 / 6))
        row.append(HC + Vector((rx * math.sin(ang), -ry * math.cos(ang), rz)))
    grid.append(row)
slab_sheet(grid, 'eye', HEAD, thickness=0.012, light_fn=lambda i, j: 0.85 + 0.15 * i)
part('mask')

# 2.12 bandage (Sheet 2: criss-cross white forehead bandage + side knot & tails)
rings([
    (HC + Vector((0.0, 0.004, 0.048)), 0.176, 0.168),
    (HC + Vector((0.0, 0.004, 0.056)), 0.188, 0.180),
    (HC + Vector((0.0, 0.006, 0.108)), 0.184, 0.176),
    (HC + Vector((0.0, 0.006, 0.116)), 0.172, 0.164),
], 'white', HEAD, n=12, light=lambda f: 0.90 + 0.10 * f, power=2.3)
# Diagonal secondary wrap over top
ellipsoid(HC + Vector((0.0, 0.006, 0.068)), (0.182, 0.174, 0.142), 'white', HEAD, lat=4, n=12, z0=0.05, z1=1.0,
          tilt=12, light=lambda f: 0.86 + 0.14 * f, power=2.3)
# Side knot + 2 hanging bandage tails
knot = HC + Vector((0.182, 0.025, 0.075))
ellipsoid(knot, (0.028, 0.028, 0.026), 'white', HEAD, lat=3, n=6, light=lambda f: 0.88)
tuft(knot, knot + Vector((0.068, 0.028, 0.032)), 0.022, 0.010, 'white', HEAD, 0.92)
tuft(knot, knot + Vector((0.058, 0.036, -0.042)), 0.022, 0.010, 'white', HEAD, 0.84)
part('bandage')

# 2.13 helm (Sheet 2 & Sheet 5 Guardian: iconic visored knight helmet + gold trim + red crest!)
# Main iron dome
ellipsoid(HC + Vector((0.0, 0.010, 0.018)), (0.194, 0.186, 0.214), 'iron', HEAD, lat=5, n=12, z0=-0.22, z1=1.0,
          tilt=-4, light=lambda f: 0.82 + 0.18 * f, power=2.3)
# Gold brow ridge & lower rim
rings([
    (HC + Vector((0.0, 0.004, 0.018)), 0.196, 0.188),
    (HC + Vector((0.0, 0.004, 0.028)), 0.208, 0.200),
    (HC + Vector((0.0, 0.004, 0.056)), 0.206, 0.198),
    (HC + Vector((0.0, 0.004, 0.064)), 0.194, 0.186),
], 'straw', HEAD, n=12, light=lambda f: 0.96, power=2.3)
# Cheek guards (left & right iron plates with gold outer trim)
for d in (-1, 1):
    box(HC + Vector((d * 0.168, -0.052, -0.088)), (0.046, 0.128, 0.175), 'iron', HEAD, rot=(0, d * 10, d * 12), light=0.86)
    box(HC + Vector((d * 0.172, -0.106, -0.088)), (0.034, 0.022, 0.178), 'straw', HEAD, rot=(0, d * 10, d * 12), light=0.96)
# Back neck guard
box(HC + Vector((0.0, 0.148, -0.088)), (0.285, 0.052, 0.172), 'iron', HEAD, rot=(-8, 0, 0), light=0.78)
# Slatted visored brow plate protruding slightly forward
box(HC + Vector((0.0, -0.168, 0.044)), (0.215, 0.068, 0.068), 'iron', HEAD, rot=(14, 0, 0), light=0.92, bevel=0.14)
for k in range(-2, 3):
    box(HC + Vector((k * 0.038, -0.200, 0.038)), (0.012, 0.014, 0.046), 'eye', HEAD, rot=(14, 0, 0), light=0.80)
# Nose guard bar
box(HC + Vector((0.0, -0.186, -0.028)), (0.030, 0.024, 0.072), 'straw', HEAD, light=0.96)
# Bold segmented red crest plume along top (Sheet 2 & Sheet 5!)
plume_mount = []
for i in range(6):
    t = i / 5.0
    a = math.radians(-42 + t * 105)
    p = HC + Vector((0.0, 0.010 + 0.195 * math.sin(a), 0.025 + 0.215 * math.cos(a)))
    box(p, (0.036, 0.052, 0.036), 'straw', HEAD, rot=(-math.degrees(a), 0, 0), light=0.94)
    p2 = HC + Vector((0.0, 0.010 + 0.245 * math.sin(a), 0.040 + 0.268 * math.cos(a)))
    box(p2, (0.044, 0.068, 0.085), 'accent', HEAD, rot=(-math.degrees(a), 0, 0), light=0.88 + 0.12 * (1.0 - t), bevel=0.18)
part('helm')

# 2.14 circlet (Sheet 2: gold warrior headband + diamond center gem)
rings([
    (HC + Vector((0.0, 0.002, 0.062)), 0.178, 0.170),
    (HC + Vector((0.0, 0.002, 0.068)), 0.190, 0.182),
    (HC + Vector((0.0, 0.002, 0.098)), 0.188, 0.180),
    (HC + Vector((0.0, 0.002, 0.104)), 0.176, 0.168),
], 'straw', HEAD, n=12, light=lambda f: 0.96, power=2.35)
# Gold bezel + faceted diamond center gem
box(HC + Vector((0.0, -0.186, 0.084)), (0.046, 0.018, 0.046), 'straw', HEAD, rot=(0, 45, 0), light=0.96)
box(HC + Vector((0.0, -0.194, 0.084)), (0.032, 0.018, 0.032), 'accent', HEAD, rot=(0, 45, 0), light=1.0)
part('circlet')

# 2.15 hat_wizard (Sheet 2 & Sheet 5 Mage: wide brim + curved bent cone + brown band + gold buckle)
hat_brim(0.105, 0.195, 0.365, 0.022, 'felt', sag=0.042, n=14, light=lambda f: 0.84 + 0.16 * f)
rings([
    (HC + Vector((0.000, 0.010, 0.100)), 0.212, 0.205),
    (HC + Vector((0.008, 0.016, 0.205)), 0.172, 0.166),
    (HC + Vector((0.028, 0.032, 0.305)), 0.115, 0.110),
    (HC + Vector((0.072, 0.064, 0.388)), 0.066, 0.064),
    (HC + Vector((0.135, 0.102, 0.435)), 0.032, 0.032),
    (HC + Vector((0.180, 0.125, 0.410)), 0.008, 0.008),
], 'felt', HEAD, n=12, light=lambda f: 0.82 + 0.18 * f, power=2.1)
# Leather band + square gold buckle
rings([
    (HC + Vector((0.002, 0.012, 0.112)), 0.218, 0.210),
    (HC + Vector((0.005, 0.014, 0.158)), 0.200, 0.194),
], 'leather', HEAD, n=12, close=(False, False), light=lambda f: 0.90)
for cx, cz, sx, sz in (
    (0.000, 0.156, 0.062, 0.014),
    (0.000, 0.114, 0.062, 0.014),
    (-0.025, 0.135, 0.014, 0.054),
    (0.025, 0.135, 0.014, 0.054),
):
    box(HC + Vector((cx, -0.208, cz)), (sx, 0.020, sz), 'straw', HEAD, rot=(14, 0, 0), light=0.98)
part('hat_wizard')

# 2.16 cowl (Sheet 2 & Sheet 5 Ranger/Healer: hero hood with gold trim border)
build_hood('felt', trim='straw')
part('cowl')

# 2.17 goblin (Sheet 2: long pointed green ears, hooked nose, angry brows, fang, jagged cap)
for d in (-1, 1):
    # Long horizontal pointed goblin ears
    limb([
        (HC + Vector((d * 0.160, 0.006, -0.010)), 0.036, 0.052),
        (HC + Vector((d * 0.245, 0.022, 0.025)), 0.024, 0.048),
        (HC + Vector((d * 0.335, 0.042, 0.068)), 0.012, 0.028),
        (HC + Vector((d * 0.400, 0.058, 0.098)), 0.004, 0.008),
    ], 'skin', HEAD, n=6, light=lambda f: 0.96 - 0.12 * f)
    # Angry slanted goblin brows
    box(HC + Vector((d * 0.062, -0.162, 0.036)), (0.062, 0.024, 0.020), 'skin', HEAD,
        rot=(0, d * 24, -d * 10), light=0.72)
# Hooked goblin nose
limb([
    (HC + Vector((0.0, -0.160, -0.015)), 0.034),
    (HC + Vector((0.0, -0.220, -0.040)), 0.028),
    (HC + Vector((0.0, -0.268, -0.072)), 0.012),
], 'skin', HEAD, n=6, light=lambda f: 0.94)
# Single protruding white fang
limb([
    (HC + Vector((0.042, -0.158, -0.100)), 0.013),
    (HC + Vector((0.046, -0.172, -0.065)), 0.004),
], 'white', HEAD, n=5, light=lambda f: 0.98)
# Jagged brown goblin cap
rings([
    (HC + Vector((0.0, 0.012, 0.140)), 0.145, 0.138),
    (HC + Vector((0.010, 0.022, 0.195)), 0.105, 0.100),
    (HC + Vector((0.030, 0.040, 0.238)), 0.028, 0.026),
], 'leather', HEAD, n=8, light=lambda f: 0.85 + 0.15 * f)
part('goblin')

# 2.18 ogre (Sheet 2: horns, heavy brow, wide jaw, twin tusks, ragged fur shoulder collar)
for d in (-1, 1):
    # Curved upward ivory horns
    limb([
        (HC + Vector((d * 0.115, -0.015, 0.135)), 0.038),
        (HC + Vector((d * 0.168, -0.028, 0.205)), 0.028),
        (HC + Vector((d * 0.182, -0.052, 0.272)), 0.008),
    ], 'white', HEAD, n=7, light=lambda f: 0.92 + 0.08 * f)
    # Upward lower tusks
    limb([
        (HC + Vector((d * 0.068, -0.156, -0.112)), 0.020),
        (HC + Vector((d * 0.076, -0.182, -0.068)), 0.014),
        (HC + Vector((d * 0.070, -0.188, -0.025)), 0.004),
    ], 'white', HEAD, n=5, light=lambda f: 0.98)
    # Heavy angry brow
    box(HC + Vector((d * 0.068, -0.166, 0.042)), (0.078, 0.032, 0.026), 'skin', HEAD,
        rot=(0, d * 16, -d * 8), light=0.72)
    # Pointed ogre ears
    limb([
        (HC + Vector((d * 0.165, 0.008, -0.012)), 0.032, 0.040),
        (HC + Vector((d * 0.230, 0.022, 0.012)), 0.010, 0.020),
    ], 'skin', HEAD, n=6, light=lambda f: 0.88)
# Broad flat nose & heavy lower jaw
ellipsoid(HC + Vector((0.0, -0.174, -0.036)), (0.046, 0.032, 0.028), 'skin', HEAD, lat=3, n=6, light=lambda f: 0.88)
ellipsoid(HC + Vector((0.0, -0.095, -0.112)), (0.162, 0.105, 0.076), 'skin', HEAD, lat=3, n=8, light=lambda f: 0.82, power=2.5)
# Ragged fur mantle around shoulders
for i in range(14):
    a = 2.0 * math.pi * i / 14.0
    p0 = Vector((0.185 * math.sin(a), 0.140 * math.cos(a), 0.568))
    p1 = p0 + Vector((0.055 * math.sin(a), 0.048 * math.cos(a), -0.058))
    p2 = p0 + Vector((0.078 * math.sin(a), 0.068 * math.cos(a), -0.115))
    limb([(p0, 0.044), (p1, 0.034), (p2, 0.006)], 'leather', SPINE, n=5,
         light=lambda f, i=i: 0.78 + 0.20 * (i % 2))
part('ogre')


# ==============================================================================
# 3. SHEET 3 — OUTFITS, ARMOR, CAPES, QUIVER & SHIELD
# ==============================================================================

# 3.1 apron (Sheet 3: white crafter/baker bib + neck straps + waist band + flared front panel)
grid = []
for z, rx, ry, w_ang in (
    (0.245, 0.194, 0.140, 0.62),
    (0.320, 0.182, 0.136, 0.58),
    (0.395, 0.176, 0.135, 0.52),
    (0.475, 0.172, 0.132, 0.44),
    (0.545, 0.156, 0.122, 0.36),
):
    row = []
    for j in range(7):
        t = w_ang * (j / 6.0 - 0.5) * 2.0
        row.append(Vector((rx * math.sin(t), -ry * math.cos(t), z)))
    grid.append(row)
slab_sheet(grid, 'white', torso_w, thickness=0.012, light_fn=lambda i, j: 0.90 + 0.10 * i)
# Waist tie band + shoulder straps
rings(rows_of([
    (0.382, 0.175, 0.132, -0.002),
    (0.402, 0.175, 0.132, -0.002),
]), 'white', torso_w, n=12, light=lambda f: 0.94, power=2.6)
for d in (-1, 1):
    box((d * 0.062, -0.055, 0.576), (0.024, 0.145, 0.018), 'white', SPINE, rot=(-16, 0, 0), light=0.94)
part('apron')

# 3.2 scarf (Sheet 3: chunky wrapped neck scarf + hanging front tail)
rings(rows_of([
    (0.556, 0.125, 0.112, -0.004),
    (0.572, 0.148, 0.134, -0.006),
    (0.614, 0.142, 0.128, -0.006),
    (0.626, 0.118, 0.108, -0.004),
]), 'accent', SPINE, n=12, light=lambda f: 0.86 + 0.14 * f, power=2.2)
box((0.048, -0.134, 0.500), (0.052, 0.022, 0.115), 'accent', SPINE, rot=(8, 0, -6), light=0.92, bevel=0.10)
part('scarf')

# 3.3 cape (Sheet 3 & Sheet 5: flowing flared back cloak + collar + gold clasp)
grid = []
cape_rows = [
    (0.575, 1.38, 0.148, 0.112, 0.004),
    (0.505, 1.28, 0.188, 0.142, 0.015),
    (0.400, 1.18, 0.222, 0.178, 0.030),
    (0.285, 1.12, 0.258, 0.215, 0.048),
    (0.165, 1.08, 0.295, 0.252, 0.068),
]
for z, w_ang, rx, ry, oy in cape_rows:
    row = []
    for j in range(9):
        t = w_ang * (j / 8.0 - 0.5) * 2.0
        fold = 0.012 * math.sin(j * 1.9) * min(1.0, (0.58 - z) * 2.5)
        row.append(Vector((rx * math.sin(t), oy + (ry + fold) * math.cos(t), z)))
    grid.append(row)
slab_sheet(grid, 'felt', cape_w, thickness=0.016, light_fn=lambda i, j: 0.98 - 0.22 * i + 0.04 * (j % 2))
# Cloak collar + front gold brooch
rings(rows_of([
    (0.562, 0.140, 0.118, 0.000),
    (0.584, 0.156, 0.132, 0.002),
    (0.608, 0.136, 0.116, 0.004),
]), 'felt', SPINE, n=12, light=lambda f: 0.88 + 0.12 * f, power=2.3)
ellipsoid((0.0, -0.132, 0.578), (0.026, 0.016, 0.026), 'straw', SPINE, lat=3, n=8, light=lambda f: 1.0)
part('cape')

# 3.4 robe (Sheet 3 & Sheet 5 Mage/Healer: flared lower skirt + gold sash covering belt + gold hem)
rings(rows_of([
    (0.068, 0.242, 0.195, 0.000),
    (0.075, 0.248, 0.200, 0.000),
    (0.185, 0.220, 0.174, 0.000),
    (0.295, 0.196, 0.152, -0.002),
    (0.422, 0.178, 0.142, -0.004),
]), 'felt', robe_w, n=12, close=(False, False), light=lambda f: 0.78 + 0.22 * f, power=2.5, phase=math.pi / 12)
# Gold waist sash covering base tunic belt cleanly
rings(rows_of([
    (0.366, 0.186, 0.148, -0.004),
    (0.374, 0.192, 0.154, -0.004),
    (0.412, 0.190, 0.152, -0.004),
    (0.420, 0.184, 0.146, -0.004),
]), 'straw', robe_w, n=12, close=(False, False), light=lambda f: 0.96, power=2.5, phase=math.pi / 12)
# Gold bottom hem border
rings(rows_of([
    (0.062, 0.248, 0.200, 0.000),
    (0.072, 0.256, 0.207, 0.000),
    (0.102, 0.248, 0.200, 0.000),
    (0.108, 0.240, 0.192, 0.000),
]), 'straw', robe_w, n=12, close=(False, False), light=lambda f: 0.96, power=2.5, phase=math.pi / 12)
# Subtle vertical front gold trim strip (Sheet 5 Mage)
box((0.0, -0.176, 0.232), (0.022, 0.020, 0.310), 'straw', robe_w, rot=(-13, 0, 0), light=0.96)
part('robe')

# 3.5 pauldrons (Sheet 3 & Sheet 5: layered 2-tier iron shoulder plates with gold trim!)
for s, d in (('R', -1), ('L', 1)):
    sh = Vector((d * 0.155, 0.000, 0.548))
    wp = lambda p, f, s=s: {'spine': 0.55, 'arm' + s: 0.45}
    for idx, (rad, dz, dx) in enumerate(((0.086, -0.022, 0.024), (0.094, 0.016, 0.008))):
        ellipsoid(sh + Vector((d * dx, 0.0, dz)), (rad, rad * 0.96, rad * 0.68), 'iron', wp,
                  lat=4, n=10, z0=-0.18, z1=1.0, tilt=0, rot_z=0, light=lambda f: 0.82 + 0.18 * f, power=2.3)
        rings([
            (sh + Vector((d * dx, 0.0, dz - 0.012)), rad * 1.04, rad * 1.00),
            (sh + Vector((d * dx, 0.0, dz + 0.008)), rad * 1.04, rad * 1.00),
        ], 'straw', wp, n=10, close=(False, False), light=lambda f: 0.96, power=2.3)
part('pauldrons')

# 3.6 breastplate (Sheet 3 & Sheet 5: beveled steel chest cuirass covering belt + gold waist trim + tassets!)
rings(rows_of([
    (0.365, 0.180, 0.144, -0.004),
    (0.410, 0.186, 0.148, -0.006),
    (0.490, 0.188, 0.146, -0.006),
    (0.552, 0.170, 0.130, -0.004),
    (0.582, 0.128, 0.106, 0.000),
]), 'iron', torso_w, n=12, light=lambda f: 0.80 + 0.20 * f, power=2.6, phase=math.pi / 12)
# Gold waist rim cleanly covering body belt
rings(rows_of([
    (0.360, 0.186, 0.150, -0.004),
    (0.390, 0.190, 0.154, -0.004),
]), 'straw', torso_w, n=12, close=(False, False), light=lambda f: 0.96, power=2.6, phase=math.pi / 12)
# Leather shoulder straps + gold diamond chest emblem
for d in (-1, 1):
    box((d * 0.098, -0.005, 0.578), (0.036, 0.155, 0.022), 'leather', SPINE, light=0.88)
box((0.0, -0.150, 0.495), (0.046, 0.018, 0.046), 'straw', SPINE, rot=(0, 45, 0), light=0.98)
# Left & right flared steel hip tasset plates with gold border (Sheet 3!)
for d in (-1, 1):
    box((d * 0.098, -0.140, 0.326), (0.126, 0.022, 0.094), 'iron', torso_w, rot=(-12, 0, -d * 14), light=0.86)
    box((d * 0.098, -0.148, 0.282), (0.132, 0.018, 0.018), 'straw', torso_w, rot=(-12, 0, -d * 14), light=0.96)
part('breastplate')

# 3.7 shield (Sheet 3 & Sheet 5 Guardian: pointed heater/kite shield facing front-outward on left arm!)
sh_c = Vector((0.305, -0.072, 0.378))
wsh = lambda p, f=0.0: {'foreL': 1.0}
kite_outer = [(-0.148, 0.158), (0.0, 0.198), (0.148, 0.158), (0.136, -0.035), (0.0, -0.208), (-0.136, -0.035)]
kite_inner = [(x * 0.80, y * 0.80) for x, y in kite_outer]
# Rotate so local +Z (front face of shield) points toward front-left (-Y, +X) like Sheet 5!
sh_mat = (Matrix.Translation(sh_c)
          @ Matrix.Rotation(math.radians(34), 4, 'Z')
          @ Matrix.Rotation(math.radians(90), 4, 'X'))
# Outer gold border frame
prism(kite_outer, -0.014, 0.016, 'straw', wsh, mat=sh_mat, light=0.96)
# Inner felt field proud on front (+Z -> -Y front!)
prism(kite_inner, 0.008, 0.024, 'felt', wsh, mat=sh_mat, light=0.90)
# Gold cross bars on front
prism([(-0.022, -0.175), (0.022, -0.175), (0.022, 0.165), (-0.022, 0.165)], 0.020, 0.030, 'straw', wsh, mat=sh_mat, light=0.98)
prism([(-0.124, -0.012), (0.124, -0.012), (0.124, 0.032), (-0.124, 0.032)], 0.020, 0.030, 'straw', wsh, mat=sh_mat, light=0.98)
# Iron center boss on front
boss_p = sh_mat @ Vector((0.0, 0.010, 0.034))
ellipsoid(boss_p, (0.042, 0.032, 0.042), 'iron', wsh, lat=3, n=8, light=lambda f: 0.94)
part('shield')

# 3.8 quiver (Sheet 3 & Sheet 5 Ranger: diagonal leather quiver + strap + 5 feathered arrows!)
q_lo = Vector((-0.075, 0.150, 0.340))
q_hi = Vector((0.095, 0.158, 0.565))
q_dir = (q_hi - q_lo).normalized()
limb([(q_lo, 0.042), (q_lo.lerp(q_hi, 0.5), 0.048), (q_hi, 0.056)], 'leather', SPINE, n=8, light=lambda f: 0.84 + 0.16 * f)
# Quiver lip & bottom metal bands
limb([(q_hi - q_dir * 0.025, 0.060), (q_hi + q_dir * 0.006, 0.060)], 'iron', SPINE, n=8, light=lambda f: 0.88)
limb([(q_lo, 0.046), (q_lo + q_dir * 0.028, 0.048)], 'iron', SPINE, n=8, light=lambda f: 0.82)
# Diagonal chest strap across front
box((0.000, -0.122, 0.468), (0.265, 0.016, 0.028), 'leather', SPINE, rot=(0, -38, 0), light=0.88)
# 5 chunky arrows with feathered fletchings sticking out
for i in range(5):
    ang = i * 1.257
    off = Vector((math.cos(ang) * 0.024, math.sin(ang) * 0.022, 0.0))
    a0 = q_hi + off - q_dir * 0.02
    a1 = a0 + q_dir * (0.125 + 0.015 * (i % 2))
    limb([(a0, 0.008), (a1, 0.007)], 'wood', SPINE, n=5, light=lambda f: 0.90)
    # Fletching vanes
    f_c = a0.lerp(a1, 0.78)
    ellipsoid(f_c, (0.016, 0.020, 0.036), 'white' if i % 2 == 0 else 'accent', SPINE, lat=3, n=5,
              tilt=-28, light=lambda f: 0.95)
part('quiver')


# ==============================================================================
# 4. SHEET 4 — ALL 15 MODULAR TOOLS & HERO WEAPONS
# Local frame: grip at z = 0.30..0.34, head near z = 0.0 (or negative z for tall weapons),
# shaft along +Z (so both upright_tool() and chop()/work() align right on the grip!)
# ==============================================================================

# 4.1 rake (farmer wooden rake, head at z=0, shaft along +Z)
box((0.0, 0.0, 0.38), (0.024, 0.024, 0.76), 'wood', TOOL, light=0.92)
box((0.0, 0.0, 0.00), (0.220, 0.032, 0.032), 'wood', TOOL, light=0.88)
for i in range(5):
    box((-0.088 + i * 0.044, -0.042, -0.008), (0.016, 0.068, 0.018), 'wood', TOOL, rot=(8, 0, 0), light=0.84, bevel=0.35)
part('rake')

# 4.2 axe (chunky woodcutter hand axe — Sheet 4)
limb([
    (Vector((0.0, 0.000, -0.02)), 0.020, 0.024),
    (Vector((0.0, -0.010, 0.22)), 0.018, 0.022),
    (Vector((0.0, 0.012, 0.44)), 0.022, 0.026),
], 'wood', TOOL, n=6, light=lambda f: 0.92)
# Axe iron socket + chunky wedge blade pointing -Y
box((0.0, 0.006, 0.015), (0.044, 0.056, 0.072), 'iron', TOOL, light=0.86)
prism([(0.0, -0.025), (-0.115, -0.068), (-0.128, 0.012), (-0.105, 0.088), (0.0, 0.042)],
      -0.018, 0.018, 'iron', TOOL,
      mat=Matrix.Translation((0.0, -0.020, 0.015)) @ Matrix.Rotation(math.radians(90), 4, 'Z') @ Matrix.Rotation(math.radians(90), 4, 'X'),
      light=0.95)
part('axe')

# 4.3 pick (miner pickaxe — Sheet 4)
limb([(Vector((0, 0, -0.03)), 0.020), (Vector((0, 0, 0.48)), 0.022)], 'wood', TOOL, n=6, light=lambda f: 0.92)
box((0.0, 0.0, 0.015), (0.052, 0.072, 0.062), 'iron', TOOL, light=0.86)
for d in (-1, 1):
    limb([
        (Vector((0.0, d * 0.030, 0.015)), 0.026, 0.028),
        (Vector((0.0, d * 0.115, 0.032)), 0.020, 0.022),
        (Vector((0.0, d * 0.205, 0.078)), 0.005, 0.006),
    ], 'iron', TOOL, n=6, light=lambda f: 0.94 - 0.08 * f)
part('pick')

# 4.4 bow (curved medieval shortbow — grip at z=0.40 for shoot(), Sheet 4)
bow_pts = []
for k in range(-6, 7):
    u = k / 6.0
    p = Vector((0.0, -0.115 * (1.0 - u * u) + 0.105, 0.40 + u * 0.30))
    r = 0.019 - 0.009 * (u * u)
    bow_pts.append((p, r))
limb(bow_pts, 'wood', TOOL, n=6, light=lambda f: 0.92)
# Leather center grip + taut bowstring
limb([(Vector((0, -0.010, 0.35)), 0.023), (Vector((0, -0.010, 0.45)), 0.023)], 'leather', TOOL, n=6, light=lambda f: 0.84)
box((0.0, 0.105, 0.40), (0.006, 0.006, 0.60), 'white', TOOL, light=0.94)
part('bow')

# 4.5 bread (plump scored bread loaf — centered at origin for eat(), Sheet 4)
ellipsoid((0.0, -0.01, 0.00), (0.058, 0.088, 0.048), 'straw', TOOL, lat=4, n=10, light=lambda f: 0.86 + 0.14 * f)
for dy in (-0.036, 0.0, 0.036):
    box((0.0, -0.01 + dy, 0.042), (0.072, 0.012, 0.012), 'wood', TOOL, rot=(0, 0, 24), light=0.80)
part('bread')

# 4.6 bowl (wooden food bowl + creamy stew — Sheet 4)
ellipsoid((0.0, 0.0, 0.01), (0.082, 0.082, 0.068), 'wood', TOOL, lat=4, n=10, z0=-1.0, z1=0.15, light=lambda f: 0.82 + 0.18 * f)
ellipsoid((0.0, 0.0, 0.018), (0.070, 0.070, 0.018), 'white', TOOL, lat=3, n=10, light=lambda f: 0.96)
for cx, cy in ((-0.022, 0.014), (0.024, -0.012), (0.004, 0.028)):
    ellipsoid((cx, cy, 0.030), (0.014, 0.012, 0.008), 'straw', TOOL, lat=2, n=6, light=lambda f: 0.92)
part('bowl')

# 4.7 ladle (chunky wooden cooking ladle — Sheet 4)
limb([(Vector((0, 0, 0.02)), 0.014), (Vector((0, 0, 0.40)), 0.018)], 'wood', TOOL, n=6, light=lambda f: 0.92)
ellipsoid((0.0, -0.015, -0.012), (0.044, 0.048, 0.034), 'wood', TOOL, lat=4, n=8, z0=-1.0, z1=0.25, light=lambda f: 0.88)
part('ladle')

# 4.8 lute (cute pear-shaped medieval wooden lute — Sheet 4)
ellipsoid((0.0, 0.018, 0.00), (0.095, 0.056, 0.120), 'wood', TOOL, lat=5, n=10, light=lambda f: 0.86 + 0.14 * f)
ellipsoid((0.0, -0.036, 0.008), (0.034, 0.008, 0.034), 'eye', TOOL, lat=2, n=8, light=lambda f: 0.80)
box((0.0, -0.008, 0.215), (0.034, 0.022, 0.220), 'leather', TOOL, light=0.86)
box((0.0, 0.014, 0.335), (0.044, 0.024, 0.068), 'wood', TOOL, rot=(-20, 0, 0), light=0.90)
for k in (-1, 0, 1):
    box((k * 0.010, -0.036, 0.105), (0.003, 0.003, 0.360), 'white', TOOL, light=0.96)
part('lute')

# 4.9 club (spiked wooden war club — Sheet 4)
limb([
    (Vector((0, 0, -0.14)), 0.054),
    (Vector((0, 0, -0.08)), 0.066),
    (Vector((0, 0, 0.12)), 0.046),
    (Vector((0, 0, 0.42)), 0.024),
], 'wood', TOOL, n=8, light=lambda f: 0.88 + 0.10 * f)
limb([(Vector((0, 0, 0.28)), 0.028), (Vector((0, 0, 0.40)), 0.027)], 'leather', TOOL, n=8, light=lambda f: 0.82)
for z in (-0.08, 0.02):
    for k in range(4):
        a = k * math.pi * 0.5 + (0.4 if z > 0 else 0.0)
        p0 = Vector((math.cos(a) * 0.050, math.sin(a) * 0.050, z))
        p1 = Vector((math.cos(a) * 0.098, math.sin(a) * 0.098, z))
        limb([(p0, 0.015), (p1, 0.003)], 'iron', TOOL, n=5, light=lambda f: 0.94)
part('club')

# 4.10 sword (hero broadsword: broad beveled steel blade facing camera, gold crossguard, leather grip, gold pommel — Sheet 4 & 5!)
rings([
    ((0.0, 0.0, -0.46), 0.006, 0.004),
    ((0.0, 0.0, -0.35), 0.052, 0.018),
    ((0.0, 0.0, 0.16), 0.060, 0.022),
], 'iron', TOOL, n=4, light=lambda f: 0.96 - 0.06 * f)
box((0.0, 0.0, 0.185), (0.230, 0.044, 0.038), 'straw', TOOL, light=0.98)
for d in (-1, 1):
    ellipsoid((d * 0.118, 0.0, 0.185), (0.024, 0.024, 0.024), 'straw', TOOL, lat=3, n=6, light=lambda f: 0.98)
limb([(Vector((0, 0, 0.20)), 0.024, 0.020), (Vector((0, 0, 0.36)), 0.022, 0.019)], 'leather', TOOL, n=6, light=lambda f: 0.86)
ellipsoid((0.0, 0.0, 0.390), (0.036, 0.032, 0.032), 'straw', TOOL, lat=3, n=6, light=lambda f: 0.98)
part('sword')

# 4.11 great_axe (massive twin-blade battle axe broadside along X — Sheet 4 & Sheet 5 Axeman!)
limb([(Vector((0, 0, -0.22)), 0.024), (Vector((0, 0, 0.62)), 0.026)], 'wood', TOOL, n=8, light=lambda f: 0.90)
ellipsoid((0.0, 0.0, 0.635), (0.032, 0.032, 0.026), 'straw', TOOL, lat=3, n=8, light=lambda f: 0.98)
rings([((0, 0, -0.18), 0.044, 0.044), ((0, 0, -0.30), 0.005, 0.005)], 'iron', TOOL, n=6, light=lambda f: 0.96)
box((0.0, 0.0, -0.10), (0.092, 0.056, 0.115), 'iron', TOOL, light=0.86)
# Twin flared faceted blades (+X and -X -> broadside toward camera!)
for d in (-1, 1):
    prism([
        (0.0, -0.048), (0.175, -0.160), (0.195, 0.0), (0.175, 0.160), (0.0, 0.048)
    ], -0.016, 0.016, 'iron', TOOL,
        mat=Matrix.Translation((d * 0.038, 0.0, -0.10)) @ Matrix.Rotation(math.radians(0 if d > 0 else 180), 4, 'Z') @ Matrix.Rotation(math.radians(90), 4, 'X'),
        light=0.95)
part('great_axe')

# 4.12 staff (gnarled wooden wizard/healer staff + 4-prong claw + faceted glowing crystal — Sheet 4 & Sheet 5!)
limb([
    (Vector((0.00, 0.00, -0.24)), 0.026),
    (Vector((0.01, -0.01, 0.05)), 0.022),
    (Vector((-0.01, 0.01, 0.34)), 0.023),
    (Vector((0.00, 0.00, 0.66)), 0.026),
], 'wood', TOOL, n=7, light=lambda f: 0.90)
for i in range(4):
    a = i * math.pi * 0.5 + 0.4
    p0 = Vector((0.026 * math.cos(a), 0.026 * math.sin(a), -0.23))
    p1 = Vector((0.072 * math.cos(a), 0.072 * math.sin(a), -0.32))
    p2 = Vector((0.054 * math.cos(a), 0.054 * math.sin(a), -0.41))
    limb([(p0, 0.015), (p1, 0.013), (p2, 0.006)], 'wood', TOOL, n=5, light=lambda f: 0.88)
rings([
    ((0, 0, -0.46), 0.006, 0.006),
    ((0, 0, -0.37), 0.064, 0.064),
    ((0, 0, -0.28), 0.048, 0.048),
    ((0, 0, -0.23), 0.006, 0.006),
], 'accent', TOOL, n=6, light=lambda f: 1.0)
part('staff')

# 4.13 mug (chunky banded tavern ale tankard + foam top — Sheet 4)
rings([
    ((0, 0, -0.058), 0.054, 0.054),
    ((0, 0, 0.000), 0.060, 0.060),
    ((0, 0, 0.062), 0.055, 0.055),
], 'wood', TOOL, n=8, light=lambda f: 0.86 + 0.14 * f)
for z in (-0.036, 0.038):
    rings([((0, 0, z - 0.008), 0.062, 0.062), ((0, 0, z + 0.008), 0.062, 0.062)], 'iron', TOOL, n=8, close=(False, False), light=lambda f: 0.90)
ellipsoid((0.0, 0.0, 0.070), (0.058, 0.058, 0.032), 'white', TOOL, lat=3, n=8, light=lambda f: 0.98)
limb([
    (Vector((0, 0.055, 0.038)), 0.013),
    (Vector((0, 0.098, 0.024)), 0.013),
    (Vector((0, 0.098, -0.024)), 0.013),
    (Vector((0, 0.055, -0.038)), 0.013),
], 'wood', TOOL, n=5, light=lambda f: 0.88)
part('mug')

# 4.14 scythe (dramatic war scythe sweeping OUTWARD away from head/hat — Sheet 4 & Sheet 5 Reaper!)
limb([
    (Vector((0.0, 0.0, 0.64)), 0.022),
    (Vector((0.0, 0.0, 0.30)), 0.022),
    (Vector((0.0, 0.0, -0.06)), 0.022),
    (Vector((0.0, 0.0, -0.36)), 0.026),
], 'wood', TOOL, n=7, light=lambda f: 0.90)
limb([(Vector((0, 0, 0.16)), 0.015), (Vector((0.105, 0, 0.14)), 0.015)], 'wood', TOOL, n=5, light=lambda f: 0.88)
rings([((0, 0, -0.31), 0.036, 0.036), ((0, 0, -0.38), 0.038, 0.038)], 'iron', TOOL, n=8, light=lambda f: 0.88)
# Blade sweeps along +X locally -> becomes -X outward away from Reaper in upright_tool()!
blade_rows = []
for i in range(9):
    q = i / 8.0
    pos = Vector((0.02 + 0.50 * math.sin(1.22 * q), 0.0, -0.36 - 0.06 * math.sin(3.0 * q) + 0.26 * q * q))
    ry = 0.014 * (1.0 - 0.72 * q)
    rx = 0.072 * ((1.0 - q) ** 0.52) + 0.005
    u = Vector((0, 1, 0))
    v = Vector((-math.sin(0.95 * q - 0.25), 0, math.cos(0.95 * q - 0.25))).normalized()
    blade_rows.append((pos, ry, rx, u, v))
rings(blade_rows, 'iron', TOOL, n=6, light=lambda f: 0.96 - 0.06 * f)
part('scythe')

# 4.15 hammer (heavy octagonal war hammer broadside along X + gold bands — Sheet 4 & Sheet 5 Hammer Warrior!)
limb([(Vector((0, 0, -0.18)), 0.026), (Vector((0, 0, 0.62)), 0.026)], 'wood', TOOL, n=7, light=lambda f: 0.90)
limb([(Vector((0, 0, 0.20)), 0.030), (Vector((0, 0, 0.44)), 0.029)], 'leather', TOOL, n=7, light=lambda f: 0.84)
ellipsoid((0.0, 0.0, 0.635), (0.034, 0.034, 0.026), 'iron', TOOL, lat=3, n=8, light=lambda f: 0.88)
X_AX = (Vector((0, 1, 0)), Vector((0, 0, 1)))
rings([
    (Vector((x, 0, -0.14)), r, r, *X_AX)
    for x, r in ((-0.210, 0.076), (-0.190, 0.106), (-0.105, 0.106), (-0.085, 0.082),
                 (0.085, 0.082), (0.105, 0.106), (0.190, 0.106), (0.210, 0.076))
], 'iron', TOOL, n=8, light=lambda f: 0.92, phase=math.pi / 8)
for x in (-0.148, 0.148):
    rings([(Vector((x + dx, 0, -0.14)), 0.112, 0.112, *X_AX) for dx in (-0.018, 0.018)],
          'straw', TOOL, n=8, close=(False, False), light=lambda f: 0.98, phase=math.pi / 8)
box((0.0, -0.086, -0.14), (0.044, 0.018, 0.044), 'straw', TOOL, rot=(0, 45, 0), light=0.98)
box((0.0, 0.086, -0.14), (0.044, 0.018, 0.044), 'straw', TOOL, rot=(0, 45, 0), light=0.98)
part('hammer')


# ==============================================================================
# 5. CREATE BLENDER MESHES (SMOOTH, SHARP CREASES) & MATERIAL
# ==============================================================================
def build_mesh(name, a, b):
    fs = [(f, u) for f, u in zip(F, UV) if a <= f[0] < b]
    me = bpy.data.meshes.new(name)
    me.from_pydata(V[a:b], [], [tuple(i - a for i in f) for f, _ in fs])
    uv_layer = me.uv_layers.new(name='UVMap')
    idx = 0
    for _, u in fs:
        for x, y in u:
            uv_layer.data[idx].uv = (x, y)
            idx += 1
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    # ผิวไล่แสงเรียบ ขอบมนตาม docs/ART_STYLE.md เหลือคมเฉพาะสันจริง
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons))
    me.set_sharp_from_angle(angle=CREASE)
    return me


# Tiny dummy neutral texture (overridden in Godot by person.gdshader, keeps glTF valid)
img_path = os.path.join(tempfile.mkdtemp(), 'chibi_palette.png')
img = bpy.data.images.new('chibi_palette', width=16, height=1)
# Embed actual preview colors so even without Godot shader it looks great in Blender/previewers!
PAL_RGB = [
    (0.95, 0.78, 0.64), (0.85, 0.80, 0.66), (0.42, 0.39, 0.28), (0.52, 0.31, 0.18),
    (0.36, 0.26, 0.22), (0.56, 0.37, 0.24), (0.64, 0.45, 0.29), (0.62, 0.66, 0.72),
    (0.91, 0.78, 0.48), (0.17, 0.12, 0.12), (0.93, 0.58, 0.50), (0.88, 0.36, 0.28),
    (0.96, 0.93, 0.86), (0.32, 0.48, 0.66), (1.0, 1.0, 1.0), (1.0, 1.0, 1.0),
]
px = []
for r, g, b in PAL_RGB:
    px.extend([r, g, b, 1.0])
img.pixels = px
img.filepath_raw = img_path
img.file_format = 'PNG'
img.save()

mt = bpy.data.materials.new('chibi_mat')
mt.use_nodes = True
nodes = mt.node_tree.nodes
tex = nodes.new('ShaderNodeTexImage')
tex.image = bpy.data.images.load(img_path)
tex.interpolation = 'Closest'
bsdf = [n for n in nodes if n.type == 'BSDF_PRINCIPLED'][0]
mt.node_tree.links.new(tex.outputs[0], bsdf.inputs['Base Color'])
bsdf.inputs['Roughness'].default_value = 0.96

OBS = {}
for k, (a, b) in PARTS.items():
    ob = bpy.data.objects.new(k, build_mesh(k, a, b))
    sc.collection.objects.link(ob)
    ob.data.materials.append(mt)
    OBS[k] = ob


# ==============================================================================
# 6. CHIBI 12-BONE SKELETON (EXACT NAMES FOR villager_view_3d.gd)
# ==============================================================================
ad = bpy.data.armatures.new('rig')
rig = bpy.data.objects.new('rig', ad)
sc.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')

BONES = {
    'hips': ((0.0, 0.0, 0.33), (0.0, 0.0, 0.40), None),
    'spine': ((0.0, 0.0, 0.40), (0.0, 0.0, 0.59), 'hips'),
    'head': ((0.0, 0.0, 0.60), (0.0, 0.0, 0.98), 'spine'),
    'armR': ((-0.142, 0.000, 0.542), (-0.212, -0.006, 0.440), 'spine'),
    'foreR': ((-0.212, -0.006, 0.440), (-0.295, -0.018, 0.305), 'armR'),
    'armL': ((0.142, 0.000, 0.542), (0.212, -0.006, 0.440), 'spine'),
    'foreL': ((0.212, -0.006, 0.440), (0.295, -0.018, 0.305), 'armL'),
    'thighR': ((-0.088, 0.000, 0.285), (-0.088, -0.005, 0.175), 'hips'),
    'shinR': ((-0.088, -0.005, 0.175), (-0.088, -0.015, 0.020), 'thighR'),
    'thighL': ((0.088, 0.000, 0.285), (0.088, -0.005, 0.175), 'hips'),
    'shinL': ((0.088, -0.005, 0.175), (0.088, -0.015, 0.020), 'thighL'),
    'tool': ((0.0, 0.0, 0.0), (0.0, 0.0, 0.20), None),
}
for k, (a, c, par) in BONES.items():
    eb = ad.edit_bones.new(k)
    eb.head = a
    eb.tail = c
    if par:
        eb.parent = ad.edit_bones[par]
bpy.ops.object.mode_set(mode='OBJECT')

for name, ob in OBS.items():
    for k in ad.bones.keys():
        ob.vertex_groups.new(name=k)
    a, b = PARTS[name]
    for i in range(a, b):
        for k, val in W[i].items():
            if val > 0.001:
                ob.vertex_groups[k].add([i - a], val, 'REPLACE')
    ob.parent = rig
    md = ob.modifiers.new('Armature', 'ARMATURE')
    md.object = rig


# ==============================================================================
# 7. ALL 11 NLA ANIMATIONS TUNED FOR CHIBI PROPORTIONS
# ==============================================================================
X, Y, Zx = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
PB = rig.pose.bones


def turn(name, *rots):
    q = Matrix.Identity(3)
    for ax, deg in rots:
        q = Matrix.Rotation(math.radians(deg), 3, ax) @ q
    r = ad.bones[name].matrix_local.to_3x3()
    PB[name].rotation_mode = 'QUATERNION'
    PB[name].rotation_quaternion = (r.inverted() @ q @ r).to_quaternion()


def put_tool(m):
    bpy.context.view_layer.update()
    PB['tool'].matrix = m @ ad.bones['tool'].matrix_local


def hand(s):
    bpy.context.view_layer.update()
    b = PB['fore' + s]
    return b.head.lerp(b.tail, 0.92)


def hip_drop(z):
    PB['hips'].location = ad.bones['hips'].matrix_local.to_3x3().inverted() @ Vector((0, 0, z))


def key(f):
    for b in PB:
        b.keyframe_insert('rotation_quaternion', frame=f)
        b.keyframe_insert('location', frame=f)


def action(name, frames, pose, step=2):
    a = bpy.data.actions.new(name)
    rig.animation_data_create()
    rig.animation_data.action = a
    for f in range(0, frames + 1, step):
        for b in PB:
            b.rotation_mode = 'QUATERNION'
            b.rotation_quaternion = (1, 0, 0, 0)
            b.location = (0, 0, 0)
        pose(f / frames)
        bpy.context.view_layer.update()
        key(f)
    tr = rig.animation_data.nla_tracks.new()
    tr.name = name
    tr.strips.new(name, 0, a)
    rig.animation_data.action = None


LAST = {}


def reach(k, goal, start):
    rest = start
    a = list(LAST.get(k, start))
    d_sign = 1 if k == 'L' else -1

    def cost(v):
        turn('arm' + k, (X, v[1]), (Y, v[0]))
        turn('fore' + k, (X, v[2]), (Zx, v[3]))
        pen = 1.0 if (v[2] > -2 or v[2] < -125 or v[0] * d_sign > 26 or v[0] * d_sign < -24 or abs(v[3]) > 75) else 0.0
        return (hand(k) - goal).length + 0.0002 * sum(abs(p - q) for p, q in zip(v, rest)) + pen

    best = cost(a)
    step = 16.0
    while step > 0.5:
        better = False
        for i in range(4):
            for e in (step, -step):
                b = a[:]
                b[i] += e
                c = cost(b)
                if c < best - 1e-6:
                    a, best, better = b, c, True
        if not better:
            step /= 2.0
    cost(a)
    LAST[k] = a


def hold(g, up):
    up = up.normalized()
    x = X - up * up.x
    x.normalize()
    put_tool(Matrix.Translation(g) @ Matrix((x, up.cross(x), up)).transposed().to_4x4())
    return up


DOWN = 16.0  # Gentle arm lowering from Chibi A-pose without clipping tunic/breastplate


def upright_tool():
    h = hand('R')
    # z_local = 0.32 sits right inside the right hand; weapon head points UP clearly beside shoulder!
    put_tool(Matrix.Translation(Vector((h.x - 0.025, h.y - 0.015, h.z + 0.32))) @ Matrix.Rotation(math.pi, 4, 'Y'))


def idle(t):
    s = math.sin(2 * math.pi * t)
    turn('spine', (X, 1.0 * s))
    turn('head', (X, -1.0 * s), (Zx, 4.5 * s))
    turn('armR', (Y, -DOWN + 14), (X, -10))
    turn('foreR', (X, -38))
    turn('armL', (Y, DOWN + 1.5 * s), (X, -4))
    turn('foreL', (X, -10))
    upright_tool()


def walk(t):
    a = 2 * math.pi * t
    s = math.sin(a)
    for k, d in (('R', 1), ('L', -1)):
        turn('thigh' + k, (X, -28 * s * d))
        turn('shin' + k, (X, 8 + 40 * max(0.0, math.cos(a) * d)))
    hip_drop(-0.010 + 0.010 * math.cos(2 * a))
    turn('spine', (X, 4), (Zx, 5 * s))
    turn('head', (X, -3), (Zx, -5 * s))
    turn('armL', (Y, DOWN), (X, -24 * s))
    turn('foreL', (X, -14 - 8 * s))
    turn('armR', (Y, -DOWN + 14), (X, -10 + 5 * s))
    turn('foreR', (X, -38))
    upright_tool()


def work(t):
    s = 0.5 - 0.5 * math.cos(2 * math.pi * t)
    turn('spine', (X, 18 - 10 * s))
    turn('head', (X, 2))
    turn('thighL', (X, -14))
    turn('shinL', (X, 10))
    turn('thighR', (X, 12))
    turn('shinR', (X, 6))
    hip_drop(-0.018)
    g = Vector((0.20, -0.42 + 0.08 * s, 0.04))
    up = (Vector((-0.05, -0.14 + 0.03 * s, 0.56)) - g).normalized()
    hold(g, up)
    reach('R', g + up * 0.54, (-DOWN + 8, -28, -60, 28))
    reach('L', g + up * 0.40, (DOWN - 8, -42, -38, -28))


def chop(t):
    k = np.interp(t, [0, 0.12, 0.55, 0.62, 0.8, 1], [1, 1, 1, 0, 0, 1]) if t < 0.62 else np.interp(t, [0.62, 0.74, 1], [0, 0, 1])
    k = float(k)
    k = k * k * (3.0 - 2.0 * k)
    turn('spine', (X, 16 - 18 * k), (Zx, -6 * k))
    turn('head', (X, 4 * k))
    turn('thighL', (X, -16))
    turn('shinL', (X, 12))
    turn('thighR', (X, 12))
    turn('shinR', (X, 6))
    hip_drop(-0.015)
    h = Vector((0.0, -0.26 + 0.06 * k, 0.36 + 0.22 * k))
    a = math.radians(-16 + 118 * k)
    d = Vector((0, -math.cos(a), math.sin(a)))
    g = h + d * 0.30
    up = hold(g, -d)
    reach('R', g + up * 0.26, (-DOWN + 8, -28, -65, 28))
    reach('L', g + up * 0.40, (DOWN - 8, -44, -40, -28))


def shoot(t):
    k = float(np.interp(t, [0, 0.35, 0.6, 0.65, 1], [0, 1, 1, 0, 0]))
    turn('spine', (Zx, -34))
    turn('head', (Zx, 34))
    turn('thighL', (X, -12))
    turn('shinL', (X, 6))
    turn('thighR', (X, 12))
    turn('shinR', (X, 6))
    hip_drop(-0.010)
    c = Vector((0.04, -0.34, 0.52))
    put_tool(Matrix.Translation(c - Vector((0, 0, 0.40))))
    reach('L', c, (DOWN - 8, -55, -14, -18))
    reach('R', Vector((-0.04, -0.25 + 0.10 * k, 0.53)), (-DOWN + 8, -45, -75, 28))


def eat(t):
    k = 0.5 - 0.5 * math.cos(2 * math.pi * t)
    turn('head', (X, 8 * k))
    turn('armL', (Y, DOWN))
    turn('foreL', (X, -10))
    reach('R', Vector((-0.06, -0.22 + 0.03 * k, 0.48 + 0.14 * k)), (-DOWN + 8, -30, -80, 28))
    h = hand('R')
    put_tool(Matrix.Translation(h + Vector((0.01, -0.02, 0.02))))


SEAT = -0.10


def seated_legs(lean=0.0):
    hip_drop(SEAT)
    turn('spine', (X, 5 + lean))
    for k, d in (('R', -1), ('L', 1)):
        turn('thigh' + k, (X, -82), (Zx, 8 * d))
        turn('shin' + k, (X, 78))


def sit(t):
    s = math.sin(2 * math.pi * t)
    seated_legs(1.5 * s)
    turn('head', (X, -2 + 2 * s), (Zx, 14 * s))
    g = max(0.0, math.sin(4 * math.pi * t)) * (1 if t < 0.5 else 0)
    reach('R', Vector((-0.14, -0.20 - 0.03 * g, 0.28 + 0.10 * g)), (-DOWN + 8, -28, -55, 28))
    reach('L', Vector((0.14, -0.20, 0.28)), (DOWN - 8, -28, -55, -28))


def sing(t):
    s = math.sin(2 * math.pi * t)
    c = abs(math.cos(2 * math.pi * t))
    seated_legs(-3)
    turn('spine', (X, 2), (Y, 6 * s))
    turn('head', (X, -8), (Y, 5 * s))
    for k, d in (('R', -1), ('L', 1)):
        reach(k, Vector((d * (0.06 + 0.08 * c) + 0.04 * s, -0.24, 0.42)), (d * (DOWN - 8), -45, -55, -28 * d))


def play(t):
    s = math.sin(2 * math.pi * t)
    st = math.sin(8 * math.pi * t)
    seated_legs(0)
    turn('head', (X, 5 + 3 * s), (Zx, -8))
    g = Vector((-0.03, -0.19, 0.36))
    up = Vector((0.8, -0.1, 0.42)).normalized()
    x = Vector((0, 1, 0)).cross(up).normalized()
    put_tool(Matrix.Translation(g) @ Matrix((x, up.cross(x), up)).transposed().to_4x4())
    reach('R', g + Vector((-0.01, -0.05, 0.03 * st)), (-DOWN + 8, -36, -75, 42))
    reach('L', g + up * (0.22 + 0.02 * s) + Vector((0, -0.02, -0.01)), (DOWN - 8, -36, -65, -28))


def supper(t):
    k = 0.5 - 0.5 * math.cos(2 * math.pi * t)
    seated_legs(2)
    turn('head', (X, 8 - 5 * k))
    b = Vector((0.06, -0.21, 0.35))
    put_tool(Matrix.Translation(b + Vector((0, -0.01, 0.04))))
    reach('L', b, (DOWN - 8, -45, -65, -35))
    reach('R', Vector((-0.05, -0.22 + 0.03 * k, 0.42 + 0.12 * k)), (-DOWN + 8, -45, -80, 35))


def cook(t):
    a = 2 * math.pi * t
    turn('spine', (X, 12))
    turn('head', (X, 5))
    turn('thighL', (X, -8))
    turn('shinL', (X, 6))
    turn('thighR', (X, 8))
    turn('shinR', (X, 4))
    hip_drop(-0.008)
    g = Vector((0.05 * math.cos(a), -0.40 + 0.04 * math.sin(a), 0.32))
    h = Vector((-0.05, -0.26, 0.54))
    up = hold(g, h - g)
    reach('R', g + up * 0.32, (-DOWN + 8, -36, -55, 28))
    turn('armL', (Y, DOWN - 4))
    turn('foreL', (X, -14))


action('idle', 48, idle, 4)
action('walk', 24, walk)
action('work', 36, work)
LAST.clear()
action('chop', 30, chop, 1)
LAST.clear()
action('shoot', 48, shoot)
LAST.clear()
action('eat', 24, eat)
for n, l, f in (('sit', 96, sit), ('sing', 48, sing), ('play', 48, play), ('supper', 36, supper), ('cook', 36, cook)):
    LAST.clear()
    action(n, l, f)

# Reset rest pose before export
for b in PB:
    b.rotation_quaternion = (1, 0, 0, 0)
    b.location = (0, 0, 0)

out_path = os.path.abspath('assets/incoming/chibi_modular.glb')
os.makedirs(os.path.dirname(out_path), exist_ok=True)
bpy.ops.export_scene.gltf(
    filepath=out_path,
    export_image_format='AUTO',
    export_animation_mode='NLA_TRACKS',
    export_force_sampling=True,
)
total_faces = sum(len(o.data.polygons) for o in OBS.values())
print(f'Exported {out_path}: {len(OBS)} parts, {total_faces} faces, {len(rig.animation_data.nla_tracks)} animations')
