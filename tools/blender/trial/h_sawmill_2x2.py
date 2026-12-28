# --- h_sawmill_2x2 (2 x 2): โรงเลื่อยไม้ขนาดกะทัดรัด (วางคู่กับโรงตัดไม้ 2x2 ได้พอดี)
# รูปทรงใหญ่: เรือนโรงเลื่อยมีกงล้อไม้ด้านซ้าย + เพิงแท่นผ่าซุงด้านขวา + ตั้งไม้กระดานแปรรูปด้านหน้า
# สัดส่วน: อยู่ใน -2.05..+2.05, สูง ~4.05, ไม่เกิน 9,000 สามเหลี่ยม

ROOF = '84684a'
SHUTTER = '5d6e52'

h = House('h_sawmill_2x2')

# Compact sawmill cabin (-1.52..+0.32, -0.15..+1.52)
h.stone_box(-1.52, 0.32, -0.15, 1.52, 0, .52, 'stone', 4, 'sand')
W = h.plank_box(-1.50, 0.30, -0.13, 1.50, .52, 1.88, 'plank')
h.gable(-1.50, 0.30, -0.13, 1.50, 1.88, 3.35, 'x', .24, .20, .06, 'roof', 'plank', (1, 1), 'timber')
h.chimney(-1.12, 0.98, 2.25, 3.92, .34, 'stone')

# Compact side wooden millwheel on left wall (-X)!
cx, cy, cz, r = -1.70, 0.68, .92, .72
for k in range(12):
    a0, a1 = TAU * k / 12, TAU * (k + 1) / 12
    q = lambda ang, rad, ox: Vector((cx + ox, cy + rad * math.cos(ang), cz + rad * math.sin(ang)))
    for ox in (-.11, .11):
        h.quad([q(a0, r, ox), q(a1, r, ox), q(a1, r * .80, ox), q(a0, r * .80, ox)], 'timber', .92, Vector((-1 if ox < 0 else 1, 0, 0)))
    h.quad([q(a0, r, -.11), q(a0, r, .11), q(a0, r * .74, .11), q(a0, r * .74, -.11)], 'plank', 1.02, Vector((0, -math.sin(a0), math.cos(a0))))
    if k % 2 == 0:
        h.bar(Vector((cx, cy, cz)), q(a0, r * .90, 0), .030, 'timber', .88, 4)
h.limb([(cx - .16, cy, cz), (cx + .26, cy, cz)], [.10, .10], 'iron', 8, .82)

h.door(W[0], .72, .66, 1.20, 'timber', True, False)
h.window(W[0], 1.42, .40, .34, .44, True, False)
h.window(W[2], .90, .40, .38, .46, True, False)

# Side saw shed with log carriage & vertical steel saw blade (+X)
h.shed(W[1], -.12, W[1].L - .04, 1.06, 1.54, 1.48, 'roof', True, 0, .22)
LX, LY = 1.05, 0.65
for dy in (-.60, .60):
    h.bar((LX - .34, LY + dy, 0), (LX - .34, LY + dy, .54), .040, 'timber', .86, 4)
    h.bar((LX + .34, LY + dy, 0), (LX + .34, LY + dy, .54), .040, 'timber', .86, 4)
    h.bar((LX - .38, LY + dy, .50), (LX + .38, LY + dy, .50), .036, 'timber', .90, 4)
h.limb([(LX, LY - .66, .70), (LX, LY + .66, .70)], [.15, .14], 'door', 9, .92)
for sx in (LX - .34, LX + .34):
    h.bar((sx, LY, 0), (sx, LY, 1.50), .044, 'timber', .90, 4)
h.bar((LX - .38, LY, 1.44), (LX + .38, LY, 1.44), .042, 'timber', .92, 4)
h.quad([Vector((LX, LY - .10, .46)), Vector((LX, LY + .10, .46)),
        Vector((LX, LY + .10, 1.42)), Vector((LX, LY - .10, 1.42))], 'slate', 1.24, Vector((1, 0, 0)))

# Stacked golden milled planks & raw log pile out front!
for i in range(4):
    for oy in (-.18, .18):
        h.block((0.88, -1.18 + oy, i * .11), (1.02, .18, .07), 'plank' if i % 2 else 'hay', .06, .98)
h.logs(-0.98, -1.18, 0, 1.12, 2, .115, 'x', 'door')
for i in range(20):
    h.dab((LX + R.uniform(-.48, .48), LY + R.uniform(-.62, .62), .03), Z, .10, .05, 'gold', .95, Z)

h.ivy(W[2], .35, 1.35, .30, 3, .068)
h.done()
