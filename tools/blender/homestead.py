"""แปลงบ้าน 3x3 ช่อง (6x6 หน่วย) ของเจ้าของ (T137): กระท่อมไม้เล็กๆ สองสามหลังหันเข้าหาลานดิน หลังคาจั่วตรงฟางปนไม้แผ่น รั้วไม้เตี้ยเป็นช่วงสั้น ราวตากผ้า มีสี่แปลงที่จัดไม่เหมือนกัน
ต้นไม้เป็นจุดเปล่าชื่อ tree_<ชนิด> ขนาดคือ scale เกมเอาต้นไม้ของตัวเอง (p_<ชนิด>) มาวางตรงนั้น
รันจากโฟลเดอร์โปรเจค: python tools/blender/homestead.py <a|b|c|d> <ไฟล์ออก.glb>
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
        s.straw = STRAW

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


def tree(kind, x, y, size):
    spot = bpy.data.objects.new('tree_' + kind, None)
    spot.location, spot.scale = (x, y, 0), (size,) * 3
    bpy.context.scene.collection.objects.link(spot)


def hut(name, size, walls, roof, at, turn, door=None, panes=(), vine=False):
    """กระท่อมหนึ่งหลัง door คือ (ผนัง ระยะ) panes คือหน้าต่าง (ผนัง ระยะ) ผนัง 0 หน้า 1 ขวา 2 หลัง 3 ซ้าย ระยะเป็นสัดส่วนของผนัง"""
    s = Hut(name, *size)
    s.straw = OLD_STRAW if roof == 'old' else STRAW
    s.footing()
    W = s.log_walls() if walls == 'logs' else s.plank_walls()
    s.board_roof() if roof == 'boards' else s.straw_roof()
    if door:
        s.door(W[door[0]], W[door[0]].L * door[1])
    for k, u in panes:
        opening(s.h, W[k], W[k].L * u, .38 if size[2] > 1.25 else .30, .31, .35 if size[2] > 1.25 else .30)
    if vine:
        ivy(s, W)
    s.place(*at, math.radians(turn))


def plot_b():
    """สองหลัง: บ้านซุงยาวหลังคาฟางเก่าทางซ้าย กระท่อมหลังคาฟางใหม่ด้านใน ลานกว้าง"""
    dabs.start(23)
    hut('hut_long', (1.34, .84, 1.42, 2.26), 'logs', 'old', (-1.74, .62), 92, (0, .40), ((0, .74), (1, .5), (2, .28), (2, .70), (3, .5)))
    hut('hut_new', (1.02, .76, 1.34, 1.98), 'planks', 'straw', (1.48, 1.72), -4, (0, .32), ((0, .72), (1, .5), (2, .5)))
    fence('fence_left', [(-2.62, -1.35), (-2.62, -2.62), (-.75, -2.62)])
    fence('fence_right', [(2.62, .25), (2.62, -2.62), (1.55, -2.62)])
    laundry('laundry', (-.35, -1.35), (1.55, -1.05), 'bsnt')
    tree('fruit', 2.00, -1.95, .62)
    tree('birch', -.22, 2.45, .62)


def plot_c():
    """บ้านยาวสองระดับด้านใน (ตัวบ้านกับห้องต่อหลังคาต่ำ) กระท่อมหลังคาไม้แผ่นทางขวา"""
    dabs.start(37)
    hut('hut_main', (1.12, .84, 1.42, 2.24), 'planks', 'straw', (-1.28, 1.60), 0, (0, .66), ((0, .28), (3, .5), (2, .5)))
    hut('hut_wing', (.66, .64, 1.20, 1.70), 'planks', 'boards', (.42, 1.72), 0, None, ((0, .52), (2, .5)))
    hut('hut_side', (.96, .70, 1.34, 1.96), 'logs', 'boards', (1.86, -1.02), -87, (0, .66), ((0, .28), (1, .5), (2, .5), (3, .5)), True)
    fence('fence_left', [(-2.62, .15), (-2.62, -2.62), (-.95, -2.62)])
    laundry('laundry', (-2.20, -.45), (-.35, -.62), 'tsbn')
    tree('round', 2.20, 1.75, .66)
    tree('fruit', -2.00, -1.95, .50)


def plot_d():
    """สามหลังล้อมลาน: สองหลังริมถนน อีกหลังอยู่ด้านใน"""
    dabs.start(53)
    hut('hut_street', (.90, .68, 1.32, 1.92), 'planks', 'old', (-1.74, -1.66), 3, (0, .34), ((0, .74), (1, .5), (3, .5), (2, .5)))
    hut('hut_cross', (.98, .74, 1.34, 2.00), 'logs', 'straw', (1.66, -1.42), 93, (2, .5), ((0, .30), (0, .72), (1, .5), (3, .5)))
    hut('hut_back', (1.16, .80, 1.38, 2.08), 'planks', 'boards', (.10, 1.72), -2, (0, .36), ((0, .74), (1, .5), (3, .5), (2, .3), (2, .7)))
    fence('fence_left', [(-2.62, .05), (-2.62, 2.62), (-1.75, 2.62)])
    fence('fence_right', [(2.62, .55), (2.62, 2.62), (1.85, 2.62)])
    laundry('laundry', (-2.02, 1.35), (-2.02, -.28), 'nsbt')
    tree('oval', 2.12, 1.15, .60)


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
    opening(s.h, W[3], W[3].L / 2, .38, .32, .36)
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
    s = Hut('hut_small', .84, .66, 1.32, 1.94)
    s.footing()
    W = s.plank_walls()
    s.straw_roof()
    s.door(W[0], .58)
    opening(s.h, W[0], 1.24, .38, .28, .34)
    opening(s.h, W[3], W[3].L / 2, .38, .30, .34)
    opening(s.h, W[2], W[2].L / 2, .38, .30, .34)
    s.place(-1.72, -1.52, math.radians(90 - 3))
    fence('fence_front', [(.55, -2.62), (2.62, -2.62), (2.62, -1.45)])
    fence('fence_back', [(.55, 2.62), (2.62, 2.62), (2.62, 1.95)])
    laundry('laundry', (.45, -1.85), (2.25, -1.95), 'stbn')
    tree('fruit', 1.25, 2.20, .60)
    tree('oval', -2.50, .12, .46)


if __name__ == '__main__':
    {'a': plot_a, 'b': plot_b, 'c': plot_c, 'd': plot_d}[sys.argv[1]]()
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(sys.argv[2]), export_materials='NONE')
