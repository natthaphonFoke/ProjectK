# --- h_tannery_2x2 (2 x 2): โรงฟอกหนังขนาดกะทัดรัด (วางแทรกในย่านช่าง 2x2 ได้)
# รูปทรงใหญ่: เรือนฟอกหนังหลังคาน้ำตาลอานม้า + บ่อถังฟอกหนัง 2 บ่อ + โครงขึงตากหนัง 2 โครง
# สัดส่วน: อยู่ใน -2.05..+2.05, สูง ~4.55, ไม่เกิน 9,000 สามเหลี่ยม

ROOF = '7e5642'
SHUTTER = '55685e'

h = House('h_tannery_2x2')

# Compact workshop (-1.75..+0.42, -0.25..+1.58)
B = h.stone_box(-1.72, 0.42, -0.25, 1.58, 0, 1.62, 'stone', 4, 'sand')
W = h.timber_box(-1.80, 0.50, -0.33, 1.66, 1.62, 2.68, .78, .46)
h.gable(-1.80, 0.50, -0.33, 1.66, 2.68, 4.18, 'x', .24, .20, .06, 'roof', 'timber', (1, 1), 'timber')
h.chimney(-1.32, 1.08, 2.85, 4.55, .36, 'stone')

h.door(B[0], .78, .70, 1.30, 'stone', True, True)
h.window(B[0], 1.62, .52, .38, .48, False, False, False, 'sand')
h.window(B[3], .92, .52, .38, .48, False, False, False, 'sand')
h.window(B[2], 1.06, .52, .40, .48, False, False, False, 'sand')
for u in (.65, 1.62):
    h.window(W[0], u, .30, .38, .46, True, False)
    h.window(W[2], u, .30, .38, .46, True, False)
h.window(W[1], .98, .30, .38, .46, True, False)
h.window(W[3], .98, .30, .38, .46, True, False)

# 2 wooden tanning vats on right side (+X)
for vx, vy, col in ((1.18, 0.85, 'door'), (1.28, -0.15, 'gold')):
    h.limb([(vx, vy, 0), (vx, vy, .48)], [.36, .39], 'timber', 10, .90)
    h.limb([(vx, vy, .36), (vx, vy, .41)], [.40, .40], 'iron', 10, .82)
    disc(h, vx, vy, .45, .35, col, .98, 10)
    h.bar((vx - .08, vy - .06, .36), (vx + .18, vy + .14, .92), .020, 'plank', .95, 4)

# 2 stretched hide-drying A-frames in front!
for hx, hy, turn, col in ((0.92, -1.28, -0.20, 'sand'), (-1.18, -1.25, 0.28, 'plank')):
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((hx, hy, 0)) + m @ Vector((a, b, c2))
    h.bar(at(-.38, -.05, 0), at(-.38, .08, 1.08), .028, 'timber', .88, 4)
    h.bar(at( .38, -.05, 0), at( .38, .08, 1.08), .028, 'timber', .88, 4)
    h.bar(at(-.42, -.02, .20), at(.42, -.02, .20), .024, 'timber', .88, 4)
    h.bar(at(-.42,  .07, 1.00), at(.42, .07, 1.00), .024, 'timber', .92, 4)
    for sx in (-.34, .34):
        h.bar(at(sx, .40, 0), at(sx, .08, .98), .022, 'timber', .82, 4)
    n = m @ Vector((0, -1, .15)).normalized()
    pts = [at(-.30, -.01, .25), at(.30, -.01, .25), at(.25, .03, .60), at(.32, .06, .94), at(-.32, .06, .94), at(-.25, .03, .60)]
    h.face(pts, col, 1.04, n)
    h.face(list(reversed(pts)), col, .84, -n)

h.barrel(-0.22, -0.78, .19, .44)
h.ivy(B[2], .45, 1.55, .34, 3, .068)
h.done()
