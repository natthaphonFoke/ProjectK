# --- h_smithy (2 x 2): โรงตีเหล็กและเตาหลอมไฟลุก (อัปเกรด — 4x4 หน่วย)
# จุดเด่น: เรือนหินสีเทาเข้มแข็งแกร่งหลังคาหินชนวน (ROOF='5e5d66') เพิงเปิดโล่งด้านขวามีเตาหลอมไฟลุกสีส้มทองสว่างกลางวันจริง
# ('gold'+'cloth') พร้อมปล่องควันหินหนา (smoke_0) ทั่งตีเหล็กพร้อมแท่งเหล็กร้อนแดง+ค้อนช่าง ถังน้ำชุบ เครื่องสูบลม ป้ายเกือกม้าแขวน
# และชั้นวางดาบ/ขวาน/เกือกม้าเหล็ก
# สัดส่วน: อยู่ใน -2.02..+2.02 (ที่ดิน 2x2 ±2.15), สูง ~4.3 (< 9.0), สามเหลี่ยม <= 9,000

ROOF = '5e5d66'
SHUTTER = '9c4e40'

h = House('h_smithy')

# =============================================================================
# 1. STURDY STONE SMITHY WORKSHOP & OPEN FORGE LEAN-TO (เรือนหิน + เพิงเตาหลอม)
# =============================================================================
B = h.stone_box(-1.72, .26, -.46, 1.46, 0, 1.96, 'stone', 5, 'sand')
h.gable(-1.72, .26, -.46, 1.46, 1.96, 3.48, 'y', .26, .22, .07, 'roof', 'timber')

# Heavy iron-banded workshop door, shuttered windows, lantern & hanging horseshoe sign!
h.door(B[0], .72, .76, 1.38, 'timber', True, True)
h.block((-1.00, -.64, 0), (.90, .34, .10), 'stone', 0, .96)
h.window(B[0], 1.54, .64, .38, .54, True, False)
h.window(h.gables[0], .99, .34, .34, .44, False)
h.window(h.gables[1], .99, .34, .32, .42, False)
h.window(B[3], .96, .64, .44, .54, True, True)
h.window(B[2], .96, .64, .44, .54, True, False)
h.lamp(B[0], 1.16, 1.32)

# Sculpted iron horseshoe hanging sign projecting from the front corner!
h.bar((-1.54, -.46, 1.72), (-1.54, -.98, 1.72), .018, 'iron', .82, 4)
h.bar((-1.54, -.46, 1.52), (-1.54, -.82, 1.72), .014, 'iron', .82, 4)
h.block((-1.54, -.82, 1.34), (.05, .32, .30), 'plank', 0, .90)
# U-shaped iron horseshoe mounted on both faces of the hanging sign
for k in range(7):
    a0, a1 = math.pi * (.15 + .70 * k / 7), math.pi * (.15 + .70 * (k + 1) / 7)
    p0 = Vector((-1.54, -.82 + .095 * math.cos(a0), 1.46 + .105 * math.sin(a0)))
    p1 = Vector((-1.54, -.82 + .095 * math.cos(a1), 1.46 + .105 * math.sin(a1)))
    h.bar(p0, p1, .018, 'iron', .95, 4)

# Open-sided heavy timber forge lean-to roof projecting to the right (+X)
h.shed(B[1], .04, 1.88, 1.54, 2.04, 1.52, 'roof', True, 0, .24)

# =============================================================================
# 2. ROARING STONE BLACKSMITH FORGE, CHIMNEY HOOD & BELLOWS (smoke_0)
# =============================================================================
FX, FY = 1.06, 1.02
h.block((FX, FY, 0), (1.16, .78, .76), 'slate', 0, .92)
h.block((FX, FY - .04, .76), (.92, .56, .06), 'iron', 0, .64)
# Glowing bed of orange-gold coals & rising daylight flames!
h.block((FX, FY - .04, .80), (.74, .42, .05), 'cloth', 0, 1.40)
h.solid((FX, FY - .04, .92), (.24, .18, .22), 'gold', lambda d: 1.48)
h.solid((FX + .08, FY - .08, .98), (.14, .12, .26), 'cloth', lambda d: 1.45)
h.solid((FX - .12, FY - .02, .94), (.13, .12, .20), 'gold', lambda d: 1.46)
# Tapered slate chimney hood & massive square forge chimney (smoke_0)
h.quad([(FX - .44, FY - .34, 1.66), (FX + .44, FY - .34, 1.66),
        (FX + .30, FY + .04, 2.16), (FX - .30, FY + .04, 2.16)], 'slate', .78, Vector((0, -1, .45)))
h.chimney(FX + .02, FY + .32, .76, 4.02, .58, 'stone')

# Leather-and-wood bellows resting beside the forge hearth
h.block((1.62, .56, .58), (.36, .48, .12), 'plank', -.22, .92)
h.block((1.62, .56, .66), (.30, .40, .14), 'timber', -.22, .76)
h.bar((1.44, .72, .68), (1.26, .88, .76), .028, 'iron', .86, 4)

# =============================================================================
# 3. ANVIL WITH GLOWING BAR, QUENCH BARREL, WEAPON RACK & ORE CRATE
# =============================================================================
# Massive oak anvil block + classic horned black-iron anvil + glowing hot steel bar + smith's hammer!
AX, AY = .82, -.30
h.limb([(AX, AY, 0), (AX, AY, .44)], [.25, .22], 'timber', 9, .92)
h.block((AX, AY, .44), (.28, .20, .10), 'iron', .20, .86)
h.block((AX, AY, .54), (.54, .22, .13), 'iron', .20, 1.12)
h.limb([(AX + .25, AY + .05, .61), (AX + .45, AY + .09, .62)], [.080, .022], 'iron', 6, 1.08)
# Glowing orange-gold forged iron bar resting across the anvil!
h.block((AX - .06, AY - .02, .67), (.36, .06, .035), 'gold', .32, 1.48)
h.bar((AX - .22, AY + .06, .69), (AX + .18, AY - .14, .78), .024, 'plank', .94, 4)
h.block((AX - .24, AY + .07, .64), (.11, .19, .11), 'iron', .20, 1.04)

# Water quenching barrel with bright turquoise water surface!
h.barrel(1.58, -.16, .22, .48)
disc(h, 1.58, -.16, .485, .17, 'magic', .88, 10)

# Wall-mounted rack of forged broadswords & iron tongs inside the open forge bay
h.bar((.32, .42, 1.56), (.32, 1.28, 1.56), .022, 'iron', .88, 4)
for sy in (.54, .76, .98, 1.18):
    h.bar((.32, sy, 1.54), (.32, sy, 1.06), .018, 'iron', 1.08, 4)
    h.block((.32, sy, 1.40), (.05, .14, .03), 'gold', 0, 1.20)
# Front weapon/tool display rack beside the anvil
for sx in (.42, .58, .74):
    h.bar((sx, -1.26, 0), (sx, -1.16, 1.12), .018, 'iron', 1.06, 4)
h.bar((.34, -1.20, .56), (.84, -1.20, .56), .028, 'timber', .88, 4)

# Charcoal/iron-ore crate & split fuel logs outside the front-left corner
h.logs(-1.08, -.92, 0, .78, 3, .080, 'x')
crate(h, -1.68, -1.04, 0, .38, .22)
for _ in range(7):
    h.solid((-1.68 + R.uniform(-.11, .11), -1.04 + R.uniform(-.11, .11), .40), (.065, .060, .055), 'iron', lambda d: .72 + .24 * d.z)
h.ivy(B[3], 1.48, 2.05, .34, 5)
h.shrub(-1.80, -.12, .20, 10, 'gold')

h.done()
