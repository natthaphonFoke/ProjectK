# --- h_fishery_2x2 (2 x 2): กระท่อมประมงขนาดกะทัดรัด (วางเรียงเลียบฝั่ง 2x2 ได้หลายหลัง)
# รูปทรงใหญ่: กระท่อมประมงชานไม้เตี้ยหลังคาฟ้าหินชนวน + ราวตากปลา 4 ตัว + แหอวน + คันเบ็ด + ถังปลาสด
# สัดส่วน: อยู่ใน -2.05..+2.05, สูง ~4.35, ไม่เกิน 9,000 สามเหลี่ยม

ROOF = '4e6e7c'
SHUTTER = 'a85848'

h = House('h_fishery_2x2')

DZ = 0.24
# Compact timber wharf deck (-1.85..+1.85, -1.65..+1.55)
h.block((0, -0.05, DZ - .08), (3.65, 3.15, .10), 'plank', 0, .92)
for px in (-1.72, 0.0, 1.72):
    for py in (-1.52, 0.0, 1.42):
        h.bar((px, py, 0), (px, py, DZ + .02), .075, 'timber', .84, 5)
for bx in (-1.68, 1.68):
    h.bar((bx, -1.50, DZ), (bx, -1.50, DZ + .40), .075, 'timber', .88, 6)
    h.limb([(bx, -1.50, DZ + .20), (bx, -1.50, DZ + .28)], [.088, .088], 'hay', 7, .96)
h.block((0.18, -1.78, 0), (.92, .30, .14), 'plank', 0, .95)

# Cozy fisherman's plank cottage on back-left
CX0, CX1 = -1.68, 0.58
CY0, CY1 = -0.30, 1.38
h.stone_box(CX0, CX1, CY0, CY1, DZ, DZ + .52, 'stone', 4, 'sand')
W = h.plank_box(CX0 + .02, CX1 - .02, CY0 + .02, CY1 - .02, DZ + .52, 2.02, 'plank')
h.gable(CX0 + .02, CX1 - .02, CY0 + .02, CY1 - .02, 2.02, 3.55, 'x', .26, .22, .07, 'roof', 'timber', (1, 1), 'timber')
h.chimney(-1.22, 0.88, 2.35, 4.18, .34, 'stone')

h.door(W[0], 1.25, .68, 1.22, 'timber', False, True)
h.window(W[0], .48, .36, .34, .44, True, False)
h.window(W[1], .82, .36, .38, .46, True, True)
h.window(W[3], .82, .36, .38, .46, True, False)
h.window(W[2], 1.12, .36, .40, .46, True, False)
h.window(h.gables[1], h.gables[1].L / 2, .22, .30, .38, False, False)

# Fish drying rack with 4 silver fish on front-left!
RX0, RX1, RY = -1.65, -0.58, -1.08
h.bar((RX0, RY, DZ), (RX0, RY, DZ + 1.18), .038, 'timber', .88, 4)
h.bar((RX1, RY, DZ), (RX1, RY, DZ + 1.18), .038, 'timber', .88, 4)
h.bar((RX0 - .06, RY, DZ + 1.12), (RX1 + .06, RY, DZ + 1.12), .032, 'timber', .92, 4)
for i in range(4):
    fx = RX0 + .14 + (RX1 - RX0 - .28) * i / 3
    h.bar((fx, RY, DZ + 1.10), (fx, RY, DZ + 1.00), .008, 'hay', .90, 4)
    h.limb([(fx, RY, DZ + 1.00), (fx, RY, DZ + .84), (fx, RY, DZ + .66)], [.024, .056, .016], 'slate', 6, 1.14)

# Mini wooden skiff / boat tucked vertically/alongside right deck edge + fishing net + barrels!
bx, by = 1.22, 0.15
for sy in (-.68, .68):
    h.bar((bx - .22, by + sy, DZ), (bx + .22, by + sy, DZ), .028, 'timber', .86, 4)
h.limb([(bx, by - .82, DZ + .18), (bx, by - .42, DZ + .16), (bx, by + .42, DZ + .16), (bx, by + .82, DZ + .18)],
       [.08, .32, .32, .12], 'plank', 7, .94)
h.bar((bx - .05, by - .68, DZ + .34), (bx + .06, by + .72, DZ + .36), .016, 'hay', .96, 4)

# Draped fishing net on front-right rail + fishing rods + fish barrels
h.bar((0.72, -1.48, DZ), (0.72, -1.48, DZ + .72), .032, 'timber', .88, 4)
h.bar((1.62, -1.48, DZ), (1.62, -1.48, DZ + .72), .032, 'timber', .88, 4)
h.bar((0.70, -1.48, DZ + .68), (1.64, -1.48, DZ + .68), .028, 'timber', .92, 4)
h.cloth((0.76, -1.49, DZ + .66), (1.58, -1.49, DZ + .66), .54, 'sand', .10, .94, (0, -1, .2), 4)
for rx in (0.68, 0.78):
    h.bar((rx, -0.45, DZ), (rx - .10, -0.28, DZ + 1.55), .014, 'hay', .96, 4)
h.barrel(1.18, -0.95, .20, .44)
crate(h, 0.78, -0.98, DZ, .38, .12)

h.ivy(W[2], .40, 1.45, .32, 3, .068)
h.done()
