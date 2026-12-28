# ===== h_woodcutter (2x2) กระท่อมมอสโรงตัดไม้ ตามภาพ G012 ล่างขวา
# วิเคราะห์ภาพอ้างอิง:
# - รูปทรงใหญ่ 3 ก้อน: ตัวบ้านหินชั้นเดียวหลังคาจั่วชันตามแกน X, เพิงเก็บฟืนเปิดข้างซ้าย, ปล่องหินสูงด้านซ้าย + หน้าต่างหลังคาด้านขวา
# - สัดส่วนผนังต่อหลังคา: ผนังหินอบอุ่น (~1.66) หลังคาจั่วชันคลุมมอสสูงกว่าผนัง (ยอด ~3.30) ชายคายื่นต่ำคลุมหน้าต่างข้าง
# - จุดเด่นที่จำได้จากไกล: ชายคาหน้าบ้านโค้งยกขึ้นเหนือประตูโค้งขอบหิน, หลังคามอสเขียวหม่นเป็นผืนฟูกับปล่องหินซ้ายและหน้าต่างหลังคาขวา, เพิงฟืนข้างซ้าย
# - ของเล็กเล่าเรื่อง (4 กลุ่ม): กองฟืนเรียงเต็มเพิงซ้าย, ตอไม้กับขวานปักและเศษไม้, กองท่อนซุงหน้าขวา, ถังไม้+ลังหลังบ้าน+เถาวัลย์+กระบะดอกไม้+โคมข้างประตู

ROOF = '7d8a4e'
SHUTTER = '5d7244'

h = House('h_woodcutter')

# ---- ค่าพิกัดหลักของตัวบ้าน (หน้าบ้านหัน -Y, ที่ดิน 2x2 อยู่ใน -2.15..2.15)
X0, X1 = -0.82, 1.52
Y0, Y1 = -0.62, 1.24
Z_BASE = 0.24
Z_WALL = 1.66
Z_TOP = 3.30
DOOR_X = 0.35

# ---- ผนังหินอบอุ่น (ฐานหินเข้มกว่าเล็กน้อย ผนังหินสว่างอบอุ่นพร้อมขอบมุมหินทราย)
h.stone_box(X0 - 0.05, X1 + 0.05, Y0 - 0.05, Y1 + 0.05, 0.0, Z_BASE, 'stone', 5)
W = h.sides(X0, X1, Y0, Y1, Z_BASE)
wall_h = Z_WALL - Z_BASE
for idx, w in enumerate(W):
    h.sheet(w, wall_h, 'stone', (0.85, 1.05))
    h.stones(w, wall_h, 'stone', 3 if idx == 3 else 5, 0.0, 1.05)
    h.stones(w, wall_h, 'sand', 2 if idx == 3 else 3, 0.0, 0.88)
    h.corners(w, wall_h, 'sand')

# ---- หลังคาจั่วชันคลุมมอส พร้อมชายคาหน้าโค้งยกขึ้นเหนือประตู (eyebrow arch)
def mossy_gable(x0, x1, y0, y1, z, top, over=0.28, ends=0.24, sag=0.075,
                door_x=0.35, lift_h=0.47, lift_w=0.24):
    A, B = x0 - ends, x1 + ends
    mid, half = (y0 + y1) / 2.0, (y1 - y0) / 2.0
    rise = (top - z) / half
    reach = half + over
    u_door = (door_x - A) / (B - A)

    def drop(u, v):
        return -sag * (1.0 - (2.0 * u - 1.0) ** 2) * v

    def eyebrow(u, v, sd):
        if sd != -1:
            return 0.0
        g = math.exp(-((u - u_door) / lift_w) ** 2)
        return lift_h * g * ((1.0 - v) ** 1.35)

    def pos(u, c, hh):
        return Vector((A + (B - A) * u, mid + c, hh))

    # โซนผืนมอสบนหลังคา (เกาะเป็นผืนต่อเนื่องตามสัน ชายคา และมุมขวา ไม่เป็นจุดประ)
    def moss_weight(u, v, sd):
        w1 = max(0.0, (v - 0.56) * 2.2)
        w2 = math.exp(-((u - 0.82) / 0.24) ** 2 - ((v - 0.65) / 0.45) ** 2) * 1.15
        w3 = math.exp(-((u - 0.20) / 0.20) ** 2 - ((v - 0.72) / 0.32) ** 2) * 0.95
        w4 = math.exp(-((u - 0.14) / 0.18) ** 2 - ((v - 0.16) / 0.18) ** 2) * 0.85
        if sd == 1:
            w2 = math.exp(-((u - 0.32) / 0.28) ** 2 - ((v - 0.58) / 0.42) ** 2) * 1.10
        return w1 + w2 + w3 + w4

    for sd in (-1, 1):
        def point(u, v, l=0.0, sd=sd):
            base_z = z - over * rise + (reach * rise) * v + drop(u, v) + eyebrow(u, v, sd) + 0.05
            p = pos(u, sd * reach * (1.0 - v), base_z)
            inv = 1.0 / math.hypot(1.0, rise)
            return p + Vector((0.0, sd * rise * inv * l, inv * l))

        # เรียงกระเบื้องหลังคาขนาดพอดีตาแบบภาพวาด ผสมผืนมอสอย่างเป็นธรรมชาติ
        run = math.hypot(reach, reach * rise)
        length = B - A
        n = max(2, round(run / 0.24))
        m = max(2, round(length / 0.30))
        wave = R.random() * 9.0
        for k in range(n):
            off = 0.5 * (k % 2) / m
            band = R.uniform(-0.04, 0.04)
            for j in range(-1, m + 1):
                a, b = max(0.0, j / m + off), min(1.0, (j + 1) / m + off)
                if b - a < 0.004:
                    continue
                um, vm = (a + b) * 0.5, (k + 0.5) / n
                mw = moss_weight(um, vm, sd) + R.uniform(-0.20, 0.20)
                is_moss = mw > 0.78
                col = 'leaf' if is_moss else 'roof'
                gone = R.random() < 0.03
                li = (0.86 + band + 0.06 * math.sin(j * 0.9 + k * 0.5 + wave) + R.uniform(-0.06, 0.06))
                if is_moss:
                    li *= R.uniform(0.84, 1.04)
                elif gone:
                    li *= 0.62
                d = R.uniform(-0.09, 0.09) / n
                v0, v1 = max(-0.02, (k + d * 0.6) / n), min(1.0, (k + 1.06) / n)
                hl = (0.064 if is_moss else 0.050) * (0.25 if gone else R.uniform(0.85, 1.15))
                g = min(0.011, (b - a) * 0.1)
                pts = [point(a + g, v0, hl), point(b - g, v0, hl), point(b, v1, 0.008), point(a, v1, 0.008)]
                nn = (pts[1] - pts[0]).cross(pts[3] - pts[0])
                nn = nn if nn.z > 0 else -nn
                rn = R.random()
                h.face(pts, col, li, nn, rn)
                qq = [point(a + g, v0, hl), point(b - g, v0, hl), point(b - g, v0, -0.02), point(a + g, v0, -0.02)]
                h.face(qq, col, li * 0.58, nn - Z * 0.6, rn)

        # แผ่นรองใต้กระเบื้อง ฝ้าชายคา และขอบไม้หน้าชายคา (fascia) แบ่งละเอียด 16 ช่วง
        segs = 16
        for q in range(segs):
            a, b = q / segs, (q + 1) / segs
            h.quad([point(a, 0.01, -0.004), point(b, 0.01, -0.004), point(b, 1.0, -0.004), point(a, 1.0, -0.004)], 'roof', 0.66, Z, 0.5)
            h.quad([point(a, 0.0, -0.055), point(b, 0.0, -0.055), point(b, 1.0, -0.055), point(a, 1.0, -0.055)], 'timber', 0.36, -Z)
            fa, fb = point(a, 0.0, 0.025), point(b, 0.0, 0.025)
            fa2, fb2 = point(a, 0.0, -0.075), point(b, 0.0, -0.075)
            h.quad([fa, fb, fb2, fa2], 'timber', 0.88, Vector((0.0, sd, -0.2)))

        # คานปั้นลมด้านซ้าย-ขวา (bargeboards)
        for u in (0, 1):
            a, b = point(u, -0.01, 0.035), point(u, 1.0, 0.045)
            o = Vector((1.0 if u else -1.0, 0.0, 0.0))
            ww = Z * 0.13
            rn = R.random()
            h.quad([a + o * 0.03, b + o * 0.03, b + o * 0.03 - ww, a + o * 0.03 - ww], 'timber', 0.95, o, rn)
            h.quad([a - o * 0.05, b - o * 0.05, b + o * 0.03, a + o * 0.03], 'timber', 1.02, Z, rn)
            h.quad([a - o * 0.02, b - o * 0.02, b - o * 0.02 - ww, a - o * 0.02 - ww], 'timber', 0.5, -o, rn)

        # พุ่มมอสฟูเป็นกลุ่มก้อนตามสันหลังคาและมุมขวา (ไม่อยู่ต่ำเกินชายคาจนบังซุ้มประตู)
        clumps = (
            [(0.18, 0.86, 0.18), (0.48, 0.92, 0.22), (0.76, 0.88, 0.22), (0.88, 0.62, 0.20), (0.14, 0.20, 0.13), (0.90, 0.22, 0.14)]
            if sd == -1 else
            [(0.28, 0.86, 0.22), (0.62, 0.90, 0.22), (0.35, 0.54, 0.20), (0.80, 0.28, 0.15)]
        )
        n_slope = Vector((0.0, sd * 0.65, 0.76)).normalized()
        for cu, cv, cr in clumps:
            for _ in range(10):
                uu = min(0.96, max(0.04, cu + R.gauss(0.0, cr * 0.44)))
                vv = min(0.98, max(0.10, cv + R.gauss(0.0, cr * 0.44)))
                p = point(uu, vv, R.uniform(0.05, 0.095))
                sz = R.uniform(0.08, 0.135)
                h.dab(p, n_slope + Vector((R.uniform(-0.2, 0.2), 0.0, 0.2)), sz, sz * 0.78,
                      'leaf', R.choice([0.70, 0.82, 0.94, 1.05]), n_slope + Z * 0.35, None, 5, 0.15)

    # ปิดช่องผนังหินใต้ชายคาโค้งหน้าบ้านให้แน่นสนิท
    v_wall = over / reach
    segs = 14
    for q in range(segs):
        u0 = (x0 + (x1 - x0) * q / segs - A) / (B - A)
        u1 = (x0 + (x1 - x0) * (q + 1) / segs - A) / (B - A)
        h0 = eyebrow(u0, v_wall, -1)
        h1 = eyebrow(u1, v_wall, -1)
        if h0 > 0.004 or h1 > 0.004:
            xa = x0 + (x1 - x0) * q / segs
            xb = x0 + (x1 - x0) * (q + 1) / segs
            za = z + h0 + 0.08
            zb = z + h1 + 0.08
            h.quad([Vector((xa, y0, z - 0.05)), Vector((xb, y0, z - 0.05)),
                    Vector((xb, y0, zb)), Vector((xa, y0, za))], 'stone', 0.98, Vector((0, -1, 0)))

    # ครอบสันหลังคาผสมมอส
    rn = max(2, round((B - A) / 0.28))
    for i in range(rn):
        u0, u1 = i / rn, (i + 1) / rn
        a = pos(u0, 0.0, top + 0.088 + drop(u0, 1.0))
        b = pos(u1, 0.0, top + 0.088 + drop(u1, 1.0))
        c = Vector((0.0, 0.105, 0.0))
        col = 'leaf' if (i % 3 != 0) else 'roof'
        l = R.uniform(0.82, 1.02)
        for sd in (-1, 1):
            h.quad([a, b, b + c * sd - Z * 0.088, a + c * sd - Z * 0.088], col, l * (1.0 if i % 2 else 0.9), c * sd + Z * 0.15)

    # หน้าจั่วซ้าย-ขวา โครงไม้ปูนครีม (half-timbered gable) ตามภาพ
    for u in (0, 1):
        w = Side((x0, y1), (0, -1), y1 - y0, z) if u == 0 else Side((x1, y0), (0, 1), y1 - y0, z)
        H, L = top - z, w.L
        r_fn = lambda x: H * (1.0 - abs(2.0 * x / L - 1.0))
        h.face([w.at(0, 0), w.at(L, 0), w.at(L / 2, H)], 'plaster', [0.92, 0.92, 1.0], w.n, 0.5)
        h.beam(w, (0, 0.04), (L, 0.04), 0.11, 0.055)
        h.beam(w, (L / 2, 0), (L / 2, H - 0.04), 0.09, 0.045)
        for d in (-1, 1):
            h.beam(w, (L / 2 + d * L * 0.30, 0.05), (L / 2 + d * 0.03, H * 0.62), 0.075, 0.04)
            h.beam(w, (L / 2 + d * L * 0.27, 0.04), (L / 2 + d * L * 0.27, r_fn(L / 2 + L * 0.27)), 0.07, 0.04)
        h.beam(w, (L * 0.24, H * 0.46), (L * 0.76, H * 0.46), 0.07, 0.042)
        h.gables.append(w)

mossy_gable(X0, X1, Y0, Y1, Z_WALL, Z_TOP, over=0.28, ends=0.24, sag=0.075, door_x=DOOR_X, lift_h=0.47, lift_w=0.24)

# ---- โครงและช่องเปิด: หน้าบ้าน (W[0]), ซ้าย (W[3]), ขวา (W[1]), หลัง (W[2])
# หน้าบ้าน: ประตูโค้งขอบหินกลางใต้ชายคาโค้ง + ลายแผ่นไม้ + บันไดหิน 2 ขั้น
door_u = DOOR_X - X0
h.door(W[0], door_u, 0.72, 1.34, 'sand', False, True, 'plank')
# ร่องแผ่นไม้ตั้งบนประตูโค้งให้เห็นรายละเอียดชัดขึ้น
for du in (-0.18, 0.0, 0.18):
    top_v = 1.00 + math.sqrt(max(0.0, 0.35 ** 2 - du ** 2))
    h.slab(W[0], door_u + du - 0.012, door_u + du + 0.012, 0.02, top_v - 0.03, 0.03, 0.042, 'timber', 0.72)
# ขั้นบันไดหินโค้งมนหน้าประตู (วางบนพื้น z = 0)
h.block((DOOR_X, Y0 - 0.14, 0.0), (0.98, 0.34, 0.18), 'stone', 0.0, 1.02)
h.block((DOOR_X, Y0 - 0.28, 0.0), (1.10, 0.26, 0.09), 'sand', 0.0, 1.06)

# หน้าต่างข้างประตูสองบาน มีกระบะดอกไม้บานสะพรั่ง
h.window(W[0], 0.42, 0.34, 0.38, 0.48, False, True, False, 'timber')
h.window(W[0], 1.92, 0.34, 0.38, 0.48, False, True, False, 'timber')
# โคมไฟเหล็กแขวนข้างซุ้มประตู (ลดความสูงลงไม่ให้ติดชายคา)
h.lamp(W[0], door_u + 0.46, 0.88)

# หน้าต่างห้องใต้หลังคาในหน้าจั่วซ้ายและขวา
h.window(h.gables[0], h.gables[0].L * 0.5, 0.22, 0.34, 0.40, False, False, False, 'timber')
h.window(h.gables[1], h.gables[1].L * 0.5, 0.24, 0.32, 0.38, False, False, False, 'timber')

# ผนังขวา (W[1]): หน้าต่างมีบานเกล็ดสีเขียว + กระบะดอกไม้
h.window(W[1], 0.92, 0.38, 0.40, 0.50, True, True, False, 'timber')

# ผนังหลัง (W[2]): หน้าต่างคู่สองบาน (บานเกล็ด + กระบะดอกไม้ และช่องหน้าต่างเล็กด้านซ้าย) ไม่ให้หลังบ้านโล่ง
h.window(W[2], 0.72, 0.38, 0.42, 0.50, True, True, False, 'timber')
h.window(W[2], 1.72, 0.46, 0.34, 0.42, False, True, False, 'timber')

# ---- ปล่องหินด้านซ้าย (มีควันออกเองในเกม) + หน้าต่างหลังคาด้านขวา
h.chimney(-0.50, 0.28, 2.25, 3.88, 0.42, 'stone')
# มอสเกาะรอบฐานปล่องหินให้กลืนกับหลังคา
for _ in range(8):
    h.dab((-0.50 + R.uniform(-0.28, 0.28), 0.28 + R.uniform(-0.28, 0.28), 3.16 + R.uniform(-0.10, 0.14)),
          Vector((R.uniform(-0.4, 0.4), R.uniform(-0.4, 0.4), 0.85)), R.uniform(0.06, 0.095), 0.065,
          'leaf', R.choice([0.74, 0.86, 0.98]), Z, None, 5, 0.15)

# หน้าต่างหลังคาด้านขวาหน้า (ฝังลึกเข้าหลังคาไม่ให้เห็นช่องว่าง)
h.dormer(0.96, -0.50, 0.34, 2.02, 0.62, 0.50, False)
for _ in range(10):
    h.dab((0.96 + R.uniform(-0.32, 0.32), R.uniform(-0.54, 0.14), 2.66 + R.uniform(-0.08, 0.16)),
          Vector((R.uniform(-0.4, 0.4), -0.3, 0.85)), R.uniform(0.06, 0.095), 0.065,
          'leaf', R.choice([0.75, 0.88, 1.0]), Vector((0, -0.2, 0.9)), None, 5, 0.15)

# ---- เพิงข้างซ้ายเก็บฟืนเรียงเต็ม (ติดผนังซ้าย W[3])
h.shed(W[3], 0.16, 1.70, 0.82, 1.38, 1.02, 'roof', True, 0.0, 0.24)
for _ in range(16):
    tx = R.uniform(-1.76, -0.84)
    ty = R.uniform(-0.40, 1.00)
    tz = 1.06 + (tx + 1.84) * 0.56 + 0.05
    h.dab((tx, ty, tz), Vector((-0.5, 0.0, 0.86)), R.uniform(0.07, 0.115), 0.075,
          'leaf', R.choice([0.72, 0.86, 0.98]), Vector((-0.4, 0, 0.9)), None, 5, 0.15)
# กองฟืนเรียงเต็มเพิงซ้าย (หน้าตัดซุงสีทองหันหน้า -Y และหลัง +Y เห็นชัดจากมุมหน้าซ้าย)
h.logs(-1.30, 0.30, 0.0, 1.28, 5, 0.095, 'y', 'plank')

# ---- ของเล่าเรื่องโรงตัดไม้ (วางเป็นกลุ่ม 4 กลุ่ม เว้นทางเดินเข้าประตูโล่งชัด)
# กลุ่ม 1: ตอไม้สับฟืนกับขวานปัก + เศษไม้ + ฟืนผ่าพิงตอ (หน้าซ้าย ใกล้เพิงฟืน)
SX, SY = -0.92, -1.36
h.limb([(SX, SY, 0.0), (SX, SY, 0.38)], [0.25, 0.22], 'plank', 9, 0.90)
disc(h, SX, SY, 0.384, 0.215, 'gold', 0.96, 9)
# ขวานด้ามไม้ + ใบเหล็กปักเฉียงบนตอ
h.bar((SX - 0.02, SY, 0.38), (SX + 0.34, SY - 0.12, 0.88), 0.024, 'timber', 0.95)
h.quad([Vector((SX - 0.11, SY - 0.01, 0.34)), Vector((SX + 0.08, SY + 0.02, 0.36)),
        Vector((SX + 0.06, SY + 0.01, 0.56)), Vector((SX - 0.09, SY - 0.02, 0.54))],
       'iron', 1.12, Vector((0, -1, 0.1)))
h.quad([Vector((SX - 0.11, SY + 0.01, 0.34)), Vector((SX + 0.08, SY + 0.04, 0.36)),
        Vector((SX + 0.06, SY + 0.03, 0.56)), Vector((SX - 0.09, SY + 0.00, 0.54))],
       'iron', 0.85, Vector((0, 1, 0.1)))
# ฟืนผ่า 2 ท่อนวางข้างตอ + เศษไม้กระจายรอบตอ
h.limb([(SX - 0.36, SY - 0.08, 0.06), (SX - 0.18, SY + 0.14, 0.24)], [0.06, 0.055], 'plank', 6, 0.95)
h.limb([(SX - 0.28, SY - 0.22, 0.05), (SX - 0.02, SY - 0.20, 0.06)], [0.055, 0.055], 'gold', 6, 0.92)
for _ in range(14):
    h.dab((SX + R.uniform(-0.46, 0.48), SY + R.uniform(-0.34, 0.34), 0.018),
          Z, R.uniform(0.04, 0.07), 0.032, 'gold', R.uniform(0.75, 1.02), Z, None, 5)

# กลุ่ม 2: กองท่อนซุงใหญ่ (หน้าขวา เว้นระยะห่างจากบันไดประตูชัดเจน)
h.logs(1.30, -1.36, 0.0, 1.08, 3, 0.108, 'x', 'plank')

# กลุ่ม 3: มุมหลังบ้าน — ชั้นวางฟืนเตี้ยใต้ชายคา + ถังไม้ + ลังไม้ (ไม่ชนชายคา และทำให้หลังบ้านมีชีวิตชีวา)
h.barrel(1.16, 1.52, 0.18, 0.42, 'timber')
crate(h, 0.66, 1.54, 0.0, 0.42, 0.18, 'plank')
h.logs(-0.22, 1.54, 0.0, 0.82, 3, 0.082, 'x', 'plank')
# รั้วไม้เตี้ยเล็กๆ กั้นกองฟืนหลังบ้าน
h.bar((-0.66, 1.54, 0.0), (-0.66, 1.54, 0.58), 0.032, 'timber')
h.bar((0.22, 1.54, 0.0), (0.22, 1.54, 0.58), 0.032, 'timber')

# กลุ่ม 4: เถาวัลย์เลื้อยและพุ่มดอกไม้ชิดมุมหิน (ตามภาพกระท่อมมอส)
h.ivy(W[0], 0.12, 1.32, 0.22, 3, 0.062)
h.ivy(W[0], 2.22, 1.38, 0.22, 3, 0.062)
h.ivy(W[1], 0.28, 1.40, 0.30, 3, 0.064)
h.ivy(W[1], 1.54, 1.36, 0.30, 3, 0.064)
h.ivy(W[2], 0.22, 1.35, 0.28, 3, 0.062)
h.ivy(W[2], 1.24, 1.38, 0.30, 3, 0.062)
h.shrub(1.66, -0.58, 0.22, 8, 'bloom')
h.shrub(1.64, 1.24, 0.25, 9, 'bloom')
h.shrub(-0.88, -0.68, 0.19, 6, 'bloom')

h.done()
