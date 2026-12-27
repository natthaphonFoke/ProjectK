"""ประกอบชุดหน้าจอจากแผ่นภาพของเจ้าของ (assets/incoming/G013-*.webp) และภาพโมเดลที่ ink.py ลงหมึกแล้ว
รัน: python tools/ui/make_ui.py <โฟลเดอร์ภาพจาก ink.py ขนาด 512>  แล้ว godot --headless --path . --import
ผล: assets/ui/frames กรอบและปุ่ม  assets/ui/pictures ภาพวาด  assets/ui/glyphs สัญลักษณ์บนปุ่ม"""
import math, os, sys
import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
INCOMING, OUT, INKED = os.path.join(ROOT, 'assets/incoming'), os.path.join(ROOT, 'assets/ui'), sys.argv[1]
CREAM, SLATE, INK = (246, 240, 227), (68, 76, 88), (74, 58, 44)


def sheet(name):
    a = np.array(Image.open(f'{INCOMING}/G013-{name}.webp').convert('RGBA'))
    a[..., 3] = np.where(a[..., 3] < 12, 0, a[..., 3])   # ฝุ่นจางๆ รอบภาพ
    a[a[..., 3] == 0] = 0
    return Image.fromarray(a)


ICONS, KIT, LAND, TOWN = sheet('icons'), sheet('kit'), sheet('land'), sheet('buildings')
SETTINGS = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=true\nprocess/fix_alpha_border=true\ndetect_3d/compress_to=0\n'


def save(folder, name, im):
    os.makedirs(f'{OUT}/{folder}', exist_ok=True)
    path = f'{OUT}/{folder}/{name}.png'
    im.save(path, optimize=True)
    if not os.path.exists(path + '.import'):
        open(path + '.import', 'w').write(SETTINGS)


def cut(im, x, y, w, h):
    return im.crop((x, y, x + w, y + h))


def pixels(im):
    return np.array(im).astype(np.float32)


def image(a):
    return Image.fromarray(np.clip(a, 0, 255).round().astype(np.uint8), 'RGBA')


def only_middle(im, share=.02):
    """ทิ้งเศษของชิ้นข้างเคียงที่ติดขอบภาพมา"""
    a = np.array(im)
    mask = (a[..., 3] > 30).astype(np.uint8)
    n, labels, stats, _ = cv2.connectedComponentsWithStats(cv2.dilate(mask, np.ones((3, 3), np.uint8)))
    h, w = mask.shape
    biggest = max(stats[1:, 4])
    for i in range(1, n):
        x, y, bw, bh, area = stats[i]
        edge = x == 0 or y == 0 or x + bw == w or y + bh == h
        if area < biggest and (edge or area < biggest * share * .02):
            a[labels == i] = 0
    a[(labels == 0) & (a[..., 3] < 30)] = 0
    return Image.fromarray(a)


def clear_around(im, spread=9):
    """พื้นที่ต่อถึงมุมภาพกลายเป็นโปร่งใส"""
    a = np.array(im)
    rgb = a[..., :3].copy()
    h, w = rgb.shape[:2]
    seen = np.zeros((h + 2, w + 2), np.uint8)
    for corner in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        cv2.floodFill(rgb, seen, corner, (0, 0, 0), (spread,) * 3, (spread,) * 3, cv2.FLOODFILL_MASK_ONLY | cv2.FLOODFILL_FIXED_RANGE | (255 << 8))
    gone = cv2.GaussianBlur((seen[1:-1, 1:-1] > 0).astype(np.float32), (0, 0), .7)
    a[..., 3] = (a[..., 3] * np.clip(1.15 - gone * 1.3, 0, 1)).astype(np.uint8)
    return Image.fromarray(a)


def tint(im, color, keep=0.0):
    """ย้อมสีโดยเก็บแสงเงาเดิม"""
    a = pixels(im)
    light = a[..., :3].mean(-1, keepdims=True) / 255
    a[..., :3] = a[..., :3] * keep + light * np.array(color, np.float32) * (1 - keep)
    return image(a)


def times(im, factor, alpha=1.0):
    a = pixels(im)
    a[..., :3] *= np.array(factor, np.float32)
    a[..., 3] *= alpha
    return image(a)


# ---------- กรอบ ----------
def patch(corner, top, left, fill, middle=8):
    """ต่อมุมบนซ้ายหนึ่งมุมให้เป็นกรอบเต็ม สะท้อนไปอีกสามมุม ขอบตรงยืดได้"""
    c, t, l = pixels(corner), pixels(top), pixels(left)
    m = c.shape[0]
    n = m + middle // 2
    q = np.zeros((n, n, 4), np.float32)
    q[:, :] = (*fill, 255)
    q[:m, :m] = c
    q[:m, m:] = t.mean(1, keepdims=True)
    q[m:, :m] = l.mean(0, keepdims=True)
    half = np.concatenate([q, q[:, ::-1]], 1)
    return image(np.concatenate([half, half[::-1]], 0))


def frames():
    # หน้าต่างใหญ่ขอบทองเหลือง ลบเส้นคั่นในภาพเดิมออกให้ยืดได้
    w = pixels(cut(KIT, 121, 202, 442, 258))
    mask = np.zeros(w.shape[:2], np.uint8)
    mask[58:86, 40:402] = 255
    rgb = cv2.inpaint(w[..., :3].astype(np.uint8), mask, 7, cv2.INPAINT_TELEA)
    w[..., :3] = np.where(mask[..., None] > 0, cv2.GaussianBlur(rgb, (0, 0), 6), w[..., :3])
    save('frames', 'window', image(w))
    save('frames', 'panel', patch(cut(KIT, 632, 205, 44, 44), cut(KIT, 690, 205, 4, 44), cut(KIT, 632, 254, 44, 4), (243, 236, 222)))
    save('frames', 'inset', clear_around(patch(cut(KIT, 665, 289, 24, 24), cut(KIT, 700, 289, 4, 24), cut(KIT, 665, 330, 24, 4), (229, 221, 208))))
    save('frames', 'card', patch(cut(KIT, 125, 510, 24, 24), cut(KIT, 200, 510, 4, 24), cut(KIT, 125, 545, 24, 4), (246, 240, 227)))
    slot = patch(cut(KIT, 1470, 510, 20, 20), cut(KIT, 1500, 510, 4, 20), cut(KIT, 1470, 540, 20, 4), (225, 215, 202))
    save('frames', 'slot', slot)
    button = patch(cut(KIT, 1233, 852, 20, 20), cut(KIT, 1262, 852, 4, 16).resize((4, 20)), cut(KIT, 1233, 880, 16, 4).resize((20, 4)), (246, 240, 227))
    # ขอบสองชั้นอยู่ใน 14 จุดแรก ที่เหลือเป็นพื้น
    button = patch(cut(KIT, 1233, 852, 16, 16), cut(KIT, 1262, 852, 4, 16), cut(KIT, 1233, 880, 16, 4), (247, 241, 229))
    save('frames', 'button', button)
    save('frames', 'button_hover', times(button, (1.03, 0.985, 0.90)))
    save('frames', 'button_pressed', times(button, (0.95, 0.80, 0.56)))
    save('frames', 'button_disabled', times(button, (0.93, 0.92, 0.92), 0.62))
    # แถบยาวหัวท้ายมน
    row = pixels(cut(KIT, 124, 659, 40, 78))
    mid = np.repeat(pixels(cut(KIT, 300, 659, 1, 78)), 8, 1)
    save('frames', 'row', image(np.concatenate([row, mid, row[:, ::-1]], 1)))
    bar = pixels(cut(KIT, 584, 29, 46, 88))
    # วงกลมช่องแรกเริ่มที่ 609 ถมด้วยพื้นของแถบ
    plain = np.repeat(pixels(cut(KIT, 730, 29, 1, 88)), 21, 1)
    bar[12:76, 25:] = plain[12:76]
    fill = (bar[..., :3].min(-1) > 194) & (bar[..., 3] > 250)
    bar[fill] = np.repeat(plain[:, :1], 46, 1)[fill]
    mid = np.repeat(pixels(cut(KIT, 730, 29, 1, 88)), 8, 1)
    save('frames', 'bar', image(np.concatenate([bar, mid, bar[:, ::-1]], 1)))
    split = pixels(cut(KIT, 984, 29, 32, 88))
    wide = pixels(cut(KIT, 958, 29, 84, 88))
    wide[14:74, :26] = plain[14:74, :1]
    wide[14:74, 58:] = plain[14:74, :1]
    wide[14:74, 26:58] = split[14:74]
    save('frames', 'bar_split', image(wide))
    # ถาดล่าง: ซ้าย ช่วงยืด ขวา และยอดตรงกลาง ลบวงกลมในภาพเดิม
    left = pixels(cut(KIT, 373, 992, 130, 133))
    left[28:, 84:] = left[28:, 82:84].mean(1, keepdims=True)
    mid = np.repeat(pixels(cut(KIT, 543, 992, 1, 133)), 8, 1)
    save('frames', 'tray', image(np.concatenate([left, mid, left[:, ::-1]], 1)))
    save('frames', 'tray_crest', cut(KIT, 952, 992, 96, 31))
    # ปุ่มกลม
    ring = cut(KIT, 1704, 632, 158, 158)
    save('frames', 'round', ring)
    save('frames', 'round_hover', times(ring, (1.04, 1.0, 0.92)))
    inside = Image.new('L', (158, 158), 0)
    ImageDraw.Draw(inside).ellipse((13, 13, 145, 145), fill=255)
    inside = inside.filter(ImageFilter.GaussianBlur(2))
    save('frames', 'round_pressed', Image.composite(times(ring, (0.95, 0.80, 0.55)), ring, inside))
    save('frames', 'round_disabled', times(ring, (0.95, 0.94, 0.94), 0.6))
    save('frames', 'round_dark', Image.composite(image(np.dstack([np.full((158, 158), v, np.float32) for v in (*SLATE, 255)])), ring, inside))
    # แถบความคืบหน้า
    end = pixels(cut(KIT, 1333, 516, 31, 34))
    mid = np.repeat(pixels(cut(KIT, 1200, 516, 1, 34)), 8, 1)
    save('frames', 'track', image(np.concatenate([end[:, ::-1], mid, end], 1)))
    start = pixels(cut(KIT, 637, 516, 31, 34))
    mid = np.repeat(pixels(cut(KIT, 800, 516, 1, 34)), 8, 1)
    brass = np.concatenate([start, mid], 1)
    core = np.zeros(brass.shape[:2], np.float32)
    core[7:28, 5:] = 1
    warm = np.clip((brass[..., 0] - brass[..., 2]) / 45, 0, 1) * core
    for name, color in [('brass', None), ('green', (132, 176, 98)), ('red', (214, 106, 84)), ('blue', (110, 156, 194))]:
        made = brass.copy()
        if color:
            light = brass[..., :3].mean(-1, keepdims=True) / 165
            made[..., :3] = brass[..., :3] * (1 - warm[..., None]) + light * np.array(color, np.float32) * warm[..., None]
        save('frames', 'fill_' + name, image(made))
    groove = pixels(cut(KIT, 1331, 679, 32, 21))
    mid = np.repeat(pixels(cut(KIT, 1280, 679, 1, 21)), 8, 1)
    save('frames', 'groove', image(np.concatenate([groove[:, ::-1], mid, groove], 1)))
    begin = pixels(cut(KIT, 1068, 679, 32, 21))
    mid = np.repeat(pixels(cut(KIT, 1130, 679, 1, 21)), 8, 1)
    save('frames', 'groove_full', image(np.concatenate([begin, mid], 1)))
    knob = pixels(cut(KIT, 1198, 673, 33, 34))
    ys, xs = np.mgrid[0:34, 0:33]
    knob[..., 3] *= np.clip(16.4 - np.hypot(xs - 16.2, ys - 16.2), 0, 1)
    save('frames', 'knob', image(knob))
    switch = cut(KIT, 442, 769, 92, 42)
    round_ends = Image.new('L', (92 * 4, 42 * 4), 0)
    ImageDraw.Draw(round_ends).rounded_rectangle((4, 4, 92 * 4 - 5, 42 * 4 - 5), 80, fill=255)
    round_ends = round_ends.resize((92, 42), 1)
    on, off = switch.copy(), cut(KIT, 442, 861, 92, 42)
    knob_area = np.hypot(*(np.mgrid[0:42, 0:92] - np.array([20.5, 71.5])[:, None, None])) < 17
    green = pixels(times(on, (0.80, 0.90, 0.66)))
    green[knob_area] = pixels(on)[knob_area]
    for name, im in [('switch_on', image(green)), ('switch_off', off)]:
        im.putalpha(round_ends)
        save('frames', name, im)
    save('frames', 'divider', cut(KIT, 638, 881, 180, 32))
    save('frames', 'divider_thin', cut(KIT, 841, 880, 193, 26))
    save('frames', 'ribbon', cut(KIT, 1463, 826, 415, 95))
    save('frames', 'compass', cut(KIT, 1777, 502, 107, 109))
    # กล่องเลือก
    box = slot.resize((44, 44), 1)
    save('frames', 'check_off', box)
    big = box.resize((176, 176), 1)
    ImageDraw.Draw(big).line([(42, 92), (74, 126), (134, 50)], fill=(*SLATE, 255), width=22, joint='curve')
    save('frames', 'check_on', big.resize((44, 44), 1))
    # แถบข้อความและคำใบ้: กระดาษเปล่าขอบหมึก
    save('frames', 'note', times(patch(cut(KIT, 1233, 852, 16, 16), cut(KIT, 1262, 852, 4, 16), cut(KIT, 1233, 880, 16, 4), (247, 241, 229)), (1, 0.995, 0.975), 0.95))
    scroll = Image.new('RGBA', (48, 96), 0)
    ImageDraw.Draw(scroll).rounded_rectangle((8, 4, 39, 91), 16, fill=(178, 145, 102, 255), outline=(110, 84, 58, 255), width=4)
    save('frames', 'scroll', scroll.resize((12, 24), 1))


# ---------- ภาพในเหรียญ ----------
SPOTS = {'grass': (0, 0), 'forest': (1, 0), 'house': (2, 0), 'tower': (3, 0), 'castle': (4, 0), 'bridge': (5, 0), 'cliff': (0, 1), 'paving': (1, 1), 'ship': (2, 1),
         'field': (3, 1), 'brush': (4, 1), 'broom': (5, 1), 'coin': (0, 2), 'wood': (1, 2), 'stone': (2, 2), 'wheat': (3, 2), 'egg': (4, 2), 'fish': (5, 2)}
COLUMNS, ROWS = (36, 365, 695, 1024, 1354, 1683), (51, 421, 794)
SIZE = 281


def medal(name):
    c, r = SPOTS[name]
    return cut(ICONS, COLUMNS[c], ROWS[r], SIZE, SIZE + (3 if r == 1 else 0)).resize((SIZE, SIZE), 1)


def blank_medal():
    """เหรียญเปล่า: สีพื้นตามระยะจากกลาง เฉลี่ยจากเหรียญที่ของในภาพไม่เต็มวง"""
    stack = np.stack([pixels(medal(n)) for n in ('coin', 'fish', 'egg', 'broom', 'wheat', 'grass')])
    ys, xs = np.mgrid[0:SIZE, 0:SIZE]
    far = np.hypot(xs - 140, ys - 140)
    out = np.median(stack, 0)
    inner = far < 122
    light = stack[..., :3].sum(-1)
    best = np.take_along_axis(stack, np.argsort(light, 0)[-2][None, ..., None], 0)[0]
    tone = np.zeros((124, 3), np.float32)
    for r in range(124):
        band = (far >= r - 2) & (far < r + 2)
        tone[r] = np.percentile(best[band][:, :3], 70, axis=0)
    tone[:84] = tone[84:96].mean(0)
    tone = np.stack([np.convolve(np.pad(tone[:, i], 8, 'edge'), np.ones(17) / 17, 'valid') for i in range(3)], 1)
    fill = tone[np.clip(far, 0, 123).astype(int)]
    out[inner, :3] = fill[inner]
    out[inner, 3] = 255
    return image(out)


def trimmed(im):
    return im.crop(im.getchannel('A').point(lambda v: 255 if v > 20 else 0).getbbox())


def inked(name):
    return trimmed(Image.open(f'{INKED}/{name}.png').convert('RGBA'))


def fit(im, w, h):
    k = min(w / im.width, h / im.height)
    return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)


def over(back, im, cx, cy):
    back.alpha_composite(im, (round(cx - im.width / 2), round(cy - im.height / 2)))


def shadow(back, cx, cy, w, h, strength=70):
    dark = Image.new('RGBA', back.size, (92, 70, 48, 0))
    a = Image.new('L', back.size, 0)
    ImageDraw.Draw(a).ellipse((cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2), fill=strength)
    dark.putalpha(a.filter(ImageFilter.GaussianBlur(5)))
    back.alpha_composite(dark)


def pictures():
    blank = blank_medal()
    save('pictures', 'blank', blank.resize((128, 128), Image.LANCZOS))
    def coin_like(name, im, size=0.70):
        back = blank.copy()
        im = fit(im, SIZE * size, SIZE * size)
        shadow(back, 140, 142 + im.height * .47, im.width * .8, 16, 60)
        over(back, im, 140, 140)
        save('pictures', name, back.resize((128, 128), Image.LANCZOS))
    for name in SPOTS:
        save('pictures', name, medal(name).resize((128, 128), Image.LANCZOS))
    people = inked('people')
    coin_like('people', people.crop((0, 0, people.width, round(people.height * .62))), .78)
    for name, size in {'meat': .76, 'bread': .72, 'wool': .66, 'cloth': .70, 'ale': .68, 'ore': .72, 'tools': .74, 'flowers': .68, 'gift': .66}.items():
        coin_like(name, inked(name), size)
    # การ์ดก่อสร้าง: เหรียญ ตึกยืนอยู่และโผล่พ้นขอบบน
    def card(name, layers, wide=.84, tall=.98, foot=.86):
        canvas = Image.new('RGBA', (SIZE, SIZE + 40), 0)
        canvas.alpha_composite(blank, (0, 40))
        main = fit(layers[0], SIZE * wide, SIZE * tall)
        bottom = 40 + SIZE * foot
        shadow(canvas, 140, bottom - 8, main.width * .86, 30, 80)
        canvas.alpha_composite(main, (round(140 - main.width / 2), max(0, round(bottom - main.height))))
        for im, size, x, y in layers[1:]:
            over(canvas, fit(im, SIZE * size, SIZE * size), x * SIZE, 40 + y * SIZE)
        save('pictures', 'card_' + name, canvas.resize((168, 192), Image.LANCZOS))
    for name in ('storehouse', 'tavern', 'training_yard', 'woodcutter', 'quarry', 'mine', 'farm', 'hunter', 'bakery', 'pasture', 'weaver', 'smithy', 'school', 'chapel', 'fountain',
                 'watchtower', 'castle', 'topiary', 'banner', 'well', 'statue', 'lighthouse', 'silk_arch', 'crystal', 'flowerbed', 'park_seat', 'park_lamp', 'blossom_tree'):
        slim = name in ('topiary', 'banner', 'statue', 'park_lamp', 'park_seat', 'flowerbed', 'well', 'crystal', 'silk_arch', 'blossom_tree')
        im = inked(name)
        if name == 'blossom_tree':
            im = times(im, (1.0, .82, .84))
        card(name, [im], .70 if slim else .88, .92 if slim else .98, .87 if slim else .88)
    town = lambda x, y, w, h: trimmed(only_middle(cut(TOWN, x, y, w, h)))
    land = lambda x, y, w, h: trimmed(only_middle(cut(LAND, x, y, w, h)))
    tall, cottage, mill = town(64, 111, 256, 373), town(355, 180, 297, 297), town(683, 654, 306, 356)
    card('windmill', [mill], .90, 1.0, .90)
    pair = Image.new('RGBA', (470, 400), 0)
    pair.alpha_composite(tall, (0, 0))
    pair.alpha_composite(fit(cottage, 270, 270), (196, 400 - fit(cottage, 270, 270).height))
    card('homes', [trimmed(pair)], .92, .98, .88)
    grass, water, pines, path, cliff = land(35, 228, 303, 216), land(1338, 233, 301, 211), land(33, 591, 304, 360), land(1010, 232, 306, 212), land(685, 663, 303, 287)
    axe, pick, shovel = inked('axe'), inked('pick'), inked('shovel')
    hill = Image.new('RGBA', (303, 330), 0)
    hill.alpha_composite(grass, (0, 114))
    small = fit(grass, 190, 190)
    hill.alpha_composite(small, (58, 66))
    hill.alpha_composite(fit(grass, 104, 104), (100, 30))
    def on_tall(im):
        back = Image.new('RGBA', (SIZE, SIZE + 40), 0)
        back.alpha_composite(im, (0, 40))
        return back.resize((168, 192), Image.LANCZOS)
    card('upgrade', [tall, (arrow(-1), .36, .80, .70)], .80, .98, .88)
    card('road', [path], .88, .9, .80)
    card('zone_wood', [pines, (axe, .52, .70, .68)], .84, .96, .86)
    card('zone_stone', [cliff, (pick, .56, .72, .62)], .84, .84, .84)
    card('zone_clear', [grass, (cross(), .42, .5, .50)], .86, .9, .82)
    card('raise', [trimmed(hill), (arrow(-1), .36, .80, .30)], .84, .90, .84)
    card('lower', [grass, (arrow(1), .42, .52, .36)], .84, .84, .82)
    card('dig', [water, (shovel, .72, .60, .40)], .86, .9, .82)
    card('fill', [grass, (shovel, .72, .60, .40)], .86, .9, .82)
    save('pictures', 'card_demolish', on_tall(medal('broom')))
    # ภาพใหญ่สำหรับหัวข้อ หน้าแรก และหน้าต่าง
    for name, im in {'scene_grass': grass, 'scene_beach': land(360, 233, 302, 211), 'scene_paving': land(686, 233, 302, 211), 'scene_path': path, 'scene_water': water, 'scene_field': land(1660, 213, 308, 231),
                     'scene_pines': pines, 'scene_grove': land(355, 627, 308, 323), 'scene_cliff': cliff, 'scene_waterfall': land(1009, 654, 303, 295), 'scene_quay': land(1336, 713, 304, 237), 'scene_pier': land(1663, 724, 302, 225),
                     'scene_tall_house': tall, 'scene_cottage': cottage, 'scene_mill': town(685, 151, 362, 339), 'scene_tower': town(1064, 126, 202, 361), 'scene_bridge': town(1279, 218, 374, 242), 'scene_harbour': town(1636, 214, 328, 257),
                     'scene_castle': town(40, 644, 315, 375), 'scene_gate': town(392, 696, 298, 310), 'scene_windmill': mill, 'scene_fountain': town(1012, 745, 304, 256), 'scene_barn': town(1336, 715, 367, 289), 'scene_lighthouse': town(1701, 616, 268, 401)}.items():
        save('pictures', name, fit(im, 280, 280))
    faces()
    dial()
    seasons()


# ---------- วาดเอง: หมึกกับสีน้ำ ----------
def noise(h, w, cell, seed):
    rng = np.random.default_rng(seed)
    return cv2.resize(rng.random((h // cell + 2, w // cell + 2)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC)


def wash(im, seed=1, wobble=3.0):
    """ให้ภาพเรียบดูเป็นสีน้ำ: สีเข้มจางไม่เท่ากัน และเส้นสั่นนิดๆ"""
    a = pixels(im)
    h, w = a.shape[:2]
    a[..., :3] *= (0.94 + noise(h, w, max(8, w // 7), seed) * .10 + (noise(h, w, 3, seed + 1) - .5) * .05)[..., None]
    a[..., :3] *= a[..., 3:] / 255
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    dx, dy = ((noise(h, w, max(6, w // 9), seed + k) - .5) * wobble for k in (2, 3))
    a = cv2.remap(a, xs + dx, ys + dy, cv2.INTER_LINEAR)
    a[..., :3] = np.where(a[..., 3:] > 1, a[..., :3] / np.maximum(a[..., 3:], 1) * 255, 0)
    return image(a)


def canvas(size):
    im = Image.new('RGBA', (size, size), 0)
    return im, ImageDraw.Draw(im)


def shape(d, points, fill, line=9, color=INK):
    d.polygon(points, fill=fill)
    d.line(points + points[:2], fill=color, width=line, joint='curve')


def arrow(way):
    im, d = canvas(256)
    points = [(128, 24), (226, 128), (164, 128), (164, 226), (92, 226), (92, 128), (30, 128)]
    if way > 0:
        points = [(x, 250 - y) for x, y in points]
    shape(d, points, (232, 186, 92), 12)
    return trimmed(wash(im, 5, 5))


def cross():
    im, d = canvas(256)
    c = [(60, 28), (128, 94), (196, 28), (228, 60), (162, 128), (228, 196), (196, 228), (128, 162), (60, 228), (28, 196), (94, 128), (28, 60)]
    shape(d, c, (198, 84, 66), 12)
    return trimmed(wash(im, 6, 5))


def faces():
    """อารมณ์ห้าระดับ จากทุกข์มากไปสุขมาก"""
    skins = [(226, 128, 104), (160, 184, 208), (240, 222, 182), (214, 218, 150), (246, 208, 112)]
    for i, skin in enumerate(skins):
        im, d = canvas(384)
        d.ellipse((24, 24, 360, 360), fill=skin, outline=INK, width=16)
        d.ellipse((66, 52, 190, 130), fill=tuple(min(255, int(v * 1.09)) for v in skin))
        for x in (134, 250):
            if i == 4:
                d.arc((x - 34, 138, x + 34, 206), 190, 350, fill=INK, width=15)
            else:
                d.ellipse((x - 16, 142, x + 16, 188), fill=INK)
        if i == 0:
            d.line((94, 112, 160, 140), fill=INK, width=15)
            d.line((290, 112, 224, 140), fill=INK, width=15)
        if i in (0, 1):
            d.arc((124, 226, 260, 340), 200, 340, fill=INK, width=16)
        elif i == 2:
            d.line((138, 256, 246, 256), fill=INK, width=15)
        elif i == 3:
            d.arc((118, 170, 266, 288), 25, 155, fill=INK, width=16)
        else:
            d.chord((112, 180, 272, 312), 0, 180, fill=(150, 62, 52), outline=INK, width=14)
        if i == 1:
            d.ellipse((90, 196, 116, 240), fill=(110, 152, 190), outline=INK, width=6)
        if i > 2:
            for x in (84, 300):
                d.ellipse((x - 26, 206, x + 26, 242), fill=(232, 152, 122))
        save('pictures', f'mood_{i}', wash(im, 20 + i, 6).resize((96, 96), Image.LANCZOS))


def dial():
    """หน้าปัดเวลา: ครึ่งบนกลางวัน ครึ่งล่างกลางคืน หมุนทั้งแผ่นตามเวลา วงแหวนอยู่กับที่"""
    n = 640
    im, d = canvas(n)
    a = np.zeros((n, n, 4), np.float32)
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float32)
    far = np.hypot(xs - 320, ys - 320)
    day, dawn, night, deep = (np.array(c, np.float32) for c in ((150, 200, 214), (247, 222, 170), (92, 110, 156), (48, 58, 98)))
    t = ys / n
    up = np.clip((.5 - t) * 3.0, 0, 1)[..., None]
    down = np.clip((t - .5) * 3.2, 0, 1)[..., None]
    a[..., :3] = np.where(t[..., None] < .5, dawn * (1 - up) + day * up, (dawn * .55 + night * .45) * (1 - down) + (night * (1 - down) + deep * down) * down)
    a[..., 3] = np.clip(312 - far, 0, 1) * 255
    im = image(a)
    d = ImageDraw.Draw(im)
    for k in range(12):
        t = math.tau * k / 12
        r0, r1 = 84, 116 if k % 2 else 130
        p = lambda r, o: (320 + r * math.cos(t + o), 146 + r * math.sin(t + o))
        shape(d, [p(r0, -.13), p(r1, 0), p(r0, .13)], (246, 196, 92), 6, (150, 98, 48))
    d.ellipse((250, 76, 390, 216), fill=(250, 208, 104), outline=(150, 98, 48), width=9)
    for x, y, k in ((140, 206, 1.0), (500, 188, .8)):
        for dx, dy, r in ((-44, 8, 28), (0, -8, 38), (42, 8, 26)):
            d.ellipse((x + (dx - r) * k, y + (dy - r) * k, x + (dx + r) * k, y + (dy + r) * k), fill=(252, 247, 236))
        d.rounded_rectangle((x - 70 * k, y + 6 * k, x + 68 * k, y + 36 * k), 15 * k, fill=(252, 247, 236))
    moon, md = canvas(n)
    md.ellipse((246, 420, 394, 568), fill=(248, 240, 214), outline=(120, 118, 140), width=8)
    hole = Image.new('L', (n, n), 255)
    ImageDraw.Draw(hole).ellipse((290, 396, 426, 532), fill=0)
    moon.putalpha(Image.composite(moon.getchannel('A'), Image.new('L', (n, n), 0), hole))
    im.alpha_composite(moon)
    for x, y, r in ((150, 420, 11), (206, 520, 8), (470, 424, 12), (508, 506, 7), (118, 372, 7), (424, 566, 9), (250, 392, 6), (430, 372, 6)):
        shape(d, [(x + (r if k % 2 == 0 else r * .4) * math.sin(math.tau * k / 8), y - (r if k % 2 == 0 else r * .4) * math.cos(math.tau * k / 8)) for k in range(8)], (252, 244, 214), 1, (252, 244, 214))
    save('pictures', 'dial', wash(im, 40, 5).resize((256, 256), Image.LANCZOS))
    # วงแหวนทองเหลืองจากปุ่มกลม เจาะตรงกลาง ใส่เข็มด้านบน
    ring = pixels(cut(KIT, 1704, 632, 158, 158).resize((320, 320), Image.LANCZOS))
    ys, xs = np.mgrid[0:320, 0:320]
    far = np.hypot(xs - 159.5, ys - 159.5)
    ring[..., 3] *= np.clip(far - 137, 0, 1)
    ring = image(ring)
    gem = cut(KIT, 978, 992, 44, 31).resize((74, 52), Image.LANCZOS)
    back = Image.new('RGBA', (320, 340), 0)
    back.alpha_composite(ring, (0, 20))
    back.alpha_composite(gem, (123, 6))
    save('pictures', 'dial_ring', back.resize((240, 255), Image.LANCZOS))


def seasons():
    def petal_flower(d, x, y, r, fill, turn=0.0):
        for k in range(5):
            t = turn + math.tau * k / 5
            cx, cy = x + r * .62 * math.sin(t), y - r * .62 * math.cos(t)
            d.ellipse((cx - r * .44, cy - r * .44, cx + r * .44, cy + r * .44), fill=fill, outline=INK, width=7)
        d.ellipse((x - r * .26, y - r * .26, x + r * .26, y + r * .26), fill=(244, 200, 96), outline=INK, width=6)
    im, d = canvas(384)
    d.line([(60, 330), (150, 236), (250, 180), (330, 80)], fill=(126, 88, 60), width=18, joint='curve')
    d.line([(150, 236), (130, 130)], fill=(126, 88, 60), width=13)
    for x, y, r, t in ((136, 116, 66, .2), (250, 184, 80, .7), (322, 84, 52, 0), (96, 290, 44, .4)):
        petal_flower(d, x, y, r, (244, 178, 186), t)
    made = {0: im}
    im, d = canvas(384)
    for k in range(12):
        t = math.tau * k / 12
        p = lambda r, o: (192 + r * math.cos(t + o), 192 + r * math.sin(t + o))
        shape(d, [p(112, -.15), p(168 if k % 2 else 184, 0), p(112, .15)], (244, 180, 78), 9)
    d.ellipse((90, 90, 294, 294), fill=(250, 208, 104), outline=INK, width=13)
    made[1] = im
    im, d = canvas(384)
    leaf = [(192, 26), (222, 98), (286, 70), (270, 140), (350, 158), (288, 206), (312, 262), (226, 250), (204, 292), (180, 292), (158, 250), (72, 262), (96, 206), (34, 158), (114, 140), (98, 70), (162, 98)]
    d.line((192, 170, 200, 366), fill=INK, width=15)
    shape(d, leaf, (216, 122, 62), 12)
    for x, y in ((192, 60), (300, 166), (84, 166), (270, 238), (114, 238)):
        d.line((192, 256, x, y), fill=(150, 76, 42), width=8)
    made[2] = im
    im, d = canvas(384)
    for color, w in ((INK, 34), ((166, 204, 226), 18)):
        for k in range(6):
            t = math.tau * k / 6
            p = lambda r, o=0.0: (192 + r * math.sin(t + o), 192 - r * math.cos(t + o))
            d.line((192, 192, *p(160)), fill=color, width=w)
            for o in (-.42, .42):
                d.line((*p(88), *p(136, o * .9)), fill=color, width=w)
            x, y = p(160)
            d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=color)
    made[3] = im
    for k, im in made.items():
        save('pictures', f'season_{k}', wash(im, 50 + k, 6).resize((96, 96), Image.LANCZOS))


# ---------- สัญลักษณ์สีเทาหมึกบนปุ่ม ----------
def lifted(x, y, w, h):
    """ยกสัญลักษณ์ออกจากปุ่มในแผ่นของเจ้าของ พื้นครีมหายไป"""
    a = pixels(cut(KIT, x, y, w, h))
    light = a[..., :3].mean(-1)
    a[..., 3] = np.clip((226 - light) / 60, 0, 1) * 255
    return image(a)


def glyph(name, im):
    im = trimmed(im)
    side = max(im.size)
    back = Image.new('RGBA', (side, side), 0)
    back.alpha_composite(im, ((side - im.width) // 2, (side - im.height) // 2))
    save('glyphs', name, back.resize((96, 96), Image.LANCZOS))


def drawn(name, paint):
    """วาดเองให้เข้าชุด: เนื้อเทาไล่จากบนลงล่าง ขอบเข้ม"""
    n = 384
    mask = Image.new('L', (n, n), 0)
    paint(ImageDraw.Draw(mask))
    m = np.array(mask).astype(np.float32) / 255
    inner = cv2.erode(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13)))
    inner = cv2.GaussianBlur(inner, (0, 0), 2)
    ys = np.linspace(0, 1, n)[:, None]
    a = np.zeros((n, n, 4), np.float32)
    for i in range(3):
        a[..., i] = (44, 50, 60)[i] * (1 - inner) + ((112, 120, 132)[i] * (1 - ys) + (68, 76, 88)[i] * ys) * inner
    a[..., 3] = cv2.GaussianBlur(m, (0, 0), 1.2) * 255
    glyph(name, image(a))


def glyphs():
    for name, box in {'undo': (1706, 221, 46, 46), 'look': (1704, 314, 50, 44), 'camera': (1808, 314, 48, 42), 'pause': (1712, 408, 34, 40), 'play': (1816, 408, 36, 40), 'settings': (1706, 533, 46, 46),
                      'hammer': (650, 771, 53, 53), 'axe': (735, 771, 53, 53), 'shovel': (821, 771, 53, 53), 'tower': (992, 771, 53, 53), 'search': (1077, 771, 53, 53), 'flag': (1163, 773, 50, 50), 'sack': (1244, 773, 46, 50),
                      'back': (1250, 866, 32, 38), 'next': (1324, 866, 32, 38)}.items():
        glyph(name, only_middle(lifted(*box)))
    glyph('map', clear_around(cut(KIT, 907, 772, 51, 50), 14))
    line = lambda w=34: dict(fill=255, width=w, joint='curve')
    def fast(d): [d.polygon([(x, 70), (x + 150, 192), (x, 314)], fill=255) for x in (40, 196)]
    def faster(d): [d.polygon([(x, 90), (x + 116, 192), (x, 294)], fill=255) for x in (14, 134, 254)]
    drawn('fast', fast)
    drawn('faster', faster)
    def moon(d): d.ellipse((50, 40, 340, 330), fill=255); d.ellipse((140, 0, 390, 250), fill=0)
    drawn('night', moon)
    def close(d): d.line((86, 86, 298, 298), **line(54)); d.line((298, 86, 86, 298), **line(54))
    drawn('close', close)
    drawn('check', lambda d: d.line([(62, 204), (150, 292), (326, 92)], **line(56)))
    drawn('plus', lambda d: (d.line((192, 66, 192, 318), **line(56)), d.line((66, 192, 318, 192), **line(56))))
    drawn('minus', lambda d: d.line((66, 192, 318, 192), **line(56)))
    def people(d):
        for x, y, k in ((262, 128, .82), (142, 122, 1.0)):
            d.ellipse((x - 66 * k, y - 78 * k, x + 66 * k, y + 60 * k), fill=0); d.pieslice((x - 128 * k, y + 60 * k, x + 128 * k, y + 330 * k), 180, 360, fill=0)
            d.ellipse((x - 52 * k, y - 64 * k, x + 52 * k, y + 46 * k), fill=255); d.pieslice((x - 110 * k, y + 72 * k, x + 110 * k, y + 330 * k), 180, 360, fill=255)
        d.rectangle((0, 326, 384, 384), fill=0)
    drawn('people', people)
    def festival(d):
        d.arc((10, -120, 374, 150), 15, 165, fill=255, width=20)
        for x, y in ((66, 112), (160, 142), (260, 128)): d.polygon([(x - 22, y), (x + 62, y + 4), (x + 18, y + 104)], fill=255)
        d.line((60, 352, 60, 60), **line(22)); d.line((324, 352, 324, 60), **line(22))
    drawn('festival', festival)
    def welcome(d):
        d.rounded_rectangle((70, 30, 250, 350), 14, fill=255); d.rectangle((98, 60, 222, 350), fill=0); d.polygon([(98, 60), (184, 92), (184, 372), (98, 350)], fill=255); d.ellipse((150, 214, 172, 238), fill=0)
        d.line((366, 206, 264, 206), **line(28)); d.polygon([(230, 206), (296, 154), (296, 258)], fill=255)
    drawn('welcome', welcome)
    def ask(d):
        d.arc((102, 34, 282, 214), 170, 420, fill=255, width=50); d.line([(258, 172), (192, 218), (192, 262)], **line(48)); d.ellipse((160, 296, 224, 360), fill=255)
    drawn('help', ask)
    def book(d):
        d.rounded_rectangle((60, 36, 324, 348), 34, fill=255); d.rectangle((104, 280, 324, 304), fill=0); d.rectangle((224, 36, 276, 178), fill=0); d.polygon([(236, 36), (264, 36), (264, 160), (250, 144), (236, 160)], fill=255)
    drawn('save', book)
    def home(d): d.polygon([(192, 34), (366, 200), (18, 200)], fill=255); d.rectangle((72, 180, 312, 346), fill=255); d.rounded_rectangle((158, 232, 226, 350), 30, fill=0)
    drawn('home', home)
    def shield(d): d.polygon([(192, 26), (332, 76), (326, 200), (284, 290), (192, 360), (100, 290), (58, 200), (52, 76)], fill=255); d.line((192, 88, 192, 296), fill=0, width=22)
    drawn('shield', shield)
    def swords(d):
        for s in (1, -1):
            p = lambda x, y: (192 + s * x, y)
            d.polygon([p(-150, 28), p(-104, 40), p(70, 236), p(40, 262), p(-138, 72)], fill=255); d.line((*p(18, 290), *p(98, 210)), **line(24)); d.line((*p(62, 256), *p(126, 330)), **line(30))
    drawn('swords', swords)
    def horn(d): d.arc((40, -120, 400, 262), 60, 172, fill=255, width=58); d.polygon([(248, 226), (372, 120), (356, 330)], fill=255); d.ellipse((34, 50, 92, 104), fill=255)
    drawn('retreat', horn)
    def heart(d): d.ellipse((44, 66, 204, 226), fill=255); d.ellipse((180, 66, 340, 226), fill=255); d.polygon([(58, 188), (326, 188), (192, 348)], fill=255)
    drawn('heart', heart)
    def star(d): d.polygon([(192 + (172 if k % 2 == 0 else 74) * math.sin(math.tau * k / 10), 202 - (172 if k % 2 == 0 else 74) * math.cos(math.tau * k / 10)) for k in range(10)], fill=255)
    drawn('star', star)
    def bed(d): d.rounded_rectangle((24, 190, 360, 282), 20, fill=255); d.rounded_rectangle((60, 128, 170, 196), 24, fill=255); d.line((40, 90, 40, 340), **line(28)); d.line((346, 190, 346, 340), **line(28))
    drawn('rest', bed)
    def bowl(d): d.pieslice((40, 60, 344, 344), 0, 180, fill=255); d.rectangle((130, 326, 254, 352), fill=255); [d.arc((x, 60, x + 50, 176), 100, 260, fill=255, width=20) for x in (112, 176, 240)]
    drawn('food', bowl)
    def bang(d): d.polygon([(160, 30), (224, 30), (212, 244), (172, 244)], fill=255); d.ellipse((160, 278, 224, 342), fill=255)
    drawn('alert', bang)
    def lock(d): d.arc((112, 34, 272, 230), 180, 360, fill=255, width=40); d.line((131, 128, 131, 190), **line(38)); d.line((252, 128, 252, 190), **line(38)); d.rounded_rectangle((74, 166, 310, 348), 30, fill=255); d.ellipse((168, 220, 216, 268), fill=0); d.polygon([(180, 250), (204, 250), (212, 308), (172, 308)], fill=0)
    drawn('lock', lock)
    def speaker(d): d.polygon([(36, 140), (104, 140), (196, 60), (196, 324), (104, 244), (36, 244)], fill=255); d.arc((150, 122, 270, 262), -55, 55, fill=255, width=26); d.arc((130, 62, 346, 322), -50, 50, fill=255, width=26)
    drawn('sound', speaker)
    def music(d): d.ellipse((50, 246, 158, 338), fill=255); d.ellipse((224, 214, 332, 306), fill=255); d.line((144, 292, 144, 74), **line(28)); d.line((318, 260, 318, 42), **line(28)); d.polygon([(130, 60), (332, 26), (332, 100), (130, 134)], fill=255)
    drawn('music', music)
    def screen(d): d.rounded_rectangle((26, 52, 358, 276), 26, fill=255); d.rectangle((60, 84, 324, 244), fill=0); d.rectangle((160, 276, 224, 326), fill=255); d.rounded_rectangle((104, 316, 280, 346), 12, fill=255)
    drawn('screen', screen)
    def glass(d): d.polygon([(82, 56), (302, 56), (206, 192), (302, 328), (82, 328), (178, 192)], fill=255); d.polygon([(118, 78), (266, 78), (236, 122), (148, 122)], fill=0); d.rounded_rectangle((60, 30, 324, 64), 12, fill=255); d.rounded_rectangle((60, 320, 324, 354), 12, fill=255)
    drawn('time', glass)
    def door(d):
        d.rounded_rectangle((60, 30, 240, 350), 14, fill=255); d.rectangle((88, 60, 212, 350), fill=0); d.polygon([(88, 60), (174, 92), (174, 372), (88, 350)], fill=255); d.ellipse((140, 214, 162, 238), fill=0)
        d.line((236, 206, 316, 206), **line(28)); d.polygon([(362, 206), (296, 154), (296, 258)], fill=255)
    drawn('leave', door)
    def arrow(d): d.line((40, 192, 250, 192), **line(48)); d.polygon([(348, 192), (228, 92), (228, 292)], fill=255)
    drawn('arrow', arrow)
    # ธงคำสั่งย้อมจากธงในแผ่นของเจ้าของ
    plain = only_middle(lifted(1163, 773, 50, 50))
    for name, color in (('flag_red', (330, 128, 104)), ('flag_blue', (140, 198, 300)), ('flag_gold', (360, 268, 124))):
        glyph(name, tint(plain, color))


if __name__ == '__main__':
    frames()
    pictures()
    glyphs()
    print({f: len([n for n in os.listdir(f'{OUT}/{f}') if n.endswith('.png')]) for f in ('frames', 'pictures', 'glyphs')})
