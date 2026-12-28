# ===== h_storehouse (3x3) คลังสินค้า โกดังผังตัว L ตามภาพ G012 ล่างกลาง
# วิเคราะห์ภาพอ้างอิง:
# - รูปทรงใหญ่ 3 ก้อน: ปีกหลักด้านหลัง-ซ้าย (สันหลังคาตามแกน X), ปีกหน้าขวาผังตัว L ยื่นมาทาง -Y (สันหลังคาตามแกน Y), ชานไม้เตี้ยหน้าประตูแทนท่าเรือในน้ำ
# - สัดส่วนผนังต่อหลังคา: ชั้นล่างหินก่อฐานมั่นคงขอบมุมใหญ่ (~1.92) ชั้นบนโครงไม้ปูนครีมยื่นออก (~1.54) หลังคาหินชนวนน้ำเงินเทาสองปีกชันสูง (~2.00 ถึงยอด 5.46)
# - จุดเด่นที่จำได้จากไกล: หลังคาหินชนวนน้ำเงินเทารูปตัว L สองจั่ว, รอกยื่นพร้อมเชือกและตะขอเหล็กหน้าจั่วขวา, ระเบียงไม้เล็กมีเพิงด้านจั่วซ้าย, ปล่องหินหลังซ้าย
# - ของเล็กเล่าเรื่อง (4 กลุ่ม): ชานไม้เตี้ยพร้อมลังไม้ถังและกระสอบในลานตัว L, กลุ่มถังและลังบนชานซ้าย, กระสอบและโคมไฟข้างประตูโค้งหน้า, กองลังถังประตูหลังและเถาวัลย์

ROOF = '5f7488'
SHUTTER = '4a6072'

h = House('h_storehouse')

# ---- ค่าพิกัดหลักของผังตัว L (3x3 อยู่ใน -3.15..3.15, หน้าบ้านหัน -Y)
MX0, MX1 = -2.26, 2.18
MY0, MY1 = -0.36, 1.96
FX0, FX1 = 0.14, 2.18
FY0, FY1 = -2.04, -0.36

Z_BASE = 0.24
Z_MID = 1.92
Z_TOP = 3.46
RIDGE_MAIN = 5.46
RIDGE_FRONT = 5.26
OV = 0.11

# ---- ตัวช่วยวางถังและกระสอบบนชานไม้ (ที่ระดับ z0 ใดๆ ไม่จมพื้นชาน)
def barrel_at(x, y, z0=0.0, r=0.20, hh=0.46, color='timber'):
    h.limb([(x, y, z0), (x, y, z0 + hh * 0.5), (x, y, z0 + hh)], [r * 0.86, r, r * 0.86], color, 9, 1.0)
    h.face([Vector((x + r * 0.84 * math.cos(TAU * i / 9), y + r * 0.84 * math.sin(TAU * i / 9), z0 + hh - 0.01)) for i in range(9)], color, 0.74, Z)
    for v in (0.16, 0.84):
        h.limb([(x, y, z0 + hh * v - 0.02), (x, y, z0 + hh * v + 0.02)], [r * 0.96, r * 0.96], 'iron', 9, 0.95)

def sack_at(x, y, z0=0.0, r=0.20, color='sand'):
    h.solid((x, y, z0 + r * 0.85), (r, r * 0.92, r * 1.05), color, lambda d: 0.74 + 0.25 * d.z, ICO2, 0.12)
    h.limb([(x, y, z0 + r * 1.70), (x + 0.01, y, z0 + r * 2.05)], [r * 0.24, r * 0.42], color, 7, 0.95)
    h.limb([(x, y, z0 + r * 1.72), (x, y, z0 + r * 1.78)], [r * 0.29, r * 0.29], 'timber', 7, 0.80)

# ---- ฐานหินเตี้ยรองทั้งสองปีก (ไร้รอยซ้อน)
h.stone_box(MX0 - 0.06, MX1 + 0.06, MY0 - 0.06, MY1 + 0.06, 0.0, Z_BASE, 'stone', 4)
h.stone_box(FX0 - 0.06, FX1 + 0.06, FY0 - 0.06, MY0 + 0.02, 0.0, Z_BASE, 'stone', 4)

# ---- ชั้นล่าง: ผนังหินก่อผังตัว L แบบไร้รอยซ้อนด้านขวา (+X) พร้อมขอบมุมหินทรายขนาดใหญ่
def make_stone_wall(w, hh, q_left=True, q_right=True):
    h.sheet(w, hh, 'stone', (0.84, 1.04))
    h.stones(w, hh, 'stone', 5, 0.0, 1.05)
    h.stones(w, hh, 'sand', 3, 0.0, 0.90)
    for i in range(int(hh / 0.28)):
        for e, on in ((0, q_left), (1, q_right)):
            if not on:
                continue
            a = 0.42 if (i + e) % 2 else 0.28
            u0 = -0.04 if e == 0 else w.L - a
            u1 = a if e == 0 else w.L + 0.04
            h.slab(w, u0, u1, i * 0.28 + 0.01, i * 0.28 + 0.26, 0.0, 0.045, 'sand', R.uniform(0.88, 1.05))

hh_low = Z_MID - Z_BASE
B_FRONT_L = Side((MX0, MY0), (1, 0), FX0 - MX0, Z_BASE)       # หน้าในตัว L (-Y)
B_INNER_W = Side((FX0, MY0), (0, -1), MY0 - FY0, Z_BASE)      # ข้างในตัว L (-X)
B_FRONT_R = Side((FX0, FY0), (1, 0), FX1 - FX0, Z_BASE)       # หน้าปีกขวา (-Y)
B_RIGHT   = Side((FX1, FY0), (0, 1), MY1 - FY0, Z_BASE)       # ขวาเต็มแนว (+X)
B_BACK    = Side((MX1, MY1), (-1, 0), MX1 - MX0, Z_BASE)      # หลังเต็มแนว (+Y)
B_LEFT    = Side((MX0, MY1), (0, -1), MY1 - MY0, Z_BASE)      # ซ้ายปีกหลัก (-X)

make_stone_wall(B_FRONT_L, hh_low, True, False)
make_stone_wall(B_INNER_W, hh_low, False, True)
make_stone_wall(B_FRONT_R, hh_low, True, True)
make_stone_wall(B_RIGHT,   hh_low, True, True)
make_stone_wall(B_BACK,    hh_low, True, True)
make_stone_wall(B_LEFT,    hh_low, True, True)

# ---- ชั้นบน: โครงไม้ปูนครีมยื่นออกจากชั้นล่าง (jetty overhang) แบบไร้รอยซ้อน
def make_timber_wall(w, hh, bay=0.84, rail=0.48, brace=True, t=0.10):
    h.sheet(w, hh, 'plaster', (0.86, 1.02))
    n = max(2, round(w.L / bay))
    st = w.L / n
    for i in range(n + 1):
        u = min(max(i * st, t * 0.45), w.L - t * 0.45)
        h.beam(w, (u, 0), (u + R.uniform(-0.012, 0.012), hh), t if i in (0, n) else t * 0.80)
    for v in (t * 0.5, hh - t * 0.5):
        h.beam(w, (0, v), (w.L, v), t, 0.055)
    h.beam(w, (0, hh * rail), (w.L, hh * rail + R.uniform(-0.015, 0.015)), t * 0.75, 0.038)
    if brace:
        h.beam(w, (0.06, hh * rail), (st - 0.04, 0.08), t * 0.68, 0.034)
        h.beam(w, (w.L - 0.06, hh * rail), (w.L - st + 0.04, 0.08), t * 0.68, 0.034)

hh_up = Z_TOP - Z_MID
ux0, ux1 = MX0 - OV, MX1 + OV
uy0, uy1 = MY0 - OV, MY1 + OV
fx0, fx1 = FX0 - OV, FX1 + OV
fy0 = FY0 - OV

U_FRONT_L = Side((ux0, uy0), (1, 0), fx0 - ux0, Z_MID)
U_INNER_W = Side((fx0, uy0), (0, -1), uy0 - fy0, Z_MID)
U_FRONT_R = Side((fx0, fy0), (1, 0), fx1 - fx0, Z_MID)
U_RIGHT   = Side((fx1, fy0), (0, 1), uy1 - fy0, Z_MID)
U_BACK    = Side((ux1, uy1), (-1, 0), ux1 - ux0, Z_MID)
U_LEFT    = Side((ux0, uy1), (0, -1), uy1 - uy0, Z_MID)

for uw in (U_FRONT_L, U_INNER_W, U_FRONT_R, U_RIGHT, U_BACK, U_LEFT):
    make_timber_wall(uw, hh_up, 0.84, 0.48, True, 0.10)

# แผ่นฝ้าใต้ชั้นบนที่ยื่นออก + คานค้ำยัน (timber corbels) รอบอาคาร
h.block(((MX0 + MX1) / 2, (MY0 + MY1) / 2, Z_MID - 0.06), (ux1 - ux0, uy1 - uy0, 0.07), 'timber', 0.0, 0.65)
h.block(((FX0 + FX1) / 2, (FY0 + MY0) / 2, Z_MID - 0.06), (fx1 - fx0, MY0 - FY0 + OV, 0.07), 'timber', 0.0, 0.65)
for w_low in (B_FRONT_L, B_INNER_W, B_FRONT_R, B_RIGHT, B_BACK, B_LEFT):
    nc = max(2, round(w_low.L / 0.88))
    for i in range(nc + 1):
        u = w_low.L * i / nc
        h.bar(w_low.at(u, hh_low - 0.24, 0.0), w_low.at(u, hh_low, OV + 0.01), 0.036, 'timber', 0.88)

# ---- หลังคาหินชนวนน้ำเงินเทาสองปีกเชื่อมกันรูปตัว L
# ปีกหลัก (สันตามแกน X): h.gables[0] = ซ้าย (-X), h.gables[1] = ขวา (+X)
h.gable(ux0, ux1, uy0, uy1, Z_TOP, RIDGE_MAIN, 'x', 0.30, 0.28, 0.08, 'roof', 'timber', (1, 1))
# ปีกหน้าขวา (สันตามแกน Y, ปลายหลังซ่อนใต้หลังคาหลัก): h.gables[2] = หน้าขวา (-Y)
h.gable(fx0, fx1, fy0, 0.56, Z_TOP, RIDGE_FRONT, 'y', 0.30, 0.26, 0.06, 'roof', 'timber', (1, 0))

# ปล่องหินเล็กหลังซ้าย (มีควันออกเองในเกม)
h.chimney(-1.64, 1.46, 3.85, 5.95, 0.44, 'stone')

# ---- โครงและช่องเปิด: ปีกหน้าขวา (รอก + ประตูชั้นบน + ประตูโค้งชั้นล่าง)
# 1. ประตูโค้งหินชั้นล่าง (B_FRONT_R) + โคมไฟ + ช่องลมหิน
fr_mid = B_FRONT_R.L * 0.50
h.door(B_FRONT_R, fr_mid, 0.84, 1.44, 'sand', False, True, 'plank')
for du in (-0.22, 0.0, 0.22):
    top_v = 1.02 + math.sqrt(max(0.0, 0.41 ** 2 - du ** 2))
    h.slab(B_FRONT_R, fr_mid + du - 0.012, fr_mid + du + 0.012, 0.02, top_v - 0.03, 0.03, 0.044, 'timber', 0.72)
h.lamp(B_FRONT_R, fr_mid - 0.62, 1.24)
h.slit(B_FRONT_R, fr_mid + 0.68, 0.88, 0.16, 0.40, 'sand')

# 2. ประตูขนของชั้นบน (U_FRONT_R) + ระเบียงกันตกเล็กใต้รอก
ur_mid = U_FRONT_R.L * 0.50
h.slab(U_FRONT_R, ur_mid - 0.48, ur_mid + 0.48, 0.02, 1.22, 0.0, 0.055, 'timber', 0.92)
for i in range(4):
    a = ur_mid - 0.40 + 0.20 * i
    h.quad([U_FRONT_R.at(a + 0.008, 0.06, 0.062), U_FRONT_R.at(a + 0.192, 0.06, 0.062),
            U_FRONT_R.at(a + 0.192, 1.16, 0.062), U_FRONT_R.at(a + 0.008, 1.16, 0.062)],
           'door', R.uniform(0.84, 1.02), U_FRONT_R.n)
h.slab(U_FRONT_R, ur_mid - 0.02, ur_mid + 0.02, 0.04, 1.18, 0.06, 0.08, 'timber', 0.68)
for k in (0.30, 0.84):
    h.slab(U_FRONT_R, ur_mid - 0.38, ur_mid - 0.05, k - 0.025, k + 0.025, 0.065, 0.08, 'iron', 0.82)
    h.slab(U_FRONT_R, ur_mid + 0.05, ur_mid + 0.38, k - 0.025, k + 0.025, 0.065, 0.08, 'iron', 0.82)
# ระเบียงกันตกเล็กหน้าประตูชั้นบน
h.slab(U_FRONT_R, ur_mid - 0.56, ur_mid + 0.56, -0.04, 0.05, 0.02, 0.26, 'timber', 0.92)
for ru in (ur_mid - 0.52, ur_mid + 0.52):
    h.bar(U_FRONT_R.at(ru, 0.04, 0.22), U_FRONT_R.at(ru, 0.52, 0.22), 0.026, 'timber')
h.bar(U_FRONT_R.at(ur_mid - 0.52, 0.50, 0.22), U_FRONT_R.at(ur_mid + 0.52, 0.50, 0.22), 0.026, 'timber')
for ru in (ur_mid - 0.34, ur_mid - 0.17, ur_mid, ur_mid + 0.17, ur_mid + 0.34):
    h.bar(U_FRONT_R.at(ru, 0.04, 0.22), U_FRONT_R.at(ru, 0.48, 0.22), 0.015, 'timber', 0.92)
# หน้าต่างเล็กในจั่วหน้าขวา
g_front = h.gables[2]
h.window(g_front, g_front.L * 0.50, 0.26, 0.34, 0.44, False, False, False, 'timber')

# 3. รอกยื่นพร้อมเชือกและตะขอเหล็ก (ปรับเส้นหนาขึ้นเล็กน้อยให้เห็นชัดจากมุมกล้องไกล)
cx_hoist = (FX0 + FX1) * 0.50
# คานยอดจั่วยื่นเล็กๆ ตามภาพ
h.bar((cx_hoist, fy0 + 0.10, RIDGE_FRONT - 0.22), (cx_hoist, fy0 - 0.48, RIDGE_FRONT - 0.22), 0.055, 'timber', 0.95)
# แขนรอกหลักเหนือประตูชั้นบน
hz = Z_TOP + 0.36
h.bar((cx_hoist, fy0 + 0.12, hz), (cx_hoist, fy0 - 0.92, hz), 0.072, 'timber', 0.96)
# ค้ำยันเฉียงใต้แขนรอก
h.bar((cx_hoist, fy0 + 0.04, hz - 0.64), (cx_hoist, fy0 - 0.68, hz - 0.02), 0.048, 'timber', 0.90)
# รอกล้อหมุนปลายคาน
py = fy0 - 0.80
h.block((cx_hoist, py, hz - 0.20), (0.16, 0.22, 0.22), 'iron', 0.0, 0.88)
h.limb([(cx_hoist - 0.06, py, hz - 0.12), (cx_hoist + 0.06, py, hz - 0.12)], [0.11, 0.11], 'timber', 8, 1.04)
# เชือกรอกห้อยลงมา + ตะขอเหล็กโค้งรูปตัว J ชัดเจน
h.bar((cx_hoist, py, hz - 0.14), (cx_hoist, py, 2.02), 0.022, 'sand', 1.02)
h.block((cx_hoist, py, 1.94), (0.09, 0.09, 0.12), 'iron', 0.0, 0.92)
hook_pts = [
    (cx_hoist, py, 1.94),
    (cx_hoist, py, 1.76),
    (cx_hoist + 0.08, py, 1.66),
    (cx_hoist + 0.16, py, 1.74),
    (cx_hoist + 0.13, py, 1.85),
]
for a, b in zip(hook_pts, hook_pts[1:]):
    h.bar(a, b, 0.024, 'iron', 1.06)

# ---- ระเบียงเล็กมีเพิงด้านจั่วซ้าย (U_LEFT) + ประตูโกดังด้านซ้าย (B_LEFT)
bal_u = U_LEFT.L * 0.56
# ประตูระเบียงชั้นบนพร้อมช่องกระจกครึ่งบนในตัว (ไม่ซ้อนกรอบ)
h.door(U_LEFT, bal_u, 0.66, 1.24, 'timber', False, False, 'door')
h.quad([U_LEFT.at(bal_u - 0.18, 0.64, 0.068), U_LEFT.at(bal_u + 0.18, 0.64, 0.068),
        U_LEFT.at(bal_u + 0.18, 1.12, 0.068), U_LEFT.at(bal_u - 0.18, 1.12, 0.068)], 'glass', 0.92, U_LEFT.n)
h.slab(U_LEFT, bal_u - 0.015, bal_u + 0.015, 0.64, 1.12, 0.068, 0.082, 'timber', 0.88)
h.slab(U_LEFT, bal_u - 0.18, bal_u + 0.18, 0.86, 0.89, 0.068, 0.082, 'timber', 0.88)
# พื้นระเบียงยื่น + ค้ำยันเฉียง 3 ตัว
h.slab(U_LEFT, bal_u - 0.58, bal_u + 0.58, -0.05, 0.05, 0.0, 0.52, 'plank', 0.95)
h.slab(U_LEFT, bal_u - 0.60, bal_u + 0.60, -0.07, 0.06, 0.46, 0.54, 'timber', 0.88)
for bu in (bal_u - 0.48, bal_u, bal_u + 0.48):
    h.bar(U_LEFT.at(bu, -0.44, -OV), U_LEFT.at(bu, -0.04, 0.48), 0.040, 'timber', 0.88)
# ราวกันตกไม้รอบระเบียงซ้าย
for bu in (bal_u - 0.54, bal_u + 0.54):
    h.bar(U_LEFT.at(bu, 0.04, 0.48), U_LEFT.at(bu, 0.56, 0.48), 0.032, 'timber')
    h.bar(U_LEFT.at(bu, 0.54, 0.02), U_LEFT.at(bu, 0.54, 0.48), 0.028, 'timber')
h.bar(U_LEFT.at(bal_u - 0.54, 0.54, 0.48), U_LEFT.at(bal_u + 0.54, 0.54, 0.48), 0.032, 'timber')
for i in range(6):
    bu = bal_u - 0.40 + 0.80 * i / 5.0
    h.bar(U_LEFT.at(bu, 0.04, 0.48), U_LEFT.at(bu, 0.52, 0.48), 0.016, 'timber', 0.90)
for d in (-1, 1):
    bu = bal_u + d * 0.54
    for oo in (0.16, 0.32):
        h.bar(U_LEFT.at(bu, 0.04, oo), U_LEFT.at(bu, 0.52, oo), 0.016, 'timber', 0.90)
# เพิงหลังคาเล็กเหนือระเบียงซ้าย
h.shed(U_LEFT, bal_u - 0.62, bal_u + 0.62, 1.24, 1.54, 0.54, 'roof', False, 0.0, 0.18)
# หน้าต่างจั่วซ้ายบน
g_left = h.gables[0]
h.window(g_left, g_left.L * 0.50, 0.28, 0.36, 0.46, False, False, False, 'timber')

# ประตูคู่โกดังกว้างชั้นล่างด้านซ้าย (B_LEFT) + ช่องลมหิน
h.door(B_LEFT, B_LEFT.L * 0.54, 1.06, 1.46, 'timber', False, False, 'door')
h.slab(B_LEFT, B_LEFT.L * 0.54 - 0.02, B_LEFT.L * 0.54 + 0.02, 0.02, 1.46, 0.055, 0.075, 'timber', 0.65)
h.slit(B_LEFT, 0.40, 0.88, 0.18, 0.40, 'sand')

# ---- ช่องเปิดในลานตัว L (B_FRONT_L, U_FRONT_L, B_INNER_W, U_INNER_W)
h.door(B_FRONT_L, 0.88, 0.92, 1.42, 'timber', False, False, 'plank')
h.slab(B_FRONT_L, 0.86, 0.90, 0.02, 1.42, 0.055, 0.075, 'timber', 0.65)
h.window(B_FRONT_L, 1.88, 0.72, 0.42, 0.52, False, False, False, 'sand')
h.lamp(B_FRONT_L, 1.44, 1.26)
h.window(U_FRONT_L, 0.72, 0.40, 0.44, 0.56, True, False, False, 'timber')
h.window(U_FRONT_L, 1.70, 0.40, 0.44, 0.56, True, False, False, 'timber')

h.window(B_INNER_W, 0.84, 0.76, 0.40, 0.50, False, False, False, 'sand')
h.window(U_INNER_W, 0.84, 0.42, 0.44, 0.56, True, False, False, 'timber')

# ---- ผนังด้านขวา (+X) และด้านหลัง (+Y)
for ru in (0.90, 2.10, 3.20):
    h.window(B_RIGHT, ru, 0.76, 0.40, 0.50, False, False, False, 'sand')
for ru in (0.95, 2.15, 3.30):
    h.window(U_RIGHT, ru, 0.42, 0.44, 0.56, True, False, False, 'timber')
g_right = h.gables[1]
h.window(g_right, g_right.L * 0.50, 0.28, 0.36, 0.46, False, False, False, 'timber')

h.door(B_BACK, 1.20, 0.88, 1.40, 'timber', True, False, 'door')
h.window(B_BACK, 2.55, 0.76, 0.42, 0.52, False, False, False, 'sand')
h.window(B_BACK, 3.60, 0.76, 0.42, 0.52, False, False, False, 'sand')
for bu in (0.95, 2.25, 3.55):
    h.window(U_BACK, bu, 0.42, 0.44, 0.56, True, bu == 2.25, False, 'timber')

# ---- ชานไม้เตี้ยหน้าประตูแบบต่อชนสนิทไร้รอยซ้อน (แทนท่าเรือและน้ำ)
DECK_Z = 0.22
def low_deck(x0, x1, y0, y1, z_top=DECK_Z, plank_axis='x', posts=()):
    h.block(((x0 + x1) / 2, (y0 + y1) / 2, 0.0), (x1 - x0 - 0.04, y1 - y0 - 0.04, z_top - 0.05), 'timber', 0.0, 0.62)
    if plank_axis == 'x':
        n = max(4, round((y1 - y0) / 0.22))
        st = (y1 - y0) / n
        for i in range(n):
            yy = y0 + (i + 0.5) * st
            h.block(((x0 + x1) / 2, yy, z_top - 0.06), (x1 - x0, st - 0.025, 0.06), 'plank', 0.0, R.uniform(0.86, 1.04))
    else:
        n = max(4, round((x1 - x0) / 0.22))
        st = (x1 - x0) / n
        for i in range(n):
            xx = x0 + (i + 0.5) * st
            h.block((xx, (y0 + y1) / 2, z_top - 0.06), (st - 0.025, y1 - y0, 0.06), 'plank', 0.0, R.uniform(0.86, 1.04))
    for px, py in posts:
        h.bar((px, py, -0.02), (px, py, z_top + 0.14), 0.052, 'timber', 0.90)

# ชานลานตัว L (x = -2.26..0.12) และชานข้างซ้าย (x = -2.80..-2.26) ต่อชนกันพอดี
low_deck(-2.26, 0.12, -2.02, -0.36, DECK_Z, 'x', [(0.04, -1.94), (-2.20, -1.94)])
low_deck(-2.80, -2.26, -2.02, 1.36, DECK_Z, 'y', [(-2.72, 1.28)])
# ขั้นบันไดไม้เตี้ยขึ้นชานด้านหน้า (-Y) และด้านซ้าย (-X)
h.block((-1.10, -2.18, 0.0), (1.35, 0.30, 0.11), 'plank', 0.0, 0.98)
h.block((-2.90, 0.25, 0.0), (0.22, 1.08, 0.11), 'plank', 0.0, 0.98)

# ชานหิน+ไม้เตี้ยหน้าประตูโค้งปีกหน้าขวา (พร้อมราวไม้เตี้ยมุมขวาตามภาพ)
h.block((1.16, -2.36, 0.0), (1.88, 0.64, 0.18), 'stone', 0.0, 0.98)
h.block((1.16, -2.62, 0.0), (1.30, 0.28, 0.09), 'sand', 0.0, 1.04)
for rx in (1.76, 2.06):
    h.bar((rx, -2.62, 0.14), (rx, -2.62, 0.66), 0.032, 'timber', 0.92)
h.bar((2.06, -2.14, 0.14), (2.06, -2.14, 0.66), 0.032, 'timber', 0.92)
h.bar((1.76, -2.62, 0.62), (2.06, -2.62, 0.62), 0.028, 'timber')
h.bar((2.06, -2.62, 0.62), (2.06, -2.14, 0.62), 0.028, 'timber')

# ---- ของเล่าเรื่องคลังสินค้า (วางบนระดับชาน DECK_Z หรือบนพื้น z=0 พอดี ไม่จมไม่ลอย)
# กลุ่ม 1: ลังไม้ซ้อน ถัง และกระสอบ บนชานไม้ในลานตัว L
crate(h, -0.34, -0.82, DECK_Z, 0.48, 0.12, 'plank')
crate(h, -0.32, -0.80, DECK_Z + 0.48, 0.36, -0.22, 'plank')
barrel_at(-0.34, -1.42, DECK_Z, 0.20, 0.46, 'timber')
barrel_at(-0.80, -1.56, DECK_Z, 0.18, 0.42, 'timber')
sack_at(-0.84, -0.78, DECK_Z, 0.19, 'sand')

# กลุ่ม 2: ถังกับลังบนชานไม้ด้านซ้าย (มุมหน้าซ้าย + หลักไม้ผูกเชือกเตี้ย)
barrel_at(-2.52, -1.54, DECK_Z, 0.19, 0.44, 'timber')
barrel_at(-2.06, -1.66, DECK_Z, 0.18, 0.42, 'timber')
crate(h, -2.52, -0.94, DECK_Z, 0.42, -0.08, 'plank')
h.bar((-2.72, -1.94, 0.0), (-2.72, -1.94, 0.54), 0.068, 'timber', 0.88)

# กลุ่ม 3: สินค้าข้างผนังขวา (+X)
crate(h, 2.48, -1.48, 0.0, 0.46, 0.20, 'plank')
barrel_at(2.48, -0.88, 0.0, 0.20, 0.46, 'timber')
sack_at(2.46, -0.36, 0.0, 0.21, 'sand')
sack_at(2.48, 0.06, 0.0, 0.19, 'sand')

# กลุ่ม 4: มุมหลังบ้าน (ลัง ถัง กระสอบข้างประตูหลัง + เถาวัลย์และพุ่มไม้ชิดผนังหิน)
crate(h, -0.18, 2.32, 0.0, 0.48, -0.15, 'plank')
barrel_at(-0.74, 2.30, 0.0, 0.20, 0.46, 'timber')
barrel_at(-1.18, 2.26, 0.0, 0.18, 0.42, 'timber')
sack_at(0.32, 2.28, 0.0, 0.20, 'sand')

# เถาวัลย์และพุ่มไม้เล็กพองามชิดมุมหิน
h.ivy(B_RIGHT, 3.35, 1.85, 0.42, 4, 0.062)
h.ivy(B_BACK, 0.38, 1.75, 0.35, 4, 0.062)
h.ivy(B_BACK, 4.10, 1.80, 0.38, 4, 0.062)
h.ivy(B_LEFT, 0.18, 1.65, 0.25, 3, 0.060)
h.shrub(2.38, 2.08, 0.24, 6, 'bloom')
h.shrub(-2.40, 2.06, 0.22, 5, 'bloom')

h.done()
