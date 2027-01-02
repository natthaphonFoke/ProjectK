"""แปลง 3x3 ช่อง: บ้านแบบที่ 4 เลเวล 2 (House Design 4 Level 2 - Upgraded 3-Building Homestead Compound)
รันจากโฟลเดอร์โปรเจค:
  python tools/blender/trial/plot_house4_lv2.py assets/incoming/plots/house4_lv2.glb
หรือผ่าน Blender CLI:
  blender --background --python tools/blender/trial/plot_house4_lv2.py -- assets/incoming/plots/house4_lv2.glb
ถ่ายภาพตรวจ:
  godot --path . --script res://tools/shots/plot.gd -- assets/incoming/plots/house4_lv2.glb 3 596976 ../plot-shots/house4_lv2

อ่านจากภาพ (แบบจำลอง 4 ด้าน - บ้านแบบที่ 4 เลเวล 2)
ก้อนใหญ่ 3 ก้อน (กลุ่มบ้าน 3 หลังล้อมลานกลาง):
  1. บ้านหลักชั้นครึ่ง-สองชั้นฝั่งซ้าย (สันหน้า-หลัง จั่วหันหน้าแปลง ชั้นล่างผนังไม้ซุงด้านหน้า/ซ้าย/หลัง ผนังหินก่อด้านลานขวา ชั้นบนโครงไม้ปูนครีม หลังคาหินชนวนมีหน้าต่างหลังคาคู่ฝั่งหันเข้าลาน ซุ้มประตูหน้ามีหลังคา บันไดหิน โคมคู่ กระถางดอกไม้ และปล่องไฟหินสูงด้านซ้าย)
  2. กระท่อมหินหลังคาฟางชั้นเดียวด้านหลังขวา (สันซ้าย-ขวา ผนังหินก่อ หลังคาฟางสีทองหม่น มีปล่องหินเล็ก ประตูและหน้าต่างหันเข้าลาน ม้านั่งไม้ด้านขวา และเพิงไม้เล็กด้านข้าง)
  3. โรงเก็บของไม้ชั้นเดียวด้านหน้าขวา (สันหน้า-หลัง ผนังไม้กระดานตั้ง หลังคาหินชนวน หน้าต่างบานพับพร้อมกระบะดอกไม้ด้านหน้า ประตูหันเข้าลาน และเพิงเก็บฟืนเปิดโล่งเต็มด้านขวา)
จุดเด่นจากไกล:
  - กลุ่มบ้าน 3 หลังทรงต่างกันชัดเจน: บ้านหลักจั่วหันหน้ามีหน้าต่างหลังคาคู่ + กระท่อมหลังคาฟางสีทองหลังขวา + โรงไม้หลังคาหินชนวนหน้าขวา
  - คู่สีหลังคาตัดกันลงตัว: หินชนวนเทาอมฟ้า `596976` (บ้านหลัก+โรงขวา) ตัดกับหลังคาฟางทองหม่น (กระท่อมหลังขวา)
  - ลานกลางโปร่งมีโต๊ะปิกนิกไม้และราวตากผ้า
ของเล่าเรื่อง (7 อย่าง):
  1. โต๊ะปิกนิกไม้พร้อมม้านั่งคู่และจานชามกลางลาน
  2. ราวตากผ้าหน้ากระท่อมหลังคาฟาง (ผ้าตากอนุญาตตาม ART_STYLE.md)
  3. รถเข็นไม้เล็กหน้ามุมซ้ายของบ้านหลัก
  4. บ่อน้ำหินมีหลังคาคลุมมุมหลังซ้ายหลังบ้านหลัก (ตามภาพด้านขวา/หลัง/ซ้าย)
  5. เพิงเก็บฟืนเรียงท่อนเต็มด้านขวาของโรงเก็บของพร้อมถังไม้
  6. ม้านั่งไม้ข้างกระท่อมหลังคาฟาง และกระถางดอกไม้คู่ข้างบันไดหน้าบ้าน
  7. รั้วผสมกำแพงหินเตี้ยด้านหน้าพร้อมเสาหินติดโคมคู่หน้าทางเข้า รั้วไม้เสาหินรอบสามด้าน พุ่มไม้ 2 พุ่ม และแผ่นหินปูทางเดิน

สิ่งที่ตัดออก/ปรับจากภาพอ้างอิงตามกติกาเจ้าของ:
  - ตัดแท่นหินขอบแปลงและพื้นดิน/หญ้าออก (เกมวาดพื้นเอง)
  - เว้นทางเข้าหน้าแปลงเปิดโล่งกว้าง 1.68 หน่วย (ไม่ใส่บานประตูรั้วขวางทางเดินตามกฎ plot.gd)
  - รวมรายละเอียดทั้ง 4 มุมให้สอดคล้องกันเป็นผังเดียว: บ้านหลักอยู่ซ้ายสันหน้า-หลังมีหน้าต่างหลังคาคู่หันเข้าลาน ปล่องหินอยู่ผนังซ้าย บ่อน้ำอยู่ลานหลังซ้าย

ผัง มองจากบน (+y หลัง, -y หน้าและประตู, แปลง 3x3 คือ -3 ถึง 3, รั้วอยู่ที่ ±2.64)
  (-2.64, 2.64)--------[รั้วหลัง+เสาหิน]--------(2.64, 2.64)
     พุ่ม(-2.18,2.14)  บ่อน้ำ(-1.32,2.04)   [กระท่อมฟาง (1.24, 1.62)]
     ปล่อง(-2.22,0.24) [บ้านหลัก (-1.34, 0.24)]   ราวตากผ้า(0.28,0.68 → 1.12,0.58)
                       (ซุ้มหน้า -1.34,-1.06)  [โต๊ะปิกนิก (0.44,-0.62)] [โรงไม้+เพิงฟืน]
     รถเข็น(-1.94,-2.00)     [ทางเดินหินปู]                             (1.54, -0.98)
  (-2.64,-2.64)---[กำแพงหิน+เสาโคม]--[ทางเข้า 1.68]--[เสาโคม+กำแพงหิน]---(2.64,-2.64)
"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from works_level2 import *
from cottage import STRAW, WARM

CELLS = 3
EDGE = CELLS - .36  # 2.64 แนวรั้ว


def shuttered_window(h, w, u, v, wide=.28, high=.32, shutters=True, flowers=False):
    """หน้าต่างกรอบไม้ บานพับเขียวหม่น และกระบะดอกไม้พู่กัน"""
    R = dabs.R
    h.slab(w, u - wide / 2 - .042, u + wide / 2 + .042, v - .038, v + high + .042, -.02, .042, 'timber', .86)
    h.quad([w.at(u - wide / 2, v, .045), w.at(u + wide / 2, v, .045),
            w.at(u + wide / 2, v + high, .045), w.at(u - wide / 2, v + high, .045)], 'glass', .92, w.n, .5)
    h.slab(w, u - .012, u + .012, v, v + high, .045, .060, 'timber', .98)
    h.slab(w, u - wide / 2, u + wide / 2, v + high * .52 - .010, v + high * .52 + .010, .045, .060, 'timber', .98)
    h.slab(w, u - wide / 2 - .065, u + wide / 2 + .065, v - .072, v - .030, 0, .082, 'timber', .94)
    if shutters:
        sw = wide * .42
        for d in (-1, 1):
            x0, x1 = sorted((u + d * (wide / 2 + .032), u + d * (wide / 2 + .032 + sw)))
            h.slab(w, x0, x1, v - .008, v + high + .008, .02, .055, 'shutter', R.uniform(.90, 1.06))
    if flowers:
        h.slab(w, u - wide / 2 - .04, u + wide / 2 + .04, v - .145, v - .035, .03, .145, 'timber', .84)
        for _ in range(8):
            p = w.at(u + R.uniform(-wide * .44, wide * .44), v - .02 + R.uniform(-.03, .07), R.uniform(.08, .15))
            c = R.choice(['leaf', 'leaf', 'leaf', 'bloom', 'gold'])
            k = R.uniform(.040, .058)
            h.facing_dab(p, k, k * .82, c, R.uniform(.75, 1.05), w.n + Z * .5, False, .25)


def wood_door(h, w, u, wide=.42, high=.88):
    """ประตูไม้พร้อมกรอบไม้ บานพับเหล็ก และลูกบิดทอง"""
    R = dabs.R
    for d in (-1, 1):
        x0, x1 = sorted((u + d * wide / 2, u + d * (wide / 2 + .060)))
        h.slab(w, x0, x1, 0, high + .02, -.02, .048, 'timber', .86)
    h.slab(w, u - wide / 2 - .085, u + wide / 2 + .085, high, high + .062, -.02, .058, 'timber', .90)
    for i in range(3):
        a = u - wide / 2 + wide * i / 3 + .004
        b = u - wide / 2 + wide * (i + 1) / 3 - .004
        h.slab(w, a, b, .01, high, -.01, .034, 'door', R.uniform(.86, 1.04))
    for vz in (.22, .70):
        h.slab(w, u - wide / 2 + .02, u + wide / 2 - .06, vz - .016, vz + .016, .036, .046, 'iron', .88)
    h.solid(w.at(u + wide * .28, .44, .054), .020, 'gold')


def simple_cut(h, p, d, r, n=6):
    """หน้าตัดไม้แบบประหยัดสามเหลี่ยม (2 วง: เปลือก+เนื้อไม้)"""
    side = d.cross(Z).normalized() if abs(d.z) < .9 else Vector((1, 0, 0))
    up = side.cross(d).normalized()
    for o, q, c, l in ((.002, 1.0, 'timber', .62), (.005, .82, 'sand', .96)):
        h.face([p + d * o + (side * math.cos(TAU * j / n) + up * math.sin(TAU * j / n)) * r * q for j in range(n)], c, l, d, .42)


def fast_firewood_log(h, a, b, r, n=5):
    """ท่อนฟืนประหยัดสามเหลี่ยม (5 ด้าน + หน้าตัด 1 ชั้น)"""
    R = dabs.R
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    h.limb([a, b], [r, r * R.uniform(.94, 1.04)], R.choice(['dark', 'timber', 'plank']), n, R.uniform(.72, .94))
    side = d.cross(Z).normalized()
    up = side.cross(d).normalized()
    for p, dn in ((a, -d), (b, d)):
        h.face([p + dn * .003 + (side * math.cos(TAU * j / n) + up * math.sin(TAU * j / n)) * r * .90 for j in range(n)], 'sand', R.uniform(.90, 1.0), dn, .42)


def log_wall_band(h, w, z0, z1, rows=6, ext_l=.09, ext_r=.09):
    """ผนังไม้ซุงแนวนอนบนผนัง w จาก z0 ถึง z1 พร้อมหน้าตัดไม้ตรงปลายที่ยื่น"""
    R = dabs.R
    h.face([w.at(0, z0 - w.z, -.01), w.at(w.L, z0 - w.z, -.01),
            w.at(w.L, z1 - w.z, -.01), w.at(0, z1 - w.z, -.01)], 'timber', .36, w.n, .5)
    r = (z1 - z0) / rows / 2
    for i in range(rows):
        v = (z0 - w.z) + r * (2 * i + 1)
        el = ext_l + (R.uniform(-.015, .015) if ext_l > 0 else 0)
        er = ext_r + (R.uniform(-.015, .015) if ext_r > 0 else 0)
        tone = R.uniform(.78, .98) * (.88 + .12 * i / max(1, rows - 1))
        fat = r * R.uniform(1.02, 1.08)
        a, b = w.at(-el, v, .015), w.at(w.L + er, v, .015)
        h.limb([a, b], [fat, fat], R.choice(['plank', 'timber', 'plank', 'dark']), 6, tone)
        if el > .01:
            simple_cut(h, a, -w.d, fat, 6)
        if er > .01:
            simple_cut(h, b, w.d, fat, 6)


def gable_dormer(s, side, u, wide=.40, v=.28):
    """หน้าต่างหลังคาจั่วหินชนวนหันออกด้านลานกลาง"""
    h = s.h
    c = s.roof(side, u, v)
    tall, rise = .26, .22
    back = (tall + rise) / max(.35, s.rise) + .12
    d = Vector((-side, 0, 0))
    f = Side((c - d * wide / 2).to_2d(), d.to_2d(), wide, c.z - .05)
    h.face([f.at(0, 0), f.at(wide, 0), f.at(wide, tall), f.at(wide / 2, tall + rise), f.at(0, tall)], PLASTER, 1.0, f.n, .5)
    for e in (0, 1):
        x = f.at(wide * e, 0)
        h.face([x, x + Z * tall, x - f.n * back + Z * tall, x - f.n * back], PLASTER, .84, d * (1 if e else -1), .5)
        h.beam(f, (wide * e + (.028 if e == 0 else -.028), 0), (wide * e + (.028 if e == 0 else -.028), tall), .050, .026)
    h.beam(f, (0, tall), (wide, tall), .050, .030)
    pane(h, Side(f.at(0, 0, .025).to_2d(), f.d.to_2d(), f.L, f.z), wide / 2, .04, .18, .18)
    for e in (-1, 1):
        half = wide / 2 + .065
        up = (d * e * rise + Z * (wide / 2)).normalized()
        drop = rise / (wide / 2)
        P = lambda a, vv, l=0, e=e: f.at(wide / 2 + e * half * (1 - vv), tall + rise + .02 - half * drop * (1 - vv),
                                         .09 - (back + .08) * (a if e > 0 else 1 - a)) + up * l
        s.cover(P, up, back + .08, half * math.hypot(1, drop), s.roofing)
    h.bar(f.at(wide / 2, tall + rise + .046, .11), f.at(wide / 2, tall + rise + .046, -back), .022, 'timber', .94, 6)


def tapered_chimney(s, k, u=.50, high=.34):
    """ปล่องไฟหินทรงสอบขึ้นกลางผนังซ้ายบ้านหลัก พร้อมจุด smoke"""
    h, R = s.h, dabs.R
    w = h.sides(-s.a, s.a, -s.b, s.b, 0)[k]
    p = w.at(w.L * u, 0, .14)
    top = s.peak + high
    wide = lambda z: .48 if z < .92 else .48 - .14 * (z - .92) / .44 if z < 1.36 else .34
    rows = round((top + .30) / .185)
    tall = (top + .30) / rows
    for i in range(rows):
        z = -.30 + tall * i
        a = wide(z + tall / 2)
        d = a * .90
        for j, q in enumerate(h.sides(p.x - a / 2, p.x + a / 2, p.y - d / 2, p.y + d / 2, z)):
            h.quad([q.at(0, 0), q.at(q.L, 0), q.at(q.L, tall + .01), q.at(0, tall + .01)], 'stone', .46, q.n, .42)
            cuts = [0, .44, 1] if (i + j) % 2 else [0, .56, 1]
            for x, y in zip(cuts, cuts[1:]):
                x, y = [min(max(c + (R.uniform(-.05, .05) if 0 < c < 1 else 0), 0), 1) * q.L for c in (x, y)]
                h.slab(q, x + .005 - (.015 if x == 0 else 0), y - .005 + (.015 if y == q.L else 0), .005, tall - .005, 0, .024 + R.uniform(-.004, .008), 'stone', R.uniform(.78, 1.04))
    h.soft = True
    h.block((p.x, p.y, top), (.42, .42, .075), 'stone', 0, 1.04)
    h.soft = False
    h.block((p.x, p.y, top + .072), (.19, .19, .04), 'iron', 0, .62)
    s.smoke = Vector((p.x, p.y, top + .16))


def porch_hood(s, w, u_mid, wide=.86, out=.44, hi=1.18, lo=.96, steps=True, pots=True):
    """ซุ้มประตูมีหลังคาหินชนวน/ไม้ เสาคู่ โคมอุ่นคู่ บันไดหิน และกระถางดอกไม้คู่"""
    h, R = s.h, dabs.R
    u0, u1 = u_mid - wide / 2, u_mid + wide / 2
    over = .08
    grade = (hi - lo) / out
    up = (w.n * grade + Z).normalized()
    P = lambda uu, vv, l=0: w.at(u0 - over + (wide + 2 * over) * uu,
                                 lo - over * grade + (hi - lo + over * grade) * vv,
                                 (out + over) * (1 - vv)) + up * l
    s.cover(P, up, wide + 2 * over, (out + over) * math.hypot(1, grade), 'slate')
    for u in (u0 + .06, u1 - .06):
        p = w.at(u, 0, out - .05)
        h.block((p.x, p.y, -.22), (.072, .072, .22 + lo), 'timber', 0, .86)
        # ค้ำยันทแยงมุมใต้คานซุ้มประตู
        sgn_in = 1 if u < u_mid else -1
        h.bar(w.at(u, lo - .20, out - .05), w.at(u + sgn_in * .16, lo - .04, out - .05), .022, 'timber', .86, 5)
    h.bar(w.at(u0 - .02, lo - .03, out - .05), w.at(u1 + .02, lo - .03, out - .05), .034, 'timber', .88, 6)
    # ฐานและบันไดหิน
    if steps:
        pm = w.at(u_mid, 0, out / 2)
        h.block((pm.x, pm.y, -.24), (out + .04 if abs(w.n.x) > .5 else wide + .08,
                                     wide + .08 if abs(w.n.x) > .5 else out + .04, .36), 'stone', 0, .88)
        ps = w.at(u_mid, 0, out + .12)
        h.block((ps.x, ps.y, -.18), (.20 if abs(w.n.x) > .5 else wide - .04,
                                     wide - .04 if abs(w.n.x) > .5 else .20, .24), 'stone', 0, .94)
    # โคมอุ่นคู่ติดหน้าเสาซุ้มประตู (เห็นชัดทั้งสองดวงในมุมหน้า)
    for u in (u0 + .06, u1 - .06):
        lp = w.at(u, .72, out + .02)
        h.block((lp.x, lp.y, lp.z - .05), (.072, .072, .105), 'gold', 0, 1.15)
        h.block((lp.x, lp.y, lp.z + .055), (.095, .095, .024), 'iron', 0, .82)
    # กระถางดอกไม้คู่ข้างบันไดหน้าบ้าน
    if pots:
        for d in (-1, 1):
            pp = w.at(u_mid + d * (wide / 2 + .08), 0, out + .08)
            h.limb([(pp.x, pp.y, -.04), (pp.x, pp.y, .16)], [.075, .105], 'plank', 8, .88)
            disc(h, pp.x, pp.y, .155, .092, 'door', .62, 8)
            for _ in range(7):
                q = Vector((pp.x + R.uniform(-.07, .07), pp.y + R.uniform(-.07, .07), .17 + R.uniform(0, .10)))
                c = R.choice(['leaf', 'leaf', 'bloom', 'gold'])
                k = R.uniform(.045, .065)
                h.facing_dab(q, k, k * .82, c, R.uniform(.75, 1.05), Vector((0, 0, 1)), False, .25)


def light_straw_roof(s):
    """หลังคาฟางสีทองหม่นโทนละมุนแบบ homestead คุมงบสามเหลี่ยม พร้อมราวไม้ทับฟางและไม้ไขว้สัน"""
    h, R = s.h, dabs.R
    long, run = s.length()
    soft_straw = [('sand', .94), ('hay', .84), ('sand', .88), ('hay', .78), ('sand', .84)]
    s.skirt(.12, ['sand', 'hay', 'sand'], (.80, .88, .94))
    rows, n = 6, max(22, round(long / .062))
    for d in (-1, 1):
        up, wave = s.slope(d), R.random() * 9
        h.face([s.roof(d, 0, 0, .004), s.roof(d, 1, 0, .004), s.roof(d, 1, 1, .004), s.roof(d, 0, 1, .004)], 'hay', .66, up, .5)
        for k in range(rows):
            for i in range(n):
                a, b = i / n, (i + 1) / n
                v0 = (k + R.uniform(-.42, .32)) / rows if k else R.uniform(-.05, .01)
                v1, m = min(1, (k + 1.48) / rows), max(0, v0) + .30 / rows
                (color, k2), rnd = R.choice(soft_straw), R.uniform(*WARM)
                tone = k2 * (.95 + .05 * math.sin(i * .24 + k * 1.7 + wave) + R.uniform(-.05, .05))
                high = .032 + R.uniform(-.009, .009)
                w = (b - a) * .32
                a, b, c = max(-.004, a - w), min(1.004, b + w), (a + b) / 2 + R.uniform(-.22, .22) * (b - a)
                p, q = s.roof(d, a, m, high * .85), s.roof(d, b, m, high * .85)
                h.face([s.roof(d, c, v0, high), q, p], color, [tone * 1.04, tone, tone], up, rnd)
                h.face([p, q, s.roof(d, b, v1, .014), s.roof(d, a, v1, .014)], color, [tone, tone, tone * .82, tone * .82], up, rnd)
        for v in (.32, .66):
            h.bar(s.roof(d, .01, v, .058), s.roof(d, .99, v + R.uniform(-.010, .010), .054), .016, 'grey', .84, 5)
    n = max(16, round(long / .085))
    for i in range(n):
        a, b, (color, k2), rnd = i / n, (i + 1) / n, R.choice(soft_straw), R.uniform(*WARM)
        top = [s.roof(-1, q, 1, 0) + Z * .098 for q in (a, b)]
        for d in (-1, 1):
            low = R.uniform(.77, .85)
            h.face([top[0], top[1], s.roof(d, b, low, .068), s.roof(d, a, low, .068)], color,
                   [k2 * .98, k2 * .98, k2 * .88, k2 * .88], [s.slope(d) + Z * .8] * 2 + [s.slope(d)] * 2, rnd)
    k = max(3, round(long / .46))
    for i in range(k):
        u = (i + .5) / k
        for d in (-1, 1):
            top = s.roof(d, u + d * .012, 1, 0) + Z * .106
            out = (top - s.roof(d, u + d * .012, .74, .086)).normalized()
            h.bar(s.roof(d, u + d * .012, .74, .086), top + out * .05, .018, 'grey', .84, 5)


def house_main():
    """หลังที่ 1: บ้านหลักฝั่งซ้าย (หมุน 90° จั่วหันหน้าแปลง) ชั้นล่างซุง/หิน ชั้นบนโครงไม้ปูนครีม หน้าต่างหลังคาคู่หันเข้าลาน"""
    s = Work('house_main', 1.04, .72, 1.48, 2.74, 'slate')
    h = s.h
    homestead.FOOT = 0
    storey = 1.12
    W = h.sides(-s.a, s.a, -s.b, s.b, 0)

    # ผนัง 0 (หันเข้าลาน +x หลังหมุน 90°): หินก่อทั้งชั้นล่าง (ตาม RIGHT VIEW)
    masonry(h, W[0], storey, .18)
    # ผนัง 1 (หลัง +y), 2 (ซ้าย -x), 3 (หน้า -y): ฐานหินเตี้ย + ผนังไม้ซุงแนวนอน (ตาม FRONT/BACK/LEFT VIEW)
    for k, (el, er) in ((1, (0.0, .09)), (2, (.09, .09)), (3, (.09, 0.0))):
        masonry(h, W[k], .24, .18)
        log_wall_band(h, W[k], .24, storey, 6, el, er)

    # ชั้นบนและหน้าจั่วเป็นโครงไม้ปูนครีม
    U = s.half_timber(storey)
    s.top()

    # ด้านหน้า (W[3] → หัน -y): ประตูไม้ + ซุ้มหลังคาหินชนวน บันไดหิน โคมคู่ กระถางดอกไม้คู่ + หน้าต่างจั่วชั้นบน
    wf = Side(W[3].at(0, 0, .05).to_2d(), W[3].d.to_2d(), W[3].L, W[3].z)
    wood_door(h, wf, s.b, .44, .88)
    porch_hood(s, wf, s.b, .84, .44, 1.16, .94, steps=True, pots=True)
    shuttered_window(h, Side(U[3].at(0, 0, .03).to_2d(), U[3].d.to_2d(), U[3].L, U[3].z), s.b, .46, .30, .34, True, False)

    # ด้านลานขวา (W[0] → หัน +x): ประตูเข้าลานกลาง + ซุ้มหลังคาเล็ก + หน้าต่างบานพับคู่พร้อมกระบะดอกไม้ + หน้าต่างหลังคาคู่
    wood_door(h, W[0], s.a, .42, .88)
    porch_hood(s, W[0], s.a, .74, .32, 1.14, .96, steps=True, pots=False)
    for u in (.44, s.a * 2 - .44):
        shuttered_window(h, Side(W[0].at(0, 0, .025).to_2d(), W[0].d.to_2d(), W[0].L, W[0].z), u, .34, .28, .32, True, True)
    gable_dormer(s, -1, .30, .40, .28)
    gable_dormer(s, -1, .70, .40, .28)

    # ด้านหลัง (W[1] → หัน +y): หน้าต่างชั้นล่าง 2 บานพร้อมกระบะดอกไม้ + หน้าต่างจั่วชั้นบน 1 บาน
    wb = Side(W[1].at(0, 0, .05).to_2d(), W[1].d.to_2d(), W[1].L, W[1].z)
    for u in (.42, s.b * 2 - .42):
        shuttered_window(h, wb, u, .36, .26, .30, True, True)
    shuttered_window(h, Side(U[1].at(0, 0, .03).to_2d(), U[1].d.to_2d(), U[1].L, U[1].z), s.b, .46, .30, .34, True, False)

    # ด้านซ้าย (W[2] → หัน -x): หน้าต่างซ้าย-ขวาขนาบปล่องไฟหินสูง
    wl = Side(W[2].at(0, 0, .05).to_2d(), W[2].d.to_2d(), W[2].L, W[2].z)
    for u in (.46, s.a * 2 - .46):
        shuttered_window(h, wl, u, .38, .28, .32, True, False)
    tapered_chimney(s, 2, .50, .34)

    s.finish(-1.34, .24, 90)


def cottage_thatch():
    """หลังที่ 2: กระท่อมหินหลังคาฟางสีทองหม่นด้านหลังขวา มีปล่องเล็ก ม้านั่งด้านขวา และเพิงไม้เล็กด้านข้าง"""
    s = Work('cottage_thatch', .88, .56, 1.04, 1.72, 'wood')
    h = s.h
    homestead.FOOT = 0
    W = h.sides(-s.a, s.a, -s.b, s.b, 0)
    for w in W:
        masonry(h, w, s.eave, .18)
    s.half_timber(s.eave - .04, sides=(), gables=(1, 3))
    light_straw_roof(s)

    # ด้านหน้า (-y หันเข้าลาน): ประตูขวา + หน้าต่างบานพับซ้าย
    wood_door(h, W[0], 1.24, .40, .84)
    shuttered_window(h, Side(W[0].at(0, 0, .025).to_2d(), W[0].d.to_2d(), W[0].L, W[0].z), .50, .34, .28, .32, True, False)
    # ด้านหลัง (+y): หน้าต่างบานพับตรงกลาง
    shuttered_window(h, Side(W[2].at(0, 0, .025).to_2d(), W[2].d.to_2d(), W[2].L, W[2].z), s.a, .36, .28, .30, True, False)
    # ด้านขวา (+x): ม้านั่งไม้ติดผนัง (ตาม RIGHT VIEW)
    bx = s.a + .17
    h.block((bx, 0, .24), (.22, .66, .045), 'plank', 0, .94)
    h.block((bx - .10, 0, .38), (.035, .66, .10), 'plank', 0, .90)
    for v in (-.24, .24):
        h.block((bx, v, -.08), (.20, .055, .32), 'timber', 0, .84)
        h.block((bx - .10, v, .24), (.04, .045, .24), 'timber', 0, .84)
    # ด้านซ้าย (-x): เพิงไม้เล็กเก็บของติดผนังข้างกระท่อม (ตาม BACK VIEW)
    s.lean(3, .18, .82, .24, 'wood', True, .86, .66)
    crate(h, -s.a - .13, -.08, 0, .22, .06)
    # ปล่องเตาหินเล็กโผล่บนหลังคาด้านหลังขวา
    for qw in h.sides(.32, .56, .16, .40, 1.18):
        masonry(h, qw, .68, .17, (.12, .20))
    h.soft = True
    h.block((.44, .28, 1.86), (.30, .30, .055), 'stone', 0, 1.04)
    h.soft = False
    h.block((.44, .28, 1.915), (.14, .14, .035), 'iron', 0, .62)
    # ถังไม้ข้างประตูกระท่อมด้านหน้าขวา (หลบแนวราวตากผ้าด้านซ้าย)
    h.barrel(.66, -s.b - .18, .13, .34)

    s.finish(1.24, 1.62, 0)


def shed_front_right():
    """หลังที่ 3: โรงเก็บของไม้ชั้นเดียวด้านหน้าขวา (หมุน 90° จั่วหันหน้าแปลง) หลังคาหินชนวน เพิงเก็บฟืนเต็มด้านขวา"""
    s = Work('shed_front_right', .72, .46, 1.04, 1.72, 'slate')
    h, R = s.h, dabs.R
    homestead.FOOT = 0
    W = h.sides(-s.a, s.a, -s.b, s.b, 0)
    for k, w in enumerate(W):
        h.face([w.at(0, -.35), w.at(w.L, -.35), w.at(w.L, .16), w.at(0, .16)], 'stone', [.55, .55, .82, .82], w.n, .42)
        h.sheet(w, s.eave - .04, 'timber', (.36, .36), 1)
        u = 0.0
        while u < w.L - .01:
            q = min(R.uniform(.14, .21), w.L - u)
            q = w.L - u if w.L - u - q < .08 else q
            h.slab(w, u + .005, u + q - .005, .14, s.eave - .04, 0, .028, R.choice(['plank', 'plank', 'timber']), R.uniform(.80, 1.00))
            u += q
        h.slab(w, -.03, w.L + .03, .12, .19, 0, .052, 'timber', .82)
        if k in (1, 3):
            homestead.FOOT = 0
            s.gable_end(w, .03)
    for x in (-s.a, s.a):
        for y in (-s.b, s.b):
            h.block((x, y, -.25), (.11, .11, .25 + s.eave - .02), 'timber', 0, .84)
    s.top()

    # ด้านหน้า (W[3] → หัน -y): หน้าต่างบานพับเขียวหม่น + กระบะดอกไม้ (ตาม FRONT VIEW)
    shuttered_window(h, Side(W[3].at(0, 0, .03).to_2d(), W[3].d.to_2d(), W[3].L, W[3].z), s.b, .34, .28, .32, True, True)
    # ด้านลานใน (W[2] → หัน -x): ประตูไม้หันเข้าลาน + หน้าต่างเล็ก
    wood_door(h, W[2], .94, .40, .84)
    shuttered_window(h, Side(W[2].at(0, 0, .03).to_2d(), W[2].d.to_2d(), W[2].L, W[2].z), .36, .38, .22, .26, False, False)
    # ด้านหลัง (W[1] → หัน +y): หน้าต่างเล็กไม่ให้หลังโล่ง
    shuttered_window(h, Side(W[1].at(0, 0, .03).to_2d(), W[1].d.to_2d(), W[1].L, W[1].z), s.b, .38, .24, .28, False, False)
    # ด้านขวา (W[0] → หัน +x): เพิงเก็บฟืนเปิดโล่งเต็มความยาวพร้อมกองฟืนเรียงท่อน (ตาม RIGHT VIEW)
    s.lean(0, .06, .94, .34, 'wood', True, .88, .66)
    r_log = .048
    for row, cnt in enumerate((9, 8, 7, 6)):
        for i in range(cnt):
            vx = -.52 + (i + (9 - cnt) * .5) * r_log * 2.04
            vz = .04 + r_log + row * r_log * 1.72
            fast_firewood_log(h, (vx, -s.b - .32, vz), (vx, -s.b - .06, vz), r_log, 5)
    # ถังไม้ข้างเพิงฟืนด้านหลัง (ตาม RIGHT VIEW)
    h.barrel(s.a + .18, -s.b - .18, .13, .34)

    s.finish(1.54, -.98, 90)


def picnic_table(x, y, turn):
    """โต๊ะปิกนิกไม้พร้อมม้านั่งคู่และจานชาม/เหยือกกลางลาน (ตาม FRONT/RIGHT/LEFT VIEW)"""
    h, R = House('picnic_table'), dabs.R
    # หน้าโต๊ะ 3 แผ่นวางเรียงยาวตามแกน y
    for i, u in enumerate((-.14, 0.0, .14)):
        h.block((u, 0, .40), (.125, .68, .038), R.choice(['plank', 'timber', 'plank']), 0, R.uniform(.90, 1.02))
    # ขาโต๊ะกากบาท 2 คู่
    for v in (-.24, .24):
        h.bar((-.18, v, -.06), (.16, v, .40), .028, 'timber', .84, 5)
        h.bar((.18, v, -.06), (-.16, v, .40), .028, 'timber', .84, 5)
        h.bar((-.30, v, .18), (.30, v, .18), .026, 'timber', .86, 5)
    # ม้านั่งยาวคู่ซ้าย-ขวา
    for sgn in (-1, 1):
        h.block((sgn * .30, 0, .22), (.13, .64, .032), 'plank', 0, R.uniform(.90, 1.0))
        for v in (-.24, .24):
            h.block((sgn * .30, v, -.06), (.06, .048, .28), 'timber', 0, .82)
    # ของบนโต๊ะ: จานไม้ 2 ใบ + เหยือกน้ำ + ถ้วย
    disc(h, -.04, -.16, .445, .065, 'sand', .96, 8)
    disc(h, .05, .14, .445, .060, 'sand', .92, 8)
    h.limb([(.06, -.02, .44), (.06, -.02, .54)], [.038, .028], 'plank', 7, .88)
    disc(h, .06, -.02, .542, .026, 'door', .62, 7)
    h.limb([(-.06, .08, .44), (-.06, .08, .50)], [.024, .026], 'gold', 7, .96)
    put(h, x, y, turn)


def laundry_sunk(name, a, b, goods, high=.94):
    """ราวตากผ้าหน้ากระท่อมฟาง จมจุดกลาง SINK"""
    h, R = pale(House(name)), dabs.R
    a, b = Vector((*a, 0)), Vector((*b, 0))
    mid = (a + b) / 2
    a, b = a - mid, b - mid
    d = (b - a).normalized()
    out = Vector((d.y, -d.x, 0))
    for p in (a, b):
        h.limb([p - Z * .28, p + Z * high, p + Z * (high + .07)], [.038, .032, .015], 'timber', 6, .90)
        h.bar(p - out * .12 + Z * (high - .03), p + out * .12 + Z * (high - .03), .018, 'timber', .94, 5)
    rope = lambda u: a.lerp(b, u) + Z * (high - .02 - .07 * math.sin(math.pi * u))
    for i in range(6):
        h.limb([rope(i / 6), rope((i + 1) / 6)], [.008, .008], 'sand', 4, .9)
    long = (b - a).length
    wide = {'s': .21, 't': .17, 'b': .27, 'n': .15}
    gap = (long - .10 - sum(wide[k] for k in goods)) / (len(goods) + 1)
    u = .05 + gap
    dyes = ['bloom', 'plaster', 'plaster', 'gold']
    for i, k in enumerate(goods):
        w, dye = wide[k], 'plaster' if k == 'b' else dyes[i % len(dyes)]
        at = lambda x, y, u=u: rope((u + x) / long) - Z * (y + .01)
        o, l = out * 1.0 + Z * .2, R.uniform(1.02, 1.08)

        def piece(x0, x1, y0, y1, n=2, shade=1.0):
            for q in range(n):
                v0, v1 = y0 + (y1 - y0) * q / n, y0 + (y1 - y0) * (q + 1) / n
                h.face([at(x0, v0), at(x1, v0), at(x1, v1), at(x0, v1)], dye, l * shade, o, [v0, v0, v1, v1], 1)
                h.face([at(x1, v0), at(x0, v0), at(x0, v1), at(x1, v1)], dye, l * shade * .90, -o, [v0, v0, v1, v1], 1)

        if k == 's':
            piece(.045, w - .045, 0, .26, 2)
            piece(0, .048, .01, .12, 1, .94)
            piece(w - .048, w, .01, .12, 1, .94)
        elif k == 't':
            piece(0, w, 0, .09, 1)
            piece(0, w / 2 - .012, .09, .32, 2)
            piece(w / 2 + .012, w, .09, .32, 2, .95)
        else:
            piece(0, w, 0, .34 if k == 'b' else .21, 2)
        for px in (.03, w - .03):
            h.block(at(px, .02), (.016, .024, .040), 'timber', math.atan2(d.y, d.x), .80)
        u += w + gap
    put(h, mid.x, mid.y, 0)


def wheelbarrow(x, y, turn):
    """รถเข็นไม้ล้อเดียวมุมหน้าซ้าย (ตาม FRONT VIEW)"""
    h, R = House('wheelbarrow'), dabs.R
    # ตัวกระบะไม้เอียงเล็กน้อย
    h.block((0, 0, .20), (.42, .30, .035), 'plank', 0, .92)
    for sgn in (-1, 1):
        h.block((0, sgn * .15, .22), (.44, .035, .17), 'plank', 0, R.uniform(.86, .98))
    h.block((-.21, 0, .22), (.035, .32, .18), 'timber', 0, .86)
    h.block((.21, 0, .22), (.035, .32, .16), 'timber', 0, .90)
    # คานจับยื่นไปทาง -x และขาตั้ง 2 ข้าง
    for sgn in (-1, 1):
        h.bar((-.44, sgn * .14, .24), (.36, sgn * .08, .16), .024, 'timber', .84, 5)
        h.bar((-.16, sgn * .13, -.04), (-.14, sgn * .13, .22), .024, 'timber', .82, 5)
    # ล้อไม้ด้านหน้า (+x)
    wx, wz, wr = .36, .15, .15
    for k in range(8):
        a0, a1 = TAU * k / 8, TAU * (k + 1) / 8
        h.bar((wx + wr * math.cos(a0), 0, wz + wr * math.sin(a0)),
              (wx + wr * math.cos(a1), 0, wz + wr * math.sin(a1)), .020, 'timber', .80, 4)
        if k < 4:
            h.bar((wx + wr * math.cos(a0), 0, wz + wr * math.sin(a0)),
                  (wx - wr * math.cos(a0), 0, wz - wr * math.sin(a0)), .014, 'plank', .88, 4)
    h.solid((wx, 0, wz), .035, 'iron')
    # กองผัก/ฟืนเล็กในกระบะ
    for _ in range(5):
        h.solid((R.uniform(-.12, .12), R.uniform(-.08, .08), .30 + R.uniform(0, .06)),
                (R.uniform(.06, .09), R.uniform(.05, .07), .05), R.choice(['sand', 'plank', 'leaf']))
    put(h, x, y, turn)


def covered_well(x, y, turn):
    """บ่อน้ำหินกลมมีหลังคาไม้คลุมและรอกเชือกมุมหลังซ้าย (ตาม RIGHT/BACK/LEFT VIEW)"""
    h, R = House('back_well'), dabs.R
    for ring_z, rad in ((-.10, .27), (.11, .27), (.26, .28)):
        n = 9
        for k in range(n):
            a = TAU * (k + (.5 if ring_z == .11 else 0)) / n
            h.block((rad * math.cos(a), rad * math.sin(a), ring_z), (.16, .11, .15), 'stone', a + math.pi / 2, R.uniform(.86, 1.06))
    disc(h, 0, 0, .33, .23, 'shutter', 1.12, 10)
    # เสาไม้คู่และหลังคาจั่วเล็กคลุมบ่อ
    for sgn in (-1, 1):
        h.block((sgn * .26, 0, -.04), (.065, .065, 1.12), 'timber', 0, .86)
    h.bar((-.28, 0, .82), (.28, 0, .82), .028, 'plank', .92, 6)
    h.bar((.28, 0, .82), (.38, 0, .82), .016, 'iron', .82, 5)
    h.bar((.38, 0, .82), (.38, 0, .70), .016, 'iron', .82, 5)
    h.limb([(0, 0, .48), (0, 0, .82)], [.010, .010], 'sand', 4, .92)
    h.limb([(0, 0, .38), (0, 0, .52)], [.055, .072], 'plank', 7, .94)
    # หลังคาไม้สองด้านจั่วเตี้ย (กระชับไม่ชนชายคาบ้านหลัก)
    for d in (-1, 1):
        p0, p1 = Vector((-.32, d * .31, 1.02)), Vector((.32, d * .31, 1.02))
        p2, p3 = Vector((.32, 0, 1.29)), Vector((-.32, 0, 1.29))
        n = Vector((0, d * .27, .31)).normalized()
        h.face([p0, p1, p2, p3], 'timber', [.82, .82, .96, .96], n, .5)
        h.face([p3, p2, p1, p0], 'door', .52, -n, .5)
        for i in range(4):
            u0, u1 = i / 4, (i + 1) / 4 - .02
            q0, q1 = p0.lerp(p1, u0) + n * .018, p0.lerp(p1, u1) + n * .018
            q2, q3 = p3.lerp(p2, u1) + n * .018, p3.lerp(p2, u0) + n * .018
            h.face([q0, q1, q2, q3], R.choice(['dark', 'timber', 'plank']), R.uniform(.80, 1.00), n, R.random())
    h.bar((-.34, 0, 1.31), (.34, 0, 1.31), .026, 'timber', .92, 5)
    put(h, x, y, turn)


def front_stone_walls_and_piers(f, gate_x=.84):
    """กำแพงหินเตี้ยด้านหน้าซ้าย-ขวา เสาหินรอบแปลง เสาโคมคู่หน้าประตู และบานประตูไม้เปิดพับเข้าใน"""
    h, R = House('fence_piers'), dabs.R
    # กำแพงหินเตี้ยด้านหน้าสองช่วง (-f..-gate_x และ gate_x..f) ก่อเฉพาะด้านหน้า-หลัง (ปลายซ่อนในเสา)
    for x0, x1 in ((-f + .10, -gate_x - .10), (gate_x + .10, f - .10)):
        ws = h.sides(x0, x1, -f - .09, -f + .09, 0)
        for w in (ws[0], ws[2]):
            masonry(h, w, .42, .22, (.28, .42))
        h.soft = True
        h.block(((x0 + x1) / 2, -f, .42), (x1 - x0 + .06, .24, .065), 'stone', 0, 1.12)
        h.soft = False
    # เสาหินมุมและตามแนวรั้ว (คุมแถวหิน row=0.22 เพื่อประหยัดสามเหลี่ยม)
    spots = [(-f, -f), (f, -f), (-f, f), (f, f),
             (-gate_x, -f), (gate_x, -f), (-f, .10), (f, .15), (0.0, f)]
    for x, y in spots:
        for w in h.sides(x - .12, x + .12, y - .12, y + .12, 0):
            masonry(h, w, .52, .24, (.18, .26))
        h.soft = True
        h.block((x, y, .51), (.33, .33, .072), 'stone', 0, 1.12)
        h.soft = False
    # โคมอุ่นบนเสาหินคู่หน้าทางเข้า (ตาม FRONT VIEW)
    for sgn in (-1, 1):
        gx, gy = sgn * gate_x, -f
        h.block((gx, gy, .58), (.10, .10, .03), 'iron', 0, .80)
        h.block((gx, gy, .61), (.082, .082, .115), 'gold', 0, 1.15)
        h.block((gx, gy, .725), (.115, .115, .028), 'iron', 0, .80)
        h.block((gx, gy, .752), (.045, .045, .032), 'iron', 0, .84)
        # บานประตูไม้เตี้ยเปิดพับเข้าด้านในข้างเสาประตู (ไม่ขวางช่องกลาง ±0.50)
        px = sgn * (gate_x - .04)
        for v in (.16, .34):
            h.bar((px, -f + .10, v), (px, -f + .44, v), .018, 'timber', .86, 4)
        for k in range(3):
            yy = -f + .16 + k * .11
            h.block((px, yy, .08), (.032, .075, .34), 'plank', 0, R.uniform(.86, .98))
    h.done()


def plot():
    dabs.start(304)
    homestead.FOOT = 0
    # ขั้นที่ 1: ตัวอาคาร 3 หลัง
    house_main()
    cottage_thatch()
    shed_front_right()

    # ขั้นที่ 2: ของชิ้นใหญ่ในลาน (โต๊ะปิกนิก ราวตากผ้า รถเข็น และบ่อน้ำมุมหลังซ้าย)
    picnic_table(.38, -.68, 5)
    laundry_sunk('laundry', (.34, .34), (1.20, .28), 'stbn', .86)
    wheelbarrow(-1.92, -1.96, -24)
    covered_well(-1.46, 2.10, 12)

    # ขั้นที่ 3: พุ่มไม้ 2 พุ่ม แผ่นหินปู และเศษฟืน (เปิดลานโล่ง ไม่มีรั้ว/กำแพงล้อมรอบตามเจ้าของสั่ง)
    bush('bush_a', -2.26, 2.16, .20)
    bush('bush_b', 2.26, .40, .19)

    paving([(0.0, -2.20, .62, 11), (-.62, -1.62, .56, 9), (-.18, -1.08, .60, 10),
            (.78, -1.24, .44, 6), (-.16, .06, .62, 10), (1.36, .34, .48, 7), (-.62, 1.80, .46, 7)])
    litter([(2.34, -.96, .42, 10)])


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    plot()
    target = os.path.abspath(args[0])
    os.makedirs(os.path.dirname(target), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=target, export_materials='NONE')
