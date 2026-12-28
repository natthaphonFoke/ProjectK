# --- h_weaver (2 x 2): โรงทอผ้าและโรงย้อมสีไหมหลากสี (อัปเกรด — 4x4 หน่วย)
# จุดเด่น: เรือนช่างทอโครงไม้ปูนครีมหลังคาสีม่วงพลัมหม่น (ROOF='784e68') มีเพิงไม้ข้างบ้านตั้งกี่ทอผ้าทอลายหลากสี
# ราวตากผ้าไหมสีสด 4 ผืน (แดง, ทอง, เทอร์ควอยซ์, ชมพู) หน้าร้าน ถังย้อมผ้าสีสด 3 ใบ ป้ายแขวนม้วนด้าย และม้วนผ้ากองข้างเพิง
# สัดส่วน: อยู่ใน -2.02..+2.02 (ที่ดิน 2x2 ±2.15), สูง ~4.25 (< 9.0), สามเหลี่ยม <= 9,000

ROOF = '784e68'
SHUTTER = '4a7c78'

h = House('h_weaver')

# =============================================================================
# 1. COZY HALF-TIMBERED WEAVER'S COTTAGE & COVERED LOOM SHED
# =============================================================================
B = h.stone_box(-1.76, .34, -.32, 1.44, 0, .50, 'stone', 6)
W = h.timber_box(-1.78, .36, -.34, 1.46, .50, 2.16, .74, .40)
h.gable(-1.78, .36, -.34, 1.46, 2.16, 3.68, 'y', .28, .26, .08, 'roof', 'timber')

# Doorway with stone steps, lantern, shuttered flower-box windows & hanging yarn-spool sign!
h.door(W[0], .60, .70, 1.34, 'timber', False, True)
h.block((-1.18, -.58, 0), (.92, .48, .24), 'stone', 0, .96)
h.block((-1.18, -.50, .24), (.78, .28, .22), 'stone', 0, 1.02)
h.lamp(W[0], 1.12, 1.18)
h.window(W[0], 1.56, .52, .44, .58, True, True)
h.window(h.gables[0], 1.07, .36, .38, .48, True, True)
h.window(h.gables[1], 1.07, .36, .34, .44, False)
h.window(W[3], .58, .52, .40, .54, True, True)
h.window(W[3], 1.24, .52, .40, .54, False, True)
h.window(W[2], 1.07, .52, .44, .56, True, True)
h.chimney(-1.26, .98, 2.35, 4.12, .38, 'stone')

# Hanging weaver's yarn-spool shop sign projecting from front-right corner!
h.bar((.26, -.34, 1.94), (.26, -.86, 1.94), .018, 'iron', .82, 4)
h.bar((.26, -.34, 1.72), (.26, -.70, 1.94), .014, 'iron', .82, 4)
h.block((.26, -.72, 1.54), (.05, .32, .30), 'plank', 0, .92)
h.solid((.26, -.72, 1.69), (.06, .11, .11), 'bloom', lambda d: 1.06 + .20 * d.z)

# Open-sided timber loom lean-to extending to the right (+X)
h.shed(W[1], .08, 1.66, 1.22, 1.76, 1.46, 'roof', True, 0)

# =============================================================================
# 2. DETAILED WOODEN HANDLOOM WITH VIBRANT STRIPED TAPESTRY
# =============================================================================
for y in (.02, 1.02):
    h.bar((.64, y, 0), (.64, y, 1.26), .048, 'timber', .88, 5)
    h.bar((1.42, y, 0), (1.42, y, .76), .044, 'timber', .88, 5)
    h.bar((.64, y, .54), (1.42, y, .54), .032, 'timber', .86, 4)
h.bar((.64, -.02, 1.18), (.64, 1.06, 1.18), .054, 'timber', .92, 6)
h.bar((1.42, -.02, .74), (1.42, 1.06, .74), .054, 'timber', .92, 6)
# Stretched loom warp & colorful woven tapestry bands!
h.quad([Vector((.64, .10, 1.20)), Vector((1.42, .10, .78)),
        Vector((1.42, .94, .78)), Vector((.64, .94, 1.20))], 'plaster', 1.04, Vector((.5, 0, 1)))
for i, col in enumerate(('cloth', 'gold', 'shutter', 'cloth', 'bloom')):
    a, b = .28 + .14 * i, .28 + .14 * i + .095
    p = lambda t, y: Vector((.64 + .78 * t, y, 1.21 - .42 * t))
    h.quad([p(a, .10), p(b, .10), p(b, .94), p(a, .94)], col, 1.08, Vector((.5, 0, 1)))

# =============================================================================
# 3. DRYING RACK OF COLORFUL DYED SILKS, 3 DYE VATS & STACKED FABRIC BOLTS
# =============================================================================
# Front wooden drying rack draped with 4 vibrant freshly-dyed cloth banners!
for sx in (-.52, 1.78):
    h.bar((sx, -1.42, 0), (sx, -1.42, 1.60), .046, 'timber', .88, 5)
h.bar((-.56, -1.42, 1.54), (1.82, -1.42, 1.54), .024, 'timber', .90, 4)
for sx, ln, col in ((-.42, .96, 'cloth'), (.14, .82, 'gold'), (.68, 1.02, 'shutter'), (1.24, .84, 'bloom')):
    h.cloth((sx, -1.44, 1.52), (sx + .46, -1.44, 1.52), ln, col, .06)

# 3 Iron-hooped wooden dye vats filled with vivid crimson, teal & golden dye!
for vx, vy, col in ((-1.64, -1.16, 'cloth'), (-1.18, -1.48, 'shutter'), (1.72, -.76, 'gold')):
    h.limb([(vx, vy, 0), (vx, vy, .22), (vx, vy, .44)], [.25, .28, .25], 'timber', 10, .94)
    disc(h, vx, vy, .42, .23, col, 1.08, 10)
    for zv in (.10, .34):
        h.limb([(vx, vy, zv - .02), (vx, vy, zv + .02)], [.285, .285], 'iron', 10, .80)

# Stacked rolled colorful merchant fabric bolts beside the weaving shed!
for bx, by, bz, col in ((1.02, 1.32, .12, 'plaster'), (1.36, 1.34, .12, 'cloth'), (1.68, 1.28, .12, 'gold'),
                        (1.18, 1.32, .28, 'shutter'), (1.52, 1.30, .28, 'bloom')):
    h.limb([(bx, by - .16, bz), (bx, by + .16, bz)], [.085, .085], col, 8, 1.06)

h.ivy(W[3], 1.42, 1.78, .42, 5)
h.ivy(W[2], .62, 1.85, .62, 6)
h.shrub(-1.78, -.74, .22, 10, 'bloom')

h.done()
