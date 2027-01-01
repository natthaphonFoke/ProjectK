"""โรงหิน 4x4 ช่อง (8x8 หน่วย เดิม 3x3 เจ้าของเลือกขนาดใหม่) ตามภาพที่เจ้าของส่ง (T146): โรงช่างก่อหินเปิดโล่งด้านหน้ากับด้านซ้าย หลังคาไม้แผ่นสีน้ำตาล มีเพิงยื่นและปล่องไฟหลังโรง
รอกไม้ยกก้อนหิน กองหินตัด กองหินดิบ เกวียนบรรทุกหิน รถเข็น โต๊ะสกัด ตอไม้ เศษหิน และรั้วไม้ ไม่มีหินขอบแปลง (เจ้าของสั่งไว้กับโรงตัดไม้)
รันจากโฟลเดอร์โปรเจค: python tools/blender/stone_yard.py <ไฟล์ออก.glb>
สีหลังคาที่ออกแบบไว้คือ 6a5f42 ไม้เก่าสีน้ำตาล ห้ามติดแดง (เจ้าของย้ำว่าเป็นหลังคาไม้) (ช่องสี roof)
ชื่อชิ้นใช้กติกาเดียวกับ homestead.py และ lumber_camp.py หน้าโรงหันไป -Y"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lumber_camp
from lumber_camp import *

GROUND = .08
WALL = .15


def shingles(h, P, up, long, run, row=.30):
    """ไม้แผ่นสั้นซ้อนเป็นแถว P(u, v, lift) เหมือน Hut.roof"""
    R = dabs.R
    down = (P(0, 0) - P(0, 1)).normalized()
    side = (P(1, 0) - P(0, 0)).normalized()
    h.face([P(0, 0, .004), P(1, 0, .004), P(1, 1, .004), P(0, 1, .004)], 'timber', .40, up, .5)
    rows = max(3, round(run / row))
    for k in range(rows):
        u = -R.uniform(0, .09) / long
        while u < .998:
            w = R.uniform(.065, .125) / long
            a, b = max(0, u) + .0015, min(1, u + w) - .0015
            u += w
            if b - a < .02 / long:
                continue
            v0, v1 = (k + (R.uniform(-.20, .12) if k else R.uniform(-.14, .02))) / rows, min(1, (k + 1.25) / rows)
            t, high, c, rnd = R.uniform(.72, 1.18), .050 + R.uniform(-.008, .012), R.choice(['roof', 'roof', 'roof', 'roof', 'dark']), R.random()
            p = [P(a, v0, high), P(b, v0, high), P(b, v1, .014), P(a, v1, .014)]
            h.face(p, c, [t * 1.04, t * 1.04, t * .84, t * .84], up, rnd)
            h.face([p[0], p[1], P(b, v0, high - .045), P(a, v0, high - .045)], c, t * .50, down, rnd)
            # ร่องลายไม้ตามยาว
            for q in range(R.choice([1, 1, 2])):
                x, g = a + (b - a) * R.uniform(.2, .8), (b - a) * .07
                y0, y1 = v0 + (v1 - v0) * R.uniform(0, .25), v0 + (v1 - v0) * R.uniform(.5, .85)
                l = lambda v: high + (.014 - high) * (v - v0) / (v1 - v0) + .003
                h.face([P(x - g, y0, l(y0)), P(x + g, y0, l(y0)), P(x + g * .4, y1, l(y1)), P(x - g * .4, y1, l(y1))], c, t * .66, up, rnd)
            for x, e in ((a, -1), (b, 1)):
                h.face([P(x, v0, high), P(x, v1, .014), P(x, v1, 0), P(x, v0, high - .045)], c, t * .52, side * e, rnd)


def masonry(h, q, tall, row=.15, wide=(.22, .40), base=0.0):
    """ผนังหินก่อ แถวเหลื่อมกัน ยื่นออกมาไม่เท่ากัน q คือด้านของผนัง"""
    R = dabs.R
    h.quad([q.at(0, base - .4), q.at(q.L, base - .4), q.at(q.L, tall), q.at(0, tall)], 'stone', .44, q.n, .42)
    n = max(1, round((tall - base) / row))
    for i in range(n):
        v0, v1 = base + (tall - base) * i / n, base + (tall - base) * (i + 1) / n
        u = 0
        while u < q.L - .01:
            k = min(R.uniform(*wide) * (.6 if u == 0 and i % 2 else 1), q.L - u)
            k = q.L - u if q.L - u - k < .10 else k
            h.slab(q, u + .006 - (.02 if u == 0 else 0), u + k - .006 + (.02 if u + k > q.L - .01 else 0), v0 + .006 - (.30 if i == 0 else 0), v1 - .006, 0, .030 + R.uniform(-.008, .012), 'stone', R.uniform(.76, 1.04))
            u += k


def rock(h, c, r, light=1.0, turn=0.0):
    """หินดิบเหลี่ยมใหญ่ แต่ละหน้าแบน"""
    R = dabs.R
    c, r = Vector(c), Vector(r)
    vs, fs = ICO2
    o = Vector((R.random() * 9, R.random() * 9, R.random() * 9))
    m = Matrix.Rotation(turn, 3, 'Z')
    # เฉือนเป็นหน้าตัดไม่กี่หน้า
    cuts = [(Vector((R.gauss(0, 1), R.gauss(0, 1), R.gauss(.2, .8))).normalized(), R.uniform(.68, .86)) for _ in range(11)]
    pos = []
    for d in vs:
        d = d.copy()
        for n, k in cuts:
            over = d.dot(n) - k
            if over > 0:
                d -= n * over
        pos.append(c + m @ Vector((d.x * r.x, d.y * r.y, d.z * r.z)) * 1.12)
    for f in fs:
        p = [pos[i] for i in f]
        n = (p[1] - p[0]).cross(p[2] - p[0])
        if n.length < 1e-7:
            continue
        n.normalize()
        n = n if n.dot(sum(p, Vector()) / 3 - c) > 0 else -n
        h.face(p, 'stone', light * (.96 + .22 * n.z), n, .42)


def dressed(h, c, size, turn=0.0, light=1.0):
    """หินตัดเป็นก้อน ลบเหลี่ยมนิดเดียว"""
    l, c, m, e = light * dabs.R.uniform(1.02, 1.34), Vector(c), Matrix.Rotation(turn, 3, 'Z'), .024
    x, y, z = size[0] / 2, size[1] / 2, size[2]
    p = lambda i, j, k: c + m @ Vector((i, j, k))
    low = [(-x, -y), (x, -y), (x, y), (-x, y)]
    top = [(-x + e, -y + e), (x - e, -y + e), (x - e, y - e), (-x + e, y - e)]
    h.face([p(*q, z) for q in top], 'stone', l * 1.06, Z, .42)
    for k, n in enumerate(((0, -1, 0), (1, 0, 0), (0, 1, 0), (-1, 0, 0))):
        a, b, n = low[k], low[(k + 1) % 4], m @ Vector(n)
        h.face([p(*a, 0), p(*b, 0), p(*b, z - e), p(*a, z - e)], 'stone', [l * .66, l * .66, l * .90, l * .90], n, .42)
        h.face([p(*a, z - e), p(*b, z - e), p(*top[(k + 1) % 4], z), p(*top[k], z)], 'stone', l * 1.30, n + Z, .42)


class Shop(Cabin):
    def cover(s, P, up, long, run, kind, rim=True):
        h = s.h
        h.face([P(0, 0, -.05), P(1, 0, -.05), P(1, 1, -.05), P(0, 1, -.05)], 'timber', .42, -up)
        side, down = (P(1, 0) - P(0, 0)).normalized(), (P(0, 0) - P(0, 1)).normalized()
        for a, b, o in ((P(0, 0, .03), P(1, 0, .03), down), (P(0, 0, .03), P(0, 1, .03), -side), (P(1, 0, .03), P(1, 1, .03), side)):
            h.face([a, b, b - up * .09, a - up * .09], 'timber', [.86, .86, .62, .62], o, .5)
        shingles(h, P, up, long, run)

    def shingle_roof(s):
        h = s.h
        long, run = s.length()
        s.skirt(.07, 'timber', (.70, .78, .84))
        for d in (-1, 1):
            shingles(h, lambda u, v, l=0, d=d: s.roof(d, u, v, l), s.slope(d), long, run)
            low = [s.roof(d, u, .91, .070) for u in (-.012, 1.012)]
            top = [Vector((p.x, 0, s.peak + .11)) for p in low]
            h.face([low[0], low[1], top[1], top[0]], 'roof', [.84, .84, .96, .96], s.slope(d), .5)
            h.face([low[0], low[1], low[1] - s.slope(d) * .05, low[0] - s.slope(d) * .05], 'roof', .5, Vector((0, d, -.3)), .5)
            for e in (0, 1):
                o = Vector((1 if e else -1, 0, 0))
                p, q = s.roof(d, e, -.02, .045) + o * .012, s.roof(d, e, 1, .045) + o * .012
                h.face([p, q, q - Z * .15, p - Z * .15], 'timber', [.84, .92, .80, .72], o, .5)

    def frame(s):
        """เสาและคานไม้ ผนังหินหลังกับขวา หน้าและซ้ายเปิดโล่ง"""
        h, R = s.h, dabs.R
        W = h.sides(-s.a, s.a, -s.b, s.b, GROUND)
        high = s.eave - GROUND - .10
        for k, w in ((1, W[1]), (2, W[2])):
            masonry(h, w, high, base=0)
            # ผนังหนา เห็นด้านในผ่านช่องเปิด
            inner = Side(w.at(w.L, 0, -WALL).to_2d(), (-w.d).to_2d(), w.L, GROUND)
            h.sheet(inner, high, 'stone', (.50, .66), 2)
            h.stones(inner, high, 'stone', 7, 0, .9)
        # ผนังหน้าช่วงขวาสั้นๆ
        f = W[0]
        stub = Side(f.at(f.L - .62, 0, 0).to_2d(), f.d.to_2d(), .62, GROUND)
        masonry(h, stub, high)
        end = Side(stub.at(0, 0, -WALL).to_2d(), stub.n.to_2d(), WALL, GROUND)
        masonry(h, end, high)
        h.face([(-s.a, -s.b, GROUND - .02), (s.a, -s.b, GROUND - .02), (s.a, s.b, GROUND - .02), (-s.a, s.b, GROUND - .02)], 'stone', .62, Z, .5)
        for x, y in ((-s.a, -s.b), (-s.a, s.b), (s.a, -s.b), (s.a, s.b), (-.02, -s.b)):
            x, y = x * .985, y * .985
            h.soft = True
            h.block((x, y, -.45), (.15, .15, .45 + s.eave - .02), 'timber', 0, .84)
            h.soft = False
        for d in (-1, 1):
            h.bar((-s.a - .12, d * s.b, s.eave - .06), (s.a + .12, d * s.b, s.eave - .06), .062, 'timber', .88, 6)
        for x in (-s.a, s.a):
            h.bar((x, -s.b - .10, s.eave - .05), (x, s.b + .10, s.eave - .05), .062, 'timber', .86, 6)
        # ค้ำยันเฉียงที่ช่องเปิด
        for a, b in (((-s.a, -s.b + .05), (0, 1)), ((-s.a, s.b - .05), (0, -1)), ((-s.a + .05, -s.b), (1, 0)), ((-.07, -s.b), (-1, 0)), ((.03, -s.b), (1, 0))):
            h.bar((a[0], a[1], s.eave - .40), (a[0] + b[0] * .30, a[1] + b[1] * .30, s.eave - .08), .032, 'timber', .90, 5)
        # จั่วซ้ายเปิดเห็นโครง จั่วขวาปิดไม้กระดาน
        x = -s.a - .02
        h.bar((x, 0, s.eave - .05), (x, 0, s.peak - .06), .048, 'timber', .90, 6)
        for d in (-1, 1):
            h.bar((x, d * s.b * .62, s.eave), (x, d * .04, s.eave + (s.peak - s.eave) * .58), .034, 'timber', .90, 5)
            h.bar((x, d * (s.b + .04), s.eave - .02), (x, 0, s.peak - .06), .044, 'timber', .84, 5)
        s.gable_end(W[1], .04)
        return W

    def inside(s):
        """โต๊ะยาวติดผนังหลัง เครื่องมือแขวน และกองไม้"""
        h = s.h
        y = s.b - WALL - .22
        h.block((-.35, y, .50), (1.30, .34, .06), 'plank', 0, .86)
        for x in (-.92, .22):
            h.block((x, y, GROUND), (.08, .26, .44), 'timber', 0, .74)
        dressed(h, (-.62, y, .56), (.30, .22, .18), .2, .9)
        dressed(h, (-.12, y, .56), (.20, .20, .12), -.3, .9)
        h.barrel(s.a - .42, .30, .17, .44)


def bench(name, x, y, turn, load):
    """โต๊ะสกัดไม้หนาขาเฉียง load คือของบนโต๊ะ"""
    h, R = House(name), dabs.R
    for v in (-.085, .085):
        h.block((0, v, .36), (.78, .160, .065), 'plank', 0, R.uniform(.88, 1.0))
    for u in (-.28, .28):
        for e in (-1, 1):
            h.bar((u * 1.12, e * .17, -.12), (u, e * .08, .37), .030, 'timber', .88, 6)
        h.bar((u * 1.06, -.13, .14), (u * 1.06, .13, .14), .020, 'timber', .84, 5)
    if load == 'slab':
        dressed(h, (-.06, 0, .425), (.46, .22, .09), .06, 1.0)
        chisel(h, (.24, .02, .435), .5)
    elif load == 'block':
        dressed(h, (.08, 0, .425), (.26, .24, .20), -.12, 1.0)
        mallet(h, (-.22, .0, .455), 2.3)
    else:
        for i, u in enumerate((-.26, -.12, .02)):
            chisel(h, (u, .02, .435), 1.3 + i * .2)
        mallet(h, (.22, .0, .455), .7)
    put(h, x, y, turn)


def chisel(h, c, turn):
    c, d = Vector(c), Vector((math.cos(turn), math.sin(turn), 0))
    h.limb([c - d * .10, c + d * .05], [.012, .012], 'slate', 6, 1.05)
    h.limb([c + d * .05, c + d * .11], [.019, .019], 'plank', 6, 1.0)


def mallet(h, c, turn):
    c, d = Vector(c), Vector((math.cos(turn), math.sin(turn), 0))
    o = Vector((-d.y, d.x, 0))
    h.limb([c - d * .03, c + d * .24], [.015, .014], 'plank', 6, 1.0)
    h.limb([c - o * .075, c + o * .075], [.044, .044], 'timber', 9, .94)
    for e in (-1, 1):
        cut(h, c + o * .075 * e, o * e, .044, 9)


def block_stump(x, y, turn):
    """ตอไม้รองสกัด มีสิ่วปักกับก้อนหินแตก"""
    h, R = House('stump'), dabs.R
    log(h, (0, 0, -.12), (0, .001, .32), .21, 14)
    h.limb([(.03, .02, .30), (.05, .03, .47)], [.016, .016], 'slate', 6, 1.0)
    h.limb([(.05, .03, .47), (.06, .035, .55)], [.024, .026], 'plank', 7, 1.0)
    mallet(h, (-.08, -.06, .365), 3.5)
    for px, py, r in ((.34, -.12, .085), (.30, .16, .065), (-.30, -.24, .075), (.08, -.36, .06)):
        rock(h, (px, py, r * .5), (r, r * .85, r * .75), R.uniform(.9, 1.05), px * 9)
    put(h, x, y, turn)


def pile(name, x, y, turn, rows, size):
    """กองหินตัด rows คือจำนวนก้อนของแต่ละชั้นจากล่าง ซ้อนสองแถวลึก"""
    h, R = House(name), dabs.R
    a, b, c = size
    for k, n in enumerate(rows):
        for i in range(n):
            for e in (-1, 1):
                if k == len(rows) - 1 and e == 1 and i == n - 1 and n > 1:
                    continue
                u = (i - (n - 1) / 2) * (a + .035) + R.uniform(-.012, .012)
                dressed(h, (u, e * (b + .035) / 2 + R.uniform(-.014, .014), k * (c + .012) - (.10 if k == 0 else 0)), (a, b, c + (.10 if k == 0 else 0)), R.uniform(-.03, .03), 1.02)
    put(h, x, y, turn)


def boulders(x, y):
    """กองหินดิบก้อนใหญ่"""
    h, R = House('boulders'), dabs.R
    for px, py, r, z in ((.08, .18, .49, .30), (-.50, -.02, .30, .13), (-.16, -.42, .32, .15), (.38, -.40, .27, .11), (.54, .02, .22, .36), (-.42, .46, .25, .11), (-.58, -.42, .15, .06), (.14, -.72, .13, .05), (-.16, .02, .24, .46)):
        rock(h, (px, py, z), (r, r * R.uniform(.82, .96), r * R.uniform(.76, .88)), R.uniform(.92, 1.04), R.random() * 3)
    put(h, x, y)


def crane(x, y, turn, load=None):
    """รอกไม้ เสาสูงค้ำสี่ขา แขนเฉียงยื่นไปทาง -x หูหิ้วหินก้อนใหญ่ กว้านพันเชือกอยู่ด้านหลัง"""
    h, R = homestead.pale(House('crane')), dabs.R
    top = 1.86
    h.soft = True
    h.block((0, 0, -.35), (.17, .17, .35 + top), 'timber', 0, .88)
    h.soft = False
    for a in (0, 90, 180, 270):
        m = Matrix.Rotation(math.radians(a), 3, 'Z')
        h.block(m @ Vector((.28, 0, -.04)), (.52, .12, .12), 'timber', math.radians(a), .80)
        h.bar(m @ Vector((.48, 0, .05)), m @ Vector((.05, 0, .86)), .042, 'timber', .90, 6)
    tip, root = Vector((-1.02, 0, 2.30)), Vector((.24, 0, 1.58))
    for e in (-.085, .085):
        o = Vector((0, e * 1.15, 0))
        h.bar(root + o, tip + o * .8, .045, 'plank', .90, 6)
    h.bar((-.06, 0, 1.02), (-.62, 0, 2.03), .044, 'timber', .92, 6)
    for p in (root, root.lerp(tip, .55)):
        h.bar(p + Vector((0, -.15, 0)), p + Vector((0, .15, 0)), .026, 'timber', .84, 6)
    # รอกปลายแขน
    for r, e0, e1, c in ((.085, -.05, .05, 'plank'), (.10, -.062, -.045, 'timber'), (.10, .045, .062, 'timber')):
        h.limb([tip + Vector((0, e0, -.02)), tip + Vector((0, e1, -.02))], [r, r], c, 12, .9)
    for e in (-1, 1):
        h.face([tip + Vector((.10 * math.cos(TAU * k / 12), e * .063, -.02 + .10 * math.sin(TAU * k / 12))) for k in range(12)], 'timber', .86, (0, e, 0), .5)
    rope = lambda a, b, r=.013: h.limb([a, b], [r, r], 'sand', 6, .86)
    hook = Vector((tip.x - .08, 0, .88))
    rope(hook + Z * 1.38, hook)
    h.limb([hook + Z * .05, hook - Z * .03], [.035, .030], 'iron', 7, .8)
    # หินที่แขวนอยู่
    size, base = (.44, .34, .32), .36
    if load:
        load(h, hook.x, base)
    else:
        dressed(h, (hook.x, 0, base), size, .0, 1.06)
    if not load:
        for u in (-.12, .12):
            for e in (-1, 1):
                rope(hook, Vector((hook.x + u, e * .175, base + .33)), .011)
                h.bar((hook.x + u, e * .176, base - .006), (hook.x + u, e * .176, base + .33), .012, 'iron', .8, 5)
            h.bar((hook.x + u, -.176, base - .006), (hook.x + u, .176, base - .006), .012, 'iron', .8, 5)
            h.bar((hook.x + u, -.176, base + .328), (hook.x + u, .176, base + .328), .012, 'iron', .8, 5)
    # กว้านกับเชือกจากปลายแขน
    drum = Vector((.44, 0, .50))
    for e in (-.25, .25):
        h.bar((.60, e, -.10), (drum.x - .01, e, drum.z + .07), .036, 'timber', .88, 6)
        h.bar((.12, e * .6, .30), (drum.x, e, drum.z), .030, 'timber', .84, 6)
    h.limb([drum + Vector((0, -.20, 0)), drum + Vector((0, .20, 0))], [.115, .115], 'plank', 12, .84)
    for i in range(7):
        y0 = -.13 + .04 * i
        h.limb([drum + Vector((0, y0 - .017, 0)), drum + Vector((0, y0 + .017, 0))], [.130, .130], 'sand', 12, .80 + .04 * (i % 2))
    for e in (-1, 1):
        h.face([drum + Vector((.115 * math.cos(TAU * k / 12), e * .201, .115 * math.sin(TAU * k / 12))) for k in range(12)], 'timber', .84, (0, e, 0), .5)
        h.bar(drum + Vector((0, e * .20, 0)), drum + Vector((0, e * .32, 0)), .020, 'iron', .8, 6)
        h.bar(drum + Vector((-.02, e * .32, -.15)), drum + Vector((.02, e * .32, .15)), .020, 'plank', .94, 6)
    rope(drum + Vector((-.02, 0, .13)), root + Z * .07)
    rope(root + Z * .07, tip + Z * .08)
    put(h, x, y, turn)


def loaded_wagon(x, y, turn):
    """เกวียนสี่ล้อบรรทุกหินตัด คานลากวางกับพื้นทาง +x"""
    h = House('wagon')
    for u in (-.40, .38):
        for e in (-.42, .42):
            wheel(h, u, e, .24, 8, .030)
        h.bar((u, -.43, .24), (u, .43, .24), .036, 'timber', .8, 7)
    tray(h, -.66, .62, .66, .36, .24, 2)
    for i, (u, v, a) in enumerate(((-.40, 0, .36), (-.01, .01, .36), (.37, -.01, .34))):
        dressed(h, (u, v, .40), (a, .50, .32), (i - 1) * .03, 1.05)
    dressed(h, (-.20, .02, .722), (.38, .36, .22), .10, 1.05)
    for e in (-.19, .19):
        h.bar((.58, e, .36), (1.50, e * .9, .03), .026, 'plank', .94, 6)
    put(h, x, y, turn)


def rubble(spots):
    """เศษหินแบนเกลื่อนลาน กับก้อนเล็ก"""
    h, R = House('ground_rubble'), dabs.R
    for x, y, far, count in spots:
        for i in range(count):
            a, d = R.random() * TAU, far * math.sqrt(R.random())
            c, r, t = Vector((x + d * math.cos(a), y + d * math.sin(a) * .85, 0)), R.uniform(.025, .075), R.random() * TAU
            n = R.choice([4, 5, 5])
            ring = [c + Vector((math.cos(t + TAU * k / n), math.sin(t + TAU * k / n), 0)) * r * R.uniform(.7, 1.1) for k in range(n)]
            high, l = R.uniform(.018, .045), R.uniform(1.15, 1.45)
            h.face([c.lerp(p, .82) + Z * high for p in ring], 'stone', l, Z, .42)
            for k in range(n):
                p, q = ring[k], ring[(k + 1) % n]
                h.face([p - Z * .02, q - Z * .02, c.lerp(q, .82) + Z * high, c.lerp(p, .82) + Z * high], 'stone', l * .76, ((p + q) / 2 - c).normalized() + Z * .5, .42)
    h.done()


def yard():
    dabs.start(146)
    homestead.FOOT = GROUND
    s = Shop('shop', 1.28, .88, 1.56, 2.40)
    s.frame()
    s.inside()
    s.shingle_roof()
    s.lean(0, .03, .50, .66, 'boards', True, None, 1.06)
    s.stack(2, .42, .02)
    back = Side(s.h.sides(-s.a, s.a, -s.b, s.b, 0)[2].at(0, 0, .03).to_2d(), (-1, 0), 2 * s.a, 0)
    pane(s.h, back, 1.96, .66, .34, .36)
    h = s.h
    h.v = [(x, y, z + SINK) for x, y, z in h.v]
    # หมุนให้จั่วเปิดหันหน้าแปลง เพิงอยู่ขวา ปล่องไฟอยู่ซ้าย
    s.place(-1.80, 1.45, math.pi / 2)
    bpy.data.objects[h.name].location.z = -SINK
    bench('bench_tools', -1.80, -.42, 3, 'tools')
    bench('bench_slab', -.50, .85, 82, 'slab')
    bench('bench_block', 1.05, -1.75, 24, 'block')
    block_stump(-.55, -1.70, 20)
    crane(1.45, .30, 38)
    pile('pile_big', 3.00, -1.00, 90, (3, 2, 1), (.44, .34, .28))
    pile('pile_small', 2.95, -2.80, 90, (2, 1), (.36, .32, .27))
    boulders(2.75, 2.65)
    loaded_wagon(.75, 2.65, -76)
    handcart(-2.70, -2.35, -24)
    crates(-1.90, 2.95, 90)
    bush('bush_a', -3.00, -.02, .18)
    bush('bush_b', -1.05, 3.05, .17)
    fence('fence_left', [(-3.64, -1.00), (-3.64, -3.62), (-1.10, -3.62)])
    fence('fence_right', [(1.10, -3.62), (3.64, -3.62), (3.64, .30)])
    fence('fence_back', [(-3.64, 2.20), (-3.64, 3.66), (-.40, 3.66)])
    rubble([(.45, -.55, .95, 54), (-.60, -1.75, .65, 34), (1.10, -1.85, .65, 28), (2.0, 1.55, .7, 18), (0, -2.9, .9, 14)])


if __name__ == '__main__':
    yard()
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(sys.argv[1]), export_materials='NONE')
