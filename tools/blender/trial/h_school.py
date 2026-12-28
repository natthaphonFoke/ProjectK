# --- h_school (3 x 3): โรงเรียนและหอวิชาการประจำเมือง (อัปเกรด — 6x6 หน่วย)
# รูปทรงใหญ่ 3 ก้อน:
#   1) อาคารเรียน 2 ชั้นทรงกว้างหน้าต่างสูงรับแสงเต็มบาน หลังคาอุ่นสีน้ำตาลแดง-สเลต (ROOF='8e5244') พร้อมหน้าต่างจั่วคู่และปล่องไฟ (smoke_0)
#   2) มุขประตูหินโค้งด้านหน้าพร้อมตราหนังสือ-ขนนกทอง โคมไฟคู่ และหอระฆัง+นาฬิกาโรงเรียนบนสันหลังคายอดทองสูงสง่า
#   3) ลานโรงเรียนล้อมรั้วไม้: กระดานดำกลางแจ้งมีภาพเขียนชอล์ก ม้านั่งนักเรียน 4 ตัว ลูกโลกจำลองบนขาตั้ง ลูกคิดสีสด และพุ่มดอกไม้
# สัดส่วน: อยู่ใน -2.98..+2.98 (ที่ดิน 3x3 ±3.15), สูง ~6.95 (< 10.0), สามเหลี่ยม <= 20,000

ROOF = '8e5244'
SHUTTER = '486b7a'

h = House('h_school')

# =============================================================================
# 1. GRAND VILLAGE ACADEMY HALL (อาคารเรียนทรงกว้างหน้าต่างสูง + มุขหน้า + หอระฆัง)
# =============================================================================
B = h.stone_box(-2.45, 2.45, .06, 2.42, 0, .62, 'sand', 4, 'stone')
W = h.timber_box(-2.48, 2.48, .04, 2.44, .62, 2.68, .82, .44, (0, 3))
h.gable(-2.48, 2.48, .04, 2.44, 2.68, 4.46, 'x', .30, .26, .09, 'roof', 'timber')

# Projecting Stone Entrance Porch with Arched Portal, Golden Book Crest & Twin Lanterns!
P = h.stone_box(-.88, .88, -.82, .12, 0, 1.92, 'sand', 4, 'stone')
h.gable(-.88, .88, -.82, .12, 1.92, 3.16, 'y', .22, .20, .05, 'roof', 'plaster', (1, 0))
h.door(P[0], .88, .92, 1.54, 'stone', True, True)
h.block((0, -1.00, 0), (1.36, .42, .10), 'stone', 0, .98)
h.lamp(P[0], .20, 1.32)
h.lamp(P[0], 1.56, 1.32)
h.window(h.gables[-1], .88, .30, .38, .44, False, True)
# Sculpted Open Golden Book Emblem mounted right above the entrance arch!
for sd in (-1, 1):
    h.quad([Vector((0, -.86, 1.72)), Vector((sd * .28, -.89, 1.76)),
            Vector((sd * .28, -.89, 2.02)), Vector((0, -.86, 1.98))] if sd > 0 else
           [Vector((sd * .28, -.89, 1.76)), Vector((0, -.86, 1.72)),
            Vector((0, -.86, 1.98)), Vector((sd * .28, -.89, 2.02))], 'gold', 1.28, Vector((0, -1, 0)))

# Tall sunlit arched classroom windows on all 4 facades + twin dormers + chimney (smoke_0)
for u in (.58, 1.24, 3.72, 4.38):
    h.window(W[0], u, .32, .48, 1.24, True, u in (.58, 4.38))
for u in (.62, 1.50, 2.48, 3.46, 4.34):
    h.window(W[2], u, .32, .46, 1.18, True, u in (1.50, 3.46))
for k in (1, 3):
    for u in (.68, 1.72):
        h.window(W[k], u, .32, .46, 1.18, True, u < 1.0)
    h.window(h.gables[0 if k == 3 else 1], 1.20, .38, .40, .56, False, True)
h.dormer(-1.52, .30, 1.05, 3.16, .64, .54)
h.dormer( 1.52, .30, 1.05, 3.16, .64, .54)
h.chimney(2.12, 1.80, 3.20, 5.05, .42, 'stone')

# =============================================================================
# 2. SOARING SCHOOL CLOCK & GOLDEN BELL CUPOLA ON ROOF RIDGE (Z -> 6.85)
# =============================================================================
CY = 1.24
h.block((0, CY, 4.24), (1.06, 1.06, .58), 'plaster', 0, 1.02)
h.block((0, CY, 4.24), (1.12, 1.12, .12), 'timber', 0, .92)
# Mini school clock face on front of cupola base!
c_clk = Vector((0, CY - .54, 4.54))
h.face([c_clk + Vector((.24 * math.cos(TAU * k / 12), 0, .24 * math.sin(TAU * k / 12))) for k in range(12)], 'gold', 1.22, Vector((0, -1, 0)))
h.face([c_clk + Vector((.19 * math.cos(TAU * k / 12), -.012, .19 * math.sin(TAU * k / 12))) for k in range(12)], 'plaster', 1.10, Vector((0, -1, 0)))
h.bar(c_clk - Vector((0, .02, 0)), c_clk + Vector((.08, -.02, .12)), .014, 'iron', .72, 4)
h.bar(c_clk - Vector((0, .02, 0)), c_clk + Vector((-.09, -.02, .04)), .014, 'iron', .72, 4)
# Open golden school bell belfry + steep spire + finial!
for dx in (-.40, .40):
    for dy in (-.40, .40):
        h.bar((dx, CY + dy, 4.80), (dx, CY + dy, 5.66), .055, 'timber', .92, 5)
h.block((0, CY, 5.64), (1.14, 1.14, .09), 'timber', 0, .94)
h.limb([(0, CY, 5.60), (0, CY, 5.26), (0, CY, 5.04)], [.04, .18, .26], 'gold', 10, 1.26)
h.solid((0, CY, 4.98), .055, 'gold', lambda d: 1.30)
h.spire(0, CY, .56, 5.72, 6.72, 4, .16, 'roof')
h.bar((0, CY, 6.68), (0, CY, 7.05), .024, 'gold', 1.26, 5)
h.solid((0, CY, 7.08), .060, 'gold', lambda d: 1.32)

# =============================================================================
# 3. FENCED SCHOOLYARD: CHALKBOARD, STUDENT BENCHES, GLOBE & ABACUS
# =============================================================================
# Outdoor wooden easel chalkboard with chalk math lines & golden sun drawing!
for sd in (-1, 1):
    h.bar((-1.72 + sd * .54, -1.20, 0), (-1.72 + sd * .48, -1.06, 1.48), .040, 'timber', .88, 5)
wb = Side((-2.20, -1.16), (1, 0), .96, .54)
h.slab(wb, -.06, 1.02, -.06, .80, 0, .05, 'timber', .96)
h.quad([wb.at(0, 0, .055), wb.at(.96, 0, .055), wb.at(.96, .74, .055), wb.at(0, .74, .055)], 'leaf', .38, wb.n)
for v, u0, u1 in ((.58, .08, .66), (.44, .08, .80), (.30, .08, .52)):
    h.beam(wb, (u0, v), (u1, v), .028, .065, 'plaster', 1.14)
h.face([wb.at(.76 + .10 * math.cos(TAU * k / 10), .22 + .10 * math.sin(TAU * k / 10), .065) for k in range(10)], 'gold', 1.20, wb.n)

# 4 wooden student outdoor classroom benches facing the chalkboard
for sy in (-1.82, -2.34):
    for sx in (-2.04, -1.36):
        h.block((sx, sy, .26), (.56, .22, .055), 'plank', R.uniform(-.05, .05), .96)
        for sd in (-1, 1):
            h.block((sx + sd * .20, sy, 0), (.06, .18, .26), 'timber', 0, .88)

# Large World Globe on carved wooden stand + Giant Colorful Counting Abacus!
h.limb([(1.48, -1.48, 0), (1.48, -1.48, .08), (1.48, -1.48, .48)], [.22, .08, .055], 'timber', 10, .92)
h.solid((1.48, -1.48, .76), (.27, .27, .27), 'shutter', lambda d: .80 + .28 * d.z, ICO2)
for d in ((.5, -.8, .33), (-.6, -.7, .38), (.1, -.75, -.64), (-.1, -.3, .95), (.9, -.2, .38)):
    h.dab((1.48 + .27 * d[0], -1.48 + .27 * d[1], .76 + .27 * d[2]), Vector(d), .11, .085, 'leaf', 1.04)
h.bar((1.22, -1.48, .58), (1.74, -1.48, .96), .018, 'gold', 1.24, 4)

# Giant colorful beaded counting abacus
for sx in (2.14, 2.58):
    h.bar((sx, -1.78, 0), (sx, -1.78, .86), .034, 'timber', .88, 5)
h.bar((2.08, -1.78, .86), (2.64, -1.78, .86), .034, 'timber', .90, 5)
for i, v in enumerate((.34, .52, .70)):
    h.bar((2.14, -1.78, v), (2.58, -1.78, v), .012, 'iron', .82, 4)
    for k in range(3):
        h.solid((2.22 + .085 * k + .02 * i, -1.78, v), (.040, .040, .050), ('cloth', 'gold', 'shutter')[i], lambda d: .90 + .22 * d.z, ICO1)

# Cobblestone schoolyard entry path, neat wooden perimeter fence, ivy & blooming shrubs
for sy in (-1.35, -1.85, -2.35):
    h.block((0, sy, 0), (.82, .36, .05), 'stone', 0, .96)
h.fence([(-2.80, -.32), (-2.80, -2.78), (-.58, -2.78)], .54)
h.fence([(.58, -2.78), (2.82, -2.78), (2.82, -.32)], .54)
h.ivy(B[1], 1.35, 2.68, .62, 6)
h.ivy(W[0], .06, 1.65, .12, 3)
h.shrub(-1.38, -.28, .28, 14, 'bloom')
h.shrub( 1.38, -.28, .28, 14, 'gold')
h.shrub( 2.38, -.26, .24, 10, 'bloom')

h.done()
