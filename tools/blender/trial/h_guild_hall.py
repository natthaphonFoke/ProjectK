# --- h_guild_hall (3 x 3): กิลด์นักผจญภัย (ตามแบบ G017 บนซ้าย)
# รูปทรงใหญ่ 3 ก้อน:
#   1) โถงกิลด์ทิวดอร์กว้าง 2 ชั้น (ชั้นล่างหิน ชั้นบนโครงไม้ปูนครีมยื่น หลังคาจั่วแดงเบอร์กันดีหม่นชัน + หน้าต่างหลังคาคู่ + ปล่องหิน)
#   2) มุขจั่วหน้าตรงกลางยื่นออกมาพร้อมตรากิลด์ทองขนาดใหญ่ (โล่+ดาบไขว้+ปีกทอง) เหนือประตูคู่โค้งและธงกิลด์แขวนคู่
#   3) ซุ้มกระดานประกาศเควสต์มีหลังคาไม้ด้านหน้าซ้าย + ลังถังเสบียงนักผจญภัยและเสาโคมไฟด้านหน้าขวา
# สัดส่วนผนังต่อหลังคา: ชั้นล่างหิน 1.96, ชั้นบนโครงไม้ 1.54 (รวม 3.50), หลังคาแดงเบอร์กันดีถึง 5.95, ปล่องถึง 6.55
# จุดเด่นที่จำได้จากไกล: หลังคาแดงเบอร์กันดีกว้าง + จั่วหน้าพร้อมตรากิลด์ดาบไขว้ปีกทองใหญ่ + ธงคู่แดง-ทอง + กระดานเควสต์มีหลังคา
# ของเล็กเล่าเรื่อง: กระดานเควสต์ติดใบภารกิจ, โคมไฟอุ่นหน้ากิลด์, กระบะดอกไม้, เสาผูกม้า/เสาโคม, ถังและลังเสบียง, เถาวัลย์

ROOF = '8e433c'
SHUTTER = '4f687a'

h = House('h_guild_hall')

# =============================================================================
# HELPERS
# =============================================================================
def warm_lamp(w, u, v):
    h.bar(w.at(u, v, 0), w.at(u, v, .20), .016, 'iron', .85, 4)
    c = w.at(u, v - .10, .20)
    h.block(c - Z * .06, (.10, .10, .13), 'gold', 0, 1.46)
    h.solid(c + Z * .01, (.045, .045, .055), 'cloth', lambda d: 1.42)
    h.block(c + Z * .07, (.14, .14, .03), 'iron', 0, .82)

def arched_win(w, u, v, width=.44, height=.72):
    hw = width / 2
    vs = v + height - hw
    n = 6
    ring = [(math.cos(math.pi * i / n), math.sin(math.pi * i / n)) for i in range(n + 1)]
    a = w.at
    h.slab(w, u - hw - .09, u + hw + .09, v - .08, v, 0, .09, 'stone', 1.04)
    h.slab(w, u - hw - .07, u - hw, v, vs, 0, .05, 'stone', .95)
    h.slab(w, u + hw, u + hw + .07, v, vs, 0, .05, 'stone', .95)
    for (c0, s0), (c1, s1) in zip(ring, ring[1:]):
        h.quad([a(u + c0 * hw, vs + s0 * hw, .05), a(u + c1 * hw, vs + s1 * hw, .05),
                a(u + c1 * (hw + .07), vs + s1 * (hw + .07), .05),
                a(u + c0 * (hw + .07), vs + s0 * (hw + .07), .05)], 'stone', R.uniform(.92, 1.05), w.n)
    poly = [a(u - hw, v, .032), a(u + hw, v, .032)] + [a(u + c * hw, vs + s * hw, .032) for c, s in ring]
    h.face(poly, 'glass', .92, w.n, R.random())
    h.slab(w, u - .015, u + .015, v, v + height - .02, .035, .050, 'plaster', .92)
    h.slab(w, u - hw, u + hw, v + height * .46 - .014, v + height * .46 + .014, .035, .050, 'plaster', .92)

def guild_emblem(w, u, v):
    """Grand Golden Adventurer's Guild Crest: Crossed Swords + Golden Wings + Shield!"""
    # Sweeping golden wings flanking both sides of the shield
    for sd in (-1, 1):
        for k, (dy, dx, ln) in enumerate(((+.24, .18, .54), (+.06, .16, .46), (-.10, .14, .34))):
            p0 = w.at(u + sd * dx, v + dy, .075)
            p1 = w.at(u + sd * (dx + ln), v + dy + .16 - .06 * k, .095)
            p2 = w.at(u + sd * (dx + ln * .86), v + dy - .02 - .05 * k, .090)
            p3 = w.at(u + sd * dx, v + dy - .12, .075)
            h.quad([p0, p1, p2, p3] if sd > 0 else [p1, p0, p3, p2], 'gold', 1.24 - .06 * k, w.n)
    # Crossed broadswords behind shield
    for sd in (-1, 1):
        h.bar(w.at(u - sd * .42, v - .36, .08), w.at(u + sd * .44, v + .46, .08), .030, 'iron', 1.08, 5)
        h.bar(w.at(u + sd * .32, v + .36, .09), w.at(u + sd * .48, v + .22, .09), .024, 'gold', 1.24, 4)
        h.solid(w.at(u + sd * .46, v + .48, .09), .036, 'gold', lambda d: 1.28)
    # Large golden shield in front
    pts = [w.at(u - .30, v + .30, .12), w.at(u + .30, v + .30, .12),
           w.at(u + .26, v - .04, .12), w.at(u, v - .36, .12),
           w.at(u - .26, v - .04, .12)]
    h.face(pts, 'gold', 1.26, w.n)
    for p0, p1 in zip(pts, pts[1:] + [pts[0]]):
        h.bar(p0, p1, .026, 'timber', .82, 4)
    inner = [w.at(u - .22, v + .22, .135), w.at(u + .22, v + .22, .135),
             w.at(u + .19, v - .03, .135), w.at(u, v - .27, .135),
             w.at(u - .19, v - .03, .135)]
    h.face(inner, 'roof', 1.15, w.n)
    # Center golden star-sword insignia
    h.bar(w.at(u, v - .18, .15), w.at(u, v + .16, .15), .022, 'gold', 1.32, 4)
    h.bar(w.at(u - .11, v + .04, .15), w.at(u + .11, v + .04, .15), .020, 'gold', 1.32, 4)

# =============================================================================
# 1. BROAD TUDOR GUILD HALL (โถงกิลด์ 2 ชั้นกว้าง)
# =============================================================================
GZ1 = 1.96
UZ0, UZ1 = 1.96, 3.50
MRIDGE = 5.95

# Ground stone hall
B = h.stone_box(-2.45, 2.45, -1.20, 1.55, 0, GZ1, 'sand', 4, 'stone')
for w in B:
    h.slab(w, -.04, w.L + .04, -.02, .26, 0, .055, 'stone', .90)

# Overhanging half-timbered 2nd floor
W = h.timber_box(-2.56, 2.56, -1.32, 1.66, UZ0, UZ1, .84, .46)
for w in W:
    h.slab(w, -.03, w.L + .03, -.04, .08, 0, .055, 'timber', .88)
# Corbel brackets under overhang
for u in (.28, 1.15, 2.00, 2.90, 3.75, 4.62):
    h.bar(B[0].at(u, GZ1 - .32, .02), B[0].at(u, GZ1 - .02, .14), .036, 'timber', .85, 4)
    h.bar(B[2].at(u, GZ1 - .32, .02), B[2].at(u, GZ1 - .02, .14), .036, 'timber', .85, 4)

# Steep crimson-burgundy main roof (along X)
h.gable(-2.56, 2.56, -1.32, 1.66, UZ1, MRIDGE, 'x', .26, .22, .06, 'roof', 'timber', (1, 1), 'timber')

# =============================================================================
# 2. PROJECTING FRONT ENTRANCE GABLE & GRAND GUILD CREST (มุขหน้ากิลด์ + ตราใหญ่)
# =============================================================================
PX0, PX1 = -0.98, 0.98
PY0, PY1 = -1.68, -1.16
# Ground entrance projection + upper timber projection + steep front cross-gable
PG = h.stone_box(PX0, PX1, PY0, PY1, 0, GZ1, 'sand', 3, 'stone')
PW = h.timber_box(PX0 - .08, PX1 + .08, PY0 - .10, -1.28, UZ0, UZ1, .72, .45)
h.gable(PX0 - .08, PX1 + .08, PY0 - .10, 0.16, UZ1, MRIDGE - .22, 'y', .20, .18, .04, 'roof', 'timber', (1, 0), 'timber')

# Grand arched double Guild Hall doors + 2 wide stone steps + twin warm lanterns
h.door(PG[0], PG[0].L / 2, 1.02, 1.56, 'stone', False, True)
h.slab(PG[0], PG[0].L / 2 - .016, PG[0].L / 2 + .016, .02, 1.52, .034, .048, 'timber', .55)
for i in range(2):
    sy0 = PY0 - .22 * (i + 1)
    h.block((0, (PY0 + sy0) / 2, 0), (1.42 + .18 * i, .22 * (i + 1) + .04, .20 - .08 * i), 'stone', 0, 1.03 - .03 * i)
warm_lamp(PG[0], .26, 1.44)
warm_lamp(PG[0], PG[0].L - .26, 1.44)

# Giant Golden Guild Emblem centered proudly on front projection upper timber facade!
guild_emblem(PW[0], PW[0].L / 2, .82)
# Twin Crimson-and-Gold Guild Banners hanging cleanly from PW[0] flanking the doorway!
for bu in (.22, PW[0].L - .22):
    h.bar(PW[0].at(bu - .17, .12, .08), PW[0].at(bu + .17, .12, .08), .020, 'iron', .84, 5)
    h.cloth(PW[0].at(bu - .15, .12, .09), PW[0].at(bu + .15, .12, .09), 1.05, 'cloth', .16, 1.08, PW[0].n + Z * .2, 4)
    h.cloth(PW[0].at(bu - .06, -.16, .098), PW[0].at(bu + .06, -.16, .098), .26, 'gold', 0, 1.22, PW[0].n + Z * .2, 2)

# Dormers flanking the front cross-gable + back dormer + stone hearth chimney
h.dormer(-1.82, -1.16, -0.18, 4.02, .62, .50, False)
h.dormer( 1.82, -1.16, -0.18, 4.02, .62, .50, False)
h.dormer( 0.00,  1.50,  0.50, 4.06, .66, .52, False)
h.chimney(-1.72, 0.96, 4.20, 6.48, .44, 'stone')

# Ground & upper windows all around (no bare walls!)
for u in (.58, 4.32):
    arched_win(B[0], u, .66, .44, .70)
for u in (.72, 1.82):
    arched_win(B[1], u, .66, .44, .70)
    arched_win(B[3], u, .66, .44, .70)
for u in (.85, 2.00, 3.15, 4.15):
    arched_win(B[2], u, .66, .44, .70)

for u in (.58, 1.24, 3.88, 4.54):
    h.window(W[0], u, .50, .44, .64, False, True)
for u in (.84, 2.12):
    h.window(W[1], u, .50, .46, .64, True, True)
    h.window(W[3], u, .50, .46, .64, True, True)
for u in (.82, 1.98, 3.14, 4.30):
    h.window(W[2], u, .50, .46, .64, True, True)
for g in (h.gables[0], h.gables[1]):
    h.window(g, g.L / 2, .34, .44, .58, False, True)

# =============================================================================
# 3. COVERED QUEST BULLETIN BOARD PAVILION (ซุ้มกระดานประกาศเควสต์ด้านหน้าซ้าย)
# =============================================================================
QX, QY = -1.78, -1.84
for dx in (-.58, .58):
    h.bar((QX + dx, QY, 0), (QX + dx, QY, 1.38), .046, 'timber', .88, 5)
h.block((QX, QY, .34), (1.16, .08, .86), 'plank', 0, .92)
h.gable(QX - .64, QX + .64, QY - .14, QY + .18, 1.30, 1.56, 'x', .12, .10, 0, 'roof', 'plank', (1, 1), 'timber')
for px, pz, pw, ph, col in (
    (-.40, .88, .20, .24, 'plaster'), (-.14, .90, .22, .22, 'sand'), (.14, .86, .20, .26, 'plaster'),
    (.40, .90, .18, .22, 'gold'),    (-.28, .54, .22, .22, 'plaster'), (.16, .52, .24, .22, 'sand'),
):
    h.block((QX + px, QY - .052, pz), (pw, .020, ph), col, 0, 1.12)
h.bar((QX + .58, QY, 1.24), (QX + .76, QY - .08, 1.24), .016, 'iron', .85, 4)
h.block((QX + .76, QY - .08, 1.08), (.09, .09, .12), 'gold', 0, 1.46)

# =============================================================================
# 4. EXPEDITION SUPPLIES, HITCHING RAIL & GREENERY (เสบียงนักผจญภัย + เสาโคม)
# =============================================================================
# Wooden hitching rail & warm street lantern on front-right
h.bar((1.35, -1.96, 0), (1.35, -1.96, .76), .040, 'timber', .88, 5)
h.bar((2.15, -1.96, 0), (2.15, -1.96, .76), .040, 'timber', .88, 5)
h.bar((1.32, -1.96, .66), (2.18, -1.96, .66), .032, 'timber', .92, 5)
h.bar((2.38, -1.88, 0), (2.38, -1.88, 1.66), .036, 'timber', .88, 5)
h.bar((2.38, -1.88, 1.56), (2.12, -1.88, 1.56), .020, 'iron', .84, 4)
h.block((2.14, -1.88, 1.38), (.11, .11, .14), 'gold', 0, 1.46)
h.block((2.14, -1.88, 1.52), (.15, .15, .035), 'iron', 0, .82)

# Expedition barrels & crates stacked neatly on left side
crate(h, -2.72, -0.55, 0, .44, .08)
crate(h, -2.72, -0.55, .44, .32, -.18)
h.barrel(-2.72, -1.10, .20, .46)
h.barrel(-2.55,  0.10, .19, .44)

# Flower planters & climbing ivy
h.block((1.55, -1.46, 0), (.64, .32, .26), 'plank', 0, .92)
for i in range(18):
    p = Vector((1.55 + R.uniform(-.26, .26), -1.46 + R.uniform(-.11, .11), R.uniform(.26, .44)))
    h.dab(p, Vector((0, -.4, 1)).normalized(), .056, .046, R.choice(['leaf', 'leaf', 'bloom', 'gold']), R.uniform(.78, 1.1), Z, None, 6, .25)

h.ivy(B[3], .35, 2.25, .36, 4, .070)
h.ivy(B[2], 1.10, 2.25, .48, 4, .070)
h.ivy(B[2], 3.70, 2.25, .48, 4, .070)
h.shrub(-2.68, 1.35, .24, 12, 'bloom')
h.shrub( 2.68, 1.35, .24, 12, 'gold')

h.done()
