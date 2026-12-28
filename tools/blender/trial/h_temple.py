# --- h_temple (3 x 3): วิหารต่างโลกแห่งมานาและเทพธิดา (ตามแบบ G016 ล่างขวา)
# รูปทรงใหญ่ 3 ก้อน:
#   1) ฐานแท่นหินอ่อนแปดเหลี่ยมยกชั้นพร้อมบันไดกว้างด้านหน้าและข้าง
#   2) โถงเสาหินอ่อนขาว-ทองแปดเหลี่ยมแบบโปร่ง (8 เสาพร้อมซุ้มโค้งเปิดโล่งรอบทิศ) เห็นแท่นคริสตัลมานาเรืองแสงตรงกลางชัดเจน
#   3) โดมสีเทอร์ควอยซ์คาดสันทอง 8 เส้น ยอดดวงอาทิตย์/ดาวทอง 8 แฉก และยอดมุมทอง 8 ต้นรอบเชิงชาย
# สัดส่วนผนังต่อหลังคา: ฐานแท่นสูง 0.60, โถงเสา+คิ้วบนสูง 3.05 (ถึง 3.65), โดมเทอร์ควอยซ์ถึง 5.65 + ดวงดาวทอง (~6.85)
# จุดเด่นที่จำได้จากไกล: โดมเทอร์ควอยซ์สันทอง + โถงเสาขาว-ทองโปร่งรอบทิศ + คริสตัลมานาเรืองแสงสีฟ้าตรงกลาง (magic) + กระถางไฟทองคู่
# ของเล็กเล่าเรื่อง: แท่นคริสตัลมานาลอยพร้อมวงแหวนทอง, กระถางไฟศักดิ์สิทธิ์คู่หน้าบันได, กระบะหินอ่อนดอกไม้ขาว 2 จุด

ROOF = '488086'
SHUTTER = 'c8a654'

h = House('h_temple')

# =============================================================================
# HELPERS
# =============================================================================
def oct_prism(cx, cy, r, z0, z1, color='plaster', light=.96, turn=math.pi / 8):
    """Regular 8-sided prism with flat top."""
    pts0 = [Vector((cx + r * math.cos(turn + TAU * k / 8), cy + r * math.sin(turn + TAU * k / 8), z0)) for k in range(8)]
    pts1 = [Vector((p.x, p.y, z1)) for p in pts0]
    for k in range(8):
        p0, p1 = pts0[k], pts0[(k + 1) % 8]
        q0, q1 = pts1[k], pts1[(k + 1) % 8]
        n = (p1 - p0).cross(q0 - p0).normalized()
        h.quad([p0, p1, q1, q0], color, light * (.92 + .08 * (k % 2)), n)
    h.face(pts1, color, light * 1.04, Z)

def fluted_column(x, y, z0, z1):
    """White marble column with stone plinth, golden rings, and gilded capital."""
    h.block((x, y, z0), (.42, .42, .14), 'stone', 0, .98)
    h.limb([(x, y, z0 + .14), (x, y, z0 + .22)], [.18, .15], 'gold', 10, 1.15)
    h.limb([(x, y, z0 + .20), (x, y, z1 - .26)], [.145, .128], 'plaster', 10, 1.02)
    # Gilded Ionic/Corinthian capital collar & abacus
    h.limb([(x, y, z1 - .28), (x, y, z1 - .14)], [.135, .20], 'gold', 10, 1.18)
    h.block((x, y, z1 - .14), (.44, .44, .14), 'plaster', 0, 1.04)

def open_colonnade_arch(w, u0, u1, v_spring, v_top, thick=.26):
    """Open marble & gold arch spanning between two octagon columns."""
    um = (u0 + u1) / 2
    r = (u1 - u0) / 2
    n = 8
    pts = [(um + r * math.cos(math.pi * i / n), v_spring + r * math.sin(math.pi * i / n)) for i in range(n + 1)]
    a = w.at
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        h.quad([a(x0, y0, 0), a(x1, y1, 0), a(x1, v_top, 0), a(x0, v_top, 0)], 'plaster', 1.00, w.n)
        h.quad([a(x1, y1, -thick), a(x0, y0, -thick), a(x0, v_top, -thick), a(x1, v_top, -thick)], 'plaster', .78, -w.n)
        seg = Vector((x1 - x0, y1 - y0))
        soff_n = (w.d * seg.y - Z * seg.x).normalized()
        if soff_n.z > 0:
            soff_n = -soff_n
        h.quad([a(x0, y0, 0), a(x0, y0, -thick), a(x1, y1, -thick), a(x1, y1, 0)], 'sand', .82, soff_n)
        # Golden arch trim molding on outer face
        nx = (x0 + x1) / 2 - um
        ny = (y0 + y1) / 2 - v_spring
        out_m = (w.d * nx + Z * ny).normalized()
        h.quad([a(x0, y0, .028), a(x1, y1, .028),
                a(x1, y1, .028) + out_m * .065, a(x0, y0, .028) + out_m * .065],
               'gold', 1.16, w.n)

def ribbed_dome(cx, cy, r_base, z0, z_top, segs=16, rings=6):
    """Graceful turquoise-teal ribbed dome with 8 gleaming golden meridian ribs."""
    h_dome = z_top - z0
    for j in range(rings):
        t0, t1 = j / rings, (j + 1) / rings
        # Slightly pointed graceful dome profile (cos^0.88 x sin^0.92)
        a0, a1 = (math.pi / 2) * t0, (math.pi / 2) * t1
        r0 = r_base * (math.cos(a0) ** 0.90)
        r1 = r_base * (math.cos(a1) ** 0.90)
        zz0 = z0 + h_dome * (math.sin(a0) ** 0.96)
        zz1 = z0 + h_dome * (math.sin(a1) ** 0.96)
        for k in range(segs):
            th0 = TAU * k / segs
            th1 = TAU * (k + 1) / segs
            p00 = Vector((cx + r0 * math.cos(th0), cy + r0 * math.sin(th0), zz0))
            p01 = Vector((cx + r0 * math.cos(th1), cy + r0 * math.sin(th1), zz0))
            p11 = Vector((cx + r1 * math.cos(th1), cy + r1 * math.sin(th1), zz1))
            p10 = Vector((cx + r1 * math.cos(th0), cy + r1 * math.sin(th0), zz1))
            tm = (th0 + th1) / 2
            am = (a0 + a1) / 2
            n = Vector((math.cos(tm) * math.cos(am), math.sin(tm) * math.cos(am), math.sin(am))).normalized()
            li = (.86 + .16 * t1) * (.94 + .08 * ((k + j) % 2))
            if j == rings - 1:
                h.face([p00, p01, Vector((cx, cy, z_top))], 'roof', li, n)
            else:
                h.quad([p00, p01, p11, p10], 'roof', li, n)
    # 8 golden meridian ribs arching cleanly up the dome
    for k in range(8):
        th = math.pi / 8 + TAU * k / 8
        pts = []
        rads = []
        for j in range(rings + 1):
            t = j / rings
            ang = (math.pi / 2) * t
            rr = (r_base + .03) * (math.cos(ang) ** 0.90)
            zz = z0 + h_dome * (math.sin(ang) ** 0.96)
            pts.append(Vector((cx + rr * math.cos(th), cy + rr * math.sin(th), zz)))
            rads.append(.042 - .016 * t)
        h.limb(pts, rads, 'gold', 5, 1.20)
    # Golden base rim band & apex crown ring
    band(h, cx, cy, r_base, z0, .10, .06, 16, 'gold')
    h.limb([(cx, cy, z_top - .08), (cx, cy, z_top + .16)], [.24, .14], 'gold', 10, 1.22)

def sun_star_crest(cx, cy, z0, r_core=.13, r_ray=.38, stem=.24):
    """Radiant 3D golden 8-point celestial star crowning the Mana Temple dome."""
    c0 = Vector((cx, cy, z0))
    h.bar(c0 - Z * .04, c0 + Z * stem, .028, 'gold', 1.15, 6)
    c = c0 + Z * (stem + r_core * .85)
    h.solid(c, (r_core, r_core, r_core), 'gold', lambda d: 1.25 + .22 * d.z)
    for ax in (Vector((1, 0, 0)), Vector((0, 1, 0))):
        for k in range(8):
            ang = TAU * k / 8
            dv = ax * math.cos(ang) + Z * math.sin(ang)
            rl = r_ray if k % 2 == 0 else r_ray * .62
            h.limb([c + dv * (r_core * .60), c + dv * rl], [.038 if k % 2 == 0 else .024, .005], 'gold', 4, 1.35)

def sacred_brazier(x, y):
    """Carved marble pedestal with golden sacred fire bowl glowing warmly in daylight."""
    h.block((x, y, 0), (.48, .48, .14), 'stone', 0, .98)
    h.block((x, y, .14), (.36, .36, .48), 'plaster', 0, 1.02)
    h.block((x, y, .62), (.44, .44, .08), 'gold', 0, 1.16)
    h.limb([(x, y, .70), (x, y, .84), (x, y, .96)], [.14, .24, .28], 'gold', 10, 1.18)
    h.solid((x, y, 1.02), (.17, .17, .22), 'gold', lambda d: 1.48)
    h.solid((x, y, 1.12), (.11, .11, .26), 'cloth', lambda d: 1.45)
    h.solid((x + .06, y - .04, 1.06), (.07, .07, .15), 'gold', lambda d: 1.46)

# =============================================================================
# 1. OCTAGONAL MARBLE SANCTUARY DAIS & STAIRS (ฐานแท่นหินอ่อนแปดเหลี่ยม + บันได)
# =============================================================================
oct_prism(0, 0, 2.42, 0, .20, 'stone', .96)
oct_prism(0, 0, 2.28, .20, .40, 'sand', 1.00)
oct_prism(0, 0, 2.16, .40, .60, 'plaster', 1.04)
# Inlaid turquoise & gold sanctuary floor mosaic circle
disc(h, 0, 0, .615, 1.45, 'roof', .92, 16)
disc(h, 0, 0, .622, 1.18, 'plaster', 1.06, 16)
disc(h, 0, 0, .628, .86, 'gold', 1.16, 16)
disc(h, 0, 0, .634, .74, 'plaster', 1.04, 16)

# Grand marble entrance steps on front (-Y) and right/left sides (+X, -X)
for i in range(4):
    sy = -2.04 - .18 * (i + 1)
    h.block((0, (-2.04 + sy) / 2, 0), (1.76 + .16 * i, .18 * (i + 1) + .16, .58 - .14 * i), 'plaster', 0, 1.04 - .03 * i)
for side in (-1, 1):
    for i in range(3):
        sx = side * (2.06 + .17 * (i + 1))
        h.block(((side * 2.06 + sx) / 2, 0, 0), (.17 * (i + 1) + .14, 1.38 + .14 * i, .54 - .16 * i), 'plaster', 0, 1.02 - .03 * i)

# =============================================================================
# 2. OPEN OCTAGONAL COLONNADE ROTUNDA (8 เสาหินอ่อนขาว-ทอง + ซุ้มโค้งเปิดโล่งรอบทิศ)
# =============================================================================
R_COL = 1.92
Z_FLOOR = 0.60
Z_COL_TOP = 3.04
Z_ENT_TOP = 3.62

# 8 vertices of the octagon (aligned so flat edges face -Y, +X, +Y, -X!)
verts = [Vector((R_COL * math.cos(math.pi / 8 + TAU * k / 8), R_COL * math.sin(math.pi / 8 + TAU * k / 8), 0)) for k in range(8)]
for v in verts:
    fluted_column(v.x, v.y, Z_FLOOR, Z_COL_TOP)

# 8 open semicircular marble & gold arches connecting every pair of adjacent columns!
for k in range(8):
    p0 = verts[k]
    p1 = verts[(k + 1) % 8]
    edge = p1 - p0
    L = edge.length
    d = edge.normalized()
    # Outward normal points away from (0,0); Side.n = (d.y, -d.x) -> make sure Side runs clockwise so n points OUT!
    # Since verts go CCW (angle increasing), p1 -> p0 goes CW so Side.n points OUTWARD!
    w = Side((p1.x, p1.y), (-d.x, -d.y), L, Z_FLOOR)
    open_colonnade_arch(w, .18, L - .18, 1.66, Z_COL_TOP - Z_FLOOR, .26)

# Octagonal marble entablature frieze + golden cornice bands + inner ceiling
oct_prism(0, 0, R_COL + .14, Z_COL_TOP, Z_COL_TOP + .14, 'gold', 1.16)
oct_prism(0, 0, R_COL + .10, Z_COL_TOP + .14, Z_ENT_TOP - .14, 'plaster', 1.02)
oct_prism(0, 0, R_COL + .22, Z_ENT_TOP - .14, Z_ENT_TOP, 'sand', 1.06)
oct_prism(0, 0, R_COL + .18, Z_ENT_TOP, Z_ENT_TOP + .08, 'gold', 1.18)

# Classical golden triangular pediment relief on the front (-Y) entablature face
h.face([Vector((-.72, -R_COL - .05, Z_COL_TOP + .18)), Vector((.72, -R_COL - .05, Z_COL_TOP + .18)),
        Vector((0, -R_COL - .05, Z_ENT_TOP + .32))], 'plaster', 1.04, Vector((0, -1, 0)))
h.bar((-.78, -R_COL - .07, Z_COL_TOP + .18), (0, -R_COL - .07, Z_ENT_TOP + .36), .045, 'gold', 1.20, 5)
h.bar((.78, -R_COL - .07, Z_COL_TOP + .18), (0, -R_COL - .07, Z_ENT_TOP + .36), .045, 'gold', 1.20, 5)
h.bar((-.78, -R_COL - .07, Z_COL_TOP + .18), (.78, -R_COL - .07, Z_COL_TOP + .18), .040, 'gold', 1.18, 5)
h.solid((0, -R_COL - .08, Z_COL_TOP + .44), (.09, .04, .09), 'gold', lambda d: 1.25)

# 8 gilded corner spire finials standing on all 8 parapet corners!
for v in verts:
    fx, fy = v.x * 1.04, v.y * 1.04
    h.block((fx, fy, Z_ENT_TOP + .06), (.22, .22, .18), 'plaster', 0, 1.02)
    h.limb([(fx, fy, Z_ENT_TOP + .24), (fx, fy, Z_ENT_TOP + .62)], [.09, .012], 'gold', 6, 1.22)
    h.solid((fx, fy, Z_ENT_TOP + .64), .035, 'gold', lambda d: 1.28)

# =============================================================================
# 3. GRAND TURQUOISE RIBBED DOME + RADIANT GOLDEN STAR FINIAL
# =============================================================================
oct_prism(0, 0, 1.66, Z_ENT_TOP + .06, Z_ENT_TOP + .24, 'plaster', 1.02)
ribbed_dome(0, 0, 1.58, Z_ENT_TOP + .22, 5.72, 16, 6)
sun_star_crest(0, 0, 5.78, .14, .40, .28)

# =============================================================================
# 4. GLOWING MANA CRYSTAL ALTAR CENTERPIECE (แท่นคริสตัลมานาเรืองแสงกลางโถง)
# =============================================================================
# Stepped white marble & gold altar pedestal
h.block((0, 0, Z_FLOOR), (.98, .98, .14), 'stone', math.pi / 4, .96)
h.block((0, 0, Z_FLOOR + .14), (.74, .74, .42), 'plaster', 0, 1.00)
h.block((0, 0, Z_FLOOR + .56), (.84, .84, .09), 'gold', 0, 1.18)

# Levitating glowing faceted Mana Crystal ('magic' — vivid cyan-blue centerpiece!)
CZ_BOT, CZ_MID, CZ_TOP = 1.36, 1.98, 2.62
R_CR = 0.36
c_pts = [Vector((R_CR * math.cos(TAU * k / 6), R_CR * math.sin(TAU * k / 6), CZ_MID)) for k in range(6)]
bot_p, top_p = Vector((0, 0, CZ_BOT)), Vector((0, 0, CZ_TOP))
for k in range(6):
    p0, p1 = c_pts[k], c_pts[(k + 1) % 6]
    n_up = (p1 - p0).cross(top_p - p0).normalized()
    n_dn = (p0 - p1).cross(bot_p - p1).normalized()
    h.face([p0, p1, top_p], 'magic', .88 + .14 * (k % 2), n_up)
    h.face([p1, p0, bot_p], 'magic', .74 + .12 * (k % 2), n_dn)
# Tilted golden arcane orbit ring around the levitating Mana Crystal!
n_ring = 14
m_tilt = Matrix.Rotation(.35, 3, 'X') @ Matrix.Rotation(.25, 3, 'Y')
ring_pts = [Vector((0, 0, CZ_MID)) + m_tilt @ Vector((.54 * math.cos(TAU * k / n_ring), .54 * math.sin(TAU * k / n_ring), 0))
            for k in range(n_ring + 1)]
h.limb(ring_pts, [.024] * (n_ring + 1), 'gold', 5, 1.28)

# =============================================================================
# 5. SACRED BRAZIERS & WHITE-BLOSSOM MARBLE PLANTERS (ของเล่าเรื่องรอบวิหาร)
# =============================================================================
sacred_brazier(-1.62, -2.32)
sacred_brazier( 1.62, -2.32)

# Carved marble planter boxes with pure white/cream sacred blossoms flanking the side approaches
for sx in (-2.05, 2.05):
    for sy in (-1.45, 1.45):
        h.block((sx, sy, 0), (.66, .38, .26), 'plaster', .45 if sx * sy > 0 else -.45, 1.02)
        h.block((sx, sy, .26), (.72, .44, .05), 'sand', .45 if sx * sy > 0 else -.45, 1.06)
        for i in range(18):
            p = Vector((sx + R.uniform(-.24, .24), sy + R.uniform(-.16, .16), R.uniform(.30, .52)))
            h.dab(p, Vector((R.gauss(0, .4), R.gauss(0, .4), 1)).normalized(), .060, .048,
                  'plaster' if i < 8 else 'leaf', R.uniform(.82, 1.12), Z, None, 6, .25)

h.done()
