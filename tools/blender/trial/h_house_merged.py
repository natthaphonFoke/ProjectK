# --- h_house_merged (4 x 4): กลุ่มบ้านคฤหาสน์ลานกลางเมือง 4 หลังรวมกันพร้อมหอบันไดยอดแหลม (8x8 หน่วย)
# รูปทรงใหญ่ 4 ก้อน:
#   1) เรือนหลัก 3 ชั้นด้านหลัง (หินชั้นล่าง + โครงไม้ 2 ชั้น + หน้าต่างจั่วคู่หน้า-หลัง + ปล่องไฟคู่) หลังคาดินเผาอุ่น (ROOF='9c5442')
#   2) ปีกตะวันตก 2 ชั้นสูง (ซ้าย) + ปีกตะวันออก 1.5 ชั้นหลังคาเตี้ยกว่า (ขวา) โอบล้อมลานหินกลางบ้านแบบเมืองยุโรปยุคกลาง
#   3) หอบันไดเหลี่ยมสูงสง่าตรงมุมในลาน (ชั้นล่างหิน ชั้นบนโครงไม้ยื่น หลังคาแหลมยอดทอง+นาฬิกาหอ)
#   4) ลานกลางบ้านคึกคัก: บ่อน้ำหินหลังคาจั่วพร้อมถังตักน้ำ ราวตากผ้าหลากสีพาดข้ามลาน ม้านั่งไม้ รั้วสวน ถังไวน์ เถาไอวี่ และพุ่มดอกไม้
# สัดส่วน: อยู่ใน -3.95..+3.95 (ที่ดิน 4x4), สูง ~8.2, สามเหลี่ยม ~17,000

ROOF = '9c5442'
SHUTTER = '4a6c74'

h = House('h_house_merged')

# =============================================================================
# 1. THREE INTERCONNECTED TOWNHOUSE WINGS WRAPPING A COZY COURTYARD
# =============================================================================
# Rear 3-story Grand Main Wing
B1 = h.stone_box(-3.48, 3.42, .85, 3.35, 0, 1.24, 'stone', 4, 'sand')
W1 = h.timber_box(-3.56, 3.50, .78, 3.42, 1.24, 4.02, .88, .50)
h.gable(-3.56, 3.50, .78, 3.42, 4.02, 5.95, 'x', .30, .26, .12, 'roof', 'timber')

# West (Left) 2-story Projecting Wing with jettied upper gable facing the street (-Y)
B2 = h.stone_box(-3.44, -1.10, -2.78, 1.02, 0, 1.12, 'stone', 4, 'sand')
W2 = h.timber_box(-3.52, -1.02, -2.86, 1.02, 1.12, 3.22, .85, .44)
h.gable(-3.52, -1.02, -2.86, 1.45, 3.22, 4.92, 'y', .28, .26, .08, 'roof', 'timber', (1, 0))

# East (Right) Charming Stone-and-Timber Cottage Wing with stepped porch & dormer
B3 = h.stone_box(1.42, 3.44, -1.85, 1.02, 0, 1.78, 'sand', 4, 'stone')
h.gable(1.42, 3.44, -1.85, 1.45, 1.78, 3.32, 'y', .26, .24, .07, 'roof', 'timber', (1, 0))

# =============================================================================
# 2. ICONIC CORNER STAIR & CLOCK TOWER (หอบันไดยอดแหลมกลางลาน)
# =============================================================================
T = h.stone_box(-1.22, .42, .16, 1.72, 0, 3.35, 'sand', 3, 'stone')
T2 = h.timber_box(-1.32, .52, .06, 1.82, 3.35, 5.12, .82, .40)
h.spire(-.40, .94, .92, 5.12, 7.68, 4, .18, 'roof')
h.bar((-.40, .94, 7.64), (-.40, .94, 8.15), .028, 'gold', 1.24, 5)
h.solid((-.40, .94, 8.18), .068, 'gold', lambda d: 1.30)

# Grand arched stair-tower portal, stone steps, lantern & golden tower clock!
h.door(T[0], .82, .86, 1.54, 'stone', True, True)
h.block((-.40, -.04, 0), (1.18, .44, .14), 'stone', 0, .98)
h.lamp(T[0], .26, 1.42)
h.lamp(T[0], 1.38, 1.42)
h.window(T[0], .82, 2.08, .38, .64, False, True)
h.window(T2[0], .92, .60, .44, .64, True, True)
h.window(T2[1], .88, .60, .40, .60, True, True)
h.window(T2[3], .88, .60, .40, .60, True, True)

# =============================================================================
# 3. WINDOWS, FLOWER BOXES, DORMERS & 3 CHIMNEYS (หน้าต่าง กระบะดอกไม้ 3 ปล่อง)
# =============================================================================
# Main Rear Wing windows (back, front-east, sides)
for u in (1.05, 2.15, 3.25, 4.35, 5.45):
    h.window(W1[2], u, .38, .42, .62, True, u in (2.15, 4.35))
    h.window(W1[2], u, 1.66, .42, .62, True, u in (1.05, 3.25, 5.45))
for u in (4.65, 5.62, 6.50):
    h.window(W1[0], u, 1.68, .40, .60, True, True)
h.window(W1[0], 4.65, .42, .40, .60, True, True)
h.window(W1[0], 6.50, .42, .40, .60, True, True)
for side in (W1[1], W1[3]):
    for u in (.72, 1.92):
        for v in (.40, 1.66):
            h.window(side, u, v, .42, .60, True, v > 1.0)

# West Wing windows + gable attic hoist beam!
h.window(W2[0], .68, .66, .42, .64, True, True)
h.window(W2[0], 1.82, .66, .42, .64, True, True)
h.window(h.gables[2], 1.25, .38, .42, .56, True, True)
h.bar((-2.27, -2.86, 4.46), (-2.27, -3.48, 4.46), .042, 'timber', .90, 5)
h.bar((-2.27, -3.38, 4.46), (-2.27, -3.38, 3.86), .012, 'hay', .92, 4)
for u, fl in ((.75, True), (1.82, False), (2.82, True)):
    h.window(W2[1], u, .66, .42, .64, True, fl)
for u in (.92, 2.02, 3.06):
    h.window(W2[3], u, .66, .42, .64, True, True)
h.slit(B2[0], .72, .46, .16, .42, 'stone')
h.slit(B2[0], 1.64, .46, .16, .42, 'stone')

# East Wing arched doorway, canopy & shuttered windows
h.door(B3[0], 1.02, .80, 1.44, 'stone', True, True)
h.shed(B3[0], .52, 1.52, 1.48, 1.76, .58, 'roof', True, 0)
h.window(B3[1], .82, .68, .42, .58, True, True)
h.window(B3[1], 1.96, .68, .42, .58, True, True)
h.window(B3[3], .94, .68, .42, .58, True, True)
h.window(h.gables[3], 1.01, .36, .34, .46, False, True)

# 4 Roof Dormers + 3 Stone Chimneys (smoke_0..2)
h.dormer(1.38, 1.00, 2.05, 4.42, .68, .56)
h.dormer(2.62, 1.00, 2.05, 4.42, .68, .56)
h.dormer(-2.32, 3.16, 2.25, 4.42, .68, .56)
h.dormer(.42, 3.16, 2.25, 4.42, .68, .56)
h.chimney(2.82, 2.55, 4.80, 6.62, .44, 'stone')
h.chimney(-3.00, 2.62, 4.80, 6.58, .44, 'stone')
h.chimney(-2.82, -1.02, 3.75, 5.32, .40, 'stone')

# =============================================================================
# 4. LIVELY COBBLED INNER COURTYARD: ROOFED WELL, LAUNDRY LINE, BENCH & GARDEN
# =============================================================================
h.block((.18, -1.60, 0), (2.52, 3.10, .05), 'stone', 0, .94)

# Roofed Stone Courtyard Well with bucket & windlass
WX, WY = .92, -2.35
for k in range(12):
    a = TAU * k / 12
    h.block((WX + .38 * math.cos(a), WY + .38 * math.sin(a), .04), (.18, .20, .44), 'stone', a, R.uniform(.86, 1.06))
for sd in (-1, 1):
    h.bar((WX + sd * .44, WY, .04), (WX + sd * .44, WY, 1.34), .042, 'timber', .90, 5)
h.bar((WX - .46, WY, 1.04), (WX + .46, WY, 1.04), .030, 'timber', .88, 5)
h.gable(WX - .44, WX + .44, WY - .34, WY + .34, 1.34, 1.76, 'x', .10, .08, .02, 'roof', 'plank')
h.block((WX, WY, .64), (.20, .20, .20), 'timber', 0, .90)
h.bar((WX, WY, .84), (WX, WY, 1.04), .010, 'iron', .82, 4)

# Festive colorful clothesline strung across the inner courtyard between West & East wings!
h.bar((-1.04, -.95, 2.38), (1.44, -.95, 2.28), .012, 'hay', .92, 4)
h.cloth((-.72, -.95, 2.36), (-.34, -.95, 2.34), .52, 'cloth', .12, 1, (0, -1, .2))
h.cloth((-.18, -.95, 2.34), (.18, -.95, 2.32), .48, 'plaster', .10, 1, (0, -1, .2))
h.cloth((.34, -.95, 2.31), (.72, -.95, 2.29), .50, 'shutter', .12, 1, (0, -1, .2))
h.cloth((.86, -.95, 2.29), (1.16, -.95, 2.28), .44, 'gold', .10, 1, (0, -1, .2))

# Courtyard bench, wine barrels, crates, garden fences, lush ivy & blooming shrubs!
h.block((-.42, -1.78, .28), (.88, .28, .05), 'plank', math.pi / 2, .96)
for sy in (-2.08, -1.48):
    h.block((-.42, sy, .04), (.24, .10, .24), 'timber', 0, .88)
h.barrel(1.12, -1.25, .21, .48)
crate(h, -.88, -.68, .05, .44, .14)

h.ivy(B2[0], 2.08, 3.12, .26, 6)
h.ivy(B2[1], .62, 2.40, .62, 7)
h.ivy(T[0], .16, 3.45, .14, 5)
h.ivy(B1[1], 1.65, 3.30, .72, 8)
h.ivy(B1[2], 1.45, 3.30, 1.05, 8)
h.ivy(B1[2], 5.45, 2.65, .92, 7)
h.ivy(B3[1], 2.22, 1.78, .42, 5)
h.ivy(B2[3], 1.05, 2.05, .82, 6)

h.fence([(-.95, -3.32), (-.05, -3.35)], .50)
h.fence([(1.15, -3.35), (3.38, -3.28), (3.52, -2.12)], .50)
h.shrub(-.78, -1.18, .34, 18, 'bloom')
h.shrub(.96, -1.35, .28, 16, 'gold')
h.shrub(-.74, -2.52, .26, 14, 'bloom')
h.shrub(3.16, -2.28, .30, 16, 'gold')

h.done()
