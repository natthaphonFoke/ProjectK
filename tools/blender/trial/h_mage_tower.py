# --- h_mage_tower (3 x 3): หอคอยจอมเวทและหอดูดาวเวทมนตร์ (ตามแบบ G017 บนขวา)
# รูปทรงใหญ่ 3 ก้อน:
#   1) หอคอยหินครีมทรงกลมสูงด้านซ้ายพร้อมหลังคากรวยสีครามม่วงผายปลาย (ROOF='4e4575') + หอจิ๋วข้างหอ + ระเบียงดูดาวไม้ยื่นพร้อมกล้องส่องทางไกล
#   2) อาคารหอดูดาวทรงกลมด้านขวาพร้อมหน้าต่างแหลมโกธิกและโดมทองเหลืองขนาดใหญ่ที่มีกล้องโทรทรรศน์ทองเหลืองโผล่เฉียงขึ้นฟ้า
#   3) โถงเชื่อมหอคอยกับหอดูดาวหลังคาสีครามม่วง + แท่นลูกแก้วเวทมนตร์เรืองแสงสีฟ้า (magic) กลางลานหน้าหอ
# สัดส่วนผนังต่อหลังคา: หอคอยหลักสูง 4.95 ยอดกรวยถึง 8.55 + ยอดดาวทอง (~9.05); หอดูดาวสูง 2.72 โดมทองเหลืองถึง 4.55
# จุดเด่นที่จำได้จากไกล: ยอดกรวยหมวกพ่อมดสีครามม่วงผาย + โดมทองเหลืองมีกล้องโทรทรรศน์ + ระเบียงดูดาว + ลูกแก้วมานาเรืองแสงสีฟ้า
# ของเล็กเล่าเรื่อง: แท่นลูกแก้วมานาลอย, โต๊ะตำราเวทและลูกโลก, เสาโคมไฟเหล็ก, เถาวัลย์ดอกไม้เลื้อยพันหอคอย

ROOF = '4e4575'
SHUTTER = 'c8a450'

h = House('h_mage_tower')

# =============================================================================
# HELPERS
# =============================================================================
def pointed_arch_win(w, u, v, width=.44, height=1.22):
    hw = width / 2
    ah = min(width * .68, height * .34)
    vs = v + height - ah
    a = w.at
    pts = []
    for i in range(4):
        ang = (math.pi / 2) * (i / 3)
        pts.append((u + hw * math.cos(ang) ** 1.15, vs + ah * math.sin(ang) ** 0.88))
    for i in range(1, 4):
        ang = (math.pi / 2) * (1 - i / 3)
        pts.append((u - hw * math.cos(ang) ** 1.15, vs + ah * math.sin(ang) ** 0.88))
    h.slab(w, u - hw - .09, u + hw + .09, v - .08, v, 0, .09, 'stone', 1.04)
    h.slab(w, u - hw - .07, u - hw, v, vs, 0, .055, 'stone', .96)
    h.slab(w, u + hw, u + hw + .07, v, vs, 0, .055, 'stone', .96)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        ox0, oy0 = u + (x0 - u) * 1.24, vs + (y0 - vs) * 1.22
        ox1, oy1 = u + (x1 - u) * 1.24, vs + (y1 - vs) * 1.22
        h.quad([a(x0, y0, .055), a(x1, y1, .055), a(ox1, oy1, .055), a(ox0, oy0, .055)], 'stone', R.uniform(.92, 1.06), w.n)
    poly = [a(u - hw, v, .032), a(u + hw, v, .032)] + [a(px, py, .032) for px, py in pts]
    h.face(poly, 'glass', .92, w.n, R.random())
    h.slab(w, u - .015, u + .015, v, vs + ah * .15, .038, .052, 'plaster', .92)
    for frac in (.36, .68):
        tv = v + (vs - v) * frac
        h.slab(w, u - hw, u + hw, tv - .012, tv + .012, .038, .052, 'plaster', .90)

def brass_dome(cx, cy, r_base, z0, z_top, segs=16, rings=6):
    """Gleaming golden-brass astronomical observatory dome with curved ribs & slit."""
    hd = z_top - z0
    for j in range(rings):
        t0, t1 = j / rings, (j + 1) / rings
        a0, a1 = (math.pi / 2) * t0, (math.pi / 2) * t1
        r0, r1 = r_base * math.cos(a0), r_base * math.cos(a1)
        zz0, zz1 = z0 + hd * math.sin(a0), z0 + hd * math.sin(a1)
        for k in range(segs):
            th0, th1 = TAU * k / segs, TAU * (k + 1) / segs
            p00 = Vector((cx + r0 * math.cos(th0), cy + r0 * math.sin(th0), zz0))
            p01 = Vector((cx + r0 * math.cos(th1), cy + r0 * math.sin(th1), zz0))
            p11 = Vector((cx + r1 * math.cos(th1), cy + r1 * math.sin(th1), zz1))
            p10 = Vector((cx + r1 * math.cos(th0), cy + r1 * math.sin(th0), zz1))
            tm, am = (th0 + th1) / 2, (a0 + a1) / 2
            n = Vector((math.cos(tm) * math.cos(am), math.sin(tm) * math.cos(am), math.sin(am))).normalized()
            # Dark bronze observatory slit band on the telescope side (+X, -Y)
            is_slit = (k == 14 or k == 15) and j < rings - 1
            col = 'timber' if is_slit else 'gold'
            li = .55 if is_slit else (.90 + .22 * t1) * (.94 + .08 * (k % 2))
            if j == rings - 1:
                h.face([p00, p01, Vector((cx, cy, z_top))], col, li, n)
            else:
                h.quad([p00, p01, p11, p10], col, li, n)
    for k in range(6):
        th = TAU * k / 6
        pts = [Vector((cx + (r_base + .02) * math.cos(math.pi / 2 * j / rings) * math.cos(th),
                       cy + (r_base + .02) * math.cos(math.pi / 2 * j / rings) * math.sin(th),
                       z0 + hd * math.sin(math.pi / 2 * j / rings))) for j in range(rings + 1)]
        h.limb(pts, [.030 - .010 * (j / rings) for j in range(rings + 1)], 'timber', 4, .88)
    band(h, cx, cy, r_base, z0, .12, .08, 16, 'timber')

def telescope(p_base, p_tip, r0=.16, r1=.22):
    """Brass astronomical telescope with stepped barrel & lens ring."""
    d = (p_tip - p_base).normalized()
    p_mid = p_base.lerp(p_tip, .62)
    h.limb([p_base, p_mid], [r0, r0 * 1.08], 'gold', 10, 1.08)
    h.limb([p_mid, p_tip], [r1 * .92, r1], 'gold', 10, 1.18)
    # Dark brass collar rings + cyan/glass lens at tip
    h.limb([p_mid - d * .05, p_mid + d * .05], [r1 * 1.04, r1 * 1.04], 'timber', 10, .82)
    h.limb([p_tip - d * .08, p_tip + d * .02], [r1 * 1.10, r1 * 1.08], 'gold', 10, 1.24)
    u_ax = d.cross(Z).normalized()
    v_ax = u_ax.cross(d).normalized()
    h.face([p_tip + d * .01 + (u_ax * math.cos(TAU * k / 10) + v_ax * math.sin(TAU * k / 10)) * (r1 * .84) for k in range(10)],
           'glass', 1.10, d)

# =============================================================================
# 1. TALL CYLINDRICAL WIZARD TOWER (หอคอยหินครีมสูง + หมวกกรวยครามม่วงผาย)
# =============================================================================
TCX, TCY, TR = -0.82, -0.18, 1.04
TW_LOW = tower(h, TCX, TCY, TR, 0, 2.55, 12, 'sand', 4)
TW_UP  = tower(h, TCX, TCY, TR * .97, 2.55, 4.92, 12, 'sand', 3)
band(h, TCX, TCY, TR, 0.0, .32, .12, 12, 'stone')
band(h, TCX, TCY, TR, 2.48, .12, .07, 12, 'stone')
band(h, TCX, TCY, TR * .97, 4.80, .14, .09, 12, 'stone')

# Arched oak entrance door facing front (-Y, segment 9 of 12-gon faces -Y!)
# Note: k=9 goes from angle 270° to 300°; k=8 goes 240°..270°. Let's mount a clean flat stone door portal facing -Y!
DW = Side((TCX - .52, TCY - TR + .04), (1, 0), 1.04, 0)
h.door(DW, .52, .74, 1.44, 'stone', True, True)

# Tall arched windows around tower shaft
for ang, zv, ww, wh in ((-1.15, 2.86, .34, .82), (-2.10, 2.86, .34, .82), (-1.55, 3.85, .36, .84),
                        (2.40, 2.86, .34, .82), (0.85, 3.65, .34, .82)):
    pd = Vector((math.cos(ang), math.sin(ang), 0))
    td = Vector((-pd.y, pd.x, 0))
    rw = Side((TCX + pd.x * (TR * .97) - td.x * .30, TCY + pd.y * (TR * .97) - td.y * .30), (td.x, td.y), .60, zv)
    pointed_arch_win(rw, .30, 0, ww, wh)

# Flared conical indigo-violet wizard roof (flare = 0.20!) + cute dormer peeking out front-right!
h.spire(TCX, TCY, TR * .96, 4.92, 8.48, 12, .26, 'roof', 0, .20)
h.dormer(TCX + .50, TCY - .92, TCY - .18, 5.26, .46, .42, False)

# Whimsical miniature side turretlet perched on back-left shoulder of the main tower!
SCX, SCY, SR = -1.68, 0.36, 0.44
tower(h, SCX, SCY, SR, 3.60, 5.35, 8, 'sand', 2)
h.limb([(SCX, SCY, 2.85), (SCX, SCY, 3.62)], [.12, SR * .98], 'stone', 8, .92)  # stone corbel cone
band(h, SCX, SCY, SR, 5.28, .10, .06, 8, 'stone')
h.spire(SCX, SCY, SR, 5.35, 6.95, 8, .14, 'roof', 0, .16)

# =============================================================================
# 2. CANTILEVERED STARGAZING BALCONY & SPYGLASS (ระเบียงดูดาวไม้ยื่นด้านซ้ายหน้า)
# =============================================================================
BZ = 3.56
BR_IN, BR_OUT = TR * .94, TR + .62
# Semicircular wooden balcony deck spanning angles 145°..275° (front-left)
n_arc = 7
a_start, a_end = math.radians(150), math.radians(265)
angs = [a_start + (a_end - a_start) * i / n_arc for i in range(n_arc + 1)]
for a0, a1 in zip(angs, angs[1:]):
    p0 = Vector((TCX + BR_IN * math.cos(a0), TCY + BR_IN * math.sin(a0), BZ))
    p1 = Vector((TCX + BR_OUT * math.cos(a0), TCY + BR_OUT * math.sin(a0), BZ))
    p2 = Vector((TCX + BR_OUT * math.cos(a1), TCY + BR_OUT * math.sin(a1), BZ))
    p3 = Vector((TCX + BR_IN * math.cos(a1), TCY + BR_IN * math.sin(a1), BZ))
    h.quad([p0, p1, p2, p3], 'plank', .95, Z)
    h.quad([p0 - Z * .08, p3 - Z * .08, p2 - Z * .08, p1 - Z * .08], 'timber', .55, -Z)
    # Outer rim fascia & balcony rails
    h.bar(p1 + Z * .66, p2 + Z * .66, .036, 'timber', .95, 5)
    h.bar(p1 + Z * .10, p2 + Z * .10, .026, 'timber', .88, 4)
for idx, ang in enumerate(angs):
    po = Vector((TCX + BR_OUT * math.cos(ang), TCY + BR_OUT * math.sin(ang), BZ))
    pi = Vector((TCX + (BR_IN - .02) * math.cos(ang), TCY + (BR_IN - .02) * math.sin(ang), BZ - .58))
    h.bar(po, po + Z * .68, .034 if idx in (0, n_arc) else .024, 'timber', .90, 4)
    if idx % 2 == 0:
        h.bar(pi, po - Z * .04, .038, 'timber', .84, 5)

# Small brass spyglass telescope on tripod on the stargazing balcony!
t_ang = math.radians(212)
tx, ty = TCX + (BR_OUT - .26) * math.cos(t_ang), TCY + (BR_OUT - .26) * math.sin(t_ang)
for k in range(3):
    la = TAU * k / 3
    h.bar((tx + .16 * math.cos(la), ty + .16 * math.sin(la), BZ), (tx, ty, BZ + .76), .018, 'timber', .85, 4)
telescope(Vector((tx + .10, ty + .08, BZ + .72)), Vector((tx - .42, ty - .30, BZ + 1.06)), .055, .075)

# =============================================================================
# 3. ROUND BRASS-DOMED OBSERVATORY WING & CONNECTING HALL (หอดูดาวโดมทองเหลือง)
# =============================================================================
# Connecting vaulted library bridge between tower and observatory
CONN = h.stone_box(-0.22, 1.05, -0.58, 0.88, 0, 2.52, 'sand', 3, 'stone')
h.gable(-0.22, 1.15, -0.58, 0.88, 2.52, 3.68, 'x', .18, .12, .03, 'roof', 'sand', (0, 0), 'timber')
pointed_arch_win(CONN[0], .62, .62, .42, 1.24)
pointed_arch_win(CONN[2], .62, .62, .42, 1.24)

# Round Observatory Rotunda on right (+X)
OCX, OCY, OR = 1.46, 0.16, 1.14
tower(h, OCX, OCY, OR, 0, 2.74, 12, 'sand', 4)
band(h, OCX, OCY, OR, 0.0, .30, .10, 12, 'stone')
band(h, OCX, OCY, OR, 2.62, .14, .08, 12, 'stone')
# Tall pointed observatory library windows all around!
for ang in (-1.65, -0.82, 0.0, 0.92, 1.85):
    pd = Vector((math.cos(ang), math.sin(ang), 0))
    td = Vector((-pd.y, pd.x, 0))
    ow = Side((OCX + pd.x * OR - td.x * .30, OCY + pd.y * OR - td.y * .30), (td.x, td.y), .60, .62)
    pointed_arch_win(ow, .30, 0, .42, 1.32)

# Flared purple eaves collar + Gleaming Brass Observatory Dome + Giant Brass Telescope!
h.limb([(OCX, OCY, 2.72), (OCX, OCY, 3.12)], [OR + .22, OR * .86], 'roof', 14, .95)
brass_dome(OCX, OCY, OR * .86, 3.08, 4.52, 16, 6)
# Giant Brass Astronomical Telescope poking dramatically out of the dome!
telescope(Vector((OCX + .08, OCY - .05, 3.72)), Vector((OCX + 1.24, OCY - .48, 4.62)), .18, .24)

# =============================================================================
# 4. GLOWING ARCANE MANA ORB PEDESTAL & WIZARD PROPS (ลูกแก้วเวทมนตร์เรืองแสง)
# =============================================================================
OX, OY = 0.20, -1.78
h.block((OX, OY, 0), (.68, .68, .12), 'stone', math.pi / 4, .96)
h.block((OX, OY, .12), (.46, .46, .58), 'sand', 0, 1.00)
h.block((OX, OY, .70), (.56, .56, .08), 'gold', 0, 1.18)
# Glowing Sky-Cyan Arcane Orb ('magic' — sole magical centerpiece!) + golden orbit ring
h.solid((OX, OY, 1.16), (.26, .26, .26), 'magic', lambda d: .86 + .16 * d.z)
m_orb = Matrix.Rotation(.42, 3, 'X') @ Matrix.Rotation(-.30, 3, 'Y')
orb_ring = [Vector((OX, OY, 1.16)) + m_orb @ Vector((.38 * math.cos(TAU * k / 12), .38 * math.sin(TAU * k / 12), 0))
            for k in range(13)]
h.limb(orb_ring, [.020] * 13, 'gold', 5, 1.26)

# Arcane lamp post on front-left & spellbook bench on front-right
h.bar((-2.02, -1.68, 0), (-2.02, -1.68, 1.56), .028, 'iron', .84, 5)
h.bar((-2.02, -1.68, 1.50), (-1.78, -1.68, 1.50), .018, 'iron', .84, 4)
h.block((-1.80, -1.68, 1.32), (.11, .11, .14), 'gold', 0, 1.46)
h.block((-1.80, -1.68, 1.46), (.15, .15, .035), 'iron', 0, .82)

# Small wooden study table with stacked spellbooks & brass armillary globe
h.block((1.35, -1.35, .44), (.74, .38, .05), 'plank', -.22, .94)
for lx, ly in ((-.28, -.12), (.28, -.12), (-.28, .12), (.28, .12)):
    p = Vector((1.35, -1.35, 0)) + Matrix.Rotation(-.22, 3, 'Z') @ Vector((lx, ly, 0))
    h.bar(p, p + Z * .44, .026, 'timber', .86, 4)
h.block((1.18, -1.30, .49), (.22, .16, .08), 'roof', -.10, 1.05)
h.block((1.20, -1.30, .57), (.18, .14, .06), 'cloth', .25, 1.02)
h.solid((1.52, -1.40, .64), .11, 'gold', lambda d: 1.18)

# Climbing flowering ivy spiraling around the wizard tower + garden shrubs
for idx in (8, 9, 10, 11):
    h.ivy(TW_LOW[idx], TW_LOW[idx].L / 2, 2.40, .25, 2, .068)
    for k in range(5):
        p = TW_LOW[idx].at(R.uniform(.06, TW_LOW[idx].L - .06), R.uniform(.4, 2.2), .07)
        h.dab(p, TW_LOW[idx].n + Z * .3, .058, .050, 'bloom', 1.04, TW_LOW[idx].n + Z * .4, None, 6, .25)
h.shrub(-1.95, .85, .26, 14, 'bloom')
h.shrub( 2.38, 1.12, .26, 14, 'gold')

h.done()
