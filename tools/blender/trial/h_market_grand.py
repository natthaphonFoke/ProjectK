# --- h_market_grand (4 x 4): มหาตลาดกลางหลวง / โถงค้าขายกากบาท (รุ่นอลังการ Tier 2 — 8x8 หน่วย)
# รูปทรงใหญ่ 4 ก้อน:
#   1) โถงตลาดไม้โอ๊คขนาดยักษ์ผังกากบาท (+) เปิดโล่ง 4 ทิศ หลังคาจั่วกระเบื้องดินเผาอุ่นตัดกัน 4 หน้าจั่ว (ROOF='b86e42')
#   2) หอนาฬิกาและหอระฆังตลาดกลางสันหลังคา (สูง ~9.2) มีหน้าปัดนาฬิกา 4 ด้าน ระฆังทอง ยอดแหลม และตราชั่งทองยักษ์บนยอด
#   3) กันสาดผ้าใบลายทางสีสันสดใส 8 ผืนโอบทั้ง 4 มุมลานตลาด (แดง-ครีม, เทอร์ควอยซ์-ครีม, ทอง-ครีม, ชมพู-ครีม) + ป้ายตราชั่งทองแขวน 4 ทิศ
#   4) แผงสินค้าแน่นคึกคักทั้ง 4 มุมและกลางโถง: ขนมปัง, ผลไม้หลากสี, ม้วนผ้าไหม, เครื่องเทศ, ปลาสด, รถเข็นสินค้า, ถัง และกระสอบ
# สัดส่วน: ขนาด 4x4 (อยู่ใน -4.02..+4.02, สูง ~9.25) ใหญ่กว่าตลาดเดิมชัดเจน สมเป็นศูนย์กลางการค้าของเมืองใหญ่

ROOF = 'b86e42'
SHUTTER = '487872'

h = House('h_market_grand')

# =============================================================================
# HELPERS
# =============================================================================
def striped_awning(p0, p1, out_dir, out_len=1.05, drop=.46, c1='cloth', c2='plaster', stripes=7):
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
        li = 1.04 if i % 2 == 0 else 1.07
        h.quad([a0, a1, b1, b0], col, li, n)
        h.quad([b0, b1, b1 - Z * .16, b0 - Z * .16], col, li * .92, od)
    for corner in (p0, p1):
        oc = corner + od * (out_len - .06) - Z * drop
        h.bar((oc.x, oc.y, 0), (oc.x, oc.y, oc.z + .04), .034, 'timber', .86, 4)

def stall_table(cx, cy, w=1.18, d=.56, turn=0):
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((cx, cy, 0)) + m @ Vector((a, b, c2))
    h.block(at(0, 0, .60), (w, d, .07), 'plank', turn, .95)
    h.block(at(0, 0, .20), (w - .16, d - .12, .05), 'plank', turn, .86)
    for sx in (-w * .43, w * .43):
        for sy in (-d * .38, d * .38):
            h.bar(at(sx, sy, 0), at(sx, sy, .60), .030, 'timber', .86, 4)

def fruit_crate(cx, cy, cz, col='cloth', turn=0):
    h.block((cx, cy, cz), (.40, .36, .14), 'plank', turn, .90)
    for _ in range(9):
        px = cx + R.uniform(-.14, .14)
        py = cy + R.uniform(-.12, .12)
        pz = cz + R.uniform(.14, .22)
        h.solid((px, py, pz), (.056, .056, .050), col, lambda d: .88 + .28 * d.z)

def cloth_bolts(cx, cy, cz, turn=0):
    m = Matrix.Rotation(turn, 3, 'Z')
    for ox, oy, oz, col in (
        (-.32, 0, .065, 'cloth'), (0, 0, .065, 'shutter'), (.32, 0, .065, 'gold'),
        (-.16, 0, .175, 'plaster'), (.16, 0, .175, 'bloom'),
    ):
        a = Vector((cx, cy, cz)) + m @ Vector((ox, oy - .18, oz))
        b = Vector((cx, cy, cz)) + m @ Vector((ox, oy + .18, oz))
        h.limb([a, b], [.066, .066], col, 7, 1.06)

def bread_display(cx, cy, cz, turn=0):
    h.block((cx, cy, cz), (.92, .42, .08), 'plank', turn, .92)
    m = Matrix.Rotation(turn, 3, 'Z')
    for ox in (-.30, -.10, .10, .30):
        for oy in (-.09, .09):
            p = Vector((cx, cy, cz + .115)) + m @ Vector((ox, oy, 0))
            h.solid(p, (.082, .066, .054), 'hay', lambda d: .86 + .28 * d.z)

def fish_display(cx, cy, cz, turn=0):
    h.block((cx, cy, cz), (.90, .42, .08), 'plank', turn, .88)
    h.block((cx, cy, cz + .07), (.80, .34, .04), 'plaster', turn, 1.08)
    m = Matrix.Rotation(turn, 3, 'Z')
    for ox in (-.26, -.08, .10, .28):
        p = Vector((cx, cy, cz + .13)) + m @ Vector((ox, 0, 0))
        h.solid(p, (.052, .13, .036), 'shutter', lambda d: .92 + .24 * d.z)

def hanging_scales_sign(cx, cy, z_beam, axis='y'):
    """Suspended carved merchant signboard with golden balance scales."""
    m = Matrix.Rotation(math.pi / 2 if axis == 'x' else 0.0, 3, 'Z')
    at = lambda a, b, c2: Vector((cx, cy, z_beam)) + m @ Vector((a, b, c2))
    for sx in (-.24, .24):
        h.bar(at(sx, 0, 0), at(sx, 0, -.26), .014, 'iron', .82, 4)
    ang = math.pi / 2 if axis == 'x' else 0.0
    h.block((cx, cy, z_beam - .84), (.74, .06, .60), 'timber', ang, .94)
    h.block((cx, cy, z_beam - .80), (.62, .078, .50), 'plaster', ang, 1.07)
    h.bar(at(0, 0, -.74), at(0, 0, -.38), .020, 'gold', 1.24, 4)
    h.bar(at(-.20, 0, -.42), at(.20, 0, -.42), .018, 'gold', 1.24, 4)
    for sx in (-.18, .18):
        h.bar(at(sx, 0, -.42), at(sx, 0, -.60), .011, 'gold', 1.18, 4)
        h.solid(at(sx, 0, -.63), (.072, .052, .028), 'gold', lambda d: 1.28)

def clock_face(w, u, v, r=.32):
    c = w.at(u, v, .032)
    n = 14
    h.face([c + w.d * (r + .05) * math.cos(TAU * k / n) + Z * (r + .05) * math.sin(TAU * k / n) for k in range(n)], 'gold', 1.20, w.n)
    h.face([c + w.n * .014 + w.d * r * math.cos(TAU * k / n) + Z * r * math.sin(TAU * k / n) for k in range(n)], 'plaster', 1.08, w.n)
    for ang, ln in ((1.10, r * .72), (2.75, r * .52)):
        p = c + w.n * .026
        q = p + (w.d * math.cos(ang) + Z * math.sin(ang)) * ln
        m = (w.d * -math.sin(ang) + Z * math.cos(ang)) * .020
        h.quad([p - m, p + m, q + m * .4, q - m * .4], 'iron', .72, w.n)

def merchant_cart(cx, cy, turn=0):
    """Wooden two-wheeled merchant handcart loaded with produce & barrels."""
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((cx, cy, 0)) + m @ Vector((a, b, c2))
    h.block(at(0, 0, .36), (1.02, .68, .10), 'plank', turn, .92)
    for sy in (-.32, .32):
        h.block(at(0, sy, .44), (1.02, .05, .28), 'plank', turn, .90)
    h.block(at(-.49, 0, .44), (.05, .64, .28), 'plank', turn, .90)
    # Pulling shafts
    for sy in (-.22, .22):
        h.bar(at(.48, sy, .40), at(1.06, sy, .28), .028, 'timber', .86, 4)
    # Two spoked wooden wheels
    for sy in (-.38, .38):
        wc = at(-.04, sy, .34)
        for k in range(8):
            a0, a1 = TAU * k / 8, TAU * (k + 1) / 8
            p0 = wc + m @ Vector((.32 * math.cos(a0), 0, .32 * math.sin(a0)))
            p1 = wc + m @ Vector((.32 * math.cos(a1), 0, .32 * math.sin(a1)))
            h.bar(p0, p1, .026, 'timber', .84, 4)
            if k % 2 == 0:
                h.bar(wc, p0, .016, 'timber', .82, 4)
        h.solid(wc, .055, 'iron', lambda d: .82)
    # Cargo inside cart
    h.solid(at(-.22, 0, .62), (.20, .20, .18), 'sand', lambda d: .80 + .22 * d.z)
    h.solid(at(.16, -.10, .60), (.18, .16, .16), 'cloth', lambda d: .90 + .24 * d.z)
    h.solid(at(.18, .14, .60), (.17, .15, .15), 'gold', lambda d: .92 + .24 * d.z)

# =============================================================================
# 1. GRAND CRUCIFORM HEAVY-TIMBER MARKET HALL (โถงตลาดผังกากบาทขนาดใหญ่)
# =============================================================================
ARM = 3.38
HALF = 1.48
ZE = 2.68
ZR = 5.12

# Subtle cobblestone floor plinth across the cruciform market floor
h.block((0, 0, 0), (ARM * 2 + .24, HALF * 2 + .24, .10), 'stone', 0, .94)
h.block((0, 0, 0), (HALF * 2 + .24, ARM * 2 + .24, .10), 'stone', 0, .94)

# Heavy oak posts on carved stone plinths along the cruciform perimeter
post_coords = set()
for px in (-ARM, -2.42, -HALF, HALF, 2.42, ARM):
    for py in (-HALF, HALF):
        post_coords.add((px, py))
for py in (-ARM, -2.42, 2.42, ARM):
    for px in (-HALF, HALF):
        post_coords.add((px, py))

for px, py in sorted(post_coords):
    h.block((px, py, .08), (.32, .32, .26), 'stone', 0, .98)
    h.bar((px, py, .32), (px, py, ZE + .06), .088, 'timber', .90, 6)

# Perimeter tie beams & diagonal timber knee-braces along all 4 arms
for py in (-HALF, HALF):
    h.bar((-ARM - .10, py, ZE), (ARM + .10, py, ZE), .092, 'timber', .92, 6)
    for px in (-ARM, -2.42, -HALF, HALF, 2.42, ARM):
        for sd in (-1, 1):
            if -ARM <= px + sd * .46 <= ARM:
                h.bar((px, py, ZE - .50), (px + sd * .46, py, ZE - .02), .045, 'timber', .86, 4)
for px in (-HALF, HALF):
    h.bar((px, -ARM - .10, ZE), (px, ARM + .10, ZE), .092, 'timber', .92, 6)
    for py in (-ARM, -2.42, -HALF, HALF, 2.42, ARM):
        for sd in (-1, 1):
            if -ARM <= py + sd * .46 <= ARM:
                h.bar((px, py, ZE - .50), (px, py + sd * .46, ZE - .02), .045, 'timber', .86, 4)

# Open king-post gable trusses on all 4 cardinal entrance ends (light & air flow through!)
for px in (-ARM, ARM):
    h.bar((px, -HALF, ZE), (px, HALF, ZE), .082, 'timber', .92, 5)
    h.bar((px, 0, ZE), (px, 0, ZR - .08), .074, 'timber', .90, 5)
    for sy in (-1, 1):
        h.bar((px, sy * HALF * .52, ZE), (px, 0, ZE + 1.15), .050, 'timber', .86, 4)
for py in (-ARM, ARM):
    h.bar((-HALF, py, ZE), (HALF, py, ZE), .082, 'timber', .92, 5)
    h.bar((0, py, ZE), (0, py, ZR - .08), .074, 'timber', .90, 5)
    for sx in (-1, 1):
        h.bar((sx * HALF * .52, py, ZE), (0, py, ZE + 1.15), .050, 'timber', .86, 4)

# Massive intersecting terracotta tiled cross-gable roofs!
h.gable(-ARM, ARM, -HALF, HALF, ZE, ZR, 'x', .30, .28, .08, 'roof', 'plank', (0, 0), 'timber')
h.gable(-HALF, HALF, -ARM, ARM, ZE, ZR, 'y', .30, .28, .08, 'roof', 'plank', (0, 0), 'timber')

# 4 Cardinal hanging golden merchant scales signs + garlands under every entrance gable!
hanging_scales_sign(0, -ARM - .04, ZE, 'y')
hanging_scales_sign(0,  ARM + .04, ZE, 'y')
hanging_scales_sign(-ARM - .04, 0, ZE, 'x')
hanging_scales_sign( ARM + .04, 0, ZE, 'x')

# Decorative golden gable apex finials on all 4 roof peaks!
for fx, fy in ((0, -ARM - .26), (0, ARM + .26), (-ARM - .26, 0), (ARM + .26, 0)):
    h.bar((fx, fy, ZR - .04), (fx, fy, ZR + .52), .028, 'gold', 1.22, 5)
    h.solid((fx, fy, ZR + .55), .062, 'gold', lambda d: 1.30)

# =============================================================================
# 2. CENTRAL GRAND MARKET CLOCK & SCALES SPIRE (หอนาฬิกาและหอระฆังตลาดกลาง)
# =============================================================================
TZ0 = ZR - .25
TZ1 = TZ0 + 1.65
WT = h.timber_box(-.86, .86, -.86, .86, TZ0, TZ1, .86, .42)
for w in WT:
    clock_face(w, w.L / 2, .92, .34)
# Open golden bell lantern gallery above the clock stage!
BZ0 = TZ1
BZ1 = BZ0 + 1.02
h.block((0, 0, BZ0), (1.88, 1.88, .12), 'timber', 0, .94)
for dx in (-.68, .68):
    for dy in (-.68, .68):
        h.bar((dx, dy, BZ0 + .10), (dx, dy, BZ1), .058, 'timber', .92, 6)
h.block((0, 0, BZ1), (1.92, 1.92, .10), 'timber', 0, .94)
# Gleaming golden market opening bell suspended inside the lantern!
h.limb([(0, 0, BZ1 - .06), (0, 0, BZ0 + .56), (0, 0, BZ0 + .34)], [.04, .18, .28], 'gold', 10, 1.26)
h.solid((0, 0, BZ0 + .28), .065, 'gold', lambda d: 1.30)
# Steep terracotta spire + Monumental Golden Balance Scales Weathervane at the very top!
S_TOP = BZ1 + 1.55
h.spire(0, 0, .92, BZ1 + .08, S_TOP, 4, .18, 'roof', math.pi / 4, .10)
h.bar((0, 0, S_TOP - .05), (0, 0, S_TOP + .72), .030, 'gold', 1.26, 6)
h.bar((-.36, 0, S_TOP + .52), (.36, 0, S_TOP + .52), .024, 'gold', 1.26, 5)
for sx in (-.34, .34):
    h.bar((sx, 0, S_TOP + .52), (sx, 0, S_TOP + .28), .014, 'gold', 1.22, 4)
    h.solid((sx, 0, S_TOP + .24), (.11, .09, .04), 'gold', lambda d: 1.30)
h.solid((0, 0, S_TOP + .74), .068, 'gold', lambda d: 1.32)

# =============================================================================
# 3. 8 VIBRANT STRIPED MERCHANT STALL AWNINGS (กันสาดผ้าใบลายทาง 8 ผืนรอบทั้ง 4 มุม)
# =============================================================================
AWN_Z = 2.26
# SW Quadrant (Front-Left): Crimson-Cream & Gold-Cream (zero corner overlap!)
striped_awning(Vector((-ARM, -HALF, AWN_Z)), Vector((-HALF - .08, -HALF, AWN_Z)), (0, -1, 0), .96, .44, 'cloth', 'plaster', 7)
striped_awning(Vector((-HALF, -HALF - 1.00, AWN_Z - .06)), Vector((-HALF, -ARM, AWN_Z - .06)), (-1, 0, 0), .96, .42, 'gold', 'plaster', 5)
# SE Quadrant (Front-Right): Teal-Cream & Crimson-Cream
striped_awning(Vector((HALF + .08, -HALF, AWN_Z)), Vector((ARM, -HALF, AWN_Z)), (0, -1, 0), .96, .44, 'shutter', 'plaster', 7)
striped_awning(Vector((HALF, -ARM, AWN_Z - .06)), Vector((HALF, -HALF - 1.00, AWN_Z - .06)), (1, 0, 0), .96, .42, 'cloth', 'plaster', 5)
# NW Quadrant (Back-Left): Teal-Cream & Bloom-Cream
striped_awning(Vector((-HALF - .08, HALF, AWN_Z)), Vector((-ARM, HALF, AWN_Z)), (0, 1, 0), .96, .44, 'shutter', 'plaster', 7)
striped_awning(Vector((-HALF, ARM, AWN_Z - .06)), Vector((-HALF, HALF + 1.00, AWN_Z - .06)), (-1, 0, 0), .96, .42, 'bloom', 'plaster', 5)
# NE Quadrant (Back-Right): Gold-Cream & Teal-Cream
striped_awning(Vector((ARM, HALF, AWN_Z)), Vector((HALF + .08, HALF, AWN_Z)), (0, 1, 0), .96, .44, 'gold', 'plaster', 7)
striped_awning(Vector((HALF, HALF + 1.00, AWN_Z - .06)), Vector((HALF, ARM, AWN_Z - .06)), (1, 0, 0), .96, .42, 'shutter', 'plaster', 5)

# Hanging herb & flower garlands along the main hall beams!
for bx in (-2.95, -2.65, -2.05, -1.75, 1.75, 2.05, 2.65, 2.95):
    for by in (-HALF, HALF):
        h.bar((bx, by, ZE - .04), (bx, by, ZE - .44), .012, 'hay', .90, 4)
        h.solid((bx, by, ZE - .48), (.060, .060, .12), R.choice(['leaf', 'gold', 'bloom', 'cloth']), lambda d: .85 + .25 * d.z)

# =============================================================================
# 4. BUSTLING OVERFLOWING MARKET STALLS, GOODS & MERCHANT CART (4 มุม + กลางโถง)
# =============================================================================
# SW Quadrant: Bakery & Fresh Produce Stalls
stall_table(-2.45, -2.08, 1.24, .56, 0.04)
bread_display(-2.45, -2.08, .66, 0.04)
stall_table(-2.08, -2.92, 1.16, .52, math.pi / 2 - .05)
fruit_crate(-2.08, -3.22, .66, 'cloth', .05)
fruit_crate(-2.08, -2.86, .66, 'leaf', -.04)
fruit_crate(-2.08, -2.52, .66, 'gold', .06)

# SE Quadrant: Silk Cloth Bolts & Fresh Fish Stalls
stall_table(2.45, -2.08, 1.24, .56, -0.04)
cloth_bolts(2.45, -2.08, .66, -0.04)
stall_table(2.08, -2.92, 1.16, .52, math.pi / 2 + .04)
fish_display(2.08, -2.92, .66, math.pi / 2 + .04)

# NW Quadrant: Orchard Fruit & Spice Bazaar Stalls
stall_table(-2.45, 2.08, 1.22, .56, -0.03)
fruit_crate(-2.78, 2.08, .66, 'leaf', .04)
fruit_crate(-2.42, 2.08, .66, 'bloom', -.06)
fruit_crate(-2.06, 2.08, .66, 'gold', .05)
stall_table(-2.08, 2.90, 1.12, .52, math.pi / 2)
cloth_bolts(-2.08, 2.90, .66, math.pi / 2)

# NE Quadrant: Luxury Bakery & Spice/Herb Stalls
stall_table(2.45, 2.08, 1.22, .56, 0.03)
cloth_bolts(2.45, 2.08, .66, 0.03)
stall_table(2.08, 2.90, 1.12, .52, math.pi / 2)
bread_display(2.08, 2.90, .66, math.pi / 2)

# Central Grand Pavilion Inner Counters (visible straight down all 4 wide market avenues!)
for sx, sy, col1, col2 in ((-2.20, 0, 'cloth', 'gold'), (2.20, 0, 'leaf', 'bloom'),
                            (0, -1.85, 'gold', 'cloth'), (0, 1.85, 'shutter', 'gold')):
    turn = 0 if abs(sx) > 1 else math.pi / 2
    stall_table(sx, sy, 1.08, .50, turn)
    if turn == 0:
        fruit_crate(sx - .24, sy, .66, col1, .04)
        fruit_crate(sx + .24, sy, .66, col2, -.05)
    else:
        fruit_crate(sx, sy - .24, .66, col1, .05)
        fruit_crate(sx, sy + .24, .66, col2, -.04)

# Central octagonal Market Fountain / Stone Exchange Pillar right in the crossing!
h.block((0, 0, .10), (.88, .88, .22), 'stone', math.pi / 4, .98)
h.limb([(0, 0, .30), (0, 0, 1.28)], [.22, .16], 'sand', 8, 1.02)
h.solid((0, 0, 1.38), (.20, .20, .18), 'gold', lambda d: 1.24)

# Wooden merchant handcart parked at front-left courtyard + barrels, crates & grain sacks!
merchant_cart(-3.18, -3.18, .58)
for bx, by in ((3.25, -3.12), (3.48, -2.72), (-3.35, 3.12), (3.32, 3.05)):
    h.barrel(bx, by, .23, .52)
crate(h, 3.22, -3.52, 0, .46, .14)
crate(h, 3.22, -3.52, .46, .34, -.18)
crate(h, -3.28, 2.52, 0, .46, -.12)
crate(h, 3.35, 2.48, 0, .46, .16)
for sx, sy, sr, col in ((-.92, -3.28, .22, 'sand'), (-.64, -3.44, .20, 'hay'),
                        (.92, -3.28, .22, 'hay'), (.92, 3.28, .22, 'sand'), (-.92, 3.28, .21, 'hay')):
    h.solid((sx, sy, sr * .85), (sr, sr * .92, sr * 1.04), col, lambda d: .74 + .26 * d.z, ICO1, .12)
    h.limb([(sx, sy, sr * 1.62), (sx, sy, sr * 2.08)], [sr * .26, sr * .40], col, 6, .94)

h.done()
