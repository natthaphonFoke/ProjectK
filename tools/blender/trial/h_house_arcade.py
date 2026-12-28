# --- h_house_arcade (2 x 2): บ้านใต้ถุนโค้งและซุ้มค้าขายชั้นล่าง (อัปเกรดจากของเดิม 9 บรรทัด — 4x4 หน่วย)
# จุดเด่น: ชั้นล่างเปิดโถงทางเดินใต้ถุนเสาไม้โอ๊ค 4 ต้นพร้อมค้ำยันทแยง มีแผงวางขนมปัง-ตะกร้าสินค้า ถังไวน์ และลังของใต้ถุน
# ชั้นบนโครงไม้ปูนครีมยื่นคลุมทางเดิน มีหน้าต่างจั่วคู่บนหลังคาสีอบเชยอุ่น (ROOF='8b5e42') โคมแขวนใต้ถุน และปล่องไฟ (smoke_0)

ROOF = '8b5e42'
SHUTTER = '507058'

h = House('h_house_arcade')

# Recessed stone ground wall + full overhanging half-timbered upper story + warm roof with twin dormers
B = h.stone_box(-1.42, 1.42, .12, 1.38, 0, 1.66, 'stone', 5, 'sand')
W = h.timber_box(-1.50, 1.50, -1.10, 1.44, 1.72, 3.16, .84, .44)
h.quad([Vector((-1.50, -1.10, 1.70)), Vector((1.50, -1.10, 1.70)),
        Vector((1.50, 1.44, 1.70)), Vector((-1.50, 1.44, 1.70))], 'timber', .52, -Z)
h.gable(-1.50, 1.50, -1.10, 1.44, 3.16, 4.52, 'x', .28, .24, .08, 'roof', 'timber')
h.dormer(-.72, -.88, .18, 3.58, .56, .48)
h.dormer( .72, -.88, .18, 3.58, .56, .48)

# Cobblestone arcade pavement + 4 heavy oak colonnade posts on stone bases with curved knee braces!
h.block((0, -.48, 0), (2.96, 1.24, .06), 'stone', 0, .95)
for px in (-1.36, -.46, .46, 1.36):
    h.block((px, -.98, .06), (.28, .28, .24), 'stone', 0, .98)
    h.bar((px, -.98, .28), (px, -.98, 1.72), .078, 'timber', .90, 6)
    for sd in (-1, 1):
        if -1.45 < px + sd * .34 < 1.45:
            h.bar((px, -.98, 1.28), (px + sd * .34, -.98, 1.70), .040, 'timber', .86, 4)
for px in (-1.36, 1.36):
    h.bar((px, -.38, .06), (px, -.38, 1.72), .072, 'timber', .90, 5)
h.bar((-1.42, -.98, 1.66), (1.42, -.98, 1.66), .078, 'timber', .92, 5)
# Warm hanging lantern right under the center arcade bay!
h.bar((0, -.98, 1.66), (0, -.98, 1.44), .014, 'iron', .82, 4)
h.block((0, -.98, 1.22), (.16, .16, .22), 'gold', 0, 1.44)

# Recessed ground doorway + windows + cozy covered arcade market display bench & cargo!
h.door(B[0], 1.42, .76, 1.38, 'sand', True, True)
h.window(B[0], .54, .58, .44, .54, True, True)
h.window(B[0], 2.30, .58, .44, .54, True, True)
# Wooden produce counter tucked under right bay of the arcade
h.block((.88, -.32, .54), (.82, .42, .06), 'plank', 0, .95)
for sx in (.54, 1.22):
    for sy in (-.48, -.16):
        h.bar((sx, sy, .06), (sx, sy, .54), .028, 'timber', .86, 4)
for ox, col in ((.68, 'cloth'), (.88, 'gold'), (1.08, 'leaf')):
    h.solid((ox, -.32, .64), (.09, .09, .07), col, lambda d: .90 + .24 * d.z)
# Stacked barrels & crates tucked neatly under the left bay of the arcade
h.barrel(-1.02, -.24, .21, .48)
crate(h, -.54, -.20, .06, .42, .16)
crate(h, -.52, -.18, .48, .30, -.20)

# Upper half-timbered shuttered windows & blooming flower boxes on all 4 facades!
for u, fl in ((.48, True), (1.50, False), (2.52, True)):
    h.window(W[0], u, .46, .42, .58, True, fl)
h.window(W[1], 1.26, .46, .44, .58, True, True)
h.window(W[3], 1.26, .46, .44, .58, True, True)
h.window(W[2], .84, .46, .44, .58, True, True)
h.window(W[2], 2.16, .46, .44, .58, True, True)
h.window(h.gables[0], 1.26, .34, .34, .46, False, True)
h.window(h.gables[1], 1.26, .34, .34, .46, False)

# Chimney (smoke_0) + ivy + corner flower shrubs
h.chimney(1.04, .78, 3.35, 5.02, .42, 'stone')
h.ivy(B[1], .62, 1.75, .52, 6)
h.ivy(B[2], 1.45, 1.75, 1.05, 7)
h.shrub(1.68, -1.14, .26, 14, 'bloom')
h.shrub(-1.68, -1.12, .24, 12, 'gold')

h.done()
