# --- h_theater_grand (4 x 4): โรงโอเปร่าหลวง (รุ่นอลังการ Tier 2 — 8x8 หน่วย)
# รูปทรงใหญ่ 4 ก้อน:
#   1) อาคารโอเปร่าโค้ง 12 เหลี่ยม 2 ชั้นกว้างสง่า ชั้นล่างหินทรายหน้าต่างโค้ง ชั้นบนระเบียงซุ้มโค้งไม้ประดับดอกไม้รอบทิศ
#   2) โดมโอเปร่าขนาดใหญ่สีกุหลาบม่วงคาดสันทอง 12 เส้น (ROOF='9a4a5e') พร้อมหอโคมยอดโดมและดาวทอง
#   3) หอคอยโดมเล็กคู่หน้าขนาบซุ้มเวทีใหญ่พร้อมม่านกำมะหยี่สีแดง ตราพิณทองยักษ์ และบันไดปูพรมแดงหลวง
#   4) ลานด้านหน้าพร้อมซุ้มขายตั๋ว/โปสเตอร์ละครคู่ เสาโคมไฟทอง 4 ต้น และม้านั่งไม้
# สัดส่วน: ขนาด 4x4 (อยู่ใน -4.05..+4.05, สูง ~9.6) ใหญ่กว่าโรงละครเล็กและบ้านธรรมดาอย่างชัดเจน

ROOF = '9a4a5e'
SHUTTER = 'c8a450'

h = House('h_theater_grand')

# =============================================================================
# HELPERS
# =============================================================================
def opera_dome(cx, cy, r_base, z0, z_top, segs=16, rings=6):
    hd = z_top - z0
    for j in range(rings):
        t0, t1 = j / rings, (j + 1) / rings
        a0, a1 = (math.pi / 2) * t0, (math.pi / 2) * t1
        r0, r1 = r_base * (math.cos(a0) ** .90), r_base * (math.cos(a1) ** .90)
        zz0, zz1 = z0 + hd * (math.sin(a0) ** .95), z0 + hd * (math.sin(a1) ** .95)
        for k in range(segs):
            th0, th1 = TAU * k / segs, TAU * (k + 1) / segs
            p00 = Vector((cx + r0 * math.cos(th0), cy + r0 * math.sin(th0), zz0))
            p01 = Vector((cx + r0 * math.cos(th1), cy + r0 * math.sin(th1), zz0))
            p11 = Vector((cx + r1 * math.cos(th1), cy + r1 * math.sin(th1), zz1))
            p10 = Vector((cx + r1 * math.cos(th0), cy + r1 * math.sin(th0), zz1))
            tm, am = (th0 + th1) / 2, (a0 + a1) / 2
            n = Vector((math.cos(tm) * math.cos(am), math.sin(tm) * math.cos(am), math.sin(am))).normalized()
            li = (.88 + .16 * t1) * (.94 + .08 * ((k + j) % 2))
            if j == rings - 1:
                h.face([p00, p01, Vector((cx, cy, z_top))], 'roof', li, n)
            else:
                h.quad([p00, p01, p11, p10], 'roof', li, n)
    # 12 gleaming golden meridian ribs arching over the grand opera dome!
    for k in range(12):
        th = TAU * k / 12
        pts = [Vector((cx + (r_base + .04) * (math.cos(math.pi / 2 * j / rings) ** .90) * math.cos(th),
                       cy + (r_base + .04) * (math.cos(math.pi / 2 * j / rings) ** .90) * math.sin(th),
                       z0 + hd * (math.sin(math.pi / 2 * j / rings) ** .95))) for j in range(rings + 1)]
        h.limb(pts, [.048 - .020 * (j / rings) for j in range(rings + 1)], 'gold', 5, 1.22)
    band(h, cx, cy, r_base, z0, .14, .08, 16, 'gold')

def golden_lyre(w, u, v, s=1.45):
    h.solid(w.at(u, v - .20 * s, .09), (.16 * s, .06 * s, .12 * s), 'gold', lambda d: 1.24)
    for sd in (-1, 1):
        pts = [w.at(u + sd * x * s, v + y * s, .10) for x, y in ((.10, -.16), (.26, -.02), (.28, .18), (.18, .32))]
        h.limb(pts, [.036 * s, .034 * s, .030 * s, .026 * s], 'gold', 5, 1.26)
        h.solid(pts[-1], .040 * s, 'gold', lambda d: 1.30)
    h.bar(w.at(u - .22 * s, v + .26 * s, .10), w.at(u + .22 * s, v + .26 * s, .10), .024 * s, 'gold', 1.26, 4)
    for sx in (-.09, -.03, .03, .09):
        h.bar(w.at(u + sx * s, v - .12 * s, .095), w.at(u + sx * s, v + .26 * s, .095), .010 * s, 'plaster', 1.15, 4)

def street_lamp(x, y):
    h.block((x, y, 0), (.28, .28, .14), 'stone', 0, .96)
    h.bar((x, y, .12), (x, y, 1.92), .036, 'iron', .82, 6)
    h.block((x, y, 1.92), (.24, .24, .28), 'gold', 0, 1.48)
    h.solid((x, y, 2.06), (.10, .10, .12), 'cloth', lambda d: 1.44)
    h.block((x, y, 2.20), (.32, .32, .06), 'iron', 0, .82)
    h.solid((x, y, 2.30), .05, 'gold', lambda d: 1.28)

# =============================================================================
# 1. 12-SIDED GRAND OPERA ROTUNDA & ARCHED FLOWER GALLERIES (โถงโค้ง 12 เหลี่ยม)
# =============================================================================
N_SEG = 12
R_OUT = 3.12
Z1, Z2 = 2.05, 3.85
TURN0 = math.pi / N_SEG
verts = [Vector((R_OUT * math.cos(TURN0 + TAU * k / N_SEG), R_OUT * math.sin(TURN0 + TAU * k / N_SEG), 0)) for k in range(N_SEG)]

for k in range(N_SEG):
    p0, p1 = verts[k], verts[(k + 1) % N_SEG]
    d = (p1 - p0).normalized()
    L = (p1 - p0).length
    # CCW p0 -> p1 so Side.n points cleanly OUTWARD!
    wg = Side((p0.x, p0.y), (d.x, d.y), L, 0)
    wu = Side((p0.x, p0.y), (d.x, d.y), L, Z1)
    h.sheet(wg, Z1, 'sand', (.78, .98), 2)
    h.stones(wg, Z1, 'stone', 2, 0, .88)
    h.slab(wg, -.03, L + .03, -.02, .28, 0, .06, 'stone', .94)
    h.slab(wg, -.03, L + .03, Z1 - .12, Z1 + .04, 0, .10, 'gold', 1.12)
    # Upper ornate plaster & gold cornice gallery
    h.sheet(wu, Z2 - Z1, 'plaster', (.86, 1.02), 2)
    h.slab(wu, -.03, L + .03, Z2 - Z1 - .16, Z2 - Z1 + .04, 0, .12, 'sand', 1.06)
    h.slab(wu, -.03, L + .03, Z2 - Z1 - .04, Z2 - Z1 + .08, 0, .15, 'gold', 1.18)
    # Corner pilasters between bays
    h.slab(wu, -.06, .09, 0, Z2 - Z1, 0, .08, 'sand', 1.02)

    ang_mid = TURN0 + TAU * (k + .5) / N_SEG
    nx, ny = math.cos(ang_mid), math.sin(ang_mid)
    if ny > -0.82:   # all non-front bays get arched ground windows & upper flower-box windows!
        # Ground arched window
        u, v, hw, hh = L / 2, .72, .26, .82
        h.slab(wg, u - hw - .08, u + hw + .08, v - .08, v + hh + .08, 0, .06, 'stone', 1.02)
        h.quad([wg.at(u - hw, v, .065), wg.at(u + hw, v, .065), wg.at(u + hw, v + hh, .065), wg.at(u - hw, v + hh, .065)], 'glass', .92, wg.n)
        # Upper opera gallery window + flower box
        h.window(wu, L / 2, .48, .56, .84, False, True, False, 'timber')

# Flat gallery roof deck + central octagonal drum + MASSIVE GRAND OPERA DOME!
disc(h, 0, 0, Z2 + .04, R_OUT + .08, 'roof', .82, N_SEG)
tower(h, 0, 0, 2.52, Z2, 4.78, 12, 'plaster', 0)
band(h, 0, 0, 2.52, 4.66, .14, .10, 12, 'gold')
opera_dome(0, 0, 2.48, 4.78, 8.22, 16, 6)
# Golden Opera Lantern Cupola & Celestial Finial crowning the Grand Dome!
for k in range(8):
    a = TAU * k / 8
    h.bar((.42 * math.cos(a), .42 * math.sin(a), 8.05), (.42 * math.cos(a), .42 * math.sin(a), 8.85), .036, 'gold', 1.22, 4)
h.limb([(0, 0, 8.15), (0, 0, 8.75)], [.28, .26], 'gold', 10, 1.44)
h.spire(0, 0, .46, 8.82, 9.65, 8, .08, 'roof', 0, .14)

# =============================================================================
# 2. TWIN FRONT OPERA TURRETS (หอคอยโดมเล็กคู่หน้าขนาบซุ้มเวที)
# =============================================================================
for sd in (-1, 1):
    tx, ty = sd * 2.15, -2.55
    tower(h, tx, ty, .76, 0, 4.55, 10, 'sand', 2)
    band(h, tx, ty, .76, 2.05, .12, .08, 10, 'gold')
    band(h, tx, ty, .76, 4.44, .14, .10, 10, 'gold')
    opera_dome(tx, ty, .76, 4.56, 5.92, 10, 4)
    h.bar((tx, ty, 5.90), (tx, ty, 6.45), .024, 'gold', 1.24, 5)
    h.solid((tx, ty, 6.48), .06, 'gold', lambda d: 1.30)
    # Hanging crimson-and-gold royal opera banner on each turret!
    h.cloth((tx - .22, ty - .80, 3.85), (tx + .22, ty - .80, 3.85), 1.38, 'cloth', .16, 1.10, (0, -1, .2), 4)
    h.cloth((tx - .08, ty - .81, 3.45), (tx + .08, ty - .81, 3.45), .32, 'gold', 0, 1.24, (0, -1, .2), 2)

# =============================================================================
# 3. GRAND PROSCENIUM ENTRANCE, RED CARPET, VELVET CURTAINS & LYRE CREST
# =============================================================================
FX0, FX1 = -1.42, 1.42
FY0, FY1 = -3.38, -2.35
FG = h.stone_box(FX0, FX1, FY0, FY1, 0, Z1, 'sand', 2, 'stone')
h.door(FG[0], FG[0].L / 2, 1.24, 1.68, 'gold', False, True)
h.slab(FG[0], FG[0].L / 2 - .02, FG[0].L / 2 + .02, .02, 1.62, .035, .052, 'timber', .55)

# Wide Royal Marble Steps + Plush Crimson Red Carpet rolling straight out!
for i in range(3):
    sy0 = FY0 - .22 * (i + 1)
    h.block((0, (FY0 + sy0) / 2, 0), (2.25 + .26 * i, .22 * (i + 1) + .04, .24 - .075 * i), 'plaster', 0, 1.04 - .02 * i)
    h.block((0, (FY0 + sy0) / 2, .245 - .075 * i), (1.18, .22 * (i + 1) + .06, .025), 'cloth', 0, 1.08)

# Grand Upper Proscenium Balcony + Draped Crimson Velvet Curtains + Footlights
h.quad([Vector((FX0 + .16, FY0 + .55, Z1)), Vector((FX1 - .16, FY0 + .55, Z1)),
        Vector((FX1 - .16, FY0 + .55, Z2 + .42)), Vector((FX0 + .16, FY0 + .55, Z2 + .42))],
       'timber', .58, Vector((0, -1, 0)))
for px in (FX0 + .18, FX1 - .18):
    h.block((px, (FY0 + FY1) / 2, Z1), (.36, FY1 - FY0, Z2 - Z1 + .55), 'plaster', 0, 1.02)
    h.block((px, FY0 + .08, Z1), (.40, .20, Z2 - Z1 + .55), 'gold', 0, 1.18)
h.block((0, (FY0 + FY1) / 2 - .10, Z1), (FX1 - FX0 + .16, FY1 - FY0 + .28, .12), 'plaster', 0, 1.02)
h.bar((FX0 + .06, FY0 - .18, Z1 + .62), (FX1 - .06, FY0 - .18, Z1 + .62), .048, 'gold', 1.22, 5)
for i in range(9):
    bx = FX0 + .20 + (FX1 - FX0 - .40) * i / 8
    h.bar((bx, FY0 - .18, Z1 + .10), (bx, FY0 - .18, Z1 + .62), .024, 'gold', 1.15, 4)
for lx in (-.78, -.26, .26, .78):
    h.solid((lx, FY0 - .08, Z1 + .16), (.06, .06, .065), 'gold', lambda d: 1.48)

# Crimson Velvet Curtains parted left & right + top valence
h.cloth((FX0 + .28, FY0 + .08, Z2 + .36), (FX1 - .28, FY0 + .08, Z2 + .36), .48, 'cloth', -.22, 1.08, (0, -1, .2), 5)
for sd in (-1, 1):
    cx0, cx1 = sd * 1.04, sd * .50
    p0, p1 = Vector((cx0, FY0 + .06, Z2 + .34)), Vector((cx1, FY0 + .06, Z2 + .34))
    m0, m1 = Vector((cx0, FY0 + .05, Z1 + .76)), Vector((sd * .78, FY0 + .05, Z1 + .76))
    b0, b1 = Vector((cx0, FY0 + .07, Z1 + .12)), Vector((sd * .68, FY0 + .07, Z1 + .12))
    h.quad([p0, p1, m1, m0] if sd < 0 else [p1, p0, m0, m1], 'cloth', 1.05, Vector((0, -1, 0)))
    h.quad([m0, m1, b1, b0] if sd < 0 else [m1, m0, b0, b1], 'cloth', .94, Vector((0, -1, 0)))
    h.bar(m0 - Vector((0, .03, 0)), m1 - Vector((0, .03, 0)), .034, 'gold', 1.24, 4)

# Ornate Gilded Front Pediment crowned with Giant Golden Musical Lyre Crest!
h.gable(FX0 - .06, FX1 + .06, FY0 - .06, -1.65, Z2 + .46, 6.28, 'y', .18, .16, .02, 'roof', 'sand', (1, 1), 'gold')
golden_lyre(h.gables[0], h.gables[0].L / 2, .72, 1.45)
h.solid((0, FY0 - .08, 6.40), .09, 'gold', lambda d: 1.30)

# =============================================================================
# 4. ROYAL STREET LAMPS & PLAYBILL KIOSKS (เสาโคมไฟทอง 4 ต้นและซุ้มโปสเตอร์)
# =============================================================================
for lx, ly in ((-1.75, -3.72), (1.75, -3.72), (-3.15, -1.85), (3.15, -1.85)):
    street_lamp(lx, ly)
for sx in (-3.25, 3.25):
    h.shrub(sx, 1.85, .30, 14, 'bloom')
h.shrub(0, 3.45, .32, 16, 'gold')

h.done()
