"""ผืนผ้าประกาศกลางจอ (T082) ปั้นด้วยเครื่องมือเดียวกับ icons.py แต่ละเหตุการณ์หน้าตาต่างกัน
รัน: python tools/ui/banners.py [ชื่อ,ชื่อ]        แล้ว godot --headless --path . --import
ผล: assets/ui/banners ภาพ 1160x440 แสดงครึ่งขนาด 100 จุดบนจอคือหนึ่งหน่วย กลางผ้าอยู่ที่ z 0 วงตราอยู่ที่ z 0.60 รัศมี 0.33 (view/announcer.gd วาดทับ)"""
import math, os, sys
import bpy
import numpy as np
from mathutils import Matrix, Vector
import icons
from icons import R, Clay, mixed, GOLD, CREAM, WHITE, STEEL, WOOD

OUT = os.path.join(icons.ROOT, 'assets/ui/banners')
WIDE, HIGH, MIDDLE = 5.8, 2.2, 0.34
HALF, TALL = 2.12, 0.66
EMBLEM = 0.60
LEAF_GOLD = (240, 186, 66)
BANNERS = {}


def banner(name):
    def keep(make):
        BANNERS[name] = make
        return make
    return keep


def cloth(c, x0, x1, z0, z1, color, y=0.0, wave=0.05, phase=0.0, trim=None, bottom=None, drop=0.0, stripes=None, steps=110, rows=14):
    """ผืนผ้าเป็นลอน trim คือแถบขอบบนล่าง bottom(x) คือชายผ้าขาดขึ้นมาเท่าไร stripes คือสีสลับ"""
    base = len(c.points)
    for i in range(steps + 1):
        x = x0 + (x1 - x0) * i / steps
        low = z0 + (bottom(x) if bottom else 0.0)
        for j in range(rows + 1):
            t = j / rows
            z = low + (z1 - low) * t
            u = z / TALL + 0.5
            fold = wave * (math.sin(x * 3.3 + phase + u * 0.5) + 0.62 * math.sin(x * 7.1 + phase * 2 - u * 0.9)) * (1.25 - 0.4 * u)
            c.points.append(c.moves[-1] @ Vector((x, y + fold, z - drop * abs(x - x0) * (1 - t * 0.3))))
    for i in range(steps):
        for j in range(rows):
            a = base + i * (rows + 1) + j
            t = (j + 0.5) / rows
            tone = color
            if stripes:
                tone = stripes[int((x0 + (x1 - x0) * i / steps + 9) / 0.29) % len(stripes)]
            if trim and (t < 0.085 or t > 0.915 or 0.14 < t < 0.17 or 0.83 < t < 0.86):
                tone = trim
            x, z = x0 + (x1 - x0) * i / steps, t * 0.66
            # สีไม่เรียบเหมือนผ้าย้อม และเข้มลงใกล้ชายล่าง
            k = 1 + 0.05 * math.sin(x * 5.3 + z * 9 + phase) * math.sin(x * 2.1 - z * 6) + R.uniform(-0.012, 0.012) - 0.10 * (1 - t) ** 2
            c.faces.append([a, a + rows + 1, a + rows + 2, a + 1])
            c.colors.append(tuple(v * k for v in tone))
            c.smooth.append(True)


def tails(c, color, trim=None, cut='fork', drop=0.10, length=0.62, stripes=None):
    """ชายผ้าสองข้างพับไปข้างหลังแล้วโผล่ออกมา"""
    dark = mixed(color, (20, 14, 26), 0.38)
    for s in (-1, 1):
        c.moves.append(c.moves[-1] @ Matrix.Scale(-1, 4, (1, 0, 0)) if s < 0 else c.moves[-1])
        flip = len(c.faces)
        x0, x1, z0, z1 = HALF - 0.34, HALF + length, -TALL / 2 - 0.15, TALL / 2 - 0.15
        base, rows, steps = len(c.points), 14, 30
        for i in range(steps + 1):
            for j in range(rows + 1):
                t, k = j / rows, i / steps
                end = x1
                if cut == 'fork':
                    end = x1 - 0.30 * (1 - abs(t * 2 - 1))
                elif cut == 'torn':
                    end = x1 - (0.10 + 0.13 * math.sin(t * 19 + s) + 0.12 * math.sin(t * 41 + 1.3 * s))
                x = x0 + (end - x0) * k
                c.points.append(c.moves[-1] @ Vector((x, 0.34 + 0.05 * math.sin(x * 5 + s), z0 + (z1 - z0) * t - drop * (x - x0))))
        for i in range(steps):
            for j in range(rows):
                a, t = base + i * (rows + 1) + j, (j + 0.5) / rows
                tone = mixed(color, (20, 14, 26), 0.14)
                if stripes:
                    tone = stripes[int(i / 5) % len(stripes)]
                if trim and (t < 0.085 or t > 0.915):
                    tone = mixed(trim, (60, 30, 20), 0.12)
                c.faces.append([a, a + rows + 1, a + rows + 2, a + 1])
                c.colors.append(tone)
                c.smooth.append(True)
        # รอยพับสามเหลี่ยมใต้ผืนหน้า
        c.add([(HALF - 0.34, 0.20, -TALL / 2 - 0.15), (HALF - 0.02, 0.06, -TALL / 2), (HALF - 0.34, 0.06, -TALL / 2 + 0.02), (HALF - 0.34, 0.20, -TALL / 2 + 0.02)], [(0, 1, 2), (0, 1, 3)], dark)
        if s < 0:
            for f in c.faces[flip:]:
                f.reverse()
        c.moves.pop()


def leaf(c, at, way, size, color):
    """ใบรีแบนชี้ไปทาง way"""
    way = Vector(way).normalized()
    m = Matrix.Translation(at) @ way.to_track_quat('X', 'Y').to_matrix().to_4x4()
    c.moves.append(c.moves[-1] @ m)
    c.ball((size * 0.5, 0, 0), (size * 0.56, size * 0.13, size * 0.23), color, detail=2)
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


def star(c, x, z, r, color, y=-0.12, points=5):
    c.wall([(x + (r if i % 2 == 0 else r * 0.46) * math.sin(math.pi * i / points), z + (r if i % 2 == 0 else r * 0.46) * math.cos(math.pi * i / points)) for i in range(points * 2)], 0.06, color, Matrix.Translation((0, y, 0)))


def arrow(c, x, z, turn):
    """ลูกธนูปักคาผ้า"""
    c.moves.append(Matrix.Translation((x, -0.10, z)) @ Matrix.Rotation(turn, 4, 'Y') @ Matrix.Rotation(math.radians(20), 4, 'X'))
    c.rod((0, 0, -0.05), (0, 0, 0.62), 0.021, WOOD)
    for k in range(3):
        for s in (-1, 1):
            c.wall([(0, 0.42 + k * 0.012), (s * 0.085, 0.50), (s * 0.085, 0.66), (0, 0.60)], 0.012, WHITE if s > 0 else (226, 80, 66))
    c.wall([(-0.055, -0.03), (0, -0.12), (0.055, -0.03)], 0.03, STEEL)
    c.moves.pop()


def torn(x):
    """ชายผ้าขาดวิ่น"""
    return max(0.0, 0.055 * math.sin(x * 9.1) + 0.05 * math.sin(x * 23.7 + 1.0) - 0.035) + (0.17 * max(0.0, 1 - abs(x + 1.16) / 0.11)) + (0.13 * max(0.0, 1 - abs(x - 1.52) / 0.09))


@banner('danger')
def _(c):
    red = (190, 44, 42)
    tails(c, red, None, 'torn', 0.16)
    cloth(c, -HALF, HALF, -TALL / 2, TALL / 2, red, wave=0.075, phase=0.6, bottom=torn, steps=220)
    for z in (0.262,):
        cloth(c, -HALF, HALF, z, z + 0.03, (250, 214, 130), y=-0.012, wave=0.075, phase=0.6, rows=1)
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
        c.ball(tip - way * 0.02, 0.055, (226, 80, 66))


@banner('success')
def _(c):
    green = (54, 132, 84)
    tails(c, green, GOLD, 'fork')
    cloth(c, -HALF, HALF, -TALL / 2, TALL / 2, green, trim=GOLD, wave=0.07)
    laurel(c, (226, 166, 48), (255, 214, 96))
    for x in (-1.78, 1.78):
        star(c, x, 0.0, 0.13, GOLD)


@banner('era')
def _(c):
    blue = (46, 92, 172)
    tails(c, blue, GOLD, 'fork')
    cloth(c, -HALF, HALF, -TALL / 2, TALL / 2, blue, trim=GOLD, wave=0.07, phase=1.4)
    for s in (-1, 1):
        # ธงประจำเมืองไขว้หลังตรา
        a = math.radians(46) * s
        root = Vector((-0.30 * math.sin(a), 0.05, EMBLEM - 0.30 * math.cos(a)))
        tip = Vector((0.92 * math.sin(a), 0.05, EMBLEM - 0.10 + 0.92 * math.cos(a) * 0.86))
        c.rod(root, tip, 0.028, WOOD)
        c.ball(tip, 0.055, GOLD)
        way = (tip - root).normalized()
        side = Vector((s * 0.55, 0, -0.62)).normalized()
        top, low = tip - way * 0.08, tip - way * 0.44
        shape = [top, top + side * 0.52 + way * 0.04, (top + low) / 2 + side * 0.36, low + side * 0.50, low]
        for push, order in ((-0.02, 1), (0.02, -1)):
            for f in ((0, 1, 2), (0, 2, 4), (2, 3, 4)):
                c.add([shape[k] + Vector((0, push, 0)) for k in f][::order * s], [(0, 1, 2)], (244, 246, 250))
                c.add([shape[k] + Vector((0, push * 0.9, 0)) for k in f][::-order * s], [(0, 1, 2)], (244, 246, 250))
        star(c, s * 1.78, 0.0, 0.12, GOLD, points=4)
        star(c, s * 1.50, 0.0, 0.07, (255, 224, 130), points=4)


@banner('hero')
def _(c):
    purple = (112, 66, 160)
    tails(c, purple, GOLD, 'fork')
    cloth(c, -HALF, HALF, -TALL / 2, TALL / 2, purple, trim=GOLD, wave=0.07, phase=2.2)
    # ปีกทองสองข้างตรา
    for s in (-1, 1):
        for row, (count, size, color) in enumerate(((7, 0.62, (250, 246, 236)), (5, 0.44, (255, 226, 150)), (4, 0.28, (250, 194, 74)))):
            for i in range(count):
                a = math.radians(8 + i * (74 / count))
                p = Vector((s * (0.30 + 0.02 * i), -0.02 - row * 0.05, EMBLEM - 0.10 + i * 0.035))
                leaf(c, p, (s * math.cos(a), 0, math.sin(a) * 0.80), size * (1.0 - 0.055 * i) * 1.15, color)
        star(c, s * 1.78, 0.0, 0.13, GOLD)


@banner('festival')
def _(c):
    pink, colors = (232, 104, 116), [(236, 108, 118), (255, 238, 214), (244, 156, 84), (255, 238, 214)]
    tails(c, pink, None, 'fork', stripes=colors)
    cloth(c, -HALF, HALF, -TALL / 2, TALL / 2, (222, 84, 104), wave=0.07, phase=0.3)
    for z in (-TALL / 2, TALL / 2 - 0.09):
        cloth(c, -HALF, HALF, z, z + 0.09, pink, y=-0.014, wave=0.07, phase=0.3, stripes=colors, rows=2)
    # ธงราวห้อยใต้ผ้า
    flags = [(250, 194, 60), (98, 186, 120), (84, 150, 222), (244, 130, 70), (190, 120, 214)]
    for i in range(11):
        x = -1.90 + i * 0.38
        z = -TALL / 2 - 0.05 - 0.05 * math.sin(i / 10 * math.pi * 3) ** 2
        c.wall([(x - 0.13, z), (x + 0.13, z), (x, z - 0.24)], 0.02, flags[i % 5], Matrix.Translation((0, -0.07, 0)))
    for s in (-1, 1):
        for k, (dx, dz, r) in enumerate(((0.52, 0.02, 0.15), (0.80, -0.12, 0.12), (0.62, 0.24, 0.10))):
            for i in range(6):
                a = math.tau * i / 6 + k
                c.ball((s * dx + r * 0.62 * math.cos(a), -0.08, EMBLEM - 0.06 + dz + r * 0.62 * math.sin(a)), (r * 0.52, r * 0.26, r * 0.52), [(255, 168, 190), (255, 240, 226), (255, 206, 104)][k], detail=2)
            c.ball((s * dx, -0.12, EMBLEM - 0.06 + dz), r * 0.32, [(255, 224, 120), (250, 170, 70), (214, 110, 60)][k], detail=2)


@banner('loss')
def _(c):
    slate, silver = (76, 92, 116), (196, 206, 220)
    tails(c, slate, None, 'plain', 0.42, 0.40)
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
    keep = set(scene.collection.objects)
    for name in chosen:
        R.seed(name)
        clay = Clay()
        BANNERS[name](clay)
        clay.make(0.0)
        picture = icons.inked(icons.shoot(), icons.shoot('normal'), icons.shoot('depth'), 6, 0.8)
        path = f'{OUT}/{name}.png'
        picture.save(path, optimize=True)
        if not os.path.exists(path + '.import'):
            open(path + '.import', 'w').write(icons.SETTINGS)
        for thing in set(scene.collection.objects) - keep:
            bpy.data.objects.remove(thing)
        print('done', name, flush=True)


if __name__ == '__main__':
    main()
