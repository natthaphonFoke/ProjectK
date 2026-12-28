# --- tavern, 3 x 3 (G012 bottom-left): brick-red roofed medieval inn with front-left cream
#     round corner tower, 2-story plaster/half-timber hall, front wooden balcony over arched
#     double door, right projecting bay window, left 1-story annex, climbing roses, 2 warm
#     wall lamps, ale barrels, hanging tavern sign, and 1 outdoor table & benches set
ROOF = 'b05a42'
SHUTTER = '5d6e56'

h = House('h_tavern')


def arch_win(w, u, v, a=0.38, ht=0.58, frame='stone', flowers=False):
    """Arched medieval tavern window with stone/timber surround, cross mullions & optional flower box."""
    n = 5
    ring = [(math.cos(math.pi * i / n), math.sin(math.pi * i / n)) for i in range(n + 1)]
    b = v + ht - a / 2
    h.face([w.at(u - a / 2, v, 0.035), w.at(u + a / 2, v, 0.035)] +
           [w.at(u + cx * a / 2, b + cy * a / 2, 0.035) for cx, cy in ring],
           'glass', 0.90, w.n, R.random())
    h.slab(w, u - 0.015, u + 0.015, v, b + a / 2, 0.038, 0.055, 'timber', 0.88)
    h.slab(w, u - a / 2, u + a / 2, v + ht * 0.48 - 0.014, v + ht * 0.48 + 0.014, 0.038, 0.055, 'timber', 0.88)
    for (cx, cy), (cx2, cy2) in zip(ring, ring[1:]):
        q = [(a / 2, cx, cy), (a / 2, cx2, cy2), (a / 2 + 0.085, cx2, cy2), (a / 2 + 0.085, cx, cy)]
        h.quad([w.at(u + x * m, b + y * m, 0.058) for m, x, y in q], frame, R.uniform(0.88, 1.06), w.n)
    for d in (-1, 1):
        h.slab(w, min(u + d * a / 2, u + d * (a / 2 + 0.075)),
               max(u + d * a / 2, u + d * (a / 2 + 0.075)), v, b, 0.0, 0.058, frame, 0.96)
    h.slab(w, u - a / 2 - 0.095, u + a / 2 + 0.095, v - 0.08, v, 0.0, 0.10, frame, 1.04)
    if flowers:
        h.slab(w, u - a / 2 - 0.06, u + a / 2 + 0.06, v - 0.17, v - 0.04, 0.03, 0.17, 'timber', 0.86)
        for i in range(11):
            p = w.at(u + R.uniform(-a / 2 - 0.04, a / 2 + 0.04), v + R.uniform(-0.07, 0.08), R.uniform(0.09, 0.19))
            h.dab(p, w.n + Z * 0.6, R.uniform(0.042, 0.065), 0.045,
                  R.choice(['leaf', 'leaf', 'bloom', 'bloom', 'gold']), R.uniform(0.85, 1.08), w.n + Z * 0.5)


def warm_lamp(w, u, v):
    """Forged-iron tavern lantern glowing warm gold in daylight."""
    h.bar(w.at(u, v, 0.0), w.at(u, v, 0.24), 0.018, 'iron')
    h.bar(w.at(u, v - 0.14, 0.0), w.at(u, v, 0.14), 0.014, 'iron')
    c_l = w.at(u, v - 0.13, 0.24)
    h.block(c_l - Z * 0.08, (0.12, 0.12, 0.16), 'gold', 0.0, 1.45)
    h.block(c_l + Z * 0.08, (0.17, 0.17, 0.04), 'iron', 0.0, 0.85)
    h.block(c_l - Z * 0.10, (0.15, 0.15, 0.03), 'iron', 0.0, 0.82)
    h.solid(c_l + Z * 0.12, 0.035, 'iron')


def rose_vine(w, u, height, spread=0.42, vines=3):
    """Climbing greenery with pink/red rose blossoms wrapping tower walls."""
    h.ivy(w, u, height, spread, vines, 0.064)
    for _ in range(int(height * 4.5)):
        a = u + R.uniform(-spread * 0.9, spread * 0.9)
        b = R.uniform(0.25, height * 0.92)
        if 0.04 < a < w.L - 0.04:
            h.dab(w.at(a, b, R.uniform(0.055, 0.095)), w.n + Z * 0.3,
                  R.uniform(0.045, 0.068), 0.048, R.choice(['bloom', 'bloom', 'cloth']),
                  R.uniform(0.92, 1.12), w.n * 0.7 + Z * 0.5, None, 6, 0.25)


# ==============================================================================
# 1. MAIN 2-STORY TAVERN HALL (z = 0.0 .. 5.45)
# ==============================================================================
X0, X1, Y0, Y1 = -1.35, 1.95, -1.08, 1.68
Z1, Z2, Z_RIDGE = 1.68, 3.22, 5.45

B = h.sides(X0, X1, Y0, Y1, 0.0)
for w in B:
    h.sheet(w, Z1, 'plaster', (0.86, 1.0))
    h.slab(w, -0.05, w.L + 0.05, -0.06, 0.30, 0.0, 0.09, 'stone', 0.94)
    h.slab(w, -0.03, w.L + 0.03, Z1 - 0.10, Z1 + 0.02, 0.0, 0.06, 'timber', 0.90)
    for u_q in (0.04, w.L - 0.22):
        for k in range(4):
            h.slab(w, u_q, u_q + 0.18 + (0.06 if k % 2 else 0.0), 0.32 + k * 0.32, 0.56 + k * 0.32,
                   0.0, 0.045, 'sand', R.uniform(0.88, 1.02))

# Overhanging 2nd floor half-timbered body
W = h.timber_box(X0 - 0.10, X1 + 0.12, Y0 - 0.12, Y1 + 0.10, Z1, Z2, 0.84)
h.quad([(X0 - 0.10, Y0 - 0.12, Z1 - 0.01), (X1 + 0.12, Y0 - 0.12, Z1 - 0.01),
        (X1 + 0.12, Y1 + 0.10, Z1 - 0.01), (X0 - 0.10, Y1 + 0.10, Z1 - 0.01)], 'timber', 0.45, -Z)

# Steep brick-red main gable roof (ridge along X) + front & back dormers
h.gable(X0 - 0.10, X1 + 0.12, Y0 - 0.12, Y1 + 0.10, Z2, Z_RIDGE, 'x', 0.30, 0.26, 0.10, 'roof', 'timber')
h.dormer(0.32, Y0 - 0.05, 0.55, 3.68, 0.72, 0.54, False)
h.dormer(0.15, Y1 + 0.05, 0.45, 3.68, 0.68, 0.52, False)

# Ground floor openings: grand arched double wooden door + 2 warm lamps + ground windows
DOOR_U = 1.66  # x = 0.31, centered cleanly under front wooden balcony!
h.door(B[0], DOOR_U, 1.04, 1.44, 'stone', True, True, 'door')
# Center split seam + double iron handles to emphasize double tavern doors!
h.slab(B[0], DOOR_U - 0.016, DOOR_U + 0.016, 0.02, 1.40, 0.032, 0.050, 'timber', 0.75)
h.solid(B[0].at(DOOR_U - 0.12, 0.66, 0.085), 0.032, 'gold')
h.solid(B[0].at(DOOR_U + 0.12, 0.66, 0.085), 0.032, 'gold')
# Broad curved/stepped stone threshold
h.block((X0 + DOOR_U, Y0 - 0.26, 0.0), (1.36, 0.46, 0.08), 'stone', 0.0, 1.04)
# Two warm glowing iron wall lamps flanking the double door (G012!)
warm_lamp(B[0], DOOR_U - 0.76, 1.14)
warm_lamp(B[0], DOOR_U + 0.76, 1.14)

# Right ground wall (B[1]) two arched tavern windows (matching G012 bottom-left!)
arch_win(B[1], 0.85, 0.52, 0.42, 0.62, 'stone', True)
arch_win(B[1], 1.92, 0.52, 0.42, 0.62, 'stone', True)
# Back ground wall (B[2]) two arched windows
arch_win(B[2], 1.05, 0.54, 0.44, 0.60, 'stone', False)
arch_win(B[2], 2.35, 0.54, 0.44, 0.60, 'stone', False)

# Upper floor openings: balcony doorway & windows on front (W[0]), back (W[2]), gables
h.door(W[0], 1.76, 0.66, 1.24, 'timber', False, False, 'door')
h.window(W[0], 0.96, 0.44, 0.40, 0.58, False, False, False, 'timber')
h.window(W[0], 2.58, 0.44, 0.40, 0.58, False, True, False, 'timber')
# Back upper wall (W[2]) three cozy windows
for u_bk in (0.78, 1.78, 2.74):
    h.window(W[2], u_bk, 0.44, 0.42, 0.58, True, u_bk == 1.78, False, 'timber')
# Gable attic windows (right gable h.gables[0] & left gable h.gables[1])
h.window(h.gables[0], h.gables[0].L / 2, 0.42, 0.44, 0.56, False, False, False, 'timber')
h.window(h.gables[1], h.gables[1].L / 2, 0.46, 0.36, 0.48, False, False, False, 'timber')


# ==============================================================================
# 2. LEFT-SIDE COZY 1-STORY ANNEX BEHIND CORNER TOWER (G012 far-left)
# ==============================================================================
AX0, AX1, AY0, AY1 = -2.42, -1.25, -0.45, 1.48
AZ1 = 2.08
A_WALLS = h.sides(AX0, AX1, AY0, AY1, 0.0)
for w in A_WALLS:
    h.sheet(w, AZ1, 'plaster', (0.84, 0.98))
    h.slab(w, -0.04, w.L + 0.04, -0.06, 0.28, 0.0, 0.08, 'stone', 0.92)
    h.beam(w, (0, AZ1 - 0.08), (w.L, AZ1 - 0.08), 0.10, 0.04)
annex_side = Side((AX1, AY1), (0, -1), AY1 - AY0, 0.0)
h.shed(annex_side, -0.08, annex_side.L + 0.08, AZ1 - 0.05, AZ1 + 1.02, (AX1 - AX0) + 0.22, 'roof', False)
h.face([(AX0, AY0, AZ1), (AX1, AY0, AZ1), (AX1, AY0, AZ1 + 0.98)], 'plaster', 0.92, Vector((0, -1, 0)))
h.face([(AX1, AY1, AZ1), (AX0, AY1, AZ1), (AX1, AY1, AZ1 + 0.98)], 'plaster', 0.86, Vector((0, 1, 0)))
# Left annex outer wall (A_WALLS[3], facing -X): arched side door + cozy arched window!
h.door(A_WALLS[3], 1.38, 0.58, 1.24, 'stone', True, True, 'door')
arch_win(A_WALLS[3], 0.55, 0.54, 0.38, 0.56, 'stone', True)
# Back wall of annex (A_WALLS[2]) small window
arch_win(A_WALLS[2], 0.56, 0.56, 0.36, 0.52, 'stone', False)


# ==============================================================================
# 3. FRONT-LEFT ROUND CREAM-PLASTER CORNER TOWER (G012 bottom-left!)
# ==============================================================================
TX, TY = -1.52, -0.82
R_TW = 0.86
N_TW = 12
TURN_TW = math.pi / N_TW

band(h, TX, TY, R_TW, -0.06, 0.34, 0.08, N_TW, 'stone', TURN_TW)
TW_LOW = tower(h, TX, TY, R_TW, 0.24, 1.78, N_TW, 'plaster', 0, 0.96, TURN_TW)
band(h, TX, TY, R_TW, 1.72, 0.14, 0.07, N_TW, 'timber', TURN_TW)
R_TW_UP = 0.82
TW_UP = tower(h, TX, TY, R_TW_UP, 1.84, 3.68, N_TW, 'plaster', 0, 1.00, TURN_TW)
band(h, TX, TY, R_TW_UP, 3.56, 0.14, 0.09, N_TW, 'stone', TURN_TW)
# Vertical subtle timber trim strips on tower upper section? No — G012 tower is clean smooth cream plaster with arched stone windows!
# Arched tower windows around exposed front/left sides (indices 5=-X, 6, 7=-X/-Y, 8=-Y)
for k_tw in (5, 7, 9):
    arch_win(TW_UP[k_tw], TW_UP[k_tw].L / 2, 0.58, 0.30, 0.56, 'stone', False)
# Steep flared brick-red conical roof on corner tower with subtle roof ribs!
h.spire(TX, TY, R_TW_UP, 3.68, 6.18, 10, 0.22, 'roof', math.pi / 10, 0.16)
R0_TW = (R_TW_UP + 0.22) / math.cos(math.pi / 10)
tc = Vector((TX, TY, 0.0))
for k in range(10):
    ang = math.pi / 10 + TAU * k / 10
    dv = Vector((math.cos(ang), math.sin(ang), 0.0))
    pts = [tc + dv * (R0_TW * ((1 - v) + 0.16 * (1 - v) ** 4) + 0.01) + Z * (3.68 + 2.50 * v)
           for v in (0.0, 0.25, 0.5, 0.75, 1.0)]
    h.limb(pts, [0.024, 0.020, 0.017, 0.014, 0.010], 'roof', 4, 0.76)


# ==============================================================================
# 4. FRONT WOODEN BALCONY WITH BALUSTRADE OVER ARCHED DOUBLE DOOR
# ==============================================================================
BX0, BX1, BY0, BY1 = -0.58, 1.28, Y0 - 0.72, Y0 - 0.04
# Deck plank & timber fascia
h.block(((BX0 + BX1) / 2, (BY0 + BY1) / 2, Z1 - 0.02), (BX1 - BX0, BY1 - BY0, 0.12), 'plank', 0.0, 0.88)
# Supporting diagonal timber corbel struts straddling the arched double door cleanly!
for x_b in (BX0 + 0.08, -0.22, 0.86, BX1 - 0.08):
    h.bar((x_b, Y0, Z1 - 0.52), (x_b, BY0 + 0.06, Z1 - 0.02), 0.048, 'timber')
# Balcony railing posts, top & lower rails, vertical balusters (front + left + right returns)
Z_RL = Z1 + 0.80
for px, py in ((BX0 + 0.04, BY0 + 0.04), (BX1 - 0.04, BY0 + 0.04),
               (BX0 + 0.04, BY1), (BX1 - 0.04, BY1)):
    h.bar((px, py, Z1), (px, py, Z_RL + 0.04), 0.055, 'timber')
# Front handrail & lower rail + balusters
h.bar((BX0 + 0.02, BY0 + 0.04, Z_RL), (BX1 - 0.02, BY0 + 0.04, Z_RL), 0.052, 'timber')
h.bar((BX0 + 0.02, BY0 + 0.04, Z1 + 0.22), (BX1 - 0.02, BY0 + 0.04, Z1 + 0.22), 0.032, 'timber')
for i in range(1, 9):
    px = BX0 + 0.04 + (BX1 - BX0 - 0.08) * i / 9.0
    h.bar((px, BY0 + 0.04, Z1 + 0.10), (px, BY0 + 0.04, Z_RL - 0.02), 0.026, 'plank')
# Left & right side return rails
for sx in (BX0 + 0.04, BX1 - 0.04):
    h.bar((sx, BY0 + 0.04, Z_RL), (sx, BY1, Z_RL), 0.048, 'timber')
    h.bar((sx, BY0 + 0.04, Z1 + 0.22), (sx, BY1, Z1 + 0.22), 0.028, 'timber')
    for f_s in (0.33, 0.67):
        py = BY0 + 0.04 + (BY1 - BY0 - 0.04) * f_s
        h.bar((sx, py, Z1 + 0.10), (sx, py, Z_RL - 0.02), 0.024, 'plank')


# ==============================================================================
# 5. PROJECTING RIGHT BAY WINDOW (ORIEL) ON +X WALL (G012 bottom-left!)
# ==============================================================================
OX0, OX1, OY0, OY1 = X1 + 0.08, X1 + 0.58, -0.34, 0.80
OB = h.timber_box(OX0, OX1, OY0, OY1, 1.88, 2.88, 0.56)
# Airtight side triangles under bay shed roof
h.face([(OX0, OY0, 2.88), (OX1, OY0, 2.88), (OX0, OY0, 3.28)], 'plaster', 0.90, Vector((0, -1, 0)))
h.face([(OX1, OY1, 2.88), (OX0, OY1, 2.88), (OX0, OY1, 3.28)], 'plaster', 0.86, Vector((0, 1, 0)))
h.bar((OX0, OY0 - 0.02, 3.28), (OX1, OY0 - 0.02, 2.88), 0.045, 'timber')
h.bar((OX0, OY1 + 0.02, 3.28), (OX1, OY1 + 0.02, 2.88), 0.045, 'timber')
# Mini brick-red shed roof cap over bay window
bay_wall = Side((OX0, OY0), (0, 1), OY1 - OY0, 1.88)
h.shed(bay_wall, -0.06, bay_wall.L + 0.06, 0.98, 1.42, (OX1 - OX0) + 0.14, 'roof', False)
# 3 warm mullioned windows on front (+X) and both sides (-Y/+Y) of bay window + flower box!
h.window(OB[1], OB[1].L * 0.50, 0.18, 0.72, 0.64, False, True, False, 'timber')
h.window(OB[0], OB[0].L * 0.50, 0.18, 0.30, 0.64, False, False, False, 'timber')
h.window(OB[2], OB[2].L * 0.50, 0.18, 0.30, 0.64, False, False, False, 'timber')
# Diagonal timber brackets underneath bay window
for y_c in (OY0 + 0.12, (OY0 + OY1) / 2, OY1 - 0.12):
    h.bar((X1, y_c, 1.42), (OX1 - 0.04, y_c, 1.90), 0.048, 'timber')


# ==============================================================================
# 6. TWIN-FLUE CHIMNEY ON RIGHT-BACK ROOF SLOPE (G012 bottom-left!)
# ==============================================================================
h.chimney(1.18, 0.85, 3.85, 5.75, 0.44, 'sand')
for dx_p in (-0.11, 0.11):
    h.limb([(1.18 + dx_p, 0.85, 5.84), (1.18 + dx_p, 0.85, 6.08)], [0.075, 0.065], 'roof', 7, 0.96)


# ==============================================================================
# 7. MANDATORY TAVERN PROPS: HANGING SIGN, OUTDOOR TABLE, BARRELS, CRATE & ROSES
# ==============================================================================
# Hanging Ale-Mug Tavern Sign clearly visible on front-right upper wall beside balcony!
sign(h, W[0], W[0].L - 0.18, 0.48, [
    (((-0.075, -0.11), (0.075, -0.11), (0.075, 0.06), (-0.075, 0.06)), 'gold', 0.95),
    (((-0.09, 0.05), (0.09, 0.05), (0.09, 0.12), (-0.09, 0.12)), 'plaster', 1.15),
    (((0.08, -0.07), (0.13, -0.07), (0.13, 0.03), (0.08, 0.03)), 'gold', 0.75),
])

# 1 Outdoor Tavern Table & Benches set with 3 frothy ale mugs (front-right courtyard!)
table(1.42, -2.22, -0.10)

# Ale barrels & wooden supply crate (G012 bottom-left composition!)
h.barrel(-0.66, -1.36, 0.22, 0.50)
h.barrel(-0.98, -1.62, 0.20, 0.46)
h.barrel(2.22, -0.96, 0.22, 0.50)
h.barrel(2.38, -0.52, 0.19, 0.44)
crate(h, 2.34, 0.05, 0.0, 0.44, 0.12)
# Giant horizontal ale cask on timber cradle on rear wall
h.limb([(-1.75, 1.85, 0.36), (-0.95, 1.85, 0.36)], [0.32, 0.32], 'timber', 10, 0.95)
for cx_h in (-1.60, -1.10):
    h.limb([(cx_h - 0.025, 1.85, 0.36), (cx_h + 0.025, 1.85, 0.36)], [0.335, 0.335], 'iron', 10, 0.80)
h.block((-1.35, 1.85, 0.0), (0.68, 0.54, 0.10), 'timber', 0.0, 0.85)

# Lush climbing roses wrapping the front-left cream round tower (visible in both Col 1 & Col 2!)
for k_r in (6, 7, 8, 9):
    rose_vine(TW_LOW[k_r], TW_LOW[k_r].L * 0.5, 1.68, 0.24, 2)
for k_u in (7, 8):
    rose_vine(TW_UP[k_u], TW_UP[k_u].L * 0.5, 1.05, 0.22, 2)
# Climbing ivy on back wall & left annex corner
h.ivy(B[2], 1.75, 2.1, 0.55, 5, 0.068)
h.ivy(A_WALLS[3], 0.18, 1.55, 0.20, 3, 0.065)
# Compact blooming rose bushes hugging base corners (zero ground plane!)
h.shrub(-2.22, -1.22, 0.24, 12, 'bloom')
h.shrub(-2.54, 0.25, 0.22, 10, 'bloom')
h.shrub(2.26, 1.52, 0.22, 8, 'gold')

h.done()
