# --- h_mana_mine (3 x 3): เหมืองคริสตัลมานา (ชุด C — ต้นน้ำแร่เวทมนตร์สำหรับหอคอยจอมเวท/วิหาร/ร้านยา)
# รูปทรงใหญ่ 3 ก้อน:
#   1) เนินหินเหมืองพร้อมอุโมงค์ค้ำยันไม้ซุงด้านหลังซ้าย มีกลุ่มผลึกคริสตัลมานาสีฟ้าเรืองแสง (magic) งอกพุ่งขึ้นจากโขดหิน
#   2) รางเหล็กและรถเข็นแร่ (Minecart) พุ่งออกมาจากปากอุโมงค์บรรทุกผลึกคริสตัลมานาสีฟ้าเต็มคัน
#   3) เรือนคัดแยกคริสตัลและปั้นจั่นไม้ยกหินด้านขวา หลังคาสีครามหินชนวน (ROOF='4c5a78') + โต๊ะคัดแร่และลังผลึก
# สัดส่วนผนังต่อหลังคา: โขดหินเหมืองสูง 2.85, เรือนคัดแยกสูงถึง 3.55, ปั้นจั่นไม้สูง 3.45
# จุดเด่นที่จำได้จากไกล: ปากอุโมงค์เหมือง + กลุ่มคริสตัลมานาสีฟ้าเรืองแสง + รถเข็นแร่บนรางเหล็ก + ปั้นจั่นยกผลึก
# ของเล็กเล่าเรื่อง: รถเข็นแร่เต็มคริสตัล, รางเหล็ก, โคมไฟปากอุโมงค์, อีเต้อพิงหิน, ลังและกระสอบแร่

ROOF = '4c5a78'
SHUTTER = 'c8a450'

h = House('h_mana_mine')

# =============================================================================
# HELPERS
# =============================================================================
def crystal_spire(cx, cy, cz, r=.22, height=.95, tilt_x=0.0, tilt_y=0.0):
    """Faceted glowing sky-cyan mana crystal spire ('magic')."""
    m = Matrix.Rotation(tilt_x, 3, 'X') @ Matrix.Rotation(tilt_y, 3, 'Y')
    c0 = Vector((cx, cy, cz))
    base_pts = [c0 + m @ Vector((r * math.cos(TAU * k / 6), r * math.sin(TAU * k / 6), 0)) for k in range(6)]
    mid_pts  = [c0 + m @ Vector((r * .84 * math.cos(TAU * k / 6), r * .84 * math.sin(TAU * k / 6), height * .68)) for k in range(6)]
    apex     = c0 + m @ Vector((0, 0, height))
    for k in range(6):
        p0, p1 = base_pts[k], base_pts[(k + 1) % 6]
        q0, q1 = mid_pts[k],  mid_pts[(k + 1) % 6]
        n1 = (p1 - p0).cross(q0 - p0).normalized()
        n2 = (q1 - q0).cross(apex - q0).normalized()
        li = .86 + .16 * (k % 2)
        h.quad([p0, p1, q1, q0], 'magic', li, n1)
        h.face([q0, q1, apex], 'magic', li + .08, n2)

def minecart(cx, cy, turn=0.0):
    """Iron & timber ore minecart sitting on rails, overflowing with cyan mana crystals."""
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((cx, cy, 0)) + m @ Vector((a, b, c2))
    # 4 flanged iron rail wheels + axles
    for wx in (-.28, .28):
        for wy in (-.24, .24):
            h.limb([at(wx, wy - .03, .14), at(wx, wy + .03, .14)], [.12, .12], 'iron', 8, .78)
        h.bar(at(wx, -.26, .14), at(wx, .26, .14), .024, 'iron', .75, 4)
    # Tapered iron-bound wooden ore hopper
    h.block(at(0, 0, .20), (.82, .56, .42), 'timber', turn, .88)
    h.block(at(0, 0, .58), (.88, .62, .06), 'iron', turn, .82)
    h.block(at(0, 0, .28), (.86, .60, .05), 'iron', turn, .82)
    # Overflowing pile of glowing mana crystal shards inside the cart!
    for ox, oy, r, ht, tx, ty in ((-.16, -.08, .12, .42, -.18, .12), (.14, .06, .13, .48, .15, -.14),
                                  (0, -.04, .11, .38, .08, .18), (-.04, .12, .10, .34, -.12, -.16)):
        p = at(ox, oy, .56)
        crystal_spire(p.x, p.y, p.z, r, ht, tx, ty)

# =============================================================================
# 1. ROCKY MINE HILLSIDE & TIMBER-FRAMED TUNNEL PORTAL (เนินหินเหมืองและปากอุโมงค์)
# =============================================================================
# Sculpted dark slate & stone rocky mound housing the mine tunnel (back-left)
rough(h, -1.15, 1.05, 1.35, 0, 'slate', .95, .86)
rough(h, -1.95, 0.72, 0.92, 0, 'stone', .92, .90)
rough(h, -0.25, 1.15, 1.05, 0, 'slate', .94, .88)
rough(h, -1.15, 1.32, 1.05, 1.15, 'stone', .86, .92)
rough(h, -1.72, 1.25, 0.78, 0.85, 'slate', .90, .86)

# Timber-framed mine tunnel entrance portal facing front (-Y) at X = -1.15, Y = -0.15!
MX, MY = -1.15, -0.15
# Dark recessed tunnel interior mouth
h.quad([Vector((MX - .56, MY + .18, 0)), Vector((MX + .56, MY + .18, 0)),
        Vector((MX + .56, MY + .18, 1.48)), Vector((MX - .56, MY + .18, 1.48))],
       'slate', .18, Vector((0, -1, 0)))
# Heavy timber portal frame (3 stepped support frames extending out of the rock)
for dy in (.12, -.18, -.46):
    h.bar((MX - .60, MY + dy, 0), (MX - .54, MY + dy, 1.54), .085, 'timber', .88, 6)
    h.bar((MX + .60, MY + dy, 0), (MX + .54, MY + dy, 1.54), .085, 'timber', .88, 6)
    h.bar((MX - .64, MY + dy, 1.52), (MX + .64, MY + dy, 1.52), .090, 'timber', .92, 6)
    h.bar((MX - .56, MY + dy, 1.18), (MX - .28, MY + dy, 1.50), .048, 'timber', .84, 4)
    h.bar((MX + .56, MY + dy, 1.18), (MX + .28, MY + dy, 1.50), .048, 'timber', .84, 4)
# Slanted plank canopy over portal mouth + warm tunnel lantern
h.block((MX, MY - .18, 1.58), (1.36, .78, .09), 'plank', 0, .90)
h.bar((MX + .58, MY - .46, 1.36), (MX + .58, MY - .68, 1.36), .018, 'iron', .84, 4)
h.block((MX + .58, MY - .68, 1.20), (.11, .11, .14), 'gold', 0, 1.46)
h.block((MX + .58, MY - .68, 1.34), (.15, .15, .035), 'iron', 0, .82)

# Dramatic Cluster of Giant Glowing Sky-Cyan Mana Crystal Spires erupting from the hillside!
crystal_spire(-2.08, 0.15, 0.95, .28, 1.55, -.22, -.28)
crystal_spire(-1.68, 0.42, 1.45, .32, 1.85,  .12, -.18)
crystal_spire(-0.55, 0.65, 1.42, .26, 1.48, -.16,  .24)
crystal_spire(-2.22, -0.35, 0.15, .22, 1.05, -.28, -.20)
crystal_spire(-1.82, -0.58, 0.05, .16, 0.72, -.32,  .12)

# =============================================================================
# 2. IRON MINE RAILS & LOADED CRYSTAL MINECART (รางเหล็กและรถเข็นคริสตัล)
# =============================================================================
# Wooden rail ties + twin parallel iron rails running straight out of the tunnel to Y = -2.25!
for i in range(9):
    ry = MY + .12 - i * .28
    h.block((MX, ry, 0), (.78, .10, .05), 'timber', 0, .84)
for rx in (MX - .24, MX + .24):
    h.bar((rx, MY + .16, .06), (rx, MY - 2.18, .06), .024, 'iron', .95, 4)
minecart(MX, -1.42, math.pi / 2)

# =============================================================================
# 3. CRYSTAL-SORTING SHED & TIMBER HOIST CRANE (เรือนคัดแยกคริสตัลและปั้นจั่น)
# =============================================================================
SX0, SX1 = 0.68, 2.38
SY0, SY1 = -0.15, 1.72
h.stone_box(SX0, SX1, SY0, SY1, 0, .58, 'stone', 4, 'sand')
W = h.plank_box(SX0 + .03, SX1 - .03, SY0 + .03, SY1 - .03, .58, 1.98, 'plank')
h.gable(SX0 + .03, SX1 - .03, SY0 + .03, SY1 - .03, 1.98, 3.42, 'y', .26, .22, .06, 'roof', 'plank', (1, 1), 'timber')
h.door(W[0], .82, .68, 1.24, 'timber', True, False)
h.window(W[1], .90, .42, .38, .48, True, False)
h.window(W[2], .82, .42, .38, .48, True, False)

# Timber Hoist Crane standing in the front-right quarry yard lifting a crystal crate!
KX, KY = 1.48, -1.35
for dx, dy in ((-.32, -.32), (.32, -.32), (.32, .32), (-.32, .32)):
    h.bar((KX + dx, KY + dy, 0), (KX + dx * .32, KY + dy * .32, 2.45), .050, 'timber', .88, 5)
h.bar((KX + .48, KY + .18, 2.38), (KX - 1.05, KY - .28, 2.95), .062, 'timber', .92, 5)
h.bar((KX - .92, KY - .24, 2.90), (KX - .92, KY - .24, 1.22), .014, 'iron', .88, 4)
crate(h, KX - .92, KY - .24, .82, .42, .25)
crystal_spire(KX - .92, KY - .24, 1.24, .11, .36, .12, -.15)

# Pickaxe leaning on a rock + supply crates & barrels
crate(h, 2.15, -0.78, 0, .44, -.12)
h.barrel(2.22, -1.38, .20, .46)
h.bar((-0.25, -0.95, 0), (-0.12, -0.72, .88), .018, 'plank', .92, 4)
h.bar((-0.34, -0.72, .80), (0.10, -0.72, .82), .022, 'iron', 1.10, 4)

h.shrub(2.48, 1.55, .24, 10, 'plaster')
h.done()
