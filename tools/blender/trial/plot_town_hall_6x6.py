"""แปลง 6x6 ช่อง: อาคารที่ว่าการเมือง — ศาลากลางกระโจมไม้แปดเหลี่ยม (Octagonal Timber-and-Tent Town Hall 6x6)
รันจากโฟลเดอร์โปรเจค:
  python tools/blender/trial/plot_town_hall_6x6.py assets/incoming/plots/town_hall_6x6.glb
หรือผ่าน Blender CLI:
  blender --background --python tools/blender/trial/plot_town_hall_6x6.py -- assets/incoming/plots/town_hall_6x6.glb
ถ่ายภาพตรวจ:
  godot --path . --script res://tools/shots/plot.gd -- assets/incoming/plots/town_hall_6x6.glb 6 9e4738 ../plot-shots/town_hall_6x6

อ่านจากภาพ (แบบจำลอง 4 ด้าน - ศาลากลางกระโจมไม้แปดเหลี่ยม ทางเข้า 4 ทิศ 6x6 ช่อง)
ก้อนใหญ่ 3 ก้อน:
  1. ฐานไม้แปดเหลี่ยมยกพื้นบนฐานหินพร้อมซุ้มประตูจั่วไม้ 4 ทิศ (เหนือ ใต้ ออก ตก) มีบันได 3 ขั้น โคมอุ่นคู่ และตราโล่ประจำเมือง ด้านทแยง 4 ด้านเป็นระเบียงเปิดมีราวไม้เห็นโต๊ะประชุมและเก้าอี้ด้านใน
  2. หลังคากระโจมผ้าใบสีครีมอุ่นทรงแปดเหลี่ยมโค้งเว้า มีสันไม้ 8 แนว คาดแถบตกแต่งสีแดงดินเผาหม่น (`9e4738`) ทั้งขอบบนรอบหอระฆังและชายระบายล่าง
  3. หอระฆังไม้แปดเหลี่ยมเปิดโล่งบนยอดหลังคา ภายในแขวนระฆังทองขนาดใหญ่ ปิดยอดด้วยหลังคากรวยไม้แผ่นแปดเหลี่ยมและหมุดยอดทองสั้น (แทนธงตามกติกาเจ้าของ)
จุดเด่นจากไกล:
  - ทรงกระโจมแปดเหลี่ยมโค้งเว้าขนาดใหญ่กลางแปลง 6x6 โดดเด่นไม่ซ้ำอาคารอื่นในเมือง
  - หอระฆังไม้สูงบนยอดเห็นระฆังทองชัดจากทุกด้าน พร้อมทางเข้า 4 ทิศสมมาตรเชื่อมถนนรอบด้าน
  - ต้นไม้ร่มเงาพู่กันมุมหลังขวาและเสาโคมไฟคู่สี่มุมลาน
ของเล่าเรื่อง (7 อย่าง):
  1. ระฆังทองขนาดใหญ่แขวนกลางหอระฆังไม้เปิดโล่งบนยอดศาลา
  2. โต๊ะประชุมไม้ ม้วนเอกสาร และม้านั่งภายในโถงกระโจมแปดเหลี่ยม
  3. ป้ายประกาศหมู่บ้านมีหลังคาไม้มุมหน้าซ้าย
  4. รถเข็นเสบียงไม้และกลุ่มถังไม้-กระสอบมุมหน้าขวา
  5. ต้นไม้ร่มเงาพู่กันและรางน้ำไม้+ราวผูกม้า (ไม่มีม้า) มุมหลังขวา
  6. กองลังไม้และถังเสบียงมุมหลังซ้าย
  7. เสาโคมไฟเหล็กคู่ 4 ต้น ม้านั่งพักรอบศาลา และลานแผ่นหินปูเชื่อมทางเข้าทั้ง 4 ทิศ

สิ่งที่ตัดออก/ปรับจากภาพอ้างอิงตามกติกาเจ้าของ:
  - ตัดแท่นขอบแปลงหมายเลข 1–6 และพื้นดิน/หญ้าออก (เกมวาดพื้นเอง)
  - ห้ามใส่ธงและผ้าแขวนทุกชนิด (docs/ART_STYLE.md): เปลี่ยนธงบนยอดหลังคาเป็นหมุดยอดทองสั้น, เปลี่ยนธงแขวนข้างหอระฆังเป็นโคมอุ่นแขวนคู่, และเปลี่ยนธงตั้งมุมขวาเป็นเสาโคมไฟเหล็ก
  - เปิดลานรอบนอกโล่งไม่มีรั้ว/กำแพงล้อมรอบ เพื่อให้ทางเข้าทั้ง 4 ทิศเชื่อมต่อถนนในเมืองได้อิสระ

ผัง มองจากบน (+y หลัง, -y หน้าและประตู, แปลง 6x6 คือ -6 ถึง 6)
  (-5.64, 5.64)-------------[ทางเข้าเหนือ (0, +5.0)]-------------(5.64, 5.64)
     กองลังเสบียง(-4.35,4.25)        บันไดเหนือ            ต้นไม้ใหญ่(4.45,4.45)
     เสาโคม(-4.45,2.45)      [  ศาลากลางกระโจมแปดเหลี่ยม  ] รางน้ำ(4.55,2.30)
  [ทางเข้าตก (-5.0,0)] บันไดตก    (0, 0) รัศมี ~3.85   บันไดออก [ทางเข้าออก (+5.0,0)]
     เสาโคม(-4.45,-2.45)     [   หอระฆัง+ระฆังทองยอดกลาง  ] เสาโคม(4.45,-2.45)
     ป้ายประกาศ(-4.40,-4.30)         บันไดใต้             รถเข็น(4.45,-4.30)
  (-5.64,-5.64)-------------[ทางเข้าใต้ (0, -5.0)]--------------(5.64,-5.64)
"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from works_level2 import *

CELLS = 6
EDGE = CELLS - .36  # 5.64


def _oct_pt(r, idx, z=0.0):
    """จุดมุมแปดเหลี่ยมที่รัศมี r มุม 22.5 + 45*idx องศา (ด้านคี่ 1,3,5,7 หันตรงทิศ N,W,S,E)"""
    a = math.radians(22.5 + 45.0 * idx)
    return Vector((r * math.cos(a), r * math.sin(a), z))


def _quad_out(h, p0, p1, p2, p3, color, light, out_dir, rnd=.5):
    """สร้างสี่เหลี่ยมโดยตรวจลำดับจุดให้หันหน้าออกตาม out_dir เสมอ"""
    n = (p1 - p0).cross(p2 - p0)
    if n.length > 1e-6 and n.dot(out_dir) < 0:
        p0, p1, p2, p3 = p3, p2, p1, p0
        n = -n
    n = n.normalized() if n.length > 1e-6 else out_dir.normalized()
    h.face([p0, p1, p2, p3], color, light, n, rnd)


def town_hall_pavilion():
    """ตัวอาคารหลัก: ศาลากลางกระโจมไม้แปดเหลี่ยม ฐานหิน บันไดและซุ้ม 4 ทิศ หลังคาผ้าใบโค้งเว้า หอระฆัง และหมุดยอดทอง"""
    h, R = pale(House('town_hall_pavilion')), dabs.R
    r_base = 3.25      # รัศมีขอบฐานแปดเหลี่ยม (เว้นพื้นที่มุมลานกว้างสวยตามภาพอ้างอิง)
    r_post = 3.08      # รัศมีแนวเสาไม้ 8 ต้น
    deck_z = .46       # ความสูงพื้นไม้ยกพื้น
    eave_z = 2.18      # ความสูงชายคากระโจม
    collar_r = 1.32    # รัศมีคอหอระฆัง
    collar_z = 4.28    # ความสูงยอดผ้าใบกระโจม

    # 1. ฐานหินแปดเหลี่ยมจมดิน (-.38 ถึง deck_z) + พื้นไม้ยกพื้น
    v_top = [_oct_pt(r_base, i, deck_z) for i in range(8)]
    v_bot = [_oct_pt(r_base + .08, i, -.38) for i in range(8)]
    for i in range(8):
        p0, p1 = v_bot[i], v_bot[(i + 1) % 8]
        p2, p3 = v_top[(i + 1) % 8], v_top[i]
        out = ((p0 + p1) * .5).to_2d().normalized()
        out3 = Vector((out.x, out.y, 0))
        _quad_out(h, p0, p1, p2, p3, 'stone', [.58, .58, .92, .92], out3, .42)
        for row_z in (.04, .23):
            for k in range(4):
                u0, u1 = (k + .04) / 4, (k + .96) / 4
                q0 = _oct_pt(r_base + .04, i, row_z).lerp(_oct_pt(r_base + .04, (i + 1) % 8, row_z), u0)
                q1 = _oct_pt(r_base + .04, i, row_z).lerp(_oct_pt(r_base + .04, (i + 1) % 8, row_z), u1)
                mid = (q0 + q1) * .5
                ang = math.atan2((q1 - q0).y, (q1 - q0).x)
                h.block((mid.x, mid.y, row_z), ((q1 - q0).length, .13, .17), 'stone', ang, R.uniform(.82, 1.04))
    for i in range(8):
        p0, p1 = _oct_pt(r_base + .04, i, deck_z), _oct_pt(r_base + .04, (i + 1) % 8, deck_z)
        h.face([Vector((0, 0, deck_z)), p0, p1], 'plank', R.uniform(.84, .96), Z, .5)
    # โต๊ะประชุมกลางโถง + โคมแชนเดอเลียร์อุ่นกลางโถง + เสาในโถง 4 ต้น (วางใต้คอหอระฆัง r=1.12 ไม่ทะลุหลังคา!)
    disc(h, 0, 0, deck_z + .48, .98, 'plank', .92, 8)
    h.limb([(0, 0, deck_z), (0, 0, deck_z + .46)], [.36, .28], 'timber', 8, .80)
    # โคมกลางโถงแขวนเหนือโต๊ะประชุม
    h.bar((0, 0, deck_z + 1.55), (0, 0, collar_z - .20), .020, 'iron', .78, 5)
    h.block((0, 0, deck_z + 1.40), (.24, .24, .24), 'gold', math.pi / 4, 1.15)
    h.block((0, 0, deck_z + 1.64), (.30, .30, .04), 'iron', math.pi / 4, .80)
    for ang_d in (45, 135, 225, 315):
        a = math.radians(ang_d)
        px, py = 1.12 * math.cos(a), 1.12 * math.sin(a)
        h.block((px, py, deck_z), (.15, .15, collar_z - deck_z - .08), 'timber', 0, .80)
        tx, ty = 2.32 * math.cos(a), 2.32 * math.sin(a)
        h.block((tx, ty, deck_z + .34), (.82, .34, .05), 'plank', a + math.pi / 2, .92)
        h.block((tx, ty, deck_z), (.68, .28, .34), 'timber', a + math.pi / 2, .82)
        h.block((tx, ty, deck_z + .40), (.22, .16, .03), 'sand', a + .4, 1.02)

    # 2. เสาไม้หลัก 8 มุม + คานวงแหวนบน + ราวกันตกด้านทแยง + ซุ้มประตูและบันได 4 ทิศ
    for i in range(8):
        pv = _oct_pt(r_post, i, 0)
        h.block((pv.x, pv.y, -.28), (.20, .20, .28 + eave_z + .06), 'timber', math.radians(22.5 + 45 * i), .84)
        pn = _oct_pt(r_post, (i + 1) % 8, 0)
        mid_e = (pv + pn) * .5
        h.bar((pv.x, pv.y, eave_z - .02), (pn.x, pn.y, eave_z - .02), .078, 'timber', .86, 6)
        h.bar((pv.x, pv.y, eave_z - .38), (pv.lerp(pn, .22).x, pv.lerp(pn, .22).y, eave_z - .04), .042, 'timber', .88, 5)
        h.bar((pn.x, pn.y, eave_z - .38), (pn.lerp(pv, .22).x, pn.lerp(pv, .22).y, eave_z - .04), .042, 'timber', .88, 5)

        if i % 2 == 0:
            edge_dir = (pn - pv)
            edge_len = edge_dir.length
            ang = math.atan2(edge_dir.y, edge_dir.x)
            h.block((mid_e.x, mid_e.y, deck_z), (edge_len - .16, .11, .50), 'plank', ang, .88)
            h.bar((pv.x, pv.y, deck_z + .56), (pn.x, pn.y, deck_z + .56), .042, 'timber', .92, 5)
            h.bar((pv.x, pv.y, deck_z + .82), (pn.x, pn.y, deck_z + .82), .040, 'timber', .92, 5)
            for k in range(4):
                t = (k + 1) / 5
                q = pv.lerp(pn, t)
                h.bar((q.x, q.y, deck_z + .50), (q.x, q.y, deck_z + .82), .022, 'plank', .90, 4)
            # ม้านั่งพักไม้ชิดฐานหินด้านทแยงทั้ง 3 ด้าน และกลุ่มถังเสบียงชิดด้านหน้าขวา (i == 6) ตามภาพ FRONT/RIGHT VIEW
            out_d = mid_e.to_2d().normalized()
            out3_d = Vector((out_d.x, out_d.y, 0))
            side_d = Vector((-out_d.y, out_d.x, 0))
            if i == 6:
                bc = out3_d * (r_base + .18)
                h.barrel(bc.x - side_d.x * .26, bc.y - side_d.y * .26, .16, .42)
                h.barrel(bc.x + side_d.x * .16, bc.y + side_d.y * .16, .15, .38)
                h.barrel(bc.x + out3_d.x * .22, bc.y + out3_d.y * .22, .14, .34)
            else:
                bc = out3_d * (r_base + .14)
                h.block((bc.x, bc.y, .24), (1.02, .26, .045), 'plank', ang, .94)
                for su in (-.38, .38):
                    lp = bc + side_d * su
                    h.block((lp.x, lp.y, -.08), (.07, .22, .32), 'timber', ang, .84)
        else:
            out = mid_e.to_2d().normalized()
            side = Vector((-out.y, out.x, 0))
            out3 = Vector((out.x, out.y, 0))
            ang = math.atan2(side.y, side.x)
            gw = .86
            porch_r = mid_e.length + .34
            c_porch = out3 * porch_r
            peak_z = eave_z + .54
            for sgn in (-1, 1):
                gp = c_porch + side * (sgn * gw)
                h.block((gp.x, gp.y, -.26), (.15, .15, .26 + eave_z + .02), 'timber', ang, .86)
                lp = gp + out3 * .13 + Z * 1.38
                h.block((lp.x, lp.y, lp.z - .055), (.105, .105, .15), 'gold', 0, 1.15)
                h.block((lp.x, lp.y, lp.z + .095), (.14, .14, .028), 'iron', 0, .80)
                h.bar((gp.x, gp.y, eave_z - .04), (c_porch.x, c_porch.y, peak_z), .062, 'timber', .88, 6)
                # ฝังหลังคาจั่วซุ้มประตูลึกเข้าในหลังคากระโจม (1.10 หน่วย) ให้แนบเนียนไม่โผล่เป็นเหลี่ยมด้านหลัง
                in_p = gp - out3 * 1.05
                in_top = c_porch - out3 * 1.05 + Z * (peak_z + .04)
                p_eave_o = gp + side * (sgn * .14) + out3 * .10 + Z * (eave_z - .06)
                p_eave_i = in_p + side * (sgn * .14) + Z * (eave_z - .06)
                p_top_o = c_porch + out3 * .10 + Z * (peak_z + .04)
                n_s = (side * sgn * .58 + Z * .86).normalized()
                _quad_out(h, p_eave_o, p_top_o, in_top, p_eave_i, 'sand', .98, n_s, .5)
                _quad_out(h, p_eave_o - n_s * .03, p_eave_i - n_s * .03, in_top - n_s * .03, p_top_o - n_s * .03, 'sand', .62, -n_s, .5)
                h.face([gp - side * (sgn * .04) + Z * (eave_z - .10),
                        gp - side * (sgn * .42) + Z * (eave_z - .10),
                        gp - side * (sgn * .12) + Z * (deck_z + .05),
                        gp - side * (sgn * .04) + Z * (deck_z + .05)], 'sand', .94, out3, .5)
            # สันไม้บนยอดจั่วซุ้มประตู (จบพอดีแนวโค้งผ้าใบไม่โผล่ทะลุ)
            h.bar(c_porch + out3 * .12 + Z * (peak_z + .045), c_porch - out3 * .40 + Z * (peak_z + .045), .038, 'timber', .88, 5)
            h.bar((c_porch - side * gw + Z * (eave_z - .08)), (c_porch + side * gw + Z * (eave_z - .08)), .055, 'timber', .86, 5)
            sh = c_porch + out3 * .08 + Z * (eave_z + .16)
            h.block((sh.x, sh.y, sh.z - .12), (.32, .06, .32), 'roof', ang, .96)
            h.block((sh.x + out3.x * .032, sh.y + out3.y * .032, sh.z - .07), (.14, .04, .16), 'gold', ang, 1.14)
            h.solid(sh + out3 * .055 + Z * .01, .045, 'gold')
            for st in range(3):
                step_r = porch_r + .12 + st * .23
                step_z = deck_z - (st + 1) * (deck_z / 3.0)
                sc = out3 * step_r
                h.block((sc.x, sc.y, -.14 if st == 2 else step_z - .12), (gw * 1.88, .25, .16 + step_z if st == 2 else .17),
                        'stone' if st == 2 else R.choice(['plank', 'timber', 'plank']), ang, R.uniform(.88, 1.00))
            for sgn in (-1, 1):
                ba = c_porch + side * (sgn * (gw - .04)) + Z * (deck_z + .32)
                bb = c_porch + out3 * .72 + side * (sgn * (gw - .04)) + Z * .26
                h.bar(ba, bb, .040, 'timber', .86, 5)
                h.block((bb.x, bb.y, -.16), (.10, .10, .44), 'timber', ang, .84)

    # 3. หลังคากระโจมผ้าใบแปดเหลี่ยมโค้งเว้า (6 ชั้น) + แถบตกแต่งสีแดงดินเผา + สันไม้ 8 แนว
    segs = 6
    def tent_ring(t):
        r = 3.55 * (1 - t) + collar_r * t - .34 * math.sin(math.pi * t)
        z = eave_z - .06 + (collar_z - (eave_z - .06)) * (t ** 1.45)
        return r, z

    rings = [tent_ring(s / segs) for s in range(segs + 1)]
    for i in range(8):
        for s in range(segs):
            r0, z0 = rings[s]
            r1, z1 = rings[s + 1]
            p0, p1 = _oct_pt(r0, i, z0), _oct_pt(r0, (i + 1) % 8, z0)
            p2, p3 = _oct_pt(r1, (i + 1) % 8, z1), _oct_pt(r1, i, z1)
            mid_xy = ((p0 + p1) * .5).to_2d().normalized()
            dr, dz = r0 - r1, z1 - z0
            out_n = Vector((mid_xy.x * dz, mid_xy.y * dz, dr)).normalized()
            col = 'roof' if s == segs - 1 else 'sand'
            lit = .94 if s == segs - 1 else (.92 + .12 * (s / segs))
            _quad_out(h, p0, p1, p2, p3, col, lit, out_n, .5)
            _quad_out(h, p0 - out_n * .045, p3 - out_n * .045, p2 - out_n * .045, p1 - out_n * .045,
                      'timber' if s == segs - 1 else 'sand', .56, -out_n, .5)
            h.bar(p0 + out_n * .02, p3 + out_n * .02, .048, 'timber', .86, 5)
            # ขอบไม้และชายหยักสามเหลี่ยมสีแดงดินเผาใต้แถบแดงคอหอระฆัง (ตามภาพทั้ง 4 ด้าน)
            if s == segs - 1:
                h.bar(p0 + out_n * .03, p1 + out_n * .03, .028, 'timber', .88, 5)
                p0_dn, p1_dn = _oct_pt(rings[s - 1][0], i, rings[s - 1][1]), _oct_pt(rings[s - 1][0], (i + 1) % 8, rings[s - 1][1])
                for sc in range(3):
                    u0, um, u1 = sc / 3, (sc + .5) / 3, (sc + 1) / 3
                    qa, qb = p0.lerp(p1, u0) + out_n * .022, p0.lerp(p1, u1) + out_n * .022
                    qt = p0.lerp(p1, um).lerp(p0_dn.lerp(p1_dn, um), .34) + out_n * .022
                    h.face([qa, qt, qb], 'roof', .92, out_n, .5)
        r0, z0 = rings[0]
        p0, p1 = _oct_pt(r0, i, z0), _oct_pt(r0, (i + 1) % 8, z0)
        # หัวหมุดไม้ประดับปลายสันกระโจมทั้ง 8 มุม
        h.solid(p0 + Z * .02, .075, 'timber')
        mid_xy = ((p0 + p1) * .5).to_2d().normalized()
        out3 = Vector((mid_xy.x, mid_xy.y, -.1)).normalized()
        _quad_out(h, p0 - Z * .16, p1 - Z * .16, p1, p0, 'roof', .90, out3, .5)
        _quad_out(h, p0 - out3 * .02 - Z * .16, p0 - out3 * .02, p1 - out3 * .02, p1 - out3 * .02 - Z * .16, 'roof', .58, -out3, .5)

    # 4. หอระฆังไม้แปดเหลี่ยมเปิดโล่งบนยอดหลังคา + ค้ำยันมุมโค้ง + ระฆังทองใหญ่ + โคมอุ่นแขวนคู่
    bf_r = 1.24
    bf_z0, bf_z1 = collar_z - .05, collar_z + 1.32
    disc(h, 0, 0, bf_z0 + .06, bf_r + .08, 'timber', .80, 8)
    for i in range(8):
        pv, pn = _oct_pt(bf_r, i, bf_z0), _oct_pt(bf_r, (i + 1) % 8, bf_z0)
        mid = (pv + pn) * .5
        ang = math.atan2((pn - pv).y, (pn - pv).x)
        h.block((pv.x, pv.y, bf_z0), (.11, .11, bf_z1 - bf_z0), 'timber', math.radians(22.5 + 45 * i), .86)
        h.block((mid.x, mid.y, bf_z0), ((pn - pv).length, .07, .24), 'plank', ang, .88)
        h.bar((pv.x, pv.y, bf_z0 + .26), (pn.x, pn.y, bf_z0 + .26), .028, 'timber', .92, 5)
        h.bar((pv.x, pv.y, bf_z1 - .04), (pn.x, pn.y, bf_z1 - .04), .042, 'timber', .88, 5)
        # ค้ำยันทแยงมุมบนรับซุ้มหอระฆังทั้ง 8 ช่อง
        h.bar((pv.x, pv.y, bf_z1 - .28), (pv.lerp(pn, .28).x, pv.lerp(pn, .28).y, bf_z1 - .05), .024, 'timber', .88, 4)
        h.bar((pn.x, pn.y, bf_z1 - .28), (pn.lerp(pv, .28).x, pn.lerp(pv, .28).y, bf_z1 - .05), .024, 'timber', .88, 4)
    # ระฆังทองขนาดใหญ่แขวนต่ำลงมาให้มองเห็นเด่นชัดจากมุมกล้องเกม
    h.bar((-bf_r * .85, 0, bf_z1 - .22), (bf_r * .85, 0, bf_z1 - .22), .055, 'timber', .82, 5)
    h.limb([(0, 0, bf_z1 - .22), (0, 0, bf_z0 + .92), (0, 0, bf_z0 + .64), (0, 0, bf_z0 + .34)],
           [.07, .24, .38, .54], 'gold', 10, 1.12)
    disc(h, 0, 0, bf_z0 + .34, .54, 'gold', .86, 10)
    h.solid((0, 0, bf_z0 + .26), .11, 'gold')
    # แขนไม้และโคมอุ่นแขวนคู่สองข้างหอระฆัง (แทนธงแขวนตาม ART_STYLE.md)
    for sgn in (-1, 1):
        hx = sgn * (bf_r + .44)
        h.bar((sgn * (bf_r - .05), 0, bf_z1 - .14), (hx, 0, bf_z1 - .14), .030, 'timber', .86, 5)
        h.bar((hx, 0, bf_z1 - .14), (hx, 0, bf_z1 - .38), .015, 'iron', .80, 4)
        h.block((hx, 0, bf_z1 - .52), (.14, .14, .19), 'gold', 0, 1.15)
        h.block((hx, 0, bf_z1 - .33), (.18, .18, .034), 'iron', 0, .80)

    # 5. หลังคากรวยไม้เกร็ดซ้อน 6 แถวแปดเหลี่ยมบนหอระฆัง + หมุดยอดทองสั้น (แทนธงตาม ART_STYLE.md)
    spire_r, spire_z0, spire_z1 = bf_r + .36, bf_z1 - .06, bf_z1 + 1.16
    apex = Vector((0, 0, spire_z1))
    for i in range(8):
        p0, p1 = _oct_pt(spire_r, i, spire_z0), _oct_pt(spire_r, (i + 1) % 8, spire_z0)
        mid_xy = ((p0 + p1) * .5).to_2d().normalized()
        n_sp = Vector((mid_xy.x * 1.22, mid_xy.y * 1.22, spire_r)).normalized()
        # ชั้นรองพื้นใต้หลังคากรวย
        h.face([p0, p1, apex], 'timber', .56, n_sp, .5)
        h.face([p1 - Z * .04, p0 - Z * .04, apex - Z * .04], 'door', .44, -n_sp, .5)
        # แผ่นไม้เกร็ดซ้อน 6 แถวเรียงสลับสีอุ่น
        n_rows = 6
        for row in range(n_rows):
            t0, t1 = row / n_rows, (row + 1) / n_rows
            a0, a1 = p0.lerp(apex, t0), p1.lerp(apex, t0)
            b0, b1 = p0.lerp(apex, t1), p1.lerp(apex, t1)
            n_sh = max(1, round((5 - row * .75)))
            lift = .028 + .008 * (row % 2)
            for k in range(n_sh):
                u0, u1 = k / n_sh, (k + 1) / n_sh
                q0 = a0.lerp(a1, u0) + n_sp * lift
                q1 = a0.lerp(a1, u1) + n_sp * lift
                q2 = b0.lerp(b1, u1) + n_sp * (lift * .45)
                q3 = b0.lerp(b1, u0) + n_sp * (lift * .45)
                c = R.choice(['plank', 'timber', 'plank', 'dark'])
                lit = R.uniform(.82, 1.04)
                if row < n_rows - 1:
                    _quad_out(h, q0, q1, q2, q3, c, [lit * 1.04, lit * 1.04, lit * .88, lit * .88], n_sp, R.random())
                else:
                    h.face([q0, q1, apex + n_sp * .015], c, lit, n_sp, R.random())
        h.bar(p0 + n_sp * .03, apex + n_sp * .03, .034, 'timber', .86, 5)
    h.limb([(0, 0, spire_z1 - .04), (0, 0, spire_z1 + .44)], [.055, .016], 'gold', 8, 1.08)
    h.solid((0, 0, spire_z1 + .16), .11, 'gold')
    h.solid((0, 0, spire_z1 + .46), .055, 'gold')

    put(h, 0, 0, 0)


# --- ขั้นที่ 2: ของชิ้นใหญ่ประจำ 4 มุมลาน ---

def corner_shade_tree(x, y):
    """ต้นไม้ร่มเงามุมหลังขวา (ใช้แต้มพู่กัน facing_dab แบบต้นไม้ในเกม)"""
    h, R = House('corner_tree'), dabs.R
    # โคนต้นและวงหินเตี้ย
    for k in range(8):
        a = TAU * k / 8
        cobble(h, (.48 * math.cos(a), .48 * math.sin(a), .02), (.14, .12, .10), 'stone', R.uniform(.86, 1.04), a)
    h.limb([(0, 0, -.18), (.03, -.02, .85), (.02, .03, 1.75), (0, 0, 2.25)], [.26, .19, .14, .08], 'timber', 8, .76)
    puffs = [
        ((0.0, .04, 2.85), .84),
        ((.78, .10, 2.32), .68),
        ((-.76, -.12, 2.38), .70),
        ((.24, -.72, 2.22), .64),
        ((-.22, .74, 2.28), .66),
    ]
    mid_z = 2.42
    for (cx, cy, cz), rad in puffs:
        if abs(cx) + abs(cy) > .3:
            h.limb([(0, 0, cz - rad * .95), (cx * .55, cy * .55, cz - rad * .42), (cx, cy, cz)], [.08, .055, .032], 'timber', 5, .70)
        c = Vector((cx, cy, cz))
        h.solid(c, (rad * .66, rad * .66, rad * .58), 'leaf', lambda d: .45 + .22 * max(0, d.z), ICO1, .12)
        cnt = int(40 * rad / .75)
        for k in range(cnt):
            z = 1 - 1.75 * (k + .5) / cnt
            a = k * 2.39996 + R.random() * .7
            q = math.sqrt(max(0, 1 - z * z))
            d = Vector((q * math.cos(a), q * math.sin(a), z))
            p = c + Vector((d.x, d.y, d.z * .86)) * rad * R.uniform(.84, 1.08)
            shade = max(.35, min(1.08, .66 + .32 * ((p.z - mid_z) / 1.1) + .22 * d.z + R.gauss(0, .06)))
            sz = .19 * R.uniform(.82, 1.22)
            h.facing_dab(p, sz, sz * R.uniform(.70, .88), 'leaf', shade, d * .65 + Z * .55, False, .25)
    put(h, x, y, 0)


def notice_board(x, y, turn):
    """ป้ายประกาศประจำเมืองมีหลังคาไม้มุมหน้าซ้าย"""
    h = pale(House('notice_board'))
    for sgn in (-1, 1):
        h.block((sgn * .46, 0, -.22), (.085, .085, 1.56), 'timber', 0, .86)
    h.block((0, 0, .64), (.98, .06, .66), 'plank', 0, .86)
    for d in (-1, 1):
        p0, p1 = Vector((-.58, d * .24, 1.32)), Vector((.58, d * .24, 1.32))
        p2, p3 = Vector((.58, 0, 1.48)), Vector((-.58, 0, 1.48))
        n = Vector((0, d * .16, .24)).normalized()
        h.face([p0, p1, p2, p3], 'timber', .88, n, .5)
    for px, pz, pw, ph in ((-.28, 1.02, .20, .24), (.02, 1.00, .24, .26), (.30, .98, .18, .22), (-.14, .74, .26, .18)):
        for sy in (-.036, .036):
            h.block((px, sy, pz - ph / 2), (pw, .012, ph), 'sand', 0, 1.02)
    put(h, x, y, turn)


def supply_cart(x, y, turn):
    """รถเข็นเสบียงไม้สองล้อมุมหน้าขวา (ตาม FRONT VIEW)"""
    h = pale(House('supply_cart'))
    for wy in (-.32, .32):
        wheel(h, -.04, wy, .25, 7, .026)
        h.block((-.04, wy, -.06), (.12, .07, .07), 'timber', 0, .74)
    h.bar((-.04, -.34, .25), (-.04, .34, .25), .028, 'timber', .80, 5)
    tray(h, -.44, .42, .52, .30, .24, 2)
    for sx, sy in ((-.18, -.08), (.14, .06), (-.02, .10)):
        h.solid((sx, sy, .44), (.15, .13, .15), 'sand')
    for wy in (-.18, .18):
        h.bar((.40, wy, .32), (.98, wy * 1.05, .04), .024, 'plank', .94, 5)
    put(h, x, y, turn)


def water_trough(x, y, turn):
    """รางน้ำไม้ขอบ 4 ด้านพร้อมผิวน้ำใสและราวผูก (ไม่มีม้าตามกติกาเจ้าของ — ตาม RIGHT/LEFT VIEW)"""
    h = House('water_trough')
    # พื้นรางน้ำ + ขอบไม้ 4 ด้านล้อมผิวน้ำสีเขียวอมฟ้า
    h.block((0, 0, .14), (1.06, .50, .08), 'timber', 0, .82)
    for v in (-.22, .22):
        h.block((0, v, .18), (1.08, .06, .28), 'plank', 0, .92)
    for u in (-.51, .51):
        h.block((u, 0, .18), (.06, .50, .28), 'plank', 0, .86)
    for u in (-.42, .42):
        h.block((u, 0, -.12), (.09, .42, .26), 'timber', 0, .80)
    h.block((0, 0, .38), (.94, .36, .03), 'shutter', 0, 1.14)
    # ราวผูกไม้ตั้งข้างรางน้ำ
    for u in (-.54, .54):
        h.block((u, .46, -.16), (.085, .085, .94), 'timber', 0, .84)
    h.bar((-.60, .46, .74), (.60, .46, .74), .036, 'timber', .88, 5)
    put(h, x, y, turn)


def supply_crates(x, y, turn):
    """กองลังไม้ ถังเสบียง และกระสอบมุมหลังซ้าย (ตาม BACK/RIGHT VIEW)"""
    h = pale(House('supply_crates'))
    crate(h, -.28, .22, .08, .44, .0)
    crate(h, .26, .20, -.12, .40, .0)
    crate(h, -.04, .20, .05, .36, .42)
    h.barrel(-.34, -.28, .17, .44)
    h.barrel(.06, -.34, .16, .40)
    h.solid((.38, -.26, .16), (.16, .14, .18), 'sand')
    put(h, x, y, turn)


def twin_lamp_post(name, x, y, turn):
    """เสาโคมไฟเหล็กหัวคู่สไตล์ศาลากลาง (แทนเสาธงตาม ART_STYLE.md)"""
    h = House(name)
    h.soft = True
    h.block((0, 0, -.22), (.26, .26, .52), 'stone', 0, .98)
    h.soft = False
    h.limb([(0, 0, .26), (0, 0, 2.38)], [.060, .038], 'iron', 6, .78)
    h.bar((-.34, 0, 2.34), (.34, 0, 2.34), .024, 'iron', .80, 5)
    for sgn in (-1, 1):
        h.bar((sgn * .34, 0, 2.34), (sgn * .34, 0, 2.16), .015, 'iron', .80, 4)
        h.block((sgn * .34, 0, 2.02), (.13, .13, .18), 'gold', 0, 1.15)
        h.block((sgn * .34, 0, 2.20), (.16, .16, .03), 'iron', 0, .80)
    h.solid((0, 0, 2.44), .055, 'gold')
    put(h, x, y, turn)


def plot():
    dabs.start(602)
    homestead.FOOT = 0
    # ขั้นที่ 1: ตัวศาลากลางกระโจมแปดเหลี่ยม + ม้านั่งและกลุ่มถังไม้ชิดด้านทแยง
    town_hall_pavilion()

    # ขั้นที่ 2: ของชิ้นใหญ่ประจำ 4 มุมลาน (เปิดช่องทางเข้า 4 ทิศกว้างเต็มที่)
    corner_shade_tree(4.28, 4.32)
    notice_board(-4.45, -4.35, 34)
    supply_cart(4.55, -4.35, -146)
    water_trough(4.55, 2.05, 78)
    supply_crates(-4.45, 4.35, 14)

    twin_lamp_post('lamp_sw', -4.55, -2.25, 20)
    twin_lamp_post('lamp_se', 4.55, -2.25, -20)
    twin_lamp_post('lamp_nw', -4.55, 2.25, -20)
    twin_lamp_post('lamp_ne', 2.25, 4.55, 70)

    # ขั้นที่ 3: พุ่มไม้มุมลาน ลานแผ่นหินปูเชื่อมทางเข้าทั้ง 4 ทิศ และเศษไม้เล็กน้อย
    bush('bush_sw', -5.22, -5.08, .24)
    bush('bush_nw', -5.18, 5.05, .23)
    bush('bush_se', 5.18, -5.05, .22)

    paving([
        # ทางเดินหินปูเชื่อมบันไดและทางเข้าทั้ง 4 ทิศ (อยู่ในกรอบ ±6)
        (0.0, -4.95, .78, 15), (0.0, -3.95, .85, 15),
        (0.0, 4.95, .78, 15), (0.0, 3.95, .85, 15),
        (-4.95, 0.0, .78, 15), (-3.95, 0.0, .85, 15),
        (4.95, 0.0, .78, 15), (3.95, 0.0, .85, 15),
        # วงหินเชื่อมมุมทแยงและป้ายประกาศ-รถเข็นรอบฐานศาลา
        (-2.95, -2.95, .85, 14), (-3.45, -4.10, .72, 10),
        (2.95, -2.95, .85, 14), (3.45, -4.05, .72, 10),
        (-2.95, 2.95, .85, 14), (2.95, 2.95, .85, 14),
    ])
    litter([(4.35, -3.85, .55, 10), (-4.15, 3.85, .55, 10)])


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    plot()
    target = os.path.abspath(args[0])
    os.makedirs(os.path.dirname(target), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=target, export_materials='NONE')
