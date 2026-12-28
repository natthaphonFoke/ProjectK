# --- h_orchard (3 x 3): สวนผลไม้และโรงคัดผลไม้ (ชุด A — ต้นน้ำอาหารสำหรับตลาด)
# รูปทรงใหญ่ 3 ก้อน:
#   1) กระท่อมเก็บและคัดผลไม้หิน-โครงไม้ที่มุมหลังซ้าย หลังคาเขียวมอส/มะกอกอุ่น (ROOF='7b7e48') พร้อมเพิงคัดผลไม้และบันไดไม้พิงชายคา
#   2) ต้นผลไม้พุ่มจิ๋วแบบภาพวาด 3 ต้น (ต้นแอปเปิลแดง 2 ต้น + ต้นลูกแพร์/ส้มทอง 1 ต้น) ออกลูกดกสีแดง-ทองบนพุ่มใบแต้มพู่กัน
#   3) รั้วไม้เตี้ยล้อมมุมสวน โต๊ะไม้คัดแยกผลไม้ และตะกร้า/ลังล้นแอปเปิลแดงกับผลไม้ทอง
# สัดส่วนผนังต่อหลังคา: กระท่อมผนังสูง 1.85 หลังคาถึง 3.25; ต้นผลไม้จิ๋วสูง 2.45–2.95 (ขนาดสวนผลไม้จิ๋ว ไม่ใช่ต้นไม้ยักษ์)
# จุดเด่นที่จำได้จากไกล: หมู่ต้นผลไม้จิ๋วลูกแดง-ทอง 3 ต้น + กระท่อมหลังคามอสมีบันไดเก็บผลไม้พิง + ลังแอปเปิลแดงสด
# ของเล็กเล่าเรื่อง: บันไดไม้เก็บผลไม้ 2 อัน, โต๊ะคัดผลไม้, ลังแอปเปิล 4 ลัง, ถังน้ำหมักไซเดอร์, รั้วไม้เตี้ย

ROOF = '7b7e48'
SHUTTER = 'a65644'

h = House('h_orchard')

# =============================================================================
# HELPERS
# =============================================================================
def orchard_tree(cx, cy, h_trunk=1.08, r_crown=.76, fruit_col='cloth'):
    """Charming miniature storybook dwarf fruit tree laden with bright painted fruit."""
    # Gently leaning gnarled trunk + 3 short upper branches
    lean_x, lean_y = R.uniform(-.08, .08), R.uniform(-.08, .08)
    top_t = Vector((cx + lean_x, cy + lean_y, h_trunk))
    h.limb([(cx, cy, 0), (cx + lean_x * .4, cy + lean_y * .4, h_trunk * .55), top_t],
           [.14, .11, .085], 'timber', 7, .88)
    for k in range(3):
        ang = TAU * k / 3 + R.uniform(-.3, .3)
        bt = top_t + Vector((math.cos(ang) * .34, math.sin(ang) * .34, .36))
        h.bar(top_t - Z * .10, bt, .042, 'timber', .86, 4)
    # Soft painterly foliage core + impressionistic brushstroke leaf dabs
    cc = top_t + Z * (r_crown * .75)
    h.solid(cc, (r_crown * .82, r_crown * .82, r_crown * .72), 'leaf', lambda d: .58 + .32 * d.z, ICO1, .14)
    for i in range(62):
        d = Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(.25, .85))).normalized()
        p = cc + Vector((d.x * r_crown, d.y * r_crown, d.z * r_crown * .82))
        h.dab(p, d + Z * .3, R.uniform(.11, .17), .095, 'leaf', .62 + .46 * max(0, d.z) + R.uniform(-.06, .08), d + Z * .4, None, 6, .25)
    # Bright ripening fruit orbs hanging cleanly on outer canopy surface!
    for i in range(15):
        ang = TAU * i / 15 + R.uniform(-.15, .15)
        el = R.uniform(-.25, .65)
        d = Vector((math.cos(ang) * math.cos(el), math.sin(ang) * math.cos(el), math.sin(el)))
        fp = cc + Vector((d.x * r_crown * .94, d.y * r_crown * .94, d.z * r_crown * .78))
        h.solid(fp, (.068, .068, .064), fruit_col, lambda q: .92 + .28 * q.z)

def wooden_ladder(p_bot, p_top, width=.32, rungs=6):
    d = (p_top - p_bot).normalized()
    side = d.cross(Z).normalized() * (width / 2)
    h.bar(p_bot - side, p_top - side, .022, 'plank', .92, 4)
    h.bar(p_bot + side, p_top + side, .022, 'plank', .92, 4)
    for i in range(1, rungs + 1):
        t = i / (rungs + 1)
        m = p_bot.lerp(p_top, t)
        h.bar(m - side, m + side, .016, 'hay', .96, 4)

def fruit_basket(x, y, z=0, col='cloth', r=.21):
    """Woven harvest basket brimming with apples or golden pears."""
    h.limb([(x, y, z), (x, y, z + .26)], [r * .78, r], 'hay', 9, .92)
    h.limb([(x, y, z + .24), (x, y, z + .28)], [r * 1.05, r * 1.02], 'plank', 9, .96)
    for k in range(8):
        p = Vector((x + R.uniform(-r * .65, r * .65), y + R.uniform(-r * .65, r * .65), z + R.uniform(.26, .34)))
        h.solid(p, (.058, .058, .054), col, lambda d: .90 + .28 * d.z)

# =============================================================================
# 1. RUSTIC ORCHARD PICKER'S SHED (กระท่อมเก็บและคัดผลไม้มุมหลังซ้าย)
# =============================================================================
SX0, SX1 = -2.42, -0.26
SY0, SY1 = 0.08, 2.02
h.stone_box(SX0, SX1, SY0, SY1, 0, .58, 'stone', 5, 'sand')
W = h.timber_box(SX0 + .03, SX1 - .03, SY0 + .03, SY1 - .03, .58, 1.95, .74, .45)
h.gable(SX0 + .03, SX1 - .03, SY0 + .03, SY1 - .03, 1.95, 3.38, 'x', .26, .22, .07, 'roof', 'timber', (1, 1), 'timber')

# Cozy front sorting porch awning + door + shuttered windows
h.shed(W[0], .08, W[0].L - .08, .85, 1.32, .85, 'roof', True, 0, .22)
h.door(W[0], .78, .70, 1.28, 'timber', True, True)
h.window(W[0], 1.56, .42, .38, .48, True, True)
h.window(W[1], .94, .42, .38, .48, True, True)
h.window(W[3], .94, .42, .38, .48, True, False)
h.window(W[2], 1.05, .42, .42, .48, True, False)
h.window(h.gables[0], h.gables[0].L / 2, .22, .32, .40, False, False)
h.window(h.gables[1], h.gables[1].L / 2, .22, .32, .40, False, False)

# =============================================================================
# 2. THREE MINIATURE FRUIT ORCHARD TREES (หมู่ต้นผลไม้จิ๋ว 3 ต้น)
# =============================================================================
orchard_tree( 1.48,  1.22, 1.12, .78, 'cloth')   # red apple tree (back-right)
orchard_tree( 1.52, -1.02, 1.02, .74, 'gold')    # golden pear/peach tree (front-right)
orchard_tree(-1.38, -1.36, 1.00, .72, 'cloth')   # red apple tree (front-left)

# Wooden fruit-picking ladders leaning on the apple tree & shed roof!
wooden_ladder(Vector((1.02, 0.58, 0)), Vector((1.36, 1.05, 1.72)), .30, 6)
wooden_ladder(Vector((-2.62, 0.72, 0)), Vector((-2.35, 0.72, 2.02)), .32, 6)

# =============================================================================
# 3. FRUIT SORTING TABLE, HARVEST BASKETS, CIDER BARRELS & FENCE
# =============================================================================
# Wooden fruit-sorting table right in front of the shed
h.block((0.18, -0.52, .56), (.98, .48, .06), 'plank', .10, .96)
for sx in (-.40, .40):
    for sy in (-.18, .18):
        p = Vector((0.18, -0.52, 0)) + Matrix.Rotation(.10, 3, 'Z') @ Vector((sx, sy, 0))
        h.bar(p, p + Z * .56, .028, 'timber', .86, 4)
# Sorted apple & pear crates on top of the table
for ox, col in ((-.24, 'cloth'), (.24, 'gold')):
    p = Vector((0.18, -0.52, .62)) + Matrix.Rotation(.10, 3, 'Z') @ Vector((ox, 0, 0))
    h.block(p, (.38, .34, .14), 'plank', .10, .92)
    for k in range(8):
        h.solid(p + Vector((R.uniform(-.13, .13), R.uniform(-.11, .11), R.uniform(.14, .20))),
                (.052, .052, .048), col, lambda d: .90 + .28 * d.z)

# Overflowing harvest baskets & cider barrels!
fruit_basket(-0.48, -1.22, 0, 'cloth', .22)
fruit_basket( 0.05, -1.38, 0, 'gold',  .20)
fruit_basket( 0.86, -1.68, 0, 'cloth', .21)
h.barrel(-0.08, 1.38, .22, .48)
h.barrel( 0.36, 1.62, .20, .44)

# Low rustic wooden split-rail fence framing the orchard perimeter (leaves front entry open!)
h.fence([(-2.55, -0.25), (-2.55, -2.35), (-0.45, -2.35)], .50)
h.fence([(0.65, -2.35), (2.52, -2.35), (2.52, 2.25), (0.05, 2.25)], .50)

h.ivy(W[2], .45, 1.35, .36, 3, .068)
h.shrub(-2.50, 2.08, .22, 10, 'bloom')

h.done()
