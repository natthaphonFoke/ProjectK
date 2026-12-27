"""วาดกรอบ ปุ่ม และไอคอนของหน้าจอเป็น SVG ลง assets/ui
รัน: python tools/ui/make_ui.py  แล้วเปิด Godot (หรือ godot --headless --import) หนึ่งครั้ง
แนว: หมึกน้ำเงินยามค่ำ ขอบทองบาง มุมเป็นดอกแสงจันทร์กับใบไม้ ออกแบบเองทั้งหมด"""
import math
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "ui")
ICONS = os.path.join(OUT, "icons")

INK_TOP, INK_LOW, INK_EDGE = "#2d3f50", "#1a2632", "#0e161e"
GOLD, GOLD_LIGHT, GOLD_DARK = "#d9b877", "#f6e2ae", "#8d6f3e"
IVORY = "#f8f1df"
MOON, MOON_DEEP = "#d5e6fa", "#86a9d4"
LEAF, LEAF_DARK = "#8fb48b", "#567a5c"


def svg(name, width, height, body, defs="", folder=OUT):
    os.makedirs(folder, exist_ok=True)
    text = f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" viewBox="0 0 {width} {height}">'
    with open(os.path.join(folder, name + ".svg"), "w") as out:
        out.write(text + (f"<defs>{defs}</defs>" if defs else "") + body + "</svg>\n")
    # นำเข้าเป็น DPITexture ภาพจึงคมทุกขนาดจอ Godot เติมส่วนที่เหลือของไฟล์เอง
    settings = os.path.join(folder, name + ".svg.import")
    if not os.path.exists(settings):
        with open(settings, "w") as out:
            out.write('[remap]\n\nimporter="svg"\ntype="DPITexture"\n')


def fade(key, top, low, opacity=1.0, low_opacity=None):
    low_opacity = opacity if low_opacity is None else low_opacity
    return (f'<linearGradient id="{key}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{top}" stop-opacity="{opacity}"/>'
            f'<stop offset="1" stop-color="{low}" stop-opacity="{low_opacity}"/></linearGradient>')


def path(d, fill="none", stroke="none", width=1.0, opacity=1.0, extra=""):
    return f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{width}" opacity="{opacity}" stroke-linecap="round" stroke-linejoin="round" {extra}/>'


def rect(x, y, w, h, r, fill="none", stroke="none", width=1.0, opacity=1.0):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{width}" opacity="{opacity}"/>'


def circle(x, y, r, fill="none", stroke="none", width=1.0, opacity=1.0):
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{width}" opacity="{opacity}"/>'


def group(body, transform):
    return f'<g transform="{transform}">{body}</g>'


def notched(x, y, w, h, r):
    """กรอบที่มุมเว้าเข้าเป็นเสี้ยววงกลม"""
    return (f"M{x + r} {y} H{x + w - r} A{r} {r} 0 0 0 {x + w} {y + r} V{y + h - r} A{r} {r} 0 0 0 {x + w - r} {y + h}"
            f" H{x + r} A{r} {r} 0 0 0 {x} {y + h - r} V{y + r} A{r} {r} 0 0 0 {x + r} {y} Z")


def flower(x, y, size, turn=0.0):
    """ดอกแสงจันทร์: ห้ากลีบสีฟ้าอ่อนปลายแหลม เกสรทอง"""
    petal = f"M0 0 C{-size * .55} {-size * .35} {-size * .42} {-size * .95} 0 {-size} C{size * .42} {-size * .95} {size * .55} {-size * .35} 0 0 Z"
    body = "".join(group(path(petal, MOON, MOON_DEEP, size * .07), f"rotate({turn + i * 72})") for i in range(5))
    body += circle(0, 0, size * .2, GOLD_LIGHT, GOLD_DARK, size * .06)
    return group(body, f"translate({x} {y})")


def leaf(x, y, size, angle, color=LEAF):
    d = f"M0 0 C{size * .3} {-size * .38} {size * .78} {-size * .3} {size} 0 C{size * .72} {size * .2} {size * .3} {size * .26} 0 0 Z"
    return group(path(d, color, LEAF_DARK, .6), f"translate({x} {y}) rotate({angle})")


def corners(body, width, height):
    return (body + group(body, f"translate({width} 0) scale(-1 1)") + group(body, f"translate(0 {height}) scale(1 -1)")
            + group(body, f"translate({width} {height}) scale(-1 -1)"))


def frames():
    ink = fade("ink", INK_TOP, INK_LOW, .95, .96)
    # แผงทั่วไป
    s = 64
    body = rect(1, 1, s - 2, s - 2, 9, "url(#ink)", INK_EDGE, 1.6)
    body += path(notched(4.5, 4.5, s - 9, s - 9, 6), "none", GOLD, 1.2, .95)
    body += corners(path("M4.6 4.6 m0 -2.6 l2.6 2.6 l-2.6 2.6 l-2.6 -2.6 Z", GOLD_LIGHT, GOLD_DARK, .5), s, s)
    svg("panel", s, s, body, ink)
    # หน้าต่างใหญ่ มุมมีดอกแสงจันทร์กับเถาใบไม้
    s = 176
    body = rect(1.5, 1.5, s - 3, s - 3, 12, "url(#ink)", INK_EDGE, 2.4)
    body += path(notched(7, 7, s - 14, s - 14, 17), "none", GOLD, 1.7)
    body += path(notched(11.5, 11.5, s - 23, s - 23, 17), "none", GOLD, .7, .45)
    vine = path("M16 12 C26 5 38 14 50 7", "none", LEAF_DARK, 1.3) + path("M12 16 C5 26 14 38 7 50", "none", LEAF_DARK, 1.3)
    for x, y, size, angle in [(25, 8.5, 10, -38), (31, 9, 9, 40), (40, 9.8, 9, -30), (49, 7.4, 8, 8)]:
        vine += leaf(x, y, size, angle) + leaf(y, x, size, 90 - angle)
    svg("window", s, s, body + corners(vine + flower(14, 14, 11, 9), s, s), fade("ink", INK_TOP, INK_LOW, .98, .98))
    # คำใบ้
    s = 40
    svg("tooltip", s, s, rect(1, 1, s - 2, s - 2, 6, "url(#t)", GOLD_DARK, 1.2), fade("t", "#22303d", "#17212b", .98))
    # ปุ่ม
    s = 40
    for name, top, low, line, line_width in [
            ("button", "#3d5265", "#2b3d4d", "#5f778c", 1.0), ("button_hover", "#4d667c", "#364c5f", GOLD, 1.3),
            ("button_pressed", "#f1d596", "#c89b56", GOLD_LIGHT, 1.4), ("button_disabled", "#2c3843", "#232d37", "#3b4a58", 1.0)]:
        body = rect(1, 1.4, s - 2, s - 2.4, 7, INK_EDGE, "none", 0, .55)
        body += rect(1, 1, s - 2, s - 3.4, 7, "url(#b)", line, line_width)
        svg(name, s, s, body, fade("b", top, low))
    # ปุ่มกลมใส่ไอคอน
    s = 44
    for name, top, low, line, line_width in [
            ("round", "#3b5063", "#22313f", GOLD, 1.5), ("round_hover", "#557088", "#334859", GOLD_LIGHT, 1.9),
            ("round_pressed", "#f6dfa6", "#c79a55", "#fff4d2", 2.0), ("round_disabled", "#2b3742", "#212b34", "#5a5a55", 1.2)]:
        body = circle(22, 22.6, 20.6, INK_EDGE, "none", 0, .6) + circle(22, 22, 19.4, "url(#b)", line, line_width)
        body += circle(22, 22, 16.6, "none", line, .6, .4)
        svg(name, s, s, body, fade("b", top, low))
    # การ์ดในแถบก่อสร้าง ฟ้าอ่อนด้านบนเหมือนภาพสีน้ำ ชื่ออยู่บนกระดาษ
    s = 72
    sky = fade("p", "#b9d6e2", "#f4ead0") + fade("q", "#c9e4ee", "#fff7de") + fade("d", "#8b9ba3", "#aaa595")
    for name, fill, line, line_width in [
            ("card", "url(#p)", GOLD_DARK, 1.4), ("card_hover", "url(#q)", GOLD, 2.0), ("card_pressed", "url(#q)", GOLD_LIGHT, 3.0), ("card_disabled", "url(#d)", "#5d5a4c", 1.4)]:
        body = rect(1.2, 2, s - 2.4, s - 3, 8, INK_EDGE, "none", 0, .6) + rect(2, 1.6, s - 4, s - 5, 7, fill, line, line_width)
        if name == "card_pressed":
            body += rect(4.6, 4.2, s - 9.2, s - 10.2, 5, "none", GOLD_DARK, 1.0)
        svg(name, s, s, body, sky)
    # หัวข้อหมวด
    s = 40
    for name, top, low, line, line_width in [
            ("tab", "#2b3b4a", "#202d39", "#566b7e", 1.0), ("tab_hover", "#3c5266", "#2c3e4e", GOLD, 1.2), ("tab_pressed", "#f1d596", "#cfa35d", GOLD_LIGHT, 1.3)]:
        body = path(f"M1 {s} V9 A8 8 0 0 1 9 1 H{s - 9} A8 8 0 0 1 {s - 1} 9 V{s} Z", "url(#b)", line, line_width)
        svg(name, s, s, body, fade("b", top, low, .97))
    # เส้นคั่นใต้หัวข้อ
    body = path("M4 8 H96", "none", GOLD, 1.1, .8) + path("M144 8 H236", "none", GOLD, 1.1, .8)
    body += circle(4, 8, 1.7, GOLD) + circle(236, 8, 1.7, GOLD)
    body += leaf(110, 8, 13, 186) + leaf(130, 8, 13, -6) + flower(120, 8.4, 7.4)
    svg("divider", 240, 16, body)
    # แถบเลื่อน ช่องเลือก
    svg("groove", 24, 8, rect(.6, .6, 22.8, 6.8, 3.4, "#121c25", "#526779", .9))
    svg("groove_full", 24, 8, rect(.6, .6, 22.8, 6.8, 3.4, "url(#g)", GOLD_DARK, .9), fade("g", GOLD_LIGHT, "#c59a57"))
    svg("grabber", 22, 22, circle(11, 11, 9, "url(#g)", GOLD_DARK, 1.3) + flower(11, 11, 6), fade("g", "#3c5266", "#22313f"))
    svg("scroll", 10, 24, rect(1.5, 1, 7, 22, 3.5, GOLD_DARK, GOLD, .8, .9))
    svg("scroll_back", 10, 24, rect(3.5, 1, 3, 22, 1.5, "#0f1820", "none", 0, .7))
    off = rect(1.5, 1.5, 19, 19, 5, "#121c25", "#8195a6", 1.2)
    svg("check_off", 22, 22, off)
    svg("check_on", 22, 22, off + path("M5.5 11.5 L9.6 15.6 L16.8 6.6", "none", GOLD_LIGHT, 2.8))
    for name, fill, x in [("switch_off", "#121c25", 12), ("switch_on", "#6f9a78", 32)]:
        svg(name, 44, 24, rect(1, 2, 42, 20, 10, fill, GOLD_DARK, 1.2) + circle(x, 12, 7.6, IVORY, GOLD_DARK, 1.1))
    # กรอบรูปฮีโร่ และแถบข้อความ
    svg("plate", 48, 40, rect(1, 1, 46, 37, 19, "url(#b)", GOLD_DARK, 1.1), fade("b", "#2f4152", "#1e2b37", .92))
    svg("plate_hover", 48, 40, rect(1, 1, 46, 37, 19, "url(#b)", GOLD, 1.5), fade("b", "#415a70", "#2a3c4c", .96))
    svg("news", 48, 32, rect(0, 0, 48, 32, 8, "url(#n)"), '<linearGradient id="n" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#16202a" stop-opacity=".72"/><stop offset="1" stop-color="#16202a" stop-opacity=".5"/></linearGradient>')


def dial():
    """หน้าปัดเวลา: ครึ่งบนกลางวัน ครึ่งล่างกลางคืน หมุนทั้งแผ่นตามเวลา เข็มอยู่กับที่ด้านบน"""
    s = 88
    c = s / 2
    defs = ('<radialGradient id="day" cx="44" cy="44" r="36" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#fdf1cf"/><stop offset="1" stop-color="#8ec3dc"/></radialGradient>'
            '<radialGradient id="night" cx="44" cy="44" r="36" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#46618c"/><stop offset="1" stop-color="#1d2b4a"/></radialGradient>')
    body = path(f"M{c - 34} {c} A34 34 0 0 1 {c + 34} {c} Z", "url(#day)") + path(f"M{c - 34} {c} A34 34 0 0 0 {c + 34} {c} Z", "url(#night)")
    body += path(f"M{c - 34} {c} H{c + 34}", "none", "#f0b27a", 2.6, .85)
    rays = "".join(group(path("M0 -11.5 L1.7 -8 L-1.7 -8 Z", GOLD_LIGHT), f"rotate({i * 45})") for i in range(8))
    body += group(rays + circle(0, 0, 6.4, "#ffd36b", "#c98f3a", 1), f"translate({c} {c - 20})")
    body += group(path("M3.8 -7 A7.6 7.6 0 1 0 3.8 7 A6 6 0 1 1 3.8 -7 Z", MOON, MOON_DEEP, .8), f"translate({c + 1} {c + 20})")
    for x, y, r in [(-20, 10, 1.1), (-13, 22, .9), (17, 11, 1.2), (22, 18, .8), (-8, 9, .8), (12, 27, .9)]:
        body += circle(c + x, c + y, r, IVORY)
    svg("dial_sky", s, s, body, defs)
    s = 96
    c = s / 2
    ring = circle(c, c + .8, 43, "none", INK_EDGE, 8, .5) + circle(c, c, 41.5, "none", "url(#r)", 7) + circle(c, c, 45.2, "none", GOLD_DARK, 1) + circle(c, c, 37.8, "none", GOLD_DARK, 1)
    for i in range(12):
        ring += group(circle(0, -41.5, 1.7 if i % 3 else 0, GOLD_LIGHT), f"translate({c} {c}) rotate({i * 30})")
    for i in range(1, 4):
        ring += group(flower(0, -41.5, 5.2), f"translate({c} {c}) rotate({i * 90})")
    ring += path(f"M{c} 13.5 L{c - 6} 2.5 H{c + 6} Z", GOLD_LIGHT, GOLD_DARK, 1)
    svg("dial_ring", s, s, ring, fade("r", "#3b5063", "#1f2d3a"))


def icon(name, body, defs=""):
    svg(name, 32, 32, body, defs, ICONS)


EDGE = "#33241a"


def shape(d, fill, width=1.4, edge=EDGE):
    return path(d, fill, edge, width)


def goods():
    """ของในคลัง: ลงสีสองสามชั้น ขอบเข้ม อ่านออกที่ขนาดเล็ก"""
    log = shape("M5 13 L20 7 C24 6 27 9 26 13 L11 20 Z", "#a9713f") + shape("M5 13 C2 14 2 21 6 23 C10 24 13 20 11 17 C10 14 8 12 5 13 Z", "#e6bf86")
    log += path("M6 15.5 C4.6 16.5 5 20.4 7 20.8 C9 21 10 18.8 9 17 C8.4 15.8 7 15 6 15.5 Z", "none", "#a9713f", 1)
    icon("wood", group(log, "translate(4 -3)") + group(log, "translate(0 6)"))
    icon("stone", shape("M4 23 L7 13 L14 9 L20 12 L22 23 Z", "#a9aeb8") + path("M7 13 L14 9 L20 12 L13 15 Z", "#d3d8df") + shape("M16 26 L18 18 L24 16 L29 20 L29 26 Z", "#8f95a3") + path("M18 18 L24 16 L29 20 L23 21 Z", "#c2c8d2") + path("M13 15 L12 23", "none", "#7d8290", 1))
    ears = ""
    for turn in (-24, 0, 24):
        ear = path("M0 0 V-20", "none", "#b98a35", 1.6)
        for i in range(4):
            ear += path(f"M0 {-9 - i * 3.6} c-4.4 -.6 -4.8 -4 -3.4 -5.4 c2.6 .6 3.6 2.6 3.4 5.4 Z", "#f0c55a", "#8d5f1e", .8) + path(f"M0 {-9 - i * 3.6} c4.4 -.6 4.8 -4 3.4 -5.4 c-2.6 .6 -3.6 2.6 -3.4 5.4 Z", "#e0ab3f", "#8d5f1e", .8)
        ears += group(ear, f"translate(16 28) rotate({turn})")
    icon("crops", ears + path("M11 22.4 C14 24 18 24 21 22.4", "none", "#b5433a", 3))
    icon("meat", shape("M7 10 C12 3 24 4 27 12 C29 19 22 25 15 23 C12 22 11 20 8 20 C4 19 4 14 7 10 Z", "#c65a48") + path("M9 11 C13 6 22 6.5 24.6 12.4", "none", "#ef9f88", 2.2) + shape("M9 19.5 L5 24 C3 23.4 2.4 26 4.4 26.6 C4.6 28.8 7.4 28.4 7.2 26.2 L11 21.6 Z", "#f6ead2") + circle(18, 14, 3, "#f3d9c2", "#a8483a", 1))
    icon("bread", shape("M4 18 C3 11 9 7 16 7 C23 7 29 11 28 18 C28 23 25 25 16 25 C7 25 4 23 4 18 Z", "#d9964a") + path("M6 15 C8 10.6 12 9.4 16 9.4 C20 9.4 24 10.6 26 15", "none", "#f3c983", 2) + path("M10 12 L12 19 M16 11 V19 M22 12 L20 19", "none", "#8f5a24", 1.6))
    icon("wool", shape("M8 24 C3 24 3 18 6.6 17 C4.6 12 10 9 13 11.4 C14 6.4 21 6.6 21.4 11.4 C26.4 10 29 15.4 25.4 18 C28.4 21 25 25 21.6 23.6 C19 27 12 27 8 24 Z", "#f7f2e6") + path("M11 16 c2 -2 4.6 -.6 4 1.6 M17 14.4 c2 -1.6 4.4 0 3.8 2 M13.6 21 c1.8 -1.8 4.6 -.8 4.4 1.2", "none", "#b8ab95", 1.4))
    icon("cloth", shape("M5 12 L20 6 L28 10 L28 22 L13 28 L5 23 Z", "#6d86c4") + path("M5 12 L13 16 L28 10 L20 6 Z", "#a9bde8") + path("M13 16 V28", "none", EDGE, 1.2) + path("M16 18 L25 14.4 M16 22 L25 18.4", "none", "#e8cd86", 1.6))
    icon("ale", shape("M22 13 H26 C29 13 29 22 26 22 H22", "none", 2.6) + shape("M7 11 H22 L21 27 H8 Z", "#d99a3c") + path("M11 14 V25 M14.6 14 V25 M18.2 14 V25", "none", "#a86a22", 1.3) + shape("M6 12 C4 8 8 5 11 7 C13 3.6 18 4 19 7 C23 6 25 10 22.6 12.4 C18 14 11 14 6 12 Z", "#fdf6e3"))
    icon("ore", shape("M4 24 L6 14 L13 8 L22 10 L28 18 L26 25 Z", "#6f6673") + path("M6 14 L13 8 L22 10 L15 15 Z", "#948a99") + shape("M12 18 L15 15.4 L18 18 L16 21 Z", "#e2925a", 1) + shape("M19.6 21 L22 18.6 L24.6 21 L22.6 23.4 Z", "#e2925a", 1) + shape("M8 20 L10 18.4 L11.4 20.6 L9.6 22 Z", "#e2925a", 1))
    icon("tools", group(shape("M-1.6 -4 H1.6 V14 H-1.6 Z", "#b27a45") + shape("M-7 -10 H5 L8 -6.6 L5 -3.6 H-7 Z", "#b9c3cf"), "translate(20 14) rotate(38)") + group(shape("M-1.5 -2 H1.5 V14 H-1.5 Z", "#b27a45") + shape("M0 -13 C5 -12 6 -6 2 -2 H-2 C-6 -6 -5 -12 0 -13 Z", "#d5dde6"), "translate(12 14) rotate(-38)"))
    icon("coins", "".join(shape(f"M5 {y} a9 3.6 0 0 0 18 0 v-3.4 h-18 Z", "#d8a03c") + f'<ellipse cx="14" cy="{y - 3.4}" rx="9" ry="3.6" fill="#f6cf6e" stroke="{EDGE}" stroke-width="1.3"/>' for y in (25, 20.6)) + circle(21, 12, 7.6, "#f6cf6e", EDGE, 1.4) + circle(21, 12, 5.2, "none", "#c48a2c", 1.1) + group(flower(0, 0, 4), "translate(21 12.3)"))
    icon("people", circle(21.6, 11.6, 4.4, "#e9b98f", EDGE, 1.3) + shape("M14.6 26 C14.6 19 28.6 19 28.6 26 Z", "#6f9a78") + circle(11.6, 10.4, 5.2, "#f2c79d", EDGE, 1.4) + shape("M3 27 C3 17.6 20.4 17.6 20.4 27 Z", "#b5574a") + path("M6.6 9.4 C6.6 3.6 16.8 3.6 16.6 9.4 C13 8 10 8 6.6 9.4 Z", "#8a5a34", EDGE, 1.1))


def glyph(name, body):
    """สัญลักษณ์เส้นสีงาช้างบนปุ่ม ปุ่มที่กดอยู่ย้อมเข้มด้วยธีม"""
    icon(name, body)


def line(d, width=2.4, fill="none"):
    return path(d, fill, "#ffffff", width)


def solid(d):
    return path(d, "#ffffff")


def glyphs():
    glyph("map", line("M4 8 L12 5 L20 8 L28 5 V24 L20 27 L12 24 L4 27 Z M12 5 V24 M20 8 V27", 2.2) + solid("M22.6 13 l1.6 2.4 l2.4 1 l-2.4 1.2 l-1.6 2.4 l-1.4 -2.4 l-2.4 -1.2 l2.4 -1 Z"))
    glyph("festival", line("M4 7 C10 12 22 12 28 7", 2) + solid("M6.6 9.4 L12 11 L8.4 16.6 Z") + solid("M13.6 11.2 L19 11.2 L16.2 17.4 Z") + solid("M20.4 11 L25.6 9.2 L24 16.4 Z") + line("M10 27 L16 21 L22 27 M16 21 V27", 2.2))
    glyph("people_glyph", circle(11.4, 11, 4.6, "none", "#ffffff", 2.3) + line("M3.4 26 C3.4 17.4 19.4 17.4 19.4 26", 2.3) + line("M19 7 C24.4 6.6 24.4 15 19.6 14.8 M22.6 18.4 C26.4 19.4 28.4 22 28.4 26", 2.3))
    glyph("targets", line("M5 12 L16 6 L27 12 V26 H5 Z", 2.3) + line("M10 26 V17 H22 V26 M10 21.4 H22", 2.1))
    glyph("welcome", line("M9 27 V8 L21 4.6 V27 M5 27 H27", 2.3) + circle(17.6, 16.4, 1.7, "#ffffff") + line("M24 12 L28 15.6 L24 19.4", 2.2))
    gear = "".join(group(solid("M-2.4 -13.4 H2.4 L3 -8 H-3 Z"), f"rotate({i * 45})") for i in range(8))
    glyph("settings", group(gear + circle(0, 0, 8, "none", "#ffffff", 3.4), "translate(16 16)"))
    glyph("help", line("M11 12 C11 5.6 21.4 5.6 21.4 12 C21.4 16 16.2 16 16.2 20.6", 3) + circle(16.2, 25.6, 1.9, "#ffffff"))
    glyph("save", line("M6 26 V8 C6 6 7.4 5 9 5 H25 V22 H9 C7 22 6 23.6 6 25 C6 27 7.4 27.6 9 27.6 H25 V22", 2.3) + solid("M14.6 5 H20 V14 L17.3 11.6 L14.6 14 Z"))
    glyph("pause", solid("M9 7 H14 V25 H9 Z M18 7 H23 V25 H18 Z"))
    glyph("play", solid("M10 6 L25 16 L10 26 Z"))
    glyph("fast", solid("M5 7.6 L16 16 L5 24.4 Z M16 7.6 L27 16 L16 24.4 Z"))
    glyph("faster", solid("M2.6 9 L11.4 16 L2.6 23 Z M11.4 9 L20.2 16 L11.4 23 Z M20.2 9 L29 16 L20.2 23 Z"))
    glyph("night", solid("M20.6 5 A12 12 0 1 0 27.4 19.6 A9.6 9.6 0 0 1 20.6 5 Z") + solid("M25 6 l1 2.6 l2.6 1 l-2.6 1 l-1 2.6 l-1 -2.6 l-2.6 -1 l2.6 -1 Z"))
    glyph("close", line("M9 9 L23 23 M23 9 L9 23", 3.2))
    glyph("look", line("M3.6 16 C9 7.4 23 7.4 28.4 16 C23 24.6 9 24.6 3.6 16 Z", 2.3) + circle(16, 16, 4.2, "#ffffff"))
    flag = line("M9 28 V4", 2.6)
    icon("flag_attack", path("M9 28 V4", "none", "#f0e2c2", 2.6) + shape("M9.6 5 H27 L22 11 L27 17 H9.6 Z", "#d5574a", 1.2) + path("M14 14 L20.6 8 M14 8 L20.6 14", "none", "#ffe9d6", 1.8))
    icon("flag_defend", path("M9 28 V4", "none", "#f0e2c2", 2.6) + shape("M9.6 5 H27 L22 11 L27 17 H9.6 Z", "#5b86c8", 1.2) + path("M17 7.2 L21 8.6 C21 12 19.4 14 17 15 C14.6 14 13 12 13 8.6 Z", "#eaf3ff"))
    icon("flag_post", path("M9 28 V4", "none", "#f0e2c2", 2.6) + shape("M9.6 5 H27 L22 11 L27 17 H9.6 Z", "#dfae4c", 1.2) + path("M12.4 11 C14.6 7.6 19.4 7.6 21.6 11 C19.4 14.4 14.6 14.4 12.4 11 Z", "#fff7dd") + circle(17, 11, 1.7, "#5a3f1a"))
    glyph("retreat", line("M5 17 L16 7.4 L27 17", 2.6) + line("M8.6 16 V27 H23.4 V16", 2.4) + solid("M13 27 V19.6 H19 V27 Z"))
    glyph("clear_flag", line("M7 28 V5 M7 6 H20 L16.6 11 L20 16 H7", 2.2) + line("M20 20 L27 27 M27 20 L20 27", 2.6))
    # ฮีโร่
    glyph("hero_0", line("M9 27 L20 9", 2.8) + solid("M16.4 5.6 C22 2.6 28 7 27.4 13.6 C24 13.8 20.4 12.4 17 9.4 Z"))
    glyph("hero_1", line("M16 4.6 L26 8 C26 18 22.6 24 16 27.6 C9.4 24 6 18 6 8 Z", 2.5) + line("M16 10 V21 M11.4 14.4 H20.6", 2.3))
    glyph("hero_2", solid("M24.6 4.4 L27.6 7.4 L14.4 20.6 L11.4 17.6 Z") + line("M8.4 15.4 L16.6 23.6 M12 20 L6 26", 2.8))
    glyph("hero_3", line("M10 4.6 C24 7 25 25 10 27.4", 2.5) + line("M10 4.6 L10 27.4", 1.4) + line("M6 16 H26 M22 12 L26.6 16 L22 20", 2.2))
    glyph("hero_4", line("M8 28 L19 13", 2.7) + solid("M22 3.6 l1.9 5 l5 1.9 l-5 1.9 l-1.9 5 l-1.9 -5 l-5 -1.9 l5 -1.9 Z") + circle(10.6, 10, 1.5, "#ffffff"))
    glyph("hero_5", solid("M16 27 C2 18 5 6.6 11.4 6.6 C14 6.6 15.6 8.6 16 10 C16.4 8.6 18 6.6 20.6 6.6 C27 6.6 30 18 16 27 Z"))
    # หมวดก่อสร้าง
    glyph("tab_homes", line("M4.6 16 L16 6 L27.4 16", 2.8) + line("M8 15 V26.6 H24 V15", 2.5) + solid("M13.4 26.6 V19 H18.6 V26.6 Z"))
    glyph("tab_wood", line("M10 28 L21 9", 2.8) + solid("M17.4 5.6 C23 2.6 29 7 28.4 13.6 C25 13.8 21.4 12.4 18 9.4 Z") + line("M4 27 H28", 1.6))
    glyph("tab_food", line("M16 28 V9", 2.2) + "".join(solid(f"M16 {y} c-6 -.6 -6.6 -5 -5 -6.6 c3.6 .8 5 3.2 5 6.6 Z M16 {y} c6 -.6 6.6 -5 5 -6.6 c-3.6 .8 -5 3.2 -5 6.6 Z") for y in (24, 18, 12)))
    glyph("tab_city", solid("M5 28 V11 H8 V14 H10.6 V11 H13.6 V18 H18.4 V11 H21.4 V14 H24 V11 H27 V28 H19 V23 A3 3 0 0 0 13 23 V28 Z") + line("M16 17 V4.6", 2) + solid("M16 4 L23 6.6 L16 9.4 Z"))
    glyph("tab_land", line("M3 26 C8 12 12 12 16 19 C19 11 24 11 29 26 Z", 2.4) + line("M22 5 V12 M18.6 8.4 L22 5 L25.4 8.4", 2.2))
    glyph("tab_decor", "".join(group(solid("M0 -2 C-5 -5 -4 -11 0 -11.6 C4 -11 5 -5 0 -2 Z"), f"translate(16 13.4) rotate({i * 72})") for i in range(5)) + line("M16 17 V29 M16 26 C20 26 22 24 22.6 21.4", 2))
    glyph("tab_gift", line("M5 13 H27 V27 H5 Z M16 13 V27 M5 19 H27", 2.3) + line("M16 13 C8 12 9 4.6 13 5.6 C15.4 6.4 16 10 16 13 C16 10 16.6 6.4 19 5.6 C23 4.6 24 12 16 13", 2.2))


def tools():
    """เครื่องมือที่ไม่มีโมเดลให้ถ่ายรูป วาดเป็นภาพเล็กลงการ์ด"""
    def card(name, body, defs=""):
        svg(name, 64, 48, body, defs, ICONS)
    grass = shape("M6 40 C12 30 26 27 34 28 C46 28 56 32 59 40 C50 45 16 45 6 40 Z", "#8dbb62", 1.3, "#4d6e3a")
    stones = "".join(f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{c}" stroke="#5d584e" stroke-width="1"/>' for x, y, rx, ry, c in [
        (16, 39, 6, 2.8, "#c9c2b0"), (27, 36, 6, 2.7, "#b5ae9f"), (37, 32.4, 5.4, 2.4, "#d3ccba"), (45, 28, 4.6, 2, "#b9b2a3"), (50, 23.4, 3.8, 1.7, "#cdc6b4"), (24, 41.4, 5, 2.1, "#d8d1c0"), (36, 38, 5, 2.2, "#c2bbab")])
    card("road", shape("M4 42 C24 42 44 34 48 20 C52 20 56 21 58 22 C56 38 40 46 26 46 Z", "#b7a888", 1.2, "#7a6a4c") + stones)
    card("demolish", group(shape("M-2.4 -6 H2.4 V22 H-2.4 Z", "#a8703e") + shape("M-13 -16 H11 L15 -11 L11 -5 H-13 Z", "#9fa8b5") + path("M-11 -14 H10", "none", "#d9e0e8", 2), "translate(36 22) rotate(40)") + shape("M8 44 L12 35 L20 37 L24 44 Z", "#b9634c") + shape("M20 44 L25 38 L32 41 L33 44 Z", "#d8b98c"))
    house = shape("M-13 0 V-14 H13 V0 Z", "#f3e6c8") + shape("M-17 -13 L0 -29 L17 -13 Z", "#a8604e") + shape("M-4 0 V-9 H4 V0 Z", "#7a4a2a") + path("M-13 -7 H-4 M4 -7 H13 M-9 -14 V0 M9 -14 V0", "none", "#8a5a34", 1.6)
    brush = group(shape("M-2 -22 H2 L3 -6 H-3 Z", "#c48a4c") + shape("M-4 -6 H4 V-1 H-4 Z", "#c9ced6") + shape("M-4 -1 H4 C5 5 2 9 0 12 C-2 9 -5 5 -4 -1 Z", "#e06a52"), "translate(50 26) rotate(32)")
    card("homes", path("M4 42 C14 34 22 46 32 40 C38 37 42 41 46 38", "none", "#f0a48e", 7, .75) + group(house, "translate(24 40)") + brush)
    card("upgrade", group(house, "translate(26 43) scale(1.12)") + shape("M50 8 L59 20 H54 V34 H46 V20 H41 Z", "#f2c860", 1.3, "#8d5f1e"))
    hill = shape("M6 41 C12 24 22 18 32 18 C43 18 52 24 58 41 Z", "#8dbb62", 1.3, "#4d6e3a") + path("M14 34 C20 25 27 22 33 22", "none", "#bfdc8c", 2.4)
    def arrow(turn, x=32, y=12, fill="#f2c860"):
        return group(shape("M0 -9 L8 1 H3.6 V8 H-3.6 V1 H-8 Z", fill, 1.2, "#7a5218"), f"translate({x} {y}) rotate({turn})")
    card("raise", hill + arrow(0))
    card("lower", grass + shape("M20 40 C24 33 40 33 44 40 C38 42 26 42 20 40 Z", "#c9a878", 1.1, "#7a5b34") + arrow(180, 32, 17))
    pond = f'<ellipse cx="32" cy="36" rx="17" ry="5.6" fill="#5fb0cc" stroke="#2f6f8a" stroke-width="1.3"/>' + path("M22 35 C26 33.4 28 36.6 32 35 M34 38 C37 36.6 40 38.6 43 37", "none", "#d8f2fa", 1.4)
    shovel = group(shape("M-1.6 -20 H1.6 V4 H-1.6 Z", "#b27a45") + shape("M-5 -21 H5 V-18 H-5 Z", "#b27a45") + shape("M-5.6 4 H5.6 V11 C5.6 15 2 18 0 19 C-2 18 -5.6 15 -5.6 11 Z", "#c3ccd6"), "translate(42 21) rotate(24)")
    card("dig", grass + pond + shovel)
    card("fill", grass + pond + shape("M24 36 C28 27 38 27 42 36 C36 38 30 38 24 36 Z", "#c9a878", 1.2, "#7a5b34") + arrow(180, 33, 13))
    tree = lambda x, y, k=1.0: group(shape("M-2 0 H2 V-8 H-2 Z", "#7a4f30") + shape("M-10 -8 C-12 -16 -6 -19 -5 -20 C-4 -27 6 -27 6 -20 C12 -18 12 -10 9 -8 C4 -5 -5 -5 -10 -8 Z", "#5f9a58", 1.2, "#34603a"), f"translate({x} {y}) scale({k})")
    rock = lambda x, y, k=1.0: group(shape("M-12 0 L-9 -11 L0 -16 L9 -11 L13 0 Z", "#a9aeb8") + path("M-9 -11 L0 -16 L9 -11 L1 -7 Z", "#d6dbe2"), f"translate({x} {y}) scale({k})")
    def zone(color):
        return f'<ellipse cx="32" cy="37" rx="27" ry="8.4" fill="{color}" fill-opacity=".35" stroke="{color}" stroke-width="2" stroke-dasharray="6 4"/>'
    card("zone_wood", zone("#d8893e") + tree(20, 38, .9) + tree(34, 40, 1.1) + tree(47, 37, .85))
    card("zone_stone", zone("#d8893e") + rock(22, 39, .9) + rock(41, 40, 1.05))
    card("zone_clear", zone("#7f8a94") + tree(24, 38, .85) + rock(42, 39, .8) + path("M20 12 L44 40 M44 12 L20 40", "none", "#c94a3c", 4.6))


if __name__ == "__main__":
    frames()
    dial()
    goods()
    glyphs()
    tools()
    print("ok", len(os.listdir(OUT)), len(os.listdir(ICONS)))
