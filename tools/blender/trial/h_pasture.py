# --- h_pasture (3 x 3): ทุ่งเลี้ยงแกะและโรงตัดขนแกะ (อัปเกรด — 6x6 หน่วย)
# รูปทรงใหญ่ 3 ก้อน:
#   1) รั้วคอกไม้รอบทุ่งกว้าง (เว้นลานกลางเปิดโล่งให้ฝูงแกะที่เดินในเกมเดินได้สบาย!) พร้อมซุ้มประตูไม้แกะสลักป้ายรูปแกะและบานประตูเปิดรับ
#   2) โรงนาแกะและเพิงตัดขนแกะด้านหลังซ้ายหลังคาอุ่น (ROOF='8d6246') มีช่องฟางชั้นบน+รอกชักฟาง และกองฟางม้วนกลม
#   3) รางน้ำหินใสสีฟ้าสว่างกลางวัน ('magic'), รางหญ้าฟางทอง, โต๊ะตัดขนแกะพร้อมกรรไกร, กระสอบขนแกะฟู 4 ใบ และดอกไม้ป่า
# สัดส่วน: อยู่ใน -2.98..+2.98 (ที่ดิน 3x3 ±3.15), สูง ~3.45 (< 10.0), สามเหลี่ยม <= 20,000

ROOF = '8d6246'
SHUTTER = '5a7858'

h = House('h_pasture')

# =============================================================================
# 1. FENCED ALPINE MEADOW & CARVED SHEEP GATE ARCH (รั้วทุ่ง + ซุ้มประตูรูปแกะ)
# =============================================================================
E = 2.78
h.fence([(-.62, -E), (-E, -E), (-E, E), (E, E), (E, -E), (.62, -E)], .64)
# Tall timber pasture entrance gate posts + hanging carved wooden sheep signboard!
for sx in (-.62, .62):
    h.bar((sx, -E, 0), (sx, -E, 1.62), .075, 'timber', .90, 6)
    h.solid((sx, -E, 1.66), .085, 'gold', lambda d: 1.18)
h.bar((-.80, -E, 1.56), (.80, -E, 1.56), .062, 'timber', .92, 6)
h.block((0, -E - .02, 1.08), (.68, .06, .36), 'plank', 0, .96)
for sx in (-.22, .22):
    h.bar((sx, -E, 1.42), (sx, -E, 1.56), .012, 'iron', .82, 4)
# Sculpted fluffy white sheep silhouette emblem on the hanging gate signboard!
sc = Vector((0, -E - .06, 1.26))
h.solid(sc, (.14, .03, .09), 'plaster', lambda d: 1.08)
h.solid(sc + Vector((-.13, -.01, .03)), (.06, .03, .055), 'iron', lambda d: .74)
# Swing-open wooden meadow gate inviting sheep & shepherds inside!
ga = Vector((.62, -E, 0))
gb = Vector((1.22, -E + .68, 0))
for v in (.16, .36, .56):
    h.bar(ga + Z * v, gb + Z * v, .026, 'plank', .92, 4)
h.bar(gb, gb + Z * .64, .036, 'timber', .88, 5)
h.bar(ga + Z * .16, gb + Z * .56, .022, 'plank', .90, 4)

# =============================================================================
# 2. COZY SHEPHERD'S BARN & HAYLOFT (โรงนาแกะ+ช่องฟาง+รอกด้านหลังซ้าย)
# =============================================================================
h.stone_box(-2.48, -.28, .90, 2.48, 0, .36, 'stone', 6)
W = h.plank_box(-2.44, -.32, .94, 2.44, .34, 1.48)
h.gable(-2.44, -.32, .94, 2.44, 1.48, 2.74, 'x', .34, .26, .10, 'roof', 'plank')

# Wide barn opening overflowing with golden bedding straw + loft hatch + hay hoist!
h.slab(W[0], .42, 1.72, -.30, .92, 0, .055, 'timber', .90)
w0 = W[0]
h.quad([w0.at(.50, -.28, .06), w0.at(1.64, -.28, .06),
        w0.at(1.64, .84, .06), w0.at(.50, .84, .06)], 'iron', .28, w0.n)
for _ in range(32):
    h.dab(w0.at(R.uniform(.52, 1.62), R.uniform(-.26, -.08), R.uniform(.06, .20)),
          w0.n + Z * .6, .12, .034, 'hay', R.uniform(.78, 1.06))
h.window(W[1], .74, .34, .36, .42, True, True)
h.window(W[3], .74, .34, .36, .42, True, False)
h.window(h.gables[0], .75, .28, .32, .38, False)
h.window(h.gables[1], .75, .28, .32, .38, False)
# Hayloft hoist beam projecting from right gable end
h.bar((-.32, 1.69, 2.28), (.16, 1.69, 2.28), .036, 'timber', .90, 4)
h.bar((.08, 1.69, 2.28), (.08, 1.69, 1.72), .012, 'hay', .92, 4)

# Round golden hay bales stacked right beside the shepherd's barn!
for hx, hy, hz in ((.22, 1.98, .28), (.76, 2.02, .28), (.48, 2.00, .74)):
    h.limb([(hx, hy - .26, hz), (hx, hy + .26, hz)], [.28, .28], 'hay', 10, .96)

# =============================================================================
# 3. SPARKLING WATER TROUGH, HAY RACK, SHEARING BENCH & FLUFFY WOOL SACKS
# =============================================================================
# Stone-and-timber sheep water trough filled with bright shimmering water!
h.block((1.72, 1.88, 0), (1.32, .54, .36), 'timber', 0, .90)
h.block((1.72, 1.88, .32), (1.16, .38, .05), 'magic', 0, .88)

# Timber hay-feeder rack brimming with golden hay
for sx in (1.10, 2.38):
    h.bar((sx, .48, 0), (sx, .48, .98), .044, 'timber', .88, 5)
for z in (.44, .92):
    h.bar((1.10, .48, z), (2.38, .48, z), .032, 'timber', .90, 4)
for _ in range(56):
    h.dab((R.uniform(1.14, 2.34), .48 + R.uniform(-.18, .18), R.uniform(.44, 1.02)),
          (R.gauss(0, .6), -1, .8), .14, .034, 'hay', R.uniform(.74, 1.08), (0, -.3, 1))

# Shepherd's wool-shearing wooden bench with freshly shorn white wool fleece & bulging wool sacks!
h.block((-1.86, -.52, .48), (.92, .44, .06), 'plank', .08, .96)
for sx in (-2.22, -1.50):
    for sy in (-.68, -.36):
        h.bar((sx, sy, 0), (sx, sy, .48), .030, 'timber', .86, 4)
h.solid((-1.88, -.52, .60), (.24, .18, .12), 'plaster', lambda d: .96 + .16 * d.z, ICO1, .16)
for sx, sy, sr in ((-2.04, .42, .24), (-1.58, .34, .26), (-1.78, -.02, .22), (-1.36, .08, .19)):
    h.solid((sx, sy, sr * .85), (sr, sr * .92, sr * 1.04), 'plaster', lambda d: .90 + .16 * d.z, ICO1, .12)
    h.limb([(sx, sy, sr * 1.62), (sx, sy, sr * 2.08)], [sr * .26, sr * .40], 'plaster', 6, 1.02)

# Meadow wildflowers & grass tufts (leaving center open for live walking sheep!), ivy & shrubs
for i in range(96):
    x, y = R.uniform(-2.55, 2.55), R.uniform(-2.55, 2.55)
    if not (-2.65 < x < -.10 and y > .65):
        h.dab((x, y, .045), (R.gauss(0, .3), R.gauss(0, .3), 1), .065, .024,
              'leaf' if i % 3 else R.choice(['gold', 'bloom', 'plaster']), R.uniform(.76, 1.06), (R.gauss(0, .3), R.gauss(0, .3), 1))
h.ivy(W[3], .72, 1.45, .44, 5)
h.ivy(W[2], 1.25, 1.45, .64, 6)
h.shrub(-2.46, -2.38, .26, 12, 'gold')
h.shrub( 2.42, -2.34, .26, 14, 'bloom')

h.done()
