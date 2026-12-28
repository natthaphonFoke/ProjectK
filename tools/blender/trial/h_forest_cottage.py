# --- h_forest_cottage (2 x 2): กระท่อมซุงชายป่าหลังคามอส (อัปเกรดจากของเดิม 4 บรรทัด — 4x4 หน่วย)
# จุดเด่น: ฐานหินเตี้ย ผนังซุงเข้าสลักอบอุ่น หลังคาจั่วมอสเขียวหม่นชายคาลึก (ROOF='6a7846') มีหน้าต่างจั่วหลังคา เพิงเก็บฟืนแน่นด้านข้าง
# ตอไม้ปักขวาน ม้านั่งไม้ซุง ถังน้ำฝน ปล่องหิน (smoke_0) ไม้เลื้อย และพุ่มดอกไม้ป่า

ROOF = '6a7846'
SHUTTER = 'a85c42'

h = House('h_forest_cottage')

# Raised stone foundation + warm interlocking log-cabin walls + deep mossy gable roof
h.stone_box(-1.38, 1.18, -.82, 1.16, 0, .36, 'stone', 6)
W = h.log_box(-1.34, 1.14, -.78, 1.12, .34, 1.92)
h.gable(-1.34, 1.14, -.78, 1.12, 1.92, 3.38, 'x', .32, .28, .09, 'roof', 'plank')
h.dormer(-.32, -.62, .24, 2.36, .62, .54)

# Heavy plank door with covered timber canopy & stepped stone threshold
h.door(W[0], 1.48, .72, 1.36, 'timber', False, True)
h.shed(W[0], 1.02, 1.96, 1.48, 1.82, .66, 'roof', True, 0)
h.block((.14, -1.04, 0), (1.06, .44, .18), 'stone', 0, .96)
h.block((.14, -.94, .18), (.92, .28, .16), 'stone', 0, 1.02)

# Cozy windows with rustic terracotta shutters & flower boxes
h.window(W[0], .54, .56, .44, .52, True, True)
h.window(W[0], 2.16, .56, .34, .46, False, True)
h.window(W[3], .95, .56, .44, .52, True, True)
h.window(W[2], .95, .56, .44, .52, True, True)
h.window(W[2], 1.85, .56, .38, .48, False)
h.window(h.gables[0], .95, .32, .30, .40, False)
h.window(h.gables[1], .95, .32, .30, .40, False)

# Side firewood lean-to packed full of neat log stacks!
h.shed(W[1], .12, 1.78, 1.12, 1.52, .72, 'roof', True, 0)
h.logs(1.52, .16, 0, 1.18, 3, .105, 'y')
h.logs(1.52, .16, .48, 1.10, 2, .095, 'y')

# Warm woodland stone chimney (smoke_0)
h.chimney(.68, .66, 1.65, 3.78, .44, 'stone')

# Chopping stump with embedded iron axe, rustic log bench, rain barrel & wild shrubs!
h.limb([(-.98, -1.38, 0), (-.98, -1.38, .34)], [.22, .19], 'plank', 9, .86)
disc(h, -.98, -1.38, .344, .19, 'gold', .92, 9)
h.bar((-.96, -1.38, .34), (-.70, -1.46, .76), .022, 'plank', .92, 4)
h.quad([Vector((-1.06, -1.36, .32)), Vector((-.88, -1.38, .34)), Vector((-.90, -1.38, .50)), Vector((-1.04, -1.36, .48))], 'iron', 1.10, Vector((0, -1, 0)))

# Rustic split-log seat beside front step + rain barrel
h.limb([(-.38, -1.52, .22), (.16, -1.52, .22)], [.14, .13], 'timber', 8, .90)
h.barrel(-1.62, .25, .20, .46)

# Climbing ivy & woodland wildflowers
h.ivy(W[0], .22, 1.70, .32, 4)
h.ivy(W[2], 1.45, 1.68, .85, 7)
h.ivy(W[3], 1.40, 1.65, .45, 5)
h.shrub(-1.64, -.92, .28, 14, 'bloom')
h.shrub(-1.62, .98, .24, 12, 'gold')
h.shrub(1.56, -1.26, .24, 12, 'gold')

h.done()
