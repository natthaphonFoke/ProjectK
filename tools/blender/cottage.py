"""กระท่อมชนบทแบบใหม่ของเจ้าของ (T137): ไม้ทั้งหลัง ชั้นเดียว หลังคาฟางหนาคลุมต่ำ เถาวัลย์เกาะผนัง กินที่ 2x2 ช่อง (4x4 หน่วย) หน้าบ้านหันไป -Y
รันจากโฟลเดอร์โปรเจค: python tools/blender/cottage.py <logs|planks> <ไฟล์ออก.glb> [small]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from house_kit import *
import dabs

# ตัวบ้าน ฐานหินสูงถึง FOOT ผนังสูงถึง TOP
X0, X1, Y0, Y1, FOOT, TOP = -1.46, 1.46, -1.14, 1.14, .24, 1.52
DOOR, DOOR_WIDE, DOOR_HIGH = -.46, .66, 1.20
# หลังคา: ชายคาเป็นสี่เหลี่ยมมุมมน (WIDE, DEEP) สันหลังคายาว RIDGE
WIDE, DEEP, EAVE, PEAK, RIDGE, THICK = 1.80, 1.47, 1.66, 3.12, .92, .24

if 'small' in sys.argv:
    # ย่อตัวบ้านและกดหลังคาลง ประตูยังสูงพอให้คนเข้า
    X0, X1, Y0, Y1, FOOT, TOP = -1.22, 1.22, -.98, .98, .18, 1.38
    DOOR, DOOR_WIDE, DOOR_HIGH = -.46, .58, 1.10
    WIDE, DEEP, EAVE, PEAK, RIDGE, THICK = 1.52, 1.28, 1.50, 2.48, .74, .20

# สีฟางปนกันสองสี ฟางตากแดดหม่นกับฟางสด ตัวเลขคือความสว่าง
STRAW = [('sand', 1.0), ('sand', .93), ('sand', .87), ('hay', .84), ('hay', .76)]
# เลขสุ่มของช่องสี sand ที่ไม่อมฟ้า ครึ่งหลังอมส้มนิดๆ (house.gdshader)
WARM = (.34, .90)


def eave(a):
    """จุดบนขอบชายคา a 0..1 วนรอบบ้าน เริ่มกลางด้านขวา ผ่านด้านหลัง"""
    c, s = math.cos(a * TAU), math.sin(a * TAU)
    k = (abs(c) ** 5 + abs(s) ** 5) ** (-1 / 5)
    return Vector((WIDE * c * k, DEEP * s * k, 0))


def roof(a, v, lift=0.0):
    """ผิวฟาง v 0 ที่ชายคา 1 ที่สันหลังคา ด้านหน้าเลิกขึ้นเหนือประตูเหมือนคิ้ว"""
    e = eave(a)
    n = Vector((max(-RIDGE, min(RIDGE, e.x * .62)), 0, 0))
    p = e.lerp(n, v)
    up = v + .13 * math.sin(math.pi * v)
    brow = .20 * math.exp(-((e.x - DOOR) / .50) ** 2) * (1 - v) ** 2 if e.y < 0 else 0
    sag = -.05 * (1 - (n.x / RIDGE) ** 2) * v
    p.z = EAVE + (PEAK - EAVE) * up + brow + sag
    return p + slope(a, v) * lift if lift else p


def slope(a, v):
    d = .004
    v = min(v, .97)
    n = (roof(a + d, v) - roof(a - d, v)).cross(roof(a, v + d) - roof(a, v))
    n = n if n.z > 0 else -n
    return n.normalized()


def around(step):
    """แบ่งรอบชายคาเป็นช่วงกว้างเท่าๆ กัน"""
    fine = [eave(i / 720) for i in range(721)]
    far = [0]
    for p, q in zip(fine, fine[1:]):
        far.append(far[-1] + (q - p).length)
    n, out, k = round(far[-1] / step), [], 0
    for i in range(n + 1):
        while k < 720 and far[k + 1] < far[-1] * i / n:
            k += 1
        out.append((k + (far[-1] * i / n - far[k]) / max(1e-6, far[min(k + 1, 720)] - far[k])) / 720)
    return out


def thatch(h):
    R = dabs.R
    rim = around(.06)
    # เนื้อฟางข้างใต้ กันเห็นทะลุระหว่างช่อ
    for a, b in zip(rim[::2], rim[2::2] + [1.0]):
        for k in range(8):
            v, w = k / 8, (k + 1) / 8
            h.face([roof(a, v), roof(b, v), roof(b, w), roof(a, w)], 'hay', .62, [slope(a, v), slope(b, v), slope(b, w), slope(a, w)], .5)
    # ช่อฟางเรียวปลายแหลมทับกันเป็นชั้น ปลายไม่เท่ากัน สีปนกันหลายสี ชั้นบนทอดเงาลงชั้นล่างบางๆ
    fine, rows, wave = around(.046), 8, R.random() * 9
    for k in range(rows):
        for i, (a, b) in enumerate(zip(fine, fine[1:])):
            v0 = (k + R.uniform(-.42, .30)) / rows if k else R.uniform(-.03, .01)
            v1, m = min(1, (k + 1.45) / rows), max(0, v0) + .35 / rows
            tone = .94 + .05 * math.sin(i * .11 + k * 1.7 + wave) + R.uniform(-.06, .06)
            high, wider, rnd = .040 + R.uniform(-.012, .012), (b - a) * .30, R.uniform(*WARM)
            a, b, c = a - wider, b + wider, (a + b) / 2 + R.uniform(-.3, .3) * (b - a)
            color, k2 = R.choice(STRAW)
            tone *= k2
            na, nb, nc = slope(a, m), slope(b, m), slope(c, v0)
            p, q = roof(a, m, high * .8), roof(b, m, high * .8)
            h.face([roof(c, v0, high), q, p], color, [tone * 1.04, tone, tone], [nc, nb, na], rnd)
            h.face([p, q, roof(b, v1, .008), roof(a, v1, .008)], color, [tone, tone, tone * .74, tone * .74], [na, nb, slope(b, v1), slope(a, v1)], rnd)
    # ชายคาหนา เห็นปลายฟางที่ตัดเรียบ แล้วโค้งเข้าใต้ชายคา
    for a, b in zip(rim, rim[1:]):
        o = lambda q: Vector((eave(q).x / WIDE ** 2, eave(q).y / DEEP ** 2, 0)).normalized()
        (color, k2), rnd = R.choice(STRAW), R.uniform(*WARM)
        tone = k2 * R.uniform(.88, 1.0)
        edge = lambda q, inward, down: roof(q, 0) - o(q) * inward - Z * down
        top = [roof(a, -.01, .055), roof(b, -.01, .055)]
        line = [(top[0], top[1], tone, .3)] + [(edge(a, i, d), edge(b, i, d), tone * l, t) for i, d, l, t in ((.0, .08, .88, .1), (.05, THICK * .80, .70, -.2), (.16, THICK, .48, -.9), (.62, THICK * .90, .34, -2.0))]
        for (p, q, l, t), (p2, q2, l2, t2) in zip(line, line[1:]):
            h.face([p, q, q2, p2], color, [l, l, l2, l2], [o(a) + Z * t, o(b) + Z * t, o(b) + Z * t2, o(a) + Z * t2], rnd)
    # ครอบสันหลังคา ชายหยักเป็นลิ้น มีไม้เรียวขัดทับ
    cap = around(.05)
    start = lambda q, i: .765 - .055 * abs(math.sin(i * math.pi / 12))
    for i, (a, b) in enumerate(zip(cap, cap[1:])):
        va, vb, (color, k2), rnd = start(a, i), start(b, i + 1), R.choice(STRAW), R.uniform(*WARM)
        tone = k2 * R.uniform(.84, .94)
        for s, e, l, m in ((0, .5, 1.0, .93), (.5, 1, .93, .98)):
            f = lambda q, v, t: (roof(q, v + (1 - v) * t, .125 - .02 * t), slope(q, v + (1 - v) * t))
            (p, n), (p2, n2), (p3, n3), (p4, n4) = f(a, va, s), f(b, vb, s), f(b, vb, e), f(a, va, e)
            h.face([p, p2, p3, p4], color, [tone * l, tone * l, tone * m, tone * m], [n, n2, n3, n4], rnd)
        h.face([roof(a, va, .125), roof(b, vb, .125), roof(b, vb, .0), roof(a, va, .0)], color, tone * .52, slope(a, va) - Z * .5, rnd)
    for v in (.80, .90):
        ring = [roof(q, v, .135) for q in cap[::5]]
        for p, q in zip(ring, ring[1:] + ring[:1]):
            h.bar(p, q, .013, 'timber', .78)
    for i in range(0, len(cap) - 8, 8):
        h.bar(roof(cap[i], .80, .137), roof(cap[i + 4], .90, .137), .011, 'timber', .78)
        h.bar(roof(cap[i + 4], .90, .137), roof(cap[min(i + 8, len(cap) - 1)], .80, .137), .011, 'timber', .78)
    # ฟ่อนฟางบนสันหลังคา มัดเป็นช่วง
    top = [Vector((-RIDGE - .06 + (2 * RIDGE + .12) * i / 16, 0, 0)) for i in range(17)]
    for p in top:
        p.z = roof(.25, 1).z + .05 * (min(1, abs(p.x) / RIDGE)) ** 2 + .07
    for i, (p, q) in enumerate(zip(top, top[1:])):
        for j in range(12):
            g, e = TAU * j / 12, TAU * (j + 1) / 12
            fat = lambda n: .105 - (.022 if n % 4 == 0 else 0) - (.035 if n in (0, 16) else 0)
            d = lambda t: Vector((0, math.cos(t), math.sin(t)))
            (color, k2), rnd = R.choice(STRAW), R.uniform(*WARM)
            tone = k2 * (.86 + .10 * math.sin(g))
            h.face([p + d(g) * fat(i), q + d(g) * fat(i + 1), q + d(e) * fat(i + 1), p + d(e) * fat(i)], color, tone, [d(g), d(g), d(e), d(e)], rnd)
    for i in range(0, 17, 4):
        h.limb([top[i] - Vector((.014, 0, 0)), top[i] + Vector((.014, 0, 0))], [.098, .098] if i not in (0, 16) else [.074, .074], 'timber', 12, .74)
    for i in (0, 16):
        d = Vector((1 if i else -1, 0, 0))
        h.face([top[i] + d * .004 + Vector((0, math.cos(TAU * j / 12), math.sin(TAU * j / 12))) * .07 for j in range(12)], 'hay', .62, d, .6)


def footing(h):
    """ฐานหินก้อนมนเตี้ยๆ เผื่อพื้นเอียง"""
    R = dabs.R
    for w in h.sides(X0 - .02, X1 + .02, Y0 - .02, Y1 + .02, -.35):
        h.sheet(w, FOOT + .35, 'stone', (.45, .60), 1)
        u = -.04
        while u < w.L - .06:
            s = R.uniform(.20, .32)
            for v in (.16, .37) if s < .30 else (.20,):
                tall = .135 if s < .30 else .20
                h.solid(w.at(u + s / 2, v + .06, -.02), (s * .54 if abs(w.d.x) > .5 else .11, .11 if abs(w.d.x) > .5 else s * .54, tall), R.choice(['stone', 'sand', 'stone', 'slate']), lambda d, l=R.uniform(.80, 1.02): l * (.74 + .28 * max(0, d.z)), ICO2, .12, 0, None, R.random())
            u += s * .96


def log_walls(h):
    """ซุงกลมวางนอน หัวไม้ขัดกันที่มุม"""
    R = dabs.R
    n = 6
    r = (TOP - FOOT) / n / 2
    for k, w in enumerate(h.sides(X0, X1, Y0, Y1, FOOT)):
        h.sheet(w, TOP - FOOT + .3, 'timber', (.35, .35), 1)
        for i in range(n + 1):
            v = r * (2 * i + 1) + (r if k % 2 else 0)
            if FOOT + v > EAVE - .06:
                continue
            # หัวไม้ท่อนบนต้องไม่ทะลุหลังคา
            e, tone, fat = .17 + R.uniform(-.025, .025) if FOOT + v < EAVE - .22 else -.10, R.uniform(.80, 1.02), r * R.uniform(1.0, 1.09)
            a, b = w.at(-e, v), w.at(w.L + e, v)
            h.limb([a, a.lerp(b, .5), b], [fat, fat * 1.02, fat], R.choice(['plank', 'timber', 'plank']), 12, tone * (.84 + .16 * i / n))
            for p, d in ((a, -w.d), (b, w.d)):
                side = d.cross(Z)
                for o, q, c, l in ((.003, 1.0, 'timber', .74), (.006, .86, 'sand', .98), (.009, .50, 'plank', .96), (.012, .22, 'sand', .90)):
                    h.face([p + d * o + side * fat * q * math.cos(TAU * j / 12) + Z * fat * q * math.sin(TAU * j / 12) for j in range(12)], c, l, d, .5)
    return [Side(w.at(0, 0, .09).to_2d(), w.d.to_2d(), w.L, FOOT) for w in h.sides(X0, X1, Y0, Y1, FOOT)]


def plank_walls(h):
    """ไม้กระดานตั้ง เสามุมใหญ่ มีคานพาดบนล่าง"""
    R = dabs.R
    high = TOP - FOOT + .04
    W = h.sides(X0, X1, Y0, Y1, FOOT)
    for w in W:
        h.sheet(w, high, 'timber', (.35, .35), 1)
        u = 0
        while u < w.L - .01:
            s = min(R.uniform(.15, .25), w.L - u)
            s = w.L - u if w.L - u - s < .10 else s
            h.slab(w, u + .006, u + s - .006, 0, high, 0, R.uniform(.030, .050), R.choice(['plank', 'plank', 'timber']), R.uniform(.78, 1.02))
            u += s
        h.slab(w, -.06, w.L + .06, -.02, .13, 0, .10, 'timber', .80)
        h.slab(w, -.06, w.L + .06, TOP - FOOT - .16, TOP - FOOT - .03, 0, .09, 'timber', .84)
    for x in (X0, X1):
        for y in (Y0, Y1):
            h.soft = True
            h.block((x, y, FOOT - .03), (.22, .22, EAVE - FOOT - .10), 'timber', 0, .84)
            h.soft = False
    return [Side(w.at(0, 0, .045).to_2d(), w.d.to_2d(), w.L, FOOT) for w in W]


def opening(h, w, u, v, a, b):
    """หน้าต่างไม้บานเล็ก ช่องกระจกสี่ช่อง บานเปิดไม้สองข้าง"""
    h.slab(w, u - a / 2 - .07, u + a / 2 + .07, v - .06, v + b + .07, -.05, .06, 'timber', .84)
    h.quad([w.at(u - a / 2, v, .066), w.at(u + a / 2, v, .066), w.at(u + a / 2, v + b, .066), w.at(u - a / 2, v + b, .066)], 'glass', .95, w.n)
    h.slab(w, u - .016, u + .016, v, v + b, .066, .085, 'sand', .98)
    h.slab(w, u - a / 2, u + a / 2, v + b * .52 - .015, v + b * .52 + .015, .066, .085, 'sand', .98)
    h.slab(w, u - a / 2 - .12, u + a / 2 + .12, v - .11, v - .045, 0, .13, 'timber', .96)
    for d in (-1, 1):
        for k in range(2):
            x, y = sorted((u + d * (a / 2 + .075 + k * .105), u + d * (a / 2 + .172 + k * .105)))
            h.slab(w, x, y, v - .03, v + b + .03, .02, .065, 'shutter', dabs.R.uniform(.88, 1.02))
        x, y = sorted((u + d * (a / 2 + .085), u + d * (a / 2 + .27)))
        for q in (.20, .78):
            h.slab(w, x, y, v + b * q - .025, v + b * q + .025, .065, .085, 'shutter', .76)


def doorway(h, w):
    R = dabs.R
    u, a, b = DOOR - X0, DOOR_WIDE, DOOR_HIGH
    for d in (-1, 1):
        x, y = sorted((u + d * a / 2, u + d * (a / 2 + .13)))
        h.slab(w, x, y, -.04, b + .02, -.05, .09, 'timber', .84)
    h.slab(w, u - a / 2 - .20, u + a / 2 + .20, b, b + .15, -.05, .12, 'timber', .90)
    for i in range(4):
        x = u - a / 2 + a * i / 4
        h.slab(w, x + .004, x + a / 4 - .004, 0, b, -.02, .045, 'door', R.uniform(.92, 1.12))
    for v in (.24, .86):
        h.slab(w, u - a / 2 + .02, u + a / 2 - .10, v - .03, v + .03, .045, .062, 'iron', .9)
    h.solid(w.at(u + a * .32, .55, .075), .034, 'gold')
    # ขั้นหินหน้าประตู
    h.soft = True
    p = w.at(u, 0, .24)
    h.block((p.x, p.y + .05, -.30), (.84, .30, .46), 'stone', 0, 1.10)
    h.block((p.x + .02, p.y - .20, -.35), (1.0, .32, .37), 'stone', 0, 1.02)
    h.soft = False


def creeper(h, W):
    """เถาวัลย์ขึ้นมุมขวาหน้าบ้าน อ้อมไปผนังข้าง แล้วเลื้อยขึ้นชายคา แต้มกลมหันหาคนดูเหมือนต้นไม้ในเกม"""
    R = dabs.R

    def leaf(p, n, size):
        h.facing_dab(p, size * R.uniform(.85, 1.2), size * R.uniform(.70, .95), 'leaf', R.uniform(.58, 1.04), n + Z * .5, False, .25)

    for w, root, lean, tall, much in ((W[0], W[0].L - .06, -.14, 1.42, 84), (W[0], W[0].L - .14, -.30, .46, 26), (W[1], .12, .30, 1.42, 120), (W[1], .30, .42, .80, 50), (W[3], .30, .30, 1.34, 90)):
        ph = R.random() * 9
        at = lambda t: (root + lean * t ** 1.5 + .05 * math.sin(t * 7 + ph), -.20 + (tall + .20) * t)
        q = [w.at(*at(i / 7), .05) for i in range(8)]
        h.limb(q, [.030, .027, .024, .021, .018, .015, .012, .008], 'timber', 5, .66)
        for i in range(much):
            t = R.random() ** .8
            u, v = at(t)
            leaf(w.at(u + R.gauss(0, (.06 + .05 * t) if w is W[0] else (.10 + .08 * t)), v + R.gauss(0, .05), R.uniform(.05, .13)), w.n, .078)
    # มุมขวาหน้า: eave() วนจากขวาไปหลัง ด้านหน้าจึงเป็นครึ่งหลัง
    for i in range(120):
        a, v = .897 + R.gauss(0, .017), abs(R.gauss(0, .075))
        leaf(roof(a, max(0, v), .09), slope(a, max(0, v)), .082)
        if i % 3 == 0:
            leaf(roof(a, 0, .02) - Z * R.uniform(0, .26), eave(a), .078)


def build(kind):
    dabs.start(7)
    h = House('cottage_' + kind)
    footing(h)
    W = log_walls(h) if kind == 'logs' else plank_walls(h)
    thatch(h)
    doorway(h, W[0])
    opening(h, W[0], (X1 + DOOR + DOOR_WIDE / 2) / 2 - X0, .50 * TOP / 1.52, .44 * X1 / 1.46, .50 * TOP / 1.52)
    opening(h, W[1], W[1].L * .56, .50 * TOP / 1.52, .44 * X1 / 1.46, .50 * TOP / 1.52)
    opening(h, W[2], W[2].L * .30, .50 * TOP / 1.52, .44 * X1 / 1.46, .50 * TOP / 1.52)
    opening(h, W[2], W[2].L * .72, .50 * TOP / 1.52, .44 * X1 / 1.46, .50 * TOP / 1.52)
    opening(h, W[3], W[3].L * .66, .50 * TOP / 1.52, .44 * X1 / 1.46, .50 * TOP / 1.52)
    creeper(h, W)
    h.done()


if __name__ == '__main__':
    build(sys.argv[1])
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(sys.argv[2]), export_materials='NONE')
