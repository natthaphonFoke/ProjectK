"""แปลง 3x3 ช่อง: บ้านหลังที่ 1 เลเวล 2 (House 1 Level 2 - Upgraded Rural Farmhouse with Cart & Work Shed)
รันจากโฟลเดอร์โปรเจค:
  python tools/blender/trial/plot_house1_lv2.py assets/incoming/plots/house1_lv2.glb
หรือผ่าน Blender CLI:
  blender --background --python tools/blender/trial/plot_house1_lv2.py -- assets/incoming/plots/house1_lv2.glb
ถ่ายภาพตรวจ:
  godot --path . --script res://tools/shots/plot.gd -- assets/incoming/plots/house1_lv2.glb 3 566775 ../plot-shots/house1_lv2

อ่านจากภาพ (แบบจำลอง 4 ด้าน - บ้านหลังที่ 1 เลเวล 2)
ก้อนใหญ่ 3 ก้อน:
  1. ตัวบ้านไร่สองชั้นด้านซ้ายหลัง (สันหลังคาซ้าย-ขวา ชั้นล่างหินก่อ ชั้นบนโครงไม้ปูนครีม หลังคาหินชนวน มีหน้าต่างหลังคาจั่วหน้า-หลัง)
  2. เพิงเก็บของเปิดโล่งด้านขวาของตัวบ้าน (หลังคาไม้แผ่นสีน้ำตาลอุ่น ตัดกับหลังคาหินชนวน ข้างในมีกองฟืน กองฟาง ถังไม้ และชั้นไม้)
  3. ลานดินหน้าบ้านต่อจากทางเข้าถึงซุ้มประตูบ้าน มีรถเข็นฟางด้านขวาและราวตากผ้าด้านซ้าย
จุดเด่นจากไกล:
  - บ้านสองชั้นหลังคาหินชนวนสีเทาอมฟ้า `566775` คู่เพิงข้างหลังคาไม้สีน้ำตาลอุ่น
  - ปล่องไฟหินสูงกลางจั่วด้านซ้าย (`-x`) และหน้าต่างหลังคาจั่วเล็กหน้า-หลัง
  - ซุ้มประตูหน้าบ้านมีหลังคาหินชนวน บานหน้าต่างสีเขียวหม่นพร้อมกระบะดอกไม้
ของเล่าเรื่อง (7 อย่าง):
  1. ซุ้มประตูหน้าบ้านพร้อมบันไดหิน โคมไฟอุ่น และกระบะดอกไม้ทุกหน้าต่างหน้า
  2. เพิงไม้ด้านขวาพร้อมกองฟืนหันปลายตัด กองฟาง (แต้มพู่กัน facing_dab) ถังไม้ และชั้นไม้ด้านหลัง
  3. รถเข็นสองล้อบรรทุกฟางด้านหน้าขวา
  4. ราวตากผ้าด้านหน้าซ้าย (เสื้อ กางเกง ผ้าปูสีขาว — อนุญาตตาม ART_STYLE.md)
  5. กองไม้กระดาน พลั่ว และมัดฟางเล็กหน้าเพิงขวา
  6. ถังไม้และตอไม้ด้านหลังบ้าน
  7. รั้วไม้เตี้ยพร้อมเสาหินรอบแปลง 3x3 พุ่มไม้ 2 พุ่ม และทางเดินแผ่นหินปู

สิ่งที่ตัดออก/ปรับจากภาพอ้างอิงตามกติกาเจ้าของ:
  - ตัดแท่นหินขอบแปลงและพื้นดิน/หญ้าออก (เกมวาดพื้นเอง)
  - ไม่ปั้นต้นไม้ใหญ่ติดในโมเดล (วางพุ่มไม้พู่กันมีแต้มผลสีแดงด้านหน้าซ้ายแทน และจดตำแหน่งต้นผลไม้ `(-2.12, -0.78)` ไว้ใน LOG เผื่อ Claude วาง `tree_fruit` ตอนนำเข้าเกม)
  - กองฟางใช้แต้มพู่กัน `facing_dab` ตามกติกา `ART_STYLE.md` ไม่ใช้ก้อนทรงกลมทึบ

ผัง มองจากบน (+y หลัง, -y หน้าและประตู, แปลง 3x3 คือ -3 ถึง 3, รั้วอยู่ที่ ±2.64)
  (-2.64, 2.64)--------[รั้วหลัง+เสาหิน]--------(2.64, 2.64)
     พุ่มซ้าย(-2.18,2.14)  ถัง/ตอไม้หลัง(-0.92,2.24)
     ปล่องไฟ(-1.82,1.02)  [บ้านหลัก (-0.52, 1.02)]  [เพิงไม้ขวา (1.15, 1.02)]
                          (ซุ้มประตู -0.52, -0.10)
     พุ่มหน้าซ้าย(-2.12,-0.78)                      กองไม้/ฟางขวา(2.08,-0.22)
     ราวตากผ้า(-2.18,-1.84 → -1.10,-1.88)           รถเข็นฟาง(1.34,-1.72)
  (-2.64,-2.64)----[ทางเข้าเปิดกว้าง 1.72]----(2.64,-2.64)
"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from works_level2 import *

CELLS = 3
EDGE = CELLS - .36  # 2.64 แนวรั้ว


def hay_mound(h, cx, cy, cz, rx, ry, rz, count=72, dab_size=(.070, .098)):
    """กองฟางแบบแต้มพู่กัน facing_dab สีฟางหม่นผสม sand และ hay (ตาม ART_STYLE.md)"""
    R = dabs.R
    for i in range(count):
        a = R.random() * TAU
        r_frac = R.random() ** .55
        height_frac = (1.0 - r_frac * .80) * R.uniform(.68, 1.10)
        px = cx + math.cos(a) * rx * r_frac
        py = cy + math.sin(a) * ry * r_frac
        pz = cz + max(.025, rz * height_frac)
        n = Vector((math.cos(a) * r_frac, math.sin(a) * r_frac, .68 + height_frac)).normalized()
        c = R.choice(['sand', 'hay', 'sand', 'hay', 'sand'])
        k = R.uniform(*dab_size)
        h.facing_dab(Vector((px, py, pz)), k, k * .78, c, .78 + .24 * min(1.0, height_frac), n, False, .25)


def wall_lantern(h, w, u, v):
    """โคมไฟติดผนังแสงอุ่น"""
    h.bar(w.at(u, v, 0), w.at(u, v, .18), .014, 'iron', .82, 5)
    c = w.at(u, v - .11, .17)
    h.block((c.x, c.y, c.z - .05), (.08, .08, .12), 'gold', 0, 1.12)
    h.block((c.x, c.y, c.z + .07), (.11, .11, .026), 'iron', 0, .82)
    h.block((c.x, c.y, c.z - .07), (.10, .10, .022), 'iron', 0, .82)


def shuttered_window(h, w, u, v, wide=.34, high=.38, shutters=True, flowers=False):
    """หน้าต่างกรอบไม้ บานพับสีเขียวหม่น (shutter) และกระบะดอกไม้"""
    R = dabs.R
    h.slab(w, u - wide / 2 - .05, u + wide / 2 + .05, v - .04, v + high + .05, -.02, .048, 'timber', .86)
    h.quad([w.at(u - wide / 2, v, .052), w.at(u + wide / 2, v, .052),
            w.at(u + wide / 2, v + high, .052), w.at(u - wide / 2, v + high, .052)], 'glass', .92, w.n, .5)
    h.slab(w, u - .014, u + .014, v, v + high, .052, .068, 'timber', .98)
    h.slab(w, u - wide / 2, u + wide / 2, v + high * .52 - .012, v + high * .52 + .012, .052, .068, 'timber', .98)
    h.slab(w, u - wide / 2 - .08, u + wide / 2 + .08, v - .08, v - .035, 0, .09, 'timber', .94)
    if shutters:
        sw = wide * .42
        for d in (-1, 1):
            x0, x1 = sorted((u + d * (wide / 2 + .04), u + d * (wide / 2 + .04 + sw)))
            h.slab(w, x0, x1, v - .01, v + high + .01, .02, .062, 'shutter', R.uniform(.90, 1.06))
            for k in (.26, .52, .78):
                h.slab(w, x0 + .015, x1 - .015, v + high * k - .012, v + high * k + .012, .060, .070, 'shutter', .68)
    if flowers:
        h.slab(w, u - wide / 2 - .05, u + wide / 2 + .05, v - .16, v - .04, .03, .16, 'timber', .84)
        for i in range(10):
            p = w.at(u + R.uniform(-wide * .46, wide * .46), v - .02 + R.uniform(-.03, .08), R.uniform(.09, .18))
            c = R.choice(['leaf', 'leaf', 'leaf', 'bloom', 'gold'])
            k = R.uniform(.044, .066)
            h.facing_dab(p, k, k * .82, c, R.uniform(.75, 1.05), w.n + Z * .5, False, .25)


def gable_dormer(s, side, u, wide=.48, v=.24, tall=.32, rise=.25):
    """หน้าต่างหลังคาจั่วเล็ก วางต่ำกว่าสันหลังคาใหญ่ไม่ให้โผล่ทะลุอีกฝั่ง"""
    h = s.h
    c = s.roof(side, u, v)
    back = (tall + rise) / max(.35, s.rise) + .12
    d = Vector((-side, 0, 0))
    f = Side((c - d * wide / 2).to_2d(), d.to_2d(), wide, c.z - .06)
    h.face([f.at(0, 0), f.at(wide, 0), f.at(wide, tall), f.at(wide / 2, tall + rise), f.at(0, tall)], PLASTER, 1.0, f.n, .5)
    for e in (0, 1):
        x = f.at(wide * e, 0)
        h.face([x, x + Z * tall, x - f.n * back + Z * tall, x - f.n * back], PLASTER, .84, d * (1 if e else -1), .5)
        h.beam(f, (wide * e + (.035 if e == 0 else -.035), 0), (wide * e + (.035 if e == 0 else -.035), tall), .06, .03)
    h.beam(f, (0, tall), (wide, tall), .06, .035)
    h.beam(f, (wide / 2, tall), (wide / 2, tall + rise - .03), .05, .03)
    pane(h, Side(f.at(0, 0, .025).to_2d(), f.d.to_2d(), f.L, f.z), wide / 2, .04, wide * .46, tall * .68)
    for e in (-1, 1):
        half = wide / 2 + .08
        up = (d * e * rise + Z * (wide / 2)).normalized()
        drop = rise / (wide / 2)
        P = lambda a, vv, l=0, e=e: f.at(wide / 2 + e * half * (1 - vv), tall + rise + .02 - half * drop * (1 - vv),
                                         .11 - (back + .08) * (a if e > 0 else 1 - a)) + up * l
        s.cover(P, up, back + .08, half * math.hypot(1, drop), s.roofing)
    h.bar(f.at(wide / 2, tall + rise + .05, .13), f.at(wide / 2, tall + rise + .05, -back), .028, 'timber', .94, 6)


def front_porch_entry(s, w, u):
    """ซุ้มประตูหน้าบ้านพร้อมหลังคาเพิงหินชนวน เสาไม้คู่ ประตูไม้ บันไดหิน และโคมอุ่น"""
    h, R = s.h, dabs.R
    wide, high = .46, .94
    for d in (-1, 1):
        x0, x1 = sorted((u + d * wide / 2, u + d * (wide / 2 + .07)))
        h.slab(w, x0, x1, 0, high + .03, -.03, .055, 'timber', .86)
    h.slab(w, u - wide / 2 - .10, u + wide / 2 + .10, high, high + .07, -.03, .065, 'timber', .90)
    for i in range(3):
        a = u - wide / 2 + wide * i / 3 + .004
        b = u - wide / 2 + wide * (i + 1) / 3 - .004
        h.slab(w, a, b, .02, high, -.01, .038, 'door', R.uniform(.86, 1.04))
    for vz in (.22, .74):
        h.slab(w, u - wide / 2 + .02, u + wide / 2 - .06, vz - .02, vz + .02, .040, .054, 'iron', .88)
    h.solid(w.at(u + wide * .30, .48, .062), .022, 'gold')
    p1 = w.at(u, 0, .23)
    h.soft = True
    h.block((p1.x, p1.y, -.35), (.80, .46, .47), 'stone', 0, 1.00)
    p2 = w.at(u, 0, .54)
    h.block((p2.x, p2.y, -.38), (.74, .20, .44), 'stone', 0, .96)
    h.soft = False
    pw, pout, hi, lo = .37, .45, 1.24, 1.00
    for d in (-1, 1):
        p = w.at(u + d * pw, 0, pout - .04)
        h.block((p.x, p.y, -.25), (.08, .08, .25 + lo), 'timber', 0, .86)
        h.bar(w.at(u + d * pw, lo - .22, pout - .04), w.at(u + d * (pw - .15), lo - .04, pout - .04), .020, 'timber', .88, 5)
    h.bar(w.at(u - pw - .06, lo - .04, pout - .04), w.at(u + pw + .06, lo - .04, pout - .04), .038, 'timber', .88, 6)
    over = .09
    grade = (hi - lo) / pout
    up = (w.n * grade + Z).normalized()
    P = lambda uu, vv, l=0: w.at(u - pw - over + (2 * pw + 2 * over) * uu,
                                 lo - over * grade + (hi - lo + over * grade) * vv,
                                 (pout + over) * (1 - vv)) + up * l
    s.cover(P, up, 2 * pw + 2 * over, (pout + over) * math.hypot(1, grade), s.roofing)
    # โคมไฟอุ่นยื่นจากเสาซุ้มประตูขวาให้เห็นชัดจากมุมหน้า
    lp = w.at(u + pw + .04, .82, pout - .02)
    h.bar(lp, lp + w.d * .09, .014, 'iron', .82, 5)
    c = lp + w.d * .09 - Z * .10
    h.block((c.x, c.y, c.z - .05), (.08, .08, .12), 'gold', 0, 1.12)
    h.block((c.x, c.y, c.z + .07), (.11, .11, .026), 'iron', 0, .82)
    h.block((c.x, c.y, c.z - .07), (.10, .10, .022), 'iron', 0, .82)


def gable_chimney(s, k, u=.50, high=.24):
    """ปล่องไฟหินทรงสอบขึ้นกลางผนังจั่วด้านซ้าย พร้อมจุด smoke"""
    h, R = s.h, dabs.R
    w = h.sides(-s.a, s.a, -s.b, s.b, 0)[k]
    p = w.at(w.L * u, 0, .14)
    top = s.peak + high
    wide = lambda z: .54 if z < .90 else .54 - .16 * (z - .90) / .45 if z < 1.35 else .38
    rows = round((top + .30) / .14)
    tall = (top + .30) / rows
    for i in range(rows):
        z = -.30 + tall * i
        a = wide(z + tall / 2)
        d = a * .90
        for j, q in enumerate(h.sides(p.x - d / 2, p.x + d / 2, p.y - a / 2, p.y + a / 2, z)):
            h.quad([q.at(0, 0), q.at(q.L, 0), q.at(q.L, tall + .01), q.at(0, tall + .01)], 'stone', .46, q.n, .42)
            cuts = [0, .44, 1] if (i + j) % 2 else [0, .56, 1]
            for x, y in zip(cuts, cuts[1:]):
                x, y = [min(max(c + (R.uniform(-.05, .05) if 0 < c < 1 else 0), 0), 1) * q.L for c in (x, y)]
                h.slab(q, x + .005 - (.018 if x == 0 else 0), y - .005 + (.018 if y == q.L else 0), .005, tall - .005, 0, .026 + R.uniform(-.005, .009), 'stone', R.uniform(.78, 1.04))
    h.soft = True
    h.block((p.x, p.y, top), (.48, .48, .085), 'stone', 0, 1.04)
    h.soft = False
    h.block((p.x, p.y, top + .08), (.22, .22, .045), 'iron', 0, .62)
    s.smoke = Vector((p.x, p.y, top + .16))


def work_shed_lean(s, k, u0=.04, u1=.96, out=1.24, hi=1.32, lo=.90):
    """เพิงเก็บของเปิดโล่งด้านขวาของบ้าน หลังคาไม้แผ่นสีน้ำตาลอุ่น ตัดกับหลังคาหินชนวน"""
    h = s.h
    w = h.sides(-s.a, s.a, -s.b, s.b, 0)[k]
    x0, x1 = w.L * u0, w.L * u1
    over = .14
    grade = (hi - lo) / out
    up = (w.n * grade + Z).normalized()
    P = lambda u, v, l=0: w.at(x0 - over + (x1 - x0 + 2 * over) * u,
                               lo - over * grade + (hi - lo + over * grade) * v,
                               (out + over) * (1 - v)) + up * l
    s.cover(P, up, x1 - x0 + 2 * over, (out + over) * math.hypot(1, grade), 'wood')
    xs = [x0 + .08, (x0 + x1) / 2, x1 - .08]
    for i, x in enumerate(xs):
        p = w.at(x, 0, out - .08)
        h.soft = True
        h.block((p.x, p.y, -.40), (.10, .10, .40 + lo - .04), 'timber', 0, .86)
        h.soft = False
        h.block((p.x, p.y, -.25), (.17, .17, .33), 'stone', 0, .98)
        if i > 0:
            h.bar(w.at(x, lo - .26, out - .08), w.at(x - .22, lo - .05, out - .08), .022, 'timber', .90, 5)
        if i < len(xs) - 1:
            h.bar(w.at(x, lo - .26, out - .08), w.at(x + .22, lo - .05, out - .08), .022, 'timber', .90, 5)
        h.bar(w.at(x, lo - .24, out - .08), w.at(x, lo - .04, out - .32), .022, 'timber', .86, 5)
    h.bar(w.at(x0 - .08, lo - .05, out - .08), w.at(x1 + .08, lo - .05, out - .08), .044, 'timber', .88, 6)
    for x in (x0 + .08, x1 - .08):
        h.bar(w.at(x, hi - .08, 0), w.at(x, lo - .05, out - .08), .034, 'timber', .84, 6)


def fill_work_shed(s):
    """ของใต้เพิงด้านขวา: กองฟืนหันปลายตัดมาด้านหน้า กองฟางแต้มพู่กัน ถังไม้ และชั้นเก็บไม้กระดานด้านหลัง"""
    h, R = s.h, dabs.R
    # กองฟืนหันหน้าตัดมาทาง -y (มองจากหน้าแปลงเห็นวงปีไม้ชัดเจน)
    r_log = .054
    for row, count in enumerate((5, 4, 4, 3, 2)):
        for i in range(count):
            vx = 1.24 + (i + (5 - count) * .5) * r_log * 2.02
            vz = .04 + r_log + row * r_log * 1.72
            jy = R.uniform(-.03, .03)
            log(h, (vx, -.46 + jy, vz), (vx, -.04 + jy, vz), r_log * R.uniform(.92, 1.06), 6, (.68, .92))
    # ถังไม้หน้าขวาใต้เพิง
    h.barrel(1.92, -.48, .15, .40)
    # กองฟางใหญ่แบบแต้มพู่กัน facing_dab ขวา-กลางเพิง
    hay_mound(h, 1.82, .14, 0.0, .34, .32, .52, 74, (.075, .105))
    # ชั้นไม้เก็บไม้กระดานด้านหลังเพิง
    for ux in (1.24, 1.66):
        for uy in (.44, .68):
            h.block((ux, uy, -.08), (.045, .045, .64), 'timber', 0, .84)
    for vz in (.18, .44):
        h.block((1.45, .56, vz), (.48, .28, .04), 'plank', 0, .92)
        for k in range(3):
            h.block((1.45 + R.uniform(-.02, .02), .48 + k * .08, vz + .04), (.44, .065, .04), 'sand', 0, R.uniform(.90, 1.02))
    # ถังไม้ด้านหลังเพิงขวา (ตามภาพด้านหลัง)
    h.barrel(1.94, .66, .15, .40)


def farmhouse():
    """บ้านไร่สองชั้น (สันหลังคาซ้าย-ขวา) ชั้นล่างหินก่อ ชั้นบนโครงไม้ปูนครีม ปล่องไฟซ้าย ซุ้มประตูหน้า และเพิงไม้ด้านขวา"""
    s = Work('house1', 1.06, .78, 2.08, 3.08, 'slate')
    h = s.h
    homestead.FOOT = 0
    storey = 1.12
    W = h.sides(-s.a, s.a, -s.b, s.b, 0)
    for w in W:
        masonry(h, w, storey, .155)
    U = s.half_timber(storey)
    s.top()

    front_porch_entry(s, W[0], s.a)
    for u in (.29, 2 * s.a - .29):
        shuttered_window(h, Side(W[0].at(0, 0, .025).to_2d(), W[0].d.to_2d(), W[0].L, W[0].z), u, .38, .26, .34, True, True)
    for u in (.44, 2 * s.a - .44):
        shuttered_window(h, Side(U[0].at(0, 0, .03).to_2d(), U[0].d.to_2d(), U[0].L, U[0].z), u + .05, .24, .32, .36, True, True)

    gable_dormer(s, -1, .50, .48, .24, .32, .25)
    gable_dormer(s, 1, .50, .44, .14, .25, .19)
    # ไม้คร่อมสันหลังคา 2 คู่ตามภาพอ้างอิง
    for u in (.20, .80):
        for d in (-1, 1):
            h.bar(s.roof(d, u, .76, .065), Vector((s.roof(d, u, 1, 0).x, 0, s.peak + .12)), .026, 'timber', .92, 5)

    shuttered_window(h, Side(W[2].at(0, 0, .025).to_2d(), W[2].d.to_2d(), W[2].L, W[2].z), .58, .38, .32, .34, False, False)
    shuttered_window(h, Side(U[2].at(0, 0, .03).to_2d(), U[2].d.to_2d(), U[2].L, U[2].z), .55, .24, .32, .36, True, False)
    shuttered_window(h, Side(U[2].at(0, 0, .03).to_2d(), U[2].d.to_2d(), U[2].L, U[2].z), 1.48, .24, .30, .34, False, False)

    ws_r = Side(U[1].at(0, 0, .03).to_2d(), U[1].d.to_2d(), U[1].L, U[1].z)
    for u in (.44, 1.20):
        shuttered_window(h, ws_r, u, .30, .28, .34, True, False)

    work_shed_lean(s, 1, .04, .96, 1.24, 1.32, .90)
    fill_work_shed(s)

    gable_chimney(s, 3, .50, .24)

    s.finish(-.52, 1.02, 0)


def hay_cart(x, y, turn):
    """รถเข็นสองล้อบรรทุกฟางสีฟางธรรมชาติ (facing_dab ละเอียด) คานลากยื่นทาง +x"""
    h = pale(House('hay_cart'))
    for e in (-.30, .30):
        wheel(h, -.04, e, .22, 6, .024)
    h.bar((-.04, -.31, .22), (-.04, .31, .22), .028, 'timber', .80, 6)
    tray(h, -.38, .36, .46, .28, .22, 2)
    hay_mound(h, -.02, 0.0, .34, .32, .20, .26, 52, (.065, .090))
    for e in (-.17, .17):
        h.bar((.32, e, .30), (.94, e * 1.06, .04), .024, 'plank', .95, 6)
    put(h, x, y, turn)


def laundry_sunk(name, a, b, goods, high=.98):
    """ราวตากผ้าทรงเสื้อ กางเกง และผ้าปูสีขาว-พาสเทลหม่น จมจุดกลาง SINK (อนุญาตตาม ART_STYLE.md)"""
    h, R = pale(House(name)), dabs.R
    a, b = Vector((*a, 0)), Vector((*b, 0))
    mid = (a + b) / 2
    a, b = a - mid, b - mid
    d = (b - a).normalized()
    out = Vector((d.y, -d.x, 0))
    for p in (a, b):
        h.limb([p - Z * .28, p + Z * high, p + Z * (high + .08)], [.042, .036, .018], 'timber', 7, .90)
        h.bar(p - out * .14 + Z * (high - .03), p + out * .14 + Z * (high - .03), .022, 'timber', .94, 6)
    rope = lambda u: a.lerp(b, u) + Z * (high - .02 - .08 * math.sin(math.pi * u))
    for i in range(8):
        h.limb([rope(i / 8), rope((i + 1) / 8)], [.008, .008], 'sand', 4, .9)
    long = (b - a).length
    wide = {'s': .24, 't': .18, 'b': .30, 'n': .16}
    gap = (long - .12 - sum(wide[k] for k in goods)) / (len(goods) + 1)
    u = .06 + gap
    dyes = ['bloom', 'plaster', 'shutter', 'plaster', 'gold']
    for i, k in enumerate(goods):
        w, dye = wide[k], 'plaster' if k == 'b' else dyes[i % len(dyes)]
        at = lambda x, y, u=u: rope((u + x) / long) - Z * (y + .01)
        o, l = out * 1.0 + Z * .2, R.uniform(.98, 1.06)

        def piece(x0, x1, y0, y1, n=2, shade=1.0):
            for q in range(n):
                v0, v1 = y0 + (y1 - y0) * q / n, y0 + (y1 - y0) * (q + 1) / n
                h.face([at(x0, v0), at(x1, v0), at(x1, v1), at(x0, v1)], dye, l * shade, o, [v0, v0, v1, v1], 1)
                h.face([at(x1, v0), at(x0, v0), at(x0, v1), at(x1, v1)], dye, l * shade * .90, -o, [v0, v0, v1, v1], 1)

        if k == 's':
            piece(.05, w - .05, 0, .30, 2)
            piece(0, .055, .01, .14, 1, .94)
            piece(w - .055, w, .01, .14, 1, .94)
        elif k == 't':
            piece(0, w, 0, .11, 1)
            piece(0, w / 2 - .012, .11, .35, 2)
            piece(w / 2 + .012, w, .11, .35, 2, .95)
        else:
            drop = .38 if k == 'b' else .24
            piece(0, w, 0, drop, 3)
        for px in (.03, w - .03):
            h.block(at(px, .02), (.020, .028, .048), 'timber', math.atan2(d.y, d.x), .80)
        u += w + gap
    put(h, mid.x, mid.y, 0)


def right_yard_goods(x, y, turn):
    """มัดฟางเล็ก ไม้กระดาน และพลั่วข้างเพิงขวา (ตามภาพด้านขวา)"""
    h = pale(House('right_yard_goods'))
    hay_mound(h, -.04, .14, 0.0, .25, .21, .25, 42, (.065, .090))
    for k in range(3):
        h.block((.08, -.16 + k * .082, .02), (.54, .068, .04), 'plank', .05 * (k - 1), .92 + k * .03)
    h.bar((-.28, -.22, .03), (.20, -.26, .05), .015, 'plank', .95, 5)
    h.block((-.34, -.22, .01), (.12, .10, .024), 'slate', .08, .92)
    put(h, x, y, turn)


def back_goods(x, y, turn):
    """ถังไม้และตอไม้หลังบ้าน (ตามภาพด้านหลัง)"""
    h = House('back_goods')
    h.barrel(-.16, .02, .15, .40)
    log(h, (.22, -.04, -.10), (.22, -.039, .24), .15, 10)
    put(h, x, y, turn)


def fruit_bush(name, x, y, size):
    """พุ่มไม้พู่กันมีแต้มผลสีแดงเล็กๆ (สื่อถึงต้นผลไม้ด้านหน้าซ้ายโดยไม่ปั้นต้นไม้ใหญ่ตามกติกา)"""
    h, R = House(name), dabs.R
    for i in range(52):
        d = Vector((R.gauss(0, 1), R.gauss(0, 1), abs(R.gauss(0, .95)))).normalized()
        k = .090 * R.uniform(.85, 1.2)
        c = 'bloom' if i < 6 and d.z > .35 else 'leaf'
        h.facing_dab(Vector((d.x * size, d.y * size, -.02 + d.z * size * 1.25)), k, k * .85, c, .55 + .45 * d.z, d + Z * .4, False, .25)
    put(h, x, y)


def plot():
    dabs.start(301)
    homestead.FOOT = 0
    # 1. ตัวบ้าน + เพิงข้างขวา + กองฟืน/กองฟาง/ถังไม้/ชั้นไม้ใต้เพิง
    farmhouse()

    # 2. ของชิ้นใหญ่ในลาน
    hay_cart(1.54, -1.42, -162)
    laundry_sunk('laundry', (-2.18, -1.84), (-1.10, -1.88), 'stbn')
    right_yard_goods(2.04, -.48, -20)

    # 3. ของเล็กหลังบ้าน พุ่มไม้ 2 พุ่ม รั้วไม้เสาหินรอบแปลง 3x3 แผ่นหินปู และเศษไม้
    back_goods(-.92, 2.24, 12)
    fruit_bush('bush_a', -2.12, -.78, .25)
    homestead.tree('fruit', -2.12, -.78, .50)
    bush('bush_b', -2.18, 2.14, .19)

    f = EDGE  # 2.64
    fence('fence_left', [(-.88, -f), (-f, -f), (-f, 0.0), (-f, f)])
    fence('fence_back', [(-f, f), (0.0, f), (f, f)])
    fence('fence_right', [(f, f), (f, 0.0), (f, -f), (.88, -f)])
    corners([(-f, -f), (f, -f), (-f, f), (f, f),
             (-.88, -f), (.88, -f), (-f, 0.0), (f, 0.0), (0.0, f)])

    paving([(0.0, -2.20, .65, 11), (-.22, -1.30, .75, 14), (-.48, -.55, .55, 10)])
    litter([(.95, -.20, .55, 12), (1.75, -.40, .55, 10)])


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    plot()
    target = os.path.abspath(args[0])
    os.makedirs(os.path.dirname(target), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=target, export_materials='NONE')
