"""ผืนผ้าประกาศกลางจอ (T082) ปั้นด้วยเครื่องมือเดียวกับ icons.py แต่ละเหตุการณ์หน้าตาต่างกัน
รัน: python tools/ui/banners.py [ชื่อ,ชื่อ]        แล้ว godot --headless --path . --import
ผล: assets/ui/banners ภาพ 1160x440 แสดงครึ่งขนาด 100 จุดบนจอคือหนึ่งหน่วย กลางผ้าอยู่ที่ z 0 วงตราอยู่ที่ z 0.60 รัศมี 0.33 (view/announcer.gd วาดทับ)"""
import math, os, sys
import bpy
import numpy as np
from PIL import Image
from mathutils import Matrix, Vector
import icons
from icons import R, Clay, mixed, GOLD, CREAM, WHITE, STEEL, WOOD

OUT = os.path.join(icons.ROOT, 'assets/ui/banners')
WIDE, HIGH, MIDDLE = 5.8, 2.2, 0.34
HALF, TALL = 2.12, 0.66
# ปลายผืนผ้าม้วนกลับยาวเท่านี้
ROLL = 0.30
EMBLEM = 0.60
LEAF_GOLD = (222, 184, 104)
HONEY, HONEY_LIGHT = (232, 190, 108), (250, 226, 164)
BANNERS = {}


def banner(name):
    def keep(make):
        BANNERS[name] = make
        return make
    return keep


def sway(x, u, wave, phase):
    """ลอนผ้าใหญ่ช้าๆ ไม่เป็นคลื่นถี่"""
    return wave * (math.sin(x * 2.3 + phase + u * 0.7) + 0.40 * math.sin(x * 4.9 + phase * 2 - u * 0.8)) * (1.25 - 0.4 * u)


def arch(x):
    """ผืนผ้าโค้งขึ้นตรงกลางนิดๆ ปลายทิ้งตัวลง"""
    return 0.035 - 0.026 * x * x


def cloth(c, x0, x1, z0, z1, color, y=0.0, wave=0.05, phase=0.0, trim=None, bottom=None, stripes=None, steps=150, rows=18):
    """ผืนผ้าเป็นลอน trim คือแถบขอบบนล่าง bottom(x) คือชายผ้าขาดขึ้นมาเท่าไร stripes คือสีสลับ
    ปลายสองข้างม้วนโค้งไปข้างหลังเหมือนริบบิ้น ไม่หักเป็นมุม"""
    base = len(c.points)
    for i in range(steps + 1):
        x = x0 + (x1 - x0) * i / steps
        low = z0 + (bottom(x) if bottom else 0.0)
        # ช่วงปลายเดินตามวงกลมแทนเส้นตรง
        over = max(0.0, abs(x) - (HALF - ROLL)) / ROLL
        turn = over * math.pi * 0.62
        across = math.copysign(min(abs(x), HALF - ROLL) + ROLL * 0.62 * math.sin(turn), x)
        back = ROLL * 0.62 * (1 - math.cos(turn))
        for j in range(rows + 1):
            t = j / rows
            z = low + (z1 - low) * t
            u = z / TALL + 0.5
            c.points.append(c.moves[-1] @ Vector((across, y * math.cos(turn) + back + sway(x, u, wave, phase) * (1 - over), z + arch(across))))
    for i in range(steps):
        for j in range(rows):
            a = base + i * (rows + 1) + j
            t = (j + 0.5) / rows
            tone = color
            if stripes:
                tone = stripes[int((x0 + (x1 - x0) * i / steps + 9) / 0.29) % len(stripes)]
            if trim and (t < 0.10 or t > 0.90):
                tone = trim
            x, z = x0 + (x1 - x0) * i / steps, t * 0.66
            # สีไม่เรียบเหมือนผ้าย้อม และเข้มลงใกล้ชายล่าง
            k = 1 + 0.06 * math.sin(x * 5.3 + z * 9) * math.sin(x * 2.1 - z * 6) - 0.10 * (1 - t) ** 2
            c.faces.append([a, a + rows + 1, a + rows + 2, a + 1])
            c.colors.append(tuple(v * k for v in tone))
            c.smooth.append(True)


def tails(c, color, trim=None, cut='fork', drop=0.10, length=0.62, stripes=None):
    """ชายผ้าสองข้างพับไปข้างหลังแล้วโผล่ออกมา ปลายพลิ้วเป็นตัว S"""
    dark = mixed(color, (74, 58, 84), 0.30)
    for s in (-1, 1):
        c.moves.append(c.moves[-1] @ Matrix.Scale(-1, 4, (1, 0, 0)) if s < 0 else c.moves[-1])
        flip = len(c.faces)
        x0, x1, z0, z1 = HALF - 0.52, HALF + length, -TALL / 2 - 0.13, TALL / 2 - 0.15
        base, rows, steps = len(c.points), 16, 60
        for i in range(steps + 1):
            for j in range(rows + 1):
                t, k = j / rows, i / steps
                end = x1
                if cut == 'fork':
                    # แฉกปลายมน
                    end = x1 - 0.27 * math.sqrt(1.02 - abs(t * 2 - 1)) - 0.05 * abs(t * 2 - 1) ** 10
                elif cut == 'torn':
                    end = x1 - (0.10 + 0.10 * math.sin(t * 13 + s) + 0.06 * math.sin(t * 27 + 1.3 * s))
                else:
                    end = x1 - 0.08 * abs(t * 2 - 1) ** 4
                x = x0 + (end - x0) * k
                far = x - x0
                c.points.append(c.moves[-1] @ Vector((x, 0.40 + 0.10 * math.sin(far * 5.2 + 0.4 * s + t * 0.8), z0 + (z1 - z0) * t - drop * far + 0.045 * math.sin(far * 4.4 + 0.5) + arch(HALF))))
        for i in range(steps):
            for j in range(rows):
                a, t = base + i * (rows + 1) + j, (j + 0.5) / rows
                tone = mixed(color, dark, max(0.35, 1 - i / steps * 1.6))
                if stripes:
                    tone = mixed(stripes[int(i / 10) % len(stripes)], dark, max(0.10, 0.7 - i / steps * 1.6))
                if trim and (t < 0.10 or t > 0.90):
                    tone = mixed(trim, (150, 96, 70), max(0.12, 0.6 - i / steps))
                c.faces.append([a, a + rows + 1, a + rows + 2, a + 1])
                c.colors.append(tone)
                c.smooth.append(True)
        if s < 0:
            for f in c.faces[flip:]:
                f.reverse()
        c.moves.pop()


def feather(c, at, way, size, wide, color, tip, bend=0.0, y=0.0):
    """ขนนกแผ่นบางปลายมน โค้งไปทางเดียว สีไล่จากโคนไปปลาย"""
    way = Vector((way[0], 0, way[1])).normalized()
    side = Vector((-way.z, 0, way.x))
    base, steps, rows = len(c.points), 22, 6
    for i in range(steps + 1):
        # จุดถี่ขึ้นใกล้ปลาย ปลายจึงมน
        k = math.sin(i / steps * math.pi / 2)
        full = wide * (math.sin(math.pi * min(1.0, k * 0.62 + 0.10)) ** 0.8) * math.sqrt(max(0.0, 1 - k ** 7))
        middle = Vector(at) + way * size * k + side * bend * size * k * k
        for j in range(rows + 1):
            t = j / rows * 2 - 1
            c.points.append(c.moves[-1] @ (middle + side * full * t + Vector((0, y - 0.045 * (1 - t * t) - 0.05 * k, 0))))
    for i in range(steps):
        for j in range(rows):
            a = base + i * (rows + 1) + j
            c.faces.append([a, a + rows + 1, a + rows + 2, a + 1])
            shade = 0.93 if j in (rows // 2,) and i < steps * 0.8 else 1.0
            c.colors.append(tuple(v * shade for v in mixed(color, tip, (i / steps) ** 0.8)))
            c.smooth.append(True)


def leaf(c, at, way, size, color):
    """ใบรีแบนชี้ไปทาง way"""
    way = Vector(way).normalized()
    m = Matrix.Translation(at) @ way.to_track_quat('X', 'Y').to_matrix().to_4x4()
    c.moves.append(c.moves[-1] @ m)
    c.ball((size * 0.5, 0, 0), (size * 0.56, size * 0.13, size * 0.23), color, detail=3)
    c.moves.pop()


def laurel(c, color, light, reach=1.32, gap=0.13):
    """ช่อใบไม้โอบวงตราสองข้าง วางหลังวงตรา"""
    for s in (-1, 1):
        last = None
        for i in range(9):
            a = math.radians(-20 + i * 11.5)
            r = 0.44 + gap * (0.15 + 0.85 * abs(i / 8 - 0.5))
            p = Vector((s * r * math.cos(a), -0.06, EMBLEM + r * math.sin(a) * 0.98))
            if last is not None:
                c.rod(last, p, 0.018, color)
            last = p
            along = Vector((-s * math.sin(a), 0, math.cos(a)))
            out = Vector((s * math.cos(a), 0, math.sin(a)))
            size = 0.20 * (1.05 - 0.45 * i / 8)
            leaf(c, p, along * 0.75 + out * 0.85, size * reach, light if i % 2 else color)
            leaf(c, p, along * 0.95 - out * 0.35, size * 0.9, color)


def star(c, x, z, r, color, y=-0.10, points=5):
    """ดาวแฉกมน ผิวนูนเหมือนแป้งปั้น"""
    z += arch(x)
    rim = [((r if i % 2 == 0 else r * (0.52 if points > 4 else 0.40)) * Vector((math.sin(math.pi * i / points), math.cos(math.pi * i / points)))) for i in range(points * 2)]
    for _ in range(3):
        # ตัดมุมซ้ำๆ จนมน
        rim = [q for i in range(len(rim)) for q in (rim[i].lerp(rim[(i + 1) % len(rim)], 0.2), rim[i].lerp(rim[(i + 1) % len(rim)], 0.8))]
    base, many = len(c.points), len(rim)
    for k, high in ((1.0, 0.0), (0.92, 0.030), (0.6, 0.050), (0.25, 0.058)):
        for q in rim:
            c.points.append(c.moves[-1] @ Vector((x + q.x * k, y - high * r / 0.13, z + q.y * k)))
    for ring in range(3):
        for i in range(many):
            n = (i + 1) % many
            c.faces.append([base + ring * many + v for v in (n, i, many + i, many + n)][::-1])
            c.colors.append(color)
            c.smooth.append(True)
    c.faces.append([base + 3 * many + i for i in range(many)])
    c.colors.append(color)
    c.smooth.append(True)


def pennant(c, top, low, side, length, color):
    """ผืนธงบนด้าม โบกเป็นลอน ปลายแฉกมน"""
    base, steps, rows = len(c.points), 24, 12
    for i in range(steps + 1):
        k = i / steps
        for j in range(rows + 1):
            t = j / rows
            end = length * (1 - 0.30 * math.sqrt(1.03 - abs(t * 2 - 1)))
            p = top.lerp(low, t) + side * end * k
            c.points.append(c.moves[-1] @ (p + Vector((0, 0.07 * math.sin(k * 5.5 + t), 0.045 * math.sin(k * 4.6 + 0.4)))))
    for i in range(steps):
        for j in range(rows):
            a, t = base + i * (rows + 1) + j, (j + 0.5) / rows
            c.faces.append([a, a + 1, a + rows + 2, a + rows + 1])
            c.colors.append(HONEY if 0.44 < t < 0.58 and i < steps * 0.72 else color)
            c.smooth.append(True)


def arrow(c, x, z, turn):
    """ลูกธนูปักคาผ้า"""
    c.moves.append(Matrix.Translation((x, -0.10, z)) @ Matrix.Rotation(turn, 4, 'Y') @ Matrix.Rotation(math.radians(20), 4, 'X'))
    c.rod((0, 0, -0.05), (0, 0, 0.62), 0.021, WOOD)
    for k in range(3):
        for s in (-1, 1):
            c.wall([(0, 0.42 + k * 0.012), (s * 0.085, 0.50), (s * 0.085, 0.66), (0, 0.60)], 0.012, WHITE if s > 0 else (206, 104, 88))
    c.wall([(-0.055, -0.03), (0, -0.12), (0.055, -0.03)], 0.03, STEEL)
    c.moves.pop()


def torn(x):
    """ชายผ้าขาดวิ่น"""
    return max(0.0, 0.055 * math.sin(x * 9.1) + 0.05 * math.sin(x * 23.7 + 1.0) - 0.035) + (0.17 * max(0.0, 1 - abs(x + 1.16) / 0.11)) + (0.13 * max(0.0, 1 - abs(x - 1.52) / 0.09))


@banner('danger')
def _(c):
    red = (186, 84, 74)
    tails(c, red, None, 'torn', 0.16)
    cloth(c, -HALF, HALF, -TALL / 2, TALL / 2, red, wave=0.075, phase=0.6, bottom=torn, steps=220)
    for z in (0.262,):
        cloth(c, -HALF, HALF, z, z + 0.03, (240, 208, 146), y=-0.012, wave=0.075, phase=0.6, rows=1)
    arrow(c, -1.56, 0.02, math.radians(-38))
    arrow(c, 1.72, 0.10, math.radians(24))
    # หอกไขว้หลังตรา
    for s in (-1, 1):
        a = math.radians(52) * s
        tip = Vector((0.92 * math.sin(a), 0.16, EMBLEM - 0.10 + 0.92 * math.cos(a) * 0.80))
        root = Vector((-0.60 * math.sin(a), 0.16, EMBLEM - 0.10 - 0.60 * math.cos(a) * 0.80))
        c.rod(root, tip, 0.032, WOOD)
        way = (tip - root).normalized()
        side = Vector((way.z, 0, -way.x))
        for k, (w, h0, h1) in enumerate(((0.075, 0.0, 0.10), (0.075, 0.10, 0.30))):
            b0, b1 = tip + way * h0, tip + way * h1
            p = [b0 - side * (0.02 if k == 0 else w), b0 + side * (0.02 if k == 0 else w), b1 + side * (w if k == 0 else 0.004), b1 - side * (w if k == 0 else 0.004)]
            c.add([q + Vector((0, -0.03, 0)) for q in p], [(0, 1, 2, 3)], STEEL)
            c.add([q + Vector((0, 0.03, 0)) for q in p], [(3, 2, 1, 0)], STEEL)
        c.ball(tip - way * 0.02, 0.055, (206, 104, 88))


@banner('success')
def _(c):
    green = (94, 146, 108)
    tails(c, green, HONEY, 'fork')
    cloth(c, -HALF, HALF, -TALL / 2, TALL / 2, green, trim=HONEY, wave=0.07)
    laurel(c, HONEY, HONEY_LIGHT)
    for x in (-1.78, 1.78):
        star(c, x, 0.0, 0.13, HONEY)


@banner('era')
def _(c):
    blue = (88, 122, 172)
    tails(c, blue, HONEY, 'fork')
    cloth(c, -HALF, HALF, -TALL / 2, TALL / 2, blue, trim=HONEY, wave=0.07, phase=1.4)
    for s in (-1, 1):
        # ธงประจำเมืองไขว้หลังตรา
        a = math.radians(46) * s
        root = Vector((-0.30 * math.sin(a), 0.05, EMBLEM - 0.30 * math.cos(a)))
        tip = Vector((0.92 * math.sin(a), 0.05, EMBLEM - 0.10 + 0.92 * math.cos(a) * 0.86))
        c.rod(root, tip, 0.028, WOOD)
        c.ball(tip, 0.055, GOLD)
        way = (tip - root).normalized()
        pennant(c, tip - way * 0.07, tip - way * 0.43, Vector((s * 0.62, 0, -0.50)).normalized(), 0.60, (252, 246, 232))
        star(c, s * 1.78, 0.0, 0.12, HONEY, points=4)
        star(c, s * 1.50, 0.0, 0.07, HONEY_LIGHT, points=4)


@banner('hero')
def _(c):
    purple = (134, 112, 162)
    tails(c, purple, HONEY, 'fork')
    cloth(c, -HALF, HALF, -TALL / 2, TALL / 2, purple, trim=HONEY, wave=0.07, phase=2.2)
    # ปีกขนนกกางโอบตรา ขนยาวอยู่หลัง ขนสั้นซ้อนข้างหน้า
    for s in (-1, 1):
        rows = ((7, 0.86, 0.105, (248, 238, 214), (255, 253, 248)), (6, 0.60, 0.095, (246, 222, 170), (252, 244, 224)), (5, 0.36, 0.085, (226, 180, 104), (246, 218, 156)))
        for row, (count, size, wide, low, tip) in enumerate(rows):
            for i in range(count):
                k = i / (count - 1)
                a = math.radians(-4 + 68 * k)
                at = (s * (0.27 + 0.05 * (1 - k)), 0.10 - row * 0.09 - i * 0.012, EMBLEM - 0.17 + 0.25 * k)
                feather(c, at, (s * math.cos(a), math.sin(a)), size * (1 - 0.26 * abs(k - 0.45) - 0.10 * k), wide, low, tip, bend=0.20 * s)
        star(c, s * 1.74, 0.0, 0.13, HONEY)


def flag(c, x, z, w, h, color, lean):
    """ธงราวสามเหลี่ยมมุมมน ชายสะบัดนิดๆ"""
    base, steps, rows = len(c.points), 12, 8
    for i in range(steps + 1):
        k = i / steps
        half = w * (1 - k ** 1.35) + 0.012 * math.sqrt(max(0.0, 1 - k * k))
        for j in range(rows + 1):
            t = j / rows * 2 - 1
            c.points.append(c.moves[-1] @ Vector((x + half * t + lean * k * k, -0.10 - 0.05 * math.sin(k * 3 + t), z - h * k)))
    for i in range(steps):
        for j in range(rows):
            a = base + i * (rows + 1) + j
            c.faces.append([a, a + rows + 1, a + rows + 2, a + 1])
            c.colors.append(tuple(v * (1.0 - 0.10 * (i / steps)) for v in color))
            c.smooth.append(True)


@banner('festival')
def _(c):
    pink, colors = (222, 138, 142), [(224, 142, 146), (253, 242, 224), (240, 184, 134), (253, 242, 224)]
    tails(c, pink, None, 'fork', stripes=colors)
    cloth(c, -HALF, HALF, -TALL / 2, TALL / 2, (208, 118, 128), wave=0.07, phase=0.3)
    for z in (-TALL / 2, TALL / 2 - 0.09):
        cloth(c, -HALF, HALF, z, z + 0.09, pink, y=-0.014, wave=0.07, phase=0.3, stripes=colors, rows=2)
    # ธงราวห้อยใต้ผ้า เชือกหย่อนเป็นช่วงๆ
    flags = [(240, 204, 122), (142, 190, 150), (136, 174, 212), (238, 170, 126), (190, 160, 212)]
    hang = lambda x: -TALL / 2 - 0.035 + arch(x) - 0.055 * abs(math.sin(x * math.pi / 1.28))
    last = None
    for i in range(65):
        x = -1.92 + i * 0.06
        spot = (x, -0.10, hang(x))
        if last:
            c.rod(last, spot, 0.011, (150, 116, 90), sides=6)
        last = spot
    for i in range(11):
        x = -1.80 + i * 0.36
        flag(c, x, hang(x), 0.125, 0.23, flags[i % 5], 0.03 * math.sin(i * 1.9))
    for s in (-1, 1):
        for k, (dx, dz, r) in enumerate(((0.50, 0.03, 0.17), (0.80, -0.09, 0.135), (0.68, 0.24, 0.11))):
            for i in range(5):
                a = math.tau * i / 5 + k * 0.7 + 0.3
                c.ball((s * dx + r * 0.62 * math.cos(a), -0.08, EMBLEM - 0.06 + dz + r * 0.62 * math.sin(a)), (r * 0.56, r * 0.24, r * 0.56), [(246, 184, 194), (254, 244, 232), (250, 214, 148)][k], detail=3)
            c.ball((s * dx, -0.12, EMBLEM - 0.06 + dz), r * 0.30, [(250, 224, 150), (240, 190, 116), (206, 134, 92)][k], detail=3)
        for at, way in (((0.40, -0.14), (0.9, -0.1)), ((0.92, -0.16), (0.9, 0.35)), ((0.56, 0.20), (0.1, 0.9))):
            feather(c, (s * at[0], 0.02, EMBLEM + at[1]), (s * way[0], way[1]), 0.26, 0.06, (112, 150, 112), (158, 188, 134), bend=0.15 * s)


@banner('loss')
def _(c):
    slate, silver = (104, 116, 134), (206, 212, 220)
    tails(c, slate, None, 'plain', 0.15, 0.40)
    cloth(c, -HALF, HALF, -TALL / 2, TALL / 2, slate, wave=0.07, phase=3.0)
    for z in (-TALL / 2 + 0.05, TALL / 2 - 0.075):
        cloth(c, -HALF, HALF, z, z + 0.022, silver, y=-0.012, wave=0.07, phase=3.0, rows=1)
    # ดอกไม้ขาวกับใบเขียวหม่น
    for s in (-1, 1):
        for i in range(5):
            leaf(c, (s * (0.32 + i * 0.14), -0.05, EMBLEM - 0.17 - i * 0.012), (s, 0, 0.55 - i * 0.16), 0.24, (92, 128, 112) if i % 2 else (120, 154, 132))
        for dx, dz, r in ((0.46, -0.08, 0.16), (0.72, -0.13, 0.12)):
            for i in range(6):
                a = math.tau * i / 6 + 0.3
                leaf(c, (s * dx, -0.10, EMBLEM + dz), (math.cos(a), -0.35, math.sin(a)), r, (246, 248, 252))
            c.ball((s * dx, -0.16, EMBLEM + dz), r * 0.26, (250, 214, 120), detail=2)


def noise(high, wide, step, seed):
    """ลายสุ่มนุ่มๆ -1 ถึง 1 step คือขนาดจุดแนวตั้งและแนวนอน"""
    dots = np.random.default_rng(seed).random((high // step[0] + 3, wide // step[1] + 3), np.float32)
    grown = Image.fromarray(dots).resize((wide + step[1] * 2, high + step[0] * 2), Image.BICUBIC)
    return np.array(grown)[step[0]:step[0] + high, step[1]:step[1] + wide] * 2 - 1


def between(a, ys, xs):
    """อ่านสีระหว่างจุด ขอบจึงไม่เป็นขั้น"""
    y, x = ys.astype(int), xs.astype(int)
    fy, fx = (ys - y)[..., None], (xs - x)[..., None]
    return (a[y, x] * (1 - fx) + a[y, x + 1] * fx) * (1 - fy) + (a[y + 1, x] * (1 - fx) + a[y + 1, x + 1] * fx) * fy


def painted(name):
    """ลงเส้นสีน้ำตาลหม่นบางๆ แทนเส้นดำ แล้วระบายทับให้เห็นรอยพู่กันและขอบสั่นนิดๆ เหมือนวาดมือ"""
    kept, icons.LINE = icons.LINE, np.array([0.33, 0.24, 0.25], np.float32)
    im = icons.inked(icons.shoot(), icons.shoot('normal'), icons.shoot('depth'), 3, 0.42)
    icons.LINE = kept
    a = np.array(im).astype(np.float32)
    high, wide = a.shape[:2]
    ys, xs = np.mgrid[0:high, 0:wide]
    dx, dy = noise(high, wide, (44, 44), 3) * 1.6, noise(high, wide, (44, 44), 4) * 1.6
    a[..., :3] *= a[..., 3:] / 255
    a = between(a, np.clip(ys + dy, 0, high - 1.01), np.clip(xs + dx, 0, wide - 1.01))
    a[..., :3] = np.where(a[..., 3:] > 0.5, a[..., :3] * 255 / np.maximum(a[..., 3:], 0.5), 0)
    # พู่กันแบนเดินเฉียง ไม่เป็นเส้นลายไม้
    lean = noise(high + wide // 3 + 1, wide, (12, 60), 5)[ys + xs // 3, xs]
    strokes = 0.050 * lean + 0.030 * noise(high, wide, (40, 70), 6) + 0.014 * noise(high, wide, (3, 3), 7)
    a[..., :3] = np.clip(a[..., :3] * (1 + strokes[..., None]), 0, 255)
    return Image.fromarray(a.round().astype(np.uint8), 'RGBA')


def main():
    chosen = sys.argv[1].split(',') if len(sys.argv) > 1 else list(BANNERS)
    os.makedirs(OUT, exist_ok=True)
    icons.stage()
    scene = bpy.context.scene
    scene.render.resolution_x, scene.render.resolution_y = round(WIDE * 200) * icons.ZOOM, round(HIGH * 200) * icons.ZOOM
    scene.camera.data.ortho_scale = WIDE
    tilt = math.radians(6)
    way = Vector((0, -math.cos(tilt), math.sin(tilt)))
    scene.camera.rotation_euler = way.to_track_quat('Z', 'Y').to_euler()
    scene.camera.location = way * 20 + Vector((0, 0, MIDDLE))
    # แดดนุ่ม เงาจึงไม่คม
    bpy.data.lights['sun'].angle, bpy.data.lights['sun'].energy = 0.9, 3.2
    keep = set(scene.collection.objects)
    for name in chosen:
        R.seed(name)
        clay = Clay()
        BANNERS[name](clay)
        clay.make(0.0)
        picture = painted(name)
        path = f'{OUT}/{name}.png'
        picture.save(path, optimize=True)
        if not os.path.exists(path + '.import'):
            open(path + '.import', 'w').write(icons.SETTINGS)
        for thing in set(scene.collection.objects) - keep:
            bpy.data.objects.remove(thing)
        print('done', name, flush=True)


if __name__ == '__main__':
    main()
