# --- h_market (3 x 3): ตลาดกลางเมือง / ซุ้มตลาดเปิดโล่ง (ตามแบบ G017 ล่างซ้าย)
# รูปทรงใหญ่ 3 ก้อน:
#   1) ซุ้มตลาดโครงไม้ใหญ่เปิดโล่งรอบด้าน หลังคาจั่วกระเบื้องดินเผาอุ่น (ROOF='b86e42') มีหน้าจั่วกลางหน้า-หลัง และหอระบายอากาศบนสันหลังคา
#   2) กันสาดผ้าใบลายทางสีสันสดใสยื่นออกทั้งด้านซ้าย (แดง-ครีม) ด้านขวา (เขียวเทอร์ควอยซ์-ครีม) และด้านหลัง
#   3) แผงสินค้าแน่นคึกคักใต้ซุ้มและกันสาด: แผงขนมปัง แผงผักผลไม้หลากสี แผงม้วนผ้าหลากสี ถัง กระสอบ ลัง และป้ายตราชั่งพ่อค้าแขวนกลางซุ้ม
# สัดส่วนผนังต่อหลังคา: เสาไม้เปิดโล่งสูง 2.32, หลังคาจั่วอุ่นสูงถึง 4.18, หอระบายอากาศบนสันถึง 5.42
# จุดเด่นที่จำได้จากไกล: ซุ้มตลาดเปิดโล่งมองเห็นแผงสินค้าข้างใน + กันสาดผ้าใบลายทางหลากสี + หอระบายอากาศบนสัน + ป้ายตราชั่งทอง
# ของเล็กเล่าเรื่อง: ป้ายตราชั่งทอง, พวงสมุนไพรตากแห้งแขวนคาน, แผงขนมปัง, แผงผลไม้, แผงม้วนผ้า, ถังและกระสอบธัญพืช

ROOF = 'b86e42'
SHUTTER = '487872'

h = House('h_market')

# =============================================================================
# HELPERS
# =============================================================================
def striped_awning(p0, p1, out_dir, out_len=.85, drop=.42, c1='cloth', c2='plaster', stripes=6):
    """Sloped striped medieval merchant stall awning with timber support poles."""
    d = (p1 - p0)
    od = Vector(out_dir).normalized()
    n = (d.cross(od * out_len - Z * drop)).normalized()
    if n.z < 0:
        n = -n
    for i in range(stripes):
        t0, t1 = i / stripes, (i + 1) / stripes
        a0, a1 = p0.lerp(p1, t0), p0.lerp(p1, t1)
        b0, b1 = a0 + od * out_len - Z * drop, a1 + od * out_len - Z * drop
        col = c1 if i % 2 == 0 else c2
        li = 1.04 if i % 2 == 0 else 1.06
        h.quad([a0, a1, b1, b0], col, li, n)
        # Hanging scalloped fabric valance flap along front outer edge
        h.quad([b0, b1, b1 - Z * .15, b0 - Z * .15], col, li * .92, od)
    # Slender wooden poles holding up the outer corners
    for corner in (p0, p1):
        oc = corner + od * (out_len - .05) - Z * drop
        h.bar((oc.x, oc.y, 0), (oc.x, oc.y, oc.z + .04), .030, 'timber', .86, 4)

def market_stall_table(cx, cy, w=.92, d=.48, turn=0):
    """Wooden trestle merchant table resting on the ground."""
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((cx, cy, 0)) + m @ Vector((a, b, c2))
    h.block(at(0, 0, .58), (w, d, .06), 'plank', turn, .95)
    h.block(at(0, 0, .20), (w - .14, d - .12, .05), 'plank', turn, .86)
    for sx in (-w * .42, w * .42):
        for sy in (-d * .38, d * .38):
            h.bar(at(sx, sy, 0), at(sx, sy, .58), .028, 'timber', .86, 4)

def fruit_crate(cx, cy, cz, col='cloth', turn=0):
    """Wooden produce crate overflowing with colorful fruits/veggies."""
    h.block((cx, cy, cz), (.36, .32, .14), 'plank', turn, .90)
    for k in range(10):
        px = cx + R.uniform(-.13, .13)
        py = cy + R.uniform(-.11, .11)
        pz = cz + R.uniform(.14, .21)
        h.solid((px, py, pz), (.052, .052, .048), col, lambda d: .88 + .28 * d.z)

def cloth_bolts(cx, cy, cz, turn=0):
    """Neatly stacked rolled colorful merchant fabric bolts."""
    m = Matrix.Rotation(turn, 3, 'Z')
    for i, (ox, oy, oz, col) in enumerate((
        (-.24, 0, .06, 'cloth'), (0, 0, .06, 'shutter'), (.24, 0, .06, 'gold'),
        (-.12, 0, .16, 'plaster'), (.12, 0, .16, 'bloom'),
    )):
        a = Vector((cx, cy, cz)) + m @ Vector((ox, oy - .16, oz))
        b = Vector((cx, cy, cz)) + m @ Vector((ox, oy + .16, oz))
        h.limb([a, b], [.062, .062], col, 7, 1.06)

def bread_display(cx, cy, cz, turn=0):
    """Warm golden bakery loaves displayed on a wooden tray."""
    h.block((cx, cy, cz), (.76, .38, .08), 'plank', turn, .92)
    m = Matrix.Rotation(turn, 3, 'Z')
    for ox in (-.24, -.08, .08, .24):
        for oy in (-.08, .09):
            p = Vector((cx, cy, cz + .11)) + m @ Vector((ox, oy, 0))
            h.solid(p, (.075, .062, .052), 'hay', lambda d: .86 + .28 * d.z)

# =============================================================================
# 1. OPEN-SIDED HEAVY-TIMBER MARKET PAVILION (ซุ้มตลาดเปิดโล่ง 4 ด้าน)
# =============================================================================
PX0, PX1 = -2.05, 2.05
PY0, PY1 = -1.25, 1.25
PZ_EAVE = 2.34
PZ_RIDGE = 4.18

# Subtle stone plinth bases & 8 heavy oak pavilion posts (open on ALL 4 sides!)
POST_XS = (PX0, -0.68, 0.68, PX1)
for px in POST_XS:
    for py in (PY0, PY1):
        h.block((px, py, 0), (.28, .28, .22), 'stone', 0, .96)
        h.bar((px, py, .20), (px, py, PZ_EAVE + .05), .075, 'timber', .90, 6)
# Perimeter overhead tie beams + diagonal timber knee-braces!
for py in (PY0, PY1):
    h.bar((PX0 - .08, py, PZ_EAVE), (PX1 + .08, py, PZ_EAVE), .078, 'timber', .92, 6)
    for px in POST_XS:
        for sd in (-1, 1):
            if PX0 <= px + sd * .42 <= PX1:
                h.bar((px, py, PZ_EAVE - .46), (px + sd * .42, py, PZ_EAVE - .02), .042, 'timber', .86, 4)
for px in (PX0, PX1):
    h.bar((px, PY0 - .08, PZ_EAVE), (px, PY1 + .08, PZ_EAVE), .078, 'timber', .92, 6)
    for py, sd in ((PY0, 1), (PY1, -1)):
        h.bar((px, py, PZ_EAVE - .46), (px, py + sd * .44, PZ_EAVE - .02), .042, 'timber', .86, 4)

# Open-truss timber gable ends (no solid walls — king post + diagonal rafters so light flows through!)
for px in (PX0, PX1):
    h.bar((px, 0, PZ_EAVE), (px, 0, PZ_RIDGE - .06), .065, 'timber', .90, 5)
    for py in (PY0, PY1):
        h.bar((px, py * .55, PZ_EAVE), (px, 0, PZ_EAVE + .92), .045, 'timber', .86, 4)

# Main warm ochre-terracotta tiled roof (open gable ends!) + front & back center entrance cross-gables!
h.gable(PX0, PX1, PY0, PY1, PZ_EAVE, PZ_RIDGE, 'x', .28, .26, .06, 'roof', 'plank', (0, 0), 'timber')
h.gable(-0.74, 0.74, PY0 - .32, PY1 + .32, PZ_EAVE, PZ_RIDGE - .52, 'y', .18, .18, .03, 'roof', 'plank', (0, 0), 'timber')
# Open king-post trusses under front & back cross-gables
for py in (PY0 - .22, PY1 + .22):
    h.bar((-.70, py, PZ_EAVE), (.70, py, PZ_EAVE), .058, 'timber', .92, 5)
    h.bar((0, py, PZ_EAVE), (0, py, PZ_RIDGE - .58), .050, 'timber', .90, 5)

# Square timber-and-tile Roof Cupola Vent centered on the main ridge!
CZ0 = PZ_RIDGE - .18
h.block((0, 0, CZ0), (.78, .78, .38), 'timber', 0, .92)
for dx in (-.30, .30):
    for dy in (-.30, .30):
        h.bar((dx, dy, CZ0 + .36), (dx, dy, CZ0 + .82), .042, 'timber', .90, 5)
h.block((0, 0, CZ0 + .80), (.86, .86, .07), 'timber', 0, .94)
h.spire(0, 0, .42, CZ0 + .87, CZ0 + 1.52, 4, .14, 'roof', math.pi / 4, .10)

# =============================================================================
# 2. HANGING GOLDEN MERCHANT SCALES SIGN & GARLANDS (ป้ายตราชั่งทองกลางซุ้ม)
# =============================================================================
# Suspended wooden sign board right under the front entrance gable arch!
SY = PY0 - .18
h.bar((-.20, SY, PZ_EAVE), (-.20, SY, PZ_EAVE - .24), .012, 'iron', .82, 4)
h.bar(( .20, SY, PZ_EAVE), ( .20, SY, PZ_EAVE - .24), .012, 'iron', .82, 4)
h.block((0, SY, PZ_EAVE - .74), (.62, .05, .52), 'timber', 0, .94)
h.block((0, SY, PZ_EAVE - .70), (.52, .065, .44), 'plaster', 0, 1.06)
# Sculpted golden balance scales emblem on both front & back of the hanging sign!
h.bar((0, SY, PZ_EAVE - .66), (0, SY, PZ_EAVE - .34), .018, 'gold', 1.24, 4)
h.bar((-.18, SY, PZ_EAVE - .38), (.18, SY, PZ_EAVE - .38), .016, 'gold', 1.24, 4)
for sx in (-.16, .16):
    h.bar((sx, SY, PZ_EAVE - .38), (sx, SY, PZ_EAVE - .54), .010, 'gold', 1.18, 4)
    h.solid((sx, SY, PZ_EAVE - .56), (.065, .048, .025), 'gold', lambda d: 1.26)

# Hanging dried herb/flower garlands along front bays!
for bx in (-1.66, -1.36, -1.06, 1.06, 1.36, 1.66):
    h.bar((bx, PY0, PZ_EAVE - .04), (bx, PY0, PZ_EAVE - .42), .012, 'hay', .90, 4)
    h.solid((bx, PY0, PZ_EAVE - .46), (.055, .055, .11), R.choice(['leaf', 'gold', 'bloom']), lambda d: .85 + .25 * d.z)

# =============================================================================
# 3. COLORFUL STRIPED MERCHANT AWNINGS (กันสาดผ้าใบลายทางหลากสีรอบตลาด)
# =============================================================================
# Front-Left crimson-and-cream striped bakery awning (extends toward -Y and -X!)
striped_awning(Vector((PX0, PY0, 2.02)), Vector((-0.72, PY0, 2.02)), (0, -1, 0), .88, .40, 'cloth', 'plaster', 6)
# Front-Right teal-and-cream striped cloth/spice awning
striped_awning(Vector((0.72, PY0, 2.02)), Vector((PX1, PY0, 2.02)), (0, -1, 0), .88, .40, 'shutter', 'plaster', 6)
# Left-side gold-and-cream striped awning
striped_awning(Vector((PX0, PY1 - .10, 2.02)), Vector((PX0, PY0 + .10, 2.02)), (-1, 0, 0), .76, .38, 'gold', 'plaster', 6)
# Right-side crimson-and-cream striped awning
striped_awning(Vector((PX1, PY0 + .10, 2.02)), Vector((PX1, PY1 - .10, 2.02)), (1, 0, 0), .76, .38, 'cloth', 'plaster', 6)
# Back-side teal-and-cream striped awnings
striped_awning(Vector((PX1 - .15, PY1, 2.02)), Vector((0.72, PY1, 2.02)), (0, 1, 0), .76, .38, 'shutter', 'plaster', 6)
striped_awning(Vector((-0.72, PY1, 2.02)), Vector((PX0 + .15, PY1, 2.02)), (0, 1, 0), .76, .38, 'gold', 'plaster', 6)

# =============================================================================
# 4. OVERFLOWING BUSTLING MARKET STALLS & GOODS (แผงขนมปัง ผักผลไม้ ผ้า ถัง กระสอบ)
# =============================================================================
# Front-Left Bakery Stall (golden bread loaves!)
market_stall_table(-1.42, -1.62, 1.06, .52, 0.04)
bread_display(-1.42, -1.62, .64, 0.04)

# Front-Center-Left Produce Stall (apples, greens, lemons!)
market_stall_table(-1.12, -0.58, 1.04, .50, 0)
fruit_crate(-1.44, -0.58, .64, 'cloth', .06)
fruit_crate(-1.08, -0.58, .64, 'leaf', -.05)
fruit_crate(-0.74, -0.58, .64, 'gold', .04)

# Front-Right Cloth & Tailor Stall (colorful rolled fabric bolts!)
market_stall_table(1.42, -1.62, 1.06, .52, -0.04)
cloth_bolts(1.42, -1.62, .64, -0.04)

# Center-Right Spice & Goods Counter inside pavilion
market_stall_table(1.12, -0.45, 1.02, .50, 0)
fruit_crate(0.84, -0.45, .64, 'bloom', .05)
fruit_crate(1.26, -0.45, .64, 'gold', -.04)

# Back-Center Merchant Counter & Provisions (so back views Col 3 & Col 4 look just as lively!)
market_stall_table(-1.32, 1.56, 1.00, .48, 0)
fruit_crate(-1.54, 1.56, .64, 'leaf', 0)
fruit_crate(-1.12, 1.56, .64, 'cloth', .08)
market_stall_table(1.32, 1.56, 1.00, .48, 0)
cloth_bolts(1.32, 1.56, .64, 0)

# Side & interior barrels, stacked crates, and bulging burlap grain sacks!
h.barrel(-2.46, -0.55, .21, .48)
h.barrel(-2.46,  0.02, .20, .46)
crate(h, -2.44,  0.65, 0, .44, .12)
crate(h,  2.42, -0.50, 0, .44, -.10)
crate(h,  2.42, -0.50, .44, .32, .22)
h.barrel( 2.44,  0.20, .21, .48)
for sx, sy, sr, col in ((0.46, -1.58, .20, 'sand'), (0.72, -1.42, .18, 'hay'),
                        (-0.46, 0.72, .22, 'sand'), (0.05, 0.84, .21, 'hay'), (0.48, 0.72, .20, 'sand')):
    h.solid((sx, sy, sr * .85), (sr, sr * .92, sr * 1.02), col, lambda d: .74 + .26 * d.z, ICO1, .12)
    h.limb([(sx, sy, sr * 1.62), (sx, sy, sr * 2.08)], [sr * .26, sr * .40], col, 6, .94)

h.done()
