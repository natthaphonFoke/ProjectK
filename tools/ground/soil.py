"""วาดลายดินด้วยรอยพู่กัน ปูต่อกันได้ทุกด้าน: r ดินบนพื้นราบ g หน้าตลิ่ง (แนวตั้งคือความสูง) b หินที่ฝังในตลิ่ง
a ขีดพู่กันเล็กๆ เอียงๆ กับเม็ดทราย
ใช้: python tools/ground/soil.py assets/ground/soil_paint.png
ค่ากลางคือ 0.5 สีจริงอยู่ใน view3d/painted/ground.gdshader"""
import sys

import cv2
import numpy as np

SIZE = 1024
rng = np.random.default_rng(7)


def dab(canvas, x, y, long, wide, angle, value, alpha, bristle=0.6):
    """พู่กันหนึ่งที ปลายมน มีรอยขนแปรงตามยาว"""
    reach = int(max(long, wide) + 3)
    ys, xs = np.mgrid[-reach:reach + 1, -reach:reach + 1].astype(np.float32)
    c, s = np.cos(angle), np.sin(angle)
    u = (xs * c + ys * s) / long
    v = (-xs * s + ys * c) / wide
    v = v + 0.35 * (rng.random() - 0.5) * u * u
    body = np.clip((1.0 - u * u - v * v) * 3.0, 0, 1)
    if bristle:
        hairs = np.interp(v, np.linspace(-1.4, 1.4, 15), rng.random(15))
        fade = np.clip(0.5 + 0.5 * u * (1 if rng.random() < 0.5 else -1), 0, 1)
        body *= np.clip(1.0 - bristle * hairs * (0.35 + 1.3 * fade), 0, 1)
    body *= alpha
    rows = (np.arange(-reach, reach + 1) + int(y)) % SIZE
    cols = (np.arange(-reach, reach + 1) + int(x)) % SIZE
    grid = np.ix_(rows, cols)
    canvas[grid] = canvas[grid] * (1 - body) + value * body


def rough(across, down, seed, layers=4):
    """noise หลายชั้น ต่อขอบได้ across และ down คือจำนวนลอนต่อแผ่น"""
    total = np.zeros((SIZE, SIZE), np.float32)
    power = 1.0
    for i in range(layers):
        small = np.random.default_rng(seed + i).random((down * 2**i, across * 2**i)).astype(np.float32) - 0.5
        wide = np.pad(small, ((4, 4), (4, 4)), mode="wrap")
        fx, fy = SIZE / (across * 2**i), SIZE / (down * 2**i)
        big = cv2.resize(wide, None, fx=fx, fy=fy, interpolation=cv2.INTER_CUBIC)
        total += big[int(4 * fy):int(4 * fy) + SIZE, int(4 * fx):int(4 * fx) + SIZE] * power
        power *= 0.5
    return total


def warp(field, dx, dy):
    ys, xs = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    return cv2.remap(field, (xs + dx) % SIZE, (ys + dy) % SIZE, cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)


def lit(height, strength):
    """แสงจากบนซ้าย"""
    dx = np.roll(height, -2, 1) - np.roll(height, 2, 1)
    dy = np.roll(height, -2, 0) - np.roll(height, 2, 0)
    return dx * 0.5 * strength + dy * strength, np.arctan2(dy, dx) + np.pi / 2


def soften(field, size):
    wide = np.pad(field, 64, mode="wrap")
    return cv2.GaussianBlur(wide, (0, 0), size)[64:-64, 64:-64]


def brush(source, turn, passes, jitter):
    """วาดภาพต้นแบบใหม่ด้วยพู่กันจากใหญ่ไปเล็ก ทีแปรงลากตามรูปทรง"""
    canvas = soften(source, 24)
    for count, long, wide, alpha in passes:
        look = soften(source, wide * 0.5)
        for _ in range(count):
            x, y = rng.integers(0, SIZE, 2)
            grow = rng.uniform(0.6, 1.35)
            dab(canvas, x, y, long * grow, wide * grow, turn[y, x] + rng.normal(0, 0.22), look[y, x] + rng.normal(0, jitter), alpha * rng.uniform(0.6, 1), 0.7)
    return canvas


def paint_floor():
    height = warp(rough(5, 5, 11, 5), rough(4, 4, 21) * 150, rough(4, 4, 31) * 150)
    light, _ = lit(soften(height, 3), 5.0)
    source = 0.5 + 0.30 * soften(height, 6) + light
    flow = rough(3, 3, 41, 2) * 2.0 + 0.45
    return brush(source, flow, [(300, 90, 26, 0.7), (1500, 44, 12, 0.7), (4200, 20, 5, 0.65)], 0.035)


def paint_bank():
    bend = rough(4, 3, 51) * 150
    # น้ำกัดเป็นร่องลงมา สันมนระหว่างร่อง แล้วมีชั้นดินแทรก
    grooves = -np.abs(warp(rough(9, 3, 61, 3), bend, rough(4, 4, 71) * 90))
    ys = np.mgrid[0:SIZE, 0:SIZE][0].astype(np.float32)
    layers = np.sin((ys + bend * 0.7) / SIZE * 2 * np.pi * 6) * 0.05
    clods = warp(rough(16, 16, 81, 3), bend * 0.4, bend * 0.3)
    height = grooves * 0.9 + layers + clods * 0.22
    # หินฝังเป็นกลุ่ม ก้อนไม่กลมเท่ากัน
    stones = np.zeros_like(height)
    knobs = np.zeros_like(height)
    for _ in range(13):
        middle = rng.integers(0, SIZE, 2)
        for _ in range(rng.integers(1, 5)):
            y, x = (middle + rng.normal(0, 46, 2)).astype(int) % SIZE
            long = rng.uniform(10, 34)
            wide = long * rng.uniform(0.55, 0.85)
            shape = np.ones_like(height)
            dab(shape, x, y, long, wide, rng.normal(0, 0.35), 0.0, 1.0, 0)
            stones = np.maximum(stones, 1 - shape)
            knobs = np.maximum(knobs, soften(1 - shape, long * 0.25) * 0.10)
    height = height * (1 - stones * 0.8) + knobs
    light, slope = lit(soften(height, 2.2), 4.2)
    source = 0.5 + 0.55 * soften(height - height.mean(), 5) + light
    done = brush(source, slope, [(300, 80, 24, 0.7), (1500, 38, 11, 0.7), (5200, 17, 4.6, 0.7)], 0.035)
    return done, soften(stones, 1.2)


def paint_ticks():
    """ขีดสั้นๆ เอียงไปทางเดียวกันเกือบหมด เข้มเป็นหลัก สว่างบ้าง รวมเป็นกลุ่มหนาบางไม่เท่ากัน"""
    canvas = np.full((SIZE, SIZE), 0.5, np.float32)
    crowd = rough(5, 5, 91, 3)
    for count, long, wide, power in [(9000, 7, 3.2, 0.20), (5200, 13, 3.6, 0.25), (900, 21, 4.2, 0.22)]:
        for _ in range(count):
            x, y = rng.integers(0, SIZE, 2)
            if rng.random() > 0.55 + crowd[y, x] * 1.3:
                continue
            grow = rng.uniform(0.6, 1.4)
            turn = 1.02 + rng.normal(0, 0.30) if rng.random() < 0.8 else -0.75 + rng.normal(0, 0.35)
            deep = -power if rng.random() < 0.66 else power * 0.75
            dab(canvas, x, y, long * grow, wide * rng.uniform(0.7, 1.2), turn, 0.5 + deep * rng.uniform(0.6, 1.4), rng.uniform(0.5, 0.95), 0.4)
    return canvas + 0.5 - canvas.mean()


floor = paint_floor()
bank, stones = paint_bank()
ticks = paint_ticks()
floor = 0.5 + (floor - floor.mean()) / floor.std() * 0.085
bank = np.clip(0.5 + (bank - bank.mean()) / bank.std() * 0.135, 0.14, 0.88)
picture = np.clip(np.dstack([stones, bank, floor, np.clip(ticks, 0.08, 0.95)]) * 255, 0, 255).astype(np.uint8)
cv2.imwrite(sys.argv[1], picture)
cv2.imwrite(sys.argv[1] + ".look.png", np.hstack([picture[..., 2], picture[..., 1], picture[..., 3]])) if "--look" in sys.argv else None
print(floor.std(), bank.std(), stones.mean())
