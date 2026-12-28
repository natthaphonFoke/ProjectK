# --- h_sawmill (3 x 3): โรงเลื่อยไม้แปรรูป (ชุด B — กลางน้ำแปรรูปซุงเป็นไม้กระดาน)
# รูปทรงใหญ่ 3 ก้อน:
#   1) เรือนโรงเลื่อยไม้-หินด้านหลังซ้าย หลังคาจั่วไม้สนหม่น (ROOF='84684a') มีกงล้อฟันเฟืองไม้ขนาดใหญ่ข้างผนังซ้ายและปล่องหิน
#   2) เพิงโครงไม้เปิดโล่งด้านขวาหน้า มีแท่นเลื่อยโครงเหล็กกำลังผ่าท่อนซุงขนาดใหญ่พร้อมกองขี้เลื่อยทอง
#   3) ลานกองไม้กระดานแปรรูปเรียงเป็นตั้งสวยงาม และกองซุงดิบพร้อมแปรรูปด้านหน้าซ้าย
# สัดส่วนผนังต่อหลังคา: ผนังเรือนสูง 2.10, หลังคาจั่วถึง 3.92, กงล้อไม้เส้นผ่านศูนย์กลาง 1.72
# จุดเด่นที่จำได้จากไกล: กงล้อไม้ใหญ่ข้างโรงเลื่อย + แท่นผ่าซุงมีใบเลื่อยเหล็ก + ตั้งไม้กระดานสีทองเรียงเป็นชั้น + กองซุงและขี้เลื่อย
# ของเล็กเล่าเรื่อง: แท่นเลื่อยโครงเหล็ก, กองไม้กระดานแปรรูป 2 ตั้ง, กองซุง 2 กอง, ขี้เลื่อยทอง, ขวานปักตอ

ROOF = '84684a'
SHUTTER = '5d6e52'

h = House('h_sawmill')

# =============================================================================
# HELPERS
# =============================================================================
def mill_wheel(cx, cy, cz, r=.86):
    """Big wooden paddle/flywheel mounted on the left (-X) sawmill wall."""
    n = 14
    for k in range(n):
        a0, a1 = TAU * k / n, TAU * (k + 1) / n
        q = lambda ang, rad, ox: Vector((cx + ox, cy + rad * math.cos(ang), cz + rad * math.sin(ang)))
        # Inner & outer wooden rim
        for ox in (-.14, .14):
            h.quad([q(a0, r, ox), q(a1, r, ox), q(a1, r * .82, ox), q(a0, r * .82, ox)], 'timber', .92, Vector((-1 if ox < 0 else 1, 0, 0)))
        # Paddles between rims
        h.quad([q(a0, r, -.14), q(a0, r, .14), q(a0, r * .76, .14), q(a0, r * .76, -.14)], 'plank', 1.02, Vector((0, -math.sin(a0), math.cos(a0))))
        if k % 2 == 0:
            h.bar(Vector((cx, cy, cz)), q(a0, r * .92, 0), .036, 'timber', .88, 4)
    # Axle shaft into building wall
    h.limb([(cx - .22, cy, cz), (cx + .32, cy, cz)], [.12, .12], 'iron', 8, .82)

def plank_stack(cx, cy, z=0, turn=0, layers=5):
    """Neatly milled golden wooden boards stacked with drying spacers."""
    m = Matrix.Rotation(turn, 3, 'Z')
    for i in range(layers):
        zz = z + i * .12
        for oy in (-.24, 0, .24):
            p = Vector((cx, cy, zz)) + m @ Vector((0, oy, 0))
            h.block(p, (1.18, .20, .075), 'plank' if (i + int(oy * 5)) % 2 else 'hay', turn, R.uniform(.90, 1.06))
        if i < layers - 1:
            for ox in (-.42, .42):
                p = Vector((cx, cy, zz + .075)) + m @ Vector((ox, 0, 0))
                h.block(p, (.06, .72, .045), 'timber', turn, .82)

# =============================================================================
# 1. SAWMILL CABIN & BIG MILLWHEEL (เรือนโรงเลื่อย + กงล้อไม้ใหญ่)
# =============================================================================
SX0, SX1 = -2.18, 0.42
SY0, SY1 = -0.15, 1.98
SZ1 = 2.12
SRIDGE = 3.92

h.stone_box(SX0, SX1, SY0, SY1, 0, .68, 'stone', 5, 'sand')
W = h.plank_box(SX0 + .03, SX1 - .03, SY0 + .03, SY1 - .03, .68, SZ1, 'plank')
h.gable(SX0 + .03, SX1 - .03, SY0 + .03, SY1 - .03, SZ1, SRIDGE, 'x', .28, .24, .07, 'roof', 'plank', (1, 1), 'timber')
h.chimney(-1.62, 1.38, 2.55, 4.48, .38, 'stone')

# Big timber millwheel mounted on the left (-X) wall!
mill_wheel(SX0 - .22, 0.92, 1.06, .84)

# Front door, workshop windows & attic loft window
h.door(W[0], .86, .76, 1.34, 'timber', True, False)
h.window(W[0], 1.92, .46, .42, .52, True, False)
for u in (.75, 1.85):
    h.window(W[2], u, .46, .42, .52, True, False)
h.window(W[1], 1.02, .46, .42, .52, False, False)
h.window(h.gables[1], h.gables[1].L / 2, .26, .38, .48, False, False)

# =============================================================================
# 2. OPEN-SIDED SAW SHED & GIANT LOG FRAME-SAW RIG (เพิงเลื่อยและแท่นผ่าซุง)
# =============================================================================
# Extended open timber shed covering the right work bay (X = 0.42..2.38, Y = -0.45..1.92)
h.shed(W[1], -.25, W[1].L - .05, 1.24, 1.82, 1.96, 'roof', True, 0, .24)

# Heavy timber saw-carriage frame holding a thick log being milled!
LX, LY = 1.32, 0.72
for dy in (-.78, .78):
    h.bar((LX - .45, LY + dy, 0), (LX - .45, LY + dy, .62), .048, 'timber', .86, 5)
    h.bar((LX + .45, LY + dy, 0), (LX + .45, LY + dy, .62), .048, 'timber', .86, 5)
    h.bar((LX - .48, LY + dy, .56), (LX + .48, LY + dy, .56), .042, 'timber', .90, 5)
h.bar((LX - .36, LY - .88, .62), (LX - .36, LY + .88, .62), .038, 'timber', .88, 4)
h.bar((LX + .36, LY - .88, .62), (LX + .36, LY + .88, .62), .038, 'timber', .88, 4)
# Big timber log lying on the saw carriage + gleaming vertical iron frame-saw blade!
h.limb([(LX, LY - .84, .82), (LX, LY + .84, .82)], [.18, .17], 'door', 10, .92)
for ey in (LY - .85, LY + .85):
    h.face([Vector((LX + .17 * math.cos(TAU * k / 10), ey, .82 + .17 * math.sin(TAU * k / 10))) for k in range(10)],
           'gold', .96, Vector((0, -1 if ey < LY else 1, 0)))
# Vertical saw gate posts & gleaming steel saw blade slicing through the log!
for sx in (LX - .42, LX + .42):
    h.bar((sx, LY, 0), (sx, LY, 1.72), .055, 'timber', .90, 5)
h.bar((LX - .46, LY, 1.66), (LX + .46, LY, 1.66), .050, 'timber', .92, 5)
h.quad([Vector((LX - .015, LY - .12, .52)), Vector((LX - .015, LY + .12, .52)),
        Vector((LX - .015, LY + .12, 1.64)), Vector((LX - .015, LY - .12, 1.64))], 'slate', 1.24, Vector((1, 0, 0)))
h.quad([Vector((LX + .015, LY + .12, .52)), Vector((LX + .015, LY - .12, .52)),
        Vector((LX + .015, LY - .12, 1.64)), Vector((LX + .015, LY + .12, 1.64))], 'slate', 1.24, Vector((-1, 0, 0)))

# =============================================================================
# 3. MILLED PLANK STACKS, RAW LOGS & SAWDUST (กองไม้กระดาน ซุง และขี้เลื่อย)
# =============================================================================
plank_stack(1.38, -1.32, 0, .06, 5)
plank_stack(-0.08, -1.62, 0, -.12, 4)
h.logs(-1.68, -1.25, 0, 1.38, 3, .125, 'x', 'door')

# Bright golden sawdust pile under & beside the saw rig!
for i in range(36):
    p = Vector((LX + R.uniform(-.68, .68), LY + R.uniform(-.88, .88), .03))
    h.dab(p, Z, R.uniform(.08, .15), .055, 'gold', R.uniform(.82, 1.08), Z)

# Chopping stump with embedded axe out front
h.limb([(-0.98, -0.78, 0), (-0.98, -0.78, .36)], [.23, .20], 'door', 9, .92)
h.face([Vector((-0.98 + .20 * math.cos(TAU * k / 9), -0.78 + .20 * math.sin(TAU * k / 9), .362)) for k in range(9)], 'gold', .98, Z)
h.bar((-0.98, -0.78, .38), (-0.68, -0.88, .86), .020, 'plank', .95, 4)
h.quad([Vector((-1.05, -0.78, .34)), Vector((-0.88, -0.75, .36)),
        Vector((-0.90, -0.77, .54)), Vector((-1.03, -0.79, .52))], 'iron', 1.15, Vector((0, -1, 0)))

h.ivy(W[2], .48, 1.50, .38, 3, .068)
h.shrub(-2.35, 1.98, .24, 10, 'gold')

h.done()
