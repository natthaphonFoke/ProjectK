# --- h_mine (3 x 3): เหมืองเหล็กและหอกว้านแร่ (อัปเกรด — 6x6 หน่วย)
# รูปทรงใหญ่ 3 ก้อน:
#   1) เนินผาหินซ้อนหลายชั้นพร้อมปากอุโมงค์ค้ำยันซุงหนา โคมไฟปากถ้ำสว่างกลางวัน ('gold') และป้ายเหมือง
#   2) รางเหล็กพร้อมหมอนไม้ทอดยาวจากปากถ้ำ รถเข็นแร่บรรทุกแร่เหล็ก+ทองเต็มคัน และเรือนไม้คัดแยกแร่ข้างปากเหมือง (ROOF='605c64')
#   3) หอกว้านไม้ซุงสูงพร้อมล้อรอกชักถังแร่จากปล่องเหมือง กองแร่เหล็ก-ทอง อีเต้อ ถังน้ำ และลังเสบียง
# สัดส่วน: อยู่ใน -2.98..+2.98 (ที่ดิน 3x3 ±3.15), สูง ~4.4 (< 10.0), สามเหลี่ยม <= 20,000

ROOF = '605c64'
SHUTTER = '9c6844'

h = House('h_mine')

# =============================================================================
# 1. CRAGGY LAYERED MOUNTAIN HILLSIDE & TIMBERED MINE PORTAL (ผาหิน+ปากอุโมงค์)
# =============================================================================
for x, y, r, f in (
    (-.92, 1.38, 1.56, 1.15), (.96, 1.54, 1.44, 1.24), (0, 1.22, 1.52, 1.42),
    (-1.92, .80, .96, .95), (1.96, .84, .98, 1.00), (-1.58, 1.98, .88, 1.05),
    (1.74, 2.02, .84, .95), (0, 2.12, 1.10, 1.26),
):
    rough(h, x, y, r, .32, 'stone', f * .82)
for x, y, z, r in (
    (-1.02, .38, 1.62, .44), (.96, .48, 1.70, .42), (-.10, .78, 2.45, .58),
    (-1.72, .12, .74, .46), (1.66, .08, .78, .44),
):
    rough(h, x, y, r, z - .20, 'slate' if x > 0 else 'stone', .92, 1.05)

# Dark recessed tunnel mouth framed by heavy oak shoring timbers & knee-braces!
m = Side((-.66, -.44), (1, 0), 1.32, 0)
h.quad([m.at(0, 0, 0), m.at(1.32, 0, 0), m.at(1.32, 1.64, 0), m.at(0, 1.64, 0)], 'iron', .22, m.n)
for x in (-.74, .74):
    h.bar((x, -.52, 0), (x * .93, -.52, 1.72), .105, 'timber', .88, 6)
    h.bar((x * 1.02, -.06, 0), (x * .95, -.06, 1.70), .088, 'timber', .86, 6)
h.bar((-.98, -.52, 1.76), (.98, -.52, 1.76), .118, 'timber', .90, 6)
h.bar((-.90, -.06, 1.74), (.90, -.06, 1.74), .095, 'timber', .88, 6)
for x in (-.64, -.32, 0, .32, .64):
    h.bar((x, -.66, 1.88), (x + .02, .26, 1.96), .074, 'plank', .88, 5)
for sd in (-1, 1):
    h.bar((sd * .70, -.52, 1.18), (sd * .36, -.52, 1.72), .055, 'timber', .86, 4)

# Warm glowing daylight mine portal lantern hanging from the top cross-beam!
h.bar((0, -.64, 1.76), (0, -.64, 1.54), .015, 'iron', .82, 4)
h.block((0, -.64, 1.32), (.18, .18, .22), 'gold', 0, 1.46)
h.block((0, -.64, 1.54), (.22, .22, .04), 'iron', 0, .82)

# =============================================================================
# 2. IRON RAIL TRACK & LOADED ORE MINECART (รางเหล็ก + รถเข็นแร่)
# =============================================================================
for k in range(10):
    y = -.72 - .23 * k
    h.block((R.uniform(-.02, .02), y, 0), (.92, .11, .055), 'timber', R.uniform(-.04, .04), R.uniform(.82, 1.00))
for x in (-.25, .25):
    h.bar((x, -.32, .08), (x, -2.84, .08), .024, 'iron', 1.12, 4)

# Detailed iron-banded wooden ore cart brimming with iron & gold ore chunks!
CX, CY = 0.0, -1.62
for ex in (-1, 1):
    for ey in (-1, 1):
        h.limb([(CX + ex * .26, CY + ey * .24, .15), (CX + ex * .32, CY + ey * .24, .15)], [.12, .12], 'iron', 9, .82)
CW = h.sides(CX - .32, CX + .32, CY - .42, CY + .42, .20)
for w in CW:
    h.sheet(w, .44, 'plank', (.82, 1.00), 1)
    for v in (.03, .38):
        h.slab(w, 0, w.L, v, v + .055, 0, .022, 'iron', .88)
for k in range(12):
    col = 'gold' if k % 3 == 0 else ('iron' if k % 2 else 'slate')
    rough(h, CX + R.uniform(-.20, .20), CY + R.uniform(-.28, .28), R.uniform(.10, .16), .56, col, .92, 1.12)

# =============================================================================
# 3. TIMBER ORE-SORTING SHED (LEFT) & MINE SHAFT HEADFRAME WINDLASS (RIGHT)
# =============================================================================
# Compact open-sided timber ore-sorting canopy on the left (-X)!
for sx in (-2.52, -1.26):
    for sy in (-2.26, -1.04):
        h.bar((sx, sy, 0), (sx, sy, 1.52), .062, 'timber', .88, 5)
h.bar((-2.58, -2.26, 1.50), (-1.20, -2.26, 1.50), .058, 'timber', .90, 5)
h.bar((-2.58, -1.04, 1.50), (-1.20, -1.04, 1.50), .058, 'timber', .90, 5)
h.gable(-2.54, -1.24, -2.28, -1.02, 1.52, 2.38, 'x', .18, .18, .04, 'roof', 'plank', (0, 0), 'timber')
# Rich piles of extracted iron & gleaming gold ore heaped neatly under the sorting shed!
for k in range(16):
    a = R.uniform(0, TAU)
    r0 = R.uniform(0, .52)
    col = 'gold' if k % 4 == 0 else ('iron' if k % 2 else 'stone')
    rough(h, -1.88 + r0 * math.cos(a), -1.66 + r0 * math.sin(a) * .8, R.uniform(.13, .25), .30 * (1 - r0 / .58), col, .94)

# Tall Timber Mine Shaft Headframe & Winding Wheel on the right (+X)!
HX, HY = 1.78, -1.55
for sd in (-1, 1):
    h.bar((HX + sd * .48, HY - .48, 0), (HX + sd * .12, HY - .04, 2.68), .070, 'timber', .88, 5)
    h.bar((HX + sd * .48, HY + .48, 0), (HX + sd * .12, HY + .04, 2.68), .070, 'timber', .88, 5)
    h.bar((HX + sd * .38, HY - .36, .68), (HX + sd * .38, HY + .36, .68), .044, 'timber', .86, 4)
    h.bar((HX + sd * .26, HY - .22, 1.55), (HX + sd * .26, HY + .22, 1.55), .040, 'timber', .86, 4)
h.bar((HX - .40, HY, 2.62), (HX + .40, HY, 2.62), .064, 'timber', .90, 5)
h.limb([(HX - .06, HY, 2.62), (HX + .06, HY, 2.62)], [.38, .38], 'timber', 12, .92)
h.limb([(HX - .08, HY, 2.62), (HX + .08, HY, 2.62)], [.13, .13], 'iron', 8, .85)
h.bar((HX, HY - .36, 2.62), (HX, HY - .36, .64), .015, 'hay', .92, 4)
h.block((HX, HY - .36, .34), (.34, .34, .32), 'plank', .20, .94)
h.block((HX, HY, 0), (1.14, .92, .10), 'plank', 0, .86)
h.block((HX, HY, .105), (.68, .54, .02), 'iron', 0, .28)

# Miner's pickaxe, supply crates, water barrel & rugged mountain shrubs
h.bar((-1.02, -.92, 0), (-.86, -.68, 1.02), .026, 'plank', .92, 4)
h.limb([(-1.10, -.58, 1.00), (-.86, -.70, 1.06), (-.66, -.84, .96)], [.014, .038, .014], 'iron', 5, 1.06)
crate(h, 2.38, -.48, 0, .44, .26)
crate(h, 2.38, -.48, .44, .32, -.18)
h.barrel(1.06, -.96, .20, .46)
h.shrub(-2.54, .24, .28, 10, 'gold')
h.shrub( 2.56, .38, .26, 10)

h.done()
