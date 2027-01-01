"""ตัวอย่างแปลง 3x3 ช่อง: ลานช่างปั้นหม้อ (แบบฝึกของสกิล painted-plot ไม่ได้อยู่ในเกม)
คัดลอกไฟล์นี้ไป tools/blender/trial/plot_<ชื่อ>.py แล้วเปลี่ยนทุกอย่างให้เป็นของแปลงใหม่ อย่าเหลือเตาเผาไว้
รันจากโฟลเดอร์โปรเจค: python tools/blender/trial/plot_<ชื่อ>.py assets/incoming/plots/<ชื่อ>.glb

อ่านจากภาพ (เขียนก่อนปั้นทุกครั้ง)
ก้อนใหญ่ 3 ก้อน: โรงช่างจั่วหันหน้าซ้ายหลัง / เตาเผาทรงโดมขวาหลัง / ลานโล่งกลางถึงประตู
จุดเด่นจากไกล: หลังคากระเบื้องดินเผาสีส้มหม่น กับเตาโดมหิน
ของเล่าเรื่อง: ชั้นวางหม้อ แป้นหมุน กองฟืน รถเข็น

ผัง มองจากบน (+y หลัง, -y หน้าและประตู, แปลง 3x3 คือ -3 ถึง 3)
    โรงช่าง (-1.3, 1.2)     เตา (1.5, 1.5)
    แป้นหมุน (-1.3,-.6)     ฟืน (2.3, -.2)
    รถเข็น (-1.9,-1.9)  ทางเข้า (0,-3)  หม้อ (1.8,-1.9)"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from works_level2 import *

CELLS = 3
EDGE = CELLS - .36     # แนวรั้ว ต้องอยู่ในแปลง


def workshop():
    """โรงช่าง ผนังล่างก่อหิน บนโครงไม้ เพิงเปิดด้านขวา"""
    s = Work('workshop', 1.00, .86, 1.50, 2.36, 'slate')     # a ครึ่งยาวตามสัน, b ครึ่งลึก, ชายคา, สัน, วัสดุมุง
    h = s.h
    W = h.sides(-s.a, s.a, -s.b, s.b, 0)                     # ผนังก่อนหมุน: 0 หน้า 1 ขวา 2 หลัง 3 ซ้าย
    for k, w in enumerate(W):
        masonry(h, w, s.eave if k == 3 else .52, .15)        # ด้านประตูก่อหินเต็มผนัง คานชั้นบนจึงไม่พาดทับประตู
    U = s.half_timber(.52, (0, 1, 2))
    s.top()
    s.arch(W[3], s.b, .56, .96)                              # หมุน 90 องศาแล้ว ผนัง 3 กลายเป็นด้านหน้า
    for w, u in ((U[1], s.b + .05), (U[2], 1.35)):
        pane(h, Side(w.at(0, 0, .03).to_2d(), w.d.to_2d(), w.L, w.z), u, .30, .32, .34)
    s.lean(0, .12, .88, .56, 'slate', True, 1.30, 1.00)      # เพิงด้านยาว
    s.stack(2, .30, .06)                                     # ปล่องไฟ ได้จุด smoke เอง
    s.finish(-1.30, 1.20, 90)


def kiln(x, y):
    """ของที่ชุดเครื่องมือไม่มี ปั้นเองจากก้อนง่ายๆ: เตาโดมเรียงหินเป็นวง ช่องไฟด้านหน้า"""
    h, R = House('kiln'), dabs.R
    rings = [(.62, 0), (.66, .22), (.62, .46), (.50, .70), (.32, .90), (.17, 1.04), (.16, 1.24)]
    for (r0, z0), (r1, z1) in zip(rings, rings[1:]):
        n = max(6, round(TAU * r0 / .24))
        for i in range(n):
            a, b = TAU * (i + .5 * (round(z0 * 9) % 2)) / n, TAU * (i + 1 + .5 * (round(z0 * 9) % 2)) / n
            g = .012 / r0
            q = [Vector((r * math.cos(t), r * math.sin(t), z)) for r, t, z in ((r0, a + g, z0 + .006), (r0, b - g, z0 + .006), (r1, b - g, z1 - .006), (r1, a + g, z1 - .006))]
            m = (a + b) / 2
            out = Vector((math.cos(m), math.sin(m), .35)).normalized()
            l = R.uniform(.80, 1.02)
            h.face([p + out * .03 for p in q], 'stone', [l * .86, l * .86, l, l], out)
            for j in range(4):
                p, p2 = q[j], q[(j + 1) % 4]
                h.face([p, p2, p2 + out * .03, p + out * .03], 'stone', l * .6, ((p + p2) / 2 - sum(q, Vector()) / 4).normalized())
        h.limb([(0, 0, z0), (0, 0, z1)], [r0 - .01, r1 - .01], 'stone', 20, .46)
    f = Side((-.24, -.70), (1, 0), .48, 0)                   # ช่องไฟ
    h.slab(f, -.10, .58, 0, .10, -.10, .06, 'stone', 1.0)
    h.face([f.at(.02, .10, .03), f.at(.46, .10, .03), f.at(.40, .42, .03), f.at(.24, .50, .03), f.at(.08, .42, .03)], 'door', .22, f.n, .5)
    for u in (-.06, .44):
        h.slab(f, u, u + .10, .10, .44, -.12, .07, 'stone', .94)
    h.slab(f, -.08, .56, .44, .56, -.16, .07, 'stone', 1.04)
    h.block((0, 0, -.40), (1.0, 1.0, .40), 'stone', 0, .8)   # ฐานจมดิน บนเนินจะไม่ลอย
    put(h, x, y)
    spot = bpy.data.objects.new('smoke', None)               # ควันจากปากเตา
    spot.location = (x, y, 1.34)
    bpy.context.scene.collection.objects.link(spot)


def wheel_stand(x, y, turn):
    """แป้นหมุนปั้นหม้อ"""
    h = House('potter_wheel')
    for a in range(3):
        t = TAU * a / 3
        h.bar((.24 * math.cos(t), .24 * math.sin(t), -.10), (.12 * math.cos(t), .12 * math.sin(t), .40), .030, 'timber', .88, 6)
    h.limb([(0, 0, .38), (0, 0, .44)], [.24, .24], 'plank', 16, .98)
    disc(h, 0, 0, .441, .24, 'plank', 1.02, 16)              # limb ไม่มีฝาปิดหัวท้าย ต้องปิดเอง
    h.limb([(0, 0, .10), (0, 0, .15)], [.20, .20], 'plank', 14, .84)
    disc(h, 0, 0, .151, .20, 'plank', .84, 14)
    h.bar((0, 0, .02), (0, 0, .40), .024, 'iron', .8, 6)
    pots(h, [(0, 0, .44, .10, .20)])
    h.block((.46, 0, -.06), (.24, .20, .34), 'timber', .2, .9)
    put(h, x, y, turn)


def pots(h, spots):
    for x, y, z, r, t in spots:
        h.limb([(x, y, z), (x, y, z + t * .45), (x, y, z + t * .82), (x, y, z + t)], [r * .62, r, r * .58, r * .72], 'roof', 12, dabs.R.uniform(.86, 1.06))


def pot_rack(x, y, turn):
    """ชั้นวางหม้อสองชั้น"""
    h = House('pot_rack')
    for u in (-.46, .46):
        for v in (-.13, .13):
            h.bar((u, v, -.12), (u, v, .78), .026, 'timber', .88, 6)
    for z in (.16, .54):
        h.block((0, 0, z), (1.02, .34, .04), 'plank', 0, .92)
        pots(h, [(-.36 + .24 * i, dabs.R.uniform(-.03, .03), z + .04, dabs.R.uniform(.075, .105), dabs.R.uniform(.16, .24)) for i in range(4)])
    put(h, x, y, turn)


def plot():
    dabs.start(31)                                           # เลขสุ่ม เปลี่ยนแล้วรายละเอียดเปลี่ยน รูปทรงเท่าเดิม
    homestead.FOOT = 0
    workshop()
    kiln(1.50, 1.45)
    wheel_stand(-1.20, -.75, 20)
    pot_rack(1.90, -1.75, 90)
    firewood(2.20, .02, 84)
    handcart(-1.95, -1.90, 24)
    bush('bush_a', -2.45, -.35, .17)
    litter([(.55, .70, .6, 10)])
    paving([(0, -1.20, .95, 20), (.55, .35, .55, 8)])
    f = EDGE
    fence('fence_left', [(-.85, -f), (-f, -f), (-f, .10)])   # เว้นหน้าประตูกว้าง 1.7
    fence('fence_right', [(.85, -f), (f, -f), (f, f), (.60, f)])


if __name__ == '__main__':
    plot()
    target = os.path.abspath(sys.argv[1])
    os.makedirs(os.path.dirname(target), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=target, export_materials='NONE')
