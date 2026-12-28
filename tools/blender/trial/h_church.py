# --- h_church (3 x 3): โบสถ์ใหญ่สไตล์แฟนตาซีต่างโลก (ตามแบบ G016 บนซ้าย)
# รูปทรงใหญ่ 3 ก้อน:
#   1) โถงมหาวิหารหินปูนครีมรูปกากบาท (มีปีกข้าง Transept ยื่นซ้าย-ขวา) หลังคาจั่วหินชนวนฟ้าหม่นชัน
#   2) หอแหลมคู่ด้านหน้าซ้าย-ขวา (Twin Spires) พร้อมยอดมุมเล็กและยอดดาวทอง 8 แฉก (ไม่ใช้ไม้กางเขน)
#   3) ซุ้มประตูหน้าจั่วโค้งโกธิกตรงกลางพร้อมบันไดหิน 3 ขั้น และหน้าต่างกุหลาบกระจกสีขนาดใหญ่เหนือประตู
# สัดส่วนผนังต่อหลังคา: โถงหลักผนังสูง 2.95 หลังคาถึง 4.95; หอคู่สูง 5.45 ยอดแหลมถึง 8.45 + ดาวทอง (~9.15)
# จุดเด่นที่จำได้จากไกล: เงาร่างหอแหลมคู่สมมาตร + ดาวทองคู่ + หน้าต่างกุหลาบยักษ์ตรงกลาง + หลังคาฟ้าหม่น
# ของเล็กเล่าเรื่อง: กระถางหินไม้พุ่มคู่หน้าบันได, โคมไฟติดผนังอุ่นหน้าซุ้มประตู, เถาวัลย์และพุ่มไม้ด้านหลัง

ROOF = '54728a'
SHUTTER = '7e628c'

h = House('h_church')

# =============================================================================
# HELPERS
# =============================================================================
def star_finial(cx, cy, z0, r_core=.09, r_ray=.26, stem=.24):
    """3D golden 8-point celestial star crest (replaces crosses for fantasy world)."""
    c0 = Vector((cx, cy, z0))
    h.bar(c0 - Z * .05, c0 + Z * stem, .020, 'iron', .85, 5)
    c = c0 + Z * (stem + r_core * .85)
    h.solid(c, (r_core, r_core, r_core), 'gold', lambda d: 1.22 + .22 * d.z)
    for ax in (Vector((1, 0, 0)), Vector((0, 1, 0))):
        for k in range(8):
            ang = TAU * k / 8
            dv = ax * math.cos(ang) + Z * math.sin(ang)
            rl = r_ray if k % 2 == 0 else r_ray * .62
            h.limb([c + dv * (r_core * .60), c + dv * rl], [.028 if k % 2 == 0 else .018, .005], 'gold', 4, 1.32)

def gothic_spire(cx, cy, r, z0, z1, flare=.12):
    """Slender 4-sided cathedral spire with stone hip ribs."""
    turn = math.pi / 4
    c = Vector((cx, cy, 0))
    R0 = (r + .06) / math.cos(math.pi / 4)
    for k in range(4):
        a, b = turn + TAU * k / 4, turn + TAU * (k + 1) / 4
        A, B = Vector((math.cos(a), math.sin(a), 0)), Vector((math.cos(b), math.sin(b), 0))
        out = (A + B).normalized()
        def point(u, v, l=0, A=A, B=B, out=out):
            q = (1 - v) + flare * (1 - v) ** 3
            return c + A.lerp(B, u) * R0 * q + Z * (z0 + (z1 - z0) * v) + out * l
        h.tiles(point, (B - A).length * R0 * .8, z1 - z0, 'roof', .26, .28, .03, .032)
        h.quad([point(0, .01, -.005), point(1, .01, -.005), point(1, 1, -.005), point(0, 1, -.005)],
               'roof', .66, out + Z * .4, .5)
        pts = [c + A * R0 * ((1 - t) + flare * (1 - t) ** 3) + Z * (z0 + (z1 - z0) * t) for t in (0.0, .35, .70, 1.0)]
        h.limb(pts, [.030, .025, .020, .016], 'sand', 4, .98)
    h.face([c + Vector((math.cos(turn + TAU * k / 4), math.sin(turn + TAU * k / 4), 0)) * R0 * .99 + Z * (z0 - .01)
            for k in range(4)], 'timber', .4, -Z)

def mini_pinnacle(cx, cy, z0, h_tip=.56, w=.18):
    h.block((cx, cy, z0), (w, w, .22), 'plaster', 0, .98)
    zb = z0 + .22
    hw = w * .44
    pts = [Vector((cx - hw, cy - hw, zb)), Vector((cx + hw, cy - hw, zb)),
           Vector((cx + hw, cy + hw, zb)), Vector((cx - hw, cy + hw, zb))]
    apex = Vector((cx, cy, zb + h_tip))
    for i in range(4):
        p0, p1 = pts[i], pts[(i + 1) % 4]
        h.face([p0, p1, apex], 'sand', .96 + .05 * (i % 2), (p1 - p0).cross(apex - p0).normalized())
    h.solid(apex + Z * .03, .028, 'gold', lambda d: 1.25)

def pointed_pts(u, v_s, hw, ah, steps=4):
    pts = []
    for i in range(steps + 1):
        ang = (math.pi / 2) * (i / steps)
        pts.append((u + hw * math.cos(ang) ** 1.15, v_s + ah * math.sin(ang) ** 0.88))
    for i in range(1, steps + 1):
        ang = (math.pi / 2) * (1 - i / steps)
        pts.append((u - hw * math.cos(ang) ** 1.15, v_s + ah * math.sin(ang) ** 0.88))
    return pts

def cathedral_lancet(w, u, v, width=.48, height=1.55, mullions=True):
    """Pointed Gothic limestone stained-glass lancet."""
    hw = width / 2
    ah = min(width * .68, height * .32)
    vs = v + height - ah
    a = w.at
    inner = pointed_pts(u, vs, hw, ah, 3)
    outer = pointed_pts(u, vs, hw + .08, ah + .09, 3)
    h.slab(w, u - hw - .10, u + hw + .10, v - .09, v, 0, .10, 'stone', 1.04)
    h.slab(w, u - hw - .08, u - hw, v, vs, 0, .06, 'stone', .96)
    h.slab(w, u + hw, u + hw + .08, v, vs, 0, .06, 'stone', .96)
    for (x0, y0), (x1, y1), (ox0, oy0), (ox1, oy1) in zip(inner, inner[1:], outer, outer[1:]):
        h.quad([a(x0, y0, .06), a(x1, y1, .06), a(ox1, oy1, .06), a(ox0, oy0, .06)], 'stone', R.uniform(.92, 1.06), w.n)
    poly = [a(u - hw, v, .035), a(u + hw, v, .035)] + [a(px, py, .035) for px, py in inner]
    h.face(poly, 'glass', .94, w.n, R.random())
    # Stained glass celestial blue/gold/violet diamond accents
    ph = vs - v
    for idx, (col, li) in enumerate((('roof', 1.12), ('shutter', .96), ('gold', 1.08))):
        yv0 = v + ph * (.08 + idx * .30)
        yv1 = yv0 + ph * .22
        ym = (yv0 + yv1) / 2
        dx = hw * .56
        h.face([a(u, yv0, .041), a(u + dx, ym, .041), a(u, yv1, .041), a(u - dx, ym, .041)], col, li, w.n, R.random())
    cy = vs + ah * .38
    rm = min(hw * .42, ah * .32)
    h.face([a(u + rm * math.cos(TAU * k / 6), cy + rm * math.sin(TAU * k / 6), .042) for k in range(6)], 'gold', 1.15, w.n, .5)
    if mullions:
        h.slab(w, u - .016, u + .016, v, vs + ah * .10, .045, .060, 'stone', .98)
        for frac in (.36, .70):
            tv = v + ph * frac
            h.slab(w, u - hw, u + hw, tv - .013, tv + .013, .045, .058, 'iron', .72)

def grand_rose(w, u, v, r=.62, spokes=12):
    """Grand cathedral stained-glass rose window with golden & stone spokes."""
    c = w.at(u, v, .04)
    n = 16 if spokes >= 10 else 10
    h.face([c + w.d * (r + .09) * math.cos(TAU * k / n) + Z * (r + .09) * math.sin(TAU * k / n) for k in range(n)],
           'stone', 1.05, w.n)
    h.face([c + w.n * .014 + w.d * r * math.cos(TAU * k / n) + Z * r * math.sin(TAU * k / n) for k in range(n)],
           'glass', .96, w.n)
    for k in range(spokes):
        a0, a1 = TAU * k / spokes + .06, TAU * (k + 1) / spokes - .06
        am = (a0 + a1) / 2
        col = ('gold', 'roof', 'shutter')[k % 3]
        p0 = c + w.n * .022 + (w.d * math.cos(a0) + Z * math.sin(a0)) * (r * .34)
        p1 = c + w.n * .022 + (w.d * math.cos(am) + Z * math.sin(am)) * (r * .86)
        p2 = c + w.n * .022 + (w.d * math.cos(a1) + Z * math.sin(a1)) * (r * .34)
        h.face([p0, p1, p2], col, 1.08, w.n)
    for k in range(spokes):
        ang = TAU * k / spokes
        h.bar(c + w.n * .028 + (w.d * math.cos(ang) + Z * math.sin(ang)) * (r * .22),
              c + w.n * .028 + (w.d * math.cos(ang) + Z * math.sin(ang)) * r, .016, 'stone', 1.0, 4)
    h.face([c + w.n * .036 + (w.d * math.cos(TAU * k / 8) + Z * math.sin(TAU * k / 8)) * (r * .24) for k in range(8)],
           'gold', 1.24, w.n)

def buttress(w, u, h_top=2.75, width=.24, depth=.30):
    hw = width / 2
    h.slab(w, u - hw - .02, u + hw + .02, -.02, .45, 0, depth + .04, 'stone', .94)
    h.slab(w, u - hw, u + hw, .45, h_top * .62, 0, depth, 'plaster', .96)
    h.slab(w, u - hw * .86, u + hw * .86, h_top * .62, h_top, 0, depth * .62, 'plaster', .98)
    h.slab(w, u - hw * .95, u + hw * .95, h_top * .60, h_top * .66, 0, depth + .02, 'stone', 1.06)
    h.slab(w, u - hw * .92, u + hw * .92, h_top - .06, h_top + .04, 0, depth * .66, 'stone', 1.08)

def warm_lamp(w, u, v):
    h.bar(w.at(u, v, 0), w.at(u, v, .20), .016, 'iron', .85, 4)
    c = w.at(u, v - .10, .20)
    h.block(c - Z * .06, (.10, .10, .13), 'gold', 0, 1.46)
    h.solid(c + Z * .01, (.045, .045, .055), 'cloth', lambda d: 1.42)
    h.block(c + Z * .07, (.14, .14, .03), 'iron', 0, .82)

# =============================================================================
# 1. CRUCIFORM LIMESTONE NAVE & TRANSEPT (โถงโบสถ์หินปูนครีมรูปกากบาท)
# =============================================================================
# Main nave (along Y)
NZ1, NRIDGE = 3.00, 4.98
NAVE = h.stone_box(-1.35, 1.35, -1.60, 2.30, 0, NZ1, 'plaster', 2, 'sand')
for w in NAVE:
    h.slab(w, -.04, w.L + .04, -.02, .28, 0, .06, 'stone', .94)
    h.slab(w, -.05, w.L + .05, NZ1 - .14, NZ1 + .02, 0, .08, 'stone', 1.06)
h.gable(-1.35, 1.35, -1.60, 2.30, NZ1, NRIDGE, 'y', .18, .12, .04, 'roof', 'plaster', (1, 1), 'stone')

# Transept cross-wings (projecting left & right along X at Y = 0.25..1.65)
TR = h.stone_box(-2.08, 2.08, 0.25, 1.65, 0, NZ1 - .06, 'plaster', 2, 'sand')
for w in (TR[1], TR[3]):
    h.slab(w, -.04, w.L + .04, -.02, .28, 0, .06, 'stone', .94)
h.gable(-2.08, 2.08, 0.25, 1.65, NZ1 - .06, NRIDGE - .20, 'x', .16, .12, .03, 'roof', 'plaster', (1, 1), 'stone')

# Lower side aisle bays along front-side of nave (left & right, Y = -0.80..0.25)
for side, sx0, sx1 in ((-1, -1.78, -1.30), (1, 1.30, 1.78)):
    AS = h.stone_box(sx0, sx1, -0.82, 0.30, 0, 1.92, 'plaster', 1, None)
    w_out = AS[3] if side < 0 else AS[1]
    h.shed(NAVE[3] if side < 0 else NAVE[1],
           2.00 if side < 0 else 0.78, 3.12 if side < 0 else 1.90,
           1.88, 2.38, .54, 'roof', False)
    cathedral_lancet(w_out, w_out.L / 2, .48, .40, 1.15, False)

# Grand Rose Window on front center gable (above portal!)
grand_rose(h.gables[0], NAVE[0].L / 2, .56, .62, 10)
# Golden star crest on front nave gable, back apse gable, and both transept gables
star_finial(0, -1.64, NRIDGE + .04, .06, .18, .16)
star_finial(0, 2.34, NRIDGE + .04, .06, .18, .16)
for sx in (-2.12, 2.12):
    star_finial(sx, 0.95, NRIDGE - .16, .055, .15, .14)

# Transept grand stained-glass windows + buttresses
for w_tr in (TR[1], TR[3]):
    cathedral_lancet(w_tr, w_tr.L / 2, .56, .76, 1.95, True)
    buttress(w_tr, .10, 2.72, .22, .26)
    buttress(w_tr, w_tr.L - .10, 2.72, .22, .26)
# Transept upper gable mini oculus
for g_tr in (h.gables[2], h.gables[3]):
    grand_rose(g_tr, g_tr.L / 2, .48, .24, 6)

# Back chancel apse wall (NAVE[2]) with grand triple lancet + rose oculus + corner buttresses
cathedral_lancet(NAVE[2], NAVE[2].L / 2, .56, .74, 1.98, True)
cathedral_lancet(NAVE[2], .52, .68, .36, 1.50, False)
cathedral_lancet(NAVE[2], NAVE[2].L - .52, .68, .36, 1.50, False)
grand_rose(h.gables[1], NAVE[2].L / 2, .56, .36, 8)
buttress(NAVE[2], .14, 2.82, .24, .30)
buttress(NAVE[2], NAVE[2].L - .14, 2.82, .24, .30)

# =============================================================================
# 2. TWIN FRONT BELL SPIRES (หอแหลมคู่สมมาตรด้านหน้าซ้าย-ขวา)
# =============================================================================
for side in (-1, 1):
    tx0 = -1.94 if side < 0 else 0.92
    tx1 = -0.92 if side < 0 else 1.94
    ty0, ty1 = -1.86, -0.84
    tcx, tcy = (tx0 + tx1) / 2, (ty0 + ty1) / 2
    TW = h.stone_box(tx0, tx1, ty0, ty1, 0, 5.42, 'plaster', 2, None)
    for w in TW:
        h.slab(w, -.05, w.L + .05, -.02, .30, 0, .06, 'stone', .94)
        h.slab(w, -.06, w.L + .06, 2.38, 2.50, 0, .08, 'stone', 1.05)
        h.slab(w, -.07, w.L + .07, 3.88, 4.00, 0, .09, 'stone', 1.05)
        h.slab(w, -.09, w.L + .09, 5.26, 5.44, 0, .11, 'stone', 1.07)
    # Corner buttresses on outer edges of twin towers
    buttress(TW[0], .12 if side < 0 else TW[0].L - .12, 3.82, .20, .24)
    w_outer = TW[3] if side < 0 else TW[1]
    buttress(w_outer, .12, 3.82, .20, .24)
    # Tall arched tower lancets on front, outer, and upper belfry back
    for wf in (TW[0], w_outer):
        cathedral_lancet(wf, wf.L / 2, .72, .30, 1.18, False)
        cathedral_lancet(wf, wf.L / 2, 2.68, .30, 1.00, False)
        cathedral_lancet(wf, wf.L / 2, 4.16, .32, .92, False)
    h.slit(TW[2], TW[2].L / 2, 4.24, .22, .76, 'stone')
    # 4 mini corner pinnacles + slender slate-blue spire + radiant golden 8-point star!
    for px in (tx0 + .08, tx1 - .08):
        for py in (ty0 + .08, ty1 - .08):
            mini_pinnacle(px, py, 5.44, .56, .18)
    gothic_spire(tcx, tcy, .42, 5.42, 8.38, .12)
    star_finial(tcx, tcy, 8.38, .095, .28, .24)

# =============================================================================
# 3. FRONT GOTHIC GABLED PORTAL & STEPS (ซุ้มประตูโกธิกตรงกลาง + บันไดหิน 3 ขั้น)
# =============================================================================
PX0, PX1 = -0.82, 0.82
PY0, PY1 = -2.26, -1.55
PZ1, PRIDGE = 2.02, 2.92
PORCH = h.stone_box(PX0, PX1, PY0, PY1, 0, PZ1, 'plaster', 1, None)
h.gable(PX0, PX1, PY0, PY1, PZ1, PRIDGE, 'y', .12, .10, .02, 'roof', 'plaster', (1, 0), 'stone')
h.solid((0, PY0 - .02, PRIDGE + .12), .055, 'gold', lambda d: 1.25)

h.door(PORCH[0], (PX1 - PX0) / 2, .92, 1.56, 'stone', False, True)
h.slab(PORCH[0], (PX1 - PX0) / 2 - .015, (PX1 - PX0) / 2 + .015, .02, 1.52, .032, .048, 'timber', .55)
warm_lamp(PORCH[0], .18, 1.44)
warm_lamp(PORCH[0], (PX1 - PX0) - .18, 1.44)

for i in range(3):
    sy0 = PY0 - .19 * (i + 1)
    sw = (PX1 - PX0) + .16 + .16 * i
    h.block((0, (PY0 + sy0) / 2, 0), (sw, .19 * (i + 1) + .04, .24 - .075 * i), 'stone', 0, 1.04 - .03 * i)

# =============================================================================
# 4. STORYTELLING PROPS & GREENERY
# =============================================================================
# Twin carved limestone planters flanking the front entrance steps (greenery raised cleanly on top!)
for lx in (-1.38, 1.38):
    ly = -2.24
    h.block((lx, ly, 0), (.36, .36, .28), 'stone', .10, .98)
    h.block((lx, ly, .28), (.42, .42, .06), 'sand', .10, 1.05)
    h.solid((lx, ly, .46), (.19, .19, .24), 'leaf', lambda d: .65 + .35 * d.z)
    for k in range(18):
        d = Vector((R.gauss(0, 1), R.gauss(0, 1), abs(R.gauss(0, .9)))).normalized()
        p = Vector((lx, ly, .36)) + Vector((d.x * .22, d.y * .22, d.z * .34))
        h.dab(p, d + Z * .3, .055, .045, 'plaster' if k < 6 else 'leaf', .65 + .4 * d.z, d + Z * .4, None, 6, .25)

# Subtle ivy & soft shrubs on rear corners
h.ivy(NAVE[2], .28, 2.35, .35, 3, .070)
h.ivy(TR[1], .20, 2.20, .30, 3, .070)
h.shrub(-2.22, 1.85, .22, 10, 'plaster')
h.shrub( 2.22, 1.85, .22, 10, 'plaster')

h.done()
