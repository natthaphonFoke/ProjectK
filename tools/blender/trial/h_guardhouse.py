# --- h_guardhouse (3 x 3): สถานีตำรวจ / กองปราบประจำเมืองสไตล์ยุคกลางแฟนตาซี (ตามแบบ G016 ล่างซ้าย)
# รูปทรงใหญ่ 3 ก้อน:
#   1) อาคารป้อมหินสองชั้นผังตัว L หลังคาน้ำเงินกรมหม่นชัน (ปีกหน้าเป็นซุ้มประตูใหญ่ ปีกขวาเป็นห้องขังและห้องพักยาม)
#   2) หอป้อมหินทรงกลมพร้อมใบเสมา (Crenellations) ที่มุมหน้าซ้ายและเสาธงประจำกองปราบสีน้ำเงิน-ทอง
#   3) ซุ้มประตูเหล็ก-ไม้โค้งใหญ่พร้อมตราโล่-ดาบไขว้ กระถางไฟยามคู่ กระดานประกาศจับ และแผงหอกอาวุธ
# สัดส่วนผนังต่อหลังคา: ผนังป้อมหินสูง 2.72 หลังคาถึง 4.68; หอกลมใบเสมาสูง 4.45 เสาธงถึง 6.45
# จุดเด่นที่จำได้จากไกล: หอกลมใบเสมา + ธงกองปราบ + ตราโล่ดาบไขว้เหนือประตู + กระถางไฟคู่ + หน้าต่างลูกกรงห้องขัง
# ของเล็กเล่าเรื่อง: กระดานประกาศจับ (Wanted Board) พร้อมใบประกาศ, แผงหอก/ง้าว, กระถางไฟยามคู่, โคมไฟ, ลังเสบียง

ROOF = '46566b'
SHUTTER = '3a4b5e'

h = House('h_guardhouse')

# =============================================================================
# HELPERS
# =============================================================================
def warm_lamp(w, u, v):
    h.bar(w.at(u, v, 0), w.at(u, v, .20), .016, 'iron', .85, 4)
    c = w.at(u, v - .10, .20)
    h.block(c - Z * .06, (.10, .10, .13), 'gold', 0, 1.46)
    h.solid(c + Z * .01, (.045, .045, .055), 'cloth', lambda d: 1.42)
    h.block(c + Z * .07, (.14, .14, .03), 'iron', 0, .82)

def barred_cell_window(w, u, v, width=.56, height=.48):
    """Recessed dark jail-cell window with heavy vertical & horizontal iron bars."""
    hw = width / 2
    h.slab(w, u - hw - .08, u + hw + .08, v - .07, v + height + .07, 0, .06, 'stone', .94)
    h.slab(w, u - hw - .11, u + hw + .11, v - .10, v - .03, 0, .11, 'stone', 1.04)
    # Dark shadowed prison interior backing
    h.quad([w.at(u - hw, v, .032), w.at(u + hw, v, .032),
            w.at(u + hw, v + height, .032), w.at(u - hw, v + height, .032)], 'slate', .32, w.n, .5)
    # Vertical iron bars
    n_bars = 4
    for i in range(n_bars):
        bu = u - hw + width * (i + 1) / (n_bars + 1)
        h.bar(w.at(bu, v, .055), w.at(bu, v + height, .055), .017, 'iron', .78, 4)
    # Horizontal iron crossbars
    for frac in (.33, .67):
        bv = v + height * frac
        h.bar(w.at(u - hw, bv, .058), w.at(u + hw, bv, .058), .015, 'iron', .78, 4)

def guard_brazier(x, y):
    """Stone pedestal & iron fire bowl blazing warmly in daylight."""
    h.block((x, y, 0), (.42, .42, .14), 'stone', 0, .94)
    h.block((x, y, .14), (.32, .32, .46), 'sand', 0, .96)
    h.block((x, y, .60), (.40, .40, .08), 'stone', 0, 1.04)
    # Iron brazier bowl
    h.limb([(x, y, .68), (x, y, .80), (x, y, .92)], [.14, .21, .26], 'iron', 10, .82)
    h.limb([(x, y, .88), (x, y, .94)], [.25, .22], 'iron', 10, .70)
    # Bright golden-orange flame tongues (visible in daylight!)
    h.solid((x, y, .98), (.16, .16, .20), 'gold', lambda d: 1.48)
    h.solid((x, y, 1.08), (.10, .10, .24), 'cloth', lambda d: 1.44)
    h.solid((x + .06, y - .04, 1.02), (.07, .07, .14), 'gold', lambda d: 1.46)
    h.solid((x - .05, y + .05, 1.04), (.06, .06, .15), 'gold', lambda d: 1.46)

def watch_crest(w, u, v):
    """Mounted City Watch shield-and-crossed-swords emblem above the main gate."""
    for sd in (-1, 1):
        h.bar(w.at(u - sd * .44, v - .36, .06), w.at(u + sd * .44, v + .44, .06), .028, 'iron', 1.06, 5)
        h.bar(w.at(u - sd * .40, v - .24, .07), w.at(u - sd * .26, v - .36, .07), .022, 'gold', 1.22, 4)
        h.solid(w.at(u - sd * .46, v - .38, .07), .034, 'gold', lambda d: 1.25)
    pts = [w.at(u - .27, v + .26, .10), w.at(u + .27, v + .26, .10),
           w.at(u + .24, v - .04, .10), w.at(u, v - .33, .10),
           w.at(u - .24, v - .04, .10)]
    h.face(pts, 'gold', 1.22, w.n)
    for p0, p1 in zip(pts, pts[1:] + [pts[0]]):
        h.bar(p0, p1, .024, 'gold', 1.18, 4)
    inner = [w.at(u - .20, v + .20, .114), w.at(u + .20, v + .20, .114),
             w.at(u + .18, v - .03, .114), w.at(u, v - .25, .114),
             w.at(u - .18, v - .03, .114)]
    h.face(inner, 'roof', 1.18, w.n)
    h.solid(w.at(u, v + .02, .135), (.085, .04, .085), 'gold', lambda d: 1.32)

# =============================================================================
# 1. FORTIFIED L-WING STONE GUARDHOUSE (ป้อมหินกองปราบ 2 ปีกผังตัว L)
# =============================================================================
GZ1 = 2.74
# Front gatehouse hall (along Y)
GF = h.stone_box(-1.05, 0.92, -1.78, 1.56, 0, GZ1, 'stone', 6, 'sand')
# Right prison & barracks cross-wing (along X, flush at back Y = +1.56, stepped back at front Y = -0.35)
GR = h.stone_box(0.55, 2.38, -0.35, 1.56, 0, GZ1 - .10, 'stone', 6, 'sand')

for w in (GF[0], GF[1], GF[2], GF[3], GR[0], GR[1], GR[2]):
    h.slab(w, -.04, w.L + .04, -.02, .34, 0, .06, 'slate', .88)
    h.slab(w, -.05, w.L + .05, 1.46, 1.58, 0, .06, 'sand', 1.02)

# Steep navy-slate roofs with stone gable parapets & iron finials
FRIDGE, RRIDGE = 4.72, 4.54
h.gable(-1.05, 0.92, -1.78, 1.56, GZ1, FRIDGE, 'y', .18, .12, .04, 'roof', 'stone', (1, 1), 'sand')
h.gable(0.35, 2.38, -0.35, 1.56, GZ1 - .10, RRIDGE, 'x', .18, .12, .04, 'roof', 'stone', (0, 1), 'sand')

# Small iron finial tips on front, back, and right gable peaks
for fx, fy, fz in ((-0.065, -1.80, FRIDGE + .04), (-0.065, 1.58, FRIDGE + .04), (2.40, 0.60, RRIDGE + .04)):
    h.bar((fx, fy, fz - .06), (fx, fy, fz + .34), .022, 'iron', .85, 5)
    h.solid((fx, fy, fz + .36), .045, 'gold', lambda d: 1.2)

# Dormer on right wing front slope + rear masonry chimney
h.dormer(1.52, -0.22, 0.56, 3.18, .58, .48, False)
h.chimney(-0.55, 0.85, 3.60, 5.25, .42, 'stone')

# Main iron-studded arched double entrance gate + 2 stone steps + Watch Crest + warm lanterns!
h.door(GF[0], GF[0].L / 2, .96, 1.58, 'sand', False, True)
h.slab(GF[0], GF[0].L / 2 - .018, GF[0].L / 2 + .018, .02, 1.54, .035, .052, 'iron', .75)
for i in range(2):
    sy0 = -1.78 - .24 * (i + 1)
    h.block((-0.065, (-1.78 + sy0) / 2, 0), (1.36 + .20 * i, .24 * (i + 1) + .04, .22 - .09 * i), 'stone', 0, 1.02 - .03 * i)
watch_crest(GF[0], GF[0].L / 2, 2.34)
warm_lamp(GF[0], .26, 1.48)
warm_lamp(GF[0], GF[0].L - .26, 1.48)

# Barred prison cell windows on right wing & back walls (signature Police/Guardhouse detail!)
barred_cell_window(GR[0], 1.15, .58, .52, .46)
barred_cell_window(GR[0], 1.15, 1.78, .50, .44)
barred_cell_window(GR[1], GR[1].L / 2, .58, .62, .48)
barred_cell_window(GR[1], GR[1].L / 2, 1.78, .58, .46)
h.slit(h.gables[2], h.gables[2].L / 2, .38, .22, .56, 'sand')
barred_cell_window(GR[2], .78, .58, .54, .46)
barred_cell_window(GF[2], GF[2].L / 2, .58, .56, .48)
h.window(GF[2], GF[2].L / 2, 1.78, .46, .56, False, False, False, 'sand')
h.window(GF[3], .78, 1.78, .42, .54, False, False, False, 'sand')
barred_cell_window(GF[3], .78, .58, .48, .44)

# =============================================================================
# 2. STOUT ROUND CRENELLATED WATCH TURRET (หอป้อมหินกลมใบเสมามุมหน้าซ้าย)
# =============================================================================
TCX, TCY, TR = -1.52, -0.78, 0.86
tower(h, TCX, TCY, TR, 0, 3.85, 12, 'stone', 4)
band(h, TCX, TCY, TR, .26, .12, .08, 12, 'slate')
band(h, TCX, TCY, TR, 1.82, .10, .06, 12, 'sand')
# Corbeled parapet deck + crenellations (8 battlements!)
band(h, TCX, TCY, TR, 3.72, .20, .10, 12, 'sand')
disc(h, TCX, TCY, 3.92, TR + .06, 'stone', .84, 12)
for k in range(8):
    a0 = TAU * k / 8
    am = a0 + TAU / 16
    mx = TCX + (TR + .03) * math.cos(am)
    my = TCY + (TR + .03) * math.sin(am)
    # Solid merlon tooth + cap
    h.block((mx, my, 3.92), (.30, .20, .44), 'stone', am + math.pi / 2, .96)
    h.block((mx, my, 4.36), (.34, .24, .06), 'sand', am + math.pi / 2, 1.06)
# Low inner parapet wall between merlons
tower(h, TCX, TCY, TR + .04, 3.92, 4.10, 12, 'stone', 0)

# Arrow slits around the round watch turret
for ang in (-2.2, -1.55, -0.85, 2.75):
    p_dir = Vector((math.cos(ang), math.sin(ang), 0))
    t_dir = Vector((-p_dir.y, p_dir.x, 0))
    sw = Side((TCX + p_dir.x * (TR + .01) - t_dir.x * .20, TCY + p_dir.y * (TR + .01) - t_dir.y * .20),
              (t_dir.x, t_dir.y), .40, 2.25)
    h.slit(sw, .20, 0, .14, .48, 'sand')

# Tall flagpole flying the navy-and-gold City Watch pennant!
h.bar((TCX, TCY, 3.90), (TCX, TCY, 6.28), .030, 'iron', .86, 6)
h.solid((TCX, TCY, 6.32), .06, 'gold', lambda d: 1.25)
h.cloth((TCX, TCY, 6.18), (TCX + .92, TCY - .14, 6.12), .36, 'roof', .14, 1.15, (0, -1, .2), 5)
h.cloth((TCX + .04, TCY - .01, 6.03), (TCX + .74, TCY - .11, 5.99), .08, 'gold', 0, 1.22, (0, -1, .2), 4)

# =============================================================================
# 3. STORYTELLING PROPS (กระถางไฟคู่ กระดานประกาศจับ แผงหอก ลังเสบียง)
# =============================================================================
# Twin blazing guard braziers flanking front entrance steps
guard_brazier(-0.98, -2.14)
guard_brazier( 0.84, -2.14)

# Wooden Wanted / Bounty Notice Board on front-left!
nbx, nby = -1.96, -2.02
for dx in (-.32, .32):
    h.bar((nbx + dx, nby, 0), (nbx + dx, nby, 1.08), .036, 'timber', .88, 5)
h.block((nbx, nby, .34), (.70, .07, .64), 'plank', .18, .92)
# Mini pitched timber rain hood over the wanted board
h.block((nbx, nby, .98), (.82, .26, .08), 'timber', .18, .95)
# 3 cream parchment bounty/wanted posters pinned to the front face!
m_nb = Matrix.Rotation(.18, 3, 'Z')
for px, pz, pw, ph in ((-.18, .66, .18, .22), (.05, .70, .16, .20), (.20, .48, .17, .20), (-.08, .44, .18, .18)):
    c_p = Vector((nbx, nby, 0)) + m_nb @ Vector((px, -.045, pz))
    h.block(c_p, (pw, .016, ph), 'plaster', .18, 1.08)

# Wooden Spear & Halberd Weapon Rack on front-right!
rx, ry = 1.66, -1.16
for dx in (-.44, .44):
    h.bar((rx + dx, ry - .16, 0), (rx + dx, ry, .72), .032, 'timber', .86, 4)
    h.bar((rx + dx, ry + .16, 0), (rx + dx, ry, .72), .032, 'timber', .86, 4)
h.bar((rx - .46, ry, .66), (rx + .46, ry, .66), .028, 'timber', .90, 4)
h.bar((rx - .46, ry, .22), (rx + .46, ry, .22), .026, 'timber', .86, 4)
for sx in (-.30, -.10, .10, .30):
    h.bar((rx + sx, ry + .04, .02), (rx + sx, ry - .05, 1.52), .017, 'plank', .92, 4)
    h.limb([(rx + sx, ry - .05, 1.48), (rx + sx, ry - .06, 1.72)], [.036, .005], 'iron', 4, 1.15)

# Supply crates & barrel tucked cleanly at back-left corner
crate(h, -1.48, 1.25, 0, .44, .12)
h.barrel(-1.95, 1.05, .20, .46)
h.ivy(GR[2], .25, 2.25, .36, 4, .068)
h.ivy(GF[2], .35, 2.30, .35, 4, .068)
h.shrub(-2.15, .55, .24, 10, 'bloom')
h.shrub(2.52, 1.38, .24, 10, 'plaster')

h.done()
