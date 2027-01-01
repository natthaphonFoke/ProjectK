"""แปลง 4x4 ช่อง: โกดังเก็บของประจำหมู่บ้าน (Village Central Warehouse)
รันจากโฟลเดอร์โปรเจค:
  python tools/blender/trial/plot_warehouse.py assets/incoming/plots/warehouse.glb
หรือผ่าน Blender CLI:
  blender --background --python tools/blender/trial/plot_warehouse.py -- assets/incoming/plots/warehouse.glb
ถ่ายภาพตรวจ:
  godot --path . --script res://tools/shots/plot.gd -- assets/incoming/plots/warehouse.glb 4 50626e ../plot-shots/warehouse

อ่านจากภาพ (แบบจำลอง 4 ด้าน - โกดังเก็บของประจำหมู่บ้าน)
ก้อนใหญ่ 3 ก้อน:
  1. ตัวโกดังหลักสองชั้นตรงกลางค่อนหลัง (จั่วหันหน้าแปลง ชั้นล่างหินก่อ ชั้นบนโครงไม้ปูนครีม หลังคาหินชนวน)
  2. เพิงเก็บของเปิดโล่งขนาบซ้าย-ขวา (หลังคาหินชนวนลาดลงจากผนังข้างทั้งสองฝั่ง เสาไม้บนแท่นหิน พร้อมกองลังถังกระสอบข้างใน)
  3. ลานขนถ่ายสินค้าโล่งกว้างด้านหน้า เชื่อมซุ้มประตูทางเข้าถึงชานไม้หน้าประตูใหญ่
จุดเด่นจากไกล:
  - เงาทรงโกดังสามช่วง (หลังกลางสูงจั่วหันหน้า + เพิงข้างสมมาตรซ้ายขวา) หลังคาหินชนวนสีเทาอมฟ้าหม่น `50626e`
  - คานรอกไม้ยื่นจากจั่วหน้าชั้นสองพร้อมเชือกและกระเช้าสินค้าแขวน
  - ปล่องไฟหินด้านซ้ายหลัง และซุ้มประตูไม้เสาหินแขวนโคมตรงทางเข้าหน้าแปลง
ของเล่าเรื่อง (8 อย่าง):
  1. คานรอกยื่นหน้าจั่วชั้นสอง + กระเช้าไม้แขวนลัง/กระสอบ + ประตูช่องยกของเปิดอ้า
  2. ประตูโกดังไม้บานคู่ขนาดใหญ่ + ชานไม้ขนถ่าย + โคมไฟอุ่นติดผนังคู่ + ขดเชือกรอกข้างชาน
  3. ตราชั่งแขวนขนาดใหญ่ + โต๊ะลงบัญชีพร้อมสมุดและเก้าอี้หน้าซ้าย (จุดชั่งตรวจรับสินค้า)
  4. เกวียนไม้สี่ล้อบรรทุกลังและกระสอบหน้าขวา
  5. รถเข็นสองล้อบรรทุกกระสอบหน้าซ้าย
  6. รางน้ำและราวผูกม้า (ไม่มีม้าตามข้อห้าม) มุมหน้าขวา
  7. กองลัง ถังไม้ และกระสอบเรียงใต้เพิงซ้าย-ขวา ข้างชานไม้ และด้านหลังโกดัง
  8. หีบเก็บของไม้รัดเหล็กชิดผนังหลังโกดัง

สิ่งที่ตัดออก/ปรับจากภาพอ้างอิงตามกติกาเจ้าของ:
  - ตัดขอบหิน/แท่นฐานรอบแปลงและพื้นดินหญ้าในภาพอ้างอิงออก (ห้ามมีแท่นขอบแปลงและพื้นติดโมเดล)
  - ไม่ใส่ป้ายผ้า/ธงใดๆ บนซุ้มประตูใช้ป้ายไม้แกะสลักสูงพ้นหัวคนกับโคมไฟแขวนคู่แทน
  - ด้านขวา/ซ้ายในภาพอ้างอิงมีจั่วขวางเล็กน้อย แต่ภาพหน้า-หลังเป็นหลังคาลาดตรงมีหน้าต่างหลังคาเล็กด้านขวา จึงยึดรูปทรงหลังคาจากภาพหน้า-หลังเป็นหลัก และเปิดหน้าต่างชั้นสองบนผนังซ้าย-ขวาเหนือเพิงข้างให้ชัดเจนทุกมุม

ผัง มองจากบน (+y หลัง, -y หน้าและประตู, แปลง 4x4 คือ -4 ถึง 4, รั้วอยู่ที่ ±3.64)
  (-3.64, 3.64)----[รั้วหลัง+เสาหิน]----(3.64, 3.64)
     พุ่มซ้าย(-3.26,3.18) ถัง/กระสอบหลังซ้าย(-2.45,2.75) หีบหลัง(0,2.95) กองหลังขวา(2.45,2.75) พุ่มขวา(3.26,3.18)
     [เพิงซ้าย]   ปล่องไฟ(-1.12,2.40)  [โกดังหลัก (0.0, 1.55)]  [เพิงขวา]
     (-1.62, 1.55)     (ชานไม้+ประตูใหญ่ 0.0, 0.05)             (1.62, 1.55)
     ลังข้างซ้าย(-3.04,0.20)  ถังข้างชาน(-1.26,0.05)  ลัง/ถังข้างชาน(1.26,0.02)
     ตราชั่ง(-2.58,-1.32)   โต๊ะบัญชี(-1.68,-1.56)    เกวียนสินค้า(2.26,-1.20)
     รถเข็น(-2.45,-2.72)       [ทางเดินหินปู]       รางน้ำ+ราวผูก(2.50,-2.92)
  (-3.64,-3.62)-----[ซุ้มประตู (0,-3.62)]-----(3.64,-3.62)
"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from works_level2 import *

CELLS = 4
EDGE = CELLS - .36  # 3.64 แนวรั้ว


def sack_at(h, x, y, z, r, color='sand'):
    """กระสอบวางที่ความสูง z ใดๆ"""
    h.solid((x, y, z + r * .85), (r, r * .92, r * 1.05), color, lambda d: .76 + .24 * d.z, ICO2, .12)
    h.limb([(x, y, z + r * 1.70), (x + .01, y, z + r * 2.05)], [r * .24, r * .42], color, 7, .96)
    h.limb([(x, y, z + r * 1.72), (x, y, z + r * 1.78)], [r * .29, r * .29], 'timber', 7, .80)


def rope_coil(h, x, y, z=0):
    """ขดเชือกรอกวางข้างชานไม้ขนถ่าย"""
    for layer in range(3):
        cz = z + .022 + layer * .036
        rad = .13 - layer * .015
        pts = [Vector((x + rad * math.cos(TAU * k / 12), y + rad * math.sin(TAU * k / 12), cz)) for k in range(13)]
        h.limb(pts, [.020] * 13, 'sand', 5, .86 + layer * .04)


def wall_lantern(h, w, u, v):
    """โคมไฟติดผนังแสงอุ่น"""
    h.bar(w.at(u, v, 0), w.at(u, v, .22), .016, 'iron', .82, 5)
    h.bar(w.at(u, v - .12, 0), w.at(u, v - .02, .18), .012, 'iron', .80, 4)
    c = w.at(u, v - .14, .21)
    h.block((c.x, c.y, c.z - .06), (.095, .095, .14), 'gold', 0, 1.12)
    h.block((c.x, c.y, c.z + .08), (.13, .13, .03), 'iron', 0, .82)
    h.block((c.x, c.y, c.z - .085), (.12, .12, .025), 'iron', 0, .82)
    for sx in (-1, 1):
        for sy in (-1, 1):
            h.bar((c.x + sx * .05, c.y + sy * .05, c.z - .07), (c.x + sx * .05, c.y + sy * .05, c.z + .08), .008, 'iron', .82, 4)


def double_door(h, w, u, wide=1.06, high=1.02):
    """ประตูโกดังไม้บานคู่ กรอบหิน เหล็กรัดและห่วงทองเหลือง"""
    R = dabs.R
    half = wide / 2
    for d in (-1, 1):
        for i in range(4):
            v0, v1 = high * i / 4, high * (i + 1) / 4
            thick = .14 if i % 2 == 0 else .10
            x0, x1 = sorted((u + d * half, u + d * (half + thick)))
            h.slab(w, x0, x1, v0 + .005, v1 - .005, 0, .085, 'stone', R.uniform(.92, 1.10))
    h.slab(w, u - half - .16, u + half + .16, high, high + .12, 0, .095, 'stone', 1.02)
    h.quad([w.at(u - half, 0, .042), w.at(u + half, 0, .042), w.at(u + half, high, .042), w.at(u - half, high, .042)], 'door', .24, w.n, .5)
    for leaf in (-1, 1):
        x_start = u - half + .02 if leaf < 0 else u + .012
        leaf_w = half - .032
        for i in range(3):
            a = x_start + leaf_w * i / 3 + .004
            b = x_start + leaf_w * (i + 1) / 3 - .004
            h.slab(w, a, b, .01, high - .01, .042, .062, 'door', R.uniform(.86, 1.06))
        h.slab(w, x_start, x_start + leaf_w, .02, .08, .060, .072, 'timber', .86)
        h.slab(w, x_start, x_start + leaf_w, high - .09, high - .02, .060, .072, 'timber', .86)
        h.slab(w, x_start, x_start + leaf_w, high * .48, high * .55, .060, .072, 'timber', .90)
        for v in (.20, .80):
            hx0 = x_start + .01 if leaf < 0 else x_start + leaf_w * .32
            hx1 = x_start + leaf_w * .68 if leaf < 0 else x_start + leaf_w - .01
            h.slab(w, hx0, hx1, v - .022, v + .022, .064, .078, 'iron', .88)
        gx = u - .07 if leaf < 0 else u + .07
        h.solid(w.at(gx, .48, .082), .024, 'gold')


def loading_dock(h, w, u, wide=1.24, out=.54, high=.18):
    """ชานไม้ขนถ่ายหน้าประตูใหญ่พร้อมขั้นบันได/ทางลาด"""
    R = dabs.R
    for du in (-wide * .44, 0, wide * .44):
        p = w.at(u + du, 0, out - .08)
        h.block((p.x, p.y, -.35), (.10, .10, .35 + high - .04), 'timber', 0, .78)
    n = 6
    for i in range(n):
        d0, d1 = out * i / n, out * (i + 1) / n - .010
        h.slab(w, u - wide / 2, u + wide / 2, high - .05, high, d0, d1, R.choice(['plank', 'timber', 'plank']), R.uniform(.88, 1.04))
    h.slab(w, u - wide * .48, u + wide * .48, .05, .10, out, out + .18, 'plank', .94)
    h.slab(w, u - wide * .48, u + wide * .48, -.08, .05, out + .16, out + .34, 'plank', .88)
    for e in (-1, 1):
        h.slab(w, u + e * (wide / 2 - .03) - .03, u + e * (wide / 2 - .03) + .03, -.10, high - .03, 0, out + .34, 'timber', .82)


def front_upper_frame(s, w_upper, storey):
    """ผนังชั้นสองด้านหน้าแบบโครงไม้ปูนครีม เว้นกรอบกลางโปร่งสำหรับช่องยกของ"""
    h = s.h
    out = .05
    tall = s.eave - storey - .04 - (out + .05) * s.rise
    mid = w_upper.L / 2
    bay = .37
    h.sheet(w_upper, s.eave - storey - .05 - out * s.rise, PLASTER, (.94, 1.04), 2)
    h.slab(w_upper, -.05, w_upper.L + .05, -.10, .05, -.04, .07, 'timber', .84)
    h.beam(w_upper, (0, tall - .05), (w_upper.L, tall - .05), .10, .050)
    for u, thick in ((.05, .11), (mid - bay, .085), (mid + bay, .085), (w_upper.L - .05, .11)):
        h.beam(w_upper, (u, 0), (u, tall), thick, .048)
    h.beam(w_upper, (.08, tall * .90), (mid - bay - .04, .08), .070, .040)
    h.beam(w_upper, (w_upper.L - .08, tall * .90), (mid + bay + .04, .08), .070, .040)


def front_hoist_loft(s, w_upper):
    """ช่องยกของชั้นสองบนผนังจั่วหน้า พร้อมบานเปิดสองฝั่ง คานรอกยื่น และกระเช้าแขวนที่ตัดกับช่องมืดชัดเจน"""
    h = s.h
    mid = w_upper.L / 2
    wide, high = .66, .66
    h.quad([w_upper.at(mid - wide / 2, .06, .032), w_upper.at(mid + wide / 2, .06, .032),
            w_upper.at(mid + wide / 2, .06 + high, .032), w_upper.at(mid - wide / 2, .06 + high, .032)],
           'door', .18, w_upper.n, .5)
    h.slab(w_upper, mid - wide / 2 - .10, mid + wide / 2 + .10, .0, .07, 0, .09, 'timber', .92)
    h.slab(w_upper, mid - wide / 2 - .10, mid + wide / 2 + .10, .06 + high, .06 + high + .08, 0, .08, 'timber', .90)
    for d in (-1, 1):
        hinge = w_upper.at(mid + d * (wide / 2 + .02), .07, .05)
        out_dir = (w_upper.d * d * .62 + w_upper.n * .78).normalized()
        w_leaf = wide * .44
        center = hinge + out_dir * (w_leaf / 2)
        ang = math.atan2(out_dir.y, out_dir.x)
        h.block((center.x, center.y, center.z), (w_leaf, .042, high - .03), 'plank', ang, .96)
        for vz in (.12, high - .16):
            h.bar(hinge + Z * vz, hinge + out_dir * (w_leaf * .78) + Z * vz, .013, 'iron', .86, 4)

    # คานรอกยื่น + ค้ำยันเฉียง + แป้นเหล็กปลายคาน + ลูกรอกไม้
    boom_v = s.peak - w_upper.z - .30
    boom_out = 1.00
    base_pt = w_upper.at(mid, boom_v, -.08)
    tip_pt = w_upper.at(mid, boom_v, boom_out)
    h.bar(base_pt, tip_pt, .056, 'timber', .92, 6)
    h.bar(w_upper.at(mid, boom_v - .46, .02), w_upper.at(mid, boom_v - .03, boom_out * .64), .040, 'timber', .88, 6)
    for d in (-1, 1):
        h.bar(w_upper.at(mid + d * .20, boom_v - .14, .02), w_upper.at(mid, boom_v - .01, boom_out * .42), .024, 'timber', .86, 5)
    pulley = tip_pt - w_upper.n * .10 - Z * .11
    h.bar(tip_pt - w_upper.n * .10, pulley, .020, 'iron', .82, 5)
    for e in (-1, 1):
        h.face([pulley + w_upper.d * (e * .042) + (w_upper.n * math.cos(TAU * k / 10) + Z * math.sin(TAU * k / 10)) * .095 for k in range(10)],
               'timber', .90, w_upper.d * e, .5)
    h.limb([pulley - w_upper.d * .040, pulley + w_upper.d * .040], [.095, .095], 'plank', 10, .94)
    # กระเช้าไม้แขวนยกสูงขึ้น (z=1.66) ให้เห็นเด่นชัดตัดกับช่องมืดของห้องยกของชั้นสอง
    hook_z = 1.66 - w_upper.z
    hook_pt = w_upper.at(mid, hook_z + .38, boom_out - .10)
    h.limb([pulley - Z * .06, hook_pt], [.014, .014], 'sand', 6, .92)
    h.limb([hook_pt + Z * .04, hook_pt - Z * .03], [.028, .022], 'iron', 6, .82)
    tray_c = w_upper.at(mid, hook_z, boom_out - .10)
    tw, td = .48, .38
    h.block((tray_c.x, tray_c.y, tray_c.z), (td, tw, .044), 'plank', 0, .98)
    for sx in (-1, 1):
        for sy in (-1, 1):
            corner = tray_c + w_upper.d * (sx * tw * .46) + w_upper.n * (sy * td * .46) + Z * .044
            h.limb([hook_pt - Z * .02, corner], [.010, .010], 'sand', 5, .90)
    crate(h, tray_c.x, tray_c.y - .09, tray_c.z + .044, .22, .12)
    sack_at(h, tray_c.x, tray_c.y + .11, tray_c.z + .044, .115, 'sand')


def slim_stack(s, k, u, high=.14):
    """ปล่องไฟหินเพรียว ชิดผนังด้านซ้ายหลัง ไม่บังหน้าต่างและไม่เบียดเพิงข้าง"""
    h, R = s.h, dabs.R
    w = h.sides(-s.a, s.a, -s.b, s.b, 0)[k]
    p = w.at(w.L * u, 0, .06)
    top = s.peak + high
    wide = lambda z: .48 if z < .95 else .48 - .14 * (z - .95) / .45 if z < 1.40 else .34
    rows = round((top + .30) / .13)
    tall = (top + .30) / rows
    for i in range(rows):
        z = -.30 + tall * i
        a = wide(z + tall / 2)
        d = a * .92
        for j, q in enumerate(h.sides(p.x - d / 2, p.x + d / 2, p.y - a / 2, p.y + a / 2, z)):
            h.quad([q.at(0, 0), q.at(q.L, 0), q.at(q.L, tall + .01), q.at(0, tall + .01)], 'stone', .46, q.n, .42)
            cuts = [0, .44, 1] if (i + j) % 2 else [0, .56, 1]
            for x, y in zip(cuts, cuts[1:]):
                x, y = [min(max(c + (R.uniform(-.05, .05) if 0 < c < 1 else 0), 0), 1) * q.L for c in (x, y)]
                h.slab(q, x + .005 - (.018 if x == 0 else 0), y - .005 + (.018 if y == q.L else 0), .005, tall - .005, 0, .026 + R.uniform(-.005, .009), 'stone', R.uniform(.78, 1.04))
    h.soft = True
    h.block((p.x, p.y, top), (.44, .44, .085), 'stone', 0, 1.04)
    h.soft = False
    h.block((p.x, p.y, top + .08), (.21, .21, .045), 'iron', 0, .62)
    s.smoke = Vector((p.x, p.y, top + .16))


def shed_dormer(s, side, u, wide=.62, v=.44):
    """หน้าต่างหลังคาเล็กแบบลาดทางเดียวบนหลังคาหินชนวนด้านขวาหลัง"""
    h = s.h
    c = s.roof(side, u, v)
    tall = .36
    back = tall / max(.25, s.rise - .24) + .12
    d = Vector((-side, 0, 0))
    f = Side((c - d * wide / 2).to_2d(), d.to_2d(), wide, c.z - .05)
    h.slab(f, 0, wide, 0, tall + .04, -.02, .02, PLASTER, .96)
    for e in (0, 1):
        x = f.at(wide * e, 0, 0)
        h.face([x, x + Z * (tall + .04), x - f.n * back + Z * (tall + .04 + back * .24)], PLASTER, .84, d * (1 if e else -1), .5)
        h.beam(f, (wide * e + (.04 if e == 0 else -.04), 0), (wide * e + (.04 if e == 0 else -.04), tall), .07, .03)
    h.beam(f, (0, tall), (wide, tall), .07, .035)
    pane(h, Side(f.at(0, 0, .025).to_2d(), f.d.to_2d(), f.L, f.z), wide / 2, .08, .28, .22)
    up = (f.n * .24 + Z).normalized()
    P = lambda x, y, l=0: f.at(-.09 + (wide + .18) * x, tall + .06 - .12 * .24 + (back + .14) * .24 * y, .12 - (back + .14) * y) + up * l
    s.cover(P, up, wide + .18, (back + .14) * math.hypot(1, .24), s.roofing)


def side_lean(s, k, u0, u1, out, hi, lo):
    """เพิงเก็บของเปิดโล่งด้านข้างโกดัง มีเสาไม้ 3 ต้นบนแท่นหิน ค้ำยันเฉียง และหลังคาหินชนวน"""
    h = s.h
    w = h.sides(-s.a, s.a, -s.b, s.b, 0)[k]
    x0, x1 = w.L * u0, w.L * u1
    over = .14
    grade = (hi - lo) / out
    up = (w.n * grade + Z).normalized()
    P = lambda u, v, l=0: w.at(x0 - over + (x1 - x0 + 2 * over) * u,
                               lo - over * grade + (hi - lo + over * grade) * v,
                               (out + over) * (1 - v)) + up * l
    s.cover(P, up, x1 - x0 + 2 * over, (out + over) * math.hypot(1, grade), s.roofing)
    xs = [x0 + .08, (x0 + x1) / 2, x1 - .08]
    for i, x in enumerate(xs):
        p = w.at(x, 0, out - .08)
        h.soft = True
        h.block((p.x, p.y, -.45), (.11, .11, .45 + lo - .04), 'timber', 0, .86)
        h.soft = False
        h.block((p.x, p.y, -.30), (.18, .18, .38), 'stone', 0, .98)
        if i > 0:
            h.bar(w.at(x, lo - .30, out - .08), w.at(x - .24, lo - .06, out - .08), .024, 'timber', .90, 5)
        if i < len(xs) - 1:
            h.bar(w.at(x, lo - .30, out - .08), w.at(x + .24, lo - .06, out - .08), .024, 'timber', .90, 5)
        h.bar(w.at(x, lo - .28, out - .08), w.at(x, lo - .04, out - .34), .024, 'timber', .86, 5)
    h.bar(w.at(x0 - .08, lo - .06, out - .08), w.at(x1 + .08, lo - .06, out - .08), .046, 'timber', .88, 6)
    for x in (x0 + .08, x1 - .08):
        h.bar(w.at(x, hi - .08, 0), w.at(x, lo - .06, out - .08), .036, 'timber', .84, 6)


def fill_lean_tos_and_dock(s):
    """สินค้าใต้เพิงซ้าย-ขวา และถัง/ลัง/กระสอบ/ขดเชือกที่วางชิดผนังหน้าข้างชานไม้ (รวมในชิ้นอาคารเพื่อไม่ให้ AABB ชนกัน)"""
    h = s.h
    # ใต้เพิงขวา (-y ก่อนหมุน 90°)
    crate(h, -.62, -1.48, 0, .38, .08)
    crate(h, -.18, -1.50, 0, .36, -.10)
    crate(h, -.40, -1.48, .38, .32, .24)
    crate(h, .34, -1.48, 0, .40, .06)
    crate(h, .36, -1.50, .40, .30, -.18)
    h.barrel(-.72, -1.86, .16, .42)
    h.barrel(.78, -1.44, .16, .42)
    h.barrel(.76, -1.84, .15, .40)
    sack_at(h, .02, -1.86, 0, .15, 'sand')
    sack_at(h, .32, -1.88, 0, .14, 'sand')

    # ใต้เพิงซ้าย (+y ก่อนหมุน 90°)
    crate(h, -.66, 1.48, 0, .36, -.12)
    crate(h, -.64, 1.50, .36, .28, .20)
    h.barrel(-.24, 1.46, .17, .44)
    h.barrel(-.22, 1.82, .16, .42)
    h.barrel(.14, 1.44, .16, .42)
    sack_at(h, .26, 1.80, 0, .16, 'sand')
    sack_at(h, .54, 1.74, 0, .15, 'sand')
    sack_at(h, .42, 1.46, 0, .15, 'sand')
    h.block((-.76, 1.82, .42), (.34, .44, .05), 'plank', 0, .92)
    for dx in (-.13, .13):
        for dy in (-.18, .18):
            h.block((-.76 + dx, 1.82 + dy, -.10), (.045, .045, .52), 'timber', 0, .82)

    # ข้างชานไม้ด้านหน้าซ้าย (ก่อนหมุน 90°: x≈-1.45, y≈+1.20)
    h.barrel(-1.38, 1.18, .16, .42)
    h.barrel(-1.42, .84, .15, .40)
    sack_at(h, -1.68, 1.14, 0, .14, 'sand')
    sack_at(h, -1.72, .88, 0, .13, 'sand')

    # ข้างชานไม้ด้านหน้าขวา (ก่อนหมุน 90°: x≈-1.45, y≈-1.20)
    crate(h, -1.42, -1.16, 0, .34, .12)
    h.barrel(-1.38, -.82, .16, .42)
    h.barrel(-1.72, -1.06, .14, .38)
    sack_at(h, -1.72, -1.36, 0, .13, 'sand')
    # ขดเชือกรอกวางข้างชานไม้ขวาหน้า
    rope_coil(h, -1.76, -.74, 0)


def warehouse():
    """โกดังหลักสองชั้น จั่วหันหน้าแปลง ชั้นล่างหินก่อ ชั้นบนโครงไม้ปูนครีม เพิงข้างซ้าย-ขวา คานรอกหน้า และปล่องไฟซ้ายหลัง"""
    s = Work('warehouse', 1.18, 1.04, 2.22, 3.24, 'slate')
    h = s.h
    homestead.FOOT = 0
    storey = 1.18
    W = h.sides(-s.a, s.a, -s.b, s.b, 0)
    for w in W:
        masonry(h, w, storey, .155)
    U = s.half_timber(storey, sides=(0, 1, 2), gables=(1, 3))
    front_upper_frame(s, U[3], storey)
    s.top()

    double_door(h, W[3], s.b, 1.06, 1.02)
    loading_dock(h, W[3], s.b, 1.24, .54, .18)
    wall_lantern(h, W[3], s.b - .74, .88)
    wall_lantern(h, W[3], s.b + .74, .88)
    front_hoist_loft(s, U[3])

    for u in (s.b - .46, s.b + .46):
        pane(h, Side(W[1].at(0, 0, .03).to_2d(), W[1].d.to_2d(), W[1].L, W[1].z), u, .42, .34, .36)
        pane(h, Side(U[1].at(0, 0, .03).to_2d(), U[1].d.to_2d(), U[1].L, U[1].z), u + .05, .26, .34, .38)
    h.block((s.a + .22, 0.0, -.06), (.34, .62, .36), 'plank', 0, .86)
    h.block((s.a + .22, 0.0, .30), (.36, .64, .06), 'timber', 0, .92)
    for dy in (-.22, .22):
        h.block((s.a + .22, dy, .0), (.365, .045, .36), 'iron', 0, .82)

    ws_r = Side(U[0].at(0, 0, .03).to_2d(), U[0].d.to_2d(), U[0].L, U[0].z)
    for u in (.66, 1.78):
        pane(h, ws_r, u, .28, .34, .38)
    ws_l = Side(U[2].at(0, 0, .03).to_2d(), U[2].d.to_2d(), U[2].L, U[2].z)
    for u in (.98, 1.84):
        pane(h, ws_l, u, .28, .34, .38)

    side_lean(s, 0, .04, .96, 1.16, 1.38, .94)
    side_lean(s, 2, .16, .96, 1.16, 1.38, .94)
    fill_lean_tos_and_dock(s)

    slim_stack(s, 2, .12, .16)
    shed_dormer(s, -1, .72, .62, .44)

    s.finish(0.0, 1.55, 90)


def cargo_wagon(x, y, turn):
    """เกวียนไม้สี่ล้อบรรทุกลังสินค้าและกระสอบ คานลากยื่นทาง +x"""
    h = pale(House('cargo_wagon'))
    for u in (-.40, .38):
        for e in (-.42, .42):
            wheel(h, u, e, .24, 8, .030)
        h.bar((u, -.43, .24), (u, .43, .24), .036, 'timber', .80, 7)
    tray(h, -.68, .62, .68, .36, .26, 2)
    crate(h, -.36, -.08, .40, .34, .06)
    crate(h, .06, .08, .40, .32, -.12)
    crate(h, -.16, .02, .74, .26, .18)
    sack_at(h, .38, -.12, .40, .14, 'sand')
    sack_at(h, .36, .13, .40, .13, 'sand')
    sack_at(h, -.38, .17, .40, .13, 'sand')
    for e in (-.19, .19):
        h.bar((.58, e, .36), (1.42, e * .9, .03), .026, 'plank', .94, 6)
    put(h, x, y, turn)


def balance_scale(x, y, turn):
    """ตราชั่งสินค้าแขวนขนาดใหญ่หน้าซ้ายโกดัง โครงไม้ ถาดไม้ขอบเหล็กโทนหม่น"""
    h = pale(House('balance_scale'))
    h.soft = True
    h.block((0, 0, -.12), (.54, .34, .20), 'timber', 0, .82)
    h.block((0, 0, -.05), (.11, .11, 1.46), 'timber', 0, .88)
    h.soft = False
    for sx in (-1, 1):
        h.bar((sx * .24, 0, .06), (sx * .04, 0, .42), .026, 'timber', .86, 5)
    for sy in (-1, 1):
        h.bar((0, sy * .15, .06), (0, sy * .04, .34), .024, 'timber', .86, 5)
    h.block((0, 0, 1.38), (.16, .14, .06), 'iron', 0, .82)
    h.bar((-.44, 0, 1.32), (.44, 0, 1.39), .028, 'timber', .94, 6)
    h.bar((-.46, 0, 1.32), (.46, 0, 1.39), .016, 'iron', .86, 5)
    for sx, pz, has_sack in ((-.42, .62, True), (.42, .72, False)):
        top = Vector((sx, 0, 1.32 if sx < 0 else 1.39))
        for k in range(3):
            a = TAU * k / 3
            edge = Vector((sx + .17 * math.cos(a), .17 * math.sin(a), pz + .02))
            h.limb([top, edge], [.007, .007], 'iron', 4, .82)
        h.limb([(sx, 0, pz - .02), (sx, 0, pz + .025)], [.15, .185], 'iron', 12, .86)
        disc(h, sx, 0, pz + .026, .18, 'plank', .96, 12)
        if has_sack:
            sack_at(h, sx, 0, pz + .026, .10, 'sand')
        else:
            h.limb([(sx - .04, 0, pz + .026), (sx - .04, 0, pz + .12)], [.048, .038], 'iron', 8, .78)
            disc(h, sx - .04, 0, pz + .121, .038, 'iron', .82, 8)
            h.limb([(sx + .06, .03, pz + .026), (sx + .06, .03, pz + .09)], [.035, .028], 'iron', 8, .80)
            disc(h, sx + .06, .03, pz + .091, .028, 'iron', .84, 8)
    put(h, x, y, turn)


def clerk_desk(x, y, turn):
    """โต๊ะลงบัญชีของเสมียนโกดัง พร้อมสมุดบัญชี ขวดหมึก และเก้าอี้ไม้เตี้ย"""
    h = pale(House('clerk_desk'))
    for v in (-.10, .10):
        h.block((0, v, .42), (.72, .19, .05), 'plank', 0, dabs.R.uniform(.90, 1.02))
    for u in (-.28, .28):
        for v in (-.13, .13):
            h.block((u, v, -.10), (.055, .055, .52), 'timber', 0, .86)
        h.bar((u, -.13, .15), (u, .13, .15), .018, 'timber', .84, 5)
    h.bar((-.28, .10, .15), (.28, .10, .15), .018, 'timber', .84, 5)
    h.block((-.08, -.02, .47), (.24, .18, .022), 'timber', .12, .76)
    h.block((-.08, -.02, .49), (.21, .16, .016), 'sand', .12, 1.04)
    h.limb([(.16, .04, .47), (.16, .04, .54)], [.032, .024], 'iron', 8, .76)
    disc(h, .16, .04, .541, .024, 'iron', .80, 8)
    h.block((.24, -.06, .47), (.11, .10, .08), 'plank', -.2, .92)
    h.block((-.04, -.34, .24), (.26, .22, .04), 'plank', .08, .92)
    for u in (-.13, .05):
        for v in (-.41, -.27):
            h.block((u, v, -.08), (.04, .04, .32), 'timber', 0, .84)
    put(h, x, y, turn)


def warehouse_handcart(x, y, turn):
    """รถเข็นสองล้อบรรทุกกระสอบ คานลากยื่นทาง +x"""
    h = pale(House('handcart'))
    for e in (-.27, .27):
        wheel(h, 0, e, .20, 6, .022)
    h.bar((0, -.28, .20), (0, .28, .20), .026, 'timber', .80, 6)
    tray(h, -.30, .32, .40, .25, .20)
    sack_at(h, -.08, -.03, .29, .12, 'sand')
    sack_at(h, .12, .05, .29, .11, 'sand')
    for e in (-.16, .16):
        h.bar((.28, e, .27), (.84, e * 1.08, .05), .022, 'plank', .96, 6)
    put(h, x, y, turn)


def trough_rail(x, y, turn):
    """รางน้ำไม้ขอบเหล็กและราวผูกม้า (ไม่มีม้า) เห็นผิวน้ำสีฟ้าอมเขียวชัดเจน"""
    h = House('trough_rail')
    for u in (-.48, .48):
        h.limb([(u, .18, -.20), (u, .18, .76), (u, .18, .80)], [.044, .038, .020], 'timber', 7, .88)
    h.bar((-.58, .18, .72), (.58, .18, .72), .034, 'plank', .94, 6)
    for u in (-.48, .48):
        h.bar((u, .18, .46), (u + (.18 if u < 0 else -.18), .18, .70), .020, 'timber', .86, 5)
    h.block((0, -.06, -.08), (.90, .36, .14), 'timber', 0, .78)
    for v in (-.22, .10):
        h.block((0, v, .05), (.92, .055, .26), 'plank', 0, .92)
    for u in (-.43, .43):
        h.block((u, -.06, .05), (.055, .36, .26), 'plank', 0, .86)
    for z in (.10, .24):
        for v in (-.252, .132):
            h.block((0, v, z), (.94, .018, .024), 'iron', 0, .80)
        for u in (-.462, .462):
            h.block((u, -.06, z), (.018, .39, .024), 'iron', 0, .80)
    h.quad([Vector((-.40, -.19, .265)), Vector((.40, -.19, .265)), Vector((.40, .07, .265)), Vector((-.40, .07, .265))], 'shutter', 1.15, Z, .5)
    put(h, x, y, turn)


def goods_cluster(name, x, y, turn, kind):
    """กลุ่มถังไม้ ลัง และกระสอบสำหรับวางชิดเพิงข้างและมุมหลัง"""
    h = pale(House(name))
    if kind == 'side_crates':
        crate(h, -.18, .0, 0, .38, .05)
        crate(h, .22, .06, 0, .34, -.12)
        crate(h, -.04, .02, .38, .28, .22)
        sack_at(h, .18, -.26, 0, .14, 'sand')
    elif kind == 'side_right':
        crate(h, -.14, -.12, 0, .34, .10)
        h.barrel(.22, .08, .15, .40)
        sack_at(h, -.16, .22, 0, .15, 'sand')
        sack_at(h, .14, -.26, 0, .13, 'sand')
    elif kind == 'back_left':
        crate(h, -.26, .10, 0, .36, .08)
        h.barrel(.14, .14, .17, .44)
        h.barrel(.18, -.22, .16, .42)
        h.barrel(-.16, -.24, .15, .40)
        sack_at(h, -.24, .10, .36, .13, 'sand')
    else:  # back_right
        crate(h, .18, .08, 0, .36, -.10)
        sack_at(h, -.20, .08, 0, .16, 'sand')
        sack_at(h, -.04, -.18, 0, .15, 'sand')
        sack_at(h, -.14, -.04, .26, .14, 'sand')
        h.barrel(.28, -.24, .16, .42)
    put(h, x, y, turn)


def warehouse_gateway(x, y):
    """ซุ้มประตูโกดัง เสาไม้บนแท่นหิน ป้ายไม้แกะสลักสูงพ้นหัวคน และโคมไฟแขวนอุ่นคู่"""
    h = House('gate')
    for e in (-1, 1):
        pier(h, e * .84, 0, .26, .58)
        pier(h, e * 1.14, 0, .24, .66)
        h.soft = True
        h.block((e * .84, 0, .58), (.14, .14, 1.24), 'timber', 0, .90)
        h.soft = False
        h.bar((e * .82, 0, 1.38), (e * .48, 0, 1.76), .038, 'timber', .92, 6)
        h.bar((e * .88, 0, 1.62), (e * 1.22, 0, 1.62), .024, 'iron', .82, 5)
        lx = e * 1.16
        h.limb([(lx, 0, 1.62), (lx, 0, 1.52)], [.009, .009], 'iron', 5, .80)
        h.block((lx, 0, 1.49), (.13, .13, .03), 'iron', 0, .82)
        h.block((lx, 0, 1.35), (.095, .095, .14), 'gold', 0, 1.12)
        h.block((lx, 0, 1.32), (.13, .13, .025), 'iron', 0, .82)
        for a in (-1, 1):
            for b in (-1, 1):
                h.bar((lx + a * .05, b * .05, 1.33), (lx + a * .05, b * .05, 1.50), .008, 'iron', .82, 4)
    h.soft = True
    h.block((0, 0, 1.76), (2.10, .16, .16), 'timber', 0, .94)
    h.soft = False
    for sx in (-.30, .30):
        h.limb([(sx, 0, 1.76), (sx, 0, 1.68)], [.010, .010], 'iron', 5, .82)
    h.block((0, 0, 1.46), (.84, .055, .24), 'plank', 0, .98)
    h.block((0, 0, 1.44), (.88, .07, .035), 'timber', 0, .86)
    h.block((0, 0, 1.68), (.88, .07, .035), 'timber', 0, .86)
    for dy in (-.035, .035):
        h.block((-.18, dy, 1.51), (.14, .018, .12), 'timber', 0, .82)
        h.block((.02, dy, 1.50), (.12, .018, .14), 'dark', 0, .84)
        h.block((.20, dy, 1.52), (.11, .018, .10), 'timber', 0, .88)
    put(h, x, y)


def plot():
    dabs.start(202)
    homestead.FOOT = 0
    # 1. อาคารหลัก + เพิงข้าง + กองสินค้าใต้เพิงและข้างชานไม้
    warehouse()

    # 2. ของชิ้นใหญ่ในลาน
    cargo_wagon(2.22, -1.12, -132)
    balance_scale(-2.58, -1.32, 22)
    warehouse_handcart(-2.45, -2.72, 22)
    trough_rail(2.50, -2.92, 6)
    warehouse_gateway(0.0, -3.62)

    # 3. ของเล็กเล่าเรื่อง หน้าซ้าย ข้างขวา และด้านหลัง
    clerk_desk(-1.68, -1.56, -12)
    goods_cluster('side_crates', -3.04, .20, 6, 'side_crates')
    goods_cluster('side_goods_right', 2.98, .68, -14, 'side_right')
    goods_cluster('back_left', -2.74, 2.95, 14, 'back_left')
    goods_cluster('back_right', 2.74, 2.95, -18, 'back_right')

    # 4. พุ่มไม้สองพุ่มชิดเสาหินมุมหลัง รั้วรอบแปลงแบ่งช่วงลงกลางเสาหินพอดี แผ่นหินปูทางเดิน และเศษไม้/ฟางบางๆ
    bush('bush_a', -3.28, 3.24, .22)
    bush('bush_b', 3.28, 3.24, .19)

    f = EDGE
    fence('fence_left', [(-1.26, -f + .02), (-f, -f + .02), (-f, 0.0), (-f, f)])
    fence('fence_back', [(-f, f), (-1.20, f), (1.20, f), (f, f)])
    fence('fence_right', [(f, f), (f, 0.0), (f, -f + .02), (1.26, -f + .02)])
    corners([(-f, -f + .02), (f, -f + .02), (-f, f), (f, f),
             (-f, 0.0), (f, 0.0), (-1.20, f), (1.20, f)])

    paving([(0.0, -2.95, .85, 16), (0.0, -1.65, 1.05, 22), (0.0, -.58, .72, 14),
            (-1.20, -1.45, .55, 7), (1.15, -1.55, .55, 7)])
    litter([(0.0, -.45, .65, 14), (-1.55, .30, .55, 12), (1.55, .30, .55, 12)])


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    plot()
    target = os.path.abspath(args[0])
    os.makedirs(os.path.dirname(target), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=target, export_materials='NONE')
