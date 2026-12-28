# --- h_theater (3 x 3): โรงละครและเวทีนักกวีสไตล์ยุคกลางแฟนตาซี (ตามแบบ G017 ล่างขวา)
# รูปทรงใหญ่ 3 ก้อน:
#   1) อาคารโรงละครทรงโค้งสิบเหลี่ยมเปิดลานวงกลมตรงกลาง (แบบ Globe Theater) ชั้นล่างหินทราย ชั้นบนระเบียงซุ้มโค้งไม้เปิดโปร่งพร้อมกระบะดอกไม้ หลังคาวงแหวนสีกุหลาบม่วงหม่น (ROOF='9a4a5e')
#   2) มุขเวทีด้านหน้ายื่นออกมาพร้อมซุ้มม่านกำมะหยี่สีแดงเข้ม ระเบียงเวที โคมไฟส่องเวทีสีทอง และหน้าจั่วโค้งประดับพิณทองขนาดใหญ่
#   3) ปีกหน้าจั่วโครงไม้คู่ด้านซ้าย-ขวาขนาบตัวโรงละครทรงโค้ง
# สัดส่วนผนังต่อหลังคา: ชั้นล่างหิน 1.78, ชั้นบนระเบียงโค้ง 1.46 (ถึง 3.24), หลังคาวงแหวนถึง 4.35, หน้าจั่วพิณทองหน้าถึง 5.45
# จุดเด่นที่จำได้จากไกล: อาคารโค้งเปิดลานกลางหลังคาวงแหวนสีกุหลาบม่วง + ซุ้มเวทีม่านแดงกำมะหยี่ + ตราพิณทองใหญ่ + ระเบียงโค้งดอกไม้รอบตัว
# ของเล็กเล่าเรื่อง: ป้ายโปสเตอร์ละครไม้คู่หน้าทางเข้า, ม้านั่งไม้ผู้ชม, กระถางดอกไม้หน้าบันได, โคมไฟอุ่นหน้าเวที

ROOF = '9a4a5e'
SHUTTER = 'c8a450'

h = House('h_theater')

# =============================================================================
# HELPERS
# =============================================================================
def warm_lamp(w, u, v):
    h.bar(w.at(u, v, 0), w.at(u, v, .20), .016, 'iron', .85, 4)
    c = w.at(u, v - .10, .20)
    h.block(c - Z * .06, (.10, .10, .13), 'gold', 0, 1.46)
    h.solid(c + Z * .01, (.045, .045, .055), 'cloth', lambda d: 1.42)
    h.block(c + Z * .07, (.14, .14, .03), 'iron', 0, .82)

def small_arch_win(w, u, v, width=.34, height=.54):
    hw = width / 2
    vs = v + height - hw
    n = 5
    ring = [(math.cos(math.pi * i / n), math.sin(math.pi * i / n)) for i in range(n + 1)]
    a = w.at
    h.slab(w, u - hw - .07, u + hw + .07, v - .06, v, 0, .07, 'stone', 1.04)
    for (c0, s0), (c1, s1) in zip(ring, ring[1:]):
        h.quad([a(u + c0 * hw, vs + s0 * hw, .045), a(u + c1 * hw, vs + s1 * hw, .045),
                a(u + c1 * (hw + .06), vs + s1 * (hw + .06), .045),
                a(u + c0 * (hw + .06), vs + s0 * (hw + .06), .045)], 'stone', .98, w.n)
    poly = [a(u - hw, v, .03), a(u + hw, v, .03)] + [a(u + c * hw, vs + s * hw, .03) for c, s in ring]
    h.face(poly, 'glass', .92, w.n, R.random())

def gallery_bay(w, u0, u1, v_top=1.46, thick=.16, flowers=True):
    """Open arched 2nd-floor wooden theater gallery bay with railing & flower box."""
    um = (u0 + u1) / 2
    r = (u1 - u0) * .42
    v_sp = v_top - r - .14
    n = 6
    pts = [(um + r * math.cos(math.pi * i / n), v_sp + r * math.sin(math.pi * i / n)) for i in range(n + 1)]
    a = w.at
    # Side timber posts
    h.bar(a(u0 + .04, 0, -.06), a(u0 + .04, v_top, -.06), .048, 'timber', .90, 5)
    h.bar(a(u1 - .04, 0, -.06), a(u1 - .04, v_top, -.06), .048, 'timber', .90, 5)
    # Curved plaster/timber arch spandrel at top
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        h.quad([a(x0, y0, 0), a(x1, y1, 0), a(x1, v_top, 0), a(x0, v_top, 0)], 'plaster', .98, w.n)
        h.quad([a(x1, y1, -thick), a(x0, y0, -thick), a(x0, v_top, -thick), a(x1, v_top, -thick)], 'plaster', .76, -w.n)
        h.bar(a(x0, y0, .02), a(x1, y1, .02), .026, 'timber', .92, 4)
    # Gallery railing & vertical balusters
    h.bar(a(u0, .52, -.02), a(u1, .52, -.02), .036, 'timber', .94, 4)
    h.bar(a(u0, .08, -.02), a(u1, .08, -.02), .026, 'timber', .88, 4)
    for k in range(5):
        bu = u0 + .12 + (u1 - u0 - .24) * k / 4
        h.bar(a(bu, .08, -.02), a(bu, .52, -.02), .018, 'timber', .88, 4)
    # Lush overflowing gallery flower box!
    if flowers:
        h.slab(w, um - .34, um + .34, .34, .50, .01, .16, 'timber', .88)
        for i in range(10):
            p = a(um + R.uniform(-.30, .30), R.uniform(.48, .64), R.uniform(.06, .18))
            h.dab(p, w.n + Z * .6, .052, .042, R.choice(['leaf', 'leaf', 'bloom', 'gold']), R.uniform(.82, 1.08), w.n + Z * .5)

def golden_lyre(w, u, v, scale=1.0):
    """Sculpted Golden Musical Lyre emblem crowning the theater proscenium facade."""
    s = scale
    # Rounded lyre base soundbox
    h.solid(w.at(u, v - .20 * s, .08), (.16 * s, .06 * s, .12 * s), 'gold', lambda d: 1.24)
    # Twin curved S-arms of the lyre
    for sd in (-1, 1):
        pts = [w.at(u + sd * x * s, v + y * s, .09) for x, y in ((.10, -.16), (.26, -.02), (.28, .18), (.18, .32))]
        h.limb(pts, [.036 * s, .034 * s, .030 * s, .026 * s], 'gold', 5, 1.26)
        h.solid(pts[-1], .038 * s, 'gold', lambda d: 1.30)
    # Top crossbar & 4 gleaming golden strings!
    h.bar(w.at(u - .22 * s, v + .26 * s, .09), w.at(u + .22 * s, v + .26 * s, .09), .024 * s, 'gold', 1.26, 4)
    for sx in (-.09, -.03, .03, .09):
        h.bar(w.at(u + sx * s, v - .12 * s, .085), w.at(u + sx * s, v + .26 * s, .085), .009 * s, 'plaster', 1.15, 4)

def playbill_stand(x, y, turn=0):
    """Carved wooden theater showtime poster stand with playbill notice."""
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((x, y, 0)) + m @ Vector((a, b, c2))
    for dx in (-.26, .26):
        h.bar(at(dx, 0, 0), at(dx, 0, .96), .030, 'timber', .88, 4)
    h.block(at(0, 0, .28), (.58, .06, .58), 'plank', turn, .92)
    h.block(at(0, 0, .86), (.68, .20, .07), 'timber', turn, .96)
    h.block(at(0, -.04, .36), (.42, .016, .42), 'plaster', turn, 1.08)
    h.block(at(0, -.05, .64), (.32, .016, .08), 'cloth', turn, 1.04)

# =============================================================================
# 1. CURVED 10-SIDED OPEN-CENTER THEATER ROTUNDA (โรงละครโค้งเปิดลานกลาง)
# =============================================================================
N_SEG = 10
R_OUT = 2.28
R_IN  = 1.34
R_MID = (R_OUT + R_IN) / 2
Z1 = 1.78
Z2 = 3.24
Z_ROOF = 4.38
TURN0 = math.pi / N_SEG   # aligns flat faces cleanly at front (-Y) and back (+Y)!

out_v = [Vector((R_OUT * math.cos(TURN0 + TAU * k / N_SEG), R_OUT * math.sin(TURN0 + TAU * k / N_SEG), 0)) for k in range(N_SEG)]
in_v  = [Vector((R_IN  * math.cos(TURN0 + TAU * k / N_SEG), R_IN  * math.sin(TURN0 + TAU * k / N_SEG), 0)) for k in range(N_SEG)]
mid_v = [Vector((R_MID * math.cos(TURN0 + TAU * k / N_SEG), R_MID * math.sin(TURN0 + TAU * k / N_SEG), 0)) for k in range(N_SEG)]

# Open central circular theater pit floor + inner ground seating tiers!
disc(h, 0, 0, .06, R_IN + .08, 'stone', .94, N_SEG)
disc(h, 0, 0, .14, R_IN * .65, 'plank', .92, N_SEG)

# Build the 10 curved bays: ground sandstone walls + open 2nd-floor arched galleries + sloped ring roof!
for k in range(N_SEG):
    p0, p1 = out_v[k], out_v[(k + 1) % N_SEG]
    q0, q1 = in_v[k],  in_v[(k + 1) % N_SEG]
    m0, m1 = mid_v[k], mid_v[(k + 1) % N_SEG]
    # Outer face (p0 -> p1 goes CCW so Side.n = (d.y, -d.x) points OUTWARD!)
    d_out = (p1 - p0).normalized()
    w_out_g = Side((p0.x, p0.y), (d_out.x, d_out.y), (p1 - p0).length, 0)
    w_out_u = Side((p0.x, p0.y), (d_out.x, d_out.y), (p1 - p0).length, Z1)
    # Inner courtyard face (q1 -> q0 goes CW so Side.n points INWARD toward center!)
    d_in = (q0 - q1).normalized()
    w_in_g = Side((q1.x, q1.y), (d_in.x, d_in.y), (q0 - q1).length, 0)
    w_in_u = Side((q1.x, q1.y), (d_in.x, d_in.y), (q0 - q1).length, Z1)

    # Ground sandstone outer & inner walls + 2nd-floor timber gallery deck
    h.sheet(w_out_g, Z1, 'sand', (.76, .96), 2)
    h.stones(w_out_g, Z1, 'stone', 3, 0, .85)
    h.slab(w_out_g, -.02, w_out_g.L + .02, -.02, .22, 0, .05, 'stone', .92)
    h.slab(w_out_g, -.02, w_out_g.L + .02, Z1 - .10, Z1 + .04, 0, .08, 'timber', .90)
    h.sheet(w_in_g, Z1, 'sand', (.72, .88), 2)
    # Gallery floor ring & ceiling ring
    h.quad([p0 + Z * Z1, p1 + Z * Z1, q1 + Z * Z1, q0 + Z * Z1], 'plank', .92, Z)
    h.quad([p0 + Z * (Z2 - .04), q0 + Z * (Z2 - .04), q1 + Z * (Z2 - .04), p1 + Z * (Z2 - .04)], 'timber', .58, -Z)

    ang_mid = TURN0 + TAU * (k + .5) / N_SEG
    nx, ny = math.cos(ang_mid), math.sin(ang_mid)
    is_front_stage = (ny < -0.90)
    is_side_wing = (abs(nx) > 0.90)
    if not is_front_stage and not is_side_wing:
        small_arch_win(w_out_g, w_out_g.L / 2, .64, .36, .58)
        gallery_bay(w_out_u, .06, w_out_u.L - .06, Z2 - Z1, .16, True)
    else:
        gallery_bay(w_out_u, .06, w_out_u.L - .06, Z2 - Z1, .16, False)
    # Open inner theater viewing gallery looking into the central pit!
    gallery_bay(w_in_u, .04, w_in_u.L - .04, Z2 - Z1, .12, False)

    # Sloped Rose-Plum Tiled Ring Roof over every bay (outer slope + inner courtyard slope!)
    e_out0 = p0 * 1.07 + Z * (Z2 - .10)
    e_out1 = p1 * 1.07 + Z * (Z2 - .10)
    e_in0  = q0 * 0.93 + Z * (Z2 - .06)
    e_in1  = q1 * 0.93 + Z * (Z2 - .06)
    r_p0   = m0 + Z * Z_ROOF
    r_p1   = m1 + Z * Z_ROOF
    for row in range(4):
        t0, t1 = row / 4, (row + 1) / 4
        a0, a1 = e_out0.lerp(r_p0, t0), e_out1.lerp(r_p1, t0)
        b0, b1 = e_out0.lerp(r_p0, t1), e_out1.lerp(r_p1, t1)
        n_r = (a1 - a0).cross(b0 - a0).normalized()
        if n_r.z < 0:
            n_r = -n_r
        h.quad([a0, a1, b1, b0], 'roof', (.86 + .10 * t1) * (.94 + .08 * ((k + row) % 2)), n_r)
    for row in range(3):
        t0, t1 = row / 3, (row + 1) / 3
        a0, a1 = e_in0.lerp(r_p0, t0), e_in1.lerp(r_p1, t0)
        b0, b1 = e_in0.lerp(r_p0, t1), e_in1.lerp(r_p1, t1)
        n_r = (b0 - a0).cross(a1 - a0).normalized()
        if n_r.z < 0:
            n_r = -n_r
        h.quad([a0, b0, b1, a1], 'roof', (.82 + .10 * t1) * (.94 + .08 * ((k + row) % 2)), n_r)
    h.bar(r_p0 + Z * .03, r_p1 + Z * .03, .055, 'roof', .98, 5)

# =============================================================================
# 2. ORNATE FRONT STAGE FACADE, VELVET CURTAINS & GOLDEN LYRE (มุขเวทีหน้า + ม่านแดง + พิณทอง)
# =============================================================================
FX0, FX1 = -0.96, 0.96
FY0, FY1 = -2.44, -1.62
FG = h.stone_box(FX0, FX1, FY0, FY1, 0, Z1, 'sand', 3, 'stone')
# Arched double theater entrance doors + 2 curved stone steps + warm lanterns
h.door(FG[0], FG[0].L / 2, .94, 1.48, 'stone', False, True)
h.slab(FG[0], FG[0].L / 2 - .016, FG[0].L / 2 + .016, .02, 1.44, .034, .048, 'timber', .55)
for i in range(2):
    sy0 = FY0 - .20 * (i + 1)
    h.block((0, (FY0 + sy0) / 2, 0), (1.30 + .22 * i, .20 * (i + 1) + .04, .18 - .08 * i), 'stone', 0, 1.03 - .03 * i)
warm_lamp(FG[0], .22, 1.38)
warm_lamp(FG[0], FG[0].L - .22, 1.38)

# 2nd-floor Open Proscenium Stage Balcony framed by Draped Crimson Velvet Curtains!
SW_SIDE = h.sides(FX0, FX1, FY0, FY1, Z1)
h.quad([Vector((FX0 + .12, FY0 + .48, Z1)), Vector((FX1 - .12, FY0 + .48, Z1)),
        Vector((FX1 - .12, FY0 + .48, Z2 + .32)), Vector((FX0 + .12, FY0 + .48, Z2 + .32))],
       'timber', .62, Vector((0, -1, 0)))
for px in (FX0 + .14, FX1 - .14):
    h.block((px, (FY0 + FY1) / 2, Z1), (.28, FY1 - FY0, Z2 - Z1 + .45), 'sand', 0, 1.02)
    h.block((px, FY0 + .06, Z1), (.32, .18, Z2 - Z1 + .45), 'gold', 0, 1.15)
h.block((0, (FY0 + FY1) / 2 - .08, Z1), (FX1 - FX0 + .12, FY1 - FY0 + .22, .10), 'plank', 0, .96)
h.bar((FX0 + .04, FY0 - .14, Z1 + .54), (FX1 - .04, FY0 - .14, Z1 + .54), .040, 'gold', 1.18, 5)
for i in range(7):
    bx = FX0 + .16 + (FX1 - FX0 - .32) * i / 6
    h.bar((bx, FY0 - .14, Z1 + .08), (bx, FY0 - .14, Z1 + .54), .022, 'timber', .92, 4)
for lx in (-.54, -.18, .18, .54):
    h.solid((lx, FY0 - .06, Z1 + .14), (.05, .05, .055), 'gold', lambda d: 1.48)

h.cloth((FX0 + .22, FY0 + .06, Z2 + .26), (FX1 - .22, FY0 + .06, Z2 + .26), .42, 'cloth', -.18, 1.08, (0, -1, .2), 5)
for sd in (-1, 1):
    cx0 = sd * .70
    cx1 = sd * .34
    p_top0, p_top1 = Vector((cx0, FY0 + .05, Z2 + .24)), Vector((cx1, FY0 + .05, Z2 + .24))
    p_mid0, p_mid1 = Vector((cx0, FY0 + .04, Z1 + .62)), Vector((sd * .54, FY0 + .04, Z1 + .62))
    p_bot0, p_bot1 = Vector((cx0, FY0 + .06, Z1 + .08)), Vector((sd * .46, FY0 + .06, Z1 + .08))
    h.quad([p_top0, p_top1, p_mid1, p_mid0] if sd < 0 else [p_top1, p_top0, p_mid0, p_mid1], 'cloth', 1.04, Vector((0, -1, 0)))
    h.quad([p_mid0, p_mid1, p_bot1, p_bot0] if sd < 0 else [p_mid1, p_mid0, p_bot0, p_bot1], 'cloth', .94, Vector((0, -1, 0)))
    h.bar(p_mid0 - Vector((0, .03, 0)), p_mid1 - Vector((0, .03, 0)), .028, 'gold', 1.24, 4)

# Ornate Golden-Framed Stage Pediment & Sculpted Golden Musical Lyre Crest (closed front & back!)
h.gable(FX0 - .04, FX1 + .04, FY0 - .04, -1.30, Z2 + .36, 5.26, 'y', .16, .14, .02, 'roof', 'sand', (1, 1), 'gold')
golden_lyre(h.gables[0], h.gables[0].L / 2, .56, 1.05)
h.solid((0, FY0 - .06, 5.36), .07, 'gold', lambda d: 1.28)

# =============================================================================
# 3. TWIN HALF-TIMBERED SIDE GABLE PAVILIONS (ปีกจั่วโครงไม้ขนาบซ้าย-ขวา)
# =============================================================================
for sd in (-1, 1):
    sx0 = -2.64 if sd < 0 else 1.72
    sx1 = -1.72 if sd < 0 else 2.64
    sy0, sy1 = -0.82, 0.82
    SG = h.stone_box(sx0, sx1, sy0, sy1, 0, Z1, 'sand', 3, 'stone')
    SW = h.timber_box(sx0 - .06, sx1 + .06, sy0 - .06, sy1 + .06, Z1, Z2, .72, .45)
    h.gable(sx0 - .06, sx1 + .06, sy0 - .06, sy1 + .06, Z2, 4.78, 'x', .18, .16, .03, 'roof', 'timber', (sd < 0, sd > 0), 'timber')
    w_front = SG[0]
    w_outer = SG[3] if sd < 0 else SG[1]
    wu_outer = SW[3] if sd < 0 else SW[1]
    h.door(w_outer, w_outer.L / 2, .68, 1.32, 'stone', True, True)
    h.window(wu_outer, wu_outer.L / 2, .44, .48, .62, False, True)
    h.window(SW[0], SW[0].L / 2, .44, .42, .60, False, True)
    h.window(SW[2], SW[2].L / 2, .44, .42, .60, False, True)
    warm_lamp(w_outer, .24, 1.32)
    # Iron gable peak bud
    gx = sx0 - .18 if sd < 0 else sx1 + .18
    h.bar((gx, 0, 4.76), (gx, 0, 5.10), .020, 'iron', .86, 4)
    h.solid((gx, 0, 5.12), .042, 'gold', lambda d: 1.22)

# =============================================================================
# 4. PLAYBILL STANDS, BENCHES & GREENERY (ป้ายละคร ม้านั่ง กระถางดอกไม้)
# =============================================================================
playbill_stand(-1.54, -2.30,  0.22)
playbill_stand( 1.54, -2.30, -0.22)

# Wooden outdoor audience benches along the front-left & front-right curved base
for bx, by, ang in ((-1.92, -1.55, 0.72), (1.92, -1.55, -0.72)):
    m = Matrix.Rotation(ang, 3, 'Z')
    h.block((bx, by, .26), (.78, .28, .05), 'plank', ang, .94)
    for dx in (-.28, .28):
        p = Vector((bx, by, 0)) + m @ Vector((dx, 0, 0))
        h.block(p, (.08, .24, .26), 'timber', ang, .86)

# Lush flower shrubs framing back & sides
h.shrub(-2.42, 1.52, .25, 14, 'bloom')
h.shrub( 2.42, 1.52, .25, 14, 'gold')
h.shrub(-1.05, 2.38, .24, 12, 'plaster')
h.shrub( 1.05, 2.38, .24, 12, 'bloom')

h.done()
