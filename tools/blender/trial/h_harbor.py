# --- h_harbor (3 x 3): ท่าเรือค้าขายและสำนักงานเจ้าท่า (ชุด C — ส่งออก/นำเข้าสินค้าทางน้ำ ไม่มีแผ่นน้ำปลอม)
# รูปทรงใหญ่ 3 ก้อน:
#   1) ชานท่าเรือไม้ขนาดใหญ่บนเสาตอม่อเตี้ยพร้อมหลักผูกเรือและเชือกขด (ไม่ใส่น้ำ วางริมฝั่งของแผนที่ได้เลย)
#   2) สำนักงานเจ้าท่า 2 ชั้นด้านหลังซ้าย หลังคาสีฟ้าหม่นเดินเรือ (ROOF='4a6882') มีหอประภาคารสัญญาณแปดเหลี่ยมมุมหน้าซ้ายสว่างด้วยโคมไฟทองและธงท่าเรือ
#   3) เครนไม้ยกสินค้าท่าเรือขนาดใหญ่ด้านหน้าขวา กำลังห้อยยกลังสินค้ากลางอากาศ + กองลัง ถัง และกระสอบส่งออก
# สัดส่วนผนังต่อหลังคา: ชานท่าเรือสูง 0.34, สำนักงานสูง 3.25 หลังคาถึง 4.85; หอประภาคารถึง 6.45
# จุดเด่นที่จำได้จากไกล: หอประภาคารโคมไฟทอง + เครนท่าเรือห้อยลังสินค้า + ธงเดินเรือ + ชานไม้และกองสินค้าส่งออก
# ของเล็กเล่าเรื่อง: เครนยกสินค้า, ลังห้อยกลางอากาศ, โคมไฟประภาคาร, หลักผูกเรือ 4 ต้น, กองลังและถังสินค้า, กระสอบเครื่องเทศ

ROOF = '4a6882'
SHUTTER = 'b05e42'

h = House('h_harbor')

# =============================================================================
# 1. TIMBER WHARF DECK & MOORING BOLLARDS (ชานท่าเรือไม้เตี้ยและหลักผูกเรือ)
# =============================================================================
DZ = 0.34
h.block((0, 0, DZ - .08), (5.05, 4.45, .10), 'plank', 0, .92)
for px in (-2.42, -0.82, 0.82, 2.42):
    for py in (-2.12, 0.0, 2.12):
        h.bar((px, py, 0), (px, py, DZ + .02), .095, 'timber', .84, 6)
# Heavy harbor mooring bollards with coiled hemp mooring ropes along front wharf edge!
for bx in (-2.34, -0.68, 0.96, 2.34):
    h.bar((bx, -2.08, DZ), (bx, -2.08, DZ + .46), .095, 'timber', .88, 7)
    h.limb([(bx, -2.08, DZ + .20), (bx, -2.08, DZ + .32)], [.115, .112], 'hay', 8, .96)
# Wide wooden ramp/steps on front center
h.block((0.12, -2.38, 0), (1.28, .36, .18), 'plank', 0, .95)

# =============================================================================
# 2. HARBOR MASTER'S CUSTOMHOUSE & BEACON LIGHTHOUSE TURRET (สำนักงานเจ้าท่า + ประภาคาร)
# =============================================================================
HX0, HX1 = -2.28, 0.52
HY0, HY1 = -0.35, 1.98
GZ1 = 2.02
UZ1 = 3.28
HRIDGE = 4.92

B = h.stone_box(HX0, HX1, HY0, HY1, DZ, GZ1, 'stone', 4, 'sand')
W = h.timber_box(HX0 - .06, HX1 + .06, HY0 - .06, HY1 + .06, GZ1, UZ1, .84, .46)
h.gable(HX0 - .06, HX1 + .06, HY0 - .06, HY1 + .06, UZ1, HRIDGE, 'x', .26, .22, .06, 'roof', 'timber', (1, 1), 'timber')
h.dormer(-0.72, -0.25, 0.65, 3.68, .60, .48, False)

# Customhouse arched warehouse door, shuttered windows, and attic windows
h.door(B[0], 1.72, .88, 1.46, 'sand', False, True)
h.window(B[1], 1.15, .58, .44, .54, False, False, False, 'sand')
for u in (.85, 1.98):
    h.window(B[2], u, .58, .44, .54, False, False, False, 'sand')
    h.window(W[2], u, .38, .44, .52, True, False)
for u in (1.15, 2.22):
    h.window(W[0], u, .38, .44, .52, True, True)
h.window(W[1], 1.18, .38, .44, .52, True, True)
h.window(W[3], 1.18, .38, .44, .52, True, False)
for g in (h.gables[0], h.gables[1]):
    h.window(g, g.L / 2, .26, .36, .46, False, False)

# Corner Octagonal Signal Lighthouse Turret at front-left (-2.02, -0.45)!
LCX, LCY, LR = -1.92, -0.52, 0.72
tower(h, LCX, LCY, LR, DZ, 4.18, 8, 'plaster', 2)
band(h, LCX, LCY, LR, 2.02, .12, .07, 8, 'stone')
band(h, LCX, LCY, LR, 4.06, .16, .12, 8, 'stone')
disc(h, LCX, LCY, 4.22, LR + .10, 'stone', .96, 8)
# Open 8-post lighthouse lantern gallery glowing bright golden beacon in daylight!
for k in range(8):
    a = TAU * k / 8
    px, py = LCX + (LR - .06) * math.cos(a), LCY + (LR - .06) * math.sin(a)
    h.bar((px, py, 4.22), (px, py, 5.02), .036, 'iron', .82, 4)
    px2, py2 = LCX + (LR + .06) * math.cos(a), LCY + (LR + .06) * math.sin(a)
    a2 = TAU * (k + 1) / 8
    h.bar((px2, py2, 4.62), (LCX + (LR + .06) * math.cos(a2), LCY + (LR + .06) * math.sin(a2), 4.62), .024, 'iron', .82, 4)
# Bright Golden Harbor Beacon Core inside the lantern cage!
h.limb([(LCX, LCY, 4.30), (LCX, LCY, 4.92)], [.36, .34], 'gold', 10, 1.48)
h.solid((LCX, LCY, 4.62), (.22, .22, .24), 'cloth', lambda d: 1.44)
h.spire(LCX, LCY, LR, 5.02, 6.28, 8, .12, 'roof', 0, .14)
# Maritime Harbor Master Pennant Flag waving from lighthouse peak!
h.cloth((LCX, LCY, 6.58), (LCX + .76, LCY - .10, 6.54), .28, 'roof', .12, 1.16, (0, -1, .2), 4)
h.cloth((LCX + .03, LCY - .01, 6.46), (LCX + .58, LCY - .08, 6.43), .07, 'gold', 0, 1.24, (0, -1, .2), 3)

# =============================================================================
# 3. TALL DOCKSIDE CARGO CRANE & EXPORT GOODS (เครนยกสินค้าท่าเรือและกองสินค้า)
# =============================================================================
KX, KY = 1.62, -0.35
# Timber A-frame crane mast & rotating diagonal jib arm hoisting a trade crate!
h.block((KX, KY, DZ), (.76, .76, .28), 'stone', 0, .94)
for dx, dy in ((-.28, -.28), (.28, -.28), (.28, .28), (-.28, .28)):
    h.bar((KX + dx, KY + dy, DZ + .24), (KX, KY, DZ + 2.35), .055, 'timber', .88, 5)
h.bar((KX, KY, DZ + .24), (KX, KY, DZ + 3.45), .095, 'timber', .90, 7)
# Slanted cargo boom extending out over the front wharf edge (-Y, +X)
boom_tip = Vector((KX + .48, KY - 1.48, DZ + 3.68))
h.bar((KX, KY, DZ + 1.85), boom_tip, .072, 'timber', .94, 6)
h.bar((KX, KY, DZ + 3.35), boom_tip, .020, 'iron', .85, 4)
# Hanging hoist rope + iron hook + suspended cargo crate!
h.bar(boom_tip, (boom_tip.x, boom_tip.y, DZ + 1.56), .016, 'hay', .94, 4)
crate(h, boom_tip.x, boom_tip.y, DZ + 1.04, .50, .28)
h.block((boom_tip.x, boom_tip.y, DZ + 1.26), (.54, .54, .06), 'iron', .28, .82)

# Export cargo piles: stacked crates, trade barrels, and bulging spice sacks on wharf deck!
crate(h, 1.45, 0.95, DZ, .54, .08)
crate(h, 2.02, 1.12, DZ, .46, -.15)
crate(h, 1.58, 1.02, DZ + .54, .40, .32)
h.barrel(1.12, 1.48, .22, .50)
h.barrel(1.58, 1.64, .21, .48)
h.barrel(-1.45, -1.52, .22, .50)
for sx, sy, sr, col in ((0.88, -1.25, .22, 'sand'), (1.18, -1.42, .20, 'hay'), (0.62, 0.85, .21, 'sand')):
    h.solid((sx, sy, DZ + sr * .85), (sr, sr * .92, sr * 1.02), col, lambda d: .74 + .26 * d.z, ICO1, .12)
    h.limb([(sx, sy, DZ + sr * 1.62), (sx, sy, DZ + sr * 2.08)], [sr * .25, sr * .38], col, 6, .94)

h.ivy(B[2], .48, 1.60, .38, 3, .068)
h.done()
