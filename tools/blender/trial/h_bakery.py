# --- h_bakery (2 x 2): โรงอบขนมปังหอมกรุ่นและเตาอบโดมอิฐไฟลุก (อัปเกรด — 4x4 หน่วย)
# จุดเด่น: เรือนอบขนมปัง 2 ชั้นหลังคาอุ่น (ROOF='b26842') มีกันสาดผ้าใบลายทางแดง-ครีม ป้ายแขวนขนมปังทอง หน้าต่างจั่วหลังคา
# เตาอบอิฐโดมกลมด้านขวาที่มีไฟส้มทองลุกสว่างกลางวันจริง ('gold'+'cloth') + ปล่องเตาอบ (smoke_0)
# แผงวางขนมปังก้อนทองและบาแก็ตต์อุ่นๆ ไม้พายตักขนมปัง กระสอบแป้งขาว และฟืนสุมเตา
# สัดส่วน: อยู่ใน -2.02..+2.02 (ที่ดิน 2x2 ±2.15), สูง ~4.35 (< 9.0), สามเหลี่ยม <= 9,000

ROOF = 'b26842'
SHUTTER = '547864'

h = House('h_bakery')

# =============================================================================
# 1. COZY 2-STORY BAKERY SHOPHOUSE (เรือนร้านขนมปัง 2 ชั้น + กันสาดลายทาง)
# =============================================================================
B = h.stone_box(-1.72, .62, -.56, 1.42, 0, 1.62, 'sand', 4, 'stone')
W = h.timber_box(-1.80, .70, -.64, 1.50, 1.62, 2.52, .80, .0)
h.gable(-1.80, .70, -.64, 1.50, 2.52, 4.02, 'x', .28, .24, .08, 'roof', 'timber')
h.dormer(-.56, -.58, .38, 2.92, .62, .50)

# Arched bakery doorway, wide serving shop window, striped crimson-cream bakery awning & lantern!
h.door(B[0], .62, .74, 1.36, 'stone', True, True)
h.block((-1.10, -.76, 0), (.92, .38, .10), 'stone', 0, .98)
h.window(B[0], 1.62, .52, .88, .66, False, True)
h.lamp(B[0], 1.06, 1.24)
# Striped crimson-and-cream bakery shop awning over the serving counter window!
for i in range(6):
    x0 = -.68 + .20 * i
    x1 = x0 + .20
    col = 'cloth' if i % 2 == 0 else 'plaster'
    h.quad([Vector((x0, -.56, 1.52)), Vector((x1, -.56, 1.52)),
            Vector((x1, -1.16, 1.22)), Vector((x0, -1.16, 1.22))], col, 1.06, Vector((0, -.45, .89)))
    h.quad([Vector((x0, -1.16, 1.22)), Vector((x1, -1.16, 1.22)),
            Vector((x1, -1.16, 1.09)), Vector((x0, -1.16, 1.09))], col, .94, Vector((0, -1, 0)))

# Windows on side, back & gable ends
h.window(B[3], .98, .58, .44, .56, True, True)
h.window(B[2], .72, .58, .44, .56, True, True)
h.window(B[2], 1.66, .58, .44, .56, False, True)
h.window(h.gables[0], 1.05, .36, .34, .44, False)
h.window(h.gables[1], 1.05, .36, .34, .44, False)

# Wrought-iron hanging bakery sign with sculpted golden loaf!
h.bar((-1.62, -.56, 2.08), (-1.62, -1.10, 2.08), .018, 'iron', .82, 4)
h.bar((-1.62, -.56, 1.88), (-1.62, -.92, 2.08), .014, 'iron', .82, 4)
h.block((-1.62, -.92, 1.66), (.05, .36, .32), 'timber', 0, .92)
h.solid((-1.62, -.92, 1.82), (.055, .13, .085), 'gold', lambda d: 1.18 + .22 * d.z)

# =============================================================================
# 2. DOMED BRICK BAKER'S OVEN WITH BRIGHT DAYLIGHT FIRE & CHIMNEY (smoke_0)
# =============================================================================
OX, OY = 1.24, .34
# Circular stone hearth base
tower(h, OX, OY, .68, 0, .54, 12, 'stone', 3)
disc(h, OX, OY, .545, .72, 'slate', .96, 12)
# Rounded domed whitewashed clay-brick oven chamber!
for j in range(5):
    r0 = .62 * math.cos(j / 5 * 1.45)
    r1 = .62 * math.cos((j + 1) / 5 * 1.45)
    z0 = .54 + .64 * math.sin(j / 5 * 1.45)
    z1 = .54 + .64 * math.sin((j + 1) / 5 * 1.45)
    segs = 12 - j
    for k in range(segs):
        a, b = TAU * (k + .5 * (j % 2)) / segs, TAU * (k + 1 + .5 * (j % 2)) / segs
        p = lambda r, t, z: Vector((OX + r * math.cos(t), OY + r * math.sin(t), z))
        m = (a + b) / 2
        h.quad([p(r0, a, z0), p(r0, b, z0), p(r1, b, z1), p(r1, a, z1)],
               'plaster' if (k + j) % 4 else 'sand', R.uniform(.86, 1.04), Vector((math.cos(m), math.sin(m), .45 + j * .25)))

# Glowing stone-arched oven mouth burning bright orange-gold in daylight!
f = Vector((OX, OY - .62, .56))
h.face([f + Vector((.28 * math.cos(math.pi * k / 8), 0, .38 * math.sin(math.pi * k / 8))) for k in range(9)],
       'cloth', 1.42, Vector((0, -1, .1)))
h.solid(f + Vector((0, -.02, .12)), (.18, .08, .15), 'gold', lambda d: 1.48)
h.solid(f + Vector((-.05, -.03, .18)), (.09, .06, .16), 'cloth', lambda d: 1.46)
for k in range(8):
    a, b = math.pi * k / 8, math.pi * (k + 1) / 8
    q = lambda r, t, o=-.035: f + Vector((r * math.cos(t), o, r * 1.28 * math.sin(t)))
    h.quad([q(.28, a), q(.28, b), q(.42, b), q(.42, a)], 'stone', R.uniform(.88, 1.10), Vector((0, -1, .1)))
h.block(f + Vector((0, -.12, -.08)), (.76, .34, .10), 'stone', 0, 1.04)
# Tall stone oven chimney rising cleanly from rear of oven dome (smoke_0)
h.chimney(OX, OY + .38, .92, 3.05, .36, 'stone')

# =============================================================================
# 3. OVERFLOWING BREAD COUNTER, BAKER'S PEEL, FLOUR SACKS & FIREWOOD
# =============================================================================
# Wooden display table packed with freshly baked golden loaves & baguettes!
h.block((1.06, -1.32, .54), (1.14, .54, .065), 'plank', 0, .96)
h.block((1.06, -1.32, .20), (.96, .42, .045), 'plank', 0, .86)
for sx in (.58, 1.54):
    for sy in (-1.52, -1.12):
        h.bar((sx, sy, 0), (sx, sy, .54), .034, 'timber', .86, 4)
for lx, ly, t in ((.66, -1.38, .2), (.92, -1.24, 1.3), (1.16, -1.40, .1), (1.42, -1.26, 1.1), (1.42, -1.44, .3)):
    h.solid((lx, ly, .63), (.11, .085, .072), 'hay', lambda d: .86 + .30 * d.z)
h.solid((1.04, -1.32, .74), (.12, .09, .075), 'gold', lambda d: .92 + .26 * d.z)
# Wooden long-handled baker's peel leaning beside the oven!
h.bar((1.84, -.64, 0), (1.70, -.34, 1.36), .022, 'plank', .92, 4)
h.block((1.68, -.30, 1.34), (.26, .035, .32), 'plank', .30, 1.05)

# Bulging white flour sacks beside the doorway + firewood stack behind oven
for sx, sy, sr, col in ((-1.74, -1.04, .20, 'plaster'), (-1.40, -1.18, .19, 'plaster'), (-1.62, -1.38, .16, 'sand')):
    h.solid((sx, sy, sr * .85), (sr, sr * .92, sr * 1.04), col, lambda d: .84 + .22 * d.z, ICO1, .10)
    h.limb([(sx, sy, sr * 1.62), (sx, sy, sr * 2.08)], [sr * .26, sr * .40], col, 6, .98)
h.logs(1.52, 1.36, 0, .68, 2, .085, 'x')
h.ivy(B[3], .52, 1.65, .38, 5)
h.ivy(B[2], 1.82, 1.72, .52, 6)
h.shrub(-.34, -1.42, .20, 10, 'bloom')

h.done()
