# --- h_pig_farm (3 x 3): ฟาร์มหมูและคอกหมู (ชุด A — ต้นน้ำเนื้อหมูและเสบียงสำหรับตลาด)
# รูปทรงใหญ่ 3 ก้อน:
#   1) เรือนเลี้ยงหมูโครงไม้-กระดานด้านหลังซ้าย หลังคาสีน้ำตาลไม้สน/ฟางหม่น (ROOF='7c5e44') พร้อมปล่องหินและเพิงเปิดหน้าสำหรับหมูหลบแดด
#   2) คอกหมูรั้วไม้เตี้ยด้านหน้าขวา มีรางอาหารไม้ยาวเต็มไปด้วยข้าวโพด/อาหารสีทอง แอ่งโคลนนอนเล่น และหมูอ้วนสีชมพู 3 ตัว
#   3) มุมเก็บเสบียงด้านข้าง มีกระสอบธัญพืช ถังไม้ และกองฟาง
# สัดส่วนผนังต่อหลังคา: ผนังเรือนสูง 1.88, หลังคาจั่วถึง 3.38, ปล่องถึง 4.05, คอกรั้วเตี้ยสูง 0.56
# จุดเด่นที่จำได้จากไกล: คอกหมูรั้วไม้กว้างพร้อมหมูชมพูอ้วน 3 ตัวตรงรางอาหาร + เพิงหลบแดดเปิดหน้า + กระสอบและถังเสบียง
# ของเล็กเล่าเรื่อง: หมูอ้วนสีชมพู 3 ตัว, รางอาหารไม้ยาว, กองกระสอบธัญพืช 4 ใบ, ถังไม้ 2 ถัง, กองฟางมัด

ROOF = '7c5e44'
SHUTTER = '6b7048'

h = House('h_pig_farm')

# =============================================================================
# HELPERS
# =============================================================================
def plump_pig(cx, cy, turn=0.0, scale=1.0):
    """Adorable plump storybook pink pig with snout, ears, and curly tail."""
    s = scale
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((cx, cy, 0)) + m @ Vector((a * s, b * s, c2 * s))
    # 4 short sturdy legs
    for lx in (-.16, .16):
        for ly in (-.10, .10):
            h.limb([at(lx, ly, 0), at(lx, ly, .24)], [.034 * s, .042 * s], 'bloom', 6, .95)
            h.block(at(lx, ly, 0), (.07 * s, .07 * s, .04 * s), 'timber', turn, .65)
    # Plump rosy-pink body
    h.solid(at(0, 0, .34), (.32 * s, .19 * s, .19 * s), 'bloom', lambda d: .90 + .22 * d.z)
    # Round head + flat snout + floppy ears
    h.solid(at(.30, 0, .36), (.15 * s, .14 * s, .13 * s), 'bloom', lambda d: .94 + .20 * d.z)
    h.limb([at(.40, 0, .33), at(.47, 0, .33)], [.065 * s, .058 * s], 'bloom', 7, 1.10)
    for sd in (-1, 1):
        h.solid(at(.26, sd * .11, .47), (.06 * s, .04 * s, .06 * s), 'bloom', lambda d: .86 + .16 * d.z)
    # Cute little curly tail!
    h.bar(at(-.30, 0, .38), at(-.38, .03, .42), .016 * s, 'bloom', 1.02, 4)

def feed_sack(x, y, r=.21, col='sand'):
    h.solid((x, y, r * .85), (r, r * .92, r * 1.02), col, lambda d: .74 + .26 * d.z, ICO1, .12)
    h.limb([(x, y, r * 1.62), (x, y, r * 2.08)], [r * .25, r * .38], col, 6, .94)

# =============================================================================
# 1. RUSTIC PIG-KEEPER'S BARN & OPEN PIG STY SHELTER (เรือนและเพิงหมู)
# =============================================================================
BX0, BX1 = -2.35, 0.25
BY0, BY1 = -0.15, 1.98
BZ1 = 1.92
BRIDGE = 3.45

h.stone_box(BX0, BX1, BY0, BY1, 0, .52, 'stone', 5, 'sand')
W = h.plank_box(BX0 + .03, BX1 - .03, BY0 + .03, BY1 - .03, .52, BZ1, 'plank')
h.gable(BX0 + .03, BX1 - .03, BY0 + .03, BY1 - .03, BZ1, BRIDGE, 'x', .28, .24, .08, 'roof', 'plank', (1, 1), 'timber')
h.chimney(-1.75, 1.32, 2.25, 4.05, .36, 'stone')

# Barn door, windows & overhanging open-front pig sty shelter facing right (+X) into the pen!
h.door(W[0], .88, .72, 1.28, 'timber', True, False)
h.window(W[0], 1.92, .42, .38, .46, True, False)
h.window(W[3], 1.02, .42, .40, .48, True, False)
for u in (.75, 1.82):
    h.window(W[2], u, .42, .40, .48, True, False)
for g in (h.gables[0], h.gables[1]):
    h.window(g, g.L / 2, .22, .34, .42, False, False)

# Open-front timber sty lean-to shelter with straw bedding on right side of barn (+X)!
h.shed(W[1], .06, W[1].L - .06, .72, 1.24, 1.18, 'roof', True, 0, .22)
# Golden straw bedding spread inside the sty shelter
for i in range(28):
    p = Vector((R.uniform(0.32, 1.25), R.uniform(0.02, 1.82), .03))
    h.dab(p, Z, .14, .055, 'hay', R.uniform(.78, 1.06), Z)

# =============================================================================
# 2. FENCED PIGPEN, LONG FEED TROUGH & 3 PLUMP PIGS (คอกหมู รางอาหาร และหมู 3 ตัว)
# =============================================================================
# Sturdy low timber plank pigpen fence framing front-right & right side
h.fence([(-0.48, -0.25), (-0.48, -2.12), (2.42, -2.12), (2.42, 1.88), (0.32, 1.88)], .56)

# Long wooden feeding trough right inside front pen filled with golden corn/feed!
h.block((0.92, -1.52, 0), (1.42, .42, .26), 'plank', 0, .88)
h.block((0.92, -1.52, .20), (1.28, .28, .08), 'hay', 0, 1.06)
for ox in (-.45, -.15, .15, .45):
    h.solid((0.92 + ox, -1.52, .29), (.12, .09, .05), 'gold', lambda d: 1.02)

# Soft dark earth wallow patch (subtle flat dirt mound — no water!)
disc(h, 1.68, -0.35, .025, .64, 'door', .62, 10)

# 3 adorable plump storybook pink pigs!
plump_pig(0.62, -1.02, -1.45, 1.05)    # big sow eating at the trough!
plump_pig(1.22, -1.04, -1.68, 0.96)    # second pig at the trough!
plump_pig(1.58, -0.25,  2.35, 0.80)    # cute piglet snoozing by the sty!

# =============================================================================
# 3. FEED SACKS, BARRELS & HAY BALES (เสบียงอาหารหมูหน้าเรือน)
# =============================================================================
feed_sack(-1.95, -0.78, .22, 'sand')
feed_sack(-1.58, -1.02, .20, 'hay')
feed_sack(-2.12, -1.22, .19, 'sand')
h.barrel(-0.88, -0.72, .21, .46)
h.barrel(-0.88, -1.24, .19, .42)
h.block((-1.48, -1.68, 0), (.64, .38, .32), 'hay', .16, .98)

h.ivy(W[3], .35, 1.30, .34, 3, .068)
h.ivy(W[2], .60, 1.30, .40, 3, .068)
h.shrub(-2.45, 1.82, .24, 10, 'bloom')

h.done()
