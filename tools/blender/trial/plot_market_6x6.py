"""แปลง 6x6 ช่อง: ตลาดกลางแจ้งและอาคารกลาง (Town Marketplace & Central Hall 6x6 — เปิดโล่งเข้าได้ 4 ทิศ)
รันจากโฟลเดอร์โปรเจค:
  python tools/blender/trial/plot_market_6x6.py assets/incoming/plots/market_6x6.glb
หรือผ่าน Blender CLI:
  blender --background --python tools/blender/trial/plot_market_6x6.py -- assets/incoming/plots/market_6x6.glb
ถ่ายภาพตรวจ:
  godot --path . --script res://tools/shots/plot.gd -- assets/incoming/plots/market_6x6.glb 6 b05b3e ../plot-shots/market_6x6

อ่านจากภาพ (แบบจำลอง 4 ด้าน - ตลาดกลางแจ้งและอาคารกลาง ย่อสัดส่วนลงแปลง 6x6 ช่อง เปิดโล่งเข้าได้ 4 ทิศ)
ก้อนใหญ่ 3 ก้อน:
  1. อาคารโถงตลาดเปิดโล่งตรงกลาง (วางยาวแนวเหนือ-ใต้ สันจั่วหันหน้า-หลัง โครงเสาไม้เปิดโปร่ง 4 ช่วง หน้าจั่วปูนโครงไม้ หลังคากระเบื้องดินเผาสี `b05b3e` มีหน้าต่างหลังคาข้างละ 2 บาน ภายในจัดเคาน์เตอร์ขายผักผลไม้ ขนมปัง และตะกร้าเรียงตลอดสองข้าง)
  2. ซุ้มประตูโค้งไม้ติดโคมอุ่นคู่ครบทั้ง 4 ทิศ (เหนือ ใต้ ออก ตก) เปิดทางเข้ากว้างทะลุถึงโถงกลาง
  3. ลานตลาดซ้าย-ขวารอบโถงกลาง: โต๊ะไม้และม้านั่งข้างโถงด้านละ 2 ชุด, ร่มตลาดกลมสีครีม (หน้าซ้าย) และสีแดงเบอร์กันดี (หน้าขวา), แผงกันสาดผ้าใบหลากสีริมซ้าย-ขวา, ป้ายประกาศหน้าซ้าย และเกวียนผ้าใบพ่อค้าพร้อมกองลังเสบียงมุมหลังขวา
จุดเด่นจากไกล:
  - หลังคากระเบื้องดินเผาอุ่น (`b05b3e`) ของโถงตลาดกลางยาวเด่น พร้อมหน้าต่างหลังคา 4 บาน
  - ร่มตลาดกลมสีครีมและแดงคู่หน้า ซุ้มประตูโค้งไม้ทั้ง 4 ด้าน และเกวียนผ้าใบมุมหลังขวา
  - พื้นลานหินปูกว้างเชื่อมทางเข้าทั้ง 4 ทิศและรอบโถงตลาด
ของเล่าเรื่อง (8 อย่าง):
  1. เคาน์เตอร์ผักผลไม้ ขนมปัง และตะกร้าสินค้าแน่นเต็มสองฝั่งใต้อาคารโถงตลาดกลาง
  2. ซุ้มประตูโค้งไม้ 4 ทิศพร้อมโคมอุ่นแขวนคู่สูงพ้นคนเดิน
  3. โต๊ะไม้และม้านั่งพัก/วางของ 4 ชุดขนาบสองข้างโถงตลาด
  4. ร่มตลาดทรงกลม 2 คัน (ครีมหน้าซ้าย, แดงดินเผาหน้าขวา) พร้อมโต๊ะกลมวางตะกร้าและไห
  5. แผงกันสาดผ้าใบสีแดง/ครีม ฟ้า/ครีม และเขียว/ครีม รอบลานด้านนอก
  6. เกวียนผ้าใบสีครีมมุมหลังขวา (ไม่มีม้าตามกติกา) พร้อมกองลังไม้และถังเสบียง
  7. ป้ายประกาศหมู่บ้านมีหลังคามุมหน้าซ้าย
  8. กลุ่มถังไม้ ลังสินค้า พุ่มไม้ตกแต่ง และลานแผ่นหินปูเชื่อมครบทั้ง 4 ทิศ

สิ่งที่ตัดออก/ปรับจากภาพอ้างอิงตามกติกาเจ้าของ:
  - ย่อผังจาก 8x8 ลงขนาดแปลง 6x6 ช่อง (-6 ถึง 6) ตามที่เจ้าของระบุ "ขนาดเท่าเดิมเลยแต่เปลี่ยนมาตามรูป"
  - ตัดแท่นขอบแปลงหมายเลข 1–8 พื้นดิน/หญ้า และกำแพง/รั้วรอบนอกออก (เปิดโล่งเข้าได้ 4 ทิศตามคำสั่งเจ้าของก่อนหน้า โดยคงซุ้มประตูโค้ง 4 ทิศไว้ครบ)
  - ห้ามใส่ธงหรือสัตว์ (เกวียนผ้าใบไม่มีม้า)

ผัง มองจากบน (+y หลัง, -y หน้าและประตู, แปลง 6x6 คือ -6 ถึง 6)
  (-5.64, 5.64)-------------[ซุ้มประตูโค้งเหนือ (0, 5.45)]-------------(5.64, 5.64)
     แผงมุม(-4.35,4.35)                                 เกวียนผ้าใบ(4.15,4.15)
     แผงฟ้า(-4.75,1.85)  โต๊ะ(-2.75,1.35) [โถงตลาดกลาง] โต๊ะ(2.75,1.35) กองลัง(4.70,1.90)
  [ซุ้มโค้งตก (-5.45,0)]                   (0, 0)                        [ซุ้มโค้งออก (5.45,0)]
     แผงแดง(-4.75,-1.65) โต๊ะ(-2.75,-1.35)[ยาว 5.2x2.3] โต๊ะ(2.75,-1.35) แผงฟ้า(4.75,-1.70)
     ร่มครีม(-4.50,-3.75) ป้ายประกาศ(-2.95,-4.65)        ร่มแดง(4.45,-3.75)
  (-5.64,-5.64)-------------[ซุ้มประตูโค้งใต้ (0, -5.45)]--------------(5.64,-5.64)
"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from works_level2 import *

CELLS = 6
EDGE = CELLS - .36  # 5.64


def hall_dormer(s, side, u, wide=.54, v=.34):
    """หน้าต่างหลังคาจั่วกระเบื้องดินเผาบนหลังคาโถงตลาดกลาง (ข้างละ 2 บาน)"""
    h = s.h
    c = s.roof(side, u, v)
    tall, rise = .34, .28
    back = (tall + rise) / max(.35, s.rise) + .16
    d = Vector((-side, 0, 0))
    f = Side((c - d * wide / 2).to_2d(), d.to_2d(), wide, c.z - .06)
    h.face([f.at(0, 0), f.at(wide, 0), f.at(wide, tall), f.at(wide / 2, tall + rise), f.at(0, tall)], PLASTER, 1.0, f.n, .5)
    for e in (0, 1):
        x = f.at(wide * e, 0)
        h.face([x, x + Z * tall, x - f.n * back + Z * tall, x - f.n * back], PLASTER, .84, d * (1 if e else -1), .5)
        h.beam(f, (wide * e + (.032 if e == 0 else -.032), 0), (wide * e + (.032 if e == 0 else -.032), tall), .055, .028)
    h.beam(f, (0, tall), (wide, tall), .055, .032)
    pane(h, Side(f.at(0, 0, .025).to_2d(), f.d.to_2d(), f.L, f.z), wide / 2, .05, .24, .24)
    for e in (-1, 1):
        half = wide / 2 + .08
        up = (d * e * rise + Z * (wide / 2)).normalized()
        drop = rise / (wide / 2)
        P = lambda a, vv, l=0, e=e: f.at(wide / 2 + e * half * (1 - vv), tall + rise + .02 - half * drop * (1 - vv),
                                         .11 - (back + .09) * (a if e > 0 else 1 - a)) + up * l
        s.cover(P, up, back + .09, half * math.hypot(1, drop), 'slate')
    h.bar(f.at(wide / 2, tall + rise + .05, .13), f.at(wide / 2, tall + rise + .05, -back), .026, 'timber', .92, 6)


def _crate_pile(h, cx, cy, cz, colors, n=5):
    """ลังไม้ใส่ผักผลไม้หลากสีบนเคาน์เตอร์ในโถงตลาด"""
    R = dabs.R
    h.block((cx, cy, cz), (.42, .34, .095), 'plank', R.uniform(-.06, .06), R.uniform(.88, .98))
    for _ in range(n):
        c = R.choice(colors)
        h.solid((cx + R.uniform(-.14, .14), cy + R.uniform(-.10, .10), cz + .10 + R.uniform(0, .05)),
                (R.uniform(.050, .072), R.uniform(.048, .068), R.uniform(.045, .062)), c)


def central_market_hall():
    """อาคารโถงตลาดเปิดโล่งตรงกลาง (หมุน 90° สันยาวแนวเหนือ-ใต้) หลังคากระเบื้องดินเผา หน้าต่างหลังคา 4 บาน และแผงสินค้าตลอดสองข้าง"""
    s = Work('central_market_hall', 2.55, 1.12, 1.72, 3.06, 'slate')
    h, R = s.h, dabs.R
    homestead.FOOT = 0

    # แท่นพื้นหินเตี้ยรองโถงตลาด (สูง .08, จมดิน -.28)
    h.block((0, 0, -.28), (s.a * 2 + .24, s.b * 2 + .24, .36), 'stone', 0, .92)
    # เสาไม้หลัก 5 คู่ตามแนวยาว + ฐานหิน + คานวงแหวนและค้ำยันทแยงมุม
    xs = [-s.a + .08 + (s.a * 2 - .16) * i / 4 for i in range(5)]
    for x in xs:
        for sy in (-1, 1):
            py = sy * (s.b - .06)
            h.soft = True
            h.block((x, py, -.22), (.24, .24, .44), 'stone', 0, .98)
            h.soft = False
            h.block((x, py, .20), (.15, .15, s.eave - .18), 'timber', 0, .86)
            # ค้ำยันทแยงเข้าคานชายคาและคานขวาง
            h.bar((x, py, s.eave - .42), (x, py - sy * .36, s.eave - .04), .036, 'timber', .88, 5)
    # คานยาวสองข้าง + คานขวาง 5 แนว + ค้ำยันตามแนวยาว
    for sy in (-1, 1):
        py = sy * (s.b - .06)
        h.bar((-s.a - .04, py, s.eave - .04), (s.a + .04, py, s.eave - .04), .070, 'timber', .86, 6)
        for i in range(4):
            xa, xb = xs[i], xs[i + 1]
            h.bar((xa, py, s.eave - .38), (xa + .34, py, s.eave - .05), .036, 'timber', .88, 5)
            h.bar((xb, py, s.eave - .38), (xb - .34, py, s.eave - .05), .036, 'timber', .88, 5)
    for x in xs:
        h.bar((x, -s.b + .06, s.eave - .04), (x, s.b - .06, s.eave - .04), .062, 'timber', .84, 6)

    # หน้าจั่วปูนครีมโครงไม้เฉพาะสามเหลี่ยมจั่วด้านหน้าและด้านหลัง (W[1], W[3]) ส่วนล่างเปิดโล่งเดินทะลุได้
    s.half_timber(s.eave - .06, sides=(), gables=(1, 3))
    # หลังคากระเบื้องดินเผาสีอบอุ่น (`roof` = b05b3e) + หน้าต่างหลังคาข้างละ 2 บาน (รวม 4 บาน)
    s.top()
    for side in (-1, 1):
        hall_dormer(s, side, .28, .54, .34)
        hall_dormer(s, side, .72, .54, .34)

    # โคมอุ่นแขวนคู่ปลายหน้าจั่วหน้าและหลัง (z = 1.48 พ้นศีรษะคนเดิน) + หัวไม้ประดับปลายสันจั่ว
    for sx in (-s.a - .02, s.a + .02):
        h.bar((sx, 0, s.eave - .06), (sx, 0, 1.56), .016, 'iron', .80, 4)
        h.block((sx, 0, 1.42), (.13, .13, .18), 'gold', 0, 1.15)
        h.block((sx, 0, 1.60), (.17, .17, .03), 'iron', 0, .80)
        h.limb([(sx, 0, s.peak + .06), (sx, 0, s.peak + .30)], [.045, .018], 'timber', 6, .88)
        h.solid((sx, 0, s.peak + .32), .045, 'gold')

    # เคาน์เตอร์ขายสินค้ายาว 2 ฝั่งด้านในโถง (หันสินค้าออกด้านซ้าย-ขวา ให้เห็นเต็มตาใน RIGHT VIEW & LEFT VIEW)
    ct_z = .56
    for sy in (-1, 1):
        cy = sy * .76
        # ตัวเคาน์เตอร์ยาว 3.80 เว้นหัวท้ายเปิดเดินเข้าโถงได้
        h.block((0, cy, ct_z), (3.85, .58, .055), 'plank', 0, .96)
        h.block((0, cy + sy * .22, .06), (3.80, .06, ct_z - .04), 'timber', 0, .84)
        for ux in (-1.75, -.60, .60, 1.75):
            h.block((ux, cy, .06), (.07, .52, ct_z - .04), 'timber', 0, .82)
        # สินค้าหลากสีเรียงเต็มเคาน์เตอร์ (ผักผลไม้ ขนมปัง ตะกร้า และโถดินเผา)
        palettes = [
            ['bloom', 'roof', 'bloom'],
            ['leaf', 'leaf', 'shutter'],
            ['gold', 'hay', 'gold'],
            ['sand', 'gold', 'plank'],
            ['bloom', 'gold', 'leaf'],
            ['roof', 'sand', 'plank'],
        ]
        for idx, ux in enumerate((-1.50, -.90, -.30, .30, .90, 1.50)):
            _crate_pile(h, ux, cy + sy * .06, ct_z + .05, palettes[(idx + (0 if sy > 0 else 2)) % len(palettes)], 5)
        # ถังไม้ กระสอบ และตะกร้าผลไม้สีสดวางชิดโคนเสาด้านในโถง (มองลอดหน้าจั่วเห็นชัด)
        for bx in (-2.15, 2.15):
            h.barrel(bx, cy + sy * .04, .15, .38)
            h.solid((bx * .82, cy - sy * .06, .20), (.15, .13, .17), 'sand')
            _crate_pile(h, bx * .92, cy - sy * .24, .08, ['bloom', 'gold', 'leaf'], 4)

    s.finish(0.0, 0.0, 90)


def curved_market_arch(name, x, y, turn=0):
    """ซุ้มประตูโค้งไม้ติดโคมอุ่นคู่ตามภาพอ้างอิงทั้ง 4 ด้าน (ช่องลอดกว้าง 2.60 สูงพ้นคนเดิน)"""
    h = pale(House(name))
    span = 1.32
    # เสาไม้หลักคู่บนฐานหินก่อ
    for sgn in (-1, 1):
        px = sgn * span
        h.soft = True
        h.block((px, 0, -.24), (.32, .32, .68), 'stone', 0, 1.02)
        h.block((px, 0, .43), (.38, .38, .08), 'stone', 0, 1.08)
        h.soft = False
        h.block((px, 0, .48), (.16, .16, 1.68), 'timber', 0, .86)
        # ยอดหัวเสาไม้กลึงเล็ก
        h.solid((px, 0, 2.20), .11, 'timber')
        # โคมอุ่นแขวนคู่ด้านในซุ้ม (z = 1.60..1.90 ไม่ขวางคนเดิน ±0.5)
        lx = px - sgn * .34
        h.bar((lx, 0, 1.88), (lx, 0, 2.26), .016, 'iron', .82, 5)
        h.block((lx, 0, 1.72), (.13, .13, .18), 'gold', 0, 1.15)
        h.block((lx, 0, 1.90), (.17, .17, .032), 'iron', 0, .80)
        h.block((lx, 0, 1.69), (.16, .16, .026), 'iron', 0, .80)
    # คานโค้งไม้ด้านบน (8 ช่วงโค้งอ่อนช้อยเหมือนซุ้มในภาพอ้างอิง)
    n_arc = 8
    pts = []
    for i in range(n_arc + 1):
        t = i / n_arc
        ax = -span + span * 2 * t
        az = 2.02 + .52 * math.sin(math.pi * t)
        pts.append(Vector((ax, 0, az)))
    for i in range(n_arc):
        h.bar(pts[i], pts[i + 1], .078, 'timber', .88, 6)
        h.bar(pts[i] - Z * .14, pts[i + 1] - Z * .14, .036, 'plank', .92, 5)
    # หัวโค้งไม้ตรงยอดซุ้มและค้ำยันทแยงมุมเสาทั้งสองข้าง
    h.block((0, 0, 2.38), (.24, .18, .26), 'timber', 0, .90)
    h.solid((0, 0, 2.66), .065, 'gold')
    for sgn in (-1, 1):
        px = sgn * span
        h.bar((px, 0, 1.72), (px - sgn * .36, 0, 2.10), .036, 'timber', .88, 5)
    put(h, x, y, turn)


# --- ขั้นที่ 2: ร่มตลาดกลม โต๊ะไม้ แผงกันสาด เกวียนผ้าใบ และป้ายประกาศ ---

def umbrella_stall(name, x, y, canopy_col='sand', goods_kind='baskets'):
    """ร่มตลาดทรงกลมแปดเหลี่ยมพร้อมโต๊ะกลมวางสินค้า (ครีมหน้าซ้าย / แดงหน้าขวา ตามภาพ FRONT VIEW)"""
    h, R = pale(House(name)), dabs.R
    # เสาร่มไม้กลาง + ฐานหินจมดิน
    h.block((0, 0, -.20), (.24, .24, .28), 'stone', 0, .96)
    h.limb([(0, 0, .06), (0, 0, 2.26)], [.055, .038], 'timber', 7, .86)
    # โต๊ะกลมวางสินค้าใต้ร่ม
    disc(h, 0, 0, .58, .72, 'plank', .94, 8)
    h.limb([(0, 0, .52), (0, 0, .58)], [.72, .72], 'timber', 8, .84)
    for k in range(4):
        a = TAU * k / 4 + .4
        h.block((.48 * math.cos(a), .48 * math.sin(a), -.08), (.07, .07, .64), 'timber', a, .84)
    # สินค้าบนโต๊ะกลม
    if goods_kind == 'baskets':
        for a_deg, c, hi in ((20, 'sand', .18), (110, 'roof', .22), (210, 'plank', .16), (305, 'gold', .15)):
            a = math.radians(a_deg)
            gx, gy = .36 * math.cos(a), .36 * math.sin(a)
            h.limb([(gx, gy, .58), (gx, gy, .58 + hi)], [.08, .11], c, 7, .94)
            disc(h, gx, gy, .58 + hi, .09, 'plank', .80, 7)
    else:
        for a_deg, cols in ((30, ['bloom', 'roof']), (150, ['gold', 'hay']), (265, ['leaf', 'shutter'])):
            a = math.radians(a_deg)
            _crate_pile(h, .34 * math.cos(a), .34 * math.sin(a), .58, cols, 4)
    # หลังคาร่มแปดเหลี่ยมโค้งเบาๆ + ขอบหยักรอบร่ม (หดผิวใน .03 กัน z-fighting)
    r_um, z_eave, z_top = .98, 1.72, 2.24
    apex = Vector((0, 0, z_top))
    for i in range(8):
        a0, a1 = TAU * i / 8, TAU * (i + 1) / 8
        p0 = Vector((r_um * math.cos(a0), r_um * math.sin(a0), z_eave))
        p1 = Vector((r_um * math.cos(a1), r_um * math.sin(a1), z_eave))
        mid = ((p0 + p1) * .5).to_2d().normalized()
        n = Vector((mid.x * .52, mid.y * .52, r_um)).normalized()
        t = R.uniform(.92, 1.04)
        h.face([p0, p1, apex], canopy_col, [t * .92, t * .92, t * 1.04], n, .5)
        h.face([p1 - n * .03, p0 - n * .03, apex - n * .03], canopy_col, t * .58, -n, .5)
        h.bar(p0, apex, .018, 'timber', .84, 4)
        # ชายระบายรอบร่ม
        out3 = Vector((mid.x, mid.y, -.1)).normalized()
        h.face([p0 - Z * .13, p1 - Z * .13, p1, p0], canopy_col, t * .88, out3, .5)
        h.face([p0 - out3 * .02 - Z * .13, p0 - out3 * .02, p1 - out3 * .02, p1 - out3 * .02 - Z * .13], canopy_col, t * .56, -out3, .5)
    h.solid((0, 0, z_top + .04), .065, 'gold')
    put(h, x, y, 0)


def market_table(name, x, y, turn=0, variant=0):
    """โต๊ะไม้พร้อมม้านั่งคู่และของวาง (4 ชุดขนาบสองข้างโถงตลาดกลาง ตามภาพทั้ง 4 ด้าน)"""
    h, R = pale(House(name)), dabs.R
    for u in (-.16, 0.0, .16):
        h.block((u, 0, .44), (.145, 1.02, .042), R.choice(['plank', 'timber', 'plank']), 0, R.uniform(.90, 1.02))
    for v in (-.36, .36):
        h.bar((-.22, v, -.08), (.20, v, .44), .030, 'timber', .84, 5)
        h.bar((.22, v, -.08), (-.20, v, .44), .030, 'timber', .84, 5)
        h.bar((-.36, v, .20), (.36, v, .20), .028, 'timber', .86, 5)
    for sgn in (-1, 1):
        h.block((sgn * .36, 0, .24), (.15, .96, .036), 'plank', 0, R.uniform(.90, 1.0))
        for v in (-.34, .34):
            h.block((sgn * .36, v, -.08), (.065, .052, .32), 'timber', 0, .82)
    # สินค้า/อาหารบนโต๊ะ
    if variant % 2 == 0:
        _crate_pile(h, 0, -.22, .48, ['gold', 'sand', 'plank'], 4)
        h.limb([(.06, .24, .48), (.06, .24, .62)], [.048, .036], 'roof', 7, .94)
        disc(h, -.08, .18, .49, .08, 'sand', .98, 7)
    else:
        for vy, c in ((-.26, 'sand'), (.04, 'roof'), (.30, 'plank')):
            h.limb([(0, vy, .48), (0, vy, .64)], [.07, .09], c, 7, .94)
    put(h, x, y, turn)


def side_stall(name, x, y, turn, stripe_a='roof', stripe_b='sand', goods_cols=None):
    """แผงกันสาดผ้าใบขนาดกะทัดรัดริมขอบลานตลาด (1.42 x 0.90)"""
    h, R = pale(House(name)), dabs.R
    wide, deep = 1.42, .90
    a, b = wide / 2, deep / 2
    hi, lo, ct_z = 1.62, 1.30, .54
    for sx in (-a + .05, a - .05):
        h.block((sx, b - .05, -.20), (.08, .08, .20 + hi), 'timber', 0, .84)
        h.block((sx, -b + .05, -.20), (.08, .08, .20 + lo), 'timber', 0, .88)
    h.block((0, -.10, ct_z), (wide + .04, deep * .68, .05), 'plank', 0, .96)
    h.block((0, -b + .05, -.16), (wide - .04, .055, .16 + ct_z), 'timber', 0, .84)
    h.block((0, b - .05, -.12), (wide - .08, .045, .12 + .82), 'plank', 0, .84)
    for sx in (-a + .05, a - .05):
        h.bar((sx, -b + .05, lo - .02), (sx, b - .05, hi - .02), .032, 'timber', .86, 5)
    h.bar((-a, b - .05, hi - .04), (a, b - .05, hi - .04), .036, 'timber', .86, 5)
    h.bar((-a, -b + .05, lo - .04), (a, -b + .05, lo - .04), .034, 'timber', .88, 5)
    over_x, over_y = .11, .15
    x0, x1 = -a - over_x, a + over_x
    y0, y1 = -b - over_y, b + over_y * .6
    grade = (hi - lo) / deep
    z_f, z_b = lo - over_y * grade, hi + over_y * .6 * grade
    n_up = Vector((0, -grade, 1)).normalized()
    n_st = 7
    for i in range(n_st):
        xa, xb = x0 + (x1 - x0) * i / n_st, x0 + (x1 - x0) * (i + 1) / n_st
        c = stripe_a if i % 2 == 0 else stripe_b
        t = R.uniform(.92, 1.04)
        h.face([(xa, y0, z_f + .025), (xb, y0, z_f + .025), (xb, y1, z_b + .025), (xa, y1, z_b + .025)], c, [t * 1.02, t * 1.02, t * .92, t * .92], n_up, .5)
        h.face([(xb, y0, z_f - .018), (xa, y0, z_f - .018), (xa, y1, z_b - .018), (xb, y1, z_b - .018)], c, t * .58, -n_up, .5)
        drop = .13
        h.face([(xa, y0, z_f + .025), (xb, y0, z_f + .025), (xb, y0, z_f - drop), (xa, y0, z_f - drop)], c, [t * .96, t * .96, t * .82, t * .82], Vector((0, -1, -.1)), .5)
        h.face([(xb, y0 + .012, z_f + .025), (xa, y0 + .012, z_f + .025), (xa, y0 + .012, z_f - drop), (xb, y0 + .012, z_f - drop)], c, t * .58, Vector((0, 1, 0)), .5)
    cols = goods_cols or ['bloom', 'gold', 'leaf']
    for ux in (-.42, 0.0, .42):
        _crate_pile(h, ux, -.20, ct_z + .05, cols, 4)
    put(h, x, y, turn)


def covered_wagon(x, y, turn):
    """เกวียนผ้าใบพ่อค้าสีครีมจอดมุมหลังขวา (ไม่มีม้า ผิวด้านในหดเข้า .03 กัน z-fighting)"""
    h, R = pale(House('covered_wagon')), dabs.R
    for wx in (-.54, .50):
        for wy in (-.44, .44):
            wheel(h, wx, wy, .28, 7, .026)
            h.block((wx, wy, -.06), (.14, .08, .08), 'timber', 0, .74)
        h.bar((wx, -.46, .28), (wx, .46, .28), .030, 'timber', .80, 5)
    h.block((0, 0, .34), (1.44, .80, .06), 'timber', 0, .84)
    for sgn in (-1, 1):
        h.block((0, sgn * .38, .38), (1.44, .05, .36), 'plank', 0, R.uniform(.86, .98))
    h.block((-.70, 0, .38), (.05, .80, .36), 'timber', 0, .84)
    h.block((.70, 0, .38), (.05, .80, .28), 'timber', 0, .88)
    n_seg, x0, x1 = 7, -.74, .66
    for i in range(n_seg):
        a0, a1 = math.pi * i / n_seg, math.pi * (i + 1) / n_seg
        y0, z0 = .42 * math.cos(a0), .74 + .54 * math.sin(a0)
        y1, z1 = .42 * math.cos(a1), .74 + .54 * math.sin(a1)
        n = Vector((0, (y0 + y1) / 2, (z0 + z1) / 2 - .74)).normalized()
        t = .98 + .08 * math.sin((a0 + a1) / 2)
        p0, p1, p2, p3 = Vector((x0, y0, z0)), Vector((x0, y1, z1)), Vector((x1, y1, z1)), Vector((x1, y0, z0))
        h.face([p0, p1, p2, p3], 'sand', t, n, .5)
        h.face([p3 - n * .03, p2 - n * .03, p1 - n * .03, p0 - n * .03], 'sand', t * .62, -n, .5)
        for rx in (x0, (x0 + x1) / 2, x1):
            h.bar((rx, y0, z0), (rx, y1, z1), .017, 'timber', .86, 4)
    h.face([(x0 - .01, -.40, .74), (x0 - .01, -.30, 1.12), (x0 - .01, .30, 1.12), (x0 - .01, .40, .74)], 'sand', .94, Vector((-1, 0, 0)), .5)
    for sgn in (-.18, .18):
        h.bar((.68, sgn, .36), (1.28, sgn * .85, .04), .026, 'timber', .84, 5)
    put(h, x, y, turn)


def notice_board(x, y, turn):
    """ป้ายประกาศหมู่บ้านมีหลังคามุมหน้าซ้าย"""
    h = pale(House('notice_board'))
    for sgn in (-1, 1):
        h.block((sgn * .40, 0, -.20), (.078, .078, 1.48), 'timber', 0, .86)
    h.block((0, 0, .62), (.86, .055, .60), 'plank', 0, .86)
    for d in (-1, 1):
        p0, p1 = Vector((-.52, d * .20, 1.26)), Vector((.52, d * .20, 1.26))
        p2, p3 = Vector((.52, 0, 1.40)), Vector((-.52, 0, 1.40))
        n = Vector((0, d * .14, .20)).normalized()
        h.face([p0, p1, p2, p3], 'timber', .88, n, .5)
    for px, pz, pw, ph in ((-.24, .98, .18, .22), (.02, .96, .20, .24), (.26, .94, .16, .20), (-.12, .72, .22, .16)):
        for sy in (-.034, .034):
            h.block((px, sy, pz - ph / 2), (pw, .012, ph), 'sand', 0, 1.02)
    put(h, x, y, turn)


def cargo_stack(name, x, y, turn=0):
    """กองลังไม้ ถังเสบียง และกระสอบข้างเกวียนผ้าใบ (ตามภาพ FRONT/BACK VIEW)"""
    h = pale(House(name))
    crate(h, -.28, .22, .08, .42, .0)
    crate(h, .26, .18, -.10, .38, .0)
    crate(h, -.04, .20, .06, .34, .40)
    h.barrel(-.30, -.28, .15, .40)
    h.barrel(.08, -.32, .14, .36)
    h.solid((.38, -.24, .15), (.15, .13, .17), 'sand')
    put(h, x, y, turn)


def barrel_trio(name, x, y, turn=0):
    """กลุ่มถังไม้และกระสอบเล็กประดับมุมทางเข้า"""
    h = pale(House(name))
    h.barrel(-.16, .08, .14, .36)
    h.barrel(.14, .14, .13, .34)
    h.solid((0.0, -.16, .13), (.14, .12, .16), 'sand')
    put(h, x, y, turn)


def plot():
    dabs.start(605)
    homestead.FOOT = 0
    # ขั้นที่ 1: อาคารโถงตลาดกลาง + ซุ้มประตูโค้งไม้ 4 ทิศ
    central_market_hall()
    curved_market_arch('arch_south', 0.0, -5.45, 0)
    curved_market_arch('arch_north', 0.0, 5.45, 0)
    curved_market_arch('arch_west', -5.45, 0.0, 90)
    curved_market_arch('arch_east', 5.45, 0.0, 90)

    # ขั้นที่ 2: ร่มตลาดกลมคู่หน้า โต๊ะไม้ 4 ชุด แผงกันสาดริมลาน เกวียนผ้าใบ และป้ายประกาศ (เว้นระยะโปร่งจากซุ้มโค้งและร่ม)
    umbrella_stall('umbrella_sw', -4.15, -4.48, 'sand', 'baskets')
    umbrella_stall('umbrella_se', 4.15, -4.48, 'roof', 'produce')
    notice_board(-2.45, -4.85, 6)

    market_table('table_l1', -2.68, -1.42, 0, 0)
    market_table('table_l2', -2.68, 1.42, 0, 1)
    market_table('table_r1', 2.68, -1.42, 0, 1)
    market_table('table_r2', 2.68, 1.42, 0, 0)

    side_stall('stall_wl_s', -4.85, -2.08, 90, 'roof', 'sand', ['bloom', 'roof', 'gold'])
    side_stall('stall_wl_n', -4.80, 2.30, 90, 'slate', 'sand', ['slate', 'sand', 'gold'])
    side_stall('stall_nw', -3.20, 4.65, 14, 'roof', 'plank', ['gold', 'sand', 'plank'])
    side_stall('stall_er_s', 4.85, -2.08, -90, 'shutter', 'sand', ['leaf', 'gold', 'sand'])

    covered_wagon(4.15, 4.20, -142)

    # ขั้นที่ 3: กองลังเสบียงข้างเกวียน กลุ่มถังไม้ พุ่มไม้มุมลาน ลานหินปูเต็มพื้นที่ และเศษฟาง
    cargo_stack('cargo_ne', 4.75, 2.15, -16)
    barrel_trio('barrels_se', 2.35, -4.65, -12)
    barrel_trio('barrels_nw', -4.85, 4.55, 18)
    bush('bush_sw', -5.25, -5.12, .23)
    bush('bush_se', 5.25, -5.12, .23)
    bush('bush_ne', 2.15, 5.00, .23)

    # ลานหินปูเชื่อมซุ้มประตูทั้ง 4 ทิศ รอบโถงกลาง และใต้โต๊ะ/แผงค้าทั้งหมด (อยู่ในกรอบ ±6)
    paving([
        # ทางเข้าใต้และเหนือ (แน่นสมดุลทั้งสองฝั่ง)
        (0.0, -5.00, .72, 14), (0.0, -4.15, .82, 15), (0.0, -3.25, .82, 14),
        (0.0, 5.00, .72, 14), (0.0, 4.15, .82, 15), (0.0, 3.25, .82, 14),
        # ทางเข้าซ้ายและขวา
        (-4.85, 0.0, .75, 14), (-3.55, 0.0, .85, 15), (-2.15, 0.0, .80, 14),
        (4.85, 0.0, .75, 14), (3.55, 0.0, .85, 15), (2.15, 0.0, .80, 14),
        # ลานซ้ายและขวารอบโต๊ะและร่มตลาด
        (-2.65, -3.15, .85, 14), (2.65, -3.15, .85, 14),
        (-2.65, 3.05, .85, 14), (2.65, 3.05, .85, 14),
        (-3.65, -1.50, .75, 11), (-3.65, 1.50, .75, 11),
        (3.65, -1.50, .75, 11), (3.65, 1.50, .75, 11),
    ])
    litter([(3.85, 3.45, .60, 12), (4.45, 2.75, .50, 8)])


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    plot()
    target = os.path.abspath(args[0])
    os.makedirs(os.path.dirname(target), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=target, export_materials='NONE')
