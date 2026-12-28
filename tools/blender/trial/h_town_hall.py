# --- h_town_hall (3 x 3): ศาลากลางคฤหาสน์หลังคาม่วงผังตัว L ตามภาพ G012 บนขวา
# รูปทรงใหญ่ 3 ก้อน:
#   1) ปีกหลักด้านหลัง-ขวา (ตามแกน X) ชั้นล่างหินมีซุ้มโค้งหินโปร่ง 2 ช่องลอดได้ด้วยตา ชั้นบนโครงไม้ปูนครีมยื่น หลังคาจั่วม่วงหม่นชันมาก
#   2) ปีกหน้าซ้ายยื่นออกมาเป็นผังตัว L (ตามแกน Y) ชั้นล่างหินพร้อมหน้าต่างโค้งและกระบะหิน ชั้นบนโครงไม้ยื่นและหน้าจั่วชัน
#   3) หอระฆังเล็ก (cupola) พร้อมนาฬิกา ระฆังทอง และธงประจำเมืองตรงจุดบรรจบสันหลังคา + หน้าต่างหลังคา 2 บานหน้า (และ 1 บานหลัง) + ปล่องอิฐคู่ + ยอดเหล็กปลายจั่ว
# สัดส่วนผนังต่อหลังคา: ชั้นล่างหิน 1.98, ชั้นบนโครงไม้ยื่น 1.56 (รวม 3.54), หลังคาม่วงชันมากสูง 2.78 (สัน 6.32), หอระฆัง+ธงถึง ~8.85
# จุดเด่นที่จำได้จากไกล: หลังคาม่วงหม่น 2 ปีกผังตัว L สูงชัน, ซุ้มโค้งหินโปร่ง 2 ช่องชั้นล่าง, ปล่องคู่, กระบะดอกไม้เต็มทุกหน้าต่าง, หอระฆัง+นาฬิกา+ธงศาลากลาง
# ของเล็กเล่าเรื่อง: ธงแขวนประจำเมือง 2 ผืน, ม้านั่งไม้ในลานมุมตัว L, กระบะหินปลูกดอกไม้หน้าซ้าย, โคมไฟอุ่นในซุ้มโค้ง, เถาวัลย์และพุ่มดอกไม้

ROOF = '6f4f68'
SHUTTER = '556658'

h = House('h_town_hall')

# =============================================================================
# HELPERS
# =============================================================================
def open_stone_arch(w, u0, u1, v_spring, v_top, thick=.34):
    """Real see-through semicircular stone arch spanning between two piers."""
    um = (u0 + u1) / 2
    r = (u1 - u0) / 2
    n = 8
    pts = [(um + r * math.cos(math.pi * i / n), v_spring + r * math.sin(math.pi * i / n)) for i in range(n + 1)]
    a = w.at
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        h.quad([a(x0, y0, 0), a(x1, y1, 0), a(x1, v_top, 0), a(x0, v_top, 0)], 'sand', .96, w.n)
        h.quad([a(x1, y1, -thick), a(x0, y0, -thick), a(x0, v_top, -thick), a(x1, v_top, -thick)], 'sand', .72, -w.n)
        seg = Vector((x1 - x0, y1 - y0))
        soff_n = (w.d * seg.y - Z * seg.x).normalized()
        if soff_n.z > 0:
            soff_n = -soff_n
        h.quad([a(x0, y0, 0), a(x0, y0, -thick), a(x1, y1, -thick), a(x1, y1, 0)], 'stone', .76, soff_n)
        nx = (x0 + x1) / 2 - um
        ny = (y0 + y1) / 2 - v_spring
        out_m = (w.d * nx + Z * ny).normalized()
        h.quad([a(x0, y0, .035), a(x1, y1, .035),
                a(x1, y1, .035) + out_m * .085, a(x0, y0, .035) + out_m * .085],
               'stone', R.uniform(.94, 1.08), w.n)

def arched_stone_window(w, u, v, width=.44, height=.74):
    """Ground-floor medieval arched stone-framed window with leaded panes."""
    hw = width / 2
    r = hw
    v_spring = v + height - r
    n = 6
    ring = [(math.cos(math.pi * i / n), math.sin(math.pi * i / n)) for i in range(n + 1)]
    a = w.at
    # Stone sill & jambs
    h.slab(w, u - hw - .10, u + hw + .10, v - .09, v, 0, .10, 'stone', 1.04)
    h.slab(w, u - hw - .08, u - hw, v, v_spring, 0, .055, 'stone', .95)
    h.slab(w, u + hw, u + hw + .08, v, v_spring, 0, .055, 'stone', .95)
    for (c0, s0), (c1, s1) in zip(ring, ring[1:]):
        h.quad([a(u + c0 * r, v_spring + s0 * r, .055), a(u + c1 * r, v_spring + s1 * r, .055),
                a(u + c1 * (r + .08), v_spring + s1 * (r + .08), .055),
                a(u + c0 * (r + .08), v_spring + s0 * (r + .08), .055)],
               'stone', R.uniform(.90, 1.06), w.n)
    # Glass pane + leaded timber/stone crossbars
    poly = [a(u - hw, v, .035), a(u + hw, v, .035)] + [a(u + c * r, v_spring + s * r, .035) for c, s in ring]
    h.face(poly, 'glass', .92, w.n, R.random())
    h.slab(w, u - .015, u + .015, v, v + height - .02, .038, .054, 'plaster', .92)
    h.slab(w, u - hw, u + hw, v + height * .46 - .014, v + height * .46 + .014, .038, .054, 'plaster', .92)

def wide_manor_window(w, u, v, width=.58, height=.68, flowers=True, shutters=False):
    """Upper-floor mullioned manor window with lush overflowing flower box."""
    h.window(w, u, v, width, height, shutters, flowers, False, 'timber')
    # Extra vertical mullion to read as a grand 3-pane manor casement
    for du in (-width * .18, width * .18):
        h.slab(w, u + du - .012, u + du + .012, v, v + height, .050, .064, 'plaster', .90)

def warm_wall_lamp(w, u, v):
    """Iron wall bracket lantern glowing warmly in daylight and at night."""
    h.bar(w.at(u, v, 0), w.at(u, v, .22), .018, 'iron', .85, 5)
    h.bar(w.at(u, v - .12, 0), w.at(u, v, .16), .014, 'iron', .85, 4)
    c = w.at(u, v - .11, .22)
    h.block(c - Z * .06, (.11, .11, .14), 'gold', 0, 1.46)
    h.solid(c + Z * .01, (.05, .05, .06), 'cloth', lambda d: 1.42)
    h.block(c + Z * .08, (.15, .15, .035), 'iron', 0, .82)

def corbel_row(w, u_list, v_top=1.98, out=.13):
    """Row of carved wooden corbel brackets supporting the overhanging 2nd floor."""
    for u in u_list:
        h.slab(w, u - .055, u + .055, v_top - .18, v_top + .02, 0, out, 'timber', .86)
        h.bar(w.at(u, v_top - .34, .02), w.at(u, v_top - .04, out + .02), .036, 'timber', .84, 4)

def iron_finial(x, y, z0, h_stem=.60):
    """Slender wrought-iron Gothic gable finial with decorative ring & gold bud."""
    c = Vector((x, y, z0))
    h.bar(c - Z * .08, c + Z * h_stem, .022, 'iron', .82, 6)
    h.solid(c + Z * (h_stem * .45), .045, 'iron', lambda d: .85)
    h.solid(c + Z * (h_stem + .03), (.038, .038, .065), 'gold', lambda d: 1.20)

def twin_chimney(x, y, z0, z1, axis='y'):
    """Double-flue masonry chimney stack with twin brick/terracotta pots."""
    wx, wy = (.56, .38) if axis == 'x' else (.38, .56)
    for w in h.sides(x - wx / 2, x + wx / 2, y - wy / 2, y + wy / 2, z0):
        h.sheet(w, z1 - z0, 'stone', (.86, 1.0), 2)
        h.stones(w, z1 - z0, 'sand', 6, 0, .75)
    h.block((x, y, z1), (wx + .12, wy + .12, .09), 'stone', 0, 1.06)
    offs = ((-.14, 0), (.14, 0)) if axis == 'x' else ((0, -.14), (0, .14))
    for ox, oy in offs:
        h.block((x + ox, y + oy, z1 + .09), (.18, .18, .20), 'door', 0, 1.08)
        h.block((x + ox, y + oy, z1 + .29), (.22, .22, .04), 'stone', 0, 1.04)
    TOPS.setdefault(h.name, []).append((round(x, 2), round(z1 + .36, 2), round(-y, 2)))

def side_dormer(x0, x1, y, z, a=.64, h_wall=.52, face_dir=1):
    """Dormer looking along +X (face_dir=1) or -X (face_dir=-1)."""
    lo, hi = min(x0, x1), max(x0, x1)
    W = h.sides(lo, hi, y - a / 2, y + a / 2, z)
    k = 1 if face_dir > 0 else 3
    for w in W:
        h.sheet(w, h_wall, 'plaster', (.90, 1.0), 1)
    f = W[k]
    for u in (.04, a - .04):
        h.beam(f, (u, 0), (u, h_wall), .07, .03)
    h.window(f, a / 2, .10, .28, h_wall - .16, False)
    h.gable(lo, hi, y - a / 2, y + a / 2, z + h_wall, z + h_wall + a * .56, 'x', .10, .09, 0,
            'roof', 'plaster', (k == 3, k == 1))

def clock_face(w, u, v, r=.24):
    """Miniature civic town-hall clock face with golden bezel and hands."""
    c = w.at(u, v, .035)
    n = 14
    h.face([c + w.d * (r + .04) * math.cos(TAU * k / n) + Z * (r + .04) * math.sin(TAU * k / n) for k in range(n)],
           'gold', 1.15, w.n)
    h.face([c + w.n * .014 + w.d * r * math.cos(TAU * k / n) + Z * r * math.sin(TAU * k / n) for k in range(n)],
           'plaster', 1.06, w.n)
    for ang, ln in ((1.05, r * .72), (2.55, r * .52)):
        p = c + w.n * .026
        q = p + (w.d * math.cos(ang) + Z * math.sin(ang)) * ln
        m = (w.d * -math.sin(ang) + Z * math.cos(ang)) * .016
        h.quad([p - m, p + m, q + m * .4, q - m * .4], 'iron', .75, w.n)
    h.solid(c + w.n * .028, .025, 'gold', lambda d: 1.2)

# =============================================================================
# 1. GROUND FLOOR (ชั้นล่างหิน ผังตัว L + ซุ้มโค้งหินโปร่ง 2 ช่องด้านหน้าขวา)
# =============================================================================
GZ1 = 1.98

# Left-front wing ground stone block (projects forward to Y = -2.05)
GL = h.stone_box(-2.30, -0.06, -2.05, 1.96, 0, GZ1, 'sand', 5, 'stone')
# Back-right wing ground stone block (behind the open arcade, Y = +0.34..+1.96)
GR = h.stone_box(-0.12, 2.28, 0.34, 1.96, 0, GZ1, 'sand', 5, 'stone')

# Ground plinth molding around exposed stone walls
for w in (GL[0], GL[2], GL[3], GR[1], GR[2]):
    h.slab(w, -.04, w.L + .04, -.02, .24, 0, .055, 'stone', .90)
h.slab(GL[1], -.02, 1.44, -.02, .24, 0, .055, 'stone', .90)

# Ground-floor open 2-arch stone arcade (X = -0.06..+2.28, Y = -0.62..+0.34)
ARC_Y0, ARC_Y1 = -0.62, 0.34
ARC_X0, ARC_X1 = -0.06, 2.28
PIER_W = 0.32
# Dressed stone paving floor + timber ceiling beams inside arcade
h.block(((ARC_X0 + ARC_X1) / 2, (ARC_Y0 + ARC_Y1) / 2, 0), (ARC_X1 - ARC_X0 + .08, ARC_Y1 - ARC_Y0 + .08, .08), 'stone', 0, .98)
h.block(((ARC_X0 + ARC_X1) / 2, (ARC_Y0 + ARC_Y1) / 2, GZ1 - .10), (ARC_X1 - ARC_X0, ARC_Y1 - ARC_Y0, .12), 'timber', 0, .62)

# 3 sturdy stone piers along front of arcade (supporting 2 open arches)
P_XS = (ARC_X0 + PIER_W / 2, (ARC_X0 + ARC_X1) / 2, ARC_X1 - PIER_W / 2)
for px in P_XS:
    h.block((px, ARC_Y0 + PIER_W / 2, 0), (PIER_W + .07, PIER_W + .07, .22), 'stone', 0, .94)
    h.block((px, ARC_Y0 + PIER_W / 2, .22), (PIER_W, PIER_W, GZ1 - .38), 'sand', 0, .96)
    h.block((px, ARC_Y0 + PIER_W / 2, GZ1 - .16), (PIER_W + .07, PIER_W + .07, .16), 'stone', 0, 1.05)

ARC_FRONT = Side((ARC_X0, ARC_Y0), (1, 0), ARC_X1 - ARC_X0, 0)
mid_u = (ARC_X1 - ARC_X0) / 2
open_stone_arch(ARC_FRONT, PIER_W, mid_u - PIER_W / 2, 1.18, GZ1, PIER_W)
open_stone_arch(ARC_FRONT, mid_u + PIER_W / 2, (ARC_X1 - ARC_X0) - PIER_W, 1.18, GZ1, PIER_W)

# Open right-side corner arch so light passes right through the arcade corner
ARC_RIGHT = Side((ARC_X1, ARC_Y0), (0, 1), ARC_Y1 - ARC_Y0, 0)
open_stone_arch(ARC_RIGHT, PIER_W, (ARC_Y1 - ARC_Y0), 1.18, GZ1, PIER_W)

# Inside the shaded arcade (GR[0]): grand double door behind Arch 1 + arched window behind Arch 2 + warm lanterns!
h.door(GR[0], .72, .84, 1.54, 'stone', True, True)
h.slab(GR[0], .705, .735, .02, 1.50, .032, .048, 'timber', .55)
arched_stone_window(GR[0], 1.76, .66, .48, .80)
warm_wall_lamp(GR[0], .22, 1.42)
warm_wall_lamp(GR[0], 1.24, 1.42)

# Ground-floor arched stone windows on all outer walls
for u in (.62, 1.60):
    arched_stone_window(GL[0], u, .68, .44, .74)
arched_stone_window(GL[1], .72, .68, .44, .74)
warm_wall_lamp(GL[1], .24, 1.42)
for u in (.75, 2.00, 3.25):
    arched_stone_window(GL[3], u, .68, .44, .74)
for u in (.58, 1.62):
    arched_stone_window(GL[2], u, .68, .44, .74)
for u in (.68, 1.76):
    arched_stone_window(GR[2], u, .68, .44, .74)
for u in (.50, 1.18):
    arched_stone_window(GR[1], u, .68, .42, .72)

# Carved wooden corbel brackets supporting the overhanging 2nd floor!
corbel_row(GL[0], (.22, .85, 1.38, 2.02), GZ1, .12)
corbel_row(GL[1], (.26, .82, 1.26), GZ1, .11)
corbel_row(ARC_FRONT, (.18, .66, 1.17, 1.68, 2.16), GZ1, .12)
corbel_row(ARC_RIGHT, (.18, .68), GZ1, .12)
corbel_row(GR[1], (.22, .82, 1.42), GZ1, .12)
corbel_row(GL[3], (.25, 1.15, 2.05, 2.95, 3.76), GZ1, .12)
corbel_row(GL[2], (.32, 1.12, 1.92), GZ1, .12)
corbel_row(GR[2], (.42, 1.20, 1.98), GZ1, .12)

# =============================================================================
# 2. OVERHANGING HALF-TIMBERED 2ND FLOOR (ชั้นบนโครงไม้ปูนครีมยื่น + กระบะดอกไม้ทุกหน้าต่าง)
# =============================================================================
UZ0, UZ1 = 1.98, 3.54

# Back-Right Main Upper Wing (along X) — no coplanar overlap with WL along X=-2.42!
WM = h.timber_box(-2.42, 2.40, -0.74, 2.08, UZ0, UZ1, .78, .44)
# Front-Left Cross Upper Wing (runs cleanly from Y = -2.17 to Y = -0.73 so zero wall overlap!)
WL = h.timber_box(-2.42, 0.04, -2.17, -0.73, UZ0, UZ1, .78, .44)

# Heavy timber floor fascia band hiding the overhang transition cleanly
for w in (WL[0], WL[1], WL[3], WM[0], WM[1], WM[2], WM[3]):
    h.slab(w, -.03, w.L + .03, -.04, .09, 0, .055, 'timber', .88)

# Upper-floor windows — EVERY WINDOW HAS A LUSH FLOWER BOX (กระบะดอกไม้ทุกหน้าต่าง)!
# Front-left wing front (WL[0])
for u in (.72, 1.74):
    wide_manor_window(WL[0], u, .52, .56, .68, True, False)
# Front-left wing courtyard inner wall (WL[1])
wide_manor_window(WL[1], .72, .52, .54, .68, True, False)
# Right wing front wall above 2-arch arcade (WM[0], exposed range u = 2.46..4.82)
for u in (3.08, 4.18):
    wide_manor_window(WM[0], u, .52, .58, .68, True, False)
# Right wing outer wall (WM[1])
for u in (.84, 1.98):
    wide_manor_window(WM[1], u, .52, .56, .68, True, False)
# Left long wall (WL[3] + WM[3])
wide_manor_window(WL[3], .72, .52, .52, .66, True, True)
for u in (.84, 1.98):
    wide_manor_window(WM[3], u, .52, .52, .66, True, True)
# Back long wall (WM[2])
for u in (.72, 1.84, 2.98, 4.10):
    wide_manor_window(WM[2], u, .52, .48, .66, True, True)

# Twin Town Hall crimson-and-gold civic banners mounted cleanly on the outer front arcade piers!
for bu in (.18, (ARC_X1 - ARC_X0) - .18):
    h.bar(ARC_FRONT.at(bu - .15, 1.84, .06), ARC_FRONT.at(bu + .15, 1.84, .06), .020, 'iron', .82, 5)
    h.bar(ARC_FRONT.at(bu, 1.84, 0), ARC_FRONT.at(bu, 1.84, .06), .016, 'iron', .82, 4)
    h.cloth(ARC_FRONT.at(bu - .13, 1.84, .065), ARC_FRONT.at(bu + .13, 1.84, .065), .92, 'cloth', .14, 1.06, ARC_FRONT.n + Z * .2, 4)
    h.cloth(ARC_FRONT.at(bu - .055, 1.56, .073), ARC_FRONT.at(bu + .055, 1.56, .073), .22, 'gold', 0, 1.18, ARC_FRONT.n + Z * .2, 2)

# =============================================================================
# 3. STEEP PURPLE L-SHAPED ROOFS, ATTIC WINDOWS, DORMERS & CHIMNEYS
# =============================================================================
MRIDGE = 6.32
LRIDGE = 6.12

h.gable(-2.42, 2.40, -0.74, 2.08, UZ1, MRIDGE, 'x', .26, .22, .06, 'roof', 'timber', (1, 1), 'timber')
h.gable(-2.42, 0.04, -2.17, 0.72, UZ1, LRIDGE, 'y', .24, .22, .05, 'roof', 'timber', (1, 0), 'timber')

# Attic gable windows with flower boxes on all 3 exposed gables!
# h.gables[0]=WM left (-X), h.gables[1]=WM right (+X), h.gables[2]=WL front (-Y)
h.window(h.gables[2], h.gables[2].L / 2, .36, .48, .64, False, True, False, 'timber')
h.window(h.gables[1], h.gables[1].L / 2, .36, .48, .64, False, True, False, 'timber')
h.window(h.gables[0], h.gables[0].L / 2, .36, .44, .60, False, True, False, 'timber')

# 2 iconic front valley dormers (exact G012 top-right placement) + 1 back dormer
h.dormer(1.18, -0.58, 0.45, 4.18, .66, .54, False)
side_dormer(-0.98, -0.05, -1.25, 4.18, .64, .52, 1)
h.dormer(0.62, 1.92, 0.90, 4.22, .64, .52, False)

# Twin-flue masonry chimney near front-left ridge + secondary back-right chimney
twin_chimney(-1.54, -0.62, 4.50, 6.72, 'y')
h.chimney(1.65, 1.32, 4.40, 6.56, .38, 'stone')

# Wrought-iron finials at all 3 gable peaks
iron_finial(-1.19, -2.35, LRIDGE + .02, .62)
iron_finial(2.58, 0.67, MRIDGE + .02, .65)
iron_finial(-2.60, 0.67, MRIDGE + .02, .62)

# =============================================================================
# 4. CIVIC BELL CUPOLA, TOWN CLOCK & FLAG (หอระฆังเล็ก + นาฬิกา + ธงศาลากลาง)
# =============================================================================
CX, CY = -0.82, 0.67
CZ0 = MRIDGE - .28
CUP_W = h.sides(CX - .44, CX + .44, CY - .44, CY + .44, CZ0)
for w in CUP_W:
    h.sheet(w, .58, 'sand', (.90, 1.0), 1)
    for u in (.04, w.L - .04):
        h.beam(w, (u, 0), (u, .58), .07, .025, 'timber')
# Town Hall civic clock on front, right, and left faces of cupola base!
clock_face(CUP_W[0], .44, .32, .22)
clock_face(CUP_W[1], .44, .32, .22)
clock_face(CUP_W[3], .44, .32, .22)

h.block((CX, CY, CZ0 + .58), (.98, .98, .09), 'stone', 0, 1.04)
for dx in (-.33, .33):
    for dy in (-.33, .33):
        h.bar((CX + dx, CY + dy, CZ0 + .64), (CX + dx, CY + dy, CZ0 + 1.36), .048, 'timber', .92)
h.bar((CX - .33, CY, CZ0 + 1.26), (CX + .33, CY, CZ0 + 1.26), .036, 'timber', .85)
# Gleaming golden Town Hall bell visible inside cupola
h.limb([(CX, CY, CZ0 + .82), (CX, CY, CZ0 + .92), (CX, CY, CZ0 + 1.12), (CX, CY, CZ0 + 1.22)],
       [.22, .18, .15, .09], 'gold', 10, 1.18)
h.solid((CX, CY, CZ0 + .80), .046, 'iron', lambda d: .75)
h.block((CX, CY, CZ0 + 1.34), (.94, .94, .08), 'timber', 0, .90)
h.spire(CX, CY, .44, CZ0 + 1.42, CZ0 + 2.48, 4, .12, 'roof', math.pi / 4, .12)
# Flowing crimson-and-gold Town Hall civic pennant flag!
h.cloth((CX, CY, CZ0 + 2.80), (CX + .62, CY - .08, CZ0 + 2.75), .28, 'cloth', .12, 1.14, (0, -1, .2), 4)
h.cloth((CX + .02, CY - .008, CZ0 + 2.70), (CX + .46, CY - .06, CZ0 + 2.67), .07, 'gold', 0, 1.22, (0, -1, .2), 3)

# =============================================================================
# 5. STORYTELLING PROPS & GREENERY (กระบะหินดอกไม้ ม้านั่งไม้ เถาวัลย์ พุ่มไม้)
# =============================================================================
# Long carved stone planter box in front of left wing (signature G012 top-right detail!)
h.block((-1.18, -2.28, 0), (1.88, .38, .30), 'stone', 0, .96)
h.block((-1.18, -2.28, .30), (1.96, .44, .06), 'sand', 0, 1.05)
h.block((-1.18, -2.28, .34), (1.76, .30, .03), 'door', 0, .58)
for i in range(44):
    px = R.uniform(-2.02, -.34)
    py = R.uniform(-2.42, -2.14)
    pz = R.uniform(.36, .56)
    col = R.choice(['leaf', 'leaf', 'leaf', 'bloom', 'plaster', 'gold'])
    h.dab((px, py, pz), (R.uniform(-.3, .3), -.6, .8), R.uniform(.055, .085), .055, col, R.uniform(.78, 1.08), Vector((0, -.4, 1)), None, 6, .25)

# Carved oak civic bench tucked against inner L-courtyard wall (G012 top-right!)
h.block((.16, -1.30, .24), (.32, .86, .06), 'plank', 0, .95)
for by in (-1.62, -.98):
    h.block((.16, by, 0), (.28, .08, .24), 'timber', 0, .86)

# Climbing ivy on outer stone corners & back facade
h.ivy(GL[3], .35, 2.20, .35, 4, .070)
h.ivy(GL[2], .60, 2.15, .42, 4, .070)
h.ivy(GR[2], 1.75, 2.15, .42, 4, .070)
h.ivy(GR[1], 1.32, 2.15, .30, 3, .070)

# Lush garden shrubs framing the outer corners (G012 top-right greenery)
for sx, sy, sr, bl, col in (
    (-2.52, -1.78, .26, 14, 'bloom'),
    (-2.55,  1.82, .28, 14, 'plaster'),
    ( 2.52,  1.45, .26, 14, 'bloom'),
):
    h.shrub(sx, sy, sr, bl, col)

h.done()
