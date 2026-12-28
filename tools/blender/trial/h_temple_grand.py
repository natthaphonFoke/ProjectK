# --- h_temple_grand (4 x 4): มหาวิหารเทพธิดาแห่งมานา (รุ่นอลังการ Tier 2 — 8x8 หน่วย)
# รูปทรงใหญ่ 4 ก้อน:
#   1) ฐานแท่นหินอ่อน 12 เหลี่ยมยกสูง 3 ชั้นพร้อมลวดลายพื้นโมเสกสีเทอร์ควอยซ์-ทอง + บันไดใหญ่ 4 ทิศ
#   2) โถงเสาหินอ่อนขาว-ทอง 12 ต้นพร้อมซุ้มโค้งเปิดโล่ง 12 ด้าน + หน้าจั่วทอง 4 ทิศ + หอศิลาโดมจิ๋ว 4 มุม (4 corner shrine turrets)
#   3) มหาโดมสีเทอร์ควอยซ์ 12 สันทองบนฐานกลองโปร่ง + ยอดรัศมีดวงอาทิตย์ทอง 3 มิติ (สูง ~10.4)
#   4) แท่นคริสตัลมานายักษ์เรืองแสงสีฟ้า ('magic') ลอยกลางโถง พร้อมวงแหวนรูนทองไขว้ 2 วง + กระถางไฟศักดิ์สิทธิ์ 4 จุด + สวนดอกไม้ขาว
# สัดส่วน: ขนาด 4x4 (อยู่ใน -4.02..+4.02, สูง ~10.45) ใหญ่สง่างามเป็นสิ่งมหัศจรรย์ศักดิ์สิทธิ์ประจำเมืองต่างโลก

ROOF = '488086'
SHUTTER = 'c8a654'

h = House('h_temple_grand')

# =============================================================================
# HELPERS
# =============================================================================
def poly_prism(cx, cy, r, z0, z1, n=12, color='plaster', light=.96, turn=math.pi / 12):
    pts0 = [Vector((cx + r * math.cos(turn + TAU * k / n), cy + r * math.sin(turn + TAU * k / n), z0)) for k in range(n)]
    pts1 = [Vector((p.x, p.y, z1)) for p in pts0]
    for k in range(n):
        p0, p1 = pts0[k], pts0[(k + 1) % n]
        q0, q1 = pts1[k], pts1[(k + 1) % n]
        nm = (p1 - p0).cross(q0 - p0).normalized()
        h.quad([p0, p1, q1, q0], color, light * (.93 + .07 * (k % 2)), nm)
    h.face(pts1, color, light * 1.04, Z)

def fluted_column(x, y, z0, z1, r_base=.165, r_top=.142):
    h.block((x, y, z0), (.46, .46, .16), 'stone', 0, .98)
    h.limb([(x, y, z0 + .16), (x, y, z0 + .26)], [r_base * 1.24, r_base * 1.04], 'gold', 10, 1.18)
    h.limb([(x, y, z0 + .24), (x, y, z1 - .28)], [r_base, r_top], 'plaster', 10, 1.03)
    h.limb([(x, y, z1 - .30), (x, y, z1 - .14)], [r_top * 1.06, r_base * 1.38], 'gold', 10, 1.20)
    h.block((x, y, z1 - .14), (.48, .48, .15), 'plaster', 0, 1.05)

def open_colonnade_arch(w, u0, u1, v_spring, v_top, thick=.30):
    """Open marble & gold arch spanning between adjacent rotunda columns (w.n points OUTWARD)."""
    um = (u0 + u1) / 2
    r = (u1 - u0) / 2
    n = 7
    pts = [(um + r * math.cos(math.pi * i / n), v_spring + r * math.sin(math.pi * i / n)) for i in range(n + 1)]
    a = w.at
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        h.quad([a(x0, y0, 0), a(x1, y1, 0), a(x1, v_top, 0), a(x0, v_top, 0)], 'plaster', 1.02, w.n)
        h.quad([a(x1, y1, -thick), a(x0, y0, -thick), a(x0, v_top, -thick), a(x1, v_top, -thick)], 'plaster', .78, -w.n)
        seg = Vector((x1 - x0, y1 - y0))
        soff_n = (w.d * seg.y - Z * seg.x).normalized()
        if soff_n.z > 0:
            soff_n = -soff_n
        h.quad([a(x0, y0, 0), a(x0, y0, -thick), a(x1, y1, -thick), a(x1, y1, 0)], 'sand', .84, soff_n)
        nx = (x0 + x1) / 2 - um
        ny = (y0 + y1) / 2 - v_spring
        out_m = (w.d * nx + Z * ny).normalized()
        h.quad([a(x0, y0, .032), a(x1, y1, .032),
                a(x1, y1, .032) + out_m * .072, a(x0, y0, .032) + out_m * .072],
               'gold', 1.20, w.n)

def ribbed_dome(cx, cy, r_base, z0, z_top, segs=18, rings=6, ribs=12, rib_r=.050):
    h_dome = z_top - z0
    for j in range(rings):
        t0, t1 = j / rings, (j + 1) / rings
        a0, a1 = (math.pi / 2) * t0, (math.pi / 2) * t1
        r0 = r_base * (math.cos(a0) ** 0.88)
        r1 = r_base * (math.cos(a1) ** 0.88)
        zz0 = z0 + h_dome * (math.sin(a0) ** 0.94)
        zz1 = z0 + h_dome * (math.sin(a1) ** 0.94)
        for k in range(segs):
            th0 = TAU * k / segs
            th1 = TAU * (k + 1) / segs
            p00 = Vector((cx + r0 * math.cos(th0), cy + r0 * math.sin(th0), zz0))
            p01 = Vector((cx + r0 * math.cos(th1), cy + r0 * math.sin(th1), zz0))
            p11 = Vector((cx + r1 * math.cos(th1), cy + r1 * math.sin(th1), zz1))
            p10 = Vector((cx + r1 * math.cos(th0), cy + r1 * math.sin(th0), zz1))
            tm = (th0 + th1) / 2
            am = (a0 + a1) / 2
            nm = Vector((math.cos(tm) * math.cos(am), math.sin(tm) * math.cos(am), math.sin(am))).normalized()
            li = (.86 + .16 * t1) * (.94 + .08 * ((k + j) % 2))
            if j == rings - 1:
                h.face([p00, p01, Vector((cx, cy, z_top))], 'roof', li, nm)
            else:
                h.quad([p00, p01, p11, p10], 'roof', li, nm)
    for k in range(ribs):
        th = math.pi / ribs + TAU * k / ribs
        pts, rads = [], []
        for j in range(rings + 1):
            t = j / rings
            ang = (math.pi / 2) * t
            rr = (r_base + .035) * (math.cos(ang) ** 0.88)
            zz = z0 + h_dome * (math.sin(ang) ** 0.94)
            pts.append(Vector((cx + rr * math.cos(th), cy + rr * math.sin(th), zz)))
            rads.append(rib_r * (1.0 - .40 * t))
        h.limb(pts, rads, 'gold', 5, 1.24)
    band(h, cx, cy, r_base, z0, .12, .07, segs, 'gold')
    h.limb([(cx, cy, z_top - .10), (cx, cy, z_top + .22)], [r_base * .18, r_base * .10], 'gold', 10, 1.24)

def sun_halo_finial(cx, cy, z0, r_core=.18, r_ray=.58, stem=.36):
    """Monumental 3D golden 8-ray celestial sun-halo crowning the Grand Temple Dome."""
    c0 = Vector((cx, cy, z0))
    h.bar(c0 - Z * .05, c0 + Z * stem, .036, 'gold', 1.18, 6)
    c = c0 + Z * (stem + r_core * .95)
    h.solid(c, (r_core, r_core, r_core), 'gold', lambda d: 1.28 + .22 * d.z)
    # 3D intersecting sun-halo rings
    for ax in (Vector((1, 0, 0)), Vector((0, 1, 0))):
        r_pts = [c + (ax * math.cos(TAU * k / 12) + Z * math.sin(TAU * k / 12)) * (r_core * 1.95) for k in range(13)]
        h.limb(r_pts, [.024] * 13, 'gold', 4, 1.30)
        for k in range(8):
            ang = TAU * k / 8
            dv = ax * math.cos(ang) + Z * math.sin(ang)
            rl = r_ray if k % 2 == 0 else r_ray * .64
            h.limb([c + dv * (r_core * .62), c + dv * rl], [.046 if k % 2 == 0 else .028, .006], 'gold', 4, 1.36)

def mini_shrine_turret(tx, ty):
    """Corner 4-pillar marble shrine pavilion crowned with a turquoise mini-dome & gold spire."""
    h.block((tx, ty, 0), (1.36, 1.36, .34), 'stone', 0, .98)
    h.block((tx, ty, .34), (1.20, 1.20, .30), 'plaster', 0, 1.03)
    h.block((tx, ty, .64), (1.26, 1.26, .08), 'gold', 0, 1.18)
    for dx in (-.44, .44):
        for dy in (-.44, .44):
            h.limb([(tx + dx, ty + dy, .72), (tx + dx, ty + dy, 3.16)], [.092, .078], 'plaster', 8, 1.02)
            h.limb([(tx + dx, ty + dy, 3.10), (tx + dx, ty + dy, 3.24)], [.084, .125], 'gold', 8, 1.20)
    # Entablature & mini turquoise dome
    h.block((tx, ty, 3.24), (1.26, 1.26, .28), 'plaster', 0, 1.03)
    h.block((tx, ty, 3.52), (1.34, 1.34, .10), 'gold', 0, 1.20)
    ribbed_dome(tx, ty, .60, 3.60, 4.72, 10, 4, 4, .028)
    h.bar((tx, ty, 4.72), (tx, ty, 5.26), .024, 'gold', 1.28, 5)
    h.solid((tx, ty, 5.28), .062, 'gold', lambda d: 1.32)
    # Small glowing golden lantern orb inside each corner shrine
    h.block((tx, ty, .72), (.42, .42, .68), 'plaster', 0, 1.02)
    h.solid((tx, ty, 1.54), (.15, .15, .18), 'gold', lambda d: 1.44)

def sacred_brazier(x, y):
    h.block((x, y, 0), (.56, .56, .16), 'stone', 0, .98)
    h.block((x, y, .16), (.42, .42, .56), 'plaster', 0, 1.03)
    h.block((x, y, .72), (.50, .50, .09), 'gold', 0, 1.18)
    h.limb([(x, y, .81), (x, y, .98), (x, y, 1.12)], [.16, .28, .32], 'gold', 10, 1.20)
    h.solid((x, y, 1.20), (.20, .20, .26), 'gold', lambda d: 1.48)
    h.solid((x, y, 1.32), (.13, .13, .30), 'cloth', lambda d: 1.45)

# =============================================================================
# 1. 12-SIDED 3-TIER MARBLE SANCTUARY DAIS & 4 GRAND STAIRCASES
# =============================================================================
poly_prism(0, 0, 3.55, 0.00, 0.28, 12, 'stone', .96)
poly_prism(0, 0, 3.36, 0.28, 0.56, 12, 'sand', 1.00)
poly_prism(0, 0, 3.18, 0.56, 0.84, 12, 'plaster', 1.04)

# Concentric inlaid turquoise-and-gold sanctuary floor mosaic rings!
disc(h, 0, 0, .855, 2.38, 'roof', .92, 18)
disc(h, 0, 0, .862, 2.02, 'plaster', 1.06, 18)
disc(h, 0, 0, .868, 1.54, 'gold', 1.18, 18)
disc(h, 0, 0, .874, 1.36, 'plaster', 1.04, 18)
disc(h, 0, 0, .880, 1.04, 'roof', .96, 18)

# 4 Cardinal Grand Marble Staircases (-Y, +Y, -X, +X) with flanking golden-capped balustrades!
for sy_dir in (-1, 1):
    for i in range(4):
        sy = sy_dir * (3.06 + .21 * (i + 1))
        h.block((0, (sy_dir * 3.06 + sy) / 2, 0), (2.28 + .18 * i, .21 * (i + 1) + .18, .80 - .19 * i), 'plaster', 0, 1.04 - .03 * i)
    for bx in (-1.28, 1.28):
        h.block((bx, sy_dir * 3.44, 0), (.24, .96, .58), 'plaster', 0, 1.02)
        h.solid((bx, sy_dir * 3.86, .66), .085, 'gold', lambda d: 1.24)
for sx_dir in (-1, 1):
    for i in range(4):
        sx = sx_dir * (3.06 + .21 * (i + 1))
        h.block(((sx_dir * 3.06 + sx) / 2, 0, 0), (.21 * (i + 1) + .18, 2.04 + .16 * i, .80 - .19 * i), 'plaster', 0, 1.03 - .03 * i)
    for by in (-1.14, 1.14):
        h.block((sx_dir * 3.44, by, 0), (.96, .24, .58), 'plaster', 0, 1.02)
        h.solid((sx_dir * 3.86, by, .66), .085, 'gold', lambda d: 1.24)

# =============================================================================
# 2. OPEN 12-COLUMN MARBLE & GOLD ROTUNDA + 4 CORNER SHRINE TURRETS
# =============================================================================
R_COL = 2.86
Z_FLOOR = 0.84
Z_COL_TOP = 4.08
Z_ENT_TOP = 4.78

verts = [Vector((R_COL * math.cos(math.pi / 12 + TAU * k / 12), R_COL * math.sin(math.pi / 12 + TAU * k / 12), 0)) for k in range(12)]
for v in verts:
    fluted_column(v.x, v.y, Z_FLOOR, Z_COL_TOP)

# 12 open marble & gold arches (CCW p0 -> p1 so Side.n points OUTWARD!)
for k in range(12):
    p0 = verts[k]
    p1 = verts[(k + 1) % 12]
    edge = p1 - p0
    L = edge.length
    d = edge.normalized()
    w = Side((p0.x, p0.y), (d.x, d.y), L, Z_FLOOR)
    open_colonnade_arch(w, .20, L - .20, 2.38, Z_COL_TOP - Z_FLOOR, .30)

# Grand 12-sided marble entablature & gleaming golden cornice bands
poly_prism(0, 0, R_COL + .16, Z_COL_TOP, Z_COL_TOP + .16, 12, 'gold', 1.18)
poly_prism(0, 0, R_COL + .12, Z_COL_TOP + .16, Z_ENT_TOP - .16, 12, 'plaster', 1.03)
poly_prism(0, 0, R_COL + .26, Z_ENT_TOP - .16, Z_ENT_TOP, 12, 'sand', 1.06)
poly_prism(0, 0, R_COL + .22, Z_ENT_TOP, Z_ENT_TOP + .10, 12, 'gold', 1.20)

# 4 Classical Golden Triangular Pediments crowning all 4 cardinal facades!
for ang in (0.0, math.pi / 2, math.pi, 3 * math.pi / 2):
    m = Matrix.Rotation(ang, 3, 'Z')
    n_out = m @ Vector((0, -1, 0))
    p_l = m @ Vector((-.96, -R_COL - .06, Z_COL_TOP + .20))
    p_r = m @ Vector(( .96, -R_COL - .06, Z_COL_TOP + .20))
    p_t = m @ Vector((0, -R_COL - .06, Z_ENT_TOP + .54))
    h.face([p_l, p_r, p_t], 'plaster', 1.05, n_out)
    h.bar(p_l + n_out * .03, p_t + n_out * .03, .052, 'gold', 1.22, 5)
    h.bar(p_r + n_out * .03, p_t + n_out * .03, .052, 'gold', 1.22, 5)
    h.bar(p_l + n_out * .03, p_r + n_out * .03, .044, 'gold', 1.20, 5)
    h.solid(m @ Vector((0, -R_COL - .09, Z_COL_TOP + .56)), (.12, .05, .12), 'gold', lambda d: 1.28)

# 12 gilded parapet pinnacle finials around the main rotunda cornice!
for v in verts:
    fx, fy = v.x * 1.04, v.y * 1.04
    h.block((fx, fy, Z_ENT_TOP + .08), (.24, .24, .20), 'plaster', 0, 1.03)
    h.limb([(fx, fy, Z_ENT_TOP + .28), (fx, fy, Z_ENT_TOP + .72)], [.095, .014], 'gold', 6, 1.24)
    h.solid((fx, fy, Z_ENT_TOP + .75), .042, 'gold', lambda d: 1.30)

# 4 Diagonal Corner Mini Turquoise-Domed Shrine Turrets (making the 4x4 silhouette iconic!)
for sx in (-2.78, 2.78):
    for sy in (-2.78, 2.78):
        mini_shrine_turret(sx, sy)

# =============================================================================
# 3. CLERESTORY DRUM + COLOSSAL 12-RIBBED TURQUOISE DOME + SUN-HALO FINIAL
# =============================================================================
DRUM_Z0 = Z_ENT_TOP + .08
DRUM_Z1 = DRUM_Z0 + .74
poly_prism(0, 0, 2.42, DRUM_Z0, DRUM_Z1, 12, 'plaster', 1.02)
poly_prism(0, 0, 2.50, DRUM_Z1, DRUM_Z1 + .12, 12, 'gold', 1.20)
# 12 golden pilasters ringing the dome clerestory drum
for k in range(12):
    th = math.pi / 12 + TAU * k / 12
    px, py = 2.44 * math.cos(th), 2.44 * math.sin(th)
    h.limb([(px, py, DRUM_Z0), (px, py, DRUM_Z1)], [.065, .060], 'gold', 6, 1.20)

DOME_Z0 = DRUM_Z1 + .08
DOME_TOP = 8.68
ribbed_dome(0, 0, 2.34, DOME_Z0, DOME_TOP, 18, 6, 12, .052)
sun_halo_finial(0, 0, DOME_TOP + .14, .18, .60, .38)

# =============================================================================
# 4. COLOSSAL LEVITATING MANA CRYSTAL & DUAL INTERSECTING GOLDEN RUNE RINGS
# =============================================================================
# Stepped white marble & gold central sanctuary altar
h.block((0, 0, Z_FLOOR), (1.42, 1.42, .16), 'stone', math.pi / 4, .98)
h.block((0, 0, Z_FLOOR + .16), (1.06, 1.06, .34), 'plaster', 0, 1.02)
h.block((0, 0, Z_FLOOR + .50), (1.20, 1.20, .10), 'gold', 0, 1.20)

# Colossal faceted glowing cyan-blue Mana Crystal ('magic', vivid cyan-blue visible through all arches!)
CZ_BOT, CZ_MID, CZ_TOP = 1.54, 2.34, 3.24
R_CR = 0.68
c_pts = [Vector((R_CR * math.cos(TAU * k / 6), R_CR * math.sin(TAU * k / 6), CZ_MID)) for k in range(6)]
bot_p, top_p = Vector((0, 0, CZ_BOT)), Vector((0, 0, CZ_TOP))
for k in range(6):
    p0, p1 = c_pts[k], c_pts[(k + 1) % 6]
    n_up = (p1 - p0).cross(top_p - p0).normalized()
    n_dn = (p0 - p1).cross(bot_p - p1).normalized()
    h.face([p0, p1, top_p], 'magic', .90 + .12 * (k % 2), n_up)
    h.face([p1, p0, bot_p], 'magic', .80 + .10 * (k % 2), n_dn)

# Dual intersecting tilted golden arcane rune rings orbiting the Mana Crystal!
n_ring = 16
for rx, ry, rad in ((.38, .26, 1.02), (-.34, .44, 1.14)):
    m_tilt = Matrix.Rotation(rx, 3, 'X') @ Matrix.Rotation(ry, 3, 'Y')
    r_pts = [Vector((0, 0, CZ_MID)) + m_tilt @ Vector((rad * math.cos(TAU * k / n_ring), rad * math.sin(TAU * k / n_ring), 0))
             for k in range(n_ring + 1)]
    h.limb(r_pts, [.034] * (n_ring + 1), 'gold', 5, 1.28)
    for k in (0, 4, 8, 12):
        h.solid(r_pts[k], .060, 'gold', lambda d: 1.32)

# =============================================================================
# 5. 4 SACRED FIRE BRAZIERS & WHITE-BLOSSOM MARBLE PLANTERS
# =============================================================================
for bx in (-1.78, 1.78):
    for by in (-3.62, 3.62):
        sacred_brazier(bx, by)

# Lush white-blossom sacred marble garden beds flanking the side stairs
for sx in (-3.62, 3.62):
    for sy in (-1.68, 1.68):
        h.block((sx, sy, 0), (.56, .76, .28), 'plaster', 0, 1.03)
        h.block((sx, sy, .28), (.62, .82, .05), 'sand', 0, 1.06)
        for i in range(16):
            p = Vector((sx + R.uniform(-.20, .20), sy + R.uniform(-.28, .28), R.uniform(.32, .56)))
            h.dab(p, Vector((R.gauss(0, .4), R.gauss(0, .4), 1)).normalized(), .064, .050,
                  'plaster' if i < 7 else 'leaf', R.uniform(.84, 1.12), Z, None, 6, .25)

h.done()
