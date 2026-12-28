# --- h_cattle_farm (3 x 3): ฟาร์มวัวนมและโรงรีดนม (ชุด A — ต้นน้ำนม เนื้อ และหนังวัวสำหรับตลาด/โรงฟอกหนัง)
# รูปทรงใหญ่ 3 ก้อน:
#   1) โรงนาวัวสองชั้นฐานหิน-โครงไม้หลังคาแดงดินเผาอุ่น (ROOF='8f5440') ประตูโรงนาไม้กากบาทคู่และช่องเก็บฟางชั้นบนยื่นพร้อมกองฟางทอง
#   2) เพิงพักถังนมด้านข้างมีถังนมเหล็ก-ครีมเรียงแถวและเก้าอี้รีดนม
#   3) คอกรั้วไม้กว้างด้านขวาหน้า มีรางน้ำ รางหญ้าฟาง กองฟางมัด และวัวนมลายขาว-ดำ 2 ตัว
# สัดส่วนผนังต่อหลังคา: ผนังโรงนาสูง 2.15, หลังคาจั่วชันถึง 4.35, คอกวัวรั้วไม้สูง 0.65
# จุดเด่นที่จำได้จากไกล: โรงนาแดงมีช่องฟางชั้นบน + คอกไม้กว้าง + วัวนมลายจุด 2 ตัว + แถวถังนมข้างโรงนา
# ของเล็กเล่าเรื่อง: ถังนม 5 ใบ, กองฟางมัดทอง, รางหญ้าและรางน้ำไม้, วัวนม 2 ตัว, กระสอบอาหารสัตว์

ROOF = '8f5440'
SHUTTER = '586e54'

h = House('h_cattle_farm')

# =============================================================================
# HELPERS
# =============================================================================
def milk_churn(x, y, z=0, s=1.0):
    """Classic metal dairy milk churn with lid & handles."""
    h.limb([(x, y, z), (x, y, z + .34 * s), (x, y, z + .44 * s), (x, y, z + .50 * s)],
           [.12 * s, .115 * s, .072 * s, .082 * s], 'slate', 9, 1.18)
    h.limb([(x, y, z + .48 * s), (x, y, z + .54 * s)], [.085 * s, .065 * s], 'plaster', 9, 1.12)
    h.solid((x, y, z + .56 * s), .028 * s, 'iron', lambda d: .85)

def hay_bale(x, y, z=0, turn=0):
    h.block((x, y, z), (.62, .38, .32), 'hay', turn, R.uniform(.92, 1.06))
    m = Matrix.Rotation(turn, 3, 'Z')
    for ox in (-.16, .16):
        a = Vector((x, y, z)) + m @ Vector((ox, -.195, .02))
        b = Vector((x, y, z)) + m @ Vector((ox, -.195, .30))
        c = Vector((x, y, z)) + m @ Vector((ox,  .195, .30))
        h.bar(a, b, .010, 'timber', .75, 4)
        h.bar(b, c, .010, 'timber', .75, 4)

def dairy_cow(cx, cy, turn=0.0, grazing=False):
    """Cute storybook low-poly white-and-dark spotted dairy cow."""
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((cx, cy, 0)) + m @ Vector((a, b, c2))
    # 4 legs
    for lx in (-.28, .28):
        for ly in (-.14, .14):
            h.limb([at(lx, ly, 0), at(lx, ly, .44)], [.042, .052], 'plaster', 6, .96)
            h.block(at(lx, ly, 0), (.09, .09, .06), 'timber', turn, .65)
    # Plump barrel body (cream white + dark timber/slate dairy spots!)
    h.solid(at(0, 0, .58), (.46, .24, .24), 'plaster', lambda d: .90 + .18 * d.z)
    h.solid(at(-.10, .14, .64), (.18, .13, .14), 'timber', lambda d: .65 + .20 * d.z)
    h.solid(at( .16, -.13, .60), (.16, .13, .15), 'timber', lambda d: .65 + .20 * d.z)
    h.solid(at(-.18, -.12, .56), (.14, .12, .12), 'timber', lambda d: .65 + .20 * d.z)
    # Neck & head (grazing down or looking forward!)
    if grazing:
        h.limb([at(.36, 0, .60), at(.58, 0, .28)], [.13, .11], 'plaster', 7, .98)
        h.solid(at(.64, 0, .20), (.16, .12, .11), 'plaster', lambda d: .96 + .12 * d.z)
        h.solid(at(.74, 0, .14), (.09, .10, .07), 'bloom', lambda d: .98)
        for sd in (-1, 1):
            h.bar(at(.56, sd * .08, .28), at(.52, sd * .18, .38), .020, 'sand', 1.05, 4)
    else:
        h.limb([at(.36, 0, .62), at(.52, 0, .74)], [.13, .11], 'plaster', 7, .98)
        h.solid(at(.62, 0, .74), (.17, .12, .12), 'plaster', lambda d: .96 + .12 * d.z)
        h.solid(at(.74, 0, .69), (.09, .10, .075), 'bloom', lambda d: .98)
        for sd in (-1, 1):
            h.bar(at(.54, sd * .08, .82), at(.50, sd * .18, .94), .020, 'sand', 1.05, 4)
    # Tail
    h.bar(at(-.44, 0, .62), at(-.54, 0, .32), .016, 'plaster', .92, 4)
    h.solid(at(-.55, 0, .30), .040, 'timber', lambda d: .70)

# =============================================================================
# 1. MEDIEVAL DAIRY BARN (โรงนาวัว 2 ชั้น + ช่องฟางชั้นบน)
# =============================================================================
BX0, BX1 = -2.42, 0.35
BY0, BY1 = -0.35, 2.05
BZ1 = 2.18
BRIDGE = 4.38

h.stone_box(BX0, BX1, BY0, BY1, 0, .72, 'stone', 5, 'sand')
W = h.timber_box(BX0 + .03, BX1 - .03, BY0 + .03, BY1 - .03, .72, BZ1, .82, .45)
h.gable(BX0 + .03, BX1 - .03, BY0 + .03, BY1 - .03, BZ1, BRIDGE, 'y', .30, .26, .08, 'roof', 'plank', (1, 1), 'timber')

# Grand cross-braced wooden double barn doors on front (-Y)!
W0 = W[0]
du = W0.L / 2
h.slab(W0, du - .78, du + .78, -.70, 1.24, 0, .06, 'timber', .92)
for i in range(6):
    a = du - .72 + .24 * i
    h.quad([W0.at(a + .008, -.68, .068), W0.at(a + .232, -.68, .068),
            W0.at(a + .232, 1.18, .068), W0.at(a + .008, 1.18, .068)], 'door', R.uniform(.82, .98), W0.n)
for a, b in (((du - .70, -.64), (du - .04, 1.14)), ((du - .04, -.64), (du - .70, 1.14)),
             ((du + .04, -.64), (du + .70, 1.14)), ((du + .70, -.64), (du + .04, 1.14))):
    h.beam(W0, a, b, .06, .085, 'timber', .86)

# Hayloft opening in front gable stuffed with golden hay + pulley hoist beam!
g0 = h.gables[0]
h.slab(g0, g0.L / 2 - .40, g0.L / 2 + .40, .16, .88, 0, .06, 'timber', .92)
h.quad([g0.at(g0.L / 2 - .34, .20, .068), g0.at(g0.L / 2 + .34, .20, .068),
        g0.at(g0.L / 2 + .34, .82, .068), g0.at(g0.L / 2 - .34, .82, .068)], 'timber', .40, g0.n)
for i in range(22):
    p = g0.at(g0.L / 2 + R.uniform(-.34, .34), R.uniform(.16, .48), R.uniform(.06, .18))
    h.dab(p, g0.n + Z * .4, .11, .042, 'hay', R.uniform(.82, 1.12), g0.n + Z * .5)
# Mini projecting hay-hoist beam above hayloft
h.bar(((BX0 + BX1) / 2, BY0 + .05, BRIDGE - .42), ((BX0 + BX1) / 2, BY0 - .68, BRIDGE - .42), .055, 'timber', .90, 5)
h.bar(((BX0 + BX1) / 2, BY0 - .54, BRIDGE - .42), ((BX0 + BX1) / 2, BY0 - .54, BRIDGE - 1.18), .014, 'hay', .92, 4)

# Barn windows on sides & back
for u in (.72, 1.66):
    h.window(W[3], u, .45, .40, .50, True, False)
    h.window(W[2], u, .45, .42, .52, True, False)
h.window(W[1], 1.20, .45, .42, .50, False, False)
h.window(h.gables[1], h.gables[1].L / 2, .26, .36, .46, False, False)

# =============================================================================
# 2. SIDE MILK-COOLING AWNING & MILK CHURNS (เพิงเก็บถังนมด้านขวา)
# =============================================================================
h.shed(W[1], .12, W[1].L - .12, .72, 1.24, 1.05, 'roof', True, 0, .22)
# Wooden dairy bench & 5 gleaming milk churns!
h.block((0.86, 1.18, .34), (.44, 1.28, .05), 'plank', 0, .94)
for by in (0.68, 1.68):
    h.block((0.86, by, 0), (.36, .08, .34), 'timber', 0, .86)
for my in (0.76, 1.08, 1.40):
    milk_churn(0.86, my, .39, .92)
milk_churn(0.86, 0.22, 0, 1.08)
milk_churn(1.18, 0.44, 0, 1.02)

# =============================================================================
# 3. FENCED CATTLE PADDOCK, TROUGH, HAY BALES & DAIRY COWS (คอกวัวและวัวนม)
# =============================================================================
# Split-rail wooden paddock fence wrapping front-right & right side
h.fence([(-2.35, -0.55), (-2.35, -2.18), (-1.45, -2.18)], .66)
h.fence([(-0.20, -2.18), (2.48, -2.18), (2.48, 1.88), (0.42, 1.88)], .66)

# Wooden water trough & hay feeder inside paddock
h.block((1.95, 0.95, 0), (.46, 1.08, .34), 'plank', 0, .90)
h.block((1.95, 0.95, .28), (.34, .94, .04), 'roof', 0, 1.02)  # cool water surface inside trough
hay_bale(-1.78, -1.68, 0, .14)
hay_bale(-1.58, -1.16, 0, -.20)
hay_bale(-1.68, -1.42, .32, .35)
hay_bale( 1.92, -1.58, 0, .08)

# 2 adorable spotted dairy cows in the paddock!
dairy_cow(1.12, -1.18,  2.35, True)    # grazing near front hay
dairy_cow(1.52, -0.15, -2.55, False)   # looking proudly toward front!

h.ivy(W[3], .42, 1.45, .36, 3, .068)
h.ivy(W[2], .60, 1.45, .42, 3, .068)
h.shrub(-2.52, 1.92, .24, 10, 'gold')

h.done()
