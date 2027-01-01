"""ค่ายตัดไม้ 3x3 ช่อง (6x6 หน่วย) ตามภาพที่เจ้าของส่ง (T145): กระท่อมซุงหลังคาไม้แผ่นสีเขียวเก่า ระเบียงไม้มีบันได ปล่องไฟหิน
กองซุงใหญ่ กองฟืน ตอไม้กับขวาน ม้าเลื่อย รถเข็น เกวียนกับม้า รั้วไม้ และหินขอบแปลง
รันจากโฟลเดอร์โปรเจค: python tools/blender/lumber_camp.py <ไฟล์ออก.glb>
ชื่อชิ้นใช้กติกาเดียวกับ homestead.py (fence_ ground_ ยกตามพื้น จุด smoke ปากปล่องไฟ) หน้าค่ายหันไป -Y
ช่องสี roof คือสีหลังคา เกมใส่สีเขียวให้ตอนวาด ม้าเป็นชิ้นแยกชื่อ horse"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import homestead
from homestead import *

FLOOR = .32
ICO3 = dabs.ball_of(3)
ROWS = 8


class Cabin(Hut):
    def footing(s):
        """ฐานหินสองชั้น"""
        h, R = s.h, dabs.R
        for w in h.sides(-s.a, s.a, -s.b, s.b, -DEEP_IN):
            h.sheet(w, FLOOR + DEEP_IN, 'stone', (.42, .58), 1)
            for row, v in enumerate((.02, .20)):
                u = -.05 + .08 * row
                while u < w.L - .04:
                    k = R.uniform(.20, .32)
                    wide = Vector((k * .54, .10, .115)) if abs(w.d.x) > .5 else Vector((.10, k * .54, .115))
                    h.solid(w.at(u + k / 2, DEEP_IN + v, -.01), wide, 'stone', lambda d, l=R.uniform(.84, 1.02): l * (.74 + .28 * max(0, d.z)), ICO1, .10, 0, None, .42)
                    u += k * .97

    def log_walls(s):
        h, R = s.h, dabs.R
        W = h.sides(-s.a, s.a, -s.b, s.b, FLOOR)
        r = (s.eave - FLOOR) / ROWS / 2
        for k, w in enumerate(W):
            h.sheet(w, s.eave - FLOOR - .06, 'timber', (.32, .32), 1)
            for i in range(ROWS):
                v = r * (2 * i + 1) + (r if k % 2 else 0)
                if FLOOR + v + r > s.eave + .02:
                    continue
                e = .15 + R.uniform(-.025, .025)
                # หัวไม้ท่อนบนต้องไม่ทะลุหลังคา
                if FLOOR + v > s.eave - .16:
                    e = .04 if k % 2 else .10
                tone, fat = R.uniform(.72, .92), r * R.uniform(1.02, 1.12)
                a, b = w.at(-e, v), w.at(w.L + e, v)
                h.limb([a, a.lerp(b, .5), b], [fat, fat * 1.03, fat], R.choice(['plank', 'timber', 'timber']), 9, tone)
                for p, d in ((a, -w.d), (b, w.d)):
                    cut(h, p, d, fat, 9)
            if k % 2:
                s.gable_end(w, .05)
        return [Side(w.at(0, 0, r).to_2d(), w.d.to_2d(), w.L, FLOOR) for w in W]

    def green_roof(s):
        """ไม้แผ่นยาวทาเขียวตั้งแต่สันถึงชายคา สีลอกเห็นเนื้อไม้เป็นบางแผ่น"""
        h, R = s.h, dabs.R
        long, run = s.length()
        s.skirt(.07, 'timber', (.74, .82, .88))
        for d in (-1, 1):
            up = s.slope(d)
            h.face([s.roof(d, 0, 0, .004), s.roof(d, 1, 0, .004), s.roof(d, 1, 1, .004), s.roof(d, 0, 1, .004)], 'roof', .42, up, .5)
            u = 0
            while u < 1 - .005:
                w = R.uniform(.105, .15) / long
                w = 1 - u if 1 - u - w < .05 / long * 2 else w
                a, b, lo = u + .0025, u + w - .0025, R.uniform(-.030, .004)
                t, rnd, lift = R.uniform(.74, 1.02), R.uniform(.12, .88), .040 + R.uniform(-.008, .010)
                P = lambda x, v, l=lift, d=d: s.roof(d, x, v, l)
                for v0, v1, k0, k1 in ((lo, .30, .90, 1.0), (.30, .70, 1.0, 1.02), (.70, 1.0, 1.02, .92)):
                    h.face([P(a, v0), P(b, v0), P(b, v1), P(a, v1)], 'roof', [t * k0, t * k0, t * k1, t * k1], up, rnd)
                h.face([P(a, lo), P(b, lo), P(b, lo, 0), P(a, lo, 0)], 'roof', t * .6, Vector((0, d, 0)), rnd)
                for x, e in ((a, -1), (b, 1)):
                    h.face([P(x, lo), P(x, 1), P(x, 1, 0), P(x, lo, 0)], 'roof', t * .50, Vector((e, 0, 0)), rnd)
                # รอยสีลอกเป็นเส้นตามแนวไม้
                for q in range(R.choice([0, 0, 1, 1, 2])):
                    x, y, l = a + (b - a) * R.uniform(.12, .7), R.choice([R.uniform(0, .25), R.uniform(0, .8)]), R.uniform(.06, .20)
                    thin = (b - a) * R.uniform(.10, .24)
                    h.face([P(x, y, lift + .004), P(x + thin, y + .02, lift + .004), P(x + thin * .8, y + l, lift + .004), P(x + thin * .2, y + l * .9, lift + .004)], R.choice(['timber', 'timber', 'plank']), R.uniform(.72, .92), up, .5)
                u += w
        for d in (-1, 1):
            low = [s.roof(d, u, .90, .060) for u in (-.012, 1.012)]
            top = [Vector((p.x, 0, s.peak + .10)) for p in low]
            h.face([low[0], low[1], top[1], top[0]], 'roof', [.86, .86, .98, .98], s.slope(d), .5)
            h.face([low[0], low[1], low[1] - s.slope(d) * .05, low[0] - s.slope(d) * .05], 'roof', .5, Vector((0, d, -.3)), .5)
            for e in (0, 1):
                # ไม้ปิดจั่วริมหลังคา
                o = Vector((1 if e else -1, 0, 0))
                p, q = s.roof(d, e, -.02, .045) + o * .012, s.roof(d, e, 1, .045) + o * .012
                h.face([p, q, q - Z * .15, p - Z * .15], 'timber', [.84, .92, .80, .72], o, .5)
        # โครงไม้ใต้จั่วด้านขวา
        for e in (-1, 1):
            x = e * (s.a + .09)
            for side in (-1, 1):
                h.bar((x, side * s.b * .50, s.eave + .06), (x, 0, s.peak - .30), .030, 'timber', .90, 5)

    def stack(s, k, u, high):
        """ปล่องไฟหินก่อ ฐานกว้างแล้วสอบขึ้นเป็นบ่า ตั้งตรง"""
        h, R = s.h, dabs.R
        w = h.sides(-s.a, s.a, -s.b, s.b, 0)[k]
        p = w.at(w.L * u, 0, .22)
        top = s.peak + high
        wide = lambda z: .66 if z < .80 else .66 - .25 * (z - .80) / .42 if z < 1.22 else .41
        rows = round((top + .30) / .125)
        tall = (top + .30) / rows
        for i in range(rows):
            z = -.30 + tall * i
            a = wide(z + tall / 2)
            d = a if a < .5 else a * .84
            for j, q in enumerate(h.sides(p.x - d / 2, p.x + d / 2, p.y - a / 2, p.y + a / 2, z)):
                h.quad([q.at(0, 0), q.at(q.L, 0), q.at(q.L, tall + .01), q.at(0, tall + .01)], 'stone', .46, q.n, .42)
                cuts = [0, .42, 1] if (i + j) % 2 else [0, .58, 1]
                cuts = ([0, .30, .68, 1] if i % 2 else [0, .36, .72, 1]) if a > .5 else cuts
                for x, y in zip(cuts, cuts[1:]):
                    x, y = [min(max(c + (R.uniform(-.05, .05) if 0 < c < 1 else 0), 0), 1) * q.L for c in (x, y)]
                    h.slab(q, x + .006 - (.02 if x == 0 else 0), y - .006 + (.02 if y == q.L else 0), .006, tall - .006, 0, .030 + R.uniform(-.006, .010), 'stone', R.uniform(.76, 1.02))
        h.soft = True
        h.block((p.x, p.y, top), (.52, .52, .09), 'stone', 0, 1.02)
        h.soft = False
        h.block((p.x, p.y, top + .085), (.25, .25, .05), 'iron', 0, .62)
        s.smoke = Vector((p.x, p.y, top + .16))

    def porch(s, W):
        """ระเบียงหน้าบ้าน พื้นไม้แผ่น ราวกากบาท บันไดขวา ม้านั่ง และโคมข้างประตู"""
        h, R = s.h, dabs.R
        x0, x1, y1, y0 = -s.a - .02, s.a + .02, -s.b - .06, -s.b - .92
        deck = FLOOR - .02
        x = x0
        while x < x1 - .01:
            w = min(R.uniform(.11, .15), x1 - x)
            w = x1 - x if x1 - x - w < .05 else w
            y = y0 - R.uniform(0, .035)
            h.block((x + w / 2, (y + y1) / 2, deck - .05), (w - .012, y1 - y, .05), R.choice(['plank', 'grey', 'plank', 'dark']), 0, R.uniform(.84, 1.02))
            x += w
        h.block(((x0 + x1) / 2, y0 + .05, deck - .17), (x1 - x0, .07, .12), 'timber', 0, .74)
        for x in (x0 + .05, x1 - .05):
            h.block((x, (y0 + y1) / 2, deck - .17), (.07, y1 - y0, .12), 'timber', 0, .74)
        for x in (x0 + .06, (x0 + x1) / 2, x1 - .06):
            h.block((x, y0 + .06, -.45), (.11, .11, .45 + deck - .06), 'timber', 0, .78)
            cobble(h, (x, y0 + .05, .01), (.13, .12, .08), 'stone', .9, x)
        gate = x1 - .92
        high = .44

        def rail(a, b, cross):
            a, b = Vector((*a, deck)), Vector((*b, deck))
            for p in (a, b):
                h.block((p.x, p.y, deck - .04), (.075, .075, high + .10), 'timber', 0, .88)
            h.bar(a + Z * high, b + Z * high, .034, 'plank', .96, 6)
            h.bar(a + Z * .10, b + Z * .10, .024, 'plank', .88, 5)
            if cross:
                h.bar(a + Z * .11, b + Z * (high - .02), .019, 'plank', .86, 5)
                h.bar(a + Z * (high - .02), b + Z * .11, .019, 'plank', .90, 5)
        rail((x0 + .05, y1 - .05), (x0 + .05, y0 + .05), True)
        mid = (x0 + .05 + gate) / 2
        rail((x0 + .05, y0 + .05), (mid, y0 + .05), True)
        rail((mid, y0 + .05), (gate, y0 + .05), True)
        rail((x1 - .05, y0 + .05), (x1 - .05, y1 - .05), True)
        for i in range(3):
            z = deck - .075 * (i + 1) - .03
            h.block(((gate + x1) / 2 + .02, y0 - .10 - .17 * i, z), (x1 - gate - .10, .19, .045), R.choice(['plank', 'grey']), 0, R.uniform(.90, 1.02))
        for x in (gate + .10, x1 - .06):
            h.face([(x, y0, deck - .03), (x, y0, -.3), (x, y0 - .56, -.3), (x, y0 - .56, .06)], 'timber', .66, (-1, 0, 0))
            h.face([(x + .05, y0, deck - .03), (x + .05, y0, -.3), (x + .05, y0 - .56, -.3), (x + .05, y0 - .56, .06)], 'timber', .66, (1, 0, 0))
            h.face([(x, y0, deck - .03), (x + .05, y0, deck - .03), (x + .05, y0 - .56, .06), (x, y0 - .56, .06)], 'timber', .84, (0, -.4, 1))
        # ม้านั่งใต้หน้าต่าง
        bx, by = s.a - .46, y1 - .14
        h.block((bx, by, deck + .17), (.62, .20, .04), 'plank', 0, .96)
        h.block((bx, by + .10, deck + .30), (.62, .03, .11), 'plank', 0, .92)
        for u in (-.26, .26):
            h.block((bx + u, by, deck), (.05, .18, .17), 'timber', 0, .84)
            h.block((bx + u, by + .10, deck), (.045, .035, .40), 'timber', 0, .84)
        h.lamp(W[0], .30, 1.02)


def cut(h, p, d, r, n=10, fresh=.0):
    """หน้าตัดไม้เห็นวงปี"""
    side = d.cross(Z).normalized() if abs(d.z) < .9 else Vector((1, 0, 0))
    up = side.cross(d).normalized()
    for o, q, c, l in ((.002, 1.0, 'timber', .58), (.005, .86, 'sand', .96 + fresh), (.008, .56, 'hay', .86 + fresh), (.011, .48, 'sand', .94 + fresh), (.014, .20, 'plank', .92)):
        h.face([p + d * o + (side * math.cos(TAU * j / n) + up * math.sin(TAU * j / n)) * r * q for j in range(n)], c, l, d, .42)


def log(h, a, b, r, n=12, bark=(.58, .74), scars=0):
    """ซุงทั้งเปลือก สีเปลือกเปลี่ยนเป็นช่วงๆ รอบลำ มีรอยเปลือกถลอกเห็นเนื้อไม้"""
    R = dabs.R
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    side = d.cross(Z).normalized()
    up = side.cross(d).normalized()
    color, tone, slim = R.choice(['dark', 'timber', 'dark']), R.uniform(*bark), R.uniform(.90, 1.0)
    spot = lambda t, k, o=0: a.lerp(b, t) + (side * math.cos(TAU * k / n) + up * math.sin(TAU * k / n)) * (r * (1 + (slim - 1) * t) + o)
    ridge = [R.uniform(-.06, .05) * r for _ in range(n)]
    for k in range(n):
        j, l, rnd = (k + 1) % n, tone * R.uniform(.84, 1.10), R.random()
        o = [(side * math.cos(TAU * q / n) + up * math.sin(TAU * q / n)) for q in (k, j)]
        h.face([spot(0, k, ridge[k]), spot(0, j, ridge[j]), spot(1, j, ridge[j]), spot(1, k, ridge[k])], color, l, [o[0], o[1], o[1], o[0]], rnd)
    for q in range(scars):
        t, k, l, w = R.uniform(.08, .8), R.uniform(n * .08, n * .42), R.uniform(.05, .14), R.uniform(.35, .7)
        o = side * math.cos(TAU * k / n) + up * math.sin(TAU * k / n)
        h.face([spot(t, k, .012), spot(t + l * .3, k - w / 2, .012), spot(t + l, k, .012), spot(t + l * .6, k + w / 2, .012)], 'sand', R.uniform(.80, .94), o, .42)
    cut(h, a, -d, r * 1.0, n)
    cut(h, b, d, r * slim, n)


def timber_pile(x, y, turn):
    """กองซุงใหญ่สี่ชั้น มีเสากันกลิ้ง"""
    h, R = House('timber_pile'), dabs.R
    r, long = .175, 2.05
    for u in (-.62, .62):
        h.bar((u, -.78, .035), (u, .78, .035), .045, 'timber', .8, 6)
    for row, count in enumerate((4, 3, 2, 1)):
        for i in range(count):
            v = (i - (count - 1) / 2) * r * 2.04
            z = .07 + r + row * r * 1.77
            j = R.uniform(-.09, .09)
            log(h, (-long / 2 + j, v, z), (long / 2 + j + R.uniform(-.05, .05), v, z), r * R.uniform(.95, 1.02), 14, scars=3)
    for u in (-.72, .72):
        for e in (-1, 1):
            h.limb([(u, e * .80, -.25), (u, e * .78, .52), (u, e * .78, .56)], [.055, .050, .025], 'timber', 7, .82)
    put(h, x, y, turn)


def firewood(x, y, turn):
    """ฟืนตัดท่อนสั้นเรียงห้าชั้นระหว่างเสา"""
    h, R = House('firewood'), dabs.R
    long, deep, r = 1.30, .50, .066
    for e in (-.16, .16):
        h.bar((-long / 2 - .05, e, .04), (long / 2 + .05, e, .04), .035, 'timber', .8, 5)
    for row in range(6):
        n = 9 if row % 2 == 0 else 8
        for i in range(n):
            u, j = (i - (n - 1) / 2) * r * 2.08, R.uniform(-.045, .045)
            z = .075 + r + row * r * 1.78
            log(h, (u, -deep / 2 + j, z), (u, deep / 2 + j, z), r * R.uniform(.92, 1.04), 8, (.66, .92))
    for u in (-long / 2 - .03, long / 2 + .03):
        for e in (-.17, .17):
            h.limb([(u, e, -.25), (u, e, .82), (u, e, .86)], [.040, .036, .016], 'timber', 7, .86)
        h.bar((u, -.20, .62), (u, .20, .62), .022, 'timber', .86, 5)
    put(h, x, y, turn)


def stump(x, y, turn):
    """ตอไม้ผ่าฟืนกับขวานปักอยู่ ฟืนผ่าซีกวางข้างๆ"""
    h, R = House('stump'), dabs.R
    log(h, (0, 0, -.12), (0, .001, .30), .21, 14)
    h.limb([(.02, .03, .36), (-.20, -.02, .56), (-.42, -.05, .72)], [.019, .018, .022], 'plank', 6, 1.0)
    h.face([(.00, -.01, .42), (.07, .02, .36), (.10, .03, .27), (.02, 0, .29), (-.03, -.02, .37)], 'iron', 1.05, (0, -1, .2), .5)
    h.face([(.00, .05, .42), (.07, .05, .36), (.10, .03, .27), (.02, .05, .29), (-.03, .05, .37)], 'iron', .9, (0, 1, .2), .5)
    h.face([(.00, -.01, .42), (.07, .02, .36), (.07, .05, .36), (.00, .05, .42)], 'slate', 1.1, (.5, 0, 1), .5)
    for px, py, a, l in ((.38, -.16, .4, .30), (.44, .05, 1.3, .28), (-.30, -.30, 2.5, .30), (.10, -.42, .1, .28)):
        o, s2 = Vector((math.cos(a), math.sin(a), 0)) * l / 2, Vector((-math.sin(a), math.cos(a), 0)) * .07
        c = Vector((px, py, .01))
        for q in (-1, 1):
            h.face([c - o + s2 * q, c + o + s2 * q, c + o + Z * .085, c - o + Z * .085], 'sand', R.uniform(.86, 1.0), s2.normalized() * q + Z * .8, .42)
            h.face([c + o * q - s2, c + o * q + s2, c + o * q + Z * .085], 'hay', .9, o * q, .42)
    put(h, x, y, turn)


def sawhorse(x, y, turn):
    """ม้าเลื่อยมีท่อนไม้พาดกับเลื่อยสองมือคาอยู่"""
    h, R = House('sawhorse'), dabs.R
    for u in (-.27, .27):
        for e in (-1, 1):
            h.bar((u, e * .24, -.10), (u, -e * .13, .58), .030, 'plank', .94, 6)
        h.bar((u, -.15, .20), (u, .15, .20), .020, 'timber', .9, 5)
    h.bar((-.27, 0, .36), (.27, 0, .36), .024, 'timber', .9, 5)
    log(h, (-.56, 0, .53), (.60, 0, .53), .085, 10, (.66, .82), 2)
    for o in (-.006, .006):
        h.face([(.06 + o, -.36, .66), (.06 + o, .36, .66), (.06 + o, .32, .55), (.06 + o, 0, .50), (.06 + o, -.32, .55)], 'slate', 1.12, (o, 0, 0), .5)
    for e in (-1, 1):
        h.bar((.06, e * .36, .57), (.06, e * .37, .78), .018, 'plank', 1.0, 6)
    put(h, x, y, turn)


def wheel(h, x, y, r, spokes=8, t=.030):
    """ล้อไม้ซี่ มีขอบเหล็กบาง ตั้งในระนาบ x z"""
    n = spokes * 2
    at = lambda k, q, o=0: Vector((x + q * math.cos(TAU * k / n), y + o, r + q * math.sin(TAU * k / n)))
    for k in range(n):
        for o in (-1, 1):
            h.face([at(k, r, o * t), at(k + 1, r, o * t), at(k + 1, r * .80, o * t), at(k, r * .80, o * t)], 'timber', .92, (0, o, 0), .5)
        out = at(k + .5, 1) - at(k + .5, 0)
        h.face([at(k, r, -t), at(k + 1, r, -t), at(k + 1, r, t), at(k, r, t)], 'iron', .84, out, .5)
        h.face([at(k, r * .8, -t), at(k + 1, r * .8, -t), at(k + 1, r * .8, t), at(k, r * .8, t)], 'timber', .6, -out, .5)
        if k % 2 == 0:
            h.bar(at(k, 0), at(k, r * .82), .018, 'plank', .92, 5)
    h.limb([(x, y - t * 2, r), (x, y + t * 2, r)], [r * .17, r * .17], 'timber', 9, .84)
    for o in (-1, 1):
        h.face([Vector((x + r * .16 * math.cos(TAU * k / 9), y + o * t * 2, r + r * .16 * math.sin(TAU * k / 9))) for k in range(9)], 'iron', .9, (0, o, 0), .5)


def tray(h, x0, x1, wide, z, tall, boards=2):
    """กระบะไม้เปิดบน"""
    R = dabs.R
    for k in range(4):
        v = -wide / 2 + wide * (k + .5) / 4
        h.block(((x0 + x1) / 2, v, z), (x1 - x0, wide / 4 - .01, .04), 'plank', 0, R.uniform(.78, .92))
    for k in range(boards):
        q, t = z + .04 + tall * k / boards, tall / boards - .012
        for e in (-1, 1):
            h.block(((x0 + x1) / 2, e * wide / 2, q), (x1 - x0 + .04, .035, t), R.choice(['plank', 'timber']), 0, R.uniform(.84, 1.0))
        for x in (x0, x1):
            h.block((x, 0, q), (.035, wide, t), R.choice(['plank', 'timber']), 0, R.uniform(.80, .96))
    for x in (x0 + .05, (x0 + x1) / 2, x1 - .05):
        for e in (-1, 1):
            h.block((x, e * (wide / 2 + .025), z - .04), (.05, .035, tall + .11), 'timber', 0, .82)


def handcart(x, y, turn):
    """รถเข็นสองล้อคันเล็ก ว่าง ด้ามพาดลงดิน"""
    h = House('handcart')
    for e in (-.27, .27):
        wheel(h, 0, e, .20, 6, .022)
    h.bar((0, -.28, .20), (0, .28, .20), .026, 'timber', .8, 6)
    tray(h, -.30, .32, .40, .25, .20)
    for e in (-.16, .16):
        h.bar((.28, e, .27), (.86, e * 1.1, .05), .022, 'plank', .96, 6)
    put(h, x, y, turn)


def wagon(x, y, turn):
    """เกวียนบรรทุกไม้ คานลากยื่นไปทาง +x"""
    h, R = House('wagon'), dabs.R
    for e in (-.42, .42):
        wheel(h, -.05, e, .33, 8, .032)
    h.bar((-.05, -.43, .33), (-.05, .43, .33), .040, 'timber', .8, 7)
    tray(h, -.66, .56, .68, .42, .30, 3)
    for e in (-.21, .21):
        h.bar((.50, e, .42), (1.72, e, .50), .026, 'plank', .94, 6)
    put(h, x, y, turn)


def grow(balls, fine, melt, most):
    """หลอมลูกกลมเป็นผิวเรียบผืนเดียว แบบเดียวกับวัวและแกะใน herd.py"""
    v, f = [], []
    for c, r in balls:
        b = len(v)
        r = r if hasattr(r, '__len__') else (r, r, r)
        v += [(c[0] + d.x * r[0], c[1] + d.y * r[1], c[2] + d.z * r[2]) for d in ICO3[0]]
        f += [[b + i for i in q] for q in ICO3[1]]
    me = bpy.data.meshes.new('skin')
    me.from_pydata(v, [], f)
    o = bpy.data.objects.new('skin', me)
    bpy.context.scene.collection.objects.link(o)
    m = o.modifiers.new('a', 'REMESH')
    m.mode, m.voxel_size = 'VOXEL', fine
    m = o.modifiers.new('b', 'SMOOTH')
    m.factor, m.iterations = .5, melt
    m = o.modifiers.new('c', 'DECIMATE')
    m.ratio = 1
    o.update_tag()
    bpy.context.view_layer.update()
    count = sum(len(p.vertices) - 2 for p in o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data.polygons)
    m.ratio = min(1, most / max(1, count))
    bpy.context.view_layer.update()
    e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    out = [x.co.copy() for x in e.vertices], [x.normal.copy() for x in e.vertices], [list(p.vertices) for p in e.polygons]
    bpy.data.objects.remove(o)
    return out


def rod(pts, radii):
    out = []
    for (p, r), (q, s) in zip(zip(pts, radii), list(zip(pts, radii))[1:]):
        p, q = Vector(p), Vector(q)
        n = max(1, int((q - p).length / (min(r, s) * .35)))
        out += [(tuple(p.lerp(q, k / n)), r + (s - r) * k / n) for k in range(n)]
    return out + [(tuple(pts[-1]), radii[-1])]


def horse(x, y, turn):
    """ม้าลากสีน้ำตาลแดง หันหน้าไปทาง +x ขาเข้ม แผงคอดำ มีปลอกคอลาก"""
    h, R = House('horse'), dabs.R

    def skin(made, color, low, high, gain=1.0):
        v, n, f = made
        for q in f:
            mid = sum((v[i] for i in q), Vector()) / len(q)
            h.face([v[i] for i in q], color(mid), [gain * max(.05, min(1.05, .66 + .32 * n[i].z + .16 * ((v[i].z - low) / (high - low) - .5))) for i in q], [n[i] for i in q], .42)
    body = [((-.30, 0, .76), (.215, .165, .190)), ((-.10, 0, .74), (.24, .160, .178)), ((.14, 0, .74), (.22, .160, .185)), ((.28, 0, .78), (.155, .135, .175))]
    body += rod([(.30, 0, .84), (.44, 0, 1.00), (.55, 0, 1.15)], [.135, .098, .080])
    for e in (-.085, .085):
        body += rod([(.28, e, .66), (.285, e, .40), (.28, e, .36), (.285, e, .12)], [.082, .050, .044, .036])
        body += rod([(-.36, e, .70), (-.33, e, .50), (-.41, e, .36), (-.385, e, .12)], [.110, .066, .046, .037])
    skin(grow(body, .020, 6, 2200), lambda p: 'dark' if p.z < .24 else 'door', .1, 1.1, 1.06)
    head = rod([(.55, 0, 1.17), (.66, 0, 1.11), (.79, 0, .98)], [.083, .074, .052]) + [((.805, 0, .965), (.054, .050, .050)), ((.60, 0, 1.09), (.075, .058, .070))]
    skin(grow(head, .015, 5, 700), lambda p: 'plaster' if abs(p.y) < .020 and .60 < p.x < .76 and p.z > 1.04 - (p.x - .66) * .6 else 'dark' if p.x > .80 else 'door', .9, 1.2, 1.06)
    for e in (-1, 1):
        h.limb([(.53, e * .045, 1.22), (.535, e * .058, 1.29), (.545, e * .055, 1.345)], [.026, .026, .004], 'door', 7, 1.0)
        h.solid((.655, e * .066, 1.135), (.016, .010, .016), 'iron', lambda d: .5)
        for px in (.285, -.385):
            h.limb([(px, e * .085, .10), (px + .012, e * .085, 0)], [.040, .054], 'iron', 9, .66)
    # แผงคอและหาง
    for i in range(15):
        t = i / 14
        c = Vector((.24, 0, .97)).lerp(Vector((.545, 0, 1.27)), t) + Vector((-.030 * math.sin(math.pi * t) * -1, 0, 0))
        h.limb([c + Vector((.01, 0, .01)), c + Vector((-.030, -.060, -.045)), c + Vector((-.040, -.095, -.135 - .03 * R.random()))], [.030, .030, .006], 'iron', 6, R.uniform(.55, .80))
    h.limb([(.55, 0, 1.27), (.63, -.005, 1.235), (.675, -.01, 1.17)], [.028, .024, .005], 'iron', 6, .7)
    for o in (-.028, 0, .028):
        h.limb([(-.48, o * .5, .84), (-.57, o, .76), (-.585, o * 1.3, .55), (-.565, o * .8, .36)], [.026, .040, .038, .006], 'iron', 7, R.uniform(.56, .74))
    # ปลอกคอกับสายลาก
    ring = [Vector((.335 + .085 * math.sin(TAU * k / 14), .155 * math.cos(TAU * k / 14), .83 + .185 * math.sin(TAU * k / 14))) for k in range(15)]
    h.limb(ring, [.030] * 15, 'timber', 7, .78)
    h.limb([Vector((-.03, .172 * math.cos(TAU * k / 14), .74 + .194 * math.sin(TAU * k / 14))) for k in range(15)], [.014] * 15, 'timber', 5, .6)
    for e in (-1, 1):
        h.bar((.33, e * .165, .80), (-.03, e * .182, .70), .012, 'timber', .6, 5)
        h.bar((-.03, e * .182, .70), (-.72, e * .20, .52), .012, 'timber', .6, 5)
    put(h, x, y, turn)


def crates(x, y, turn):
    """ลังไม้สองใบกับซุงท่อนเล็กข้างผนัง"""
    h = House('crates')
    h.block((-.02, 0, 0), (.36, .60, .30), 'plank', 0, .84)
    for v in (-.24, 0, .24):
        h.block((-.02, v, -.01), (.385, .05, .325), 'timber', 0, .92)
    crate(h, .02, .52, 0, .30, .2)
    put(h, x, y, turn)


def edging(gates):
    """หินก้อนเตี้ยเรียงขอบแปลง เว้นช่องทางเข้า gates คือ (ด้าน เริ่ม จบ) ด้าน 0 หน้า 1 ขวา 2 หลัง 3 ซ้าย"""
    h, R = House('ground_edging'), dabs.R
    h.soft = True
    far = 2.86
    for k in range(4):
        m = Matrix.Rotation(TAU * k / 4, 3, 'Z')
        u = -far - .07
        while u < far - .07:
            w = R.uniform(.26, .42)
            if not any(side == k and lo < u + w / 2 < hi for side, lo, hi in gates):
                c = m @ Vector((u + w / 2, -far, -.10))
                h.block(c, (w - .025, .17 + R.uniform(-.015, .015), .21 + R.uniform(-.02, .025)), 'stone', TAU * k / 4 + R.uniform(-.03, .03), R.uniform(.84, 1.02))
            u += w
    h.done()


def litter(spots):
    """เศษไม้และขี้เลื่อยรอบที่ผ่าฟืน"""
    h, R = House('ground_chips'), dabs.R
    for x, y, far, count in spots:
        for i in range(count):
            a, d = R.random() * TAU, far * math.sqrt(R.random())
            c, t, l, w = Vector((x + d * math.cos(a), y + d * math.sin(a) * .8, .018)), R.random() * TAU, R.uniform(.035, .09), R.uniform(.018, .035)
            o, s = Vector((math.cos(t), math.sin(t), R.uniform(-.1, .1))) * l, Vector((-math.sin(t), math.cos(t), 0)) * w
            h.face([c - o - s, c + o - s * .7, c + o * .9 + s, c - o * .8 + s], R.choice(['sand', 'hay', 'sand', 'plank']), R.uniform(.88, 1.06), Z, .42)
    h.done()


def bush(name, x, y, size):
    """พุ่มเตี้ยข้างปล่องไฟ แต้มกลมหันหาคนดู"""
    h, R = House(name), dabs.R
    for i in range(46):
        d = Vector((R.gauss(0, 1), R.gauss(0, 1), abs(R.gauss(0, .9)))).normalized()
        k = .085 * R.uniform(.85, 1.2)
        h.facing_dab(Vector((d.x * size, d.y * size, .05 + d.z * size * .95)), k, k * .85, 'leaf', .52 + .48 * d.z, d + Z * .4, False, .25)
    put(h, x, y)


def camp():
    dabs.start(145)
    s = Cabin('cabin', 1.36, .92, 1.66, 2.62)
    homestead.FOOT = FLOOR
    s.footing()
    W = s.log_walls()
    s.green_roof()
    s.stack(3, .5, .50)
    h = s.h
    u = .76
    for d in (-1, 1):
        x, y = sorted((u + d * .28, u + d * .37))
        h.slab(W[0], x, y, 0, 1.0, -.05, .07, 'timber', .84)
    h.slab(W[0], u - .42, u + .42, 1.0, 1.08, -.05, .08, 'timber', .90)
    for i in range(4):
        h.slab(W[0], u - .28 + .14 * i + .003, u - .28 + .14 * (i + 1) - .003, 0, 1.0, -.02, .035, 'door', dabs.R.uniform(.95, 1.14))
    for v in (.18, .78):
        h.slab(W[0], u - .26, u + .20, v - .025, v + .025, .035, .050, 'iron', .9)
    h.solid(W[0].at(u + .19, .48, .06), .026, 'gold')
    for k, q in ((0, 1.92), (1, .92), (2, .70), (2, 1.95)):
        opening(h, W[k], q, .46, .36, .38) if k else pane(h, W[k], q, .50, .44, .40)
    s.porch(W)
    s.place(-.50, 1.42, 0)
    timber_pile(1.50, -1.62, 14)
    firewood(-1.62, -1.86, 12)
    stump(-.72, -1.02, 12)
    sawhorse(.10, -1.12, 62)
    handcart(-2.14, -.62, 128)
    wagon(2.06, 1.72, -90)
    horse(2.06, .22, -90)
    crates(1.16, 1.72, 0)
    bush('bush_a', -2.36, .62, .20)
    bush('bush_b', -2.30, 2.16, .24)
    fence('fence_left', [(-2.62, -.05), (-2.62, -2.58), (-.62, -2.58)])
    fence('fence_right', [(.62, -2.58), (2.62, -2.58), (2.62, -.55)])
    fence('fence_back', [(2.62, 1.55), (2.62, 2.66), (1.20, 2.66)])
    edging([(0, -.62, .62)])
    litter([(-.72, -1.15, .75, 46), (.12, -1.15, .55, 34), (-1.3, -2.25, .5, 12), (1.2, -.75, .6, 10)])


def pane(h, w, u, v, a, b):
    """หน้าต่างสี่ช่องไม่มีบาน"""
    h.slab(w, u - a / 2 - .07, u + a / 2 + .07, v - .06, v + b + .07, -.05, .06, 'timber', .84)
    h.quad([w.at(u - a / 2, v, .066), w.at(u + a / 2, v, .066), w.at(u + a / 2, v + b, .066), w.at(u - a / 2, v + b, .066)], 'glass', .95, w.n)
    h.slab(w, u - .016, u + .016, v, v + b, .066, .085, 'timber', 1.02)
    h.slab(w, u - a / 2, u + a / 2, v + b * .5 - .015, v + b * .5 + .015, .066, .085, 'timber', 1.02)
    h.slab(w, u - a / 2 - .11, u + a / 2 + .11, v - .11, v - .045, 0, .12, 'timber', .96)


if __name__ == '__main__':
    camp()
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(sys.argv[1]), export_materials='NONE')
