# --- watchtower, 2 x 2 (G012 top-center): flared round stone tower, wrap-around wooden balcony
#     with diagonal braces, octagonal lookout room, flared blue-slate conical roof, side stone
#     staircase with tucked annex, climbing ivy, and watchtower fire brazier + torches
ROOF = '5a7080'
SHUTTER = '485c6a'

h = House('h_watchtower')

CX, CY = -0.16, 0.04
R_BASE = 1.26
R_SHAFT = 1.04
Z_BALC = 3.05
Z_EAVE = 4.92
Z_PEAK = 7.38
N_ROUND = 12
N_OCT = 8
TURN_OCT = math.pi / N_OCT
TURN_RND = math.pi / N_ROUND

c = Vector((CX, CY, 0.0))


def arch_window(w, u, v, a=0.28, ht=0.44, frame='stone'):
    """Small arched medieval stone lookout window with warm glowing glass & stone sill."""
    n = 5
    ring = [(math.cos(math.pi * i / n), math.sin(math.pi * i / n)) for i in range(n + 1)]
    b = v + ht - a / 2
    r_val = R.random()
    h.face([w.at(u - a / 2, v, 0.032), w.at(u + a / 2, v, 0.032)] +
           [w.at(u + cx * a / 2, b + cy * a / 2, 0.032) for cx, cy in ring],
           'glass', 0.92, w.n, r_val)
    h.slab(w, u - 0.015, u + 0.015, v, b + a / 2, 0.035, 0.052, 'timber', 0.85)
    for (cx, cy), (cx2, cy2) in zip(ring, ring[1:]):
        q = [(a / 2, cx, cy), (a / 2, cx2, cy2), (a / 2 + 0.085, cx2, cy2), (a / 2 + 0.085, cx, cy)]
        h.quad([w.at(u + x * m, b + y * m, 0.055) for m, x, y in q], frame, R.uniform(0.88, 1.06), w.n)
    for d in (-1, 1):
        h.slab(w, min(u + d * a / 2, u + d * (a / 2 + 0.075)),
               max(u + d * a / 2, u + d * (a / 2 + 0.075)), v, b, 0.0, 0.055, frame, 0.95)
    h.slab(w, u - a / 2 - 0.095, u + a / 2 + 0.095, v - 0.075, v, 0.0, 0.095, frame, 1.04)


def fire_brazier(x, y, z):
    """Forged-iron watchtower signal fire brazier with bright golden-orange flames."""
    h.limb([(x, y, z), (x, y, z + 0.24)], [0.050, 0.042], 'iron', 6, 0.85)
    for k in range(3):
        a = TAU * k / 3 + 0.4
        h.bar((x + 0.13 * math.cos(a), y + 0.13 * math.sin(a), z - 0.02),
              (x + 0.03 * math.cos(a), y + 0.03 * math.sin(a), z + 0.20), 0.022, 'iron')
    # Compact iron fire bowl + 6 forged cage ribs
    h.limb([(x, y, z + 0.22), (x, y, z + 0.40)], [0.14, 0.24], 'iron', 7, 0.82)
    for k in range(6):
        a = TAU * k / 6
        h.bar((x + 0.15 * math.cos(a), y + 0.15 * math.sin(a), z + 0.24),
              (x + 0.25 * math.cos(a), y + 0.25 * math.sin(a), z + 0.44), 0.015, 'iron')
    h.limb([(x, y, z + 0.42), (x, y, z + 0.46)], [0.25, 0.25], 'iron', 7, 0.90)
    # Bright glowing coal bed (warm red) & vibrant sunlit golden flame tongues!
    h.solid((x, y, z + 0.43), (0.21, 0.21, 0.11), 'cloth', lambda d: 1.42, ICO1, 0.14)
    h.solid((x, y, z + 0.54), (0.17, 0.17, 0.20), 'gold', lambda d: 1.48, ICO1, 0.22)
    for dx, dy, h_tip, rad, col in (
        (-0.07, -0.05, 0.28, 0.075, 'gold'),
        (0.07, -0.04, 0.25, 0.070, 'cloth'),
        (0.00, 0.05, 0.34, 0.082, 'gold'),
        (-0.02, -0.01, 0.40, 0.055, 'gold'),
    ):
        h.limb([(x + dx, y + dy, z + 0.48), (x + dx * 0.4, y + dy * 0.4, z + 0.48 + h_tip)],
               [rad, 0.008], col, 5, 1.48)


def wall_torch(w, u, v):
    """Iron wall sconce torch with warm golden flame tip."""
    h.bar(w.at(u, v - 0.05, 0.0), w.at(u, v + 0.04, 0.18), 0.018, 'iron')
    h.bar(w.at(u, v - 0.14, 0.15), w.at(u, v + 0.16, 0.23), 0.022, 'timber')
    tip = w.at(u, v + 0.20, 0.24)
    h.solid(tip, (0.052, 0.052, 0.065), 'cloth', lambda d: 1.42, ICO1, 0.16)
    h.solid(tip + Z * 0.05, (0.040, 0.040, 0.072), 'gold', lambda d: 1.48, ICO1, 0.15)


# ==============================================================================
# 1. FLARED ROUND STONE TOWER BASE & SHAFT (z = 0.0 .. 3.08)
# ==============================================================================
band(h, CX, CY, R_BASE - 0.02, -0.06, 0.24, 0.07, N_ROUND, 'stone', TURN_RND)

for k in range(N_ROUND):
    a = TURN_RND + TAU * k / N_ROUND
    b = TURN_RND + TAU * (k + 1) / N_ROUND
    ca, sa = math.cos(a), math.sin(a)
    cb, sb = math.cos(b), math.sin(b)
    mid_a = (a + b) / 2
    nrm = Vector((math.cos(mid_a), math.sin(mid_a), 0.20)).normalized()
    p0 = c + Vector((R_BASE * ca, R_BASE * sa, -0.10))
    p1 = c + Vector((R_BASE * cb, R_BASE * sb, -0.10))
    p2 = c + Vector((R_SHAFT * cb, R_SHAFT * sb, 1.04))
    p3 = c + Vector((R_SHAFT * ca, R_SHAFT * sa, 1.04))
    h.quad([p0, p1, p2, p3], 'sand', [0.70, 0.70, 0.94, 0.94], nrm)
    for row_f, col_f in ((0.30, 0.32), (0.66, 0.70)):
        q = p0.lerp(p1, col_f).lerp(p3.lerp(p2, col_f), row_f) + nrm * 0.025
        h.block((q.x, q.y, q.z), (0.10, 0.28, 0.16), 'stone' if (k + int(row_f * 10)) % 2 else 'sand',
                mid_a, R.uniform(0.84, 1.04))

# Main round stone shaft (z = 0.96 .. 3.08)
T_LOW = tower(h, CX, CY, R_SHAFT, 0.96, Z_BALC + 0.04, N_ROUND, 'sand', 4, 0.98, TURN_RND)
# Subtle horizontal stone trim belt & corbel collar under balcony
band(h, CX, CY, R_SHAFT, 0.98, 0.10, 0.06, N_ROUND, 'stone', TURN_RND)
band(h, CX, CY, R_SHAFT, Z_BALC - 0.16, 0.16, 0.10, N_ROUND, 'stone', TURN_RND)

# Front arched wooden door portal protruding cleanly through the flared base (-Y front!)
# Built on a flat stone portal frame at y = CY - R_SHAFT - 0.14 so door sits flush on ground
PORTAL_W = 0.96
portal_front = Side((CX - PORTAL_W / 2, CY - R_SHAFT - 0.16), (1, 0), PORTAL_W, 0.0)
# Portal stone surround box connecting seamlessly back into round tower
h.stone_box(CX - PORTAL_W / 2 - 0.06, CX + PORTAL_W / 2 + 0.06,
            CY - R_SHAFT - 0.16, CY - R_SHAFT + 0.24, 0.0, 1.48, 'stone', 2, 'sand')
# Sloped stone cap over door portal
p_top_l = Vector((CX - PORTAL_W / 2 - 0.10, CY - R_SHAFT - 0.20, 1.46))
p_top_r = Vector((CX + PORTAL_W / 2 + 0.10, CY - R_SHAFT - 0.20, 1.46))
p_bk_l = Vector((CX - PORTAL_W / 2 - 0.08, CY - R_SHAFT + 0.12, 1.62))
p_bk_r = Vector((CX + PORTAL_W / 2 + 0.08, CY - R_SHAFT + 0.12, 1.62))
h.quad([p_top_l, p_top_r, p_bk_r, p_bk_l], 'stone', 1.06, Vector((0, -0.45, 0.9)).normalized())
h.door(portal_front, PORTAL_W / 2, 0.68, 1.24, 'stone', True, True, 'door')
# Two iron wall torches flanking the front entrance!
wall_torch(portal_front, 0.06, 1.05)
wall_torch(portal_front, PORTAL_W - 0.06, 1.05)

# Small mid-tower arched windows / arrow slits on round shaft (z = 1.65..2.25)
# Facet indices for N_ROUND=12, TURN=pi/12: 8=-Y(front), 11=+X, 2=+Y, 5=-X
arch_window(T_LOW[8], T_LOW[8].L / 2, 1.12, 0.26, 0.42, 'stone')   # above front door (z ~ 2.08)
h.slit(T_LOW[5], T_LOW[5].L / 2, 0.85, 0.15, 0.44, 'stone')        # left flank
h.slit(T_LOW[2], T_LOW[2].L / 2, 1.05, 0.15, 0.44, 'stone')        # back flank
h.slit(T_LOW[7], T_LOW[7].L / 2, 0.55, 0.14, 0.38, 'stone')        # front-left lower


# ==============================================================================
# 2. OCTAGONAL UPPER WATCH CHAMBER (z = 3.05 .. 4.95)
# ==============================================================================
R_OCT = 1.08
T_UP = tower(h, CX, CY, R_OCT, Z_BALC, Z_EAVE + 0.04, N_OCT, 'sand', 3, 1.02, TURN_OCT)
band(h, CX, CY, R_OCT, 3.92, 0.10, 0.065, N_OCT, 'stone', TURN_OCT)
band(h, CX, CY, R_OCT, Z_EAVE - 0.14, 0.14, 0.12, N_OCT, 'stone', TURN_OCT)

# Small arched lookout windows on all 7 exposed octagonal upper facets
for k in range(N_OCT):
    if k == 0:
        continue
    w = T_UP[k]
    arch_window(w, w.L / 2, 1.12, 0.28, 0.42, 'stone')
# Lower gallery doorway/window peeking behind wooden balustrade
arch_window(T_UP[5], T_UP[5].L / 2, 0.16, 0.30, 0.58, 'stone')
arch_window(T_UP[4], T_UP[4].L / 2, 0.16, 0.28, 0.52, 'stone')


# ==============================================================================
# 3. WRAP-AROUND WOODEN BALCONY / GALLERY WITH DIAGONAL BRACES (z = 3.05 .. 3.88)
# ==============================================================================
R_BALC = 1.48
R_BALC_CORNER = R_BALC / math.cos(TURN_OCT)
h.face([c + Vector((R_BALC_CORNER * math.cos(TURN_OCT + TAU * k / N_OCT),
                    R_BALC_CORNER * math.sin(TURN_OCT + TAU * k / N_OCT), Z_BALC + 0.08)) for k in range(N_OCT)],
       'plank', 0.88, Z)
h.face([c + Vector((R_BALC_CORNER * math.cos(TURN_OCT + TAU * k / N_OCT),
                    R_BALC_CORNER * math.sin(TURN_OCT + TAU * k / N_OCT), Z_BALC - 0.06)) for k in reversed(range(N_OCT))],
       'timber', 0.45, -Z)

for k in range(N_OCT):
    a = TURN_OCT + TAU * k / N_OCT
    b = TURN_OCT + TAU * (k + 1) / N_OCT
    A = c + Vector((R_BALC_CORNER * math.cos(a), R_BALC_CORNER * math.sin(a), 0.0))
    B = c + Vector((R_BALC_CORNER * math.cos(b), R_BALC_CORNER * math.sin(b), 0.0))
    nrm = (Vector((math.cos(a), math.sin(a), 0)) + Vector((math.cos(b), math.sin(b), 0))).normalized()
    h.quad([A + Z * (Z_BALC - 0.06), B + Z * (Z_BALC - 0.06), B + Z * (Z_BALC + 0.10), A + Z * (Z_BALC + 0.10)],
           'timber', 0.85, nrm)
    # Diagonal corbel braces under every corner & midpoint
    wa = c + Vector((R_SHAFT * 0.96 * math.cos(a), R_SHAFT * 0.96 * math.sin(a), Z_BALC - 0.64))
    h.bar(wa, A + Z * (Z_BALC - 0.04), 0.052, 'timber')
    M = A.lerp(B, 0.5)
    wm = c + Vector((R_SHAFT * 0.96 * nrm.x, R_SHAFT * 0.96 * nrm.y, Z_BALC - 0.56))
    h.bar(wm, M + Z * (Z_BALC - 0.04), 0.044, 'timber')
    # Full continuous balustrade merging neatly into stair annex on both front & back
    if k != 0:
        h.bar(A + Z * (Z_BALC - 0.06), A + Z * (Z_BALC + 0.80), 0.055, 'timber')
    h.bar(A + Z * (Z_BALC + 0.78), B + Z * (Z_BALC + 0.78), 0.052, 'timber')
    h.bar(A + Z * (Z_BALC + 0.20), B + Z * (Z_BALC + 0.20), 0.030, 'timber')
    for j in range(1, 4):
        P = A.lerp(B, j / 4.0)
        h.bar(P + Z * (Z_BALC + 0.12), P + Z * (Z_BALC + 0.76), 0.028, 'plank')

# Front guard banner hanging from the front (-Y) balcony rail!
a5 = TURN_OCT + TAU * 5 / N_OCT
b5 = TURN_OCT + TAU * 6 / N_OCT
A5 = c + Vector((R_BALC_CORNER * math.cos(a5), R_BALC_CORNER * math.sin(a5), 0.0))
B5 = c + Vector((R_BALC_CORNER * math.cos(b5), R_BALC_CORNER * math.sin(b5), 0.0))
balc_front = Side(A5.xy, (B5 - A5).xy, (B5 - A5).length, Z_BALC)
h.banner(balc_front, balc_front.L / 2, 0.68, 0.48, 0.92, 'cloth')

# Prominent Watchtower Fire Brazier mounted on front-left balcony corner!
braz_a = TURN_OCT + TAU * 5 / N_OCT
BR_X = CX + (R_BALC_CORNER + 0.06) * math.cos(braz_a)
BR_Y = CY + (R_BALC_CORNER + 0.06) * math.sin(braz_a)
h.bar((CX + R_BALC * 0.82 * math.cos(braz_a), CY + R_BALC * 0.82 * math.sin(braz_a), Z_BALC + 0.35),
      (BR_X, BR_Y, Z_BALC + 0.80), 0.036, 'iron')
h.block((BR_X, BR_Y, Z_BALC + 0.76), (0.28, 0.28, 0.08), 'iron', braz_a, 0.85)
fire_brazier(BR_X, BR_Y, Z_BALC + 0.84)


# ==============================================================================
# 4. TALL FLARED CONICAL BLUE-SLATE ROOF + HIP RIBS + CHIMNEY (z = 4.92 .. 7.78)
# ==============================================================================
h.spire(CX, CY, R_OCT, Z_EAVE, Z_PEAK, N_OCT, 0.26, 'roof', TURN_OCT, 0.18)
R0_ROOF = (R_OCT + 0.26) / math.cos(TURN_OCT)
for k in range(N_OCT):
    ang = TURN_OCT + TAU * k / N_OCT
    dir_v = Vector((math.cos(ang), math.sin(ang), 0.0))
    pts = []
    for i in range(5):
        v = i / 4.0
        q = (1.0 - v) + 0.18 * (1.0 - v) ** 4
        pts.append(c + dir_v * (R0_ROOF * q + 0.012) + Z * (Z_EAVE + (Z_PEAK - Z_EAVE) * v))
    h.limb(pts, [0.036, 0.030, 0.024, 0.019, 0.014], 'roof', 4, 0.74)

h.chimney(CX + 0.62, CY + 0.50, 4.90, 6.82, 0.34, 'stone')


# ==============================================================================
# 5. TUCKED RIGHT-SIDE STONE STAIRCASE + LANDING + COMPACT ANNEX (G012)
# ==============================================================================
SX0, SX1, SY0, SY1 = CX + 0.74, CX + 1.54, CY - 0.05, CY + 0.80
ST_LOW = h.stone_box(SX0, SX1, SY0, SY1, 0.0, 1.65, 'stone', 3, 'sand')
ST_UP = h.timber_box(SX0, SX1, SY0, SY1, 1.65, 3.55, 0.72)
z_low_r, z_hi_r = 3.55, 4.28
h.face([(SX0, SY0, z_low_r), (SX1, SY0, z_low_r), (SX0, SY0, z_hi_r)], 'plaster', 0.90, Vector((0, -1, 0)))
h.face([(SX1, SY1, z_low_r), (SX0, SY1, z_low_r), (SX0, SY1, z_hi_r)], 'plaster', 0.86, Vector((0, 1, 0)))
h.bar((SX0, SY0 - 0.02, z_hi_r), (SX1, SY0 - 0.02, z_low_r), 0.048, 'timber')
h.bar((SX0, SY1 + 0.02, z_hi_r), (SX1, SY1 + 0.02, z_low_r), 0.048, 'timber')
annex_wall = Side((SX0, SY0), (0, 1), SY1 - SY0, 1.65)
h.shed(annex_wall, -0.06, annex_wall.L + 0.06, 1.86, 2.66, (SX1 - SX0) + 0.18, 'roof', False)
h.door(ST_UP[0], ST_UP[0].L * 0.52, 0.48, 1.06, 'timber', False, True, 'door')
h.window(ST_UP[1], ST_UP[1].L * 0.50, 0.78, 0.34, 0.48, False, False, False, 'timber')
h.slit(ST_LOW[1], ST_LOW[1].L * 0.50, 0.35, 0.22, 0.58, 'stone')

N_STEPS = 8
Y_BOT = SY0 - 1.16
for i in range(N_STEPS):
    t0 = i / N_STEPS
    t1 = (i + 1) / N_STEPS
    y0 = Y_BOT + (SY0 - Y_BOT) * t0
    y1 = Y_BOT + (SY0 - Y_BOT) * t1
    zh = 1.65 * t1
    h.block(((SX0 + SX1) / 2, (y0 + y1) / 2, 0.0), (SX1 - SX0, abs(y1 - y0) + 0.02, zh),
            'sand' if i % 2 else 'stone', 0.0, 0.90 + 0.08 * (i % 2))
rx = SX1 - 0.05
h.bar((rx, Y_BOT + 0.06, 0.15), (rx, Y_BOT + 0.06, 0.92), 0.048, 'timber')
h.bar((rx, (Y_BOT + SY0) / 2, 0.85), (rx, (Y_BOT + SY0) / 2, 1.62), 0.044, 'timber')
h.bar((rx, SY0 - 0.04, 1.55), (rx, SY0 - 0.04, 2.38), 0.048, 'timber')
h.bar((rx, Y_BOT + 0.04, 0.90), (rx, SY0 - 0.02, 2.36), 0.046, 'timber')
h.bar((rx, Y_BOT + 0.04, 0.56), (rx, SY0 - 0.02, 2.02), 0.026, 'timber')
for j in range(1, 5):
    f = j / 5.0
    py = Y_BOT + 0.05 + (SY0 - Y_BOT - 0.08) * f
    pz = 0.20 + 1.45 * f
    h.bar((rx, py, pz), (rx, py, pz + 0.68), 0.022, 'plank')


# ==============================================================================
# 6. CLIMBING IVY ("เถาวัลย์เลื้อยครึ่งหอ") & WATCHTOWER STORY PROPS
# ==============================================================================
# Lush painterly ivy creeping halfway up the left & front-left stone walls (bolder leaves, trim tris!)
for k_idx, h_ivy, vines in ((7, 2.0, 3), (6, 2.1, 3), (5, 1.8, 2), (4, 1.6, 2)):
    h.ivy(T_LOW[k_idx], T_LOW[k_idx].L * 0.5, h_ivy, 0.28, vines, 0.072)
# Compact base shrubs hugging the stone foot (zero ground plane!)
h.shrub(CX - 1.32, CY - 0.62, 0.21, 5, 'gold')
h.shrub(CX - 1.24, CY + 0.72, 0.20, 4, 'bloom')

# Guard props at base: 2 leaning iron-tipped spears beside front-left wall + barrel & crate
for dx, dy, top_dx in ((-1.18, -0.78, -0.94), (-1.28, -0.58, -1.00)):
    h.bar((CX + dx, CY + dy, 0.0), (CX + top_dx, CY + dy + 0.10, 1.62), 0.024, 'plank')
    h.limb([(CX + top_dx, CY + dy + 0.10, 1.58),
            (CX + top_dx + 0.04, CY + dy + 0.12, 1.82)], [0.046, 0.004], 'iron', 4, 1.05)

h.barrel(CX + 0.66, CY - 1.28, 0.19, 0.44)
crate(h, CX + 0.22, CY + 1.38, 0.0, 0.38, 0.25)

h.done()
