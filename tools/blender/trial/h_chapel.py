# --- h_chapel (3 x 3): วิหารระฆังหินทรายตามภาพ G012 บนซ้าย
# รูปทรงใหญ่ 3 ก้อน:
#   1) โถงวิหารหินทรายยาวตามแกน Y พร้อมหลังคาจั่วหินชนวนหม่น เสาค้ำยันขั้นบันได และหน้าต่างแหลมกระจกสี
#   2) หอระฆังหินทรายทรงสี่เหลี่ยมสูงที่มุมหน้าขวา ช่องโค้งโปร่งเห็นระฆังทอง ยอดแหลม 4 ด้านมี 4 ยอดมุมเล็ก + ดวงอาทิตย์ทอง
#   3) ซุ้มประตูหน้าจั่วหินยื่นด้านหน้า (-Y) พร้อมประตูคู่โค้งและบันไดหิน 3 ขั้น
# สัดส่วนผนังต่อหลังคา: ผนังโถงสูง ~2.45 หลังคาจั่ว ~1.90 (รวม ~4.35); หอระฆังสูง 5.38 ยอดแหลมถึง 8.35 + ดวงอาทิตย์ทอง (~9.05)
# จุดเด่นที่จำได้จากไกล: ยอดแหลมหินชนวน 4 ด้านพร้อมยอดมุม 4 ต้น + ดวงอาทิตย์ทอง + ช่องระฆังโค้งโปร่งเห็นระฆัง + แถวเสาค้ำยันกับหน้าต่างกระจกสีสูง
# ของเล็กเล่าเรื่อง: ระฆังทองแขวนคานไม้พร้อมเชือก, เสาโคมไฟหินคู่หน้าทางเข้า, โคมไฟติดผนังซุ้มประตู, ม้านั่งหินข้างหอ, เถาวัลย์และพุ่มไม้ดอกสีอ่อน

ROOF = '66756f'
SHUTTER = '8a6278'

h = House('h_chapel')

# =============================================================================
# HELPERS
# =============================================================================
def chapel_spire(cx, cy, r, z0, z1, n=4, over=.08, color='roof', turn=None, flare=.13):
    """4-sided flared slate spire with stone hip ribs (no cross)."""
    turn = math.pi / n if turn is None else turn
    c = Vector((cx, cy, 0))
    R0 = (r + over) / math.cos(math.pi / n)
    for k in range(n):
        a, b = turn + TAU * k / n, turn + TAU * (k + 1) / n
        A = Vector((math.cos(a), math.sin(a), 0))
        B = Vector((math.cos(b), math.sin(b), 0))
        out = (A + B).normalized()
        def point(u, v, l=0, A=A, B=B, out=out):
            q = (1 - v) + flare * (1 - v) ** 3
            return c + A.lerp(B, u) * R0 * q + Z * (z0 + (z1 - z0) * v) + out * l
        h.tiles(point, (B - A).length * R0 * .78, z1 - z0, color, .26, .30, .03, .035)
        h.quad([point(0, .01, -.005), point(1, .01, -.005), point(1, 1, -.005), point(0, 1, -.005)],
               color, .66, out + Z * .4, .5)
        pts = [c + A * R0 * ((1 - t) + flare * (1 - t) ** 3) + Z * (z0 + (z1 - z0) * t) for t in (0.0, .33, .67, 1.0)]
        h.limb(pts, [.038, .032, .026, .020], 'stone', 5, .94)
    h.face([c + Vector((math.cos(turn + TAU * k / n), math.sin(turn + TAU * k / n), 0)) * R0 * .99 + Z * (z0 - .01)
            for k in range(n)], 'timber', .40, -Z)

def sun_finial(cx, cy, z0, r_core=.11, r_ray=.30, stem=.26, color='gold'):
    """Radiant 3D golden 8-point sun/star emblem (fantasy chapel crest, replaces cross)."""
    c0 = Vector((cx, cy, z0))
    h.bar(c0 - Z * .06, c0 + Z * stem, .024, 'iron', .85, 6)
    center = c0 + Z * (stem + r_core * .90)
    h.solid(center, (r_core, r_core, r_core), color, lambda d: 1.20 + .22 * d.z)
    for axis_vec in (Vector((1, 0, 0)), Vector((0, 1, 0))):
        for k in range(8):
            ang = TAU * k / 8
            dir_v = axis_vec * math.cos(ang) + Z * math.sin(ang)
            ray_len = r_ray if k % 2 == 0 else r_ray * .66
            h.limb([center + dir_v * (r_core * .62), center + dir_v * ray_len],
                   [.032 if k % 2 == 0 else .022, .005], color, 4, 1.30)

def pinnacle(cx, cy, z0, h_base=.32, h_tip=.66, w=.24):
    """Carved sandstone corner pinnacle with golden finial bud."""
    h.block((cx, cy, z0), (w, w, h_base), 'sand', 0, .98)
    h.block((cx, cy, z0 + h_base), (w + .05, w + .05, .07), 'stone', 0, 1.06)
    zb = z0 + h_base + .07
    zt = zb + h_tip
    hw = w * .43
    pts = [Vector((cx - hw, cy - hw, zb)), Vector((cx + hw, cy - hw, zb)),
           Vector((cx + hw, cy + hw, zb)), Vector((cx - hw, cy + hw, zb))]
    apex = Vector((cx, cy, zt))
    for i in range(4):
        p0, p1 = pts[i], pts[(i + 1) % 4]
        n = (p1 - p0).cross(apex - p0).normalized()
        h.face([p0, p1, apex], 'sand', .94 + .06 * (i % 2), n)
    h.solid(apex + Z * .035, .036, 'gold', lambda d: 1.25)

def stepped_buttress(w, u, h_top=2.28, width=.28, depth=.34):
    """2-tier Gothic stepped sandstone buttress with sloped stone weather caps."""
    hw = width / 2
    # Plinth base
    h.slab(w, u - hw - .03, u + hw + .03, -.02, .42, 0, depth + .04, 'stone', .92)
    # Lower shaft
    h.slab(w, u - hw, u + hw, .42, h_top * .62, 0, depth, 'sand', .96)
    # Mid sloped weather cap
    z1 = h_top * .62
    d1, d2 = depth + .03, depth * .66
    a = w.at
    h.quad([a(u - hw - .02, z1, d1), a(u + hw + .02, z1, d1),
            a(u + hw + .02, z1 + .14, d2), a(u - hw - .02, z1 + .14, d2)],
           'stone', 1.06, (w.n * .55 + Z * .85).normalized())
    for side in (-1, 1):
        uu = u + side * (hw + .02)
        h.face([a(uu, z1, 0), a(uu, z1, d1), a(uu, z1 + .14, d2), a(uu, z1 + .14, 0)],
               'stone', .92, w.d * side)
    # Upper shaft
    h.slab(w, u - hw * .88, u + hw * .88, z1 + .12, h_top - .14, 0, d2, 'sand', .98)
    # Top sloped cap
    z2 = h_top - .14
    h.quad([a(u - hw * .95, z2, d2 + .02), a(u + hw * .95, z2, d2 + .02),
            a(u + hw * .95, h_top, .02), a(u - hw * .95, h_top, .02)],
           'stone', 1.08, (w.n * .55 + Z * .85).normalized())
    for side in (-1, 1):
        uu = u + side * hw * .95
        h.face([a(uu, z2, 0), a(uu, z2, d2 + .02), a(uu, h_top, .02)],
               'stone', .92, w.d * side)

def pointed_arch_pts(u, v_spring, hw, arch_h, steps=4):
    """Return points tracing a Gothic pointed arch from right spring -> apex -> left spring."""
    pts = []
    # Right arc: from (u+hw, v_spring) up to (u, v_spring+arch_h)
    for i in range(steps + 1):
        t = i / steps
        ang = (math.pi / 2) * t
        px = u + hw * math.cos(ang) ** 1.15
        py = v_spring + arch_h * math.sin(ang) ** 0.88
        pts.append((px, py))
    # Left arc: from apex down to (u-hw, v_spring)
    for i in range(1, steps + 1):
        t = i / steps
        ang = (math.pi / 2) * (1 - t)
        px = u - hw * math.cos(ang) ** 1.15
        py = v_spring + arch_h * math.sin(ang) ** 0.88
        pts.append((px, py))
    return pts

def stained_lancet(w, u, v, width=.52, height=1.42, mullions=True, stained=True):
    """Tall pointed Gothic stained-glass lancet window with carved stone hood and mullions."""
    hw = width / 2
    arch_h = min(width * .68, height * .34)
    v_spring = v + height - arch_h
    a = w.at
    inner = pointed_arch_pts(u, v_spring, hw, arch_h, 4)
    outer = pointed_arch_pts(u, v_spring, hw + .09, arch_h + .10, 4)

    # Outer carved stone surround (jambs + pointed hood + sill)
    h.slab(w, u - hw - .12, u + hw + .12, v - .10, v, 0, .11, 'stone', 1.04)
    h.slab(w, u - hw - .09, u - hw, v, v_spring, 0, .065, 'stone', .95)
    h.slab(w, u + hw, u + hw + .09, v, v_spring, 0, .065, 'stone', .95)
    for (x0, y0), (x1, y1), (ox0, oy0), (ox1, oy1) in zip(inner, inner[1:], outer, outer[1:]):
        h.quad([a(x0, y0, .065), a(x1, y1, .065), a(ox1, oy1, .065), a(ox0, oy0, .065)],
               'stone', R.uniform(.90, 1.06), w.n)
        h.quad([a(ox0, oy0, 0), a(ox1, oy1, 0), a(ox1, oy1, .065), a(ox0, oy0, .065)],
               'stone', .84, (w.n * .3 + Z * .7).normalized())

    # Base glass pane (glows warmly at night!)
    poly = [a(u - hw, v, .035), a(u + hw, v, .035)] + [a(px, py, .035) for px, py in inner]
    h.face(poly, 'glass', .92, w.n, R.random())

    # Subtle medieval stained-glass colored insets (amber gold, muted rose-plum, ruby, sage-teal)
    if stained:
        pane_h = v_spring - v
        colors = [('roof', 1.04), ('shutter', .94), ('gold', .98)]
        for idx, (col, li) in enumerate(colors):
            yv0 = v + pane_h * (.07 + idx * .31)
            yv1 = yv0 + pane_h * .23
            ym = (yv0 + yv1) / 2
            dx = hw * .60
            h.face([a(u, yv0, .041), a(u + dx, ym, .041), a(u, yv1, .041), a(u - dx, ym, .041)],
                   col, li, w.n, R.random())
        # Upper lancet golden sunburst medallion in arch head
        cy = v_spring + arch_h * .38
        rm = min(hw * .44, arch_h * .33)
        h.face([a(u + rm * math.cos(TAU * k / 6), cy + rm * math.sin(TAU * k / 6), .042) for k in range(6)],
               'gold', 1.08, w.n, .5)
        # Subtle warm ruby center dot inside medallion
        rc = rm * .45
        h.face([a(u + rc * math.cos(TAU * k / 6), cy + rc * math.sin(TAU * k / 6), .044) for k in range(6)],
               'cloth', .82, w.n, .5)

    # Slender stone/iron gothic mullions & transoms cleanly in front of stained glass
    if mullions:
        h.slab(w, u - .017, u + .017, v, v_spring + arch_h * .12, .046, .064, 'stone', .96)
        for frac in (.35, .68):
            tv = v + (v_spring - v) * frac
            h.slab(w, u - hw, u + hw, tv - .014, tv + .014, .046, .060, 'iron', .72)
        h.slab(w, u - hw, u + hw, v_spring - .016, v_spring + .016, .046, .064, 'stone', .95)

def rose_window(w, u, v, r=.32):
    """Circular stained-glass rose/sun window with 8 golden/stone spokes."""
    c = w.at(u, v, .035)
    n = 14
    h.face([c + w.d * (r + .07) * math.cos(TAU * k / n) + Z * (r + .07) * math.sin(TAU * k / n) for k in range(n)],
           'stone', 1.04, w.n)
    h.face([c + w.n * .014 + w.d * r * math.cos(TAU * k / n) + Z * r * math.sin(TAU * k / n) for k in range(n)],
           'glass', .95, w.n)
    # Stained glass petals alternating shutter & gold
    for k in range(8):
        a0, a1 = TAU * k / 8 + .08, TAU * (k + 1) / 8 - .08
        am = (a0 + a1) / 2
        col = 'gold' if k % 2 == 0 else 'shutter'
        p0 = c + w.n * .022 + (w.d * math.cos(a0) + Z * math.sin(a0)) * (r * .36)
        p1 = c + w.n * .022 + (w.d * math.cos(am) + Z * math.sin(am)) * (r * .82)
        p2 = c + w.n * .022 + (w.d * math.cos(a1) + Z * math.sin(a1)) * (r * .36)
        h.face([p0, p1, p2], col, 1.06, w.n)
    for k in range(8):
        ang = TAU * k / 8
        h.bar(c + w.n * .028 + (w.d * math.cos(ang) + Z * math.sin(ang)) * (r * .22),
              c + w.n * .028 + (w.d * math.cos(ang) + Z * math.sin(ang)) * r, .016, 'stone', .98, 4)
    h.face([c + w.n * .036 + (w.d * math.cos(TAU * k / 8) + Z * math.sin(TAU * k / 8)) * (r * .25) for k in range(8)],
           'gold', 1.22, w.n)

def belfry_arch_spandrel(w, u0, u1, v_spring, v_top, thick=.32):
    """Carved stone arch spanning between two belfry corner piers (leaves arch opening transparent!)."""
    um = (u0 + u1) / 2
    hw = (u1 - u0) / 2
    arch_h = (v_top - v_spring) * .76
    pts = pointed_arch_pts(um, v_spring, hw, arch_h, 4)
    a = w.at
    # Front and back spandrel triangles + underside soffit of the arch!
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        # Outer face spandrel
        h.quad([a(x0, y0, 0), a(x1, y1, 0), a(x1, v_top, 0), a(x0, v_top, 0)], 'sand', .98, w.n)
        # Inner face spandrel
        h.quad([a(x1, y1, -thick), a(x0, y0, -thick), a(x0, v_top, -thick), a(x1, v_top, -thick)], 'sand', .72, -w.n)
        # Underside soffit of arch
        seg = Vector((x1 - x0, y1 - y0))
        soff_n = (w.d * seg.y - Z * seg.x).normalized()
        if soff_n.z > 0:
            soff_n = -soff_n
        h.quad([a(x0, y0, 0), a(x0, y0, -thick), a(x1, y1, -thick), a(x1, y1, 0)], 'stone', .78, soff_n)
        # Subtle stone arch hood molding on outer face
        nx = (x0 + x1) / 2 - um
        ny = (y0 + y1) / 2 - v_spring
        out_m = (w.d * nx + Z * ny).normalized()
        h.quad([a(x0, y0, .035), a(x1, y1, .035),
                a(x1, y1, .035) + out_m * .065, a(x0, y0, .035) + out_m * .065],
               'stone', 1.06, w.n)

def warm_wall_lamp(w, u, v):
    """Iron wall bracket lantern glowing warm golden even in daylight."""
    h.bar(w.at(u, v, 0), w.at(u, v, .22), .018, 'iron', .85, 5)
    h.bar(w.at(u, v - .12, 0), w.at(u, v, .16), .014, 'iron', .85, 4)
    c = w.at(u, v - .11, .22)
    h.block(c - Z * .06, (.11, .11, .14), 'gold', 0, 1.46)
    h.solid(c + Z * .01, (.05, .05, .06), 'cloth', lambda d: 1.42)
    h.block(c + Z * .08, (.15, .15, .035), 'iron', 0, .82)
    h.block(c - Z * .085, (.13, .13, .025), 'iron', 0, .82)

# =============================================================================
# 1. NAVE (โถงหลักหินทราย ยาวตามแกน Y)
# =============================================================================
NX0, NX1 = -1.80, 0.78      # width 2.58, center X = -0.51
NY0, NY1 = -1.35, 2.45      # length 3.80
NZ1 = 2.46
NRIDGE = 4.32

NAVE = h.stone_box(NX0, NX1, NY0, NY1, 0, NZ1, 'sand', 5, 'stone')
# Stone plinth & eaves cornice molding around nave
for w in NAVE:
    h.slab(w, -.04, w.L + .04, -.02, .26, 0, .06, 'stone', .90)
    h.slab(w, -.05, w.L + .05, NZ1 - .13, NZ1 + .02, 0, .07, 'stone', 1.04)

h.gable(NX0, NX1, NY0, NY1, NZ1, NRIDGE, 'y', .22, .14, .05, 'roof', 'sand', (1, 1), 'stone')

# Left nave wall (NAVE[3], -X): 4 stepped buttresses + 3 tall pointed stained-glass lancets
for u_but in (.14, 1.32, 2.50, 3.66):
    stepped_buttress(NAVE[3], u_but, 2.30, .28, .34)
for u_win in (.73, 1.91, 3.08):
    stained_lancet(NAVE[3], u_win, .56, .54, 1.48, True, True)

# Right nave wall (NAVE[1], +X): behind the corner tower (Y = 0.10..2.45 => u = 1.45..3.80)
for u_but in (1.58, 2.66, 3.66):
    stepped_buttress(NAVE[1], u_but, 2.30, .28, .34)
for u_win in (2.12, 3.16):
    stained_lancet(NAVE[1], u_win, .56, .54, 1.48, True, True)

# Back chancel wall (NAVE[2], +Y): 2 corner buttresses + grand altar stained-glass window + rose oculus
for u_but in (.18, NAVE[2].L - .18):
    stepped_buttress(NAVE[2], u_but, 2.32, .28, .32)
stained_lancet(NAVE[2], NAVE[2].L / 2, .56, .78, 1.56, True, True)
rose_window(h.gables[-1], NAVE[2].L / 2, .56, .34)
# Back gable peak golden sun crest (replaces cross in G012)
h.block(((NX0 + NX1) / 2, NY1 + .04, NRIDGE + .02), (.24, .22, .14), 'stone', 0, 1.04)
sun_finial((NX0 + NX1) / 2, NY1 + .04, NRIDGE + .12, .07, .19, .14)

# Front nave gable rose window cleanly above porch roof peak
rose_window(h.gables[0], NAVE[0].L / 2, .92, .27)

# =============================================================================
# 2. CORNER BELL TOWER (หอระฆังสี่เหลี่ยมมุมหน้าขวา)
# =============================================================================
TX0, TX1 = 0.25, 1.85       # 1.60 x 1.60 square, center (1.05, -0.70)
TY0, TY1 = -1.50, 0.10
TCX, TCY = (TX0 + TX1) / 2, (TY0 + TY1) / 2
TZ_BELFRY = 3.92
TZ_TOP = 5.38

TOWER = h.stone_box(TX0, TX1, TY0, TY1, 0, TZ_BELFRY, 'sand', 5, 'stone')
# Base plinth & two carved stone stringcourses
for w in TOWER:
    h.slab(w, -.05, w.L + .05, -.02, .30, 0, .07, 'stone', .90)
    h.slab(w, -.08, w.L + .08, 2.34, 2.48, 0, .09, 'stone', 1.04)
    h.slab(w, -.10, w.L + .10, TZ_BELFRY - .15, TZ_BELFRY + .02, 0, .11, 'stone', 1.06)

# Exposed corner buttresses at base of tower (+X,-Y and +X,+Y) for Gothic weight
stepped_buttress(TOWER[0], TOWER[0].L - .14, 2.26, .24, .26)
stepped_buttress(TOWER[1], .14, 2.26, .24, .26)
stepped_buttress(TOWER[1], TOWER[1].L - .14, 2.26, .24, .26)

# Tower mid-level & lower pointed lancet windows (back window shifted to outer +X clear of nave roof)
stained_lancet(TOWER[0], TOWER[0].L / 2, 2.66, .34, .92, False, True)
stained_lancet(TOWER[1], TOWER[1].L / 2, 2.66, .34, .92, False, True)
stained_lancet(TOWER[2], .60, 2.86, .28, .76, False, True)
stained_lancet(TOWER[0], TOWER[0].L / 2, .88, .32, .92, False, True)
stained_lancet(TOWER[1], TOWER[1].L / 2, .88, .32, .92, False, True)

# Open Arched Belfry (4 corner piers + 4 stone arch spandrels + low sill + cornice)
PIER = 0.34
BELF_W = h.sides(TX0, TX1, TY0, TY1, TZ_BELFRY)
h.block((TCX, TCY, TZ_BELFRY), (TX1 - TX0 - .04, TY1 - TY0 - .04, .10), 'stone', 0, .62)
for px in (TX0 + PIER / 2, TX1 - PIER / 2):
    for py in (TY0 + PIER / 2, TY1 - PIER / 2):
        h.block((px, py, TZ_BELFRY), (PIER, PIER, TZ_TOP - TZ_BELFRY - .12), 'sand', 0, .96)
for w in BELF_W:
    # Low stone balustrade sill at bottom of belfry arch
    h.slab(w, PIER - .02, w.L - PIER + .02, 0, .18, -.28, .04, 'stone', .98)
    # Pointed stone arch spanning between piers (leaves arched opening open!)
    belfry_arch_spandrel(w, PIER, w.L - PIER, .78, TZ_TOP - TZ_BELFRY - .12, PIER)

# Upper cornice capping belfry
h.block((TCX, TCY, TZ_TOP - .14), (TX1 - TX0 + .18, TY1 - TY0 + .18, .15), 'stone', 0, 1.06)
h.block((TCX, TCY, TZ_TOP + .01), (TX1 - TX0 + .08, TY1 - TY0 + .08, .08), 'sand', 0, 1.00)

# Gleaming Golden Bell hanging clearly inside open arched belfry!
h.bar((TX0 + .16, TCY, TZ_TOP - .30), (TX1 - .16, TCY, TZ_TOP - .30), .058, 'timber', .85, 6)
h.block((TCX, TCY, TZ_TOP - .40), (.32, .16, .16), 'timber', 0, .82)  # headstock yoke
h.limb([(TCX, TCY, TZ_BELFRY + .24), (TCX, TCY, TZ_BELFRY + .36),
        (TCX, TCY, TZ_BELFRY + .58), (TCX, TCY, TZ_BELFRY + .80),
        (TCX, TCY, TZ_BELFRY + .92)],
       [.41, .33, .28, .25, .14], 'gold', 14, 1.12)
h.solid((TCX, TCY, TZ_BELFRY + .21), .075, 'iron', lambda d: .75)     # iron clapper
h.bar((TCX + .14, TCY, TZ_BELFRY + .08), (TCX + .14, TCY, TZ_TOP - .32), .018, 'hay', .90, 4)  # bell rope

# 4 proud sandstone corner pinnacles + tall 4-sided flared slate spire + radiant golden sun finial
for px in (TX0 + .10, TX1 - .10):
    for py in (TY0 + .10, TY1 - .10):
        pinnacle(px, py, TZ_TOP + .09, .30, .68, .24)

chapel_spire(TCX, TCY, .64, TZ_TOP + .08, 8.35, 4, .08, 'roof', math.pi / 4, .14)
sun_finial(TCX, TCY, 8.35, .11, .31, .28)

# =============================================================================
# 3. FRONT GABLED PORCH & STEPS (ซุ้มประตูหน้าจั่วและบันไดหิน 3 ขั้น)
# =============================================================================
PX0, PX1 = -1.16, 0.14      # width 1.30, center X = -0.51 (aligned with nave)
PY0, PY1 = -2.20, -1.30
PZ1 = 1.98
PRIDGE = 2.90

PORCH = h.stone_box(PX0, PX1, PY0, PY1, 0, PZ1, 'sand', 4, 'stone')
for w in (PORCH[0], PORCH[1], PORCH[3]):
    h.slab(w, -.03, w.L + .03, -.02, .24, 0, .05, 'stone', .90)
h.gable(PX0, PX1, PY0, PY1, PZ1, PRIDGE, 'y', .14, .12, .02, 'roof', 'sand', (1, 0), 'stone')
# Small stone & gold bud at porch gable peak (clear of front rose window)
h.block(((PX0 + PX1) / 2, PY0 - .02, PRIDGE + .02), (.14, .14, .10), 'stone', 0, 1.05)
h.solid(((PX0 + PX1) / 2, PY0 - .02, PRIDGE + .16), .050, 'gold', lambda d: 1.25)

# Grand arched double wooden door with center seam + iron bands + twin warm wall lamps
h.door(PORCH[0], (PX1 - PX0) / 2, .84, 1.48, 'stone', False, True)
h.slab(PORCH[0], (PX1 - PX0) / 2 - .015, (PX1 - PX0) / 2 + .015, .02, 1.44, .032, .048, 'timber', .55)
warm_wall_lamp(PORCH[0], .13, 1.36)
warm_wall_lamp(PORCH[0], (PX1 - PX0) - .13, 1.36)

# 3 wide stone steps descending from porch front
for i in range(3):
    sy0 = PY0 - .20 * (i + 1)
    sw = (PX1 - PX0) + .12 + .14 * i
    h.block(((PX0 + PX1) / 2, (PY0 + sy0) / 2, 0), (sw, .20 * (i + 1) + .04, .24 - .075 * i),
            'stone', 0, 1.03 - .03 * i)

# =============================================================================
# 4. STORYTELLING PROPS & GREENERY (ของเล่าเรื่อง + เถาวัลย์ + พุ่มดอกไม้)
# =============================================================================
# Twin sanctuary stone lantern pillars flanking front approach (keeps classic chapel cue)
for lx in (-1.66, 0.64):
    ly = -2.54
    h.block((lx, ly, 0), (.32, .32, .12), 'stone', .12, .96)
    h.limb([(lx, ly, .10), (lx, ly, .68)], [.095, .072], 'sand', 7, .96)
    h.block((lx, ly, .68), (.24, .24, .06), 'stone', 0, 1.04)
    h.block((lx, ly, .74), (.12, .12, .14), 'gold', 0, 1.46)
    h.solid((lx, ly, .81), (.05, .05, .055), 'cloth', lambda d: 1.42)
    h.block((lx, ly, .88), (.20, .20, .04), 'iron', 0, .82)
    h.solid((lx, ly, .94), .035, 'gold', lambda d: 1.2)

# Small carved stone bench tucked beside front-right bell tower
h.block((1.12, -1.94, 0), (.76, .28, .28), 'stone', 0, .95)
h.block((1.12, -1.94, .28), (.84, .34, .07), 'sand', 0, 1.04)

# Climbing ivy along buttresses, porch corner, and back chancel
h.ivy(NAVE[3], .32, 2.35, .36, 4, .070)
h.ivy(NAVE[3], 3.40, 2.20, .35, 4, .070)
h.ivy(TOWER[0], .26, 2.90, .22, 3, .070)
h.ivy(NAVE[1], 1.75, 2.25, .30, 3, .070)
h.ivy(NAVE[2], .48, 2.35, .38, 4, .070)

# Soft pastel flowering shrubs (white/cream & soft pink blossoms echoing G012 garden mood)
for sx, sy, sr, bl, col in (
    (-1.95, -1.55, .24, 14, 'plaster'),
    (-2.05,  2.20, .22, 12, 'bloom'),
    ( 1.98,  0.28, .24, 14, 'plaster'),
    ( 1.05,  2.42, .22, 12, 'bloom'),
):
    h.shrub(sx, sy, sr, bl, col)

h.done()
