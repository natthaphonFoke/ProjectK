# --- h_stable (3 x 3): คอกม้าและโรงรถม้าขนส่ง (ชุด B — โลจิสติกส์และขนส่งสินค้าเข้าตลาด/คลัง)
# รูปทรงใหญ่ 3 ก้อน:
#   1) โรงม้าโครงไม้-หินยาว 3 ช่องคอกด้านหลัง หลังคาจั่วสีเกาลัดอุ่น (ROOF='8a5c44') พร้อมมุขจั่วกลางประดับเกือกม้าทองและช่องฟาง
#   2) รถม้าขนส่งไม้ 4 ล้อขนาดใหญ่จอดหน้าคอกม้า บรรทุกลังสินค้าและกระสอบธัญพืชเต็มคันพร้อมออกส่งของ
#   3) ลานรั้วคอกม้าด้านหน้าซ้าย-ขวา พร้อมรางน้ำ กองฟางมัด และม้า 2 ตัว (ม้าสีน้ำตาลเกาลัดและม้าสีครีมขาว)
# สัดส่วนผนังต่อหลังคา: ผนังโรงม้าสูง 2.10, หลังคาจั่วถึง 4.02, เกวียนขนส่งยาว 1.95
# จุดเด่นที่จำได้จากไกล: โรงม้า 3 ช่องคอก+ตราเกือกม้าทอง + เกวียนขนส่ง 4 ล้อบรรทุกของเต็มคัน + ม้า 2 ตัวหน้าคอก
# ของเล็กเล่าเรื่อง: เกวียนบรรทุกสินค้า 4 ล้อ, ม้า 2 ตัว, ตราเกือกม้าทอง, ราวผูกม้า, รางน้ำไม้, กองฟางมัด

ROOF = '8a5c44'
SHUTTER = '4d6b58'

h = House('h_stable')

# =============================================================================
# HELPERS
# =============================================================================
def spoke_wheel(cx, cy, cz, r=.32, turn=0):
    """Wooden spoked carriage wheel oriented in the local XZ plane."""
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((cx, cy, cz)) + m @ Vector((a, b, c2))
    n = 12
    for k in range(n):
        a0, a1 = TAU * k / n, TAU * (k + 1) / n
        q = lambda ang, rad, oy: at(rad * math.cos(ang), oy, rad * math.sin(ang))
        for oy in (-.035, .035):
            h.quad([q(a0, r, oy), q(a1, r, oy), q(a1, r * .80, oy), q(a0, r * .80, oy)],
                   'timber', .94, m @ Vector((0, -1 if oy < 0 else 1, 0)))
        h.quad([q(a0, r, -.035), q(a1, r, -.035), q(a1, r, .035), q(a0, r, .035)],
               'iron', .88, m @ Vector((math.cos((a0 + a1) / 2), 0, math.sin((a0 + a1) / 2))))
        if k % 2 == 0:
            h.bar(at(0, 0, 0), q(a0, r * .88, 0), .016, 'plank', .95, 4)
    h.solid(at(0, 0, 0), .055, 'iron', lambda d: .85)

def freight_wagon(cx, cy, turn=0.14):
    """Loaded 4-wheeled wooden transport wagon carrying crates & grain sacks."""
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((cx, cy, 0)) + m @ Vector((a, b, c2))
    # Wagon bed & slatted wooden side rails
    h.block(at(0, 0, .42), (1.58, .86, .08), 'plank', turn, .92)
    for sy in (-.42, .42):
        h.block(at(0, sy, .50), (1.58, .05, .34), 'plank', turn, .96)
        for ox in (-.68, 0, .68):
            h.bar(at(ox, sy, .44), at(ox, sy, .90), .028, 'timber', .86, 4)
    h.block(at(-.78, 0, .50), (.05, .86, .34), 'plank', turn, .92)
    h.block(at( .78, 0, .50), (.05, .86, .34), 'plank', turn, .92)
    # 4 spoked wooden carriage wheels + front pulling shafts
    for wx, r_w in ((-.52, .34), (.52, .28)):
        for wy in (-.48, .48):
            p = at(wx, wy, r_w)
            spoke_wheel(p.x, p.y, p.z, r_w, turn)
        h.bar(at(wx, -.52, r_w), at(wx, .52, r_w), .032, 'timber', .82, 5)
    for wy in (-.26, .26):
        h.bar(at(.76, wy, .44), at(1.48, wy * .75, .42), .028, 'timber', .88, 4)
    # Cargo: wooden crates, grain sacks & barrel loaded neatly in the wagon bed!
    crate(h, *at(-.36, -.10, .50), .42, turn + .08)
    crate(h, *at(-.36, -.10, .92), .30, turn - .15)
    for ox, oy, col in ((.22, -.16, 'sand'), (.36, .16, 'hay'), (-.06, .20, 'sand')):
        p = at(ox, oy, .50)
        h.solid(p + Z * .18, (.19, .18, .20), col, lambda d: .78 + .26 * d.z, ICO1, .12)
        h.limb([p + Z * .32, p + Z * .42], [.05, .08], col, 6, .94)

def storybook_horse(cx, cy, turn=0.0, coat='door', mane='timber'):
    """Charming low-poly painterly horse standing in the stable yard."""
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((cx, cy, 0)) + m @ Vector((a, b, c2))
    # 4 slender legs with hooves
    for lx in (-.30, .30):
        for ly in (-.13, .13):
            h.limb([at(lx, ly, 0), at(lx, ly, .56)], [.036, .048], coat, 6, .95)
            h.block(at(lx, ly, 0), (.08, .08, .06), 'iron', turn, .70)
    # Sleek horse body + arched neck + head + ears + mane + flowing tail!
    h.solid(at(0, 0, .70), (.46, .20, .21), coat, lambda d: .86 + .24 * d.z)
    h.limb([at(.34, 0, .74), at(.52, 0, 1.06)], [.12, .085], coat, 7, .96)
    h.limb([at(.50, 0, 1.08), at(.74, 0, .94)], [.095, .058], coat, 7, 1.02)
    for sd in (-1, 1):
        h.limb([at(.48, sd * .05, 1.12), at(.48, sd * .07, 1.24)], [.028, .008], coat, 4, 1.0)
    # Flowing mane ridge & long tail
    h.limb([at(.28, 0, .86), at(.46, 0, 1.14)], [.045, .035], mane, 5, .82)
    h.limb([at(-.42, 0, .76), at(-.56, 0, .54), at(-.60, 0, .26)], [.055, .065, .035], mane, 6, .84)

def golden_horseshoe(w, u, v, r=.22):
    """Iconic Golden Horseshoe crest mounted on the stable's front hayloft gable."""
    n = 9
    pts = [w.at(u + r * math.cos(math.radians(-35 + 250 * i / n)),
                v + r * math.sin(math.radians(-35 + 250 * i / n)), .075) for i in range(n + 1)]
    h.limb(pts, [.036] * (n + 1), 'gold', 5, 1.26)

# =============================================================================
# 1. LONG 3-STALL MEDIEVAL HORSE BARN (โรงม้า 3 ช่องคอกด้านหลัง)
# =============================================================================
SX0, SX1 = -2.38, 2.38
SY0, SY1 = 0.08, 1.98
SZ1 = 2.12
SRIDGE = 4.02

B = h.stone_box(SX0, SX1, SY0, SY1, 0, .62, 'stone', 4, 'sand')
W = h.timber_box(SX0 + .02, SX1 - .02, SY0 + .02, SY1 - .02, .62, SZ1, .84, .48)
h.gable(SX0 + .02, SX1 - .02, SY0 + .02, SY1 - .02, SZ1, SRIDGE, 'x', .28, .24, .07, 'roof', 'timber', (1, 1), 'timber')

# Projecting front center hayloft cross-gable crowned with Golden Horseshoe emblem!
h.gable(-0.88, 0.88, SY0 - .32, 1.05, SZ1, SRIDGE - .28, 'y', .18, .16, .03, 'roof', 'timber', (1, 0), 'timber')
golden_horseshoe(h.gables[-1], h.gables[-1].L / 2, .72, .22)
# Small hayloft hatch with straw peeking under the horseshoe
g_f = h.gables[-1]
h.slab(g_f, g_f.L / 2 - .28, g_f.L / 2 + .28, .08, .44, 0, .05, 'timber', .90)
h.quad([g_f.at(g_f.L / 2 - .22, .12, .056), g_f.at(g_f.L / 2 + .22, .12, .056),
        g_f.at(g_f.L / 2 + .22, .40, .056), g_f.at(g_f.L / 2 - .22, .40, .056)], 'hay', 1.02, g_f.n)

# 3 Iconic Half-Open Dutch-Door Horse Stalls along front (W[0])!
for u_stall in (.86, 2.36, 3.86):
    # Stall frame & closed lower plank half-door + dark shadowed upper opening
    h.slab(W[0], u_stall - .46, u_stall + .46, -.60, .92, 0, .05, 'timber', .92)
    h.quad([W[0].at(u_stall - .38, -.58, .056), W[0].at(u_stall + .38, -.58, .056),
            W[0].at(u_stall + .38, .26, .056), W[0].at(u_stall - .38, .26, .056)], 'door', .92, W[0].n)
    h.quad([W[0].at(u_stall - .38, .26, .042), W[0].at(u_stall + .38, .26, .042),
            W[0].at(u_stall + .38, .86, .042), W[0].at(u_stall - .38, .86, .042)], 'timber', .35, W[0].n)
    h.slab(W[0], u_stall - .42, u_stall + .42, .24, .30, .04, .08, 'plank', 1.02)

# Front overhanging rain canopy over the 3 horse stalls
h.shed(W[0], .10, W[0].L - .10, 1.08, 1.46, .76, 'roof', True, 0, .22)

# Side & back stable windows
for u in (.85, 2.36, 3.86):
    h.window(W[2], u, .45, .42, .50, True, False)
h.window(W[1], .92, .45, .42, .50, True, False)
h.window(W[3], .92, .45, .42, .50, True, False)
for g in (h.gables[0], h.gables[1]):
    h.window(g, g.L / 2, .26, .34, .44, False, False)

# =============================================================================
# 2. LOADED 4-WHEELED FREIGHT TRANSPORT WAGON & HORSES (เกวียนขนส่งและม้า 2 ตัว)
# =============================================================================
freight_wagon(0.92, -1.48, 0.16)

# 2 adorable storybook horses in the front-left corral!
storybook_horse(-1.42, -1.32,  0.55, 'door',    'timber')  # chestnut horse
storybook_horse(-0.68, -0.78, -2.25, 'plaster', 'sand')    # cream-white horse

# Hitching rail, water trough, hay bales & rustic corral corner fence
h.fence([(-2.45, -0.25), (-2.45, -2.18), (-0.75, -2.18)], .68)
h.block((-2.02, -0.52, 0), (.42, .96, .36), 'plank', 0, .90)
h.block((-2.02, -0.52, .30), (.30, .82, .04), 'roof', 0, 1.04)  # water inside trough
h.block((-1.88, -1.85, 0), (.64, .38, .32), 'hay', .12, 1.00)
h.block((-1.26, -1.92, 0), (.58, .36, .30), 'hay', -.18, .96)
h.barrel(2.26, -0.55, .21, .48)

h.ivy(W[2], .60, 1.45, .42, 3, .068)
h.shrub(2.45, 1.85, .24, 10, 'gold')

h.done()
