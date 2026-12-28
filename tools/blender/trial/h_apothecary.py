# --- h_apothecary (3 x 3): ร้านปรุงยาและแปรธาตุ (ชุด B — กลางน้ำผลิตโพชันรักษาและยาบัฟให้โรงพยาบาลและกิลด์)
# รูปทรงใหญ่ 3 ก้อน:
#   1) ร้านปรุงยา 2 ชั้นทรงนิทาน (ชั้นล่างหิน ชั้นบนโครงไม้ปูนครีมยื่น หลังคาสีครามเขียวหม่นชัน ROOF='506a78' + หน้าต่างหลังคา + มุขหน้าต่างขวดยา)
#   2) เตาหลอมกลั่นยาหินด้านข้างขวาพร้อมท่อทองแดงขดเป็นเกลียวเชื่อมต่อปล่องควันสูง
#   3) ซุ้มหม้อปรุงยาเหล็กด้านหน้าซ้ายที่มีน้ำยาเรืองแสงสีฟ้า (magic 1 จุด) + ป้ายแขวนรูปขวดยาขนาดใหญ่ + ชั้นโชว์ขวดยาหลากสี
# สัดส่วนผนังต่อหลังคา: ชั้นล่างหิน 1.92, ชั้นบนโครงไม้ 1.46 (รวม 3.38), หลังคาชันถึง 5.75, ปล่องกลั่นยาถึง 6.45
# จุดเด่นที่จำได้จากไกล: หลังคาครามเขียวชัน + เตากลั่นยาท่อทองแดงขด + หม้อปรุงยาเรืองแสงสีฟ้า + ป้ายขวดยาแขวน + ชั้นขวดยาแดง-ทอง-เขียว
# ของเล็กเล่าเรื่อง: หม้อปรุงยาเรืองแสง (magic), ป้ายแขวนขวดยา, ชั้นขวดยาหลากสี 8 ขวด, ครกบดสมุนไพร, พวงสมุนไพรตากแห้ง

ROOF = '506a78'
SHUTTER = 'a46b48'

h = House('h_apothecary')

# =============================================================================
# HELPERS
# =============================================================================
def warm_lamp(w, u, v):
    h.bar(w.at(u, v, 0), w.at(u, v, .20), .016, 'iron', .85, 4)
    c = w.at(u, v - .10, .20)
    h.block(c - Z * .06, (.10, .10, .13), 'gold', 0, 1.46)
    h.solid(c + Z * .01, (.045, .045, .055), 'cloth', lambda d: 1.42)
    h.block(c + Z * .07, (.14, .14, .03), 'iron', 0, .82)

def potion_flask(x, y, z, r=.085, col='cloth'):
    """Round alchemical potion flask with narrow neck and cork stopper."""
    h.solid((x, y, z + r), (r, r, r * 1.02), col, lambda d: .95 + .25 * d.z)
    h.limb([(x, y, z + r * 1.75), (x, y, z + r * 2.55)], [r * .42, r * .36], 'plaster', 7, 1.05)
    h.limb([(x, y, z + r * 2.52), (x, y, z + r * 2.90)], [r * .38, r * .44], 'plank', 7, .96)

def potion_sign(x, y, z):
    """Hanging wrought-iron apothecary sign with sculpted giant potion flask emblem."""
    h.bar((x, y, z + .45), (x, y - .56, z + .45), .022, 'iron', .84, 5)
    h.bar((x, y, z + .20), (x, y - .30, z + .45), .016, 'iron', .84, 4)
    sy = y - .34
    h.block((x, sy, z), (.05, .44, .42), 'timber', 0, .92)
    h.block((x, sy, z + .03), (.065, .36, .34), 'plaster', 0, 1.06)
    # Sculpted red-ruby potion flask embossed on both sides of the hanging sign!
    h.solid((x, sy, z + .14), (.052, .11, .11), 'cloth', lambda d: 1.15)
    h.block((x, sy, z + .23), (.085, .07, .09), 'gold', 0, 1.24)

# =============================================================================
# 1. TWO-STORY ALCHEMIST & APOTHECARY SHOP (ร้านปรุงยา 2 ชั้นทรงนิทาน)
# =============================================================================
AX0, AX1 = -1.95, 1.38
AY0, AY1 = -0.82, 1.72
GZ1 = 1.92
UZ1 = 3.38
ARIDGE = 5.72

B = h.stone_box(AX0, AX1, AY0, AY1, 0, GZ1, 'sand', 5, 'stone')
W = h.timber_box(AX0 - .12, AX1 + .12, AY0 - .12, AY1 + .12, GZ1, UZ1, .82, .46)
h.gable(AX0 - .12, AX1 + .12, AY0 - .12, AY1 + .12, UZ1, ARIDGE, 'x', .28, .24, .08, 'roof', 'timber', (1, 1), 'timber')

# Cute front & back dormers on the steep mystic teal-indigo roof
h.dormer(-0.28, -0.78, 0.32, 3.86, .66, .54, False)
h.dormer( 0.25,  1.60, 0.65, 3.90, .62, .50, False)

# Front arched door, warm lantern, shuttered windows, and attic windows
h.door(B[0], 1.05, .82, 1.48, 'stone', True, True)
warm_lamp(B[0], 1.62, 1.42)
h.window(B[0], 2.48, .66, .56, .64, False, True, False, 'timber')
h.window(B[3], 1.26, .66, .44, .56, False, False, False, 'stone')
for u in (.85, 2.38):
    h.window(B[2], u, .66, .44, .56, False, False, False, 'stone')
    h.window(W[2], u, .44, .46, .58, True, True)
for u in (.85, 2.02, 3.02):
    h.window(W[0], u, .44, .46, .58, True, True)
for u in (.85, 1.95):
    h.window(W[3], u, .44, .46, .58, True, True)
h.window(W[1], 1.38, .44, .46, .58, True, True)
for g in (h.gables[0], h.gables[1]):
    h.window(g, g.L / 2, .32, .40, .54, False, True)

# Hanging Apothecary Potion-Bottle Sign on front-left timber corner!
potion_sign(AX0 - .10, AY0 - .12, 2.08)

# =============================================================================
# 2. ALEMBIC DISTILLATION FURNACE & COILED COPPER TUBE (เตากลั่นยาท่อทองแดงขด)
# =============================================================================
FX, FY = 1.88, 0.48
# Rounded stone alchemy furnace hearth + tall crooked masonry chimney stack
tower(h, FX, FY, .64, 0, 1.85, 10, 'stone', 4)
band(h, FX, FY, .64, 1.74, .12, .08, 10, 'sand')
h.chimney(FX, FY, 1.85, 6.28, .48, 'stone')
# Glowing warm furnace firebox opening facing front (-Y)!
h.block((FX, FY - .58, .38), (.42, .16, .44), 'iron', 0, .75)
h.solid((FX, FY - .64, .56), (.15, .08, .14), 'gold', lambda d: 1.48)
h.solid((FX, FY - .66, .62), (.09, .07, .12), 'cloth', lambda d: 1.44)
# Giant coiled golden-copper alchemical condenser dome & spiral coil tube outside furnace!
h.limb([(FX, FY - .68, 1.05), (FX, FY - .68, 1.48), (FX, FY - .68, 1.72)], [.28, .26, .08], 'gold', 10, 1.18)
coil_pts = [Vector((FX + .42 * math.cos(t * 2.4), FY - .68 + .16 * math.sin(t * 2.4), 1.70 + .34 * t)) for t in (0, .4, .8, 1.2, 1.6, 2.0, 2.4, 2.8)]
h.limb(coil_pts, [.042] * len(coil_pts), 'gold', 6, 1.22)

# =============================================================================
# 3. BUBBLING MAGIC POTION CAULDRON & DISPLAY STALL (หม้อปรุงยาเรืองแสง + ชั้นขวดยา)
# =============================================================================
# Front-left timber awning sheltering the bubbling alchemical cauldron!
h.shed(B[0], .08, 1.32, 1.42, 1.82, 1.16, 'roof', True, 0, .22)
CX, CY = -1.32, -1.48
# Stone hearth ring + blazing fire embers + heavy cast-iron cauldron!
for k in range(8):
    a = TAU * k / 8
    cobble(h, (CX + .34 * math.cos(a), CY + .34 * math.sin(a), .08), (.10, .10, .09), 'stone')
h.solid((CX, CY, .16), (.22, .22, .12), 'gold', lambda d: 1.48)
h.limb([(CX, CY, .18), (CX, CY, .44), (CX, CY, .66), (CX, CY, .74)], [.24, .38, .32, .36], 'iron', 12, .78)
# Glowing Sky-Cyan Bubbling Magic Brew ('magic' — sole glowing magical centerpiece!)
disc(h, CX, CY, .71, .30, 'magic', 1.05, 12)
for bx, by, bz, br in ((-.08, .05, .80, .065), (.10, -.04, .86, .055), (.02, .08, .96, .045), (-.06, -.08, 1.04, .035)):
    h.solid((CX + bx, CY + by, bz), (br, br, br), 'magic', lambda d: .92 + .18 * d.z)

# Front-right Apothecary Potion Display Table overflowing with red/gold/teal flasks + mortar!
TX, TY = 0.72, -1.46
h.block((TX, TY, .56), (1.16, .48, .06), 'plank', -.06, .95)
for sx in (-.48, .48):
    for sy in (-.18, .18):
        p = Vector((TX, TY, 0)) + Matrix.Rotation(-.06, 3, 'Z') @ Vector((sx, sy, 0))
        h.bar(p, p + Z * .56, .028, 'timber', .86, 4)
for ox, oy, col in ((-.40, -.05, 'cloth'), (-.22, .06, 'gold'), (-.04, -.04, 'roof'),
                    (.14, .06, 'cloth'), (.32, -.05, 'bloom'), (.44, .05, 'gold')):
    p = Vector((TX, TY, .62)) + Matrix.Rotation(-.06, 3, 'Z') @ Vector((ox, oy, 0))
    potion_flask(p.x, p.y, p.z, .072, col)

# Herb pots, barrels & climbing ivy
for hx, hy, col in ((-2.18, -1.02, 'bloom'), (1.62, -1.35, 'gold')):
    h.limb([(hx, hy, 0), (hx, hy, .24)], [.14, .18], 'shutter', 8, .94)
    h.solid((hx, hy, .34), (.16, .16, .16), 'leaf', lambda d: .65 + .35 * d.z)
    for k in range(8):
        h.dab((hx + R.uniform(-.14, .14), hy + R.uniform(-.14, .14), R.uniform(.32, .52)),
              Z, .052, .042, col if k < 4 else 'leaf', 1.05, Z)

h.barrel(-2.28, 0.25, .20, .46)
h.ivy(B[3], .40, 1.95, .36, 3, .068)
h.ivy(B[2], .75, 1.95, .44, 4, .068)
h.shrub(-2.22, 1.78, .25, 12, 'bloom')

h.done()
