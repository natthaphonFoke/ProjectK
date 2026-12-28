# --- h_training_yard (3 x 3): ลานฝึกรบและค่ายอาวุธฮีโร่ (อัปเกรดระดับจัดเต็ม — 6x6 หน่วย)
# รูปทรงใหญ่ 3 ก้อน:
#   1) สังเวียนทรายทองทรงกลมขอบหินแกะสลัก + รั้วไม้ประลองแข็งแรงและซุ้มประตูคบเพลิงพร้อมธงอัศวินคู่หน้าลาน
#   2) ศาลาคลังอาวุธและซุ้มครูฝึกโครงไม้หลังคาจั่วดินเผา (ROOF='8f4b3e') ด้านหลัง พร้อมตราโล่-ดาบไขว้หน้าจั่ว แผงดาบ/หอก/โล่สีสด และหุ่นโชว์เกราะ
#   3) อุปกรณ์ฝึกครบเครื่อง: หุ่นฟางติดหมวกเหล็ก+โล่ซ้อม 3 ตัว, เป้ายิงธนูปักลูกศร 3 เป้า, คานฝึกกระโดด, ถังน้ำ และลังอาวุธ
# สัดส่วน: อยู่ใน -2.98..+2.98 (ที่ดิน 3x3 ±3.15), สูง ~4.85 (< 10.0), สามเหลี่ยม <= 20,000

ROOF = '8f4b3e'
SHUTTER = '48647a'

h = House('h_training_yard')

# =============================================================================
# HELPERS
# =============================================================================
def sparring_dummy(x, y, turn, helm=True):
    q = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c: Vector((x, y, 0)) + q @ Vector((a, b, c))
    h.bar(at(0, 0, 0), at(0, 0, 1.08), .058, 'timber', .86, 6)
    h.limb([at(-.50, 0, .96), at(.50, 0, .96)], [.048, .048], 'timber', 6, .92)
    h.solid(at(0, 0, .80), (.26, .22, .36), 'hay', lambda d: .74 + .26 * d.z, ICO2, .10)
    h.solid(at(0, 0, 1.30), (.19, .18, .21), 'sand', lambda d: .82 + .20 * d.z, ICO2, .06)
    for z in (.64, .96):
        h.limb([at(0, 0, z), at(0, 0, z + .06)], [.27, .26], 'timber', 10, .80)
    # Round wooden practice buckler tied to the dummy's arm!
    h.limb([at(-.48, -.06, .96), at(-.48, -.12, .96)], [.20, .20], 'shutter', 10, 1.02)
    h.solid(at(-.48, -.14, .96), .055, 'gold', lambda d: 1.24)
    # Wooden practice sword on the other arm
    h.bar(at(.46, 0, .96), at(.52, -.28, 1.34), .024, 'plank', .95, 4)
    # Knight pot helm or straw training hat
    if helm:
        h.limb([at(0, 0, 1.36), at(0, 0, 1.50), at(0, 0, 1.60)], [.22, .20, .06], 'iron', 10, 1.02)
        h.solid(at(0, 0, 1.62), (.04, .12, .06), 'cloth', lambda d: 1.08)
    else:
        h.limb([at(0, 0, 1.38), at(0, 0, 1.43), at(0, 0, 1.60)], [.34, .20, .10], 'hay', 12, 1.00)
    for _ in range(8):
        a = R.uniform(0, TAU)
        r = R.uniform(.16, .40)
        h.dab((x + r * math.cos(a), y + r * math.sin(a), .055), Z, .09, .03, 'hay', R.uniform(.72, 1.0))

def archery_target(x, y, turn):
    q = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c: Vector((x, y, 0)) + q @ Vector((a, b, c))
    h.limb([at(0, .10, .90), at(0, -.08, .90)], [.44, .44], 'hay', 14, .92)
    for i, (r, col) in enumerate(((.42, 'plaster'), (.31, 'shutter'), (.21, 'cloth'), (.10, 'gold'))):
        h.face([at(r * math.cos(TAU * k / 14), -.086 - .007 * i, .90 + r * math.sin(TAU * k / 14)) for k in range(14)],
               col, 1.04, q @ Vector((0, -1, .15)))
    for sd in (-1, 1):
        h.bar(at(sd * .36, .26, 0), at(sd * .10, .10, 1.46), .038, 'timber', .88, 5)
    h.bar(at(0, .42, 0), at(0, .12, 1.36), .034, 'timber', .84, 5)
    # 2 feathered arrows embedded in the bullseye!
    for ax, az, col in ((.04, .94, 'cloth'), (-.10, .82, 'gold')):
        h.bar(at(ax + .04, -.44, az + .08), at(ax, -.10, az), .012, 'plank', .96, 4)
        h.dab(at(ax + .045, -.45, az + .085), Z, .065, .048, col, 1.12)

def shield_on_rack(cx, cy, cz, col='cloth'):
    for i, (r, k) in enumerate(((.26, 'iron'), (.22, col), (.075, 'gold'))):
        h.face([Vector((cx + r * math.cos(TAU * j / 12), cy - .018 * i, cz + r * 1.15 * math.sin(TAU * j / 12))) for j in range(12)],
               k, 1.04, Vector((0, -1, .18)))

# =============================================================================
# 1. CIRCULAR GOLDEN-SAND SPARRING ARENA & TIMBER RING FENCE (สังเวียนทรายประลอง)
# =============================================================================
ACY = -0.52
disc(h, 0, ACY, .035, 2.28, 'sand', .98, 24)
disc(h, 0, ACY, .042, 1.62, 'gold', .66, 20)
disc(h, 0, ACY, .048, 1.48, 'sand', .94, 20)

# Carved stone curb stones + heavy timber arena posts & rails (leaving front entrance open!)
n_ring = 28
for k in range(n_ring):
    a = TAU * k / n_ring
    ax = 2.34 * math.cos(a)
    ay = ACY + 2.34 * math.sin(a)
    if ay < 1.08 and not (-0.85 < ax < 0.85 and ay < ACY - 1.55):
        h.block((ax, ay, 0), (.26, .20, R.uniform(.14, .22)), 'stone', a + .1, R.uniform(.86, 1.08))
    # Heavy arena posts along left, right & front flanks
    if k % 2 == 0 and ay < 0.92 and not (-0.98 < ax < 0.98 and ay < ACY - 1.55):
        h.bar((ax, ay, 0), (ax, ay, .82), .050, 'timber', .88, 5)
        a2 = TAU * (k + 2) / n_ring
        bx, by = 2.34 * math.cos(a2), ACY + 2.34 * math.sin(a2)
        if by < 0.92 and not (-0.98 < bx < 0.98 and by < ACY - 1.55):
            for rz in (.34, .68):
                h.bar((ax, ay, rz), (bx, by, rz), .030, 'plank', .92, 4)

# Grand Front Timber Arena Gate Arch & Flanking Tall Heraldic Banners!
for sx in (-1.05, 1.05):
    h.block((sx, -2.68, 0), (.34, .34, .22), 'stone', 0, .96)
    h.bar((sx, -2.68, .20), (sx, -2.68, 2.95), .070, 'timber', .90, 6)
    h.solid((sx, -2.68, 3.02), .095, 'gold', lambda d: 1.28)
    # Hanging martial crimson & knight-blue banners on the gate posts!
    h.bar((sx, -2.68, 2.72), (sx + (0.42 if sx > 0 else -0.42), -2.68, 2.72), .028, 'timber', .90, 4)
    h.cloth((sx + (.06 if sx > 0 else -.40), -2.72, 2.70), (sx + (.40 if sx > 0 else -.06), -2.72, 2.70), 1.15, 'cloth' if sx < 0 else 'shutter', .22)
# Overhead carved timber gate beam & glowing lanterns
h.bar((-1.15, -2.68, 2.38), (1.15, -2.68, 2.38), .078, 'timber', .92, 6)
for sx in (-1.05, 1.05):
    h.bar((sx, -2.68, 1.92), (sx - sx * .42, -2.68, 2.36), .040, 'timber', .86, 4)
    h.block((sx, -2.84, 1.98), (.16, .16, .22), 'gold', 0, 1.42)

# =============================================================================
# 2. COVERED KNIGHT'S ARMORY & INSTRUCTOR PAVILION (ศาลาคลังอาวุธด้านหลัง)
# =============================================================================
PX0, PX1 = -2.25, 2.25
PY0, PY1 = 1.05, 2.72
PZE = 2.08
PZR = 3.68

# Stone floor slab + back stone low wall + 6 heavy oak timber posts
h.block((0, (PY0 + PY1) / 2, 0), (PX1 - PX0 + .20, PY1 - PY0 + .20, .12), 'stone', 0, .96)
h.block((0, PY1 - .06, .10), (PX1 - PX0, .20, 1.42), 'sand', 0, .98)
for px in (PX0, 0.0, PX1):
    for py in (PY0, PY1):
        h.block((px, py, .10), (.30, .30, .20), 'stone', 0, .98)
        h.bar((px, py, .28), (px, py, PZE + .05), .078, 'timber', .90, 6)
for py in (PY0, PY1):
    h.bar((PX0 - .10, py, PZE), (PX1 + .10, py, PZE), .080, 'timber', .92, 6)
for px in (PX0, PX1):
    h.bar((px, PY0 - .08, PZE), (px, PY1 + .08, PZE), .078, 'timber', .92, 6)

# Warm red-terracotta tiled pavilion roof + central front cross-gable with Crossed-Swords Emblem!
h.gable(PX0, PX1, PY0, PY1, PZE, PZR, 'x', .28, .24, .06, 'roof', 'plank', (1, 1), 'timber')
h.gable(-.88, .88, PY0 - .22, PY1 - .10, PZE, PZR - .34, 'y', .18, .18, .03, 'roof', 'timber', (1, 0), 'timber')
# Sculpted Golden Shield & Crossed Swords crest mounted right on the front gable!
GY = PY0 - .24
for sd in (-1, 1):
    h.bar((-.38 * sd, GY, PZE + .22), (.38 * sd, GY, PZE + .96), .028, 'iron', 1.12, 4)
    h.solid((.38 * sd, GY, PZE + .98), .042, 'gold', lambda d: 1.28)
h.face([Vector((-.26, GY - .03, PZE + .82)), Vector((.26, GY - .03, PZE + .82)),
        Vector((.22, GY - .03, PZE + .52)), Vector((0, GY - .03, PZE + .32)),
        Vector((-.22, GY - .03, PZE + .52))], 'gold', 1.28, Vector((0, -1, 0)))

# Full Weapon Rack inside the Pavilion (Spears, Broadswords, Heraldic Shields & Armor Stand!)
h.bar((-1.95, 2.38, .62), (1.95, 2.38, .62), .042, 'timber', .88, 5)
h.bar((-1.95, 2.38, 1.26), (1.95, 2.38, 1.26), .042, 'timber', .88, 5)
# 4 Spears & Halberds on the left bay
for sx in (-1.75, -1.42, -1.08, -.74):
    h.bar((sx, 2.18, .12), (sx + .02, 2.34, 1.72), .024, 'plank', .92, 5)
    h.limb([(sx + .02, 2.34, 1.68), (sx + .02, 2.35, 1.84), (sx + .02, 2.36, 1.98)], [.022, .062, .005], 'iron', 4, 1.08)
# 3 Broadswords in center bay
for sx in (-.30, 0.0, .30):
    h.limb([(sx, 2.24, .18), (sx, 2.30, 1.10)], [.014, .048], 'iron', 4, 1.10)
    h.block((sx, 2.30, 1.08), (.26, .055, .055), 'gold', 0, 1.24)
    h.bar((sx, 2.30, 1.12), (sx, 2.31, 1.34), .026, 'timber', .88, 4)
# 3 Painted Knight Shields on the right bay
shield_on_rack(.84, 2.26, .88, 'cloth')
shield_on_rack(1.32, 2.26, .88, 'shutter')
shield_on_rack(1.80, 2.26, .88, 'gold')

# Standing Knight Training Armor Stand at the right pavilion entrance!
h.bar((1.65, 1.48, .12), (1.65, 1.48, 1.56), .042, 'timber', .88, 5)
h.bar((1.35, 1.48, 1.30), (1.95, 1.48, 1.30), .036, 'timber', .88, 4)
h.block((1.65, 1.48, .88), (.42, .26, .52), 'iron', 0, 1.04)
h.solid((1.65, 1.48, 1.62), (.16, .16, .18), 'iron', lambda d: .95 + .22 * d.z)
h.solid((1.65, 1.48, 1.80), (.05, .14, .08), 'cloth', lambda d: 1.10)

# =============================================================================
# 3. HERO TRAINING PROPS (หุ่นฟางซ้อม 3 ตัว, เป้าธนู 3 เป้า, คานฝึก, ถังน้ำ)
# =============================================================================
sparring_dummy(-1.38, -1.18,  0.35, True)
sparring_dummy( 1.38, -1.18, -0.35, False)
sparring_dummy(-1.42,  0.22,  0.85, True)

# Row of 3 Archery Bullseye Targets on the right side of the training ring!
archery_target( 1.55,  0.42, -0.70)
archery_target( 1.92, -0.25, -1.15)
archery_target( 0.00,  0.38,  0.00)

# Low Wooden Agility Hurdle / Balance Beam inside the sand ring
for sx in (-.52, .52):
    h.bar((sx, -.68, .04), (sx, -.68, .66), .044, 'timber', .88, 5)
h.bar((-.60, -.68, .58), (.60, -.68, .58), .040, 'plank', .96, 5)

# Water barrels, wooden weapon crates & bushes framing the outer corners
h.barrel(-2.55, 1.78, .22, .50)
h.barrel(-2.55, 2.30, .20, .46)
crate(h, 2.55, 1.82, 0, .46, .18)
crate(h, 2.55, 1.82, .46, .34, -.22)
h.shrub(-2.68, -2.52, .28, 10)
h.shrub( 2.68, -2.52, .28, 10, 'gold')
h.shrub(-2.65,  2.65, .26, 8)
h.shrub( 2.65,  2.65, .26, 8, 'bloom')

h.done()
