# --- h_winery (3 x 3): โรงหมักไวน์และไร่องุ่น (ชุด C — แปรรูปองุ่นเป็นไวน์หรูสำหรับโรงเตี๊ยม โรงละคร และคฤหาสน์)
# รูปทรงใหญ่ 3 ก้อน:
#   1) เรือนโรงหมักไวน์สไตล์ยุโรปหิน-ปูนครีมด้านหลังซ้าย หลังคากระเบื้องสีไวน์แดงเบอร์กันดี (ROOF='7d4454') มีประตูโค้งห้องเก็บไวน์และปล่องหิน
#   2) แปลงค้างองุ่นไม้ 2 แถวด้านขวาหน้า ปกคลุมด้วยใบองุ่นเขียวและพวงองุ่นสีม่วงแดงห้อยระย้า
#   3) แท่นคั้นองุ่นเกลียวไม้ขนาดใหญ่เต็มไปด้วยองุ่นม่วงด้านหน้าซ้าย และถังบ่มไวน์ไม้โอ๊คยักษ์วางนอนซ้อน 3 ถังบนขาตั้ง
# สัดส่วนผนังต่อหลังคา: ผนังเรือนสูง 2.18, หลังคาจั่วสีไวน์ถึง 3.92, ปล่องถึง 4.48
# จุดเด่นที่จำได้จากไกล: หลังคาสีไวน์แดงเบอร์กันดี + แถวค้างองุ่น 2 แถวลูกดก + แท่นคั้นไวน์เกลียวไม้ + ถังบ่มไวน์ยักษ์ 3 ถัง
# ของเล็กเล่าเรื่อง: แท่นคั้นองุ่นเกลียวไม้, ถังบ่มไวน์ยักษ์ 3 ถัง, ค้างองุ่น 2 แถว, ตะกร้าองุ่นม่วง, เถาองุ่นเลื้อยผนัง

ROOF = '7d4454'
SHUTTER = '5d7250'

h = House('h_winery')

# =============================================================================
# HELPERS
# =============================================================================
def vine_trellis(x0, x1, y, height=1.22):
    """Wooden vineyard trellis draped with lush green vine foliage & purple grape clusters."""
    for tx in (x0, (x0 + x1) / 2, x1):
        h.bar((tx, y, 0), (tx, y, height), .038, 'timber', .86, 5)
    for vz in (.42, .82, height - .04):
        h.bar((x0 - .04, y, vz), (x1 + .04, y, vz), .022, 'timber', .90, 4)
    # Lush horizontal vine foliage canopy
    n_seg = 12
    for i in range(n_seg):
        vx = x0 + (x1 - x0) * (i + .5) / n_seg
        for k in range(4):
            p = Vector((vx + R.uniform(-.12, .12), y + R.uniform(-.18, .18), R.uniform(.46, height + .14)))
            h.dab(p, Vector((R.gauss(0, .5), R.gauss(0, .8), .6)).normalized(), .105, .078,
                  'leaf', R.uniform(.60, 1.02), Vector((0, -.3, 1)), None, 6, .25)
        # Hanging purple-burgundy grape clusters under the trellis wire!
        if i % 2 == 0:
            gy = y + (.14 if i % 4 == 0 else -.14)
            gz = R.uniform(.56, .88)
            for j in range(4):
                h.solid((vx + R.uniform(-.04, .04), gy + R.uniform(-.03, .03), gz - j * .045),
                        (.048 - j * .006, .048 - j * .006, .048 - j * .006), 'roof', lambda d: .86 + .25 * d.z)

def giant_cask(cx, cy, cz, r=.34, length=.86, axis='x'):
    """Horizontal giant oak wine cask bound with iron hoops resting on timber chocks."""
    k = 12
    if axis == 'x':
        pts = [(cx - length / 2, cy, cz + r), (cx, cy, cz + r), (cx + length / 2, cy, cz + r)]
        h.limb(pts, [r * .84, r, r * .84], 'timber', k, .94)
        for ox in (-.24, .24):
            h.limb([(cx + ox - .03, cy, cz + r), (cx + ox + .03, cy, cz + r)], [r * .97, r * .97], 'iron', k, .82)
            h.block((cx + ox, cy, cz), (.10, r * 1.65, .14), 'timber', 0, .82)
        for ex, nx in ((cx - length / 2, -1), (cx + length / 2, 1)):
            h.face([Vector((ex, cy + r * .82 * math.cos(TAU * i / k), cz + r + r * .82 * math.sin(TAU * i / k))) for i in range(k)],
                   'plank', .92, Vector((nx, 0, 0)))
    else:
        pts = [(cx, cy - length / 2, cz + r), (cx, cy, cz + r), (cx, cy + length / 2, cz + r)]
        h.limb(pts, [r * .84, r, r * .84], 'timber', k, .94)
        for oy in (-.24, .24):
            h.limb([(cx, cy + oy - .03, cz + r), (cx, cy + oy + .03, cz + r)], [r * .97, r * .97], 'iron', k, .82)
            h.block((cx, cy + oy, cz), (r * 1.65, .10, .14), 'timber', 0, .82)
        for ey, ny in ((cy - length / 2, -1), (cy + length / 2, 1)):
            h.face([Vector((cx + r * .82 * math.cos(TAU * i / k), ey, cz + r + r * .82 * math.sin(TAU * i / k))) for i in range(k)],
                   'plank', .92, Vector((0, ny, 0)))

def grape_press(cx, cy):
    """Traditional medieval wooden screw grape press vat overflowing with purple grapes."""
    r, hv = .44, .54
    h.limb([(cx, cy, 0), (cx, cy, hv)], [r * .92, r], 'plank', 12, .94)
    for fz in (.22, .76):
        h.limb([(cx, cy, hv * fz - .025), (cx, cy, hv * fz + .025)], [r * .99, r * .99], 'iron', 12, .82)
    # Mound of crushed purple grapes inside the press vat!
    disc(h, cx, cy, hv - .02, r * .88, 'roof', .92, 12)
    for k in range(10):
        h.solid((cx + R.uniform(-.26, .26), cy + R.uniform(-.26, .26), hv + .02), (.07, .07, .05), 'roof', lambda d: .95)
    # Heavy overhead timber screw press yoke & turning lever bar!
    for sx in (-.52, .52):
        h.bar((cx + sx, cy, 0), (cx + sx, cy, 1.38), .055, 'timber', .88, 5)
    h.bar((cx - .60, cy, 1.32), (cx + .60, cy, 1.32), .075, 'timber', .92, 5)
    h.bar((cx, cy, hv + .05), (cx, cy, 1.56), .052, 'timber', .96, 6)
    h.bar((cx - .44, cy, 1.12), (cx + .44, cy, 1.12), .028, 'plank', 1.00, 4)

# =============================================================================
# 1. TUSCAN-STORYBOOK WINERY HOUSE & CELLAR (เรือนโรงหมักไวน์หลังคาสีไวน์แดง)
# =============================================================================
WX0, WX1 = -2.35, 0.35
WY0, WY1 = -0.15, 2.02
WZ1 = 2.24
WRIDGE = 4.02

B = h.stone_box(WX0, WX1, WY0, WY1, 0, .92, 'stone', 5, 'sand')
W = h.stone_box(WX0 + .02, WX1 - .02, WY0 + .02, WY1 - .02, .92, WZ1, 'plaster', 2, 'sand')
h.gable(WX0 + .02, WX1 - .02, WY0 + .02, WY1 - .02, WZ1, WRIDGE, 'x', .28, .24, .07, 'roof', 'plaster', (1, 1), 'timber')
h.chimney(-1.72, 1.38, 2.60, 4.55, .38, 'sand')
h.dormer(-0.98, -0.05, 0.85, 2.68, .60, .48, False)

# Wide arched stone wine-cellar double doors + shuttered windows with flower boxes
h.door(B[0], 1.18, .96, 1.52, 'stone', True, True)
h.window(W[0], 2.12, .24, .44, .56, True, True)
h.window(W[1], 1.05, .24, .44, .56, True, True)
h.window(W[3], 1.05, .24, .44, .56, True, True)
for u in (.78, 1.92):
    h.window(W[2], u, .24, .44, .56, True, True)
for g in (h.gables[0], h.gables[1]):
    h.window(g, g.L / 2, .26, .36, .46, False, False)

# Side timber barrel-aging pergola on right side (+X) of winery
h.shed(W[1], .10, W[1].L - .10, .38, .92, 1.18, 'roof', True, 0, .22)

# =============================================================================
# 2. TWO LUSH VINEYARD TRELLIS ROWS (ค้างองุ่น 2 แถวลูกดก)
# =============================================================================
vine_trellis( 0.65, 2.38, -1.68, 1.20)
vine_trellis( 0.65, 2.38, -0.78, 1.20)

# =============================================================================
# 3. GIANT GRAPE PRESS & STACKED OAK WINE CASKS (แท่นคั้นองุ่น + ถังบ่มไวน์ยักษ์ 3 ถัง)
# =============================================================================
grape_press(-1.42, -1.48)

# 3 stacked giant horizontal oak wine casks resting under the side aging pergola!
giant_cask(1.02, 0.48, 0, .32, .84, 'x')
giant_cask(1.02, 1.32, 0, .32, .84, 'x')
giant_cask(1.02, 0.90, .60, .30, .80, 'x')

# Harvest baskets brimming with purple grapes out front!
for bx, by in ((-0.42, -1.32), (0.12, -1.58)):
    h.limb([(bx, by, 0), (bx, by, .26)], [.16, .20], 'hay', 8, .92)
    for k in range(7):
        h.solid((bx + R.uniform(-.12, .12), by + R.uniform(-.12, .12), R.uniform(.26, .34)),
                (.055, .055, .052), 'roof', lambda d: .92 + .24 * d.z)

# Lush grapevines climbing up the winery stone walls!
h.ivy(B[3], .40, 2.05, .36, 4, .068)
h.ivy(B[2], .75, 2.05, .44, 4, .068)
h.shrub(-2.48, 1.88, .24, 12, 'bloom')

h.done()
