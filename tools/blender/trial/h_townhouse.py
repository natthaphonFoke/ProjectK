# --- h_townhouse (2 x 2): ทาวน์เฮาส์โครงไม้ทรงสูงสไตล์พ่อค้าในเมือง (อัปเกรดจากของเดิม 5 บรรทัด — 4x4 หน่วย)
# จุดเด่น: ชั้นล่างหินครีมมีซุ้มประตูโค้งและกันสาดผ้าใบลายทาง ชั้น 2-3 โครงไม้ยื่นค้ำด้วยคันทวยไม้ หลังคาจั่วชัน (ROOF='965242')
# มีรอกชักสินค้าหน้าจั่วห้องใต้หลังคา หน้าต่างบานพับพร้อมกระบะดอกไม้ โคมไฟข้างประตู ปล่องไฟสูง (smoke_0) และเถาไอวี่

ROOF = '965242'
SHUTTER = '4e6c78'

h = House('h_townhouse')

# Warm limestone ground floor + jettied overhanging upper timber story + steep gable roof
B = h.stone_box(-1.14, 1.14, -.88, 1.18, 0, 1.64, 'sand', 4, 'stone')
W = h.timber_box(-1.30, 1.30, -1.08, 1.30, 1.68, 3.24, .82, .42)
h.gable(-1.30, 1.30, -1.08, 1.30, 3.24, 5.02, 'y', .24, .26, .06, 'roof', 'timber')

# Carved timber corbel brackets supporting the jettied upper floor!
for ux in (-1.06, -.36, .36, 1.06):
    h.block((ux, -1.02, 1.48), (.13, .28, .22), 'timber', 0, .90)
for uy in (-.76, .16, 1.04):
    for sx in (-1.22, 1.22):
        h.block((sx, uy, 1.48), (.24, .13, .22), 'timber', 0, .88)

# Arched ground portal + miniature striped shop-window awning + wrought-iron street lamp!
h.door(B[0], .74, .76, 1.38, 'stone', True, True)
h.block((-.40, -1.04, 0), (.92, .32, .10), 'stone', 0, .98)
h.lamp(B[0], 1.24, 1.34)
# Small striped fabric canopy over the right ground window
for i in range(4):
    x0 = .18 + .22 * i
    x1 = x0 + .22
    col = 'cloth' if i % 2 == 0 else 'plaster'
    h.quad([Vector((x0, -.88, 1.36)), Vector((x1, -.88, 1.36)),
            Vector((x1, -1.32, 1.14)), Vector((x0, -1.32, 1.14))], col, 1.06, Vector((0, -.45, .89)))

# Shuttered flower-box windows on all 4 facades
h.window(B[0], 1.72, .58, .46, .54, True, True)
h.window(W[0], .66, .52, .42, .60, True, True)
h.window(W[0], 1.94, .52, .42, .60, True, True)
h.window(h.gables[0], 1.30, .36, .42, .56, True, True)
h.window(h.gables[1], 1.30, .36, .36, .48, False)
for side in (W[1], W[3]):
    h.window(side, .64, .52, .42, .58, True, True)
    h.window(side, 1.76, .52, .42, .58, True, True)
h.window(W[2], .84, .52, .42, .58, True, True)
h.window(W[2], 1.76, .52, .42, .58, True, True)
h.window(B[1], 1.02, .58, .40, .52, False)
h.window(B[3], 1.02, .58, .40, .52, False)

# Iconic Medieval Attic Hoist Beam & Pulley Rope projecting from the front gable peak!
h.bar((0, -1.06, 4.52), (0, -1.78, 4.52), .048, 'timber', .90, 5)
h.bar((0, -1.06, 4.18), (0, -1.52, 4.52), .030, 'timber', .86, 4)
h.bar((0, -1.68, 4.52), (0, -1.68, 3.82), .012, 'hay', .92, 4)
h.solid((0, -1.68, 3.76), .065, 'iron', lambda d: .85)

# Tall chimney (smoke_0) + ivy + merchant barrels & shrubs
h.chimney(-.82, .58, 3.60, 5.38, .38, 'stone')
h.ivy(B[1], 1.62, 1.95, .48, 6)
h.ivy(B[0], 2.10, 2.25, .16, 4)
h.ivy(B[2], 1.05, 1.75, .82, 6)
h.barrel(1.48, .36, .19, .44)
crate(h, 1.50, -.26, 0, .40, .14)
h.shrub(1.50, -1.08, .26, 14, 'bloom')
h.shrub(-1.46, -.74, .24, 12, 'gold')

h.done()
