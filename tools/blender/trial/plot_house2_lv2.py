"""แปลง 3x3 ช่อง: บ้านหลังที่ 2 เลเวล 2 (House 2 Level 2 - Upgraded 3-Building Homestead Cluster)
รันจากโฟลเดอร์โปรเจค:
  python tools/blender/trial/plot_house2_lv2.py assets/incoming/plots/house2_lv2.glb
หรือผ่าน Blender CLI:
  blender --background --python tools/blender/trial/plot_house2_lv2.py -- assets/incoming/plots/house2_lv2.glb
ถ่ายภาพตรวจ:
  godot --path . --script res://tools/shots/plot.gd -- assets/incoming/plots/house2_lv2.glb 3 566876 ../plot-shots/house2_lv2

อ่านจากภาพ (แบบจำลอง 4 ด้าน - บ้านหลังที่ 2 เลเวล 2)
ก้อนใหญ่ 3 ก้อน (กลุ่มบ้าน 3 หลังล้อมลานรูปตัวยู):
  1. บ้านหลักสองชั้นด้านซ้ายหลัง (สันซ้าย-ขวา ชั้นล่างหินก่อ ชั้นบนโครงไม้ปูนครีม หลังคาหินชนวน มีหน้าต่างหลังคาเล็ก ระเบียงไม้หน้าบ้าน และปล่องไฟหินซ้าย)
  2. กระท่อมหินชั้นเดียวด้านหน้าซ้าย (สันหน้า-หลัง หลังคาหินชนวน ประตูหันเข้าลานกลาง มีม้านั่งไม้หน้าบ้าน)
  3. โรงเก็บของไม้ชั้นเดียวด้านขวา (สันหน้า-หลัง ผนังไม้กระดาน หลังคาไม้แผ่นสีน้ำตาลอุ่น ประตูหันเข้าลาน มีเพิงฟืนติดผนังขวา)
จุดเด่นจากไกล:
  - หมู่บ้านจิ๋ว 3 หลังลดหลั่น 3 ระดับความสูง ล้อมลานหินปูโล่งกลางบ้าน
  - คู่สีหลังคาตัดกันชัดเจน: หินชนวนเทาอมฟ้า `566876` (บ้านหลัก+กระท่อมซ้าย) กับไม้แผ่นสีน้ำตาลอุ่น (โรงเก็บของขวา)
  - ปล่องไฟหินสูงด้านซ้ายของบ้านหลักและระเบียงไม้หน้าบ้าน
ของเล่าเรื่อง (6 อย่าง):
  1. ระเบียงไม้มีหลังคา โคมอุ่น และราวไม้หน้าบ้านหลัก พร้อมกระบะดอกไม้และบานหน้าต่างสีเขียวหม่น
  2. ราวตากผ้าด้านหน้าขวา (ผ้าตากอนุญาตตาม ART_STYLE.md)
  3. แปลงกระบะดอกไม้/ผักยกขอบไม้ที่มุมหน้าขวา
  4. ม้านั่งไม้หน้ากระท่อมซ้าย
  5. เพิงเก็บฟืนเรียงท่อนข้างโรงไม้ขวา + ลังไม้ด้านหลังโรงไม้
  6. ถังไม้ พุ่มไม้ 2 พุ่ม รั้วไม้เสาหินรอบแปลง 3x3 และทางเดินแผ่นหินปูเชื่อมทุกหลัง

สิ่งที่ตัดออก/ปรับจากภาพอ้างอิงตามกติกาเจ้าของ:
  - ตัดแท่นหินขอบแปลงและพื้นดิน/หญ้าออก (เกมวาดพื้นเอง)
  - เอาบ่อน้ำกลางบ้านออกตามคำสั่งเจ้าของ เพื่อให้ลานกลางโปร่งและไม่ซ้ำกับบ่อน้ำของหมู่บ้าน
  - เว้นทางเข้าด้านหน้าเปิดโล่งกว้าง 1.68 หน่วย (ไม่มีบานประตูรั้วขวางกลางทางเดินตามกฎ plot.gd)
  - แปลงดอกไม้และพุ่มไม้ใช้แต้มพู่กัน `facing_dab` ตาม `ART_STYLE.md`

ผัง มองจากบน (+y หลัง, -y หน้าและประตู, แปลง 3x3 คือ -3 ถึง 3, รั้วอยู่ที่ ±2.64)
  (-2.64, 2.64)--------[รั้วหลัง+เสาหิน]--------(2.64, 2.64)
     ปล่อง(-1.60,1.54)  [บ้านหลัก (-0.42, 1.54)]     พุ่มหลังขวา(2.22,2.18)
                        (ระเบียงหน้า -0.42, 0.62)
     [กระท่อมซ้าย]                                   [โรงไม้ขวา+เพิงฟืน]
     (-1.74, -0.78)        [ลานหินปูโล่งกลางบ้าน]    (1.58, 0.34)
     ม้านั่ง(-1.74,-1.72)   ราวตากผ้า(0.84,-1.36 → 2.14,-1.24)
     พุ่มหลังซ้าย(-2.22,2.08) แปลงผัก/ดอกไม้(1.70,-2.00)
  (-2.64,-2.64)----[ทางเข้าเปิดกว้าง 1.68]----(2.64,-2.64)
"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from works_level2 import *

CELLS = 3
EDGE = CELLS - .36  # 2.64 แนวรั้ว


def shuttered_window(h, w, u, v, wide=.30, high=.34, shutters=True, flowers=False):
    """หน้าต่างกรอบไม้ บานพับเขียวหม่น และกระบะดอกไม้"""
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
        for i in range(8):
            p = w.at(u + R.uniform(-wide * .44, wide * .44), v - .02 + R.uniform(-.03, .07), R.uniform(.08, .16))
            c = R.choice(['leaf', 'leaf', 'leaf', 'bloom', 'gold'])
            k = R.uniform(.042, .062)
            h.facing_dab(p, k, k * .82, c, R.uniform(.75, 1.05), w.n + Z * .5, False, .25)


def wood_door(h, w, u, wide=.44, high=.90):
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
    for vz in (.22, .72):
        h.slab(w, u - wide / 2 + .02, u + wide / 2 - .06, vz - .018, vz + .018, .036, .048, 'iron', .88)
    h.solid(w.at(u + wide * .28, .45, .055), .020, 'gold')


def gable_dormer(s, side, u, wide=.42, v=.24):
    """หน้าต่างหลังคาจั่วเล็กด้านหน้าบ้านหลัก"""
    h = s.h
    c = s.roof(side, u, v)
    tall, rise = .28, .22
    back = (tall + rise) / max(.35, s.rise) + .12
    d = Vector((-side, 0, 0))
    f = Side((c - d * wide / 2).to_2d(), d.to_2d(), wide, c.z - .05)
    h.face([f.at(0, 0), f.at(wide, 0), f.at(wide, tall), f.at(wide / 2, tall + rise), f.at(0, tall)], PLASTER, 1.0, f.n, .5)
    for e in (0, 1):
        x = f.at(wide * e, 0)
        h.face([x, x + Z * tall, x - f.n * back + Z * tall, x - f.n * back], PLASTER, .84, d * (1 if e else -1), .5)
        h.beam(f, (wide * e + (.03 if e == 0 else -.03), 0), (wide * e + (.03 if e == 0 else -.03), tall), .055, .028)
    h.beam(f, (0, tall), (wide, tall), .055, .032)
    pane(h, Side(f.at(0, 0, .025).to_2d(), f.d.to_2d(), f.L, f.z), wide / 2, .04, .20, .20)
    for e in (-1, 1):
        half = wide / 2 + .07
        up = (d * e * rise + Z * (wide / 2)).normalized()
        drop = rise / (wide / 2)
        P = lambda a, vv, l=0, e=e: f.at(wide / 2 + e * half * (1 - vv), tall + rise + .02 - half * drop * (1 - vv),
                                         .10 - (back + .08) * (a if e > 0 else 1 - a)) + up * l
        s.cover(P, up, back + .08, half * math.hypot(1, drop), s.roofing)
    h.bar(f.at(wide / 2, tall + rise + .048, .12), f.at(wide / 2, tall + rise + .048, -back), .024, 'timber', .94, 6)


def main_chimney(s, k, u=.50, high=.24):
    """ปล่องไฟหินทรงสอบขึ้นกลางผนังจั่วด้านซ้ายบ้านหลัก พร้อมจุด smoke"""
    h, R = s.h, dabs.R
    w = h.sides(-s.a, s.a, -s.b, s.b, 0)[k]
    p = w.at(w.L * u, 0, .12)
    top = s.peak + high
    wide = lambda z: .48 if z < .85 else .48 - .14 * (z - .85) / .42 if z < 1.27 else .34
    rows = round((top + .30) / .16)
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
                h.slab(q, x + .005 - (.015 if x == 0 else 0), y - .005 + (.015 if y == q.L else 0), .005, tall - .005, 0, .024 + R.uniform(-.004, .008), 'stone', R.uniform(.78, 1.04))
    h.soft = True
    h.block((p.x, p.y, top), (.44, .44, .08), 'stone', 0, 1.04)
    h.soft = False
    h.block((p.x, p.y, top + .075), (.20, .20, .04), 'iron', 0, .62)
    s.smoke = Vector((p.x, p.y, top + .16))


def front_veranda(s, w):
    """ระเบียงไม้มีหลังคาไม้แผ่นสีน้ำตาลยาวตลอดหน้าบ้านหลัก พร้อมราวกันตก โคมอุ่น และบันไดซ้าย"""
    h, R = s.h, dabs.R
    out, deck, hi, lo = .50, .12, 1.18, .92
    p_mid = w.at(w.L / 2, 0, out / 2)
    h.block((p_mid.x, p_mid.y, -.30), (w.L + .04, out, .30 + deck), 'timber', 0, .80)
    n_pl = 10
    for i in range(n_pl):
        u0, u1 = w.L * i / n_pl, w.L * (i + 1) / n_pl - .012
        h.slab(w, u0, u1, deck - .03, deck + .02, 0, out + .02, R.choice(['plank', 'timber', 'plank']), R.uniform(.88, 1.02))
    over = .09
    grade = (hi - lo) / out
    up = (w.n * grade + Z).normalized()
    P = lambda uu, vv, l=0: w.at(-over + (w.L + 2 * over) * uu,
                                 lo - over * grade + (hi - lo + over * grade) * vv,
                                 (out + over) * (1 - vv)) + up * l
    s.cover(P, up, w.L + 2 * over, (out + over) * math.hypot(1, grade), 'wood')
    xs = [.08, w.L * .42, w.L * .72, w.L - .08]
    for u in xs:
        p = w.at(u, 0, out - .06)
        h.block((p.x, p.y, -.25), (.075, .075, .25 + lo), 'timber', 0, .86)
    h.bar(w.at(-.04, lo - .04, out - .06), w.at(w.L + .04, lo - .04, out - .06), .036, 'timber', .88, 6)
    h.bar(w.at(xs[1], deck + .36, out - .06), w.at(xs[3], deck + .36, out - .06), .024, 'plank', .94, 5)
    h.bar(w.at(xs[1], deck + .14, out - .06), w.at(xs[3], deck + .14, out - .06), .020, 'plank', .88, 5)
    for k in range(5):
        ux = xs[1] + (xs[3] - xs[1]) * (k + .5) / 5
        h.bar(w.at(ux, deck + .14, out - .06), w.at(ux, deck + .36, out - .06), .014, 'plank', .90, 4)
    h.bar(w.at(xs[3], deck + .36, .04), w.at(xs[3], deck + .36, out - .06), .024, 'plank', .94, 5)
    p_st = w.at((xs[0] + xs[1]) / 2, 0, out + .11)
    h.block((p_st.x, p_st.y, -.18), (xs[1] - xs[0] - .06, .18, .25), 'plank', 0, .94)
    lp = w.at(xs[1], .74, out - .01)
    h.block((lp.x, lp.y - .04, lp.z - .06), (.075, .075, .11), 'gold', 0, 1.12)
    h.block((lp.x, lp.y - .04, lp.z + .05), (.10, .10, .024), 'iron', 0, .82)


def house_main():
    """หลังที่ 1: บ้านหลักสองชั้นด้านซ้ายหลัง หลังคาหินชนวน ปล่องไฟซ้าย ระเบียงไม้หน้าบ้าน"""
    s = Work('house_main', .98, .66, 2.00, 2.94, 'slate')
    h = s.h
    homestead.FOOT = 0
    storey = 1.08
    W = h.sides(-s.a, s.a, -s.b, s.b, 0)
    for w in W:
        masonry(h, w, storey, .18)
    U = s.half_timber(storey)
    s.top()

    wood_door(h, W[0], .52, .44, .88)
    shuttered_window(h, Side(W[0].at(0, 0, .025).to_2d(), W[0].d.to_2d(), W[0].L, W[0].z), 1.38, .36, .28, .32, True, False)
    front_veranda(s, W[0])
    for u in (.54, 1.48):
        shuttered_window(h, Side(U[0].at(0, 0, .03).to_2d(), U[0].d.to_2d(), U[0].L, U[0].z), u, .22, .30, .34, True, True)

    gable_dormer(s, -1, .68, .42, .22)

    for u in (.52, 1.44):
        shuttered_window(h, Side(W[2].at(0, 0, .025).to_2d(), W[2].d.to_2d(), W[2].L, W[2].z), u, .36, .28, .32, True, False)
        shuttered_window(h, Side(U[2].at(0, 0, .03).to_2d(), U[2].d.to_2d(), U[2].L, U[2].z), u + .04, .22, .30, .34, True, False)

    ws_r = Side(U[1].at(0, 0, .03).to_2d(), U[1].d.to_2d(), U[1].L, U[1].z)
    shuttered_window(h, ws_r, ws_r.L / 2, .22, .30, .34, True, True)

    # ถังไม้คู่ชิดมุมหลังซ้ายของบ้านหลัก (ตามภาพด้านหลัง)
    h.barrel(-s.a - .20, .38, .14, .36)

    main_chimney(s, 3, .50, .24)
    s.finish(-.42, 1.54, 0)


def cottage_left():
    """หลังที่ 2: กระท่อมหินชั้นเดียวด้านหน้าซ้าย หลังคาหินชนวน จั่วหันหน้า ประตูหันเข้าลานกลาง (+x)"""
    s = Work('cottage_left', .74, .54, 1.10, 1.78, 'slate')
    h = s.h
    homestead.FOOT = 0
    W = h.sides(-s.a, s.a, -s.b, s.b, 0)
    for w in W:
        masonry(h, w, s.eave, .18)
    s.half_timber(s.eave - .04, sides=(), gables=(1, 3))
    s.top()

    shuttered_window(h, Side(W[3].at(0, 0, .025).to_2d(), W[3].d.to_2d(), W[3].L, W[3].z), s.b, .34, .30, .34, True, False)
    wood_door(h, W[0], .50, .42, .86)
    shuttered_window(h, Side(W[0].at(0, 0, .025).to_2d(), W[0].d.to_2d(), W[0].L, W[0].z), 1.08, .36, .26, .30, True, False)
    # ถังไม้ข้างประตูกระท่อมด้านในลาน (ตามภาพ RIGHT VIEW)
    h.barrel(.56, -.74, .14, .36)
    for qw in h.sides(.22, .46, .32, .56, 1.16):
        masonry(h, qw, .68, .17, (.12, .20))
    h.soft = True
    h.block((.34, .44, 1.84), (.30, .30, .055), 'stone', 0, 1.04)
    h.soft = False
    h.block((.34, .44, 1.895), (.14, .14, .035), 'iron', 0, .62)

    # ม้านั่งไม้เตี้ยชิดผนังหน้ากระท่อม (ก่อนหมุน 90° คือด้าน -x, อยู่ในชิ้นเดียวกับกระท่อมเพื่อไม่ให้ AABB ชนกัน)
    bx = -s.a - .16
    h.block((bx, 0, .24), (.22, .68, .045), 'plank', 0, .94)
    h.block((bx + .10, 0, .38), (.035, .68, .10), 'plank', 0, .90)
    for v in (-.26, .26):
        h.block((bx, v, -.08), (.20, .055, .32), 'timber', 0, .84)
        h.block((bx + .10, v, .24), (.04, .045, .24), 'timber', 0, .84)

    s.finish(-1.74, -.78, 90)


def barn_right():
    """หลังที่ 3: โรงเก็บของไม้ชั้นเดียวด้านขวา ผนังไม้กระดานตั้ง หลังคาไม้แผ่นสีน้ำตาล ประตูหันเข้าลาน (-x) มีเพิงฟืนด้านขวา"""
    s = Work('barn_right', .78, .56, 1.16, 1.90, 'wood')
    h, R = s.h, dabs.R
    homestead.FOOT = 0
    W = h.sides(-s.a, s.a, -s.b, s.b, 0)
    for k, w in enumerate(W):
        h.face([w.at(0, -.35), w.at(w.L, -.35), w.at(w.L, .14), w.at(0, .14)], 'stone', [.55, .55, .82, .82], w.n, .42)
        h.sheet(w, s.eave - .04, 'timber', (.36, .36), 1)
        u = 0.0
        while u < w.L - .01:
            q = min(R.uniform(.15, .22), w.L - u)
            q = w.L - u if w.L - u - q < .08 else q
            h.slab(w, u + .005, u + q - .005, .12, s.eave - .04, 0, .028, R.choice(['plank', 'plank', 'timber']), R.uniform(.80, 1.00))
            u += q
        h.slab(w, -.03, w.L + .03, .10, .18, 0, .055, 'timber', .82)
        if k in (1, 3):
            homestead.FOOT = 0
            s.gable_end(w, .03)
    for x in (-s.a, s.a):
        for y in (-s.b, s.b):
            h.block((x, y, -.25), (.12, .12, .25 + s.eave - .02), 'timber', 0, .84)
    s.top()

    shuttered_window(h, Side(W[3].at(0, 0, .03).to_2d(), W[3].d.to_2d(), W[3].L, W[3].z), s.b, .38, .30, .34, True, True)
    wood_door(h, W[2], .98, .42, .86)
    shuttered_window(h, Side(W[2].at(0, 0, .03).to_2d(), W[2].d.to_2d(), W[2].L, W[2].z), .42, .42, .24, .28, False, False)
    s.lean(0, .10, .62, .28, 'wood', True, .86, .66)
    r_log = .044
    for row, cnt in enumerate((5, 4, 4, 3)):
        for i in range(cnt):
            vx = -.52 + (i + (5 - cnt) * .5) * r_log * 2.02
            vz = .04 + r_log + row * r_log * 1.72
            log(h, (vx, -.80, vz), (vx, -.58, vz), r_log, 6, (.68, .92))
    crate(h, s.a + .20, -.12, 0, .32, .08)

    s.finish(1.58, .34, 90)


def well_pump(x, y, turn):
    """บ่อน้ำหินกลมพร้อมผิวน้ำ คันโยกปั๊มเหล็ก และถังตักน้ำข้างบ่อ"""
    h, R = House('well_pump'), dabs.R
    for ring_z, rad in ((-.10, .28), (.12, .28), (.27, .29)):
        n = 10
        for k in range(n):
            a = TAU * (k + (.5 if ring_z == .12 else 0)) / n
            h.block((rad * math.cos(a), rad * math.sin(a), ring_z), (.16, .12, .15), 'stone', a + math.pi / 2, R.uniform(.86, 1.06))
    disc(h, 0, 0, .34, .24, 'shutter', 1.12, 12)
    px = .25
    h.block((px, 0, .30), (.14, .14, .06), 'timber', 0, .82)
    h.limb([(px, 0, .35), (px, 0, .75)], [.048, .038], 'iron', 8, .82)
    disc(h, px, 0, .755, .048, 'iron', .86, 8)
    h.bar((px, 0, .62), (px - .21, 0, .54), .026, 'iron', .84, 5)
    h.bar((px, 0, .68), (px + .22, 0, .86), .018, 'iron', .86, 5)
    h.solid((px + .22, 0, .86), .028, 'iron')
    # ถังตักน้ำไม้ขอบเหล็กวางข้างบ่อ
    bx, by = -.38, -.20
    h.limb([(bx, by, -.04), (bx, by, .20)], [.08, .105], 'plank', 9, .94)
    h.limb([(bx, by, .13), (bx, by, .155)], [.104, .108], 'iron', 9, .86)
    disc(h, bx, by, .185, .092, 'shutter', 1.08, 9)
    put(h, x, y, turn)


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
    rope = lambda u: a.lerp(b, u) + Z * (high - .02 - .08 * math.sin(math.pi * u))
    for i in range(8):
        h.limb([rope(i / 8), rope((i + 1) / 8)], [.008, .008], 'sand', 4, .9)
    long = (b - a).length
    wide = {'s': .23, 't': .18, 'b': .30, 'n': .16}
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
            piece(.05, w - .05, 0, .28, 2)
            piece(0, .052, .01, .13, 1, .94)
            piece(w - .052, w, .01, .13, 1, .94)
        elif k == 't':
            piece(0, w, 0, .10, 1)
            piece(0, w / 2 - .012, .10, .34, 2)
            piece(w / 2 + .012, w, .10, .34, 2, .95)
        else:
            drop = .36 if k == 'b' else .22
            piece(0, w, 0, drop, 3)
        for px in (.03, w - .03):
            h.block(at(px, .02), (.018, .026, .045), 'timber', math.atan2(d.y, d.x), .80)
        u += w + gap
    put(h, mid.x, mid.y, 0)


def planter_box(x, y, turn):
    """แปลงกระบะผัก/ดอกไม้ยกขอบไม้มุมหน้าขวา"""
    h, R = House('planter_box'), dabs.R
    w, d, tall = .96, .42, .22
    h.block((0, 0, -.08), (w - .06, d - .06, tall + .06), 'door', 0, .58)
    for v in (-d / 2, d / 2):
        h.block((0, v, -.06), (w + .04, .05, tall + .08), 'plank', 0, .92)
    for u in (-w / 2, w / 2):
        h.block((u, 0, -.06), (.05, d + .04, tall + .08), 'plank', 0, .86)
    for u in (-w / 2, w / 2):
        for v in (-d / 2, d / 2):
            h.block((u, v, -.08), (.075, .075, tall + .12), 'timber', 0, .82)
    for i in range(44):
        px = R.uniform(-w * .42, w * .42)
        py = R.uniform(-d * .36, d * .36)
        pz = tall + R.uniform(.02, .18)
        c = R.choice(['leaf', 'leaf', 'leaf', 'bloom', 'gold'])
        k = R.uniform(.055, .085)
        h.facing_dab(Vector((px, py, pz)), k, k * .82, c, R.uniform(.70, 1.05), Vector((R.gauss(0, .3), R.gauss(0, .3), 1)).normalized(), False, .25)
    put(h, x, y, turn)


def bench_front(x, y, turn):
    """ม้านั่งไม้เตี้ยหน้ากระท่อมซ้าย"""
    h = House('bench_front')
    h.block((0, 0, .24), (.68, .22, .045), 'plank', 0, .94)
    h.block((0, .10, .38), (.68, .035, .10), 'plank', 0, .90)
    for u in (-.26, .26):
        h.block((u, 0, -.08), (.055, .20, .32), 'timber', 0, .84)
        h.block((u, .10, .24), (.045, .04, .24), 'timber', 0, .84)
    put(h, x, y, turn)


def light_corners(spots):
    """เสาหินมุมรั้วแบบประหยัดสามเหลี่ยม (row=0.175) สำหรับแปลง 3x3 ที่มีอาคาร 3 หลัง"""
    h = House('fence_piers')
    for x, y in spots:
        for w in h.sides(x - .12, x + .12, y - .12, y + .12, 0):
            masonry(h, w, .54, .175, (.14, .24))
        h.soft = True
        h.block((x, y, .53), (.34, .34, .075), 'stone', 0, 1.08)
        h.soft = False
    h.done()


def plot():
    dabs.start(302)
    homestead.FOOT = 0
    # 1. กลุ่มบ้าน 3 หลัง (บ้านหลักสองชั้น กระท่อมซ้าย โรงเก็บของไม้ขวา)
    house_main()
    cottage_left()
    barn_right()

    # 2. ของชิ้นใหญ่ในลาน (เอาบ่อน้ำกลางลานออกตามคำสั่งเจ้าของ)
    laundry_sunk('laundry', (.84, -1.36), (2.14, -1.24), 'stbn')
    planter_box(1.70, -2.00, 3)

    # 3. พุ่มไม้ 2 พุ่ม รั้วไม้พร้อมเสาหิน แผ่นหินปูทางเดิน และเศษฟืนบางๆ
    bush('bush_a', 2.22, 2.18, .20)
    bush('bush_b', -2.22, 2.08, .21)

    f = EDGE  # 2.64
    fence('fence_left', [(-.84, -f), (-f, -f), (-f, .20), (-f, f)])
    fence('fence_back', [(-f, f), (.20, f), (f, f)])
    fence('fence_right', [(f, f), (f, -.50), (f, -f), (.84, -f)])
    light_corners([(-f, -f), (f, -f), (-f, f), (f, f),
                   (-.84, -f), (.84, -f), (-f, .20), (f, -.50), (.20, f)])

    paving([(0.0, -2.20, .62, 11), (-.18, -1.32, .72, 13), (-.42, -.25, .68, 12), (.58, -.28, .48, 7)])
    litter([(2.32, .30, .38, 10)])


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    plot()
    target = os.path.abspath(args[0])
    os.makedirs(os.path.dirname(target), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=target, export_materials='NONE')
