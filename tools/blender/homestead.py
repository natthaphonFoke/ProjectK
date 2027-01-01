"""แปลงบ้าน 3x3 ช่อง (6x6 หน่วย) ของเจ้าของ (T137): กระท่อมไม้เล็กๆ สองสามหลังหันเข้าหาลานดิน หลังคาจั่วตรงฟางปนไม้แผ่น รั้วไม้เตี้ยเป็นช่วงสั้น ราวตากผ้า มีสี่แปลงที่จัดไม่เหมือนกัน
ของในลาน (ลัง รถเข็น โต๊ะ กองไฟ) ต่างกันไปแต่ละแปลง หินปูทางชื่อ ground_ ยกตามพื้นเหมือนรั้ว จุด smoke ปากปล่องไฟ จุด fire กลางกองไฟ
ต้นไม้เป็นจุดเปล่าชื่อ tree_<ชนิด> ขนาดคือ scale เกมเอาต้นไม้ของตัวเอง (p_<ชนิด>) มาวางตรงนั้น
รันจากโฟลเดอร์โปรเจค: python tools/blender/homestead.py <a|b|c|d|well|commons> <ไฟล์ออก.glb> (well คือบ่อน้ำ 1 ช่อง commons คือบ่อน้ำกลางหมู่บ้าน 2x2 ช่อง สองอันนี้ผู้เล่นวางเอง)
ออกมาเป็นชิ้นแยก วางกลางชิ้นไว้ที่ตำแหน่งของมัน แต่ละหลังจึงตั้งตามพื้นของตัวเองได้ หน้าแปลงหันไป -Y"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from house_kit import *
from cottage import STRAW, WARM, opening
import dabs

FOOT = .14
DEEP_IN = .5
# ฟางเก่าตากฝนมาหลายปี สีน้ำตาลหม่น
OLD_STRAW = [('sand', .84), ('sand', .78), ('sand', .73), ('grey', .84), ('hay', .68)]
# ไม้ตากแดดฝน ช่องสี 17 กับ 18 ของ house.gdshader
House.colors = House.colors + ['grey', 'dark']


class Hut:
    """ขนาดผนังครึ่งกว้าง a (ตามสันหลังคา) ครึ่งลึก b ชายคาสูง eave สันสูง peak"""

    def __init__(s, name, a, b, eave, peak):
        s.h, s.a, s.b, s.eave, s.peak = House(name), a, b, eave, peak
        s.rise = (peak - eave) / b
        s.over, s.ends = .20, .18
        s.straw, s.kind, s.smoke = STRAW, 'straw', None

    def roof(s, side, u, v, lift=0.0):
        """ผิวหลังคาด้าน side (-1 หน้า) u ตามสัน v 0 ที่ชายคา 1 ที่สัน"""
        reach = s.b + s.over
        n = Vector((0, side * s.rise, 1)).normalized()
        return Vector(((s.a + s.ends) * (2 * u - 1), side * reach * (1 - v), s.peak - reach * s.rise * (1 - v))) + n * lift

    def slope(s, side):
        return Vector((0, side * s.rise, 1)).normalized()

    def length(s):
        return 2 * (s.a + s.ends), (s.b + s.over) * math.hypot(1, s.rise)

    def skirt(s, thick, color, tones):
        """ใต้หลังคาและขอบหนาทั้งสี่ด้าน"""
        h, R = s.h, dabs.R
        for d in (-1, 1):
            n = s.slope(d)
            p = [s.roof(d, 0, 0, -thick), s.roof(d, 1, 0, -thick), s.roof(d, 1, 1, -thick), s.roof(d, 0, 1, -thick)]
            h.face(p, 'timber', .42, -n)
            k = round(s.length()[0] / .09)
            for i in range(k):
                t, rnd = R.choice(tones), R.uniform(*WARM)
                c = color if isinstance(color, str) else R.choice(color)
                h.face([s.roof(d, i / k, 0, .03), s.roof(d, (i + 1) / k, 0, .03), s.roof(d, (i + 1) / k, .02, -thick), s.roof(d, i / k, .02, -thick)], c, [t, t, t * .6, t * .6], Vector((0, d, -.1)), rnd)
            k = round(s.length()[1] / .11)
            for e in (0, 1):
                for i in range(k):
                    t, rnd = R.choice(tones) * .94, R.uniform(*WARM)
                    c = color if isinstance(color, str) else R.choice(color)
                    h.face([s.roof(d, e, i / k, .03), s.roof(d, e, (i + 1) / k, .03), s.roof(d, e, (i + 1) / k, -thick), s.roof(d, e, i / k, -thick)], c, [t, t, t * .66, t * .66], Vector((1 if e else -1, 0, 0)), rnd)

    def straw_roof(s):
        h, R = s.h, dabs.R
        long, run = s.length()
        old = s.straw is OLD_STRAW
        s.skirt(.13, ['sand', 'grey', 'sand'] if old else ['sand', 'hay', 'sand'], (.62, .70, .76) if old else (.80, .88, .94))
        rows, n = 8, round(long / .036)
        for d in (-1, 1):
            up, wave = s.slope(d), R.random() * 9
            h.face([s.roof(d, 0, 0, .004), s.roof(d, 1, 0, .004), s.roof(d, 1, 1, .004), s.roof(d, 0, 1, .004)], 'hay', .60, up, .5)
            for k in range(rows):
                for i in range(n):
                    a, b = i / n, (i + 1) / n
                    v0 = (k + R.uniform(-.55, .40)) / rows if k else R.uniform(-.05, .01)
                    v1, m = min(1, (k + 1.6) / rows), max(0, v0) + .30 / rows
                    (color, k2), rnd = R.choice(s.straw), R.uniform(*WARM)
                    tone = k2 * (.95 + .05 * math.sin(i * .21 + k * 1.7 + wave) + R.uniform(-.07, .07))
                    high = .034 + R.uniform(-.012, .012)
                    w = (b - a) * .40
                    a, b, c = max(-.004, a - w), min(1.004, b + w), (a + b) / 2 + R.uniform(-.3, .3) * (b - a)
                    p, q = s.roof(d, a, m, high * .85), s.roof(d, b, m, high * .85)
                    h.face([s.roof(d, c, v0, high), q, p], color, [tone * 1.05, tone, tone], up, rnd)
                    h.face([p, q, s.roof(d, b, v1, .012), s.roof(d, a, v1, .012)], color, [tone, tone, tone * .80, tone * .80], up, rnd)
            # ไม้ราวทับฟางสองแนว
            for v in (.30, .64):
                h.bar(s.roof(d, .01, v, .060), s.roof(d, .99, v + R.uniform(-.012, .012), .056), .016, 'grey', .84, 5)
        # ฟางครอบสัน แล้วไม้ไขว้คร่อมเป็นคู่
        n = round(long / .045)
        for i in range(n):
            a, b, (color, k2), rnd = i / n, (i + 1) / n, R.choice(s.straw), R.uniform(*WARM)
            top = [s.roof(-1, q, 1, 0) + Z * .105 for q in (a, b)]
            for d in (-1, 1):
                low = R.uniform(.77, .85)
                h.face([top[0], top[1], s.roof(d, b, low, .070), s.roof(d, a, low, .070)], color, [k2 * .98, k2 * .98, k2 * .88, k2 * .88], [s.slope(d) + Z * .8] * 2 + [s.slope(d)] * 2, rnd)
        k = max(3, round(long / .48))
        for i in range(k):
            u = (i + .5) / k
            for d in (-1, 1):
                top = s.roof(d, u + d * .012, 1, 0) + Z * .11
                out = (top - s.roof(d, u + d * .012, .74, .09)).normalized()
                h.bar(s.roof(d, u + d * .012, .74, .09), top + out * .05, .018, 'grey', .84, 5)

    def board_roof(s):
        """ไม้แผ่นยาวเก่าๆ สองชั้นซ้อน ปลายไม่เท่ากัน สันเป็นไม้คู่"""
        h, R = s.h, dabs.R
        long, run = s.length()
        s.skirt(.06, 'dark', (.80, .88, .94))
        for d in (-1, 1):
            up = s.slope(d)
            h.face([s.roof(d, 0, 0, .004), s.roof(d, 1, 0, .004), s.roof(d, 1, 1, .004), s.roof(d, 0, 1, .004)], 'door', .5, up, .5)
            for v0, v1, high in ((-.03, .56, .034), (.48, 1.0, .062)):
                u = 0
                while u < 1 - .01:
                    w = min(R.uniform(.12, .19) / long, 1 - u)
                    w = 1 - u if 1 - u - w < .05 else w
                    a, b, lo = u + .004, u + w - .004, v0 + R.uniform(-.018, .018)
                    t, rnd, lift = R.uniform(.72, 1.0), R.random(), high + R.uniform(-.008, .010)
                    color = R.choice(['dark', 'dark', 'grey', 'timber'])
                    p = [s.roof(d, a, lo, lift), s.roof(d, b, lo, lift), s.roof(d, b, v1, lift * .8), s.roof(d, a, v1, lift * .8)]
                    h.face(p, color, [t * 1.04, t * 1.04, t * .90, t * .90], up, rnd)
                    h.face([p[0], p[1], s.roof(d, b, lo, .0), s.roof(d, a, lo, .0)], color, t * .6, Vector((0, d, 0)), rnd)
                    for x, e in ((a, -1), (b, 1)):
                        h.face([s.roof(d, x, lo, lift), s.roof(d, x, v1, lift * .8), s.roof(d, x, v1, 0), s.roof(d, x, lo, 0)], color, t * .55, Vector((e, 0, 0)), rnd)
                    u += w
            h.bar(s.roof(d, .0, .50, .085), s.roof(d, 1.0, .50, .085), .020, 'dark', .90, 5)
        # ไม้ครอบสันสองแผ่นชนกันพอดี
        for d in (-1, 1):
            low = [s.roof(d, u, .87, .088) for u in (-.01, 1.01)]
            top = [Vector((p.x, 0, s.peak + .125)) for p in low]
            h.face([low[0], low[1], top[1], top[0]], 'dark', [.98, .98, 1.08, 1.08], s.slope(d), .5)
            h.face([low[0], low[1], low[1] - s.slope(d) * .05, low[0] - s.slope(d) * .05], 'dark', .6, Vector((0, d, -.3)), .5)

    def footing(s):
        h, R = s.h, dabs.R
        for w in h.sides(-s.a, s.a, -s.b, s.b, -DEEP_IN):
            h.sheet(w, FOOT + DEEP_IN, 'stone', (.45, .60), 1)
            u = -.03
            while u < w.L - .05:
                k = R.uniform(.17, .28)
                wide = Vector((k * .54, .09, .13)) if abs(w.d.x) > .5 else Vector((.09, k * .54, .13))
                h.solid(w.at(u + k / 2, DEEP_IN + .02, -.01), wide, R.choice(['stone', 'sand', 'stone']), lambda d, l=R.uniform(.80, 1.0): l * (.74 + .28 * max(0, d.z)), ICO1, .10, 0, None, R.uniform(.3, .7))
                u += k * .97

    def gable_end(s, w, o):
        """หน้าจั่วปิดด้วยไม้กระดานตั้ง"""
        h, R = s.h, dabs.R
        u, top = 0, lambda x: max(.01, (s.peak - s.eave) * (1 - abs(2 * x / w.L - 1)) - .03)
        base = s.eave - FOOT - .04
        h.face([w.at(0, base, 0), w.at(w.L, base, 0), w.at(w.L / 2, s.peak - FOOT - .04, 0)], 'timber', .35, w.n)
        while u < w.L - .01:
            k = min(R.uniform(.14, .21), w.L - u)
            a, b, t, rnd = u + .006, u + k - .006, R.uniform(.76, .98), R.random()
            mid = [w.at(w.L / 2, base + top(w.L / 2), o)] if a < w.L / 2 < b else []
            h.face([w.at(a, base, o), w.at(b, base, o), w.at(b, base + top(b), o)] + mid + [w.at(a, base + top(a), o)], R.choice(['plank', 'plank', 'timber']), t, w.n, rnd)
            u += k
        h.slab(w, -.04, w.L + .04, base - .06, base + .04, 0, o + .04, 'timber', .86)

    def plank_walls(s):
        h, R = s.h, dabs.R
        W, high = h.sides(-s.a, s.a, -s.b, s.b, FOOT), s.eave - FOOT - .08
        for k, w in enumerate(W):
            h.sheet(w, high, 'timber', (.35, .35), 1)
            u = 0
            while u < w.L - .01:
                q = min(R.uniform(.14, .22), w.L - u)
                q = w.L - u if w.L - u - q < .08 else q
                h.slab(w, u + .005, u + q - .005, 0, high, 0, R.uniform(.022, .038), R.choice(['plank', 'plank', 'timber']), R.uniform(.78, 1.0))
                u += q
            h.slab(w, -.04, w.L + .04, -.02, .09, 0, .075, 'timber', .80)
            if k % 2:
                s.gable_end(w, .03)
        h.soft = True
        for x in (-s.a, s.a):
            for y in (-s.b, s.b):
                h.block((x, y, FOOT - .03), (.16, .16, s.eave - FOOT - .02), 'timber', 0, .84)
        h.soft = False
        return [Side(w.at(0, 0, .035).to_2d(), w.d.to_2d(), w.L, FOOT) for w in W]

    def log_walls(s):
        h, R = s.h, dabs.R
        W, n = h.sides(-s.a, s.a, -s.b, s.b, FOOT), 5
        r = (s.eave - FOOT) / n / 2
        for k, w in enumerate(W):
            h.sheet(w, s.eave - FOOT - .06, 'timber', (.35, .35), 1)
            for i in range(n):
                v = r * (2 * i + 1) + (r if k % 2 else 0)
                e, tone, fat = .14 + R.uniform(-.02, .02), R.uniform(.80, 1.02), r * R.uniform(1.0, 1.08)
                if FOOT + v > s.eave - .10 - (0 if k % 2 else .04):
                    e = -.03
                # ท่อนที่จะโผล่ทะลุหลังคาไม่ต้องมี ชายคาบังอยู่แล้ว
                if not k % 2 and FOOT + v + r > s.eave - .03:
                    continue
                a, b = w.at(-e, v), w.at(w.L + e, v)
                h.limb([a, a.lerp(b, .5), b], [fat, fat * 1.02, fat], R.choice(['plank', 'timber', 'plank']), 10, tone * (.86 + .14 * i / n))
                if e < 0:
                    continue
                for p, d in ((a, -w.d), (b, w.d)):
                    side = d.cross(Z)
                    for o, q, c, l in ((.003, 1.0, 'timber', .74), (.006, .86, 'sand', .98), (.009, .50, 'plank', .96), (.012, .22, 'sand', .90)):
                        h.face([p + d * o + side * fat * q * math.cos(TAU * j / 10) + Z * fat * q * math.sin(TAU * j / 10) for j in range(10)], c, l, d, .5)
            if k % 2:
                s.gable_end(w, .05)
        return [Side(w.at(0, 0, .11).to_2d(), w.d.to_2d(), w.L, FOOT) for w in W]

    def cover(s, P, up, long, run, kind, rim=True):
        """มุงผืนเล็ก (เพิง ห้องต่อ หลังคาหน้าต่าง) P(u, v, lift) เหมือน roof()"""
        h, R = s.h, dabs.R
        straw = kind != 'boards'
        thick, edge = (.10, ['sand', 'hay']) if straw else (.05, ['dark'])
        h.face([P(0, 0, .004), P(1, 0, .004), P(1, 1, .004), P(0, 1, .004)], 'hay' if straw else 'door', .58, up, .5)
        h.face([P(0, 0, -thick), P(1, 0, -thick), P(1, 1, -thick), P(0, 1, -thick)], 'timber', .42, -up)
        side = (P(1, 0) - P(0, 0)).normalized()
        down = (P(0, 0) - P(0, 1)).normalized()
        for a, b, o in ((P(0, 0, .03), P(1, 0, .03), down), (P(0, 0, .03), P(0, 1, .03), -side), (P(1, 0, .03), P(1, 1, .03), side)):
            k = max(2, round((b - a).length / .09))
            for i in range(k):
                p, q, t = a.lerp(b, i / k), a.lerp(b, (i + 1) / k), R.uniform(.78, .94)
                h.face([p, q, q - up * (thick + .03), p - up * (thick + .03)], R.choice(edge), [t, t, t * .62, t * .62], o, R.uniform(*WARM))
        if straw:
            rows, n = max(2, round(run / .15)), round(long / .036)
            for k in range(rows):
                for i in range(n):
                    a, b = i / n, (i + 1) / n
                    v0 = (k + R.uniform(-.5, .4)) / rows if k else R.uniform(-.06, .01)
                    v1, m = min(1, (k + 1.6) / rows), max(0, v0) + .30 / rows
                    (color, k2), rnd, high, w = R.choice(s.straw), R.uniform(*WARM), .034 + R.uniform(-.012, .012), (b - a) * .4
                    tone = k2 * (.95 + R.uniform(-.07, .07))
                    c = (a + b) / 2
                    a, b = max(-.004, a - w), min(1.004, b + w)
                    p, q = P(a, m, high * .85), P(b, m, high * .85)
                    h.face([P(c, v0, high), q, p], color, [tone * 1.05, tone, tone], up, rnd)
                    h.face([p, q, P(b, v1, .012), P(a, v1, .012)], color, [tone, tone, tone * .8, tone * .8], up, rnd)
            h.bar(P(.01, .42, .056), P(.99, .42, .056), .015, 'grey', .84, 5)
        else:
            u = 0
            while u < .99:
                w = min(R.uniform(.12, .19) / long, 1 - u)
                w = 1 - u if 1 - u - w < .06 else w
                a, b, lo, t, color = u + .006, u + w - .006, R.uniform(-.04, .0), R.uniform(.74, 1.0), R.choice(['dark', 'dark', 'grey', 'timber'])
                p = [P(a, lo, .036), P(b, lo, .036), P(b, 1, .030), P(a, 1, .030)]
                h.face(p, color, [t * 1.04, t * 1.04, t * .9, t * .9], up, R.random())
                h.face([p[0], p[1], P(b, lo), P(a, lo)], color, t * .6, down, .5)
                u += w
            h.bar(P(.0, .45, .055), P(1, .45, .055), .016, 'dark', .9, 5)

    def lean(s, k, u0, u1, out, kind, is_open, hi=None, lo=.98):
        """ส่วนยื่นจากผนัง k ช่วงสัดส่วน u0 ถึง u1: เพิงโล่งมีเสา หรือห้องเล็กผนังไม้กระดาน"""
        h, R = s.h, dabs.R
        w = h.sides(-s.a, s.a, -s.b, s.b, 0)[k]
        hi = s.eave - .03 if hi is None else hi
        x0, x1 = w.L * u0, w.L * u1
        over = .13
        grade = (hi - lo) / out
        up = (w.n * grade + Z).normalized()
        P = lambda u, v, l=0: w.at(x0 - over + (x1 - x0 + 2 * over) * u, lo - over * grade + (hi - lo + over * grade) * v, (out + over) * (1 - v)) + up * l
        s.cover(P, up, x1 - x0 + 2 * over, (out + over) * math.hypot(1, grade), kind)
        if is_open:
            for x in (x0 + .05, x1 - .05):
                h.limb([w.at(x, -.45, out - .06), w.at(x, lo - .03, out - .06)], [.052, .046], 'timber', 7, .90)
                h.bar(w.at(x, lo - .28, out - .07), w.at(x + (.20 if x < (x0 + x1) / 2 else -.20), lo - .05, out - .07), .026, 'timber', .9, 5)
            h.bar(w.at(x0 - .06, lo - .06, out - .06), w.at(x1 + .06, lo - .06, out - .06), .042, 'timber', .86, 6)
            return
        f = Side(w.at(x0, 0, out).to_2d(), w.d.to_2d(), x1 - x0, 0)
        ends = [Side(w.at(x0, 0, 0).to_2d(), w.n.to_2d(), out, 0), Side(w.at(x1, 0, out).to_2d(), (-w.n).to_2d(), out, 0)]
        for i, q in enumerate([f] + ends):
            top = (lambda x: lo - .04) if i == 0 else (lambda x: hi - .05 - grade * x) if i == 1 else (lambda x: lo - .05 + grade * x)
            h.face([q.at(0, -.45), q.at(q.L, -.45), q.at(q.L, .12), q.at(0, .12)], 'stone', [.5, .5, .7, .7], q.n)
            u = 0
            while u < q.L - .01:
                g = min(R.uniform(.13, .20), q.L - u)
                g = q.L - u if q.L - u - g < .07 else g
                a, b, t = u + .005, u + g - .005, R.uniform(.78, 1.0)
                h.face([q.at(a, .10, .03), q.at(b, .10, .03), q.at(b, top(b), .03), q.at(a, top(a), .03)], R.choice(['plank', 'plank', 'timber']), [t * .86, t * .86, t, t], q.n, R.random())
                u += g
            h.face([q.at(0, .10, .0), q.at(q.L, .10, .0), q.at(q.L, top(q.L), .0), q.at(0, top(0), .0)], 'timber', .35, q.n)
            h.slab(q, -.03, q.L + .03, .08, .17, 0, .065, 'timber', .80)
            for x in (.05, q.L - .05):
                h.slab(q, x - .05, x + .05, .08, top(x), 0, .06, 'timber', .84)
        if x1 - x0 > .8:
            opening(h, Side(f.at(0, 0, .03).to_2d(), f.d.to_2d(), f.L, 0), f.L / 2, .44, .26, .28)

    def chimney(s, k, u, high=.46):
        """ปล่องไฟหินตั้งตรงนอกผนังจั่ว k จุด smoke คือปากปล่อง ให้เกมปล่อยควัน"""
        h = s.h
        w = h.sides(-s.a, s.a, -s.b, s.b, 0)[k]
        p = w.at(w.L * u, 0, .13)
        ridge = s.peak - abs(p.y) * s.rise
        h.block((p.x, p.y, -.45), (.52, .52, 1.20), 'stone', 0, .88)
        for q in h.sides(p.x - .26, p.x + .26, p.y - .26, p.y + .26, 0):
            h.stones(q, .74, 'stone', 12, 0, .8)
        h.chimney(p.x, p.y, .70, ridge + high, .36, 'stone')
        s.smoke = Vector((p.x, p.y, ridge + high + .22))

    def dormer(s, side, u, wide=.50, v=.30):
        """หน้าต่างเล็กโผล่บนหลังคา หลังคาของมันลาดทางเดียวไปชนหลังคาใหญ่"""
        h = s.h
        c = s.roof(side, u, v)
        tall = .42
        back = tall / (s.rise - .32)
        d = Vector((-side, 0, 0))
        f = Side((c - d * wide / 2).to_2d(), d.to_2d(), wide, c.z - .04)
        h.slab(f, 0, wide, 0, tall + .04, -.03, .02, 'plank', .92)
        for e in (0, 1):
            x = f.at(wide * e, 0, 0)
            h.face([x, x + Z * (tall + .04), x - f.n * back + Z * (tall + .04 + back * .32)], 'plank', .84, d * (1 if e else -1))
        a, b = .26, .25
        h.slab(f, wide / 2 - a / 2 - .05, wide / 2 + a / 2 + .05, .09, .09 + b + .07, 0, .045, 'timber', .84)
        h.quad([f.at(wide / 2 - a / 2, .12, .05), f.at(wide / 2 + a / 2, .12, .05), f.at(wide / 2 + a / 2, .12 + b, .05), f.at(wide / 2 - a / 2, .12 + b, .05)], 'glass', .95, f.n)
        h.slab(f, wide / 2 - .013, wide / 2 + .013, .12, .12 + b, .05, .065, 'sand', .98)
        up = (f.n * .32 + Z).normalized()
        P = lambda x, y, l=0: f.at(-.09 + (wide + .18) * x, tall + .06 - .13 * .32 + (back + .17) * .32 * y, .13 - (back + .17) * y) + up * l
        s.cover(P, up, wide + .18, back + .17, s.kind)

    def door(s, w, u, wide=.52, high=.98):
        h, R = s.h, dabs.R
        for d in (-1, 1):
            x, y = sorted((u + d * wide / 2, u + d * (wide / 2 + .10)))
            h.slab(w, x, y, -.04, high + .02, -.05, .07, 'timber', .84)
        h.slab(w, u - wide / 2 - .13, u + wide / 2 + .13, high, high + .08, -.05, .07, 'timber', .90)
        for i in range(3):
            x = u - wide / 2 + wide * i / 3
            h.slab(w, x + .004, x + wide / 3 - .004, 0, high, -.02, .035, 'door', R.uniform(.95, 1.14))
        for v in (.20, .76):
            h.slab(w, u - wide / 2 + .02, u + wide / 2 - .08, v - .025, v + .025, .035, .050, 'iron', .9)
        h.solid(w.at(u + wide * .32, .48, .06), .028, 'gold')
        h.soft = True
        p = w.at(u, 0, .17)
        h.block((p.x, p.y, -.35), (.66, .26, .45), 'stone', 0, 1.06)
        p = w.at(u + .02, 0, .36)
        h.block((p.x, p.y, -.40), (.80, .28, .40), 'stone', 0, 1.0)
        h.soft = False

    def place(s, x, y, turn):
        """หมุนทั้งหลังแล้วส่งออก จุดกลางของชิ้นอยู่ที่ (x, y)"""
        h, m = s.h, Matrix.Rotation(turn, 3, 'Z')
        h.v = [tuple(m @ Vector(p)) for p in h.v]
        h.n = [tuple(m @ Vector(p)) for p in h.n]
        h.done()
        bpy.data.objects[h.name].location = (x, y, 0)
        if s.smoke:
            spot = bpy.data.objects.new('smoke', None)
            spot.location = m @ s.smoke + Vector((x, y, 0))
            bpy.context.scene.collection.objects.link(spot)


def ivy(s, W):
    """เถาวัลย์เล็กๆ ที่มุมขวาหน้าบ้าน"""
    h, R = s.h, dabs.R
    for w, root, lean, tall, much in ((W[0], W[0].L - .08, -.16, 1.02, 60), (W[1], .10, .26, 1.14, 84), (W[1], .26, .30, .66, 34)):
        ph = R.random() * 9
        at = lambda t: (root + lean * t ** 1.5 + .04 * math.sin(t * 7 + ph), -.16 + (tall + .16) * t)
        h.limb([w.at(*at(i / 6), .04) for i in range(7)], [.024, .021, .018, .015, .012, .009, .006], 'timber', 5, .66)
        for i in range(much):
            u, v = at(R.random() ** .8)
            k = .074 * R.uniform(.85, 1.2)
            h.facing_dab(w.at(u + R.gauss(0, .07), v + R.gauss(0, .05), R.uniform(.04, .11)), k, k * .82, 'leaf', R.uniform(.58, 1.04), w.n + Z * .5, False, .25)


def fence(name, pts):
    """รั้วไม้เตี้ย เสาตั้งตรง คานสองแถว (ยกตามพื้นใน house.gdshader)"""
    h, R = House(name), dabs.R
    for a, b in zip(pts, pts[1:]):
        a, b = Vector((*a, 0)), Vector((*b, 0))
        n = max(1, round((b - a).length / .55))
        q = [a.lerp(b, i / n) for i in range(n + 1)]
        for p in q:
            top = .46 + R.uniform(-.03, .05)
            h.limb([p - Z * .25, p + Z * top, p + Z * (top + .05)], [.046, .042, .012], 'timber', 7, R.uniform(.86, 1.02))
        for p, p2 in zip(q, q[1:]):
            for v in (.17, .36):
                h.bar(p + Z * (v + R.uniform(-.02, .02)), p2 + Z * (v + R.uniform(-.02, .02)), .026, 'plank', .96, 6)
    h.done()


def laundry(name, a, b, goods, high=1.12):
    """ราวตากผ้า เสาสองต้นตั้งตรง เชือกหย่อนนิดๆ goods คือผ้าเรียงจากซ้าย: s เสื้อ t กางเกง b ผ้าผืนใหญ่ n ผ้าผืนเล็ก"""
    h, R = House(name), dabs.R
    a, b = Vector((*a, 0)), Vector((*b, 0))
    mid = (a + b) / 2
    a, b = a - mid, b - mid
    d = (b - a).normalized()
    out = Vector((d.y, -d.x, 0))
    for p in (a, b):
        h.limb([p - Z * .30, p + Z * high, p + Z * (high + .10)], [.045, .038, .020], 'timber', 7, .90)
        h.bar(p - out * .20 + Z * (high - .03), p + out * .20 + Z * (high - .03), .024, 'timber', .94, 6)
        # หินก้อนเล็กยันโคนเสา
        for k in range(3):
            q = Matrix.Rotation(TAU * k / 3 + .5, 3, 'Z') @ Vector((.085, 0, 0))
            h.solid(p + q + Z * .01, (.065, .065, .05), 'stone', lambda v, l=R.uniform(.8, 1.0): l * (.74 + .28 * max(0, v.z)), ICO1, .1)
    rope = lambda u, side: a.lerp(b, u) + out * side * .15 + Z * (high - .02 - .10 * math.sin(math.pi * u))
    for side in (-1, 1):
        for i in range(10):
            h.limb([rope(i / 10, side), rope((i + 1) / 10, side)], [.008, .008], 'sand', 4, .9)
    long = (b - a).length
    wide = {'s': .30, 't': .22, 'b': .46, 'n': .20}
    gap = (long - .16 - sum(wide[k] for k in goods)) / (len(goods) + 1)
    u = .08 + gap
    # สีหม่นเป็นหลัก แดงมีแค่ริมผ้า
    dyes = ['plaster', 'shutter', 'bloom', 'plaster', 'sand', 'gold']
    first = R.randrange(6)
    for i, k in enumerate(goods):
        side, w, dye = (1 if i % 2 else -1), wide[k], 'plaster' if k == 'b' else dyes[(first + i) % len(dyes)]
        at = lambda x, y, u=u, side=side: rope((u + x) / long, side) - Z * (y + .01)
        o, l = out * 1.0 + Z * .2, R.uniform(.98, 1.08)

        def piece(x0, x1, y0, y1, cut=0.0, n=3, light=1.0):
            for q in range(n):
                v, v2 = y0 + (y1 - y0) * q / n, y0 + (y1 - y0) * (q + 1) / n
                e, e2 = cut * v, cut * v2
                h.face([at(x0 + e, v), at(x1 - e, v), at(x1 - e2, v2), at(x0 + e2, v2)], dye, l * light, o, [v * 1.2, v * 1.2, v2 * 1.2, v2 * 1.2], 1)
        if k == 's':
            piece(.07, w - .07, 0, .38, -.03, 4)
            for m in (0, 1):
                x = [.0, .075] if m == 0 else [w - .075, w]
                piece(x[0], x[1], .015, .19, 0, 2, .93)
        elif k == 't':
            piece(0, w, 0, .14, 0, 2)
            piece(.0, w / 2 - .012, .14, .46, .02)
            piece(w / 2 + .012, w, .14, .46, .02, 3, .95)
        else:
            drop = .56 if k == 'b' else .28
            piece(0, w, 0, drop, 0, 5 if k == 'b' else 3)
            # ริมผ้าอีกสี
            dye = 'sand' if dye != 'sand' else 'cloth'
            piece(0, w, drop - .05, drop - .015, 0, 1)
        for x in (.03, w - .03) if k != 's' else (.10, w - .10):
            h.block(at(x, .025), (.022, .034, .055), 'timber', math.atan2(d.y, d.x), .8)
        u += w + gap
    h.done()
    bpy.data.objects[name].location = mid


def put(h, x, y, turn=0, size=1.0):
    """จบชิ้นแล้ววางที่ x y หมุน turn องศา"""
    h.done()
    o = bpy.data.objects[h.name]
    o.location, o.rotation_euler, o.scale = (x, y, 0), (0, 0, math.radians(turn)), (size,) * 3


def pale(h):
    """หินทรายอ่อนสีเดียวทั้งชิ้น เลขสุ่มคงที่ house.gdshader จึงไม่ย้อมบางก้อนเป็นฟ้าหรือส้ม"""
    paint = h.face
    h.face = lambda pts, color, lights, norms, rnd=0.0, moves=0.0: paint(pts, color, lights, norms, .42 if color == 'sand' else rnd, moves)
    return h


def well(name, x, y, turn=0, size=.70):
    """บ่อน้ำกลม ก้อนหินสองชั้นครึ่ง หลังคาไม้แผ่นเล็กๆ กับถังแขวน"""
    h, R = pale(House(name)), dabs.R
    for v in (-.14, .08, .29):
        for k in range(11):
            a = TAU * (k + (.5 if v == .08 else 0)) / 11
            cobble(h, (.42 * math.cos(a), .42 * math.sin(a), v + .08), (.125, .135, .125), 'sand', R.uniform(.93, .99), a)
    disc(h, 0, 0, .33, .36, 'glass', .95, 14)
    for x1 in (-.46, .46):
        h.limb([(x1, 0, -.2), (x1, 0, 1.30)], [.050, .044], 'timber', 7, .9)
    h.bar((-.54, 0, 1.06), (.66, 0, 1.06), .036, 'timber', .95, 7)
    h.bar((.66, 0, 1.06), (.66, -.16, .96), .022, 'timber', .9, 6)
    for side in (-1, 1):
        n = Vector((0, side * .62, 1)).normalized()
        for k in range(6):
            a, b, l, c = -.62 + k * .207, -.62 + k * .207 + .195, R.uniform(.76, 1.02), R.choice(['dark', 'dark', 'grey', 'timber'])
            low = .44 + R.uniform(-.02, .02)
            p = [Vector((a, side * low, 1.25)), Vector((b, side * low, 1.25)), Vector((b, 0, 1.53)), Vector((a, 0, 1.53))]
            h.face(p, c, l, n, R.random())
            h.face([q - Z * .045 for q in p], 'timber', .45, -n)
            h.face([p[0], p[1], p[1] - Z * .045, p[0] - Z * .045], c, l * .6, (0, side, 0))
        for e in (-.62, .615):
            h.face([(e, side * .44, 1.25), (e, 0, 1.53), (e, 0, 1.485), (e, side * .44, 1.205)], 'timber', .7, (1 if e > 0 else -1, 0, 0))
    h.bar((-.65, 0, 1.54), (.65, 0, 1.54), .034, 'timber', .9, 6)
    h.limb([(0, 0, 1.05), (0, 0, .82)], [.012, .012], 'sand', 5, .9)
    h.limb([(0, 0, .58), (0, 0, .80)], [.085, .105], 'plank', 9, .95)
    h.limb([(0, 0, .73), (0, 0, .76)], [.107, .109], 'iron', 9, .9)
    disc(h, 0, 0, .79, .09, 'door', .6)
    put(h, x, y, turn, size)


def boxes(name, x, y, turn=0, kind='stack'):
    """ลังไม้กับถังและกระสอบ"""
    h = House(name)
    if kind == 'stack':
        crate(h, -.20, 0, 0, .36, .08)
        crate(h, .22, .03, 0, .33, -.14)
        crate(h, -.02, .02, .37, .27, .35)
        sack(h, .12, -.30, .13)
    else:
        crate(h, -.30, 0, 0, .36, .10)
        h.barrel(.14, .02, .18, .44)
        sack(h, .44, -.04, .14, 'hay')
    put(h, x, y, turn)


def cart(name, x, y, turn=0):
    """รถเข็นสองล้อบรรทุกหญ้า คานวางกับพื้น"""
    h = House(name)
    for v in (-.38, .38):
        q = [Vector((.32 * math.cos(TAU * k / 16), v, .32 + .32 * math.sin(TAU * k / 16))) for k in range(16)]
        for k in range(16):
            h.bar(q[k], q[(k + 1) % 16], .036, 'timber', .95, 6)
        for k in range(0, 16, 4):
            h.bar((0, v, .32), q[k], .026, 'timber', .9, 5)
        h.solid((0, v, .32), .065, 'timber', lambda d: .9)
    h.bar((0, -.44, .32), (0, .44, .32), .038)
    h.block((-.05, 0, .42), (1.05, .58, .06), 'plank', 0, .95)
    for v in (-.29, .29):
        h.block((-.05, v, .48), (1.05, .05, .24), 'plank', 0, .92)
        h.bar((.40, v * .9, .44), (1.20, v * .85, .05), .032, 'timber', .95, 6)
    for e in (-.56, .46):
        h.block((e, 0, .48), (.05, .60, .24), 'plank', 0, .86)
    h.solid((-.20, .02, .66), (.33, .26, .20), 'hay', lambda d: .78 + .28 * d.z, ICO2, .14)
    h.solid((.20, -.02, .64), (.22, .22, .15), 'hay', lambda d: .76 + .28 * d.z, ICO2, .14)
    put(h, x, y, turn, .92)


def table(name, x, y, turn=0):
    """โต๊ะไม้กับม้านั่งสองตัว มีเหยือก ชาม และขนมปัง"""
    h = House(name)
    for v in (-.15, 0, .15):
        h.block((0, v, .44), (1.16, .142, .055), 'plank', 0, dabs.R.uniform(.92, 1.06))
    for u in (-.44, .44):
        for v in (-.15, .15):
            h.block((u, v, -.10), (.07, .07, .54), 'timber', 0, .9)
    for v in (-.43, .43):
        h.block((0, v, .22), (1.06, .19, .05), 'plank', 0, .92)
        for u in (-.40, .40):
            h.block((u, v, -.10), (.07, .14, .32), 'timber', 0, .88)
    h.limb([(-.32, .04, .49), (-.32, .04, .56), (-.32, .04, .64), (-.32, .04, .68)], [.055, .075, .05, .058], 'roof', 9, .95)
    h.limb([(.02, -.05, .49), (.02, -.05, .55)], [.05, .095], 'sand', 10, 1.0)
    h.solid((.34, .03, .53), (.12, .075, .06), 'hay', lambda d: .82 + .25 * d.z, ICO2)
    put(h, x, y, turn, .9)


def campfire(name, x, y):
    """กองไฟวงหินกับท่อนซุงนั่งสองท่อน จุด fire ให้เกมวางเปลวไฟ"""
    h, R = House(name), dabs.R
    for k in range(10):
        a = TAU * k / 10
        cobble(h, (.34 * math.cos(a), .34 * math.sin(a), .03), (R.uniform(.085, .115), R.uniform(.09, .12), R.uniform(.08, .11)), 'stone', R.uniform(.85, 1.1), a)
    disc(h, 0, 0, .025, .30, 'iron', .6, 12)
    for k in range(6):
        a = TAU * k / 6 + .3
        h.limb([(.22 * math.cos(a), .22 * math.sin(a), .04), (-.02 * math.cos(a), -.02 * math.sin(a), .24)], [.05, .036], 'timber', 6, R.uniform(.5, .85))
    for a, long in ((2.5, .34), (.5, .30)):
        c, d = Vector((.74 * math.cos(a), .74 * math.sin(a), .11)), Vector((-math.sin(a), math.cos(a), 0))
        h.limb([c - d * long, c + d * long], [.125, .120], 'plank', 9, .9)
        for e in (-1, 1):
            q, o = c + d * e * (long + .002), Vector((d.y, -d.x, 0))
            for w, color, l in ((.122, 'timber', .85), (.10, 'sand', .92), (.05, 'plank', .9)):
                h.face([q + d * e * (.13 - w) * .05 + (o * math.cos(TAU * k / 9) + Z * math.sin(TAU * k / 9)) * w for k in range(9)], color, l, d * e)
    put(h, x, y)
    spot = bpy.data.objects.new('fire', None)
    spot.location = (x, y, .05)
    bpy.context.scene.collection.objects.link(spot)


def pebbles(lines, loose=(), same=False):
    """หินแบนปูเป็นทางจากถนนถึงประตู lines กับก้อนเล็กหล่นประปราย loose (x y รัศมี จำนวน)"""
    h, R = House('ground_stones'), dabs.R
    if same:
        pale(h)

    def flat(x, y, r):
        light = R.uniform(.96, 1.03) if same else R.uniform(.86, 1.08)
        h.solid((x, y, -.012), (r, r * R.uniform(.68, .92), .045 + r * .12), 'stone' if R.random() < .7 and not same else 'sand', lambda d: light * (.70 + .30 * max(0, d.z)), ICO2 if r > .1 else ICO1, .22, 0, Matrix.Rotation(R.random() * 3, 3, 'Z'), R.random())
    for line in lines:
        side = 1
        for a, b in zip(line, line[1:]):
            a, b = Vector(a), Vector(b)
            n = max(1, round((b - a).length / .30))
            o = Vector((a.y - b.y, b.x - a.x)).normalized()
            for i in range(n):
                p = a.lerp(b, (i + .5) / n) + o * side * R.uniform(.04, .11)
                side = -side
                flat(p.x, p.y, R.uniform(.12, .17))
                if R.random() < .6:
                    q = p - o * side * R.uniform(-.34, -.22)
                    flat(q.x, q.y, R.uniform(.035, .06))
    for x, y, far, count in loose:
        for i in range(count):
            a, d = R.random() * TAU, far * math.sqrt(R.random())
            flat(x + d * math.cos(a), y + d * math.sin(a), R.uniform(.03, .065))
    h.done()


def tree(kind, x, y, size):
    spot = bpy.data.objects.new('tree_' + kind, None)
    spot.location, spot.scale = (x, y, 0), (size,) * 3
    bpy.context.scene.collection.objects.link(spot)


def hut(name, size, walls, roof, at, turn, door=None, panes=(), vine=False, chimney=None, leans=(), dormers=()):
    """กระท่อมหนึ่งหลัง door คือ (ผนัง ระยะ) panes คือหน้าต่าง (ผนัง ระยะ) ผนัง 0 หน้า 1 ขวา 2 หลัง 3 ซ้าย ระยะเป็นสัดส่วนของผนัง
    chimney (ผนัง ระยะ) leans ส่วนยื่น (ผนัง เริ่ม จบ ยื่น โล่งไหม) dormers หน้าต่างบนหลังคา (ด้าน ระยะ)"""
    s = Hut(name, *size)
    s.straw, s.kind = OLD_STRAW if roof == 'old' else STRAW, roof
    s.footing()
    W = s.log_walls() if walls == 'logs' else s.plank_walls()
    s.board_roof() if roof == 'boards' else s.straw_roof()
    if door:
        big = size[0] > 1.4
        s.door(W[door[0]], W[door[0]].L * door[1], .60 if big else .46 if size[0] < .8 else .52, 1.10 if big else .92 if size[0] < .8 else .98)
    for k, u in panes:
        big = size[0] > 1.4
        opening(s.h, W[k], W[k].L * u, .46 if big else .38 if size[2] > 1.25 else .32, .38 if big else .31 if size[0] > .8 else .24, .44 if big else .35 if size[2] > 1.25 else .28)
    for k, u0, u1, out, is_open in leans:
        s.lean(k, u0, u1, out, roof, is_open)
    for side, u in dormers:
        s.dormer(side, u)
    if chimney:
        s.chimney(*chimney)
    if vine:
        ivy(s, W)
    s.place(*at, math.radians(turn))


# ขนาดบ้าน: ครึ่งยาว ครึ่งลึก ชายคาสูง สันสูง
LARGE, MEDIUM, SMALL = (1.62, 1.02, 1.62, 2.66), (1.14, .84, 1.40, 2.20), (.74, .60, 1.24, 1.76)


def plot_b():
    """บ้านใหญ่หลังคาไม้แผ่นมีหน้าต่างบนหลังคาและปล่องไฟ กับกระท่อมเล็กมีเพิงยื่น"""
    dabs.start(23)
    hut('hut_large', LARGE, 'planks', 'boards', (-.86, 1.46), 0, (0, .54), ((0, .20), (0, .84), (1, .5), (2, .25), (2, .72)), False, (3, .5), (), ((-1, .30), (-1, .70)))
    hut('hut_little', SMALL, 'logs', 'straw', (2.00, -.42), -88, (0, .34), ((0, .76), (3, .5)), False, None, ((1, .06, .94, .62, True),))
    fence('fence_left', [(-2.62, -.55), (-2.62, -2.62), (-.75, -2.62)])
    laundry('laundry', (-2.10, -1.25), (-.25, -1.45), 'bsnt')
    tree('fruit', 2.15, 1.95, .60)
    tree('birch', -2.30, -.20, .46)
    cart('cart', .52, -.95, 112)
    boxes('crates', 2.05, -1.46, 0, 'row')
    pebbles([[(-.35, -2.85), (.02, -1.70), (-.45, -.60), (-.72, .12)], [(-.20, -.35), (.55, -.10), (1.22, -.16)]], [(1.1, -1.9, .6, 9), (-1.5, -.5, .6, 6)])


def plot_c():
    """บ้านกลางต่อห้องข้างหลังคาต่ำและมีปล่องไฟ กระท่อมทางขวามีห้องยื่นออกมาหน้าบ้าน"""
    dabs.start(37)
    hut('hut_main', MEDIUM, 'planks', 'straw', (-1.10, 1.60), 0, (0, .66), ((0, .28), (2, .5)), False, (3, .5))
    hut('hut_wing', (.66, .64, 1.20, 1.70), 'planks', 'boards', (.62, 1.72), 0, None, ((0, .52), (2, .5)))
    hut('hut_side', (.90, .70, 1.34, 1.96), 'logs', 'boards', (1.90, -.82), -88, (0, .70), ((0, .30), (2, .5), (3, .5)), False, None, ((1, .10, .90, .58, False),))
    fence('fence_left', [(-2.62, .15), (-2.62, -2.62), (-.95, -2.62)])
    laundry('laundry', (-2.15, .30), (-2.15, -1.40), 'tsbn')
    tree('round', 2.25, 1.80, .62)
    tree('fruit', -2.05, -2.05, .50)
    campfire('campfire', -.55, -1.72)
    table('table', -1.20, -.42, 4)
    pebbles([[(.62, -2.85), (.45, -1.70), (.05, -.75), (-.25, -.05), (-.72, .45)], [(.50, -1.15), (1.05, -1.16)]], [(-.5, -1.6, .8, 10), (-1.6, .2, .5, 6)])


def plot_d():
    """บ้านใหญ่หลังคาฟางเก่ามีเพิงหน้าบ้านและปล่องไฟ กับกระท่อมเล็กสองหลัง"""
    dabs.start(53)
    hut('hut_large', LARGE, 'logs', 'old', (-1.62, .55), 90, (0, .50), ((0, .16), (0, .84), (1, .5), (3, .5), (2, .3), (2, .7)), False, (1, .5), ((0, .33, .67, .60, True),), ((-1, .20), (-1, .80)))
    hut('hut_little', SMALL, 'planks', 'straw', (1.78, 1.90), -3, (0, .36), ((0, .78), (1, .5), (2, .5)), False, None, ((3, .08, .92, .48, False),))
    hut('hut_cross', (.90, .70, 1.34, 1.94), 'planks', 'boards', (1.84, -1.48), 92, (2, .5), ((0, .28), (0, .72), (1, .5), (3, .5)), True)
    fence('fence_front', [(-2.62, -1.75), (-2.62, -2.62), (-.60, -2.62)])
    laundry('laundry', (.62, .32), (2.50, .22), 'nsbt')
    tree('oval', -1.75, -2.05, .46)
    table('table', .32, -.72, 80)
    boxes('crates', -.18, 1.72, 90)
    pebbles([[(.42, -2.85), (.35, -1.80), (-.25, -.85), (-.12, .25)], [(.45, -1.62), (1.02, -1.50)], [(-.05, .10), (.30, .75), (1.20, .95)]], [(.1, .9, .6, 8)])


def plot_a():
    """แปลงแรกที่เจ้าของอนุมัติ"""
    dabs.start(11)
    # หลังใหญ่ ซุงกลม หลังคาฟาง อยู่หลังแปลง หันหน้าออกถนน
    s = Hut('hut_logs', 1.18, .84, 1.40, 2.20)
    s.footing()
    W = s.log_walls()
    s.straw_roof()
    s.door(W[0], .74)
    opening(s.h, W[0], 1.68, .38, .32, .36)
    opening(s.h, W[1], W[1].L / 2, .38, .32, .36)
    opening(s.h, W[2], W[2].L / 2, .38, .32, .36)
    s.chimney(3, .5)
    ivy(s, W)
    s.place(-1.30, 1.55, math.radians(-3))
    # หลังข้าง ไม้กระดาน หลังคาไม้แผ่น ประตูหันเข้าลาน
    s = Hut('hut_boards', 1.05, .78, 1.36, 2.00)
    s.footing()
    W = s.plank_walls()
    s.board_roof()
    s.door(W[0], 1.34)
    opening(s.h, W[0], .52, .38, .32, .36)
    opening(s.h, W[1], W[1].L / 2, .38, .32, .36)
    opening(s.h, W[2], .62, .38, .32, .36)
    opening(s.h, W[2], 1.50, .38, .32, .36)
    opening(s.h, W[3], W[3].L / 2, .38, .32, .36)
    s.place(1.72, .30, math.radians(-90 + 4))
    # หลังเล็ก หลังคาฟาง ริมถนน ประตูหันเข้าลาน
    s = Hut('hut_small', .74, .60, 1.24, 1.76)
    s.footing()
    W = s.plank_walls()
    s.straw_roof()
    s.door(W[0], .48, .46, .92)
    opening(s.h, W[0], 1.10, .34, .24, .28)
    s.lean(1, .08, .92, .46, 'straw', False)
    opening(s.h, W[3], W[3].L / 2, .34, .26, .30)
    opening(s.h, W[2], W[2].L / 2, .34, .26, .30)
    s.place(-1.72, -1.62, math.radians(90 - 3))
    fence('fence_front', [(.55, -2.62), (2.62, -2.62), (2.62, -1.45)])
    fence('fence_back', [(.55, 2.62), (2.62, 2.62), (2.62, 1.95)])
    laundry('laundry', (.45, -1.85), (2.25, -1.95), 'stbn')
    tree('fruit', 1.25, 2.20, .60)
    tree('oval', -2.50, .12, .46)
    boxes('crates', -.30, .48, 4)
    pebbles([[(-.35, -2.85), (-.80, -1.70), (-.85, -.60), (-1.60, .42)], [(-.72, -.02), (.10, .25), (.72, .02)]], [(.1, -1.2, .6, 9)])


def plot_well():
    """บ่อน้ำ 1 ช่อง มีหินแบนรอบๆ"""
    dabs.start(71)
    well('well', 0, .05, 12)
    pebbles([[(.05, -.95), (-.10, -.45)]], [(0, 0, .85, 12)], True)


def court(rings, gate=-math.pi / 2):
    """ลานหินปูเป็นวงรอบบ่อ rings คือรัศมีขอบของแต่ละวง ทุกก้อนเป็นแผ่นแบนมุมมน"""
    h, R = pale(House('ground_court')), dabs.R
    for r0, r1 in zip(rings, rings[1:]):
        n = round(TAU * (r0 + r1) / 2 / .34)
        turn = R.random()
        cuts = [turn + TAU * (i + R.uniform(-.16, .16)) / n for i in range(n)]
        for i in range(n):
            a, b = cuts[i], cuts[(i + 1) % n] + (TAU if i == n - 1 else 0)
            # วงนอกสุดแหว่งบ้าง ให้ลานกลืนกับดิน
            if r1 == rings[-1] and R.random() < .22:
                continue
            g, lo, hi = .014, r0 + .012, r1 - .012 + R.uniform(-.02, .02)
            at = lambda q, t, z: Vector((q * math.cos(t), q * math.sin(t), z))
            da, k = g / lo, .05
            ring = [(lo, a + da + k / lo), (lo, b - da - k / lo), (lo + k, b - da), (hi - k, b - da), (hi, b - da - k / hi), (hi, (a + b) / 2), (hi, a + da + k / hi), (hi - k, a + da), (lo + k, a + da)]
            light, rnd, color, top = R.uniform(.89, .94), 0, 'sand', .045 + R.uniform(-.008, .012)
            mid = at((lo + hi) / 2, (a + b) / 2, 0)
            inner = [at(q, t, 0).lerp(mid, .10) + Z * top for q, t in ring]
            h.face(inner, color, light, Z, rnd)
            for j in range(len(ring)):
                p, q = at(*ring[j], top - .022), at(*ring[(j + 1) % len(ring)], top - .022)
                o = ((p + q) / 2 - mid)
                o.z = 0
                h.face([p, q, inner[(j + 1) % len(ring)], inner[j]], color, light * .90, o.normalized() * .6 + Z, rnd)
                h.face([p, q, q - Z * .10, p - Z * .10], color, light * .55, o, rnd)
    h.done()


def bucket(h, x, y, z=0, full=True):
    h.limb([(x, y, z), (x, y, z + .20)], [.085, .115], 'plank', 10, .95)
    h.limb([(x, y, z + .13), (x, y, z + .155)], [.113, .118], 'iron', 10, .9)
    disc(h, x, y, z + .185, .10, 'glass' if full else 'door', .95 if full else .6, 12)
    arc = [Vector((x + .11 * math.cos(math.pi * i / 6), y, z + .19 + .12 * math.sin(math.pi * i / 6))) for i in range(7)]
    h.limb(arc, [.010] * 7, 'iron', 5, .9)


def plot_commons():
    """บ่อน้ำกลางหมู่บ้าน 2x2 ช่อง ตัวบ่อใหญ่กว่า มีลานหินให้ยืนตักได้หลายคน รางน้ำ ถัง และม้านั่ง"""
    dabs.start(83)
    well('well', 0, 0, 14, 1.0)
    court([.60, .90, 1.20, 1.50, 1.80])
    h = pale(House('trough'))
    for v in (-.17, .17):
        h.block((0, v, 0), (.96, .09, .30), 'sand', 0, 1.0)
    for u in (-.45, .45):
        h.block((u, 0, 0), (.09, .30, .30), 'sand', 0, .97)
    h.quad([(-.42, -.14, .24), (.42, -.14, .24), (.42, .14, .24), (-.42, .14, .24)], 'glass', .95, Z)
    put(h, -1.18, .92, 52)
    h = House('buckets')
    bucket(h, 0, 0)
    bucket(h, .27, .10, 0, False)
    put(h, .62, -.78, 20)
    h = House('bench')
    h.block((0, 0, .24), (.92, .24, .07), 'plank', 0, .98)
    for u in (-.32, .32):
        h.block((u, 0, -.08), (.10, .20, .33), 'timber', 0, .88)
    put(h, 1.18, 1.05, -48)
    pebbles([], [(0, 0, 1.9, 26)], True)


if __name__ == '__main__':
    {'a': plot_a, 'b': plot_b, 'c': plot_c, 'd': plot_d, 'well': plot_well, 'commons': plot_commons}[sys.argv[1]]()
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(sys.argv[2]), export_materials='NONE')
