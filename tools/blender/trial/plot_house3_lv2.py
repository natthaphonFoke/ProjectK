"""แปลง 3x3 ช่อง: บ้านหลังที่ 3 เลเวล 2 (House 3 Level 2 - Upgraded Hearthside Cottage with Fire Pit & Orchard)
รันจากโฟลเดอร์โปรเจค:
  python tools/blender/trial/plot_house3_lv2.py assets/incoming/plots/house3_lv2.glb
หรือผ่าน Blender CLI:
  blender --background --python tools/blender/trial/plot_house3_lv2.py -- assets/incoming/plots/house3_lv2.glb
ถ่ายภาพตรวจ:
  godot --path . --script res://tools/shots/plot.gd -- assets/incoming/plots/house3_lv2.glb 3 546674 ../plot-shots/house3_lv2

อ่านจากภาพ (แบบจำลอง 4 ด้าน - บ้านหลังที่ 3 เลเวล 2)
ก้อนใหญ่ 3 ก้อน:
  1. บ้านหลักสองชั้นด้านซ้ายหลัง (สันซ้าย-ขวา ชั้นล่างหินก่อ ชั้นบนโครงไม้ปูนครีม หลังคาหินชนวน หน้าต่างหลังคาจั่วหน้า ระเบียงหลังคาหินชนวนเต็มหน้าบ้าน และปล่องไฟหินซ้าย)
  2. ปีกบ้านชั้นเดียวต่อด้านขวา (ผนังปูนโครงไม้ หลังคาหินชนวนลดระดับ มีประตูหน้าต่าง โคมไฟอุ่น กระบะดอกไม้ขวา และเพิงเก็บฟืนหลังคาไม้ด้านหลัง)
  3. ลานกองไฟวงหินพร้อมขอนไม้นั่ง 4 ท่อนด้านหน้าขวา และทางเดินหินปูเชื่อมจากประตูรั้วหน้าถึงระเบียงบ้าน
จุดเด่นจากไกล:
  - บ้านสองชั้นหลังคาหินชนวนสีเทาอมฟ้า `546674` ต่อปีกชั้นเดียวด้านขวา ลดระดับสองขั้นแบบไม่สมมาตร
  - ระเบียงหลังคาหินชนวนยาวหน้าบ้านหลัก ปล่องไฟหินสูงด้านซ้าย และหน้าต่างหลังคาจั่วเด่นกลางหลังคาหน้า
  - วงหินกองไฟพร้อมขอนไม้นั่ง 4 ท่อนด้านหน้าขวา (มีจุด `fire` ให้เกมจุดเปลวไฟจริง)
ของเล่าเรื่อง (7 อย่าง):
  1. กองไฟวงหินพร้อมฟืนไขว้ ขอนไม้นั่ง 4 ท่อน และจุด `fire` หน้าขวา
  2. ระเบียงหน้าบ้านหลักมีหลังคาหินชนวน ราวไม้ บันไดหิน โคมอุ่น และกระบะดอกไม้ข้างบันได
  3. ปีกบ้านขวาพร้อมประตู โคมอุ่น ถังไม้ กระบะดอกไม้ด้านขวา และเพิงฟืนหลังคาไม้ด้านหลัง
  4. ราวตากผ้าด้านหน้าซ้าย (ผ้าตากอนุญาตตาม ART_STYLE.md)
  5. กระบะดอกไม้หลังบ้านและบานหน้าต่างสีเขียวหม่นรอบบ้าน
  6. พุ่มไม้แต้มผลสีแดงด้านหน้าซ้ายและพุ่มมุมหลังซ้าย
  7. รั้วไม้เตี้ยพร้อมเสาหินรอบแปลง 3x3 และทางเดินแผ่นหินปู

สิ่งที่ตัดออก/ปรับจากภาพอ้างอิงตามกติกาเจ้าของ:
  - ตัดแท่นหินขอบแปลงและพื้นดิน/หญ้าออก (เกมวาดพื้นเอง)
  - เว้นทางเข้าหน้าแปลงเปิดโล่งกว้าง 1.68 หน่วย (ไม่ใส่บานประตูรั้วขวางกลางทางเดินตามกฎ plot.gd)
  - ไม่ปั้นต้นไม้ใหญ่ติดโมเดล (ใส่พุ่มไม้แต้มผลสีแดงที่ `(-2.14, -0.78)` แทน และจดตำแหน่งเผื่อ Claude วาง `tree_fruit` ใน LOG)

ผัง มองจากบน (+y หลัง, -y หน้าและประตู, แปลง 3x3 คือ -3 ถึง 3, รั้วอยู่ที่ ±2.64)
  (-2.64, 2.64)--------[รั้วหลัง+เสาหิน]--------(2.64, 2.64)
     พุ่มซ้าย(-2.20,2.14)  [บ้านหลัก (-0.58, 1.18)]  [ปีกขวา (1.12, 1.18) + เพิงฟืนหลัง]
     ปล่อง(-1.82,1.18)     (ระเบียงหน้า -0.58, 0.14)
     พุ่มผลไม้หน้าซ้าย(-2.14,-0.78)
     ราวตากผ้า(-2.22,-1.78 → -1.26,-1.86)         ลานกองไฟ+ขอนนั่ง4ท่อน(1.12,-1.22)
  (-2.64,-2.64)----[ทางเข้าเปิดกว้าง 1.68]----(2.64,-2.64)
"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from works_level2 import *

CELLS = 3
EDGE = CELLS - .36  # 2.64 แนวรั้ว


def wall_lantern(h, w, u, v):
    """โคมไฟติดผนังแสงอุ่น"""
    h.bar(w.at(u, v, 0), w.at(u, v, .17), .014, 'iron', .82, 5)
    c = w.at(u, v - .11, .16)
    h.block((c.x, c.y, c.z - .05), (.08, .08, .115), 'gold', 0, 1.12)
    h.block((c.x, c.y, c.z + .065), (.105, .105, .024), 'iron', 0, .82)
    h.block((c.x, c.y, c.z - .068), (.095, .095, .022), 'iron', 0, .82)


def shuttered_window(h, w, u, v, wide=.32, high=.36, shutters=True, flowers=False):
    """หน้าต่างกรอบไม้ บานพับสีเขียวหม่น และกระบะดอกไม้"""
    R = dabs.R
    h.slab(w, u - wide / 2 - .045, u + wide / 2 + .045, v - .04, v + high + .045, -.02, .045, 'timber', .86)
    h.quad([w.at(u - wide / 2, v, .048), w.at(u + wide / 2, v, .048),
            w.at(u + wide / 2, v + high, .048), w.at(u - wide / 2, v + high, .048)], 'glass', .92, w.n, .5)
    h.slab(w, u - .013, u + .013, v, v + high, .048, .064, 'timber', .98)
    h.slab(w, u - wide / 2, u + wide / 2, v + high * .52 - .011, v + high * .52 + .011, .048, .064, 'timber', .98)
    h.slab(w, u - wide / 2 - .07, u + wide / 2 + .07, v - .075, v - .032, 0, .085, 'timber', .94)
    if shutters:
        sw = wide * .42
        for d in (-1, 1):
            x0, x1 = sorted((u + d * (wide / 2 + .035), u + d * (wide / 2 + .035 + sw)))
            h.slab(w, x0, x1, v - .01, v + high + .01, .02, .058, 'shutter', R.uniform(.90, 1.06))
    if flowers:
        h.slab(w, u - wide / 2 - .04, u + wide / 2 + .04, v - .15, v - .035, .03, .15, 'timber', .84)
        for i in range(9):
            p = w.at(u + R.uniform(-wide * .44, wide * .44), v - .02 + R.uniform(-.03, .07), R.uniform(.08, .16))
            c = R.choice(['leaf', 'leaf', 'leaf', 'bloom', 'gold'])
            k = R.uniform(.042, .062)
            h.facing_dab(p, k, k * .82, c, R.uniform(.75, 1.05), w.n + Z * .5, False, .25)


def wood_door(h, w, u, wide=.46, high=.92):
    """ประตูไม้มาตรฐานพร้อมกรอบไม้ บานพับเหล็ก และลูกบิดทอง"""
    R = dabs.R
    for d in (-1, 1):
        x0, x1 = sorted((u + d * wide / 2, u + d * (wide / 2 + .065)))
        h.slab(w, x0, x1, 0, high + .02, -.02, .05, 'timber', .86)
    h.slab(w, u - wide / 2 - .09, u + wide / 2 + .09, high, high + .065, -.02, .06, 'timber', .90)
    for i in range(3):
        a = u - wide / 2 + wide * i / 3 + .004
        b = u - wide / 2 + wide * (i + 1) / 3 - .004
        h.slab(w, a, b, .01, high, -.01, .034, 'door', R.uniform(.86, 1.04))
    for vz in (.22, .74):
        h.slab(w, u - wide / 2 + .02, u + wide / 2 - .06, vz - .018, vz + .018, .036, .048, 'iron', .88)
    h.solid(w.at(u + wide * .28, .46, .055), .020, 'gold')


def ground_planter(h, cx, cy, w, d, turn=0):
    """กระบะดอกไม้ไม้เตี้ยวางบนพื้นชิดผนัง/บันได"""
    R = dabs.R
    m = Matrix.Rotation(math.radians(turn), 3, 'Z')
    tall = .18
    h.block((cx, cy, -.06), (w, d, tall + .06), 'timber', math.radians(turn), .86)
    h.block((cx, cy, tall - .02), (w - .06, d - .06, .03), 'door', math.radians(turn), .55)
    for i in range(22):
        loc = m @ Vector((R.uniform(-w * .40, w * .40), R.uniform(-d * .35, d * .35), 0))
        c = R.choice(['leaf', 'leaf', 'leaf', 'bloom', 'gold'])
        k = R.uniform(.048, .072)
        h.facing_dab(Vector((cx + loc.x, cy + loc.y, tall + R.uniform(.02, .14))), k, k * .82, c, R.uniform(.72, 1.04), Z, False, .25)


def front_dormer(s, side, u, wide=.54, v=.18):
    """หน้าต่างหลังคาจั่วเด่นกลางหลังคาหน้า พร้อมกระบะดอกไม้ใต้ขอบหน้าต่าง"""
    h = s.h
    c = s.roof(side, u, v)
    tall, rise = .42, .30
    back = (tall + rise) / max(.35, s.rise) + .14
    d = Vector((-side, 0, 0))
    f = Side((c - d * wide / 2).to_2d(), d.to_2d(), wide, c.z - .08)
    h.face([f.at(0, 0), f.at(wide, 0), f.at(wide, tall), f.at(wide / 2, tall + rise), f.at(0, tall)], PLASTER, 1.0, f.n, .5)
    for e in (0, 1):
        x = f.at(wide * e, 0)
        h.face([x, x + Z * tall, x - f.n * back + Z * tall, x - f.n * back], PLASTER, .84, d * (1 if e else -1), .5)
        h.beam(f, (wide * e + (.035 if e == 0 else -.035), 0), (wide * e + (.035 if e == 0 else -.035), tall), .06, .03)
    h.beam(f, (0, tall), (wide, tall), .06, .035)
    h.beam(f, (wide / 2, tall), (wide / 2, tall + rise - .03), .05, .03)
    shuttered_window(h, Side(f.at(0, 0, .025).to_2d(), f.d.to_2d(), f.L, f.z), wide / 2, .12, .24, .26, False, True)
    for e in (-1, 1):
        half = wide / 2 + .09
        up = (d * e * rise + Z * (wide / 2)).normalized()
        drop = rise / (wide / 2)
        P = lambda a, vv, l=0, e=e: f.at(wide / 2 + e * half * (1 - vv), tall + rise + .02 - half * drop * (1 - vv),
                                         .12 - (back + .08) * (a if e > 0 else 1 - a)) + up * l
        s.cover(P, up, back + .08, half * math.hypot(1, drop), s.roofing)
    h.bar(f.at(wide / 2, tall + rise + .055, .14), f.at(wide / 2, tall + rise + .055, -back), .028, 'timber', .94, 6)


def main_chimney(s, k, u=.50, high=.24):
    """ปล่องไฟหินทรงสอบขึ้นกลางผนังจั่วด้านซ้าย พร้อมจุด smoke"""
    h, R = s.h, dabs.R
    w = h.sides(-s.a, s.a, -s.b, s.b, 0)[k]
    p = w.at(w.L * u, 0, .14)
    top = s.peak + high
    wide = lambda z: .54 if z < .90 else .54 - .16 * (z - .90) / .45 if z < 1.35 else .38
    rows = round((top + .30) / .155)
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
                h.slab(q, x + .005 - (.016 if x == 0 else 0), y - .005 + (.016 if y == q.L else 0), .005, tall - .005, 0, .025 + R.uniform(-.004, .008), 'stone', R.uniform(.78, 1.04))
    h.soft = True
    h.block((p.x, p.y, top), (.48, .48, .085), 'stone', 0, 1.04)
    h.soft = False
    h.block((p.x, p.y, top + .08), (.22, .22, .045), 'iron', 0, .62)
    s.smoke = Vector((p.x, p.y, top + .16))


def slate_veranda(s, w):
    """ระเบียงหลังคาหินชนวนยาวตลอดหน้าบ้านหลัก พร้อมราวกันตกสองฝั่ง บันไดหินกลาง และโคมอุ่นหน้าเสา"""
    h, R = s.h, dabs.R
    out, deck, hi, lo = .54, .14, 1.38, .96
    p_mid = w.at(w.L / 2, 0, out / 2)
    h.block((p_mid.x, p_mid.y, -.30), (w.L + .04, out, .30 + deck), 'stone', 0, .86)
    n_pl = 10
    for i in range(n_pl):
        u0, u1 = w.L * i / n_pl, w.L * (i + 1) / n_pl - .012
        h.slab(w, u0, u1, deck - .03, deck + .02, 0, out + .02, R.choice(['plank', 'timber', 'plank']), R.uniform(.88, 1.02))
    over = .10
    grade = (hi - lo) / out
    up = (w.n * grade + Z).normalized()
    P = lambda uu, vv, l=0: w.at(-over + (w.L + 2 * over) * uu,
                                 lo - over * grade + (hi - lo + over * grade) * vv,
                                 (out + over) * (1 - vv)) + up * l
    s.cover(P, up, w.L + 2 * over, (out + over) * math.hypot(1, grade), 'slate')
    xs = [.08, w.L * .35, w.L * .65, w.L - .08]
    for i, u in enumerate(xs):
        p = w.at(u, 0, out - .06)
        h.block((p.x, p.y, -.25), (.08, .08, .25 + lo), 'timber', 0, .86)
        if i in (1, 2):
            d_in = 1 if i == 1 else -1
            h.bar(w.at(u, lo - .22, out - .06), w.at(u + d_in * .16, lo - .04, out - .06), .020, 'timber', .88, 5)
    h.bar(w.at(-.05, lo - .04, out - .06), w.at(w.L + .05, lo - .04, out - .06), .038, 'timber', .88, 6)
    for a_u, b_u in ((xs[0], xs[1]), (xs[2], xs[3])):
        h.bar(w.at(a_u, deck + .36, out - .06), w.at(b_u, deck + .36, out - .06), .024, 'plank', .94, 5)
        h.bar(w.at(a_u, deck + .14, out - .06), w.at(b_u, deck + .14, out - .06), .020, 'plank', .88, 5)
        for k in range(3):
            ux = a_u + (b_u - a_u) * (k + .5) / 3
            h.bar(w.at(ux, deck + .14, out - .06), w.at(ux, deck + .36, out - .06), .014, 'plank', .90, 4)
    h.bar(w.at(xs[0], deck + .36, .04), w.at(xs[0], deck + .36, out - .06), .024, 'plank', .94, 5)
    p_st = w.at(w.L / 2, 0, out + .16)
    h.soft = True
    h.block((p_st.x, p_st.y, -.22), (xs[2] - xs[1] + .06, .30, .32), 'stone', 0, .98)
    p_st2 = w.at(w.L / 2, 0, out + .32)
    h.block((p_st2.x, p_st2.y, -.25), (xs[2] - xs[1] + .02, .16, .29), 'stone', 0, .94)
    h.soft = False
    # โคมไฟอุ่นติดหน้าเสาระเบียงขวาให้เห็นชัดจากมุมหน้า
    lp = w.at(xs[2] + .06, .74, out + .01)
    h.block((lp.x, lp.y - .04, lp.z - .05), (.08, .08, .11), 'gold', 0, 1.12)
    h.block((lp.x, lp.y - .04, lp.z + .06), (.105, .105, .024), 'iron', 0, .82)


def house_main():
    """หลังหลักสองชั้นด้านซ้ายหลัง หลังคาหินชนวน ปล่องไฟซ้าย หน้าต่างหลังคาจั่วเด่น ระเบียงหินชนวนเต็มหน้า"""
    s = Work('house_main', 1.04, .76, 1.98, 3.04, 'slate')
    h = s.h
    homestead.FOOT = 0
    storey = 1.10
    W = h.sides(-s.a, s.a, -s.b, s.b, 0)
    for w in W:
        masonry(h, w, storey, .17)
    U = s.half_timber(storey)
    s.top()

    wood_door(h, W[0], s.a, .48, .92)
    shuttered_window(h, Side(W[0].at(0, 0, .025).to_2d(), W[0].d.to_2d(), W[0].L, W[0].z), .42, .38, .28, .34, True, True)
    slate_veranda(s, W[0])
    ground_planter(h, .64, -s.b - .70, .48, .22, 0)

    front_dormer(s, -1, .50, .54, .18)

    for u in (.54, 1.54):
        shuttered_window(h, Side(W[2].at(0, 0, .025).to_2d(), W[2].d.to_2d(), W[2].L, W[2].z), u, .36, .30, .34, True, False)
        shuttered_window(h, Side(U[2].at(0, 0, .03).to_2d(), U[2].d.to_2d(), U[2].L, U[2].z), u + .05, .20, .32, .36, True, True)
    ground_planter(h, -.48, s.b + .18, .60, .24, 0)

    main_chimney(s, 3, .50, .24)
    s.finish(-.58, 1.18, 0)


def wing_right():
    """ปีกข้างชั้นเดียวด้านขวาต่อติดบ้านหลัก หลังคาหินชนวน ผนังปูนโครงไม้เว้นช่องประตู-หน้าต่างสะอาด พร้อมเพิงฟืนหลัง"""
    s = Work('wing_right', .66, .62, 1.22, 1.88, 'slate')
    h = s.h
    homestead.FOOT = 0
    W = h.sides(-s.a, s.a, -s.b, s.b, 0)
    # ฐานหินเตี้ย 0.24 รอบสามด้าน + ปูนครีมเรียบด้านหน้า/ขวาเพื่อไม่ให้คานพาดทับประตูและหน้าต่าง
    for k in (0, 1, 2):
        masonry(h, W[k], .24, .14)
    # ด้านหลัง (k=2) และหน้าจั่วขวา (gable=1) ใช้ half_timber ปกติ
    s.half_timber(.24, sides=(2,), gables=(1,))
    # ด้านหน้า (W[0]) และด้านขวา (W[1]): ปูนครีมพร้อมเสามุมและคานบนเท่านั้น ไม่พาดผ่ากลางประตู/หน้าต่าง
    for k in (0, 1):
        w = W[k]
        w_up = Side(w.at(0, 0, .01).to_2d(), w.d.to_2d(), w.L, .24)
        tall = s.eave - .24 - .05
        h.sheet(w_up, tall, PLASTER, (.94, 1.04), 2)
        h.beam(w_up, (0, tall - .04), (w_up.L, tall - .04), .095, .048)
        for u in (.05, w_up.L - .05):
            h.beam(w_up, (u, -.24), (u, tall), .105, .048)
    s.top((1,))

    # ด้านหน้า (W[0]): ประตูไม้เต็มบานสะอาด + แผ่นหินหน้าประตู + โคมอุ่น + ถังไม้หน้าขวา
    w_front = Side(W[0].at(0, 0, .02).to_2d(), W[0].d.to_2d(), W[0].L, 0)
    wood_door(h, w_front, .54, .44, .90)
    p_step = w_front.at(.54, 0, .16)
    h.soft = True
    h.block((p_step.x, p_step.y, -.18), (.56, .24, .24), 'stone', 0, .98)
    h.soft = False
    wall_lantern(h, w_front, 1.02, .80)
    h.barrel(s.a - .06, -s.b - .20, .15, .40)

    # ด้านขวา (W[1]): หน้าต่างบานพับกลางผนังพร้อมกระบะดอกไม้ + กระบะพื้นชิดผนังขวา
    w_right = Side(W[1].at(0, 0, .025).to_2d(), W[1].d.to_2d(), W[1].L, 0)
    shuttered_window(h, w_right, w_right.L / 2, .42, .32, .36, True, True)
    ground_planter(h, s.a + .18, 0.0, .24, .66, 0)

    # ด้านหลัง (W[2]): เพิงเก็บฟืนหลังคาไม้สีน้ำตาล + กองฟืนหันปลายตัด + ถังไม้
    s.lean(2, .12, .88, .44, 'wood', True, 1.04, .78)
    r_log = .048
    for row, cnt in enumerate((6, 5, 5, 4, 3)):
        for i in range(cnt):
            vx = -.30 + (i + (6 - cnt) * .5) * r_log * 2.02
            vz = .04 + r_log + row * r_log * 1.72
            log(h, (vx, s.b + .06, vz), (vx, s.b + .38, vz), r_log, 6, (.68, .92))
    h.barrel(-.52, s.b + .22, .14, .38)

    s.finish(1.12, 1.18, 0)


def hearth_campfire(x, y):
    """ลานกองไฟวงหินพร้อมฟืนไขว้ ขอนไม้นั่ง 4 ท่อนล้อมรอบ และจุด fire ให้เกมจุดเปลวไฟ"""
    h, R = pale(House('campfire')), dabs.R
    # วงหินรอบกองไฟ 10 ก้อน
    for k in range(10):
        a = TAU * k / 10
        cobble(h, (.33 * math.cos(a), .33 * math.sin(a), .03),
               (R.uniform(.085, .115), R.uniform(.09, .12), R.uniform(.075, .105)),
               'stone', R.uniform(.86, 1.08), a)
    disc(h, 0, 0, .025, .29, 'iron', .55, 12)
    disc(h, 0, 0, .036, .17, 'gold', 1.08, 10)
    for ex, ey, er in ((.05, -.04, .05), (-.06, .04, .045), (.02, .06, .04)):
        h.solid((ex, ey, .055), (er, er, er * .7), 'bloom', lambda d: 1.05, ICO1)
    # ฟืนไขว้กลางกองไฟ 6 ท่อน
    for k in range(6):
        a = TAU * k / 6 + .3
        h.limb([(.21 * math.cos(a), .21 * math.sin(a), .04), (-.02 * math.cos(a), -.02 * math.sin(a), .22)],
               [.045, .032], 'timber', 6, R.uniform(.50, .82))
    # ขอนไม้นั่ง 4 ท่อนล้อมรอบกองไฟ (ตามภาพทั้ง 4 ด้าน)
    for deg, dist, half_l in ((48, .68, .25), (138, .68, .24), (228, .68, .25), (318, .68, .24)):
        a = math.radians(deg)
        c = Vector((dist * math.cos(a), dist * math.sin(a), .102))
        d = Vector((-math.sin(a), math.cos(a), 0))
        log(h, c - d * half_l, c + d * half_l, .100, 9, (.64, .82))
    put(h, x, y, 0)
    # จุดว่างชื่อ fire สำหรับเปลวไฟและแสงอุ่นของเกม
    spot = bpy.data.objects.new('fire', None)
    spot.location = (x, y, .08)
    bpy.context.scene.collection.objects.link(spot)


def laundry_sunk(name, a, b, goods, high=.96):
    """ราวตากผ้าทรงเสื้อ กางเกง และผ้าปูสีขาว-พาสเทลหม่น จมจุดกลาง SINK"""
    h, R = pale(House(name)), dabs.R
    a, b = Vector((*a, 0)), Vector((*b, 0))
    mid = (a + b) / 2
    a, b = a - mid, b - mid
    d = (b - a).normalized()
    out = Vector((d.y, -d.x, 0))
    for p in (a, b):
        h.limb([p - Z * .28, p + Z * high, p + Z * (high + .08)], [.040, .034, .016], 'timber', 7, .90)
        h.bar(p - out * .13 + Z * (high - .03), p + out * .13 + Z * (high - .03), .020, 'timber', .94, 6)
    rope = lambda u: a.lerp(b, u) + Z * (high - .02 - .07 * math.sin(math.pi * u))
    for i in range(8):
        h.limb([rope(i / 8), rope((i + 1) / 8)], [.008, .008], 'sand', 4, .9)
    long = (b - a).length
    wide = {'s': .22, 't': .17, 'b': .26, 'n': .15}
    gap = (long - .10 - sum(wide[k] for k in goods)) / (len(goods) + 1)
    u = .05 + gap
    dyes = ['shutter', 'plaster', 'bloom', 'gold']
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
            piece(.045, w - .045, 0, .27, 2)
            piece(0, .048, .01, .12, 1, .94)
            piece(w - .048, w, .01, .12, 1, .94)
        elif k == 't':
            piece(0, w, 0, .10, 1)
            piece(0, w / 2 - .012, .10, .33, 2)
            piece(w / 2 + .012, w, .10, .33, 2, .95)
        else:
            drop = .34 if k == 'b' else .22
            piece(0, w, 0, drop, 3)
        for px in (.03, w - .03):
            h.block(at(px, .02), (.018, .026, .045), 'timber', math.atan2(d.y, d.x), .80)
        u += w + gap
    put(h, mid.x, mid.y, 0)


def fruit_bush(name, x, y, size):
    """พุ่มไม้พู่กันมีแต้มผลสีแดงเล็กๆ (สื่อถึงต้นผลไม้ด้านหน้าซ้ายโดยไม่ปั้นต้นไม้ใหญ่ตามกติกา)"""
    h, R = House(name), dabs.R
    for i in range(52):
        d = Vector((R.gauss(0, 1), R.gauss(0, 1), abs(R.gauss(0, .95)))).normalized()
        k = .090 * R.uniform(.85, 1.2)
        c = 'bloom' if i < 6 and d.z > .35 else 'leaf'
        h.facing_dab(Vector((d.x * size, d.y * size, -.02 + d.z * size * 1.25)), k, k * .85, c, .55 + .45 * d.z, d + Z * .4, False, .25)
    put(h, x, y)


def light_corners(spots):
    """เสาหินมุมรั้วแบบประหยัดสามเหลี่ยม"""
    h = House('fence_piers')
    for x, y in spots:
        for w in h.sides(x - .12, x + .12, y - .12, y + .12, 0):
            masonry(h, w, .54, .175, (.14, .24))
        h.soft = True
        h.block((x, y, .53), (.34, .34, .075), 'stone', 0, 1.08)
        h.soft = False
    h.done()


def plot():
    dabs.start(303)
    homestead.FOOT = 0
    # 1. บ้านหลักสองชั้น + ปีกข้างขวาพร้อมเพิงฟืนหลัง
    house_main()
    wing_right()

    # 2. ของชิ้นใหญ่ในลาน: กองไฟวงหินขอนนั่ง 4 ท่อน + จุด fire, ราวตากผ้า
    hearth_campfire(1.32, -1.16)
    laundry_sunk('laundry', (-2.14, -1.86), (-1.18, -1.92), 'stb')

    # 3. พุ่มไม้ 2 พุ่ม รั้วไม้เสาหินรอบแปลง 3x3 แผ่นหินปู และเศษฟืนบางๆ
    fruit_bush('bush_a', -2.14, -.78, .25)
    homestead.tree('fruit', -2.14, -.78, .50)
    bush('bush_b', -2.20, 2.14, .19)

    f = EDGE  # 2.64
    fence('fence_left', [(-.84, -f), (-f, -f), (-f, .10), (-f, f)])
    fence('fence_back', [(-f, f), (0.0, f), (f, f)])
    fence('fence_right', [(f, f), (f, .0), (f, -f), (.84, -f)])
    light_corners([(-f, -f), (f, -f), (-f, f), (f, f),
                   (-.84, -f), (.84, -f), (-f, .10), (f, .0), (0.0, f)])

    paving([(0.0, -2.20, .60, 11), (-.26, -1.32, .72, 14), (-.54, -.55, .56, 10), (.52, -.20, .48, 7), (.80, .12, .34, 4)])
    litter([(1.20, 2.28, .42, 10), (1.15, -.75, .45, 8)])


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    plot()
    target = os.path.abspath(args[0])
    os.makedirs(os.path.dirname(target), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=target, export_materials='NONE')
