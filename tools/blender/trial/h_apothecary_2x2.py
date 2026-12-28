# --- h_apothecary_2x2 (2 x 2): ร้านปรุงยาขนาดกะทัดรัด (วางแทรกในย่านบ้าน 2x2 ได้)
# รูปทรงใหญ่: เรือนร้านปรุงยา 2 ชั้นแคบสูงหลังคาครามเขียวชัน + ท่อกลั่นทองแดงข้างปล่อง + หม้อปรุงยาเรืองแสง (magic) + ป้ายขวดยาแดง
# สัดส่วน: อยู่ใน -2.05..+2.05, สูง ~5.65, ไม่เกิน 9,000 สามเหลี่ยม

ROOF = '506a78'
SHUTTER = 'a46b48'

h = House('h_apothecary_2x2')

# Compact 2-story shop (-1.45..+1.15, -0.75..+1.25)
B = h.stone_box(-1.42, 1.12, -0.72, 1.25, 0, 1.68, 'sand', 4, 'stone')
W = h.timber_box(-1.52, 1.22, -0.82, 1.35, 1.68, 2.96, .80, .46)
h.gable(-1.52, 1.22, -0.82, 1.35, 2.96, 4.98, 'x', .24, .20, .07, 'roof', 'timber', (1, 1), 'timber')
h.dormer(-0.15, -0.72, 0.25, 3.38, .56, .46, False)

# Front arched door, windows, flower boxes & warm lantern
h.door(B[0], .86, .74, 1.34, 'stone', True, True)
h.bar(B[0].at(1.38, 1.28, 0), B[0].at(1.38, 1.28, .20), .016, 'iron', .85, 4)
h.block(B[0].at(1.38, 1.12, .20), (.10, .10, .13), 'gold', 0, 1.46)
h.window(B[0], 1.88, .54, .44, .54, False, True, False, 'timber')
for u in (.72, 1.98):
    h.window(W[0], u, .36, .42, .52, True, True)
    h.window(W[2], u, .36, .42, .52, True, False)
h.window(W[3], 1.08, .36, .42, .52, True, True)
h.window(W[1], 1.08, .36, .42, .52, True, False)
h.window(B[2], 1.25, .54, .44, .54, False, False, False, 'stone')

# Compact coiled-copper alembic furnace & tall chimney tucked on right side (+X)
FX, FY = 1.44, 0.35
tower(h, FX, FY, .44, 0, 1.62, 8, 'stone', 3)
h.chimney(FX, FY, 1.62, 5.45, .38, 'stone')
h.solid((FX, FY - .44, .52), (.12, .07, .12), 'gold', lambda d: 1.48)
h.limb([(FX, FY - .46, .92), (FX, FY - .46, 1.28), (FX, FY - .46, 1.48)], [.20, .18, .06], 'gold', 8, 1.18)
coil = [Vector((FX + .28 * math.cos(t * 2.4), FY - .46 + .12 * math.sin(t * 2.4), 1.46 + .28 * t)) for t in (0, .5, 1.0, 1.5, 2.0)]
h.limb(coil, [.034] * len(coil), 'gold', 5, 1.22)

# Bubbling glowing cyan magic cauldron + potion shelf right out front!
CX, CY = -1.18, -1.32
h.solid((CX, CY, .14), (.18, .18, .10), 'gold', lambda d: 1.48)
h.limb([(CX, CY, .16), (CX, CY, .40), (CX, CY, .62)], [.20, .32, .28], 'iron', 10, .78)
disc(h, CX, CY, .60, .25, 'magic', 1.05, 10)
h.solid((CX - .04, CY + .04, .72), .055, 'magic', lambda d: .95 + .15 * d.z)
h.solid((CX + .06, CY - .04, .82), .040, 'magic', lambda d: .95 + .15 * d.z)

# Mini potion display table with 4 colorful potion flasks
h.block((0.55, -1.22, .52), (.82, .38, .05), 'plank', 0, .95)
for sx in (-.34, .34):
    for sy in (-.14, .14):
        h.bar((0.55 + sx, -1.22 + sy, 0), (0.55 + sx, -1.22 + sy, .52), .024, 'timber', .86, 4)
for ox, col in ((-.26, 'cloth'), (-.08, 'gold'), (.10, 'roof'), (.26, 'bloom')):
    h.solid((0.55 + ox, -1.22, .64), .068, col, lambda d: .96 + .22 * d.z)
    h.limb([(0.55 + ox, -1.22, .69), (0.55 + ox, -1.22, .77)], [.026, .022], 'plaster', 6, 1.05)

# Hanging red potion sign on front-left corner
h.bar((-1.52, -0.82, 2.28), (-1.94, -0.82, 2.28), .020, 'iron', .84, 4)
h.block((-1.74, -0.82, 1.92), (.34, .05, .34), 'timber', 0, .92)
h.block((-1.74, -0.82, 1.95), (.28, .062, .28), 'plaster', 0, 1.06)
h.solid((-1.74, -0.82, 2.06), (.085, .048, .085), 'cloth', lambda d: 1.15)

h.ivy(B[3], .35, 1.65, .30, 3, .068)
h.shrub(-1.62, 1.38, .22, 10, 'bloom')
h.done()
