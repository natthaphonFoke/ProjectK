"""สัญลักษณ์บนปุ่มและในหน้าต่าง (T082): รูปทรงสีเรียบ มีความหนา ขอบเข้ม เข้าชุดกับไอคอนจาก icons.py
รัน: python tools/ui/glyphs.py [ชื่อ,ชื่อ]        ต้องมี numpy pillow แล้ว godot --headless --path . --import
ผล: assets/ui/glyphs ภาพ 128x128 พิกัดในโค้ดเป็น 0 ถึง 100 แกน y ชี้ลง"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets/ui/glyphs')
SIZE, ZOOM = 128, 4
K = SIZE * ZOOM / 100
SETTINGS = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=true\nprocess/fix_alpha_border=true\ndetect_3d/compress_to=0\n'
INK = (30, 26, 30)
STEEL, STEEL_DARK, PALE = (142, 160, 196), (96, 112, 150), (226, 234, 246)
RED, BLUE, GOLD, GREEN, ORANGE, PURPLE = (228, 76, 64), (70, 134, 214), (250, 194, 60), (98, 186, 78), (244, 150, 58), (160, 112, 208)
WOOD, WOOD_DARK, WHITE, CREAM, SKIN = (178, 122, 76), (126, 82, 52), (252, 252, 250), (250, 236, 206), (246, 200, 164)


class Pen:
    def __init__(self):
        self.im = Image.new('RGBA', (SIZE * ZOOM, SIZE * ZOOM), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def poly(self, color, *points):
        self.d.polygon([(x * K, y * K) for x, y in points], fill=color + (255,))

    def disc(self, color, x, y, rx, ry=None):
        ry = rx if ry is None else ry
        self.d.ellipse(((x - rx) * K, (y - ry) * K, (x + rx) * K, (y + ry) * K), fill=color + (255,))

    def slab(self, color, x0, y0, x1, y1, r=4):
        self.d.rounded_rectangle((x0 * K, y0 * K, x1 * K, y1 * K), r * K, fill=color + (255,))

    def line(self, color, wide, *points):
        """เส้นหนาปลายมน"""
        for (ax, ay), (bx, by) in zip(points, points[1:]):
            n = max(math.hypot(bx - ax, by - ay), 0.01)
            sx, sy = -(by - ay) / n * wide / 2, (bx - ax) / n * wide / 2
            self.poly(color, (ax + sx, ay + sy), (bx + sx, by + sy), (bx - sx, by - sy), (ax - sx, ay - sy))
        for x, y in points:
            self.disc(color, x, y, wide / 2)

    def arc(self, color, wide, x, y, r, start, end, steps=28):
        """องศา 0 ชี้ขวา หมุนตามเข็ม"""
        turn = [math.radians(start + (end - start) * i / steps) for i in range(steps + 1)]
        self.line(color, wide, *[(x + r * math.cos(t), y + r * math.sin(t)) for t in turn])

    def cut(self, x, y, r):
        self.d.ellipse(((x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K), fill=(0, 0, 0, 0))


def star(p, color, x, y, r, inner=0.46, turn=-90):
    p.poly(color, *[(x + (r if i % 2 == 0 else r * inner) * math.cos(math.radians(turn + i * 36)), y + (r if i % 2 == 0 else r * inner) * math.sin(math.radians(turn + i * 36))) for i in range(10)])


def heart(p, color, x, y, r):
    points = []
    for i in range(60):
        t = math.tau * i / 60
        points.append((x + r * 16 * math.sin(t) ** 3 / 16, y - r * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 16))
    p.poly(color, *points)


def flag(p, color, light):
    p.line(WOOD, 7, (26, 12), (26, 90))
    wave = [(30 + 56 * i / 12, 4 * math.sin(i / 12 * math.tau)) for i in range(13)]
    p.poly(color, *[(x, 18 + w) for x, w in wave], (78, 38), *[(x, 58 + w) for x, w in wave[::-1]])
    p.disc(GOLD, 26, 11, 6)
    star(p, light, 52, 37, 12)


def bust(p, x, y, k, coat, hair):
    p.disc(coat, x, y + 34 * k, 23 * k, 24 * k)
    p.d.rectangle(((x - 24 * k) * K, (y + 36 * k) * K, (x + 24 * k) * K, (y + 60 * k) * K), fill=(0, 0, 0, 0)) if False else None
    p.disc(hair, x, y - 3 * k, 18 * k)
    p.disc(SKIN, x, y + 2 * k, 15 * k)


def house(p, x, y, k, roof=RED):
    p.slab(CREAM, x - 26 * k, y, x + 26 * k, y + 36 * k, 2)
    p.slab(WOOD_DARK, x - 8 * k, y + 14 * k, x + 8 * k, y + 36 * k, 2)
    p.poly(roof, (x, y - 32 * k), (x + 38 * k, y + 4 * k), (x + 32 * k, y + 9 * k), (x - 32 * k, y + 9 * k), (x - 38 * k, y + 4 * k))


def triangle(p, color, x, y, r):
    p.line(color, 6, (x - r * 0.62, y - r), (x + r * 0.82, y), (x - r * 0.62, y + r), (x - r * 0.62, y - r))
    p.poly(color, (x - r * 0.62, y - r), (x + r * 0.82, y), (x - r * 0.62, y + r))


GLYPHS = {}


def glyph(make):
    GLYPHS[make.__name__.rstrip('_')] = make
    return make


@glyph
def alert(p):
    p.line(ORANGE, 12, (50, 18), (84, 78), (16, 78), (50, 18))
    p.poly(ORANGE, (50, 18), (84, 78), (16, 78))
    p.line(WHITE, 9, (50, 38), (50, 56))
    p.disc(WHITE, 50, 70, 5.4)


@glyph
def arrow(p):
    p.poly(STEEL, (12, 38), (50, 38), (50, 18), (90, 50), (50, 82), (50, 62), (12, 62))


@glyph
def check(p):
    p.line(GREEN, 19, (20, 52), (41, 74), (80, 28))


@glyph
def close(p):
    p.line(RED, 18, (25, 25), (75, 75))
    p.line(RED, 18, (75, 25), (25, 75))


@glyph
def pause(p):
    p.slab(STEEL, 23, 20, 43, 80, 5)
    p.slab(STEEL, 57, 20, 77, 80, 5)


@glyph
def play(p):
    triangle(p, STEEL, 48, 50, 30)


@glyph
def fast(p):
    triangle(p, STEEL, 32, 50, 24)
    triangle(p, STEEL, 66, 50, 24)


@glyph
def faster(p):
    for x in (22, 48, 74):
        triangle(p, STEEL, x, 50, 19)


@glyph
def next_(p):
    p.line(STEEL, 17, (38, 22), (66, 50), (38, 78))


@glyph
def festival(p):
    p.arc(WOOD, 5, 50, -26, 68, 48, 132)
    for x, y, color in ((18, 32, RED), (39, 40, GOLD), (61, 40, BLUE), (82, 32, GREEN)):
        p.poly(color, (x - 11, y - 1), (x + 11, y - 1), (x, y + 28))
    star(p, GOLD, 50, 82, 12)


@glyph
def flag_(p):
    flag(p, GREEN, WHITE)


@glyph
def flag_red(p):
    flag(p, RED, GOLD)


@glyph
def flag_blue(p):
    flag(p, BLUE, WHITE)


@glyph
def flag_gold(p):
    flag(p, GOLD, RED)


@glyph
def food(p):
    p.line(WOOD_DARK, 6, (50, 34), (54, 16))
    p.disc(RED, 37, 57, 25, 27)
    p.disc(RED, 63, 57, 25, 27)
    p.disc(GREEN, 68, 20, 14, 7)
    p.disc((255, 166, 150), 30, 48, 6, 9)


@glyph
def heart_(p):
    heart(p, RED, 50, 47, 40)
    p.disc((255, 170, 160), 32, 34, 6.5, 5)


@glyph
def hammer(p):
    p.line(WOOD, 13, (22, 88), (60, 40))
    p.line(WOOD_DARK, 5, (18, 84), (48, 46))
    p.poly(STEEL, (36, 22), (56, 8), (90, 42), (76, 56), (62, 44), (56, 48))
    p.poly(PALE, (38, 21), (56, 8), (66, 18), (46, 30))
    p.poly(STEEL_DARK, (80, 32), (92, 44), (76, 60), (66, 48))


@glyph
def drop(p):
    p.poly(BLUE, *[(50 + 31 * math.sin(t) * (0.5 - 0.5 * math.cos(t)) ** 0.62, 52 - 44 * math.cos(t)) for t in [math.tau * i / 60 for i in range(60)]])
    p.arc(PALE, 7, 50, 62, 19, 90, 170)


@glyph
def letter(p):
    p.poly(PALE, (8, 26), (92, 26), (92, 80), (8, 80))
    p.line(STEEL_DARK, 5, (10, 79), (40, 52))
    p.line(STEEL_DARK, 5, (90, 79), (60, 52))
    p.poly(STEEL, (8, 26), (92, 26), (54, 60), (46, 60))
    p.disc(RED, 50, 56, 14)
    star(p, GOLD, 50, 56, 8)


@glyph
def dream(p):
    for x, y, r in [(32, 42, 21), (54, 32, 24), (73, 45, 19), (50, 52, 22)]:
        p.disc(PALE, x, y, r)
    p.disc(PALE, 26, 76, 8)
    p.disc(PALE, 14, 89, 5)
    star(p, GOLD, 52, 42, 19)


@glyph
def help_(p):
    p.arc(BLUE, 15, 50, 34, 19, 180, 405)
    p.line(BLUE, 15, (63, 48), (51, 60), (50, 64))
    p.disc(BLUE, 50, 85, 8.6)


@glyph
def home(p):
    house(p, 50, 50, 1.08)


@glyph
def leave(p):
    p.slab(WOOD, 14, 10, 56, 90, 4)
    p.slab(WOOD_DARK, 22, 18, 48, 90, 2)
    p.disc(GOLD, 42, 55, 4)
    p.poly(GREEN, (46, 42), (66, 42), (66, 28), (94, 50), (66, 72), (66, 58), (46, 58))


@glyph
def lock(p):
    p.arc(STEEL, 10, 50, 40, 19, 180, 360)
    p.line(STEEL, 10, (31, 40), (31, 52))
    p.line(STEEL, 10, (69, 40), (69, 52))
    p.slab(GOLD, 20, 46, 80, 90, 8)
    p.disc(INK, 50, 64, 6)
    p.line(INK, 6, (50, 66), (50, 76))


@glyph
def look(p):
    shape = [(6 + 88 * i / 24, 50 - 32 * math.sin(math.pi * i / 24)) for i in range(25)]
    p.poly(WHITE, *shape, *[(x, 100 - y) for x, y in shape[::-1]])
    p.disc(BLUE, 50, 50, 20)
    p.disc(INK, 50, 50, 10)
    p.disc(WHITE, 57, 43, 4.5)


@glyph
def map_(p):
    p.poly((232, 206, 150), (8, 22), (36, 14), (36, 78), (8, 86))
    p.poly((206, 176, 120), (36, 14), (64, 22), (64, 86), (36, 78))
    p.poly((232, 206, 150), (64, 22), (92, 14), (92, 78), (64, 86))
    for x, y in ((18, 66), (28, 56), (41, 52), (52, 58)):
        p.disc(RED, x, y, 3.6)
    p.line(RED, 6, (70, 38), (84, 52))
    p.line(RED, 6, (84, 38), (70, 52))


@glyph
def minus(p):
    p.slab(STEEL, 16, 40, 84, 60, 6)


@glyph
def plus(p):
    p.slab(GREEN, 16, 40, 84, 60, 6)
    p.slab(GREEN, 40, 16, 60, 84, 6)


@glyph
def music(p):
    p.poly(PURPLE, (34, 20), (82, 10), (82, 26), (34, 36))
    p.line(PURPLE, 7, (37, 26), (37, 76))
    p.line(PURPLE, 7, (79, 16), (79, 66))
    p.disc(PURPLE, 27, 78, 14, 11)
    p.disc(PURPLE, 69, 68, 14, 11)


@glyph
def night(p):
    p.disc(GOLD, 46, 50, 38)
    p.cut(64, 38, 32)
    star(p, (255, 224, 130), 74, 34, 15)


@glyph
def people(p):
    bust(p, 66, 34, 0.98, BLUE, (232, 180, 96))
    bust(p, 35, 38, 1.06, RED, (120, 76, 48))


@glyph
def rest(p):
    p.line(WOOD, 8, (10, 34), (10, 84))
    p.line(WOOD, 8, (90, 54), (90, 84))
    p.slab(WOOD, 8, 62, 92, 76, 3)
    p.slab(WHITE, 15, 44, 40, 62, 7)
    p.slab(BLUE, 34, 44, 90, 64, 7)
    p.line(STEEL_DARK, 6, (56, 12), (74, 12), (56, 30), (74, 30))


@glyph
def retreat(p):
    house(p, 62, 50, 0.86, BLUE)
    p.poly(RED, (4, 58), (26, 58), (26, 44), (52, 66), (26, 88), (26, 74), (4, 74))


@glyph
def sack(p):
    p.disc((206, 158, 100), 50, 64, 34, 28)
    p.poly((206, 158, 100), (36, 40), (64, 40), (80, 62), (20, 62))
    p.poly((226, 184, 128), (30, 12), (42, 18), (50, 11), (58, 18), (70, 12), (62, 34), (38, 34))
    p.line(RED, 8, (36, 37), (64, 37))
    p.disc(GOLD, 50, 66, 12)


@glyph
def save(p):
    p.poly(BLUE, (14, 14), (72, 14), (86, 28), (86, 86), (14, 86))
    p.slab(PALE, 32, 14, 66, 38, 2)
    p.slab(STEEL_DARK, 52, 18, 60, 34, 1)
    p.slab(WHITE, 26, 52, 74, 86, 2)
    p.line(STEEL, 4, (34, 63), (66, 63))
    p.line(STEEL, 4, (34, 74), (58, 74))


@glyph
def screen(p):
    p.slab(STEEL_DARK, 38, 66, 62, 86, 2)
    p.slab(STEEL_DARK, 26, 82, 74, 90, 3)
    p.slab(STEEL, 8, 14, 92, 72, 7)
    p.slab((120, 200, 236), 16, 22, 84, 64, 3)
    p.poly(GREEN, (16, 64), (38, 42), (52, 55), (64, 46), (84, 64))


@glyph
def search(p):
    p.line(WOOD, 15, (62, 62), (84, 84))
    p.disc(STEEL, 42, 42, 33)
    p.disc((196, 232, 248), 42, 42, 22)
    p.arc(WHITE, 5, 42, 42, 14, 190, 260)


@glyph
def settings(p):
    n = 8
    for i in range(n):
        a = math.tau * (i + 0.5) / n
        x, y = math.cos(a), math.sin(a)
        p.poly(WOOD, *[(50 + r * x + s * y, 50 + r * y - s * x) for r, s in ((22, -11), (44, -8), (44, 8), (22, 11))])
    p.disc(WOOD, 50, 50, 32)
    p.disc((214, 164, 110), 50, 50, 22)
    p.cut(50, 50, 11)


@glyph
def shield(p):
    shape = [(50, 6), (86, 18), (84, 48), (72, 74), (50, 93), (28, 74), (16, 48), (14, 18)]
    p.poly(BLUE, *shape)
    p.poly(GOLD, (43, 9), (57, 9), (57, 87), (50, 93), (43, 87))
    p.poly(GOLD, (15, 36), (85, 36), (84, 50), (16, 50))


@glyph
def strength(p):
    """แขนเบ่งกล้าม"""
    p.line(SKIN, 25, (20, 76), (60, 78))
    p.disc(SKIN, 42, 62, 21, 19)
    p.line(SKIN, 23, (72, 74), (70, 40))
    p.disc(SKIN, 68, 28, 17, 16)
    p.line(ORANGE, 5, (60, 25), (74, 22))
    p.line(ORANGE, 5, (61, 34), (76, 31))
    p.arc(ORANGE, 5, 44, 64, 13, 200, 300)
    p.slab(RED, 6, 60, 24, 94, 5)


@glyph
def agility(p):
    """รองเท้าติดปีก"""
    p.poly(ORANGE, (40, 14), (68, 14), (68, 50), (88, 60), (94, 72), (92, 82), (36, 82), (38, 50))
    p.slab(WOOD_DARK, 32, 78, 95, 92, 6)
    p.slab(CREAM, 36, 10, 72, 24, 5)
    for i, wide in enumerate((34, 27, 18)):
        p.line(WHITE, 11, (42, 38 + i * 12), (42 - wide, 30 + i * 13))


@glyph
def vigor(p):
    heart(p, GREEN, 50, 48, 42)
    p.slab(WHITE, 43, 28, 57, 70, 4)
    p.slab(WHITE, 29, 42, 71, 56, 4)


def bottle(p, color, light):
    """ขวดยาก้นกลม"""
    p.slab(PALE, 40, 18, 60, 48, 4)
    p.disc(PALE, 50, 62, 33, 30)
    p.disc(color, 50, 65, 27, 23)
    p.disc(light, 38, 58, 7, 6)
    p.slab(WOOD, 38, 6, 62, 21, 4)
    p.slab(GOLD, 35, 26, 65, 34, 3)


@glyph
def potion_heal(p):
    bottle(p, RED, (255, 170, 160))
    p.slab(WHITE, 47, 56, 54, 80, 2)
    p.slab(WHITE, 38, 64, 63, 71, 2)


@glyph
def potion_strength(p):
    bottle(p, ORANGE, (255, 214, 150))
    p.poly(WHITE, (50, 52), (64, 67), (56, 67), (56, 82), (44, 82), (44, 67), (36, 67))


@glyph
def potion_stamina(p):
    bottle(p, BLUE, (176, 214, 250))
    p.poly(WHITE, (56, 50), (38, 70), (49, 70), (44, 86), (63, 64), (52, 64))


@glyph
def armor(p):
    """เกราะอก"""
    p.disc(STEEL_DARK, 20, 32, 14, 15)
    p.disc(STEEL_DARK, 80, 32, 14, 15)
    p.poly(STEEL, (26, 16), (38, 16), (50, 28), (62, 16), (74, 16), (80, 48), (72, 78), (50, 90), (28, 78), (20, 48))
    p.poly(PALE, (30, 24), (42, 30), (46, 52), (30, 50))
    p.poly(GOLD, (46, 30), (54, 30), (54, 88), (50, 90), (46, 88))
    p.slab(WOOD_DARK, 25, 62, 75, 72, 4)


def medal(p, color, dark, light, stars):
    """ตรากิลด์: เหรียญกลมห้อยริบบิ้น ดาวเพิ่มตามขั้น"""
    p.poly(RED, (24, 6), (46, 6), (58, 46), (38, 52))
    p.poly(BLUE, (76, 6), (54, 6), (42, 46), (62, 52))
    p.disc(dark, 50, 62, 33)
    p.disc(color, 50, 62, 26)
    p.arc(light, 5, 50, 62, 22, 0, 360, 60)
    for x, y, r in {1: [(50, 63, 17)], 2: [(39, 64, 12), (61, 64, 12)], 3: [(50, 52, 11), (38, 70, 11), (62, 70, 11)]}.get(stars, []):
        star(p, WHITE, x, y, r, 0.5)
    if stars == 0:
        p.line(CREAM, 7, (40, 74), (60, 52))
        p.line(CREAM, 7, (40, 52), (60, 74))


@glyph
def rank_wood(p):
    medal(p, WOOD, WOOD_DARK, (208, 158, 110), 0)


@glyph
def rank_bronze(p):
    medal(p, (214, 134, 84), (154, 86, 56), (240, 182, 138), 1)


@glyph
def rank_silver(p):
    medal(p, (186, 200, 222), STEEL_DARK, PALE, 2)


@glyph
def rank_gold(p):
    medal(p, GOLD, (206, 140, 40), (255, 232, 160), 3)


@glyph
def stance_press(p):
    """บุกหนัก: ดาบพุ่งไปข้างหน้า"""
    p.poly(PALE, (94, 10), (92, 28), (48, 68), (36, 56), (76, 12))
    p.line(GOLD, 10, (28, 50), (54, 76))
    p.line(WOOD_DARK, 10, (36, 68), (20, 84))
    p.line(RED, 8, (12, 46), (34, 26))
    p.line(RED, 8, (10, 24), (22, 13))


@glyph
def stance_guard(p):
    """ตั้งรับ: โล่กลมมีหมุดทอง"""
    p.disc(WOOD_DARK, 50, 50, 42)
    p.disc(GREEN, 50, 50, 34)
    p.poly(CREAM, (44, 17), (56, 17), (56, 83), (44, 83))
    p.poly(CREAM, (17, 44), (83, 44), (83, 56), (17, 56))
    p.disc(GOLD, 50, 50, 13)


@glyph
def stance_feint(p):
    """ล่อหลอก: หน้ากากยิ้มครึ่งหน้า"""
    p.disc(PURPLE, 29, 43, 24, 21)
    p.disc(PURPLE, 71, 43, 24, 21)
    p.slab(PURPLE, 34, 28, 66, 50, 8)
    p.disc(WHITE, 30, 42, 11, 8)
    p.disc(WHITE, 70, 42, 11, 8)
    p.disc(INK, 33, 43, 5)
    p.disc(INK, 73, 43, 5)
    p.disc(GOLD, 50, 26, 7)
    p.line(GOLD, 6, (90, 48), (96, 78))


@glyph
def sound(p):
    p.poly(STEEL, (8, 36), (24, 36), (50, 14), (50, 86), (24, 64), (8, 64))
    p.arc(ORANGE, 8, 50, 50, 20, -48, 48)
    p.arc(ORANGE, 8, 50, 50, 37, -48, 48)


@glyph
def star_(p):
    star(p, GOLD, 50, 53, 44, 0.48)


@glyph
def swords(p):
    for s in (-1, 1):
        q = lambda x, y: (50 + s * (x - 50), y)
        p.poly(PALE, q(80, 6), q(90, 6), q(90, 16), q(38, 72), q(28, 62))
        p.line(GOLD, 9, q(22, 56), q(44, 78))
        p.line(WOOD_DARK, 9, q(28, 72), q(14, 86))


@glyph
def time(p):
    p.disc(GOLD, 50, 50, 42)
    p.disc(WHITE, 50, 50, 31)
    p.line(INK, 7, (50, 52), (50, 30))
    p.line(INK, 7, (50, 52), (66, 60))


@glyph
def tower(p):
    p.poly(STEEL, (28, 36), (72, 36), (78, 90), (22, 90))
    p.slab(STEEL, 18, 22, 82, 42, 2)
    for x in (18, 42, 66):
        p.slab(STEEL, x, 9, x + 16, 28, 2)
    p.slab(WOOD_DARK, 41, 62, 59, 90, 8)


@glyph
def undo(p):
    p.arc(STEEL, 17, 54, 54, 25, -100, 90)
    p.poly(STEEL, (6, 30), (46, 4), (46, 56))


@glyph
def redo(p):
    p.arc(STEEL, 17, 46, 54, 25, 90, 280)
    p.poly(STEEL, (94, 30), (54, 4), (54, 56))


@glyph
def welcome(p):
    bust(p, 38, 36, 1.12, GREEN, (150, 96, 58))
    p.slab(GOLD, 62, 34, 96, 46, 4)
    p.slab(GOLD, 73, 23, 85, 57, 4)


@glyph
def grid(p):
    for i in range(3):
        for j in range(3):
            x, y = 50 + (i - j) * 15.5, 20 + (i + j) * 15
            p.poly((122, 186, 74) if (i + j) % 2 else (148, 206, 92), (x, y - 13), (x + 13.5, y), (x, y + 13), (x - 13.5, y))


@glyph
def compass(p):
    p.disc(WHITE, 50, 50, 46)
    p.disc((226, 232, 238), 50, 50, 38)
    p.disc(WHITE, 50, 50, 34)
    for a in (90, 180, 270):
        x, y = math.sin(math.radians(a)), -math.cos(math.radians(a))
        p.line(STEEL, 4, (50 + 27 * x, 50 + 27 * y), (50 + 31 * x, 50 + 31 * y))
    p.poly(RED, (50, 14), (62, 50), (38, 50))
    p.poly(STEEL, (50, 86), (62, 50), (38, 50))
    p.disc(WHITE, 50, 50, 5)


@glyph
def check_off(p):
    p.slab((206, 212, 218), 10, 10, 90, 90, 18)
    p.slab(WHITE, 18, 18, 82, 82, 12)


@glyph
def check_on(p):
    p.slab(GREEN, 10, 10, 90, 90, 18)
    p.line(WHITE, 13, (30, 52), (45, 67), (72, 34))


@glyph
def switch_off(p):
    p.slab((200, 206, 212), 4, 27, 96, 73, 23)
    p.disc(WHITE, 27, 50, 18)


@glyph
def switch_on(p):
    p.slab(GREEN, 4, 27, 96, 73, 23)
    p.disc(WHITE, 73, 50, 18)


@glyph
def knob(p):
    p.disc(WHITE, 50, 50, 42)
    p.disc(GOLD, 50, 50, 22)


# ไม่มีความหนา ใช้เป็นส่วนของช่องกาและแถบเลื่อน
FLAT = ('check_off', 'check_on', 'switch_off', 'switch_on', 'knob', 'compass')


def grown(a, r):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    # วงกลมใหญ่จากการพองทีละน้อยสลับการเบลอ
    im = im.filter(ImageFilter.GaussianBlur(r * 0.62))
    return np.clip((np.array(im).astype(np.float32) / 255 - 0.045) * 14, 0, 1)


def finish(p, flat):
    a = np.array(p.im).astype(np.float32) / 255
    solid, color = a[..., 3], a[..., :3]
    n = a.shape[0]
    up = np.linspace(1.10, 0.90, n)[:, None, None]
    face = np.clip(color * up, 0, 1)
    # ขอบบนรับแสง
    lit = np.clip(solid - np.roll(solid, round(3.0 * K), 0), 0, 1)[..., None]
    face = face + (1 - face) * lit * (0.0 if flat else 0.42)
    # เส้นบางระหว่างสีที่ต่างกัน
    change = np.zeros((n, n), np.float32)
    for axis in (0, 1):
        for way in (-2, 2):
            change = np.maximum(change, np.abs(color - np.roll(color, way, axis)).max(-1) * solid * np.roll(solid, way, axis))
    inner = np.array(Image.fromarray(((change > 0.08) * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1.5))).astype(np.float32) / 255
    ink = np.array(INK, np.float32) / 255
    if not flat:
        face = face * (1 - inner[..., None] * 0.72) + ink * inner[..., None] * 0.72
    depth = 0 if flat else round(6.5 * K)
    out, cover = np.zeros_like(face), np.zeros((n, n), np.float32)
    for s in range(depth, 0, -2):
        mask = np.roll(solid, s, 0)
        out = out * (1 - mask[..., None]) + np.roll(color, s, 0) * 0.58 * mask[..., None]
        cover = np.maximum(cover, mask)
    out = out * (1 - solid[..., None]) + face * solid[..., None]
    cover = np.maximum(cover, solid)
    # ผิวหน้ากับความหนาคั่นด้วยเส้นบาง
    if not flat:
        rim = np.clip(grown(solid, 1.1 * K) - solid, 0, 1) * cover
        out = out * (1 - rim[..., None] * 0.35) + ink * rim[..., None] * 0.35
    around = grown(cover, (2.0 if flat else 4.2) * K)
    line = np.array((150, 156, 166), np.float32) / 255 if flat else ink
    rgb = line * (1 - cover[..., None]) + out * cover[..., None]
    alpha = np.maximum(around, cover)
    return rgb, alpha


def shrunk(rgb, alpha):
    small = lambda x: np.array(Image.fromarray(x).resize((SIZE, SIZE), Image.LANCZOS))
    a = np.clip(small(alpha), 0, 1)
    c = np.dstack([small((rgb[..., i] * alpha).astype(np.float32)) for i in range(3)])
    c = np.where(a[..., None] > 0.004, c / np.maximum(a[..., None], 0.004), 0)
    return Image.fromarray((np.clip(np.dstack([c, a]), 0, 1) * 255).round().astype(np.uint8), 'RGBA')


def fitted(p, room):
    """ย่อเข้ากลางภาพให้เหลือที่สำหรับขอบและความหนา"""
    box = p.im.getbbox()
    w, h = box[2] - box[0], box[3] - box[1]
    k = room * K / max(w, h)
    part = p.im.crop(box).resize((max(1, round(w * k)), max(1, round(h * k))), Image.LANCZOS)
    p.im = Image.new('RGBA', p.im.size, (0, 0, 0, 0))
    p.im.paste(part, ((p.im.width - part.width) // 2, (p.im.height - part.height) // 2 - (round(3.2 * K) if room < 90 else 0)))


def main():
    for name in sys.argv[1].split(',') if len(sys.argv) > 1 else GLYPHS:
        p = Pen()
        GLYPHS[name](p)
        flat = name in FLAT
        fitted(p, 94 if flat else 84)
        path = f'{OUT}/{name}.png'
        shrunk(*finish(p, flat)).save(path, optimize=True)
        if not os.path.exists(path + '.import'):
            open(path + '.import', 'w').write(SETTINGS)


if __name__ == '__main__':
    main()
