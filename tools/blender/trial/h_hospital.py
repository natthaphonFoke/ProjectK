# --- h_hospital (3 x 3): โรงพยาบาล / เรือนเยียวยาสมุนไพรและเวทมนตร์ (ตามแบบ G016 บนขวา)
# รูปทรงใหญ่ 3 ก้อน:
#   1) เรือนหมอผังตัว L สองชั้น (ชั้นล่างหิน ชั้นบนโครงไม้ปูนครีมยื่น หลังคาเขียวใบเสจ/เทอร์ควอยซ์ชัน + หน้าต่างหลังคา 2 บาน + ปล่องหิน)
#   2) เรือนกระจกปลูกสมุนไพรด้านขวาหน้า (ฐานหินเตี้ย โครงกรอบเขียว-ไม้ กระจกใสเห็นกระถางสมุนไพรและดอกไม้ข้างใน)
#   3) ระเบียงไม้พักฟื้นด้านหน้าซ้ายเหนือประตูโค้ง + ป้ายแขวนตราใบไม้-ดาวเยียวยา
# สัดส่วนผนังต่อหลังคา: ชั้นล่าง 1.92, ชั้นบน 1.46 (รวม 3.38), หลังคาเขียวเทอร์ควอยซ์ชันถึง 5.85, ปล่องถึง 6.45
# จุดเด่นที่จำได้จากไกล: หลังคาเขียวเทอร์ควอยซ์หม่น + เรือนกระจกสมุนไพรด้านข้าง + ระเบียงไม้พักฟื้น + ป้ายร้านหมอและชั้นขวดยาหน้าเรือน
# ของเล็กเล่าเรื่อง: ชั้นวางขวดยาฮีล (มีขวดยาเรืองแสง 1 จุด), กระบะสมุนไพรหน้าเรือน, กระถางต้นไม้คู่หน้าประตู, กุหลาบเลื้อย, โคมไฟอุ่น

ROOF = '4e7a6d'
SHUTTER = '9c6652'

h = House('h_hospital')

# =============================================================================
# HELPERS
# =============================================================================
def warm_lamp(w, u, v):
    h.bar(w.at(u, v, 0), w.at(u, v, .20), .016, 'iron', .85, 4)
    c = w.at(u, v - .10, .20)
    h.block(c - Z * .06, (.10, .10, .13), 'gold', 0, 1.46)
    h.solid(c + Z * .01, (.045, .045, .055), 'cloth', lambda d: 1.42)
    h.block(c + Z * .07, (.14, .14, .03), 'iron', 0, .82)

def arched_win(w, u, v, width=.42, height=.68):
    hw = width / 2
    vs = v + height - hw
    n = 6
    ring = [(math.cos(math.pi * i / n), math.sin(math.pi * i / n)) for i in range(n + 1)]
    a = w.at
    h.slab(w, u - hw - .09, u + hw + .09, v - .08, v, 0, .09, 'stone', 1.04)
    h.slab(w, u - hw - .07, u - hw, v, vs, 0, .05, 'stone', .95)
    h.slab(w, u + hw, u + hw + .07, v, vs, 0, .05, 'stone', .95)
    for (c0, s0), (c1, s1) in zip(ring, ring[1:]):
        h.quad([a(u + c0 * hw, vs + s0 * hw, .05), a(u + c1 * hw, vs + s1 * hw, .05),
                a(u + c1 * (hw + .07), vs + s1 * (hw + .07), .05),
                a(u + c0 * (hw + .07), vs + s0 * (hw + .07), .05)], 'stone', R.uniform(.92, 1.05), w.n)
    poly = [a(u - hw, v, .032), a(u + hw, v, .032)] + [a(u + c * hw, vs + s * hw, .032) for c, s in ring]
    h.face(poly, 'glass', .92, w.n, R.random())
    h.slab(w, u - .015, u + .015, v, v + height - .02, .035, .050, 'plaster', .92)
    h.slab(w, u - hw, u + hw, v + height * .46 - .014, v + height * .46 + .014, .035, .050, 'plaster', .92)

def side_dormer(x0, x1, y, z, a=.62, hw=.50, face_dir=1):
    lo, hi = min(x0, x1), max(x0, x1)
    W = h.sides(lo, hi, y - a / 2, y + a / 2, z)
    k = 1 if face_dir > 0 else 3
    for w in W:
        h.sheet(w, hw, 'plaster', (.90, 1.0), 1)
    f = W[k]
    for u in (.04, a - .04):
        h.beam(f, (u, 0), (u, hw), .07, .03)
    h.window(f, a / 2, .10, .28, hw - .16, False)
    h.gable(lo, hi, y - a / 2, y + a / 2, z + hw, z + hw + a * .54, 'x', .10, .09, 0,
            'roof', 'plaster', (k == 3, k == 1))

def herb_pot(x, y, z=0, r=.17, col='bloom'):
    h.limb([(x, y, z), (x, y, z + .24)], [r * .78, r], 'shutter', 8, .92)
    h.limb([(x, y, z + .22), (x, y, z + .27)], [r * 1.06, r * 1.04], 'shutter', 8, 1.04)
    for i in range(18):
        d = Vector((R.gauss(0, 1), R.gauss(0, 1), abs(R.gauss(0, .9)))).normalized()
        p = Vector((x, y, z + .26)) + Vector((d.x * r * 1.15, d.y * r * 1.15, d.z * r * 1.25))
        h.dab(p, d + Z * .3, .052, .042, col if i < 6 else 'leaf', .65 + .4 * d.z, d + Z * .4, None, 6, .25)

# =============================================================================
# 1. L-SHAPED GROUND & UPPER SANCTUARY (เรือนหมอผังตัว L 2 ชั้น)
# =============================================================================
GZ1 = 1.92
UZ0, UZ1 = 1.92, 3.38

# Ground stone L-wings: Back-right main block + Front-left projecting block
GM = h.stone_box(-2.22, 1.85, -0.40, 1.86, 0, GZ1, 'sand', 5, 'stone')
GL = h.stone_box(-2.22, -0.35, -1.78, -0.39, 0, GZ1, 'sand', 5, 'stone')
for w in (GM[0], GM[1], GM[2], GM[3], GL[0], GL[1], GL[3]):
    h.slab(w, -.03, w.L + .03, -.02, .24, 0, .05, 'stone', .90)

# Upper overhanging half-timbered L-wings (clean non-overlapping join at Y = -0.50!)
WM = h.timber_box(-2.34, 1.96, -0.50, 1.98, UZ0, UZ1, .82, .46)
WL = h.timber_box(-2.34, -0.25, -1.90, -0.49, UZ0, UZ1, .82, .46)
for w in (WM[0], WM[1], WM[2], WM[3], WL[0], WL[1], WL[3]):
    h.slab(w, -.03, w.L + .03, -.04, .08, 0, .05, 'timber', .88)

# Steep muted sage-turquoise L-shaped roofs
MRIDGE, LRIDGE = 5.75, 5.55
h.gable(-2.34, 1.96, -0.50, 1.98, UZ1, MRIDGE, 'x', .26, .22, .06, 'roof', 'timber', (1, 1), 'timber')
h.gable(-2.34, -0.25, -1.90, 0.74, UZ1, LRIDGE, 'y', .24, .22, .05, 'roof', 'timber', (1, 0), 'timber')

# 2 front valley dormers + 1 back dormer + stone hearth chimney
h.dormer(0.82, -0.34, 0.62, 3.92, .62, .50, False)
side_dormer(-1.12, -0.26, -1.06, 3.92, .60, .48, 1)
h.dormer(0.10, 1.82, 0.85, 3.96, .62, .50, False)
h.chimney(1.32, 1.25, 4.10, 6.28, .40, 'sand')

# Ground-floor entrance door (front-left) + arched windows
h.door(GL[0], GL[0].L / 2, .80, 1.44, 'stone', True, True)
warm_lamp(GL[0], GL[0].L - .24, 1.38)
arched_win(GL[1], GL[1].L / 2, .66, .42, .66)
arched_win(GM[0], 2.52, .66, .42, .68)
arched_win(GM[0], 3.38, .66, .42, .68)
for u in (.72, 1.65):
    arched_win(GM[3], u, .66, .42, .66)
arched_win(GL[3], GL[3].L / 2, .66, .42, .66)
for u in (.75, 2.02, 3.30):
    arched_win(GM[2], u, .66, .44, .68)
arched_win(GM[1], 1.55, .66, .42, .66)

# Upper-floor windows with flower boxes & recovery balcony door
h.door(WL[0], WL[0].L / 2, .68, 1.24, 'timber', False, False, 'door')
h.window(WL[1], WL[1].L / 2, .48, .46, .62, False, True)
for u in (2.68, 3.55):
    h.window(WM[0], u, .48, .48, .62, False, True)
for u in (.72, 1.78):
    h.window(WM[3], u, .48, .46, .60, True, True)
h.window(WL[3], WL[3].L / 2, .48, .44, .60, True, True)
for u in (.75, 1.95, 3.15):
    h.window(WM[2], u, .48, .46, .62, True, True)
h.window(WM[1], 1.65, .48, .46, .62, True, True)
# Attic gable windows
h.window(h.gables[2], h.gables[2].L / 2, .32, .40, .54, False, True)
h.window(h.gables[1], h.gables[1].L / 2, .32, .40, .54, False, True)

# =============================================================================
# 2. SUNLIT RECOVERY BALCONY & HEALER'S SIGN (ระเบียงพักฟื้นและป้ายร้านหมอ)
# =============================================================================
BX0, BX1 = -2.32, -0.32
BY0, BY1 = -2.48, -1.88
BZ = UZ0
# Balcony floor planks + 4 diagonal timber corbels cleanly straddling ground door
h.block(((BX0 + BX1) / 2, (BY0 + BY1) / 2, BZ - .06), (BX1 - BX0, BY1 - BY0 + .06, .08), 'plank', 0, .94)
for bx in (BX0 + .10, BX0 + .55, BX1 - .55, BX1 - .10):
    h.bar((bx, BY1 + .02, BZ - .54), (bx, BY0 + .06, BZ - .04), .042, 'timber', .86)
# Balcony balustrade posts & rails
for bx in (BX0 + .05, (BX0 + BX1) / 2, BX1 - .05):
    h.bar((bx, BY0 + .05, BZ), (bx, BY0 + .05, BZ + .76), .045, 'timber', .90)
for bx in (BX0 + .05, BX1 - .05):
    h.bar((bx, BY1, BZ + .72), (bx, BY0 + .05, BZ + .72), .040, 'timber', .92)
    h.bar((bx, BY1, BZ + .12), (bx, BY0 + .05, BZ + .12), .030, 'timber', .88)
    for f in (.35, .68):
        py = BY0 + (BY1 - BY0) * f
        h.bar((bx, py, BZ + .12), (bx, py, BZ + .72), .022, 'timber', .88)
h.bar((BX0 + .04, BY0 + .05, BZ + .72), (BX1 - .04, BY0 + .05, BZ + .72), .044, 'timber', .95)
h.bar((BX0 + .04, BY0 + .05, BZ + .12), (BX1 - .04, BY0 + .05, BZ + .12), .030, 'timber', .88)
for i in range(9):
    px = BX0 + .22 + (BX1 - BX0 - .44) * i / 8
    h.bar((px, BY0 + .05, BZ + .12), (px, BY0 + .05, BZ + .72), .022, 'timber', .90)

# Hanging Apothecary / Healer's Herbal-Star Emblem Sign on front-left corner!
h.bar((-2.22, -1.78, 1.72), (-2.68, -1.78, 1.72), .022, 'iron', .82, 5)
h.bar((-2.22, -1.52, 1.50), (-2.52, -1.78, 1.72), .016, 'iron', .82, 4)
sx, sy, sz = -2.52, -1.78, 1.32
h.block((sx, sy, sz), (.34, .05, .36), 'timber', 0, .92)
h.block((sx, sy, sz + .03), (.28, .062, .30), 'plaster', 0, 1.05)
# Green herbal healing cross/star emblem on both sides of the sign!
h.block((sx, sy, sz + .09), (.07, .072, .18), 'leaf', 0, 1.05)
h.block((sx, sy, sz + .145), (.18, .072, .07), 'leaf', 0, 1.05)
h.solid((sx, sy, sz + .18), (.035, .045, .035), 'gold', lambda d: 1.25)

# =============================================================================
# 3. ATTACHED OPEN-FRAMED HERB GREENHOUSE CONSERVATORY (เรือนกระจกปลูกสมุนไพรด้านขวาหน้า)
# =============================================================================
GX0, GX1 = 1.10, 2.56
GY0, GY1 = -1.68, 0.36
GH_BASE = 0.44
GH_WALL = 1.66
GH_TOP = 2.46

# Stone dwarf foundation wall with light stone coping ledge
h.stone_box(GX0, GX1, GY0, GY1, 0, GH_BASE, 'sand', 3, 'stone')
h.block(((GX0 + GX1) / 2, (GY0 + GY1) / 2, GH_BASE), (GX1 - GX0 + .08, GY1 - GY0 + .08, .06), 'stone', 0, 1.06)
# Warm bright paved conservatory interior floor + raised wooden medicinal herb benches overflowing with plants!
h.block(((GX0 + GX1) / 2, (GY0 + GY1) / 2, GH_BASE - .02), (GX1 - GX0 - .14, GY1 - GY0 - .14, .08), 'plaster', 0, .96)
for hx, hy, hc in ((1.42, -1.20, 'bloom'), (1.42, -.60, 'gold'), (1.42, .00, 'plaster'),
                   (2.22, -1.20, 'gold'), (2.22, -.60, 'bloom'), (2.22, .00, 'plaster')):
    h.block((hx, hy, GH_BASE + .04), (.38, .44, .34), 'plank', 0, .92)
    h.solid((hx, hy, GH_BASE + .52), (.20, .22, .18), 'leaf', lambda d: .65 + .35 * d.z)
    for k in range(22):
        p = Vector((hx + R.uniform(-.20, .20), hy + R.uniform(-.22, .22), GH_BASE + R.uniform(.38, .88)))
        h.dab(p, Vector((R.gauss(0, .4), R.gauss(0, .4), 1)).normalized(), .066, .054,
              hc if k < 8 else 'leaf', R.uniform(.78, 1.15), Z, None, 6, .25)

# Airy conservatory frame posts, horizontal muntins & rafters (open bays so lush herbs shine inside!)
GW = h.sides(GX0, GX1, GY0, GY1, GH_BASE + .04)
gh_h = GH_WALL - (GH_BASE + .04)
for k, w in enumerate((GW[0], GW[1], GW[3])):
    n_bays = 3 if k != 0 else 2
    for i in range(n_bays + 1):
        u = w.L * i / n_bays
        h.bar(w.at(u, 0, -.01), w.at(u, gh_h, -.01), .032, 'roof', 1.04, 5)
    h.bar(w.at(0, gh_h, -.01), w.at(w.L, gh_h, -.01), .036, 'roof', 1.06, 5)
    h.bar(w.at(0, gh_h * .50, -.01), w.at(w.L, gh_h * .50, -.01), .020, 'plaster', 1.02, 4)

# Conservatory pitched open-rafter conservatory roof (crisp sage-green & cream mullions)
g_mid_x = (GX0 + GX1) / 2
for sd in (-1, 1):
    xe = GX1 if sd > 0 else GX0
    for i in range(5):
        ry = GY0 + (GY1 - GY0) * i / 4
        h.bar((xe, ry, GH_WALL), (g_mid_x, ry, GH_TOP), .028, 'roof', 1.06, 5)
    # Purlin crossbars halfway up roof slope
    xm = (xe + g_mid_x) / 2
    zm = (GH_WALL + GH_TOP) / 2
    h.bar((xm, GY0, zm), (xm, GY1, zm), .018, 'plaster', 1.04, 4)
# Ridge crest bar + front gable frame
h.bar((g_mid_x, GY0 - .02, GH_TOP + .02), (g_mid_x, GY1 + .02, GH_TOP + .02), .038, 'roof', 1.08, 5)
h.bar((g_mid_x, GY0, GH_WALL), (g_mid_x, GY0, GH_TOP), .024, 'roof', 1.04, 4)
h.solid((g_mid_x, GY0, GH_TOP + .09), .045, 'gold', lambda d: 1.25)

# =============================================================================
# 4. APOTHECARY POTIONS, HERB PLANTERS & CLIMBING ROSES (ของเล่าเรื่องหน้าเรือนหมอ)
# =============================================================================
# Apothecary wooden counter/crates with healing potion vials in the front courtyard!
crate(h, -0.05, -0.78, 0, .44, .06)
crate(h, -0.05, -0.78, .44, .32, -.15)
h.block((0.56, -0.82, 0), (.70, .38, .46), 'plank', 0, .92)
h.block((0.56, -0.82, .46), (.76, .44, .05), 'timber', 0, .96)
# Potion bottles on the apothecary counter (1 glowing magic healing elixir + herbal vials!)
h.limb([(0.36, -0.82, .51), (0.36, -0.82, .65), (0.36, -0.82, .72)], [.07, .055, .025], 'magic', 8, 1.15)
h.limb([(0.56, -0.82, .51), (0.56, -0.82, .63), (0.56, -0.82, .69)], [.065, .05, .022], 'roof', 8, 1.10)
h.limb([(0.74, -0.82, .51), (0.74, -0.82, .61), (0.74, -0.82, .67)], [.06, .048, .020], 'cloth', 8, 1.05)

# Wooden herb planter box in front courtyard
h.block((-0.05, -1.48, 0), (.62, .34, .28), 'plank', .05, .90)
for i in range(20):
    p = Vector((-0.05 + R.uniform(-.25, .25), -1.48 + R.uniform(-.12, .12), R.uniform(.28, .46)))
    h.dab(p, Vector((0, -.4, 1)).normalized(), .058, .048,
          R.choice(['leaf', 'leaf', 'bloom', 'gold']), R.uniform(.75, 1.1), Z, None, 6, .25)

# Potted medicinal herbs flanking front entrance & conservatory corner
herb_pot(-2.15, -2.02, 0, .17, 'bloom')
herb_pot(-0.52, -2.02, 0, .17, 'plaster')
herb_pot(1.62, -1.94, 0, .18, 'gold')

# Flowering vines climbing up courtyard walls & back wall
h.ivy(GM[0], 2.15, 2.25, .40, 4, .068)
h.ivy(GM[2], .95, 2.20, .50, 4, .068)
h.ivy(GM[3], .50, 2.10, .35, 3, .068)
h.shrub(-2.45, 1.55, .25, 14, 'bloom')
h.shrub(2.15, 1.65, .24, 14, 'plaster')

h.done()
