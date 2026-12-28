# --- h_quarry (2 x 2): โรงสกัดหินและปั้นจั่นยกบล็อกหิน (อัปเกรด — 4x4 หน่วย)
# จุดเด่น: เรือนช่างหินก่ออิฐสีเทา-ครีมหลังคาหินชนวน (ROOF='5e646e') มีปล่องไฟหิน (smoke_0) โคมไฟ และเพิงโต๊ะสกัดหิน
# ปั้นจั่นไม้ซุงขนาดใหญ่พร้อมกงล้อหมุนและตุ้มถ่วง ยกบล็อกหินตัดใหม่แขวนกลางอากาศด้วยโซ่เหล็ก
# กองบล็อกหินแกะสลักเรียงซ้อน เศษหินสกัด รถเข็นล้อเดียวบรรทุกหิน และถังน้ำ
# สัดส่วน: อยู่ใน -2.02..+2.02 (ที่ดิน 2x2 ±2.15), สูง ~3.75 (< 9.0), สามเหลี่ยม <= 9,000

ROOF = '5e646e'
SHUTTER = '9c6c4a'

h = House('h_quarry')

# =============================================================================
# 1. STURDY DRESSED-STONE MASON'S LODGE (เรือนช่างสกัดหิน)
# =============================================================================
B = h.stone_box(-1.66, .34, -.36, 1.44, 0, 1.72, 'slate', 5, 'stone')
h.gable(-1.66, .34, -.36, 1.44, 1.72, 3.04, 'x', .26, .24, .07, 'roof', 'timber')

h.door(B[0], 1.38, .72, 1.34, 'stone', True, True)
h.block((-.28, -.54, 0), (.92, .34, .10), 'stone', 0, .98)
h.lamp(B[0], .94, 1.26)
h.window(B[0], .54, .64, .40, .52, True, False)
h.window(B[3], .90, .64, .42, .52, True, True)
h.window(B[1], .90, .64, .38, .48, False)
h.window(B[2], .98, .64, .42, .52, True, False)
h.window(h.gables[0], .90, .32, .30, .40, False)
h.window(h.gables[1], .90, .32, .30, .40, False)
h.chimney(-1.22, .98, 1.92, 3.48, .40, 'stone')

# =============================================================================
# 2. HEAVY TIMBER QUARRY DERRICK CRANE HOISTING CHISELED ASHLAR BLOCK
# =============================================================================
C = Vector((1.20, .56, 0))
# Sturdy stone foundation pad + 4 tapered oak pyramid crane legs + double cross-bracing!
h.block((C.x, C.y, 0), (1.16, 1.16, .12), 'stone', 0, .94)
for x, y in ((-.42, -.42), (.42, -.42), (.42, .42), (-.42, .42)):
    h.bar(C + Vector((x * 1.18, y * 1.18, .10)), C + Vector((x * .34, y * .34, 2.74)), .064, 'timber', .90, 5)
for v in (.82, 1.72):
    k = 1.18 - .84 * (v - .10) / 2.64
    q = [C + Vector((x * k, y * k, v)) for x, y in ((-.42, -.42), (.42, -.42), (.42, .42), (-.42, .42))]
    for i in range(4):
        h.bar(q[i], q[(i + 1) % 4], .038, 'timber', .86, 4)

# Pivoting jib boom, wooden winding drum wheel, counterweight block & iron hoisting chain!
h.block(C + Vector((0, 0, 2.70)), (.46, .46, .11), 'timber', 0, .92)
h.bar(C + Vector((0, .62, 2.76)), C + Vector((0, -1.62, 3.16)), .070, 'timber', .92, 6)
h.bar(C + Vector((0, 0, 2.25)), C + Vector((0, -.76, 2.96)), .044, 'timber', .86, 5)
# Wooden hand-crank winding drum wheel on side of crane!
h.limb([C + Vector((.32, 0, 1.25)), C + Vector((.44, 0, 1.25))], [.32, .32], 'plank', 12, .92)
h.limb([C + Vector((.30, 0, 1.25)), C + Vector((.46, 0, 1.25))], [.10, .10], 'iron', 8, .85)
# Iron hoist cable & freshly quarried cut limestone block dangling cleanly mid-air!
h.bar(C + Vector((0, -1.50, 3.12)), C + Vector((0, -1.50, 1.16)), .015, 'iron', .88, 4)
h.block(C + Vector((0, -1.50, .74)), (.50, .42, .42), 'sand', .26, 1.08)
h.block(C + Vector((0, .68, 2.48)), (.34, .34, .34), 'slate', 0, .86)

# =============================================================================
# 3. MASON'S WORKBENCH, CUT STONE BLOCKS, WHEELBARROW & RUBBLE CHIPS
# =============================================================================
# Stacked newly cut ashlar stone blocks & mason's mallet/chisel
for sx, sy, s2, t, col in ((-1.04, -1.28, .54, .18, 'stone'), (-.32, -1.38, .44, -.26, 'sand'),
                           (-.68, -1.64, .36, .42, 'stone'), (.26, -1.58, .34, .10, 'sand')):
    h.block((sx, sy, 0), (s2, s2 * .82, s2 * .74), col, t, R.uniform(.92, 1.08))
h.block((-.96, -1.24, .40), (.38, .32, .30), 'sand', -.35, 1.06)
# Mason's iron mallet resting on top of the stone block
h.bar((-1.08, -1.22, .72), (-.82, -1.26, .74), .018, 'plank', .92, 4)
h.block((-.82, -1.26, .70), (.09, .14, .09), 'iron', -.2, 1.02)

# Wooden stone-hauling wheelbarrow parked right beside the cut blocks!
WX, WY = .38, -.88
h.block((WX, WY, .32), (.56, .42, .18), 'plank', .32, .94)
h.bar((WX - .42, WY - .16, .32), (WX + .42, WY + .06, .26), .024, 'timber', .86, 4)
h.bar((WX - .42, WY + .06, .32), (WX + .42, WY + .26, .26), .024, 'timber', .86, 4)
h.limb([(WX + .36, WY + .12, .18), (WX + .42, WY + .16, .18)], [.18, .18], 'timber', 10, .88)
h.solid((WX, WY, .52), (.16, .14, .12), 'stone', lambda d: .94 + .18 * d.z)

# Water barrel, stone chips scattered around work yard, climbing ivy & shrub
h.barrel(1.62, 1.38, .20, .46)
h.ivy(B[3], .52, 1.65, .42, 5)
h.ivy(B[2], .92, 1.68, .72, 6)
h.ivy(B[0], .14, 1.35, .14, 3)
for _ in range(24):
    h.dab((R.uniform(-1.3, 1.6), R.uniform(-1.82, -.68), .025), Z, R.uniform(.05, .11), .05, 'stone', R.uniform(.76, 1.06))
h.shrub(-1.72, -1.52, .22, 10, 'gold')

h.done()
