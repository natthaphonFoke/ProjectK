# --- h_castle (5 x 5): ปราสาทเจ้าเมืองสไตล์นิทานแฟนตาซี (อัปเกรดระดับ Grand Citadel — 10x10 หน่วย)
# รูปทรงใหญ่ 4 ก้อน:
#   1) กำแพงเมืองหินครีมอบอุ่นรอบด้านพร้อมใบเสมา + หอคอยมุมกลม 4 ต้นหลังคากรวยสีน้ำเงินไพลินยอดทองและธงปลิว (ROOF='465a7e')
#   2) ซุ้มประตูใหญ่หอคอยคู่ด้านหน้า (-Y) พร้อมตะแกรงเหล็กประตูชัก ตราโล่-มงกุฎทอง กระถางไฟศักดิ์สิทธิ์คู่ และสะพานหินทางเข้า
#   3) มหาปราสาทกลาง (Royal Keep) สูงสง่าหลายชั้นมีหอคอยยื่นแขวนมุม 4 ต้น (Bartizan turrets) + หอคอยยอดแหลมราชวงศ์สูงถึง ~12.2
#   4) ปีกโถงจัดเลี้ยง (ซ้าย) + ปีกเรือนพำนักครึ่งไม้พร้อมปล่องไฟ (ขวา) + ลานในปราสาทมีบ่อน้ำหลังคาจั่ว อนุสาวรีย์กลางลาน ลังเสบียง และเถาไอวี่
# สัดส่วน: อยู่ใน -4.95..+4.95 (ที่ดิน 5x5 ±5.15), สูง ~12.25 (< 13.0), สามเหลี่ยม < 50,000

ROOF = '465a7e'
SHUTTER = 'c8a44e'

h = House('h_castle')

# =============================================================================
# HELPERS
# =============================================================================
def cone_roof(x, y, r, z0, z1, n=12):
    h.spire(x, y, r, z0, z1, n, .16, 'roof', 0)
    h.limb([(x, y, z1 - .06), (x, y, z1 + .34)], [.042, .010], 'gold', 6, 1.24)
    h.solid((x, y, z1 + .36), .058, 'gold', lambda d: 1.30)

def corner_tower(x, y, r, top, roof_top, n=10, flag=True, color='sand'):
    W = tower(h, x, y, r, 0, top, n, color, 3)
    band(h, x, y, r, 0.0, .34, .13, n, 'stone')
    band(h, x, y, r, top * .50, .12, .07, n, 'stone')
    band(h, x, y, r, top - .04, .18, .17, n, 'stone')
    band(h, x, y, r + .06, top + .12, .07, .05, n, 'gold')
    teeth(h, x, y, r + .11, top + .16, n, .26, .17, .26, 'stone')
    U = tower(h, x, y, r * .76, top, top + .72, n, color, 2)
    if r > .68:
        for k in range(0, n, 2):
            h.window(U[k], U[k].L / 2, .18, .20, .38, False, False, False, 'stone')
    cone_roof(x, y, r * .84, top + .70, roof_top, n)
    for k in (n * 3 // 4 - 2, n * 3 // 4, n * 3 // 4 + 2, 1):
        h.slit(W[k % n], W[k % n].L / 2, top * .60, .13, .46, 'stone')
    if flag:
        flagpole(h, x, y, roof_top + .34, .92, 'cloth', .72)

def bartizan(x, y, z_bot, z_top, roof_top, r=.48, n=8):
    """Cantilevered fairy-tale corner turret projecting from upper keep."""
    h.limb([(x, y, z_bot - .85), (x, y, z_bot + .04)], [.10, r + .04], 'stone', n, .88)
    band(h, x, y, r, z_bot, .12, .07, n, 'stone')
    W = tower(h, x, y, r, z_bot + .06, z_top, n, 'plaster', 2)
    band(h, x, y, r, z_top - .06, .14, .10, n, 'gold')
    for k in range(0, n, 2):
        h.slit(W[k], W[k].L / 2, (z_top - z_bot) * .45, .10, .34, 'stone')
    cone_roof(x, y, r + .06, z_top + .06, roof_top, n)

def castle_brazier(x, y):
    h.block((x, y, 0), (.48, .48, .14), 'stone', 0, .96)
    h.block((x, y, .14), (.36, .36, .58), 'sand', 0, 1.00)
    h.limb([(x, y, .72), (x, y, .90), (x, y, 1.04)], [.15, .24, .28], 'iron', 8, .82)
    h.solid((x, y, 1.12), (.17, .17, .24), 'gold', lambda d: 1.48)
    h.solid((x, y, 1.24), (.11, .11, .26), 'cloth', lambda d: 1.44)

def royal_crest(w, u, v):
    """Golden royal heraldic shield & crown emblem mounted above the gatehouse."""
    pts = [w.at(u - .34, v + .34, .12), w.at(u + .34, v + .34, .12),
           w.at(u + .29, v - .04, .12), w.at(u, v - .40, .12),
           w.at(u - .29, v - .04, .12)]
    h.face(pts, 'gold', 1.28, w.n)
    inner = [w.at(u - .25, v + .25, .14), w.at(u + .25, v + .25, .14),
             w.at(u + .21, v - .02, .14), w.at(u, v - .30, .14),
             w.at(u - .21, v - .02, .14)]
    h.face(inner, 'roof', 1.15, w.n)
    # Golden crown sitting atop the shield
    h.quad([w.at(u - .24, v + .38, .13), w.at(u + .24, v + .38, .13),
            w.at(u + .28, v + .58, .13), w.at(u - .28, v + .58, .13)], 'gold', 1.30, w.n)
    for sx in (-.22, 0, .22):
        h.solid(w.at(u + sx, v + .60, .14), .055, 'gold', lambda d: 1.34)
    # Crossed golden sword & scepter behind shield
    for sd in (-1, 1):
        h.bar(w.at(u - sd * .42, v - .34, .09), w.at(u + sd * .44, v + .44, .09), .028, 'gold', 1.24, 4)

# =============================================================================
# 1. OUTER CURTAIN WALL & 4 ROYAL CORNER TOWERS (กำแพงใบเสมา + หอคอยมุม 4 ต้น)
# =============================================================================
X = 3.92
wall = [
    Side((-X, -X), (1, 0), 2 * X, 0),
    Side((X, -X), (0, 1), 2 * X, 0),
    Side((X, X), (-1, 0), 2 * X, 0),
    Side((-X, X), (0, -1), 2 * X, 0),
]
for i, w in enumerate(wall):
    h.sheet(w, 2.28, 'sand', (.72, .96))
    h.stones(w, 2.28, 'sand', 2)
    h.slab(w, 0, w.L, 0, .32, 0, .13, 'stone', .95)
    h.slab(w, 0, w.L, 2.08, 2.22, 0, .09, 'stone', 1.02)
    rampart(h, w, 2.28, 'sand', .42, .34)
    inner = Side(w.at(w.L, 0, -.38).xy, -w.d.xy, w.L, 0)
    h.sheet(inner, 2.28, 'sand', (.64, .86), 2)
    # Stone wall-walk paving along top of curtain wall
    h.quad([w.at(0, 2.26, 0), w.at(w.L, 2.26, 0), w.at(w.L, 2.26, -.38), w.at(0, 2.26, -.38)], 'stone', .94, Z)
    if i:
        for k in (1, 2, 4, 5):
            h.slit(w, w.L * k / 6, 1.05, .14, .46, 'stone')
        # Decorative hanging royal banners along side & back outer walls
        h.banner(w, w.L * .50, 2.06, .48, 1.05, 'cloth')

# 4 Corner Towers (front pair slightly lower than rear pair for dramatic stepped skyline!)
for sx in (-X, X):
    corner_tower(sx, -X, .84, 3.35, 5.75, 10, True)
    corner_tower(sx,  X, .90, 3.95, 6.65, 10, True)

# =============================================================================
# 2. GRAND TWIN-TOWERED GATEHOUSE & PORTCULLIS (ซุ้มประตูหอคอยคู่หน้าปราสาท)
# =============================================================================
for sx in (-1.18, 1.18):
    corner_tower(sx, -X - .10, .62, 3.25, 5.35, 10, False)

G = h.stone_box(-.92, .92, -X - .38, -X + .74, 0, 3.25, 'sand', 4, 'stone')
for w in G:
    h.slab(w, -.06, w.L + .06, 3.08, 3.24, 0, .10, 'stone', 1.04)
    rampart(h, w, 3.25, 'stone', .42, .34)
g = G[0]
# Arched portal with dark recessed gatehouse throat + raised iron portcullis grate!
h.door(g, .92, 1.24, 1.88, 'stone', False, True, 'timber')
for u in (.48, .66, .84, 1.00, 1.18, 1.36):
    h.bar(g.at(u, .0, .08), g.at(u, 1.72, .08), .020, 'iron', .82, 4)
for v in (.38, .80, 1.22, 1.60):
    h.bar(g.at(.34, v, .085), g.at(1.50, v, .085), .018, 'iron', .82, 4)
royal_crest(g, .92, 2.48)
for bu in (.22, 1.62):
    h.banner(g, bu, 2.95, .36, .95, 'cloth')
    h.lamp(g, bu, 1.78)
# Stepped royal stone approach bridge + flanking flaming braziers!
h.block((0, -X - .68, 0), (1.88, .70, .12), 'stone', 0, .98)
h.block((0, -X - .62, .12), (1.62, .56, .06), 'sand', 0, 1.04)
castle_brazier(-1.72, -X - .68)
castle_brazier( 1.72, -X - .68)

# =============================================================================
# 3. COURTYARD: ROYAL PAVING, PAVILION WELL, MONUMENT & PROPS (ลานในปราสาท)
# =============================================================================
h.block((0, -1.55, 0), (6.95, 4.45, .05), 'sand', 0, .95)
disc(h, 0, -1.72, .06, 1.48, 'stone', 1.00, 20)
disc(h, 0, -1.72, .07, 1.05, 'sand', 1.04, 18)
# Central Courtyard Golden Royal Heraldic Obelisk / Fountain Centerpiece
h.block((0, -1.72, .07), (.76, .76, .22), 'stone', math.pi / 4, .98)
h.block((0, -1.72, .29), (.54, .54, .56), 'plaster', 0, 1.02)
h.block((0, -1.72, .85), (.62, .62, .09), 'gold', 0, 1.20)
h.limb([(0, -1.72, .94), (0, -1.72, 1.72)], [.18, .06], 'plaster', 8, 1.05)
h.solid((0, -1.72, 1.82), (.12, .12, .16), 'gold', lambda d: 1.30)

# Covered castle stone well (courtyard left)
tower(h, -2.55, -2.15, .36, 0, .52, 10, 'stone', 5)
band(h, -2.55, -2.15, .36, .52, .08, .06, 10, 'sand')
for sd in (-1, 1):
    h.bar((-2.55 + sd * .32, -2.15, .48), (-2.55 + sd * .32, -2.15, 1.36), .038, 'timber', .90, 5)
h.gable(-2.96, -2.14, -2.44, -1.86, 1.36, 1.78, 'x', .12, .08, .02, 'roof', 'plank')

# Supply barrels, crates & blooming rose bushes in courtyard corners
h.barrel(2.75, -2.75, .21, .48)
h.barrel(3.15, -2.52, .20, .46)
crate(h, 2.48, -2.22, 0, .44, .28)
crate(h, 3.02, -1.92, 0, .48, -.18)
for sx, sy in ((-3.08, -3.05), (3.08, -3.12), (-3.15, -.65), (3.15, -.55)):
    h.shrub(sx, sy, .36, 12, R.choice(['bloom', 'gold']))

# =============================================================================
# 4. GREAT BANQUET HALL WING (LEFT) & ROYAL RESIDENCE WING (RIGHT)
# =============================================================================
# Left Great Banquet Hall (tall arched windows, gilded gable rose, steep blue roof)
H1 = h.stone_box(-3.45, -1.42, -.15, 3.35, 0, 2.95, 'sand', 4, 'stone')
h.gable(-3.45, -1.42, -.15, 3.35, 2.95, 4.95, 'y', .26, .22, .07, 'roof', 'sand')
for u in (.58, 1.45):
    h.window(H1[0], u, 1.08, .40, 1.12, False, False, False, 'stone')
h.window(h.gables[-2], 1.02, .42, .42, .72, False, False, False, 'stone')
for u in (.75, 1.75, 2.75):
    h.window(H1[3], u, 1.42, .38, .96, False, False, False, 'stone')
h.chimney(-3.18, 2.75, 3.55, 5.75, .42, 'stone')

# Right Royal Living Wing (stone ground + half-timbered royal gallery upper floor!)
H2 = h.stone_box(1.42, 3.45, .10, 3.35, 0, 2.45, 'sand', 4, 'stone')
W2 = h.timber_box(1.34, 3.53, .02, 3.43, 2.45, 3.65, .78, .40)
h.gable(1.34, 3.53, .02, 3.43, 3.65, 5.45, 'y', .26, .22, .07, 'roof', 'timber')
h.door(H2[0], .62, .72, 1.42, 'stone', True, True)
h.window(H2[0], 1.48, .85, .40, .78, False, False, False, 'stone')
for u in (.58, 1.60):
    h.window(W2[0], u, .24, .36, .58, True, True)
h.window(h.gables[-2], 1.10, .38, .36, .56, False, True)
for u in (.65, 1.65, 2.65):
    h.window(W2[1], u, .24, .36, .58, True, True)
h.chimney(3.15, 2.68, 4.10, 6.15, .44, 'stone')

# =============================================================================
# 5. SOARING CENTRAL ROYAL KEEP, 4 BARTIZANS & CROWN SPIRE TOWER (Z -> 12.2)
# =============================================================================
K = h.stone_box(-1.68, 1.68, .42, 3.48, 0, 5.75, 'sand', 3, 'stone')
for w in K:
    h.slab(w, -.12, w.L + .12, 0, .40, 0, .15, 'stone', .95)
    h.slab(w, -.07, w.L + .07, 2.75, 2.92, 0, .10, 'stone', 1.03)
    h.slab(w, -.09, w.L + .09, 5.56, 5.76, 0, .17, 'stone', 1.06)
    rampart(h, w, 5.76, 'sand', .48, .40)

fk = K[0]
# Royal Keep grand arched entrance, stepped landing, tall arched palace windows & twin crimson banners!
h.door(fk, 1.68, 1.14, 1.92, 'stone', False, True)
h.block((0, .12, 0), (2.25, .86, .12), 'stone', 0, .98)
h.block((0, .24, .12), (1.88, .58, .12), 'sand', 0, 1.04)
for u in (.48, 2.88):
    h.window(fk, u, 1.15, .38, 1.00, False, False, False, 'stone')
for u in (.58, 1.68, 2.78):
    h.window(fk, u, 3.45, .46, 1.24, False, False, False, 'stone')
for k in (1, 2, 3):
    for u in (.80, 2.25):
        h.window(K[k], u, 3.45, .42, 1.08, False, False, False, 'stone')
for bu in (1.12, 2.24):
    h.banner(fk, bu, 3.25, .44, 1.48, 'cloth')

# Upper Royal Palace Chamber sitting atop the main keep!
U = h.stone_box(-1.12, 1.12, .92, 2.98, 5.76, 7.25, 'plaster', 3, 'sand')
for u in (.52, 1.12, 1.72):
    h.window(U[0], u, .38, .36, .76, False, True, False, 'stone')
for k in (1, 2, 3):
    h.window(U[k], U[k].L / 2, .38, .36, .76, False, False, False, 'stone')
h.gable(-1.12, 1.12, .92, 2.98, 7.25, 9.15, 'x', .26, .20, .06, 'roof', 'sand')
h.dormer(0, 1.02, 1.95, 7.52, .62, .56)
# Golden roof ridge crest ornaments on top of the Upper Royal Palace!
h.bar((-1.15, 1.95, 9.18), (1.15, 1.95, 9.18), .045, 'gold', 1.24, 5)
flagpole(h, -1.06, 1.95, 9.15, .82, 'cloth', .62)

# 3 Fairy-tale Cantilevered Bartizan Corner Turrets projecting from the upper Keep corners!
for bx, by, top, rtop in ((-1.72, .42, 6.45, 8.75), (1.72, .42, 6.45, 8.75), (-1.72, 3.48, 6.25, 8.45)):
    bartizan(bx, by, 3.10, top, rtop, .48, 8)

# Soaring Great Royal Bell & Spire Tower at Rear-Right corner (Z -> 11.55 + flag -> 12.45 < 13.0!)
ST_X, ST_Y = 1.56, 3.24
ST = tower(h, ST_X, ST_Y, .72, 0, 8.35, 10, 'sand', 3)
band(h, ST_X, ST_Y, .72, 4.10, .14, .08, 10, 'stone')
band(h, ST_X, ST_Y, .72, 8.20, .20, .20, 10, 'stone')
band(h, ST_X, ST_Y, .78, 8.36, .08, .06, 10, 'gold')
teeth(h, ST_X, ST_Y, .84, 8.42, 10, .24, .16, .26, 'stone')
for k in range(0, 10, 2):
    h.window(ST[k], ST[k].L / 2, 7.05, .18, .66, False, False, False, 'stone')
tower(h, ST_X, ST_Y, .54, 8.35, 9.05, 10, 'plaster', 2)
cone_roof(ST_X, ST_Y, .60, 9.02, 11.20, 10)
flagpole(h, ST_X, ST_Y, 11.56, .88, 'cloth', .72)

# Lush storybook climbing ivy & rose shrubs framing the limestone castle walls!
h.ivy(wall[0], 1.65, 2.0, .75, 8)
h.ivy(wall[0], 6.50, 2.0, .55, 7)
h.ivy(wall[1], 2.50, 2.1, 1.25, 10)
h.ivy(wall[3], 5.10, 2.1, 1.35, 10)
h.ivy(wall[2], 3.90, 2.1, 1.50, 10)
h.ivy(K[3], 1.10, 4.6, .65, 9)
for sx, sy, c2 in ((-2.35, -4.55, 'bloom'), (2.35, -4.55, 'gold'), (-3.05, -4.50, 'plaster'), (3.05, -4.50, 'bloom')):
    h.shrub(sx, sy, .30, 14, c2)

h.done()
