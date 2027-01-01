"""โรงตัดไม้และโรงหินเลเวล 2 ขนาด 4x4 ช่อง (8x8 หน่วย) ตามภาพที่เจ้าของส่ง (T148) ผังเดียวกันทั้งสองโรง:
บ้านสองชั้น ชั้นล่างก่อหิน ชั้นบนโครงไม้ผนังปูน มีช่องยกของบนหลังคา เพิงหน้าบ้าน โรงยาวด้านหลัง รอก ซุ้มประตูเสาหินแขวนโคม และรั้วรอบมีเสาหินที่มุม
โรงหิน: หลังคาหินชนวนทุกหลัง กองหินตัด แผ่นหิน กองหินดิบ เกวียนหิน / โรงตัดไม้: บ้านหลังคาไม้ทาเขียวมีปีกข้าง เพิงหลังคาไม้เปลือย กองซุง กองไม้แปรรูป
ไม่มีหินขอบแปลง (เจ้าของสั่งไว้) รันจากโฟลเดอร์โปรเจค: python tools/blender/works_level2.py lumber|stone <ไฟล์ออก.glb>
ช่องสี roof: โรงหิน 6b4a35 แผ่นหินน้ำตาล, โรงตัดไม้ 3f7d5c ไม้ทาเขียว"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import stone_yard
from stone_yard import *

STOREY = 1.22
# ผนังปูนสีครีมตามภาพ ช่องสี plaster ของเกมขาวเกินไปกลางแดด
PLASTER = 'sand'


# ---------- หลังคา ----------
def slates(h, P, up, long, run):
    """หินชนวนเรียงสลับแนว ขอบไม่เท่ากันนิดๆ"""
    R = dabs.R
    down, side = (P(0, 0) - P(0, 1)).normalized(), (P(1, 0) - P(0, 0)).normalized()
    h.face([P(0, 0, .004), P(1, 0, .004), P(1, 1, .004), P(0, 1, .004)], 'roof', .44, up, .5)
    rows, wide = max(3, round(run / .155)), .150 / long
    for k in range(rows):
        u = -wide * (.5 if k % 2 else 0)
        while u < .998:
            w = wide * R.uniform(.82, 1.18)
            a, b = max(0, u) + .0012, min(1, u + w) - .0012
            u += w
            if b - a < .02 / long:
                continue
            v0, v1 = (k + R.uniform(-.07, .05)) / rows, min(1, (k + 1.15) / rows)
            t, high, rnd = R.uniform(.78, 1.12) * (.80 if R.random() < .10 else 1), .034 + R.uniform(-.005, .007), R.random()
            p = [P(a, v0, high), P(b, v0, high), P(b, v1, .010), P(a, v1, .010)]
            h.face(p, 'roof', [t * 1.05, t * 1.05, t * .88, t * .88], up, rnd)
            h.face([p[0], p[1], P(b, v0, 0), P(a, v0, 0)], 'roof', t * .5, down, rnd)


def long_boards(h, P, up, long, run, colors, tones):
    """ไม้แผ่นยาวจากชายคาถึงสัน ปลายล่างไม่เท่ากัน"""
    R = dabs.R
    down, side = (P(0, 0) - P(0, 1)).normalized(), (P(1, 0) - P(0, 0)).normalized()
    h.face([P(0, 0, .004), P(1, 0, .004), P(1, 1, .004), P(0, 1, .004)], colors[0], .42, up, .5)
    u = 0
    while u < 1 - .005:
        w = R.uniform(.095, .145) / long
        w = 1 - u if 1 - u - w < .05 / long * 2 else w
        a, b, lo = u + .002, u + w - .002, R.uniform(-.030, .006)
        c, t, rnd, l = R.choice(colors), R.uniform(*tones), R.uniform(.12, .88), .036 + R.uniform(-.008, .010)
        for v0, v1, k0, k1 in ((lo, .30, .90, 1.0), (.30, .70, 1.0, 1.02), (.70, 1.0, 1.02, .92)):
            h.face([P(a, v0, l), P(b, v0, l), P(b, v1, l), P(a, v1, l)], c, [t * k0, t * k0, t * k1, t * k1], up, rnd)
        h.face([P(a, lo, l), P(b, lo, l), P(b, lo, 0), P(a, lo, 0)], c, t * .6, down, rnd)
        for x, e in ((a, -1), (b, 1)):
            h.face([P(x, lo, l), P(x, 1, l), P(x, 1, 0), P(x, lo, 0)], c, t * .5, side * e, rnd)
        for q in range(R.choice([0, 1, 1])):
            x, g, y = a + (b - a) * R.uniform(.2, .8), (b - a) * .07, R.uniform(.05, .45)
            h.face([P(x - g, y, l + .003), P(x + g, y, l + .003), P(x + g * .4, y + .4, l + .003), P(x - g * .4, y + .4, l + .003)], c, t * .68, up, rnd)
        u += w


def cover(h, kind, P, up, long, run):
    if kind == 'slate':
        slates(h, P, up, long, run)
    elif kind == 'green':
        long_boards(h, P, up, long, run, ['roof'], (.74, 1.04))
    else:
        long_boards(h, P, up, long, run, ['timber', 'dark', 'timber', 'plank', 'dark'], (.66, .96))


class Work(Shop):
    """โรงหนึ่งหลัง roofing คือวัสดุมุงของทั้งหลัง"""

    def __init__(s, name, a, b, eave, peak, roofing):
        super().__init__(name, a, b, eave, peak)
        s.roofing = roofing
        pale(s.h)

    def cover(s, P, up, long, run, kind, rim=True):
        h = s.h
        h.face([P(0, 0, -.05), P(1, 0, -.05), P(1, 1, -.05), P(0, 1, -.05)], 'timber', .42, -up)
        side, down = (P(1, 0) - P(0, 0)).normalized(), (P(0, 0) - P(0, 1)).normalized()
        for a, b, o in ((P(0, 0, .03), P(1, 0, .03), down), (P(0, 0, .03), P(0, 1, .03), -side), (P(1, 0, .03), P(1, 1, .03), side)):
            h.face([a, b, b - up * .09, a - up * .09], 'timber', [.86, .86, .62, .62], o, .5)
        cover(h, kind, P, up, long, run)

    def top(s, ends=(0, 1)):
        h = s.h
        long, run = s.length()
        s.skirt(.07, 'timber', (.70, .78, .84))
        ridge = 'timber'
        for d in (-1, 1):
            cover(h, s.roofing, lambda u, v, l=0, d=d: s.roof(d, u, v, l), s.slope(d), long, run)
            low = [s.roof(d, u, .93, .062) for u in (-.010, 1.010)]
            top = [Vector((p.x, 0, s.peak + .10)) for p in low]
            h.face([low[0], low[1], top[1], top[0]], ridge, [.84, .84, .98, .98], s.slope(d), .5)
            h.face([low[0], low[1], low[1] - s.slope(d) * .05, low[0] - s.slope(d) * .05], ridge, .5, Vector((0, d, -.3)), .5)
            for e in ends:
                o = Vector((1 if e else -1, 0, 0))
                p, q = s.roof(d, e, -.02, .042) + o * .012, s.roof(d, e, 1, .042) + o * .012
                h.face([p, q, q - Z * .15, p - Z * .15], 'timber', [.88, .96, .84, .76], o, .5)
                h.face([p, q, q - o * .07, p - o * .07], 'timber', .94, s.slope(d), .5)

    def half_timber(s, z, sides=(0, 1, 2, 3), gables=(1, 3)):
        """ชั้นบนโครงไม้ผนังปูน เสา คาน และไม้ค้ำเฉียง ยื่นจากชั้นล่างนิดหนึ่ง"""
        h = s.h
        out = .05
        W = h.sides(-s.a - out, s.a + out, -s.b - out, s.b + out, z)
        # คานบนต้องอยู่ใต้หลังคา ผนังยื่นออกไปตรงที่หลังคาต่ำลงแล้ว
        tall = s.eave - z - .04 - (out + .05) * s.rise
        for k in sides:
            w = W[k]
            h.sheet(w, s.eave - z - .05 - out * s.rise, PLASTER, (.94, 1.04), 2)
            h.slab(w, -.05, w.L + .05, -.10, .05, -.04, .07, 'timber', .84)
            h.beam(w, (0, tall - .05), (w.L, tall - .05), .10, .050)
            n = max(2, round(w.L / .62))
            for i in range(n + 1):
                u = min(max(w.L * i / n, .05), w.L - .05)
                h.beam(w, (u, 0), (u, tall), .11 if i in (0, n) else .075, .048)
            for x, d in ((.08, 1), (w.L - .08, -1)):
                h.beam(w, (x, tall * .92), (x + d * w.L / n * .80, .08), .070, .040)
        for k in gables:
            w = W[k]
            H = (s.peak - s.eave) * (1 + out / s.b) - .06
            base = tall
            H += s.eave - z - base - .03
            h.face([w.at(0, base), w.at(w.L, base), w.at(w.L / 2, base + H)], PLASTER, [.94, .94, 1.04], w.n, .5)
            h.slab(w, -.02, w.L + .02, base - .05, base + .06, 0, .07, 'timber', .86)
            h.beam(w, (w.L / 2, base), (w.L / 2, base + H - .05), .090, .048)
            for d in (-1, 1):
                h.beam(w, (w.L / 2 + d * w.L * .33, base + .04), (w.L / 2 + d * .04, base + H * .60), .070, .042)
                h.beam(w, (w.L / 2 + d * w.L * .24, base + .04), (w.L / 2 + d * w.L * .24, base + H * .48), .060, .040)
        return W

    def arch(s, w, u, wide=.56, high=.92):
        """ช่องประตูโค้งก่อหิน ประตูไม้เปิดเข้าใน เห็นเป็นเงามืด"""
        h, R = s.h, dabs.R
        r = wide / 2
        curve = [(u + r * math.cos(t), high - r + r * math.sin(t)) for t in (math.pi * k / 8 for k in range(9))]
        h.face([w.at(u - r, 0, .050), w.at(u + r, 0, .050)] + [w.at(x, y, .050) for x, y in curve], 'door', .34, w.n, .5)
        for x in range(3):
            a, b = u - r + wide * x / 3 + .01, u - r + wide * (x + 1) / 3 - .01
            lift = lambda q: high - r + math.sqrt(max(0, r * r - (q - u) ** 2)) - .03
            h.face([w.at(a, 0, .056), w.at(b, 0, .056), w.at(b, lift(b), .056), w.at(a, lift(a), .056)], 'door', R.uniform(.80, .98), w.n, R.random())
        for v in (.20, .56):
            h.slab(w, u - r + .03, u + r - .05, v - .02, v + .02, .056, .070, 'iron', .9)
        h.solid(w.at(u + r * .6, .42, .075), .024, 'gold')
        for d in (-1, 1):
            for i in range(4):
                v = (high - r) * i / 4
                x, y = sorted((u + d * r, u + d * (r + (.15 if i % 2 else .11))))
                h.slab(w, x, y, v + .005, v + (high - r) / 4 - .005, 0, .085, 'stone', R.uniform(.94, 1.12))
        for i in range(8):
            t0, t1 = math.pi * i / 8 + .03, math.pi * (i + 1) / 8 - .03
            q = [(u + k * math.cos(t), high - r + k * math.sin(t)) for k, t in ((r, t0), (r + .14, t0), (r + .14, t1), (r, t1))]
            l = R.uniform(.96, 1.14)
            h.face([w.at(x, y, .085) for x, y in q], 'stone', l, w.n)
            h.face([w.at(*q[1], .085), w.at(*q[2], .085), w.at(*q[2], 0), w.at(*q[1], 0)], 'stone', l * .8, w.d * math.cos((t0 + t1) / 2) + Z * math.sin((t0 + t1) / 2))

    def loft(s, side, u, wide=.60):
        """ช่องยกของขึ้นห้องใต้หลังคา จั่วเล็กหันออกด้าน side"""
        h = s.h
        c = s.roof(side, u, .10)
        d = Vector((-side, 0, 0))
        tall, rise = .50, .34
        f = Side((c - d * wide / 2).to_2d(), d.to_2d(), wide, c.z - .10)
        back = (tall + .10 + rise) / s.rise + .12
        h.face([f.at(0, 0), f.at(wide, 0), f.at(wide, tall), f.at(wide / 2, tall + rise), f.at(0, tall)], PLASTER, 1.0, f.n, .5)
        for e in (0, 1):
            x = f.at(wide * e, 0)
            h.face([x, x + Z * tall, x - f.n * back + Z * tall, x - f.n * back], PLASTER, .84, d * (1 if e else -1), .5)
            h.beam(f, (wide * e + (.04 if e == 0 else -.04), 0), (wide * e + (.04 if e == 0 else -.04), tall), .08, .03)
        h.quad([f.at(.13, .06, .02), f.at(wide - .13, .06, .02), f.at(wide - .13, tall + .04, .02), f.at(.13, tall + .04, .02)], 'door', .26, f.n, .5)
        h.beam(f, (.06, .05), (wide - .06, .05), .08, .05)
        h.beam(f, (.06, tall + .05), (wide - .06, tall + .05), .07, .05)
        # บานเปิดค้าง
        q = f.at(wide - .12, .08, .02)
        h.face([q, q + f.n * .22 + d * .08, q + f.n * .22 + d * .08 + Z * .42, q + Z * .42], 'plank', .92, d, .5)
        h.face([q, q + f.n * .22 + d * .08, q + f.n * .22 + d * .08 + Z * .42, q + Z * .42], 'plank', .74, -d, .5)
        for e in (-1, 1):
            half = wide / 2 + .10
            up = (d * e * rise + Z * (wide / 2)).normalized()
            drop = rise / (wide / 2)
            P = lambda a, v, l=0, e=e: f.at(wide / 2 + e * half * (1 - v), tall + rise + .03 - half * drop * (1 - v), .13 - (back + .10) * (a if e > 0 else 1 - a)) + up * l
            s.cover(P, up, back + .10, half * math.hypot(1, drop), s.roofing)
        h.bar(f.at(wide / 2, tall + rise + .07, .16), f.at(wide / 2, tall + rise + .07, -back), .034, 'timber', .96, 6)
        # คานรอกเล็กยื่นเหนือช่อง
        h.bar(f.at(wide / 2, tall + rise - .10, -.05), f.at(wide / 2, tall + rise - .10, .34), .030, 'timber', .90, 6)
        h.limb([f.at(wide / 2, tall + rise - .12, .30), f.at(wide / 2, .22, .30)], [.010, .010], 'sand', 5, .86)
        h.limb([f.at(wide / 2, .24, .30), f.at(wide / 2, .16, .30)], [.026, .020], 'iron', 6, .8)

    def posts(s, across=(0, 1), wall=None, braces=True):
        """เพิงโล่ง เสามุมและเสากลางตามแนวสัน คานรอบ จั่วเห็นโครง wall คือด้านที่มีกำแพงหินเตี้ย"""
        h = s.h
        n = max(1, round(2 * s.a / 1.25))
        xs = [-s.a + .07 + (2 * s.a - .14) * i / n for i in range(n + 1)]
        for y in (-s.b + .07, s.b - .07):
            for i, x in enumerate(xs):
                h.soft = True
                h.block((x, y, -.45), (.12, .12, .45 + s.eave - .02), 'timber', 0, .86)
                h.soft = False
                h.block((x, y, -.30), (.19, .19, .38), 'stone', 0, 1.0)
                if braces:
                    for d in (-1, 1):
                        if 0 <= i + d <= n:
                            h.bar((x, y, s.eave - .36), (x + d * .26, y, s.eave - .06), .026, 'timber', .90, 5)
            h.bar((-s.a - .10, y, s.eave - .05), (s.a + .10, y, s.eave - .05), .052, 'timber', .88, 6)
        for e in across:
            x = (-1, 1)[e] * s.a
            h.bar((x, -s.b - .06, s.eave - .04), (x, s.b + .06, s.eave - .04), .052, 'timber', .86, 6)
            h.bar((x, 0, s.eave - .04), (x, 0, s.peak - .06), .040, 'timber', .90, 6)
            for d in (-1, 1):
                h.bar((x, d * s.b * .62, s.eave), (x, d * .03, s.eave + (s.peak - s.eave) * .60), .028, 'timber', .90, 5)
                h.bar((x, d * s.b, s.eave - .08), (x, 0, s.peak - .13), .034, 'timber', .84, 5)
        for k in wall or ():
            w = h.sides(-s.a, s.a, -s.b, s.b, 0)[k]
            masonry(h, w, .52)
            inner = Side(w.at(w.L, 0, -.14).to_2d(), (-w.d).to_2d(), w.L, 0)
            masonry(h, inner, .52)
            h.slab(w, -.03, w.L + .03, .50, .58, -.17, .05, 'stone', 1.06)

    def finish(s, x, y, turn):
        """จมจุดกลางแล้ววาง เหมือน put()"""
        h = s.h
        h.v = [(a, b, c + SINK) for a, b, c in h.v]
        s.place(x, y, math.radians(turn))
        bpy.data.objects[h.name].location.z = -SINK


# ---------- บ้าน ----------
def house(roofing, lean_kind):
    s = Work('house', 1.06, .98, 2.24, 3.26, roofing)
    h = s.h
    homestead.FOOT = 0
    W = h.sides(-s.a, s.a, -s.b, s.b, 0)
    for w in W:
        masonry(h, w, STOREY, .16)
    U = s.half_timber(STOREY)
    s.top()
    s.arch(W[0], .48)
    for w, u in ((U[3], s.b + .05), (U[1], s.b + .05), (U[0], 1.78), (U[2], .48)):
        pane(h, Side(w.at(0, 0, .03).to_2d(), w.d.to_2d(), w.L, w.z), u, .26, .36, .38)
    s.loft(-1, .27)
    s.stack(2, .60, .10)
    # เพิงไม้หลังบ้านเก็บฟืนและถัง
    s.lean(1, .06, .94, .44, lean_kind, True, 1.16, .84)
    y = s.a + .22
    for i in range(3):
        h.barrel(y, -.62 + i * .40, .15, .40)
    s.finish(-2.28, 1.98, 90)


def wing():
    """ปีกข้างบ้านโรงตัดไม้ ชั้นล่างหิน ชั้นบนโครงไม้"""
    s = Work('wing', .60, .66, 2.02, 2.78, 'green')
    h = s.h
    homestead.FOOT = 0
    W = h.sides(-s.a, s.a, -s.b, s.b, 0)
    for k in (0, 1, 2):
        masonry(h, W[k], STOREY - .10, .16)
    U = s.half_timber(STOREY - .10, (0, 1, 2), (1,))
    s.top((1,))
    pane(h, Side(U[0].at(0, 0, .03).to_2d(), U[0].d.to_2d(), U[0].L, U[0].z), .66, .24, .32, .34)
    pane(h, Side(U[2].at(0, 0, .03).to_2d(), U[2].d.to_2d(), U[2].L, U[2].z), .60, .24, .32, .34)
    s.arch(W[0], .66, .62, .84)
    s.finish(-.74, 2.42, 0)


def front_shed(roofing, goods):
    """เพิงช่างหน้าบ้าน จั่วหันหน้าแปลง มีเพิงซ้อนด้านขวา"""
    s = Work('shed_front', .84, .80, 1.24, 1.94, roofing)
    h = s.h
    homestead.FOOT = 0
    s.posts((0, 1))
    s.top()
    s.lean(0, .10, .84, .52, roofing, True, 1.16, .92)
    # โต๊ะและของด้านใน (ก่อนหมุน: -x คือหน้าแปลง)
    h.block((.30, .42, .46), (.84, .34, .06), 'plank', 0, .88)
    for x in (-.02, .62):
        h.block((x, .42, 0), (.07, .26, .46), 'timber', 0, .76)
    goods(h)
    s.finish(-2.42, -.42, 90)


def long_shed(roofing, x, a, goods):
    """โรงยาวด้านหลัง สันขนานขอบแปลง กำแพงเตี้ยด้านหลัง"""
    s = Work('shed_long', a, .62, 1.22, 1.78, roofing)
    s.posts((1,), (2,))
    s.top()
    goods(s.h, s)
    s.finish(x, 2.62, 0)


# ---------- ลาน ----------
def pier(h, x, y, wide, tall):
    """เสาหินก่อ มีแผ่นปิดหัว"""
    for w in h.sides(x - wide / 2, x + wide / 2, y - wide / 2, y + wide / 2, 0):
        masonry(h, w, tall, .13, (.13, .22))
    h.soft = True
    h.block((x, y, tall - .01), (wide + .12, wide + .12, .08), 'stone', 0, 1.10)
    h.soft = False


def corners(spots):
    h = House('fence_piers')
    for x, y in spots:
        pier(h, x, y, .24, .56)
    h.done()


def gateway(x, y):
    """ซุ้มประตู เสาไม้ตั้งบนแท่นหิน คานขวางมีค้ำ แขวนโคมสูงพ้นหัวคน"""
    h = House('gate')
    for e in (-1, 1):
        pier(h, e * .78, 0, .25, .56)
        pier(h, e * 1.10, 0, .24, .66)
        h.soft = True
        h.block((e * .78, 0, .60), (.14, .14, 1.20), 'timber', 0, .90)
        h.soft = False
        h.bar((e * .76, 0, 1.36), (e * .44, 0, 1.73), .038, 'timber', .92, 6)
    h.soft = True
    h.block((0, 0, 1.74), (1.96, .15, .15), 'timber', 0, .94)
    h.soft = False
    h.limb([(0, 0, 1.74), (0, 0, 1.62)], [.010, .010], 'iron', 5, .8)
    h.block((0, 0, 1.59), (.15, .15, .035), 'iron', 0, .8)
    h.block((0, 0, 1.42), (.11, .11, .17), 'gold', 0, 1.1)
    for a in (-1, 1):
        for b in (-1, 1):
            h.bar((a * .06, b * .06, 1.40), (a * .06, b * .06, 1.60), .010, 'iron', .8, 4)
    h.block((0, 0, 1.39), (.15, .15, .03), 'iron', 0, .8)
    put(h, x, y)


def paving(spots):
    """แผ่นหินปูลานที่คนเดินบ่อย บางแผ่นห่างกันเห็นดิน"""
    h, R = House('ground_paving'), dabs.R
    done = []
    for cx, cy, far, count in spots:
        for i in range(count * 6):
            if count <= 0:
                break
            a, d, r = R.random() * TAU, far * math.sqrt(R.random()), R.uniform(.12, .21)
            x, y = cx + d * math.cos(a), cy + d * math.sin(a) * .8
            if any((x - p) ** 2 + (y - q) ** 2 < (r + k) ** 2 * .86 for p, q, k in done):
                continue
            done.append((x, y, r))
            count -= 1
            n, t, l = R.choice([5, 6, 6, 7]), R.random() * TAU, R.uniform(.84, 1.06)
            ring = [Vector((x + r * R.uniform(.82, 1.08) * math.cos(t + TAU * k / n), y + r * R.uniform(.82, 1.08) * math.sin(t + TAU * k / n), .020)) for k in range(n)]
            c = Vector((x, y, .020))
            h.face([c.lerp(p, .93) for p in ring], 'stone', l, Z)
            for p, q in zip(ring, ring[1:] + ring[:1]):
                h.face([p - Z * .03, q - Z * .03, c.lerp(q, .93), c.lerp(p, .93)], 'stone', l * .74, ((p + q) / 2 - c).normalized() + Z * .6)
    h.done()


def lumber(name, x, y, turn, wide, rows, long=1.25):
    """ไม้แปรรูปเรียงเป็นตั้ง มีไม้คั่น"""
    h, R = pale(House(name)), dabs.R
    t, w = .068, .135
    for u in (-long * .32, long * .32):
        h.block((u, 0, -.06), (.09, wide * w + .04, .12), 'timber', 0, .8)
    for k in range(rows):
        z = .06 + k * (t + (.0)) + (k // 3) * .030
        for i in range(wide):
            j = R.uniform(-.035, .035)
            h.block((j, (i - (wide - 1) / 2) * w, z), (long + R.uniform(-.05, .05), w - .012, t - .007), *R.choice([('plank', 0, R.uniform(1.0, 1.2)), ('plank', 0, R.uniform(.9, 1.1)), ('sand', 0, R.uniform(.88, 1.04))]))
        if k % 3 == 2 and k < rows - 1:
            for u in (-long * .32, long * .32):
                h.block((u, 0, z + t - .004), (.05, wide * w + .05, .034), 'timber', 0, .84)
    put(h, x, y, turn)


def slab_stack(name, x, y, turn):
    """แผ่นหินตั้งเรียงพิงกันบนไม้รอง"""
    h, R = House(name), dabs.R
    for v in (-.36, .36):
        h.block((0, v, -.06), (.74, .10, .13), 'timber', 0, .82)
    for k in range(2):
        for i in range(4):
            dressed(h, ((i - 1.5) * .165 + R.uniform(-.01, .01), R.uniform(-.02, .02), .07 + k * .21), (.145, 1.05, .20), R.uniform(-.015, .015), 1.04)
    put(h, x, y, turn)


def log_rack(name, x, y, turn):
    """แคร่ไม้มีท่อนซุงพาดรอเลื่อย"""
    h = House(name)
    for u in (-.34, .34):
        for e in (-1, 1):
            h.bar((u, e * .24, -.10), (u, e * .15, .34), .032, 'timber', .88, 6)
        h.bar((u, -.26, .30), (u, .26, .30), .036, 'timber', .86, 6)
    log(h, (-.60, -.09, .42), (.62, -.10, .42), .095, 10, scars=2)
    log(h, (-.56, .10, .42), (.58, .09, .42), .088, 10, scars=2)
    put(h, x, y, turn)


def hung_logs(h, x, base):
    """มัดซุงใต้ตะขอรอก"""
    for v, z in ((-.10, .10), (.10, .10), (0, .26)):
        log(h, (x - .52, v, base + z), (x + .52, v, base + z), .100, 10, scars=1)
    for u in (-.24, .24):
        ring = [Vector((x + u, v, base + z)) for v, z in ((-.22, .10), (-.10, -.02), (.10, -.02), (.22, .10), (.07, .375), (-.07, .375), (-.22, .10))]
        for p, q in zip(ring, ring[1:]):
            h.bar(p, q, .014, 'dark', .8, 5)
        h.bar((x + u, 0, base + .37), (x, 0, base + .60), .011, 'dark', .9, 5)


def yard2(kind):
    dabs.start(148)
    stone = kind == 'stone'
    roofing, shed = ('slate', 'slate') if stone else ('green', 'wood')
    house(roofing, 'wood')

    def front_goods(h):
        if stone:
            dressed(h, (.10, .42, .52), (.26, .22, .16), .2)
            mallet(h, (.48, .42, .56), 1.2)
            h.barrel(.52, -.40, .15, .40)
        else:
            for i in range(3):
                h.block((.30, .34 + i * .09, .52 + .0), (.70, .075, .05), 'sand', 0, .96)
            h.barrel(.52, -.40, .15, .40)

    def long_goods(h, s):
        for i in range(round(s.a * 2 / .62)):
            x = -s.a + .38 + i * .60
            if stone:
                for q in range(4):
                    rock(h, (x + dabs.R.uniform(-.16, .16), .18 + dabs.R.uniform(-.12, .14), .12 + .10 * (q % 2)), (.17, .15, .14), 1.0, q * 1.3)
            else:
                for q, z in ((-.13, .11), (.13, .11), (0, .32)):
                    log(h, (x + q, -.05, z), (x + q, .42, z), .115, 9)

    front_shed(shed, front_goods)
    if stone:
        long_shed(shed, -.16, 1.04, long_goods)
    else:
        wing()
        long_shed(shed, .66, .76, long_goods)
    bench('bench_tools', -2.42, -1.56, 3, 'tools')
    bench('bench_slab', .05, .95, 14, 'slab' if stone else 'tools')
    bench('bench_block', .95, -1.35, 26, 'block' if stone else 'tools')
    crane(1.45, .42, 38, None if stone else hung_logs)
    handcart(-2.12, -2.66, 30)
    crates(-3.10, -2.80, 20)
    if stone:
        block_stump(-.55, -1.45, 20)
        pile('pile_big', 2.98, -.92, 90, (3, 2, 1), (.44, .34, .28))
        pile('pile_small', 2.92, -2.72, 90, (2, 2), (.38, .32, .27))
        slab_stack('pile_slabs', 2.98, .72, 0)
        boulders(2.86, 2.74)
        loaded_wagon(1.50, 2.66, -88)
        rubble([(.45, -.35, .9, 40), (-.60, -1.45, .6, 26), (1.05, -1.45, .6, 22), (2.1, 1.6, .5, 12)])
    else:
        sawhorse(-.50, -1.45, 24)
        log_rack('log_rack', 1.60, -2.55, 32)
        timber_pile(2.45, 2.55, 90)
        lumber('boards_a', 3.00, .62, 90, 6, 9)
        lumber('boards_b', 3.00, -.98, 90, 6, 12)
        lumber('boards_c', 3.00, -2.58, 90, 6, 9)
        litter([(-.50, -1.60, .7, 46), (.95, -1.45, .6, 34), (1.6, -2.55, .6, 20), (.3, -.2, .9, 24)])
    paving([(.35, -.10, 1.25, 40), (0, -2.60, .75, 18), (-.60, 1.00, .45, 7)])
    gateway(0, -3.62)
    f = 3.64
    fence('fence_left', [(-1.24, -f + .02), (-f, -f + .02), (-f, f)])
    fence('fence_back', [(-f, f), (f, f), (f, 2.00)])
    fence('fence_right', [(f, .80 if not stone else .40), (f, -f + .02), (1.24, -f + .02)])
    corners([(-f, -f + .02), (f, -f + .02), (-f, f), (f, f)])
    bush('bush_a', -3.28, .62, .18)
    bush('bush_b', -3.20, -1.30, .17)


if __name__ == '__main__':
    yard2(sys.argv[1])
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(sys.argv[2]), export_materials='NONE')
