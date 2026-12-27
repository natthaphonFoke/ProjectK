"""ปั้นของชิ้นเล็กสำหรับไอคอนด้วยผิวโค้งเรียบ (signed distance field) ไม่มีเหลี่ยม แล้วส่งออกเป็นภาพสามชั้นให้ ink.py ลงหมึก
รัน: python tools/ui/things.py <โฟลเดอร์ผล> [ชื่อ,ชื่อ]     แกน: x ขวา y ขึ้น z เข้าหาคนดู"""
import os, sys
from concurrent.futures import ProcessPoolExecutor
import cv2
import numpy as np

SIZE = 720
LIGHT = np.array([-.48, .72, .50], np.float32) / np.linalg.norm([-.48, .72, .50])
F = np.float32
LATTICE = np.random.default_rng(5).random((32, 32, 32)).astype(F)


# ---------- เครื่องมือ ----------
def v(*a): return np.array(a, F)
def length(p): return np.sqrt((p * p).sum(-1))
def rot(axis, deg):
    t = np.radians(deg); c, s = np.cos(t), np.sin(t)
    return {'x': np.array([[1, 0, 0], [0, c, -s], [0, s, c]], F), 'y': np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], F), 'z': np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]], F)}[axis]
def turn(p, m): return p @ m          # หมุนจุดกลับเข้าแกนของชิ้น m คือการหมุนของชิ้น
ISO = rot('x', 32) @ rot('y', -40)    # มุมมองเดียวกับภาพในแผ่นของเจ้าของ
def noise(p, scale, off=0.0):
    q = p * scale + off + 50; i = np.floor(q).astype(np.int32); f = q - i; f = f * f * (3 - 2 * f); i &= 31; j = (i + 1) & 31
    a = lambda x, y, z: LATTICE[x, y, z]; fx, fy, fz = f[:, 0], f[:, 1], f[:, 2]
    x0 = a(i[:, 0], i[:, 1], i[:, 2]) * (1 - fx) + a(j[:, 0], i[:, 1], i[:, 2]) * fx; x1 = a(i[:, 0], j[:, 1], i[:, 2]) * (1 - fx) + a(j[:, 0], j[:, 1], i[:, 2]) * fx
    x2 = a(i[:, 0], i[:, 1], j[:, 2]) * (1 - fx) + a(j[:, 0], i[:, 1], j[:, 2]) * fx; x3 = a(i[:, 0], j[:, 1], j[:, 2]) * (1 - fx) + a(j[:, 0], j[:, 1], j[:, 2]) * fx
    return (x0 * (1 - fy) + x1 * fy) * (1 - fz) + (x2 * (1 - fy) + x3 * fy) * fz
def fbm(p, scale, off=0.0): return noise(p, scale, off) * .55 + noise(p, scale * 2.1, off + 7) * .3 + noise(p, scale * 4.3, off + 13) * .15
def ease(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a * (1 - t[:, None]) + b * t[:, None]
def tone(p, color): return np.repeat(v(*color)[None] / 255, len(p), 0)
def ball(p, c, r): return length(p - v(*c)) - r
def egg(p, c, r): q = p - v(*c); r = v(*r); k0 = length(q / r); k1 = length(q / (r * r)); return k0 * (k0 - 1) / np.maximum(k1, 1e-5)
def box(p, c, h, r=.03): q = np.abs(p - v(*c)) - v(*h) + r; return length(np.maximum(q, 0)) + np.minimum(q.max(-1), 0) - r
def rod(p, a, b, r0, r1=None):
    a, b = v(*a), v(*b); d = b - a; t = np.clip(((p - a) @ d) / (d @ d), 0, 1); return length(p - a - t[:, None] * d) - (r0 if r1 is None else r0 + (r1 - r0) * t)
def path(p, pts, radii, steps=5):
    """ท่อโค้งเรียบผ่านทุกจุด"""
    P = [v(*q) for q in pts]; P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; line, wide = [], []
    for i in range(1, len(P) - 2):
        for k in range(steps):
            t = k / steps; a, b, c, d = P[i - 1:i + 3]; line.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)); wide.append(radii[i - 1] * (1 - t) + radii[i] * t)
    line.append(P[-2]); wide.append(radii[-1]); return np.minimum.reduce([rod(p, a, b, x, y) for a, b, x, y in zip(line, line[1:], wide, wide[1:])])
def tube(p, r, h, soft=.03): q = np.stack([length(p[:, [0, 2]]) - r + soft, np.abs(p[:, 1]) - h + soft], -1); return length(np.maximum(q, 0)) + np.minimum(q.max(-1), 0) - soft
def ring(p, R, r): return np.sqrt((length(p[:, [0, 2]]) - R) ** 2 + p[:, 1] ** 2) - r
def melt(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
def carve(a, b, k): h = np.clip(.5 - .5 * (a + b) / k, 0, 1); return a * (1 - h) - b * h + k * h * (1 - h)
def meet(a, b, k=.02): return -melt(-a, -b, k)


class Thing:
    """ชิ้นหนึ่ง: parts คืนระยะของทุกส่วนเรียงกัน paint คืนสีของจุดบนผิวตามส่วน gloss คือความเงาของแต่ละส่วน"""
    gloss = {}
    span = 1.12


def grain(p, along, base, dark, scale=7.0):
    """ลายไม้ยาวตามแกน along"""
    a = v(*along) / np.linalg.norm(along); t = p @ a; q = p - np.outer(t, a)
    n = noise(q * 1.0 + np.outer(t * .16, a), scale * 1.7); m = noise(q + np.outer(t * .06, a), scale * 4)
    return mix(tone(p, base), tone(p, dark), np.clip(ease(n, .35, .8) * .55 + ease(m, .5, .8) * .5, 0, 1))


STEEL, STEEL_DARK = (176, 184, 194), (104, 112, 126)
WOOD, WOOD_DARK = (184, 134, 84), (120, 78, 46)
def steel(p, off=0.0): return mix(tone(p, STEEL), tone(p, STEEL_DARK), ease(fbm(p, 3.4, off), .38, .72) * .75)


class Meat(Thing):
    gloss = {0: .55, 1: .25}
    a = v(-.34, -.20, .0); d = v(.80, .56, -.12) / np.linalg.norm([.80, .56, -.12])
    cut_n = v(-.62, -.10, .78) / np.linalg.norm([-.62, -.10, .78])
    def parts(s, p):
        a, d = s.a, s.d; b = a + d * .62
        body = melt(egg(turn(p - a, rot('z', 35)), (0, 0, 0), (.60, .47, .46)), rod(p, a + d * .1, a + d * .80, .36, .13), .16)
        body = body + (fbm(p, 3.2) - .5) * .05
        plane = (p - a) @ s.cut_n - .27
        body = meet(body, plane, .035)
        e = a + d * 1.24; side = v(-d[1], d[0], 0)
        bone = melt(rod(p, a + d * .5, e, .085, .078), melt(ball(p, e + side * .085 + d * .02, .105), ball(p, e - side * .085 + d * .02, .10), .04), .05)
        return [body, bone]
    def paint(s, p, k):
        q = p - s.a; t = q @ s.d; flat = ease(q @ s.cut_n, .235, .262)
        skin = mix(tone(p, (188, 98, 48)), tone(p, (112, 50, 26)), ease(fbm(p * v(1, 1, 1), 3.6, 3), .40, .70)); skin = mix(skin, tone(p, (226, 154, 82)), ease(noise(p, 5, 9), .62, .85) * .7)
        w = q - np.outer(q @ s.cut_n, s.cut_n); r = length(w * v(1, 1.18, 1)) + (noise(p, 6) - .5) * .05
        meat = mix(tone(p, (206, 112, 92)), tone(p, (228, 156, 132)), ease(fbm(p, 6.0, 5), .42, .62)); meat = mix(meat, tone(p, (168, 78, 60)), ease(r, .25, .36) * .6)
        meat = mix(meat, tone(p, (248, 228, 196)), ease(r, .355, .375)); meat = mix(meat, tone(p, (170, 84, 42)), ease(r, .435, .455))
        core = length(w - v(.02, .03, 0)); meat = mix(meat, tone(p, (250, 240, 218)), 1 - ease(core, .085, .10)); meat = mix(meat, tone(p, (206, 170, 132)), 1 - ease(core, .035, .05))
        bone = mix(tone(p, (250, 242, 222)), tone(p, (222, 200, 164)), ease(noise(p, 5), .45, .8))
        return np.where((k == 0)[:, None], mix(skin, meat, flat), bone)


class Bread(Thing):
    gloss = {0: .22}
    M = rot('x', 38) @ rot('y', -28)
    def parts(s, p):
        q = turn(p, s.M); r = length(q[:, [0, 2]])
        loaf = egg(q, (0, -.02, 0), (.92, .60, .84)); loaf = meet(loaf, -(q[:, 1] + .34), .16) + (fbm(q, 2.6) - .5) * .07
        top = q[:, 1]
        for x, w in ((-.42, .40), (0, .56), (.42, .40)):
            bend = x + .16 * np.cos(q[:, 2] * 1.7) - .13
            line = np.stack([(q[:, 0] - bend), (top - np.sqrt(np.maximum(.01, 1 - (x / .92) ** 2)) * .57) * .9, np.maximum(np.abs(q[:, 2]) - w, 0)], -1); groove = length(line * v(1, 1.15, 1)) - .105
            loaf = carve(loaf, groove, .045)
        return [loaf]
    def paint(s, p, k):
        q = turn(p, s.M); up = q[:, 1]
        c = mix(tone(p, (150, 82, 36)), tone(p, (222, 150, 74)), ease(up + (fbm(q, 3) - .5) * .35, -.30, .30)); c = mix(c, tone(p, (176, 98, 42)), ease(fbm(q, 4.4, 8), .50, .72) * .65)
        inside = np.zeros(len(p), F)
        for x, w in ((-.42, .40), (0, .56), (.42, .40)):
            bend = x + .16 * np.cos(q[:, 2] * 1.7) - .13; dx = np.abs(q[:, 0] - bend) / .098; dz = np.maximum(np.abs(q[:, 2]) - w, 0) / .07; inside = np.maximum(inside, 1 - ease(np.hypot(dx, dz), .82, 1.12))
        inside *= ease(up, .1, .2); crumb = mix(tone(p, (250, 226, 176)), tone(p, (232, 188, 120)), ease(fbm(q, 9), .42, .62))
        c = mix(c, crumb, inside); flour = ease(up, .24, .46) * ease(noise(q, 13, 3), .50, .78) * (1 - inside); return mix(c, tone(p, (252, 240, 214)), flour * .62)


class Wool(Thing):
    span = 1.05
    def __init__(s):
        n = 44; g = np.arange(n); y = 1 - 2 * (g + .5) / n; r = np.sqrt(1 - y * y); t = g * 2.39996; rng = np.random.default_rng(4)
        s.dirs = np.stack([r * np.cos(t), y, r * np.sin(t)], -1).astype(F); s.at = s.dirs * v(.64, .47, .56) * rng.uniform(.93, 1.07, (n, 1)).astype(F); s.size = rng.uniform(.19, .245, n).astype(F); s.phase = rng.uniform(0, 6.28, n).astype(F); s.way = rng.choice([-1, 1], n)
        front = s.dirs[:, 2] > -.45; s.dirs, s.at, s.size, s.phase, s.way = s.dirs[front], s.at[front], s.size[front], s.phase[front], s.way[front]
    def parts(s, p):
        near = np.stack([length(p - a) - r for a, r in zip(s.at, s.size)], -1); pick = near.argmin(-1); q = p - s.at[pick]; d = s.dirs[pick]
        u = np.cross(d, v(0, 1, .13)); u /= length(u)[:, None]; w = np.cross(d, u); a, b = (q * u).sum(-1), (q * w).sum(-1); r = np.hypot(a, b); t = np.arctan2(b, a) * s.way[pick] + s.phase[pick]
        curl = np.cos(t + r * 46) * .015 * ease(r, .0, .05) * (1 - ease(r, .16, .24)); core = egg(p, (0, 0, 0), (.62, .46, .54))
        soft = -np.log(np.exp(-near * 26).sum(-1)) / 26
        return [np.minimum(melt(soft, core, .05) - curl, 9)]
    def paint(s, p, k):
        near = np.stack([length(p - a) - r for a, r in zip(s.at, s.size)], -1); pick = near.argmin(-1); q = p - s.at[pick]; d = s.dirs[pick]; u = np.cross(d, v(0, 1, .13)); u /= length(u)[:, None]; w = np.cross(d, u); a, b = (q * u).sum(-1), (q * w).sum(-1); r = np.hypot(a, b); t = np.arctan2(b, a) * s.way[pick] + s.phase[pick]
        c = mix(tone(p, (255, 250, 236)), tone(p, (232, 216, 186)), ease(-np.cos(t + r * 46), .1, 1.0) * ease(r, .02, .06) * .62); two = np.sort(near, -1); return mix(c, tone(p, (206, 184, 150)), (1 - ease(two[:, 1] - two[:, 0], .0, .05)) * .6)


class Cloth(Thing):
    M = rot('x', 31) @ rot('y', -36)
    LAYERS = [(-.40, .74, .56, (52, 84, 132)), (-.12, .70, .53, (222, 206, 172)), (.16, .72, .55, (72, 116, 168))]
    def parts(s, p):
        q = turn(p, s.M); out = []
        for i, (y, w, d, _) in enumerate(s.LAYERS):
            sag = .020 * np.sin(q[:, 0] * 4 + i * 2) + .016 * np.sin(q[:, 2] * 5 + i); u = np.stack([q[:, 0] - .03 * (i - 1), q[:, 1] - y - sag * ease(q[:, 1] - y, -.12, .12), q[:, 2]], -1)
            half = np.minimum(box(u, (0, .068, 0), (w, .062, d), .058), box(u, (0, -.068, 0), (w * .985, .062, d * .985), .058)); fold = rod(u, (-w + .09, 0, d - .075), (w - .09, 0, d - .075), .128)
            out.append(melt(half, fold, .03))
        roll = rod(q, (-.50, .47, -.02), (.50, .47, -.02), .185); ends = np.abs(q[:, 0]) - .60; roll = meet(tubex(q - v(0, .47, -.02), .19, .60), ends, .02); r = np.hypot(q[:, 1] - .47, q[:, 2] + .02); t = np.arctan2(q[:, 1] - .47, q[:, 2] + .02); roll = roll + .012 * np.cos(t + r * 105) * ease(np.abs(q[:, 0]), .55, .60)
        tie = np.minimum(ringx(q - v(-.26, .47, -.02), .195, .026), ringx(q - v(.26, .47, -.02), .195, .026)); return out + [roll, tie]
    def paint(s, p, k):
        q = turn(p, s.M); c = np.zeros((len(p), 3), F); weave = (noise(q * v(1, 6, 6), 9) - .5) * .10 + (noise(q * v(6, 6, 1), 9, 4) - .5) * .10
        for i, (y, w, d, color) in enumerate(s.LAYERS):
            m = k == i; base = tone(p, color); edge = np.maximum(np.abs(q[:, 0]) / w, np.abs(q[:, 2]) / d)
            band = ease(edge, .80, .815) * (1 - ease(edge, .87, .885)) * ease(q[:, 1] - y, .10, .125)
            if i != 1: base = mix(base, tone(p, (232, 192, 104)), band)
            else: base = mix(base, tone(p, (176, 84, 66)), band * .8)
            c[m] = base[m]
        red = tone(p, (170, 66, 58)); r = np.hypot(q[:, 1] - .47, q[:, 2] + .02); t = np.arctan2(q[:, 1] - .47, q[:, 2] + .02); spiral = ease(np.cos(t + r * 105), -.2, .8) * ease(np.abs(q[:, 0]), .575, .595); red = mix(red, tone(p, (104, 32, 34)), spiral); red = mix(red, tone(p, (232, 192, 104)), ease(np.abs(q[:, 0]), .47, .48) * (1 - ease(np.abs(q[:, 0]), .53, .54)))
        c[k == 3] = red[k == 3]; c[k == 4] = tone(p, (236, 220, 180))[k == 4]; return c * (1 + weave[:, None])
def tubex(p, r, h, soft=.03): return tube(p[:, [1, 0, 2]], r, h, soft)
def ringx(p, R, r): return ring(p[:, [1, 0, 2]], R, r)


class Ale(Thing):
    gloss = {0: .15, 1: .5, 2: .15, 3: .3}
    M = rot('x', 24) @ rot('y', -14)
    def __init__(s):
        rng = np.random.default_rng(8); t = np.arange(17) * 2.39996; r = .37 * np.sqrt(np.arange(17) / 16); s.foam = np.stack([r * np.cos(t), .50 + .13 * (1 - r / .37) + rng.uniform(-.02, .03, 17), r * np.sin(t)], -1).astype(F); s.fr = rng.uniform(.125, .175, 17).astype(F)
    def parts(s, p):
        q = turn(p - v(-.10, -.06, 0), s.M); y = q[:, 1]; R = .50 - .055 * (y + .62) / 1.1; t = np.arctan2(q[:, 2], q[:, 0]); r = length(q[:, [0, 2]]); stave = np.abs(((t / (2 * np.pi) * 13) % 1) - .5) * 2
        body = np.maximum(r - R + .014 * ease(stave, .86, 1.0) - .006 * (1 - stave ** 2), np.abs(y + .08) - .56); body = np.maximum(body, -(np.maximum(r - R + .075, -(y - .34)))) * .85
        hoops = np.minimum(*[np.maximum(np.abs(r - R - .012) - .022, np.abs(y - h) - .058) for h in (-.42, .22)]) - .008
        rivet = np.minimum(*[length(np.stack([r - R - .036, (t - 1.45) * .5, y - h], -1)) - .026 for h in (-.42, .22)])
        handle = path(q, [v(.44, .20, 0), v(.70, .23, 0), v(.83, .10, 0), v(.83, -.22, 0), v(.70, -.38, 0), v(.44, -.38, 0)], [.070, .078, .078, .078, .074, .070])
        foam = -np.log(sum(np.exp(-(length(q - a) - b) * 22) for a, b in zip(s.foam, s.fr))) / 22
        drip = melt(rod(q, (-.12, .44, .43), (-.13, .20, .475), .085, .070), rod(q, (.16, .44, .43), (.17, .32, .455), .07, .055), .03); foam = melt(foam, drip, .07) + (noise(q, 11) - .5) * .018
        return [np.minimum(body, 9), np.minimum(hoops, rivet), handle, foam]
    def paint(s, p, k):
        q = turn(p - v(-.10, -.06, 0), s.M); t = np.arctan2(q[:, 2], q[:, 0]); n = np.floor(t / (2 * np.pi) * 13); stave = np.abs(((t / (2 * np.pi) * 13) % 1) - .5) * 2
        wood = grain(q + np.stack([n * .7, n * .3, n * .2], -1), (0, 1, 0), WOOD, WOOD_DARK, 6) * (1 + .16 * (np.sin(n * 4.7)))[:, None]; wood = mix(wood, tone(p, (74, 46, 28)), ease(stave, .88, 1.0) * .8)
        iron = mix(steel(q) * .78, tone(p, (146, 96, 62)), ease(fbm(q, 5, 9), .55, .75) * .45); arm = grain(q, (.2, 1, 0), (170, 118, 72), WOOD_DARK, 6)
        foam = mix(tone(p, (255, 250, 236)), tone(p, (234, 212, 168)), ease(noise(q, 15, 2), .62, .85) * .8); foam = mix(foam, tone(p, (240, 220, 178)), 1 - ease(q[:, 1], .15, .42)); return np.choose(k[:, None], [wood, iron, arm, foam])


class Ore(Thing):
    gloss = {0: .25, 1: .9}
    span = 1.08
    ROCKS = [((-.24, .06, .0), .60, 1), ((.42, -.20, .16), .42, 2), ((-.02, -.36, .42), .30, 3), ((.30, .30, -.24), .38, 6)]
    def __init__(s):
        s.cuts = []
        for _, _, seed in s.ROCKS:
            r = np.random.default_rng(seed); d = np.concatenate([np.concatenate([np.eye(3), -np.eye(3)]) + r.normal(0, .28, (6, 3)), r.normal(size=(12, 3))]); d /= np.linalg.norm(d, axis=1, keepdims=True); s.cuts.append((d.astype(F), r.uniform(.74, .96, 18).astype(F)))
        r = np.random.default_rng(12); s.gems = [(v(*c), z, rot('x', r.uniform(0, 180)) @ rot('z', r.uniform(0, 180))) for c, z in [((-.36, .28, .42), .115), ((-.18, .12, .53), .095), ((-.52, .02, .42), .085), ((-.04, .36, .36), .08), ((.44, -.04, .50), .095), ((.62, -.22, .42), .075), ((.02, -.24, .66), .075), ((-.34, -.14, .52), .07), ((.38, .52, .06), .08), ((-.10, .52, .20), .07)]]
    def parts(s, p):
        rock = np.full(len(p), 9, F)
        for (c, r, _), (d, o) in zip(s.ROCKS, s.cuts): q = p - v(*c); f = q @ d.T - o * r; top = f.max(-1); rock = np.minimum(rock, top + np.log(np.exp((f - top[:, None]) * 60).sum(-1)) / 60)
        rock = rock + (fbm(p, 6) - .5) * .022 - .008 * ease(noise(p, 13), .55, .8); gem = np.full(len(p), 9, F)
        for c, z, m in s.gems: gem = np.minimum(gem, box(turn(p - c, m), (0, 0, 0), (z, z * .8, z * .62), .018))
        return [rock, gem]
    def paint(s, p, k):
        c = mix(tone(p, (92, 98, 114)), tone(p, (142, 146, 156)), ease(fbm(p, 3.2, 4), .36, .66)); vein = 1 - ease(np.abs(noise(p, 3.4, 21) - .5), .0, .055); c = mix(c, tone(p, (186, 104, 62)), vein * ease(noise(p, 7, 2), .35, .6) * .85); c = mix(c, tone(p, (62, 66, 82)), ease(fbm(p, 6.5, 14), .56, .74) * .6)
        gem = mix(tone(p, (222, 132, 72)), tone(p, (250, 196, 122)), ease(noise(p, 9, 3), .4, .75)); return np.where((k == 0)[:, None], c, gem)


def handle(p, a, b, r): return rod(p, a, b, r * 1.12, r * .92) + .012 * np.sin(np.clip(((p - v(*a)) @ (v(*b) - v(*a))), 0, 9) * 9)


class Tools(Thing):
    gloss = {0: .7, 1: .2, 2: .75, 3: .2}
    def parts(s, p):
        q = turn(p, rot('z', 45) @ rot('x', 0)); saw = q - v(0, .12, -.16)     # เลื่อยเอียงขวา แกน y ของใบชี้ขึ้น
        w = .19 - .085 * ease(saw[:, 1], -.4, .85); tooth = np.abs(((saw[:, 1] * 9.0) % 1) - .5) * .085
        blade = np.maximum(np.maximum(-(saw[:, 0] + w - tooth), saw[:, 0] - w), np.maximum(np.abs(saw[:, 1] - .24) - .60, np.abs(saw[:, 2]) - .018)) * .8 - .006
        grip = path(saw, [v(-.13, -.40, 0), v(-.20, -.60, 0), v(-.12, -.82, 0), v(.08, -.86, 0), v(.19, -.70, 0), v(.17, -.48, 0), v(.06, -.36, 0), v(-.13, -.40, 0)], [.062, .066, .070, .072, .066, .064, .070, .062])
        h = turn(p, rot('z', -45)) - v(0, .0, .16); shaft = handle(h, (0, -.92, 0), (0, .62, 0), .072); g = h - v(0, .56, 0)
        head = melt(box(g, (.04, 0, 0), (.20, .125, .125), .035), tubex(g - v(.29, 0, 0), .150, .085, .03), .05); claw = np.maximum(np.abs(g[:, 1] - .10 * ease(-g[:, 0], .1, .5)) - (.115 - .13 * ease(-g[:, 0], .10, .50)), np.maximum(np.abs(g[:, 2]) - .11, np.maximum(g[:, 0] + .10, -g[:, 0] - .46))) - .012; head = melt(head, claw, .04); return [blade, grip, head, shaft]
    def paint(s, p, k):
        blade = mix(steel(p, 3), tone(p, (214, 220, 226)), ease(noise(p, 6), .5, .8) * .6); a = grain(p, (.7, .7, 0), (166, 104, 62), (104, 60, 34), 6); b = grain(p, (.7, .7, 0), WOOD, WOOD_DARK, 6); return np.choose(k[:, None], [blade, a, steel(p, 9) * .92, b])


class Shovel(Thing):
    gloss = {0: .7, 1: .2}
    M = rot('z', -36) @ rot('y', 24)
    def parts(s, p):
        q = turn(p, s.M); g = q - v(0, -.62, 0); w = .27 * np.sqrt(np.clip(1 - np.clip(-(g[:, 1] + .02) / .36, 0, 1) ** 2.2, 0, 1)) + .001; bend = .5 * g[:, 0] ** 2 - .05
        blade = np.maximum(np.maximum(np.abs(g[:, 0]) - w, np.abs(g[:, 2] - bend) - .022), np.maximum(g[:, 1] - .24, -g[:, 1] - .355)) * .55 - .012; neck = rod(q, (0, -.52, .0), (0, -.24, .0), .075, .062); lip = rod(g, (-.24, .24, -.01), (.24, .24, -.01), .030)
        shaft = handle(q, (0, -.30, 0), (0, .84, 0), .050); grip = melt(rod(q, (-.17, .92, 0), (.17, .92, 0), .060), shaft, .06); return [np.minimum(melt(blade, neck, .05), lip), np.minimum(shaft, grip)]
    def paint(s, p, k):
        q = turn(p, s.M); mud = tone(p, (126, 88, 58)); blade = mix(steel(q, 3), mud, ease(-q[:, 1] + (noise(q, 6) - .5) * .4, .86, .98) * .8); return np.where((k == 0)[:, None], blade, grain(q, (0, 1, 0), WOOD, WOOD_DARK, 6))


class Axe(Thing):
    gloss = {0: .75, 1: .2, 2: .8}
    M = rot('z', -32) @ rot('y', -18)
    def parts(s, p):
        q = turn(p, s.M); bend = .05 * np.sin((q[:, 1] + .9) * 2.4); u = q - np.stack([bend, 0 * bend, 0 * bend], -1); shaft = rod(u, (0, -.88, 0), (0, .80, 0), .076, .058); g = u - v(.0, .56, 0); x = g[:, 0]
        high = .12 + .30 * ease(x, .08, .52) ** 1.2; low = .13 + .20 * ease(x, .10, .52); arc = np.hypot(x + .16, g[:, 1] - .05) - .66; blade = np.maximum(np.maximum(g[:, 1] - high, -g[:, 1] - low), np.maximum(arc, -x - .13)); thick = np.abs(g[:, 2]) - (.085 - .080 * ease(x, .02, .50)); head = np.maximum(blade, thick) * .7 - .014
        return [head, shaft]
    def paint(s, p, k):
        q = turn(p, s.M); g = q - v(.02, .56, 0); far = np.hypot(g[:, 0] + .16, g[:, 1] - .05); edge = ease(far, .55, .57); return np.where((k == 1)[:, None], grain(q, (0, 1, 0), WOOD, WOOD_DARK, 6), mix(steel(q, 3) * .80, tone(p, (222, 228, 234)), edge))


class Pick(Thing):
    gloss = {0: .7, 1: .2}
    M = rot('z', -30) @ rot('y', -14)
    def parts(s, p):
        q = turn(p, s.M); shaft = rod(q, (0, -.90, 0), (0, .66, 0), .078, .062); g = q - v(0, .60, 0); x = g[:, 0]; y = g[:, 1] + .42 * x * x; t = np.clip(np.abs(x) / .74, 0, 1); thick = .105 * (1 - t ** 1.5) + .012; head = np.maximum(np.sqrt(y * y + (g[:, 2] * 1.1) ** 2) - thick, np.abs(x) - .75) * .75; return [np.minimum(head - .006, box(g, (0, .0, 0), (.125, .115, .125), .03)), shaft]
    def paint(s, p, k): q = turn(p, s.M); tip = ease(np.abs(q[:, 0]), .48, .66); return np.where((k == 1)[:, None], grain(q, (0, 1, 0), WOOD, WOOD_DARK, 6), mix(steel(q, 3) * .84, tone(p, (218, 224, 230)), tip * .8))


class Flowers(Thing):
    gloss = {0: .15}
    M = rot('x', 22)
    def __init__(s):
        r = np.random.default_rng(3); n = 13; t = np.arange(n) * 2.39996; q = .46 * np.sqrt((np.arange(n) + .3) / n); s.heads = np.stack([q * np.cos(t), .52 + .36 * np.sqrt(1 - (q / .60) ** 2) + r.uniform(-.03, .05, n), q * np.sin(t) * .8 + .06], -1).astype(F); s.out = s.heads - v(0, .22, -.10); s.out /= length(s.out)[:, None]; s.kind = np.arange(n) % 3; s.spin = r.uniform(0, 6, n); s.hs = r.uniform(.85, 1.1, n)
        m = 24; t = np.arange(m) * 2.39996 + .5; q = .60 * np.sqrt((np.arange(m) + .5) / m); s.leaf = np.stack([q * np.cos(t), .30 + .40 * np.sqrt(np.maximum(0, 1 - (q / .66) ** 2)) + r.uniform(-.06, .02, m), q * np.sin(t) * .8 + .02], -1).astype(F); s.ldir = np.stack([np.cos(t), r.uniform(.0, .7, m), np.sin(t)], -1).astype(F); s.ldir /= length(s.ldir)[:, None]
        s.frames = []
        for o in s.out: a = np.cross(o, v(0, 1, .2)); a /= np.linalg.norm(a); s.frames.append((a.astype(F), np.cross(o, a).astype(F)))
    def pot(s, q): y = q[:, 1]; r = length(q[:, [0, 2]]); R = .30 + .13 * ease(y, -.92, .02); body = np.maximum(r - R, np.abs(y + .44) - .46) * .9 - .02; rim = np.maximum(np.abs(r - .43) - .055, np.abs(y - .02) - .085) - .022; return np.minimum(np.maximum(body, -np.maximum(r - .38, -(y + .03))), rim)
    def parts(s, p):
        q = turn(p - v(0, -.06, 0), s.M); leaf = np.full(len(p), 9, F)
        for c, d in zip(s.leaf, s.ldir): u = q - c; t = np.clip(u @ d, -.02, .24); w = u - np.outer(t, d); up = np.abs(w[:, 1]); wide = .085 * np.sin(np.clip((t + .03) / .27, 0, 1) * np.pi) + .004; leaf = np.minimum(leaf, np.maximum(length(w) - wide, np.abs(w @ v(-d[0] * d[1], 1 - d[1] * d[1], -d[2] * d[1])) - .014) * .8)
        bush = egg(q, (0, .30, .02), (.50, .34, .42)) + (noise(q, 7) - .5) * .16; leaf = np.minimum(leaf, bush * .7)
        petal, heart = np.full(len(p), 9, F), np.full(len(p), 9, F)
        for c, o, (a, b), t0, z in zip(s.heads, s.out, s.frames, s.spin, s.hs):
            u = q - c; h = u @ o; x, y = u @ a, u @ b; r = np.hypot(x, y); t = np.arctan2(y, x) + t0; five = (t / (2 * np.pi) * 5) % 1 - .5; edge = .150 * z * (.80 + .20 * np.cos(five * 2 * np.pi)) - .03 * ease(np.abs(five), .40, .5); petal = np.minimum(petal, np.maximum(r - edge, np.abs(h - .9 * r * r - .010 * np.cos(five * 2 * np.pi)) - .013) * .75 - .006); heart = np.minimum(heart, length(u - o * .022) - .046 * z)
        return [s.pot(q), leaf, petal, heart]
    def paint(s, p, k):
        q = turn(p - v(0, -.06, 0), s.M); clay = mix(tone(p, (202, 120, 78)), tone(p, (156, 82, 54)), ease(fbm(q, 4), .40, .70)); clay = mix(clay, tone(p, (232, 168, 120)), ease(q[:, 1], .04, .11) * .6); clay = mix(clay, tone(p, (236, 222, 190)), (1 - ease(np.abs(q[:, 1] + .30 + .03 * np.sin(np.arctan2(q[:, 2], q[:, 0]) * 9)), .018, .032)) * .85)
        green = mix(tone(p, (104, 146, 74)), tone(p, (62, 104, 58)), ease(noise(q, 7), .35, .7)); d = np.stack([length(q - c) for c in s.heads], -1); i = d.argmin(-1); colors = np.array([(236, 142, 158), (250, 238, 216), (244, 196, 104)], F)[s.kind[i]] / 255; r = d.min(-1); petal = mix(colors * .80, colors, ease(r, .03, .11)); return np.choose(k[:, None], [clay, green, petal, tone(p, (214, 146, 54))])


class Gift(Thing):
    gloss = {2: .35}
    M = rot('x', 30) @ rot('y', -38)
    def parts(s, p):
        q = turn(p - v(0, -.18, 0), s.M); body = box(q, (0, -.20, 0), (.56, .44, .56), .035); lid = box(q, (0, .30, 0), (.615, .12, .615), .045)
        band = np.minimum(np.minimum(box(q, (0, -.20, 0), (.125, .455, .575), .02), box(q, (0, -.20, 0), (.575, .455, .125), .02)), np.minimum(box(q, (0, .30, 0), (.125, .137, .632), .02), box(q, (0, .30, 0), (.632, .137, .125), .02)))
        b = turn(p - v(0, .40, .10), rot('x', 14)); bow = np.full(len(p), 9, F)
        for e in (-1, 1):
            u = turn(b, rot('z', e * 20)) * v(e, 1, 1); t = np.arctan2(u[:, 1] * 1.55, u[:, 0] - .26); loop = np.sqrt((np.hypot(u[:, 0] - .26, u[:, 1] * 1.55) - .21) ** 2 + (np.maximum(np.abs(u[:, 2]) - .10 * (.45 + .55 * ease(u[:, 0], .0, .34)), 0)) ** 2) - .030 + .010 * np.sin(u[:, 2] * 40) * ease(u[:, 0], .05, .3); bow = np.minimum(bow, loop * .7)
            tail = path(b * v(e, 1, 1), [v(.03, -.02, .05), v(.17, -.10, .12), v(.30, -.12, .17), v(.40, -.24, .20)], [.045, .050, .055, .060]); bow = np.minimum(bow, np.maximum(tail, np.abs((b @ v(0, .6, .8)) - .06) - .09))
        knot = egg(b, (0, .0, .04), (.105, .095, .10)); return [body, lid, np.minimum(np.minimum(band, bow), knot)]
    def paint(s, p, k):
        q = turn(p - v(0, -.18, 0), s.M); blue = mix(tone(p, (74, 118, 160)), tone(p, (96, 146, 180)), ease(fbm(q, 2.6), .4, .65)); a, b = (q[:, 0] + q[:, 1]) * 5.4, (q[:, 0] - q[:, 1] + q[:, 2] * 2) * 5.4; dots = np.hypot((q[:, 0] + q[:, 2]) * 5 % 1 - .5, q[:, 1] * 5 % 1 - .5); blue = mix(blue, tone(p, (232, 216, 170)), (1 - ease(dots, .10, .15)) * (k == 0) * .8); red = mix(tone(p, (198, 72, 60)), tone(p, (150, 42, 42)), ease(noise(p, 6), .4, .75) * .7); return np.where((k == 2)[:, None], red, blue)


THINGS = {'meat': Meat, 'bread': Bread, 'wool': Wool, 'cloth': Cloth, 'ale': Ale, 'ore': Ore, 'tools': Tools, 'shovel': Shovel, 'axe': Axe, 'pick': Pick, 'flowers': Flowers, 'gift': Gift}


# ---------- ถ่ายภาพ ----------
def shoot(job):
    folder, name = job
    thing = THINGS[name](); n = SIZE; w = thing.span
    ys, xs = np.mgrid[0:n, 0:n].astype(F); o = np.stack([(xs + .5) / n * 2 - 1, 1 - (ys + .5) / n * 2, np.full_like(xs, 0)], -1).reshape(-1, 3) * w
    z = np.full(len(o), 1.5, F); alive = np.arange(len(o)); hit = np.zeros(len(o), bool)
    whole = lambda p: np.minimum.reduce(thing.parts(p))
    for step in range(110):
        p = o[alive].copy(); p[:, 2] = z[alive]; d = whole(p); done = d < .0016; hit[alive[done]] = True; z[alive] -= d * .82; alive = alive[~done & (z[alive] > -1.4)]
        if len(alive) == 0: break
    idx = np.nonzero(hit)[0]; p = o[idx].copy(); p[:, 2] = z[idx]; e = .0022
    grad = sum(np.array(s, F) * whole(p + np.array(s, F) * e)[:, None] for s in ((1, -1, -1), (-1, -1, 1), (-1, 1, -1), (1, 1, 1))); normal = grad / np.maximum(length(grad), 1e-6)[:, None]
    parts = np.stack(thing.parts(p), -1); kind = parts.argmin(-1); base = np.power(np.clip(thing.paint(p, kind), 0, 1), 1.0)
    shade = np.zeros(len(p), F)                                           # มุมอับแสง
    for k, h in enumerate((.03, .07, .13, .22)): shade += np.clip(h - whole(p + normal * h), 0, 1) * (2.6 / (1.6 ** k)) / .3 * .30
    shade = np.clip(1 - shade, .25, 1); sun = np.clip(normal @ LIGHT, 0, 1); dark = np.ones(len(p), F); t = np.full(len(p), .03, F)
    for _ in range(22): d = whole(p + normal * .012 + LIGHT * t[:, None]); dark = np.minimum(dark, np.clip(9 * d / t, 0, 1)); t += np.clip(d, .025, .16)
    sun = sun * (.30 + .70 * dark); sky = normal[:, 1] * .5 + .5; bounce = np.clip(-normal[:, 1], 0, 1)
    light = np.outer(sun, v(1.0, .95, .85)) * .92 + np.outer(sky * shade, v(.60, .66, .78)) * .62 + np.outer(bounce * shade, v(.84, .66, .48)) * .26 + v(.19, .175, .155)
    half = LIGHT + v(0, 0, 1); half /= np.linalg.norm(half); shine = np.clip(normal @ half, 0, 1); gloss = np.array([thing.gloss.get(k, .06) for k in range(parts.shape[1])], F)[kind]
    color = base * light + (np.power(shine, 38) * gloss * dark)[:, None] * v(1.0, .97, .9) * .8 + (np.power(np.clip(1 - normal[:, 2], 0, 1), 3) * .10 * sky)[:, None]
    def layer(values, fill=0.0): im = np.full((n * n, 3), fill, F); im[idx] = values; return im.reshape(n, n, 3)
    far = 5 - p[:, 2]; alpha = hit.reshape(n, n).astype(F)
    for kind_name, im in (('color', layer(np.clip(color, 0, 1))), ('normal', layer(normal * .5 + .5)), ('depth', layer(np.stack([(far * .5) % 1, np.clip(far / 60, 0, 1), np.ones_like(far)], -1)))):
        cv2.imwrite(f'{folder}/{name}_{kind_name}.png', (np.dstack([im[..., ::-1], alpha]) * 255).round().astype(np.uint8))
    return name


if __name__ == '__main__':
    os.makedirs(sys.argv[1], exist_ok=True); cv2.setNumThreads(1)
    names = sys.argv[2].split(',') if len(sys.argv) > 2 else list(THINGS)
    with ProcessPoolExecutor(min(4, os.cpu_count())) as pool:
        for done in pool.map(shoot, [(sys.argv[1], n) for n in names]): print(done, flush=True)
