# --- h_guild_hall_grand (4 x 4): มหาสมาคมกิลด์นักผจญภัย (รุ่นอลังการ Tier 2 — 8x8 หน่วย)
# รูปทรงใหญ่ 4 ก้อน:
#   1) โถงกิลด์หลักกว้าง 2 ชั้นผังตัวยู (U-shape) ชั้นล่างหิน ชั้นบนโครงไม้ปูนครีมยื่น หลังคาแดงเบอร์กันดีชัน (ROOF='8e433c') + ปีกซ้าย-ขวายื่นโอบลานหน้ากิลด์
#   2) หอนาฬิกาและหอระฆังเรียกฉุกเฉินกลางสันหลังคาสูงสง่า มีนาฬิกา 4 ด้าน ระฆังทอง ยอดแหลม และธงใหญ่ประจำกิลด์
#   3) ซุ้มมุขหน้าพร้อมตรากิลด์ดาบไขว้ปีกทองยักษ์ ธงแขวน 4 ผืน และซุ้มกระดานเควสต์ใหญ่ 2 จุดขนาบลาน
#   4) อนุสาวรีย์ดาบวีรบุรุษปักศิลาสีทองกลางลานหน้ากิลด์ + กระถางไฟคู่ + เสบียงออกผจญภัย
# สัดส่วน: ขนาด 4x4 (อยู่ใน -4.05..+4.05, สูง ~10.4) ใหญ่กว่าบ้านเดี่ยว 4 เท่า ชัดเจนว่าเป็นศูนย์รวมฮีโร่ที่ร่ำรวยที่สุดในเมือง

ROOF = '8e433c'
SHUTTER = '4f687a'

h = House('h_guild_hall_grand')

# =============================================================================
# HELPERS
# =============================================================================
def clock_face(w, u, v, r=.32):
    c = w.at(u, v, .035)
    n = 14
    h.face([c + w.d * (r + .05) * math.cos(TAU * k / n) + Z * (r + .05) * math.sin(TAU * k / n) for k in range(n)], 'gold', 1.18, w.n)
    h.face([c + w.n * .014 + w.d * r * math.cos(TAU * k / n) + Z * r * math.sin(TAU * k / n) for k in range(n)], 'plaster', 1.08, w.n)
    for ang, ln in ((1.05, r * .72), (2.55, r * .52)):
        p = c + w.n * .026
        q = p + (w.d * math.cos(ang) + Z * math.sin(ang)) * ln
        m = (w.d * -math.sin(ang) + Z * math.cos(ang)) * .020
        h.quad([p - m, p + m, q + m * .4, q - m * .4], 'iron', .72, w.n)

def guild_emblem_grand(w, u, v):
    """Monumental Golden Winged-Swords-and-Shield Guild Crest."""
    for sd in (-1, 1):
        for k, (dy, dx, ln) in enumerate(((+.32, .24, .78), (+.08, .20, .64), (-.14, .18, .48))):
            p0 = w.at(u + sd * dx, v + dy, .08)
            p1 = w.at(u + sd * (dx + ln), v + dy + .22 - .08 * k, .11)
            p2 = w.at(u + sd * (dx + ln * .86), v + dy - .03 - .06 * k, .10)
            p3 = w.at(u + sd * dx, v + dy - .16, .08)
            h.quad([p0, p1, p2, p3] if sd > 0 else [p1, p0, p3, p2], 'gold', 1.26 - .06 * k, w.n)
    for sd in (-1, 1):
        h.bar(w.at(u - sd * .58, v - .50, .09), w.at(u + sd * .60, v + .62, .09), .038, 'iron', 1.10, 5)
        h.bar(w.at(u + sd * .44, v + .48, .10), w.at(u + sd * .64, v + .30, .10), .028, 'gold', 1.26, 4)
        h.solid(w.at(u + sd * .62, v + .64, .10), .046, 'gold', lambda d: 1.30)
    pts = [w.at(u - .40, v + .40, .14), w.at(u + .40, v + .40, .14),
           w.at(u + .35, v - .06, .14), w.at(u, v - .48, .14),
           w.at(u - .35, v - .06, .14)]
    h.face(pts, 'gold', 1.28, w.n)
    inner = [w.at(u - .30, v + .30, .158), w.at(u + .30, v + .30, .158),
             w.at(u + .26, v - .04, .158), w.at(u, v - .36, .158),
             w.at(u - .26, v - .04, .158)]
    h.face(inner, 'roof', 1.15, w.n)
    h.bar(w.at(u, v - .24, .175), w.at(u, v + .22, .175), .028, 'gold', 1.32, 4)
    h.bar(w.at(u - .15, v + .06, .175), w.at(u + .15, v + .06, .175), .024, 'gold', 1.32, 4)

def quest_board(qx, qy, turn=0):
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((qx, qy, 0)) + m @ Vector((a, b, c2))
    for dx in (-.58, .58):
        h.bar(at(dx, 0, 0), at(dx, 0, 1.40), .046, 'timber', .88, 5)
    h.block(at(0, 0, .36), (1.16, .08, .88), 'plank', turn, .92)
    h.block(at(0, 0, 1.32), (1.36, .42, .12), 'roof', turn, .98)
    for px, pz, col in ((-.38, .92, 'plaster'), (-.10, .94, 'sand'), (.18, .90, 'plaster'),
                        (.42, .92, 'gold'), (-.26, .58, 'plaster'), (.16, .56, 'sand')):
        h.block(at(px, -.055, pz), (.20, .018, .22), col, turn, 1.12)

def brazier(x, y):
    h.block((x, y, 0), (.46, .46, .14), 'stone', 0, .96)
    h.block((x, y, .14), (.34, .34, .54), 'sand', 0, .98)
    h.limb([(x, y, .68), (x, y, .86), (x, y, .98)], [.15, .24, .28], 'iron', 10, .82)
    h.solid((x, y, 1.05), (.18, .18, .24), 'gold', lambda d: 1.48)
    h.solid((x, y, 1.16), (.11, .11, .28), 'cloth', lambda d: 1.44)

# =============================================================================
# 1. GRAND U-SHAPED GUILD MANSION (คฤหาสน์กิลด์ผังตัวยู 2 ชั้น)
# =============================================================================
GZ1 = 2.15
UZ1 = 3.85
MRIDGE = 6.75

# Main back-to-center Grand Hall (X = -3.45..+3.45, Y = -0.35..+2.85)
GM = h.stone_box(-3.45, 3.45, -0.35, 2.85, 0, GZ1, 'sand', 3, 'stone')
WM = h.timber_box(-3.58, 3.58, -0.48, 2.98, GZ1, UZ1, .92, .46)
h.gable(-3.58, 3.58, -0.48, 2.98, UZ1, MRIDGE, 'x', .28, .24, .07, 'roof', 'timber', (1, 1), 'timber')

# Twin projecting front banquet & armory side wings (forming grand U-shaped courtyard!)
for sd in (-1, 1):
    wx0 = -3.45 if sd < 0 else 1.55
    wx1 = -1.55 if sd < 0 else 3.45
    GS = h.stone_box(wx0, wx1, -2.95, -0.34, 0, GZ1, 'sand', 3, 'stone')
    WS = h.timber_box(wx0 - .12, wx1 + .12, -3.08, -0.47, GZ1, UZ1, .88, .46)
    h.gable(wx0 - .12, wx1 + .12, -3.08, 1.25, UZ1, MRIDGE - .45, 'y', .24, .22, .05, 'roof', 'timber', (1, 0), 'timber')
    # Wing front windows, inner courtyard windows, attic gable windows & wrought-iron gable finial!
    h.window(GS[0], GS[0].L / 2, .68, .56, .74, False, False, False, 'stone')
    h.window(WS[0], WS[0].L / 2, .52, .62, .72, True, True)
    w_in = WS[1] if sd < 0 else WS[3]
    w_out = WS[3] if sd < 0 else WS[1]
    for u in (.78, 1.82):
        h.window(w_in, u, .52, .48, .66, False, True)
        h.window(w_out, u, .52, .48, .66, True, True)
    h.window(h.gables[-1], h.gables[-1].L / 2, .40, .48, .64, False, True)
    # Iron finial at each front wing gable peak
    gx = (wx0 + wx1) / 2
    h.bar((gx, -3.22, MRIDGE - .42), (gx, -3.22, MRIDGE + .22), .026, 'iron', .85, 5)
    h.solid((gx, -3.22, MRIDGE + .25), .055, 'gold', lambda d: 1.25)
    # Hanging crimson-and-gold Guild banners on each front wing!
    h.banner(WS[0], WS[0].L / 2, .08, .48, 1.28, 'cloth')

# Grand Center Portal & Giant Winged Guild Emblem facing into the Courtyard!
h.gable(-1.35, 1.35, -0.82, 1.25, UZ1, MRIDGE - .25, 'y', .22, .20, .04, 'roof', 'timber', (1, 0), 'timber')
h.door(GM[0], GM[0].L / 2, 1.28, 1.78, 'stone', False, True)
for i in range(3):
    sy0 = -0.35 - .24 * (i + 1)
    h.block((0, (-0.35 + sy0) / 2, 0), (1.85 + .26 * i, .24 * (i + 1) + .04, .26 - .08 * i), 'stone', 0, 1.04 - .03 * i)
guild_emblem_grand(WM[0], WM[0].L / 2, .92)
for bu in (WM[0].L / 2 - 1.05, WM[0].L / 2 + 1.05):
    h.banner(WM[0], bu, .12, .44, 1.25, 'cloth')

# Back elevation & side windows + dormers + twin grand stone chimneys
for u in (1.05, 2.25, 3.45, 4.65, 5.85):
    h.window(GM[2], u, .68, .50, .72, False, False, False, 'stone')
    h.window(WM[2], u, .52, .50, .68, True, True)
for u in (1.05, 2.45):
    h.window(WM[1], u, .52, .48, .66, True, True)
    h.window(WM[3], u, .52, .48, .66, True, True)
h.dormer(-1.55, 2.75, 1.55, 4.42, .72, .56, False)
h.dormer( 1.55, 2.75, 1.55, 4.42, .72, .56, False)
h.chimney(-2.45, 2.05, 4.75, 7.35, .52, 'stone')
h.chimney( 2.45, 2.05, 4.75, 7.35, .52, 'stone')

# =============================================================================
# 2. CENTRAL GUILD CLOCK & EMERGENCY BELL TOWER (หอนาฬิกาและระฆังกิลด์กลางหลังคา)
# =============================================================================
TZ0, TZ_BEL = MRIDGE - .45, MRIDGE + 1.15
TW = h.stone_box(-0.78, 0.78, 0.48, 2.04, TZ0, TZ_BEL, 'sand', 2, 'stone')
for w in TW:
    clock_face(w, w.L / 2, .85, .36)
h.block((0, 1.26, TZ_BEL), (1.72, 1.72, .12), 'stone', 0, 1.05)
# Open belfry posts + gleaming golden emergency Guild Bell!
for dx in (-.58, .58):
    for dy in (-.58, .58):
        h.bar((dx, 1.26 + dy, TZ_BEL + .10), (dx, 1.26 + dy, TZ_BEL + 1.18), .068, 'timber', .92, 5)
h.bar((-.58, 1.26, TZ_BEL + 1.08), (.58, 1.26, TZ_BEL + 1.08), .048, 'timber', .86, 5)
h.limb([(0, 1.26, TZ_BEL + .38), (0, 1.26, TZ_BEL + .56), (0, 1.26, TZ_BEL + .86), (0, 1.26, TZ_BEL + 1.02)],
       [.34, .26, .22, .12], 'gold', 12, 1.20)
h.block((0, 1.26, TZ_BEL + 1.16), (1.68, 1.68, .10), 'timber', 0, .92)
h.spire(0, 1.26, .78, TZ_BEL + 1.26, TZ_BEL + 3.05, 4, .18, 'roof', math.pi / 4, .14)
# Grand Guild Pennant Flag flying proudly at the very top!
h.cloth((0, 1.26, TZ_BEL + 3.42), (1.05, 1.16, TZ_BEL + 3.36), .38, 'cloth', .16, 1.16, (0, -1, .2), 5)
h.cloth((.04, 1.25, TZ_BEL + 3.26), (.82, 1.18, TZ_BEL + 3.22), .10, 'gold', 0, 1.26, (0, -1, .2), 4)

# =============================================================================
# 3. HERO SWORD-IN-STONE MONUMENT, QUEST BOARDS & BRAZIERS (ลานหน้ากิลด์)
# =============================================================================
# Octagonal stepped stone monument plinth + giant golden greatsword plunged into stone!
MX, MY = 0.0, -2.28
h.block((MX, MY, 0), (1.28, 1.28, .18), 'stone', math.pi / 4, .98)
h.block((MX, MY, .18), (.88, .88, .48), 'sand', 0, 1.02)
rough(h, MX, MY, .36, .58, 'stone', .85, .94)
# Giant Golden Hero's Greatsword standing tall in the stone!
h.limb([(MX, MY, .88), (MX, MY, 2.08)], [.08, .06], 'gold', 6, 1.24)
h.bar((MX - .38, MY, 2.06), (MX + .38, MY, 2.06), .045, 'gold', 1.28, 5)
h.bar((MX, MY, 2.06), (MX, MY, 2.48), .035, 'cloth', 1.05, 5)
h.solid((MX, MY, 2.52), .068, 'gold', lambda d: 1.30)

# Twin covered quest bulletin boards & blazing braziers flanking the grand courtyard!
quest_board(-1.28, -1.25,  0.48)
quest_board( 1.28, -1.25, -0.48)
brazier(-1.72, -3.45)
brazier( 1.72, -3.45)

# Expedition supply barrels & crates
crate(h, -3.72, -1.55, 0, .48, .10)
h.barrel(-3.75, -0.95, .22, .50)
crate(h,  3.72, -1.55, 0, .48, -.14)
h.barrel( 3.75, -0.95, .22, .50)
h.ivy(GM[2], 1.45, 2.25, .45, 4, .072)
h.ivy(GM[2], 5.45, 2.25, .45, 4, .072)

h.done()
