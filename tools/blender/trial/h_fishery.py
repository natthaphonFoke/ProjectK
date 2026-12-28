# --- h_fishery (3 x 3): กระท่อมประมงและลานตากปลา (ชุด A — ต้นน้ำอาหารสำหรับตลาด)
# รูปทรงใหญ่ 3 ก้อน:
#   1) กระท่อมชาวประมงไม้-หินบนชานไม้ยกเตี้ย (ไม่ใส่น้ำ) หลังคาจั่วสีฟ้าหินชนวนน้ำทะเลหม่น (ROOF='4e6e7c') + หน้าต่างหลังคา + ปล่องหิน
#   2) ราวไม้ตากปลาเค็มขนาดใหญ่หน้าชานแขวนปลาเงิน-ฟ้าเรียงเป็นแถว + แหอวนพาดราว
#   3) เรือพายไม้คว่ำ/วางบนม้าไม้ข้างกระท่อม พร้อมไม้พาย คันเบ็ดพิงผนัง ถังปลา และตะกร้าปลาสด
# สัดส่วนผนังต่อหลังคา: ชานไม้สูง 0.30, ผนังกระท่อมถึง 2.15, หลังคาจั่วฟ้าทะเลถึง 3.95, ปล่องถึง 4.55
# จุดเด่นที่จำได้จากไกล: กระท่อมชานไม้หลังคาฟ้าทะเล + เรือพายไม้ข้างบ้าน + ราวตากปลาเงินเรียงแถว + ถังปลาและแหอวน
# ของเล็กเล่าเรื่อง: เรือพาย+พาย, ราวตากปลา 7 ตัว, แหอวนพาดราว, คันเบ็ด 3 คัน, ถังไม้ล้นปลาสด, โคมไฟชาวประมง

ROOF = '4e6e7c'
SHUTTER = 'a85848'

h = House('h_fishery')

# =============================================================================
# HELPERS
# =============================================================================
def warm_lamp(w, u, v):
    h.bar(w.at(u, v, 0), w.at(u, v, .20), .016, 'iron', .85, 4)
    c = w.at(u, v - .10, .20)
    h.block(c - Z * .06, (.10, .10, .13), 'gold', 0, 1.46)
    h.solid(c + Z * .01, (.045, .045, .055), 'cloth', lambda d: 1.42)
    h.block(c + Z * .07, (.14, .14, .03), 'iron', 0, .82)

def hanging_fish(x, y, z_top, scale=1.0):
    """Drying silver-slate fish hanging vertically by its tail."""
    s = scale
    h.bar((x, y, z_top), (x, y, z_top - .10 * s), .008, 'hay', .90, 4)
    # Tail fin
    h.quad([Vector((x - .05 * s, y, z_top - .08 * s)), Vector((x + .05 * s, y, z_top - .08 * s)),
            Vector((x + .018 * s, y, z_top - .16 * s)), Vector((x - .018 * s, y, z_top - .16 * s))],
           'slate', .95, Vector((0, -1, 0)))
    # Plump tapered fish body (silver-blue slate + pale belly)
    h.limb([(x, y, z_top - .16 * s), (x, y, z_top - .30 * s), (x, y, z_top - .46 * s), (x, y, z_top - .54 * s)],
           [.026 * s, .062 * s, .054 * s, .016 * s], 'slate', 6, 1.12)
    h.solid((x, y - .025 * s, z_top - .34 * s), (.035 * s, .028 * s, .11 * s), 'plaster', lambda d: 1.08)

def rowboat(cx, cy, cz, turn=0.22):
    """Charming curved wooden fisherman's rowboat resting on sawhorses."""
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((cx, cy, cz)) + m @ Vector((a, b, c2))
    # Twin timber sawhorses under the boat
    for sx in (-.48, .48):
        h.bar(at(sx, -.26, -.28), at(sx, 0, .02), .030, 'timber', .85, 4)
        h.bar(at(sx,  .26, -.28), at(sx, 0, .02), .030, 'timber', .85, 4)
        h.bar(at(sx, -.28, -.02), at(sx, .28, -.02), .032, 'timber', .88, 4)
    # Ribbed wooden hull (bow -> mid -> stern)
    stations = [(-.96, .04, .06, .34), (-.58, .30, .00, .28), (0.0, .40, -.02, .26), (.58, .30, .00, .28), (.92, .12, .06, .32)]
    for (x0, w0, b0, t0), (x1, w1, b1, t1) in zip(stations, stations[1:]):
        for sd in (-1, 1):
            p0, p1 = at(x0, sd * w0 * .55, b0), at(x1, sd * w1 * .55, b1)
            q0, q1 = at(x0, sd * w0, t0), at(x1, sd * w1, t1)
            n = (p1 - p0).cross(q0 - p0).normalized()
            if n.y * sd < 0:
                n = -n
            h.quad([p0, p1, q1, q0], 'plank', .92 + .06 * (sd > 0), n)
            h.quad([q0, q1, p1, p0], 'timber', .68, -n)
            # Gunwale rim trim
            h.bar(q0, q1, .024, 'roof', 1.02, 4)
        # Hull bottom planks
        h.quad([at(x0, -w0 * .55, b0), at(x1, -w1 * .55, b1), at(x1, w1 * .55, b1), at(x0, w0 * .55, b0)], 'timber', .72, Z)
    # 2 wooden thwarts (benches) + pair of oars resting inside
    for bx in (-.28, .26):
        h.block(at(bx, 0, .18), (.16, .66, .035), 'plank', turn, .98)
    for oy in (-.12, .12):
        h.bar(at(-.72, oy, .26), at(.78, oy * .6, .28), .018, 'hay', .96, 4)
        h.block(at(.78, oy * .6, .27), (.24, .08, .02), 'plank', turn, 1.02)

# =============================================================================
# 1. LOW TIMBER WHARF DECK & FISHERMAN'S COTTAGE (ชานไม้เตี้ยและกระท่อมประมง)
# =============================================================================
DZ = 0.28
# Sturdy low wharf pilings & weathered plank deck (left-to-center, no water!)
h.block((-0.45, 0.05, DZ - .08), (4.20, 3.60, .10), 'plank', 0, .92)
for px in (-2.42, -1.10, 0.22, 1.52):
    for py in (-1.62, 0.05, 1.72):
        h.bar((px, py, 0), (px, py, DZ + .02), .085, 'timber', .84, 6)
# Corner mooring bollards on front deck edge
for bx in (-2.38, -0.78, 1.48):
    h.bar((bx, -1.62, DZ), (bx, -1.62, DZ + .44), .085, 'timber', .88, 7)
    h.limb([(bx, -1.62, DZ + .24), (bx, -1.62, DZ + .32)], [.10, .10], 'hay', 8, .96)
# 2 wooden deck steps leading onto front porch
h.block((-0.88, -1.88, 0), (1.10, .34, .16), 'plank', 0, .95)

# Fisherman's stone-and-plank cottage perched on back-left of deck
CX0, CX1 = -2.25, 0.45
CY0, CY1 = -0.35, 1.65
h.stone_box(CX0, CX1, CY0, CY1, DZ, DZ + .62, 'stone', 5, 'sand')
W = h.plank_box(CX0 + .03, CX1 - .03, CY0 + .03, CY1 - .03, DZ + .62, 2.24, 'plank')
h.gable(CX0 + .03, CX1 - .03, CY0 + .03, CY1 - .03, 2.24, 3.98, 'x', .28, .24, .08, 'roof', 'timber', (1, 1), 'timber')

# Front roof dormer + seaside stone chimney
h.dormer(-0.90, -0.20, 0.60, 2.68, .60, .48, False)
h.chimney(-1.72, 1.05, 2.55, 4.55, .38, 'stone')

# Cottage door, shuttered coastal windows, attic gable windows & warm fisherman's lamp
h.door(W[0], 1.15, .74, 1.32, 'timber', False, True)
warm_lamp(W[0], 1.68, 1.18)
h.window(W[0], .48, .38, .38, .50, True, True)
h.window(W[0], 2.15, .38, .38, .50, True, False)
h.window(W[1], .96, .38, .42, .52, True, True)
h.window(W[3], .96, .38, .42, .52, True, False)
for u in (.72, 1.92):
    h.window(W[2], u, .38, .42, .52, True, False)
for g in (h.gables[0], h.gables[1]):
    h.window(g, g.L / 2, .28, .34, .44, False, False)

# Side lean-to net/gear shed porch overhanging front-right of cottage!
h.shed(W[1], .08, 1.85, .95, 1.48, 1.12, 'roof', True, DZ, .22)

# =============================================================================
# 2. FISH DRYING RACK & DRAPED FISHING NETS (ราวตากปลาและแหอวน)
# =============================================================================
RX0, RX1, RY = -2.28, -1.06, -1.24
h.bar((RX0, RY, DZ), (RX0, RY, DZ + 1.32), .045, 'timber', .88, 5)
h.bar((RX1, RY, DZ), (RX1, RY, DZ + 1.32), .045, 'timber', .88, 5)
h.bar((RX0 - .08, RY, DZ + 1.24), (RX1 + .08, RY, DZ + 1.24), .036, 'timber', .92, 5)
for i in range(6):
    fx = RX0 + .14 + (RX1 - RX0 - .28) * i / 5
    hanging_fish(fx, RY, DZ + 1.22, R.uniform(.86, 1.08))

# Draped woven fishing net hanging along front-right deck rail!
h.bar((0.15, -1.55, DZ), (0.15, -1.55, DZ + .82), .040, 'timber', .88, 5)
h.bar((1.38, -1.55, DZ), (1.38, -1.55, DZ + .82), .040, 'timber', .88, 5)
h.bar((0.12, -1.55, DZ + .78), (1.42, -1.55, DZ + .78), .032, 'timber', .92, 5)
h.cloth((0.20, -1.56, DZ + .76), (1.32, -1.56, DZ + .76), .62, 'sand', .12, .94, (0, -1, .2), 5)

# =============================================================================
# 3. ROWBOAT ON SAWHORSES, FISHING RODS & FISH BARRELS (เรือพาย คันเบ็ด ถังปลา)
# =============================================================================
rowboat(1.92, -0.58, .32, 1.38)

# 3 slender bamboo/wood fishing rods leaning beside cottage door!
for idx, (rx, off) in enumerate(((0.52, -.12), (0.62, -.06), (0.72, -.02))):
    h.bar((rx, -0.58 + off, DZ), (rx - .12, -0.35, DZ + 1.72 + .12 * idx), .014, 'hay', .96, 4)

# Overflowing fish barrels & crates on the wharf deck
for bx, by in ((0.85, 0.35), (1.28, 0.58), (-2.12, -0.62)):
    h.barrel(bx, by, .21, .46)
    # Silver fish tails peeking out the top of the fish barrel!
    for k in range(3):
        h.solid((bx + R.uniform(-.08, .08), by + R.uniform(-.08, .08), .52), (.04, .09, .05), 'slate', lambda d: 1.12)
crate(h, 0.88, -0.18, DZ, .44, .15)
crate(h, 0.88, -0.18, DZ + .44, .30, -.20)

# Ivy & coastal grass/shrubs on back corners
h.ivy(W[2], .48, 1.65, .36, 3, .068)
h.ivy(W[3], .35, 1.60, .34, 3, .068)
h.shrub(-2.45, 1.75, .24, 10, 'plaster')
h.shrub( 1.85, 1.45, .25, 10, 'gold')

h.done()
