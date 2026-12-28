# --- h_stone_cottage (2 x 2): บ้านหินชนบทสไตล์นิทาน (อัปเกรดจากของเดิม 4 บรรทัด — 4x4 หน่วย)
# จุดเด่น: ผนังหินก่อครีมอบอุ่นพร้อมขอบมุมหิน ซุ้มชานหน้าประตูหลังคากระเบื้องดินเผา (ROOF='a25946') หน้าต่างหลังคาจั่ว (dormer)
# ปล่องไฟหินใหญ่ (smoke_0) ม้านั่งหน้าบ้าน รั้วไม้เตี้ย+สวนดอกไม้ ถังน้ำฝน ไม้เลื้อย และทางเดินแผ่นหิน

ROOF = 'a25946'
SHUTTER = '58765c'

h = House('h_stone_cottage')

# Main stone cottage body + warm timber eaves + steep storybook tiled gable roof
W = h.stone_box(-1.55, 1.45, -.88, 1.25, 0, 1.72, 'stone', 5, 'sand')
h.gable(-1.55, 1.45, -.88, 1.25, 1.72, 3.22, 'x', .28, .24, .08, 'roof', 'timber')
h.dormer(-.58, -.68, .28, 2.16, .66, .58)

# Front arched doorway under cozy timber-framed covered porch + stone doorstep!
h.door(W[0], 1.75, .74, 1.38, 'sand', True, True)
h.block((.20, -1.10, 0), (1.16, .54, .12), 'stone', 0, .98)
h.shed(W[0], 1.12, 2.38, 1.56, 1.94, .78, 'roof', True, 0)
h.lamp(W[0], 1.16, 1.36)

# Shuttered windows with blooming flower boxes on all 4 elevations!
h.window(W[0], .68, .66, .48, .60, True, True)
h.window(W[0], 2.60, .66, .38, .54, False, True)
h.window(W[1], 1.06, .66, .46, .58, True, True)
h.window(W[3], 1.06, .66, .46, .58, True, True)
h.window(W[2], .95, .66, .46, .58, True, True)
h.window(W[2], 2.10, .66, .42, .54, False, True)
h.window(h.gables[0], 1.06, .34, .32, .44, False, True)
h.window(h.gables[1], 1.06, .34, .32, .44, False, True)

# Tapered stone hearth chimney with chimney pot (smoke_0)
h.chimney(-1.08, .58, 1.40, 3.68, .44, 'stone')

# Lush ivy & lived-in cottage garden storytelling props!
h.ivy(W[1], 1.50, 1.85, .55, 6)
h.ivy(W[0], .14, 1.65, .20, 3)
h.ivy(W[2], 2.35, 1.75, .55, 6)
# Cozy wooden front bench under the left window
h.block((-.88, -1.24, .28), (.76, .26, .05), 'plank', 0, .96)
for sx in (-1.16, -.60):
    h.block((sx, -1.24, 0), (.10, .22, .28), 'timber', 0, .88)
# Rain barrel, split firewood stack & low garden picket fence
h.barrel(1.68, -.78, .21, .48)
h.logs(1.64, .36, 0, .72, 2, .085, 'y')
h.fence([(-1.88, -1.78), (-.52, -1.80)], .48)
h.fence([(1.05, -1.80), (1.88, -1.78)], .48)
# Cobblestone garden stepping stones leading out from the front porch
for sy, sx in ((-1.52, .16), (-1.78, .26)):
    h.block((sx, sy, 0), (.46, .28, .05), 'stone', .08, .96)
h.shrub(-1.52, -1.32, .28, 14, 'bloom')
h.shrub(-.55, -1.48, .20, 10, 'gold')
h.shrub(1.56, 1.38, .26, 12, 'bloom')

h.done()
