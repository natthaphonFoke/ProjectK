"""แผนที่มองจากบนของลานแปลง ใช้เลือกและตรวจจุดยืนใน sim/yards.gd (T169)
model-python tools/blender/yard_map.py <ไฟล์.glb> <จำนวนช่อง> <โฟลเดอร์ภาพ> [<ชนิดใน yards.gd เช่น LUMBER_CAMP> <เลเวลเริ่มจาก 0>]
ดำคือของที่สูงระดับตัวคน เทาคือของเหนือหัว เขียวคือเส้นเดินจากประตูไปจุดยืน บอกระยะห่างของเส้นกับของที่ใกล้สุด (เมตร) ควรเกิน 0.2"""
import pathlib
import re
import sys

import bpy
import numpy as np
from PIL import Image, ImageDraw

STEP = 0.05
LOW, HIGH = 0.22, 1.25
SIDES = {"SOUTH": (0, 1), "NORTH": (0, -1), "EAST": (1, 0), "WEST": (-1, 0)}

model, size, out = sys.argv[1], int(sys.argv[2]), pathlib.Path(sys.argv[3])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(pathlib.Path(model).resolve()))
wide = size * 2.0
half = wide / 2 + 0.5
count = int(2 * half / STEP)
solid = np.zeros((count, count), bool)
tall = np.zeros((count, count), bool)
dice = np.random.default_rng(1)
for thing in bpy.data.objects:
    if thing.type != "MESH":
        continue
    mesh = thing.data
    mesh.calc_loop_triangles()
    points = np.empty(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get("co", points)
    turn = np.array(thing.matrix_world)
    points = points.reshape(-1, 3) @ turn[:3, :3].T + turn[:3, 3]
    faces = np.empty(len(mesh.loop_triangles) * 3, int)
    mesh.loop_triangles.foreach_get("vertices", faces)
    a, b, c = (points[faces.reshape(-1, 3)[:, i]] for i in range(3))
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1) / 2
    pick = np.repeat(np.arange(len(area)), np.minimum((area / 0.0015).astype(int) + 3, 20000))
    mix = dice.random((len(pick), 2))
    over = mix.sum(1) > 1
    mix[over] = 1 - mix[over]
    dots = a[pick] + (b - a)[pick] * mix[:, :1] + (c - a)[pick] * mix[:, 1:]
    x = ((dots[:, 0] + half) / STEP).astype(int)
    y = ((-dots[:, 1] + half) / STEP).astype(int)
    fits = (x >= 0) & (x < count) & (y >= 0) & (y < count)
    high = dots[:, 2]
    body = fits & (high > LOW) & (high < HIGH)
    solid[y[body], x[body]] = True
    above = fits & (high >= HIGH)
    tall[y[above], x[above]] = True

paper = np.full((count, count, 3), (214, 190, 150), np.uint8)
paper[tall] = (200, 205, 215)
paper[solid] = (70, 60, 60)
zoom = 5
picture = Image.fromarray(paper).resize((count * zoom, count * zoom), 0)
pen = ImageDraw.Draw(picture)


def on(value):
    return (value + half) / STEP * zoom


for i in range(size + 1):
    line = on(-wide / 2 + 2 * i)
    pen.line([(line, 0), (line, count * zoom)], fill=(230, 80, 80))
    pen.line([(0, line), (count * zoom, line)], fill=(230, 80, 80))

if len(sys.argv) > 5:
    text = (pathlib.Path(__file__).parents[2] / "sim/yards.gd").read_text(encoding="utf-8")
    block = text.split("BuildingTypes.%s: [" % sys.argv[4])[1].split("\n\t],")[0]
    level = block.split("\n\t\t[\n")[int(sys.argv[5]) + 1]
    row = r"\[Vector2\((-?[\d.]+), (-?[\d.]+)\), Vector2\((-?[\d.]+), (-?[\d.]+)\), Work\.(\w+), (\w+)\]"
    where = np.argwhere(solid)[:, ::-1] * STEP - half
    for sx, sy, lx, ly, work, side in re.findall(row, level):
        stand = np.array([float(sx), float(sy)])
        gate = np.array(SIDES[side]) * (size - 1.0)
        way = gate + (stand - gate) * np.linspace(0, 1, 60)[:, None]
        gaps = np.linalg.norm(where[None] - way[:, None], axis=2).min(1)
        print("SPOT %-5s %6s %6s  ยืนห่าง %.2f  ทางห่าง %.2f ที่ %s" % (work, sx, sy, gaps[-1], gaps.min(), np.round(way[gaps.argmin()], 2)))
        pen.line([tuple(on(v) for v in gate), tuple(on(v) for v in stand)], fill=(20, 140, 60), width=5)
        pen.line([tuple(on(v) for v in stand), (on(float(lx)), on(float(ly)))], fill=(30, 90, 220), width=4)
        pen.ellipse([on(stand[0]) - 25, on(stand[1]) - 25, on(stand[0]) + 25, on(stand[1]) + 25], outline=(20, 140, 60), width=5)
out.mkdir(parents=True, exist_ok=True)
picture.resize((900, 900)).save(out / (pathlib.Path(model).stem + "_map.png"))
