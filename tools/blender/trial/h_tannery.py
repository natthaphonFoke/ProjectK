# --- h_tannery (3 x 3): โรงฟอกหนังและเครื่องหนัง (ชุด B — กลางน้ำแปรรูปหนังสัตว์เป็นเครื่องหนัง/เกราะเบา)
# รูปทรงใหญ่ 3 ก้อน:
#   1) เรือนช่างฟอกหนัง 2 ชั้น (ชั้นล่างหิน ชั้นบนโครงไม้ปูนครีมยื่น หลังคาสีน้ำตาลอานม้าหม่น ROOF='7e5642' + หน้าต่างหลังคา + ปล่องหิน)
#   2) โครงไม้ขึงตากแผ่นหนัง 3 โครงด้านขวาหน้า แขวนแผ่นหนังฟอกสีครีม-น้ำตาล-แดงอิฐ
#   3) ถังไม้ฟอกหนังทรงกลม 3 ถังในลานหน้าขวา เต็มไปด้วยน้ำฟอกสีอำพันพร้อมไม้พายคน ถังน้ำ และโต๊ะม้วนหนัง
# สัดส่วนผนังต่อหลังคา: ชั้นล่างหิน 1.72, ชั้นบนโครงไม้ 1.24 (รวม 2.96), หลังคาถึง 4.65, ปล่องถึง 5.20
# จุดเด่นที่จำได้จากไกล: โครงขึงตากแผ่นหนัง 3 โครง + ถังฟอกหนัง 3 บ่อ + หลังคาน้ำตาลอานม้า + โต๊ะม้วนแผ่นหนัง
# ของเล็กเล่าเรื่อง: โครงขึงตากหนัง 3 อัน, บ่อถังฟอกหนัง 3 บ่อพร้อมไม้คน, โต๊ะม้วนหนังฟอก, ถังน้ำ, ลังเปลือกไม้ฟอก

ROOF = '7e5642'
SHUTTER = '55685e'

h = House('h_tannery')

# =============================================================================
# HELPERS
# =============================================================================
def tanning_vat(cx, cy, r=.42, h_vat=.52, liq_col='door'):
    """Large round wooden barrel-stave tanning vat filled with amber/bark-tan dye."""
    k = 12
    h.limb([(cx, cy, 0), (cx, cy, h_vat)], [r * .92, r], 'timber', k, .90)
    h.limb([(cx, cy, h_vat * .22), (cx, cy, h_vat * .28)], [r * .96, r * .97], 'iron', k, .82)
    h.limb([(cx, cy, h_vat * .76), (cx, cy, h_vat * .82)], [r * 1.01, r * 1.01], 'iron', k, .82)
    # Liquid surface inside vat
    disc(h, cx, cy, h_vat - .04, r * .90, liq_col, .96, k)
    # Wooden stirring paddle leaning inside
    h.bar((cx - .10, cy - .08, h_vat - .12), (cx + .22, cy + .18, h_vat + .56), .022, 'plank', .95, 4)

def hide_frame(cx, cy, turn=0.0, hide_col='sand'):
    """A-frame wooden stretching rack displaying a tanned animal hide."""
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((cx, cy, 0)) + m @ Vector((a, b, c2))
    # Rectangular leaning wooden rack + back brace legs
    h.bar(at(-.44, -.06, 0), at(-.44, .10, 1.18), .032, 'timber', .88, 4)
    h.bar(at( .44, -.06, 0), at( .44, .10, 1.18), .032, 'timber', .88, 4)
    h.bar(at(-.48, -.02, .22), at(.48, -.02, .22), .026, 'timber', .88, 4)
    h.bar(at(-.48,  .09, 1.10), at(.48, .09, 1.10), .026, 'timber', .92, 4)
    for sx in (-.40, .40):
        h.bar(at(sx, .46, 0), at(sx, .10, 1.08), .024, 'timber', .82, 4)
    # Stretched irregularly shaped tanned hide laced inside the frame!
    n = m @ Vector((0, -1, .15)).normalized()
    pts = [at(-.34, -.01, .28), at(0, -.01, .34), at(.34, -.01, .28),
           at(.28, .03, .66), at(.36, .07, 1.02), at(0, .07, .98),
           at(-.36, .07, 1.02), at(-.28, .03, .66)]
    h.face(pts, hide_col, 1.04, n)
    h.face(list(reversed(pts)), hide_col, .84, -n)
    # Corner lacing cords
    for p_c, p_f in ((pts[0], at(-.44, -.02, .22)), (pts[2], at(.44, -.02, .22)),
                     (pts[4], at(.44, .09, 1.10)), (pts[6], at(-.44, .09, 1.10))):
        h.bar(p_c, p_f, .009, 'hay', .92, 4)

# =============================================================================
# 1. TWO-STORY TANNER'S WORKSHOP (เรือนช่างฟอกหนัง 2 ชั้น)
# =============================================================================
TX0, TX1 = -2.35, 0.35
TY0, TY1 = -0.15, 2.02
GZ1 = 1.72
UZ1 = 2.98
TRIDGE = 4.68

B = h.stone_box(TX0, TX1, TY0, TY1, 0, GZ1, 'stone', 5, 'sand')
W = h.timber_box(TX0 - .08, TX1 + .08, TY0 - .08, TY1 + .08, GZ1, UZ1, .82, .46)
h.gable(TX0 - .08, TX1 + .08, TY0 - .08, TY1 + .08, UZ1, TRIDGE, 'x', .28, .24, .07, 'roof', 'timber', (1, 1), 'timber')

# Front roof dormer + tall masonry hearth/boiling chimney
h.dormer(-1.00, -0.10, 0.85, 3.36, .62, .50, False)
h.chimney(-1.78, 1.38, 3.20, 5.22, .40, 'stone')

# Workshop entrance door, shuttered windows, and side leather-drying awning
h.door(B[0], .92, .76, 1.38, 'stone', True, True)
h.window(B[0], 1.98, .58, .42, .52, False, False, False, 'sand')
h.window(B[3], 1.05, .58, .42, .52, False, False, False, 'sand')
for u in (.78, 1.92):
    h.window(B[2], u, .58, .42, .52, False, False, False, 'sand')
    h.window(W[2], u, .36, .42, .52, True, False)
for u in (.78, 1.98):
    h.window(W[0], u, .36, .44, .54, True, True)
h.window(W[1], 1.08, .36, .44, .54, True, False)
h.window(W[3], 1.08, .36, .44, .54, True, False)
for g in (h.gables[0], h.gables[1]):
    h.window(g, g.L / 2, .24, .34, .44, False, False)

# Side timber shelter overhanging leather worktable on +X side
h.shed(B[1], .12, B[1].L - .12, 1.18, 1.66, 1.05, 'roof', True, 0, .22)
# Leather cutting & rolling table with stacked leather rolls!
h.block((0.88, 0.92, .54), (.54, 1.24, .06), 'plank', 0, .95)
for sx in (-.20, .20):
    for sy in (-.52, .52):
        h.bar((0.88 + sx, 0.92 + sy, 0), (0.88 + sx, 0.92 + sy, .54), .028, 'timber', .86, 4)
for oy, col in ((-.32, 'door'), (0, 'plank'), (.32, 'sand')):
    h.limb([(0.70, 0.92 + oy, .66), (1.06, 0.92 + oy, .66)], [.072, .072], col, 8, 1.02)
h.limb([(0.72, 0.92 - .16, .78), (1.04, 0.92 - .16, .78)], [.068, .068], 'roof', 8, 1.06)

# =============================================================================
# 2. THREE WOODEN TANNING VATS (บ่อถังฟอกหนัง 3 บ่อ)
# =============================================================================
tanning_vat( 1.72,  0.18, .42, .52, 'door')
tanning_vat( 1.92, -0.82, .40, .50, 'roof')
tanning_vat( 0.96, -0.78, .38, .48, 'gold')

# =============================================================================
# 3. THREE STRETCHED HIDE-DRYING RACKS (โครงขึงตากแผ่นหนัง 3 โครง)
# =============================================================================
hide_frame( 1.48, -1.78, -0.22, 'sand')
hide_frame( 0.28, -1.78,  0.10, 'plank')
hide_frame(-1.82, -1.52,  0.42, 'door')

# Water barrels & bark-tanning supply crates
h.barrel(-0.68, -0.72, .21, .48)
crate(h, -0.22, -0.82, 0, .42, .12)
h.ivy(B[3], .35, 1.80, .35, 3, .068)
h.ivy(B[2], .65, 1.80, .42, 3, .068)
h.shrub(-2.48, 1.95, .24, 10, 'gold')

h.done()
