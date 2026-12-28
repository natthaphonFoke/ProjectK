# --- h_harbour_house (2 x 2): บ้านริมท่าเรือยกฐานหินและระเบียงผ้าตาก (อัปเกรดจากของเดิม 6 บรรทัด — 4x4 หน่วย)
# จุดเด่น: ฐานหินกันคลื่นสูงมีประตูห้องเก็บของใต้ถุน ชั้นบนโครงไม้ยื่นหลังคาฟ้าหินชนวน (ROOF='4d6e82') บันไดหินขึ้นชานหน้าพร้อมราวไม้
# ระเบียงข้างตากผ้าหลากสี ถังปลา-ลังสินค้า โคมไฟท่าเรือ และปล่องไฟสูง (smoke_0)

ROOF = '4d6e82'
SHUTTER = 'b26244'

h = House('h_harbour_house')

# Tall stone seawall cellar base + overhanging half-timbered upper dwelling + steep harbour gable
B = h.stone_box(-1.32, 1.32, -.78, 1.32, 0, 1.04, 'stone', 5, 'sand')
W = h.timber_box(-1.40, 1.40, -.86, 1.40, 1.04, 2.62, .88, .44)
h.gable(-1.40, 1.40, -.86, 1.40, 2.62, 4.02, 'y', .26, .24, .07, 'roof', 'timber')

# Cellar storage hatch door under stairs + upper porch doorway with mini canopy & lantern!
h.door(B[0], 1.88, .66, .88, 'stone', False, True, 'plank')
h.door(W[0], .72, .68, 1.30, 'timber', False, True)
h.shed(W[0], .28, 1.18, 1.36, 1.66, .58, 'roof', True, 0)
h.lamp(W[0], 1.24, 1.18)

# Shuttered harbour windows & blooming flower boxes on all 4 sides!
h.window(W[0], 2.02, .56, .48, .60, True, True)
h.window(h.gables[0], 1.40, .34, .38, .50, True, True)
h.window(h.gables[1], 1.40, .34, .34, .46, False)
h.window(W[1], .62, .56, .44, .56, True, True)
h.window(W[1], 1.68, .56, .44, .56, True, True)
h.window(W[3], .62, .56, .44, .56, True, True)
h.window(W[3], 1.68, .56, .44, .56, True, True)
h.window(W[2], .88, .56, .44, .56, True, True)
h.window(W[2], 1.92, .56, .44, .56, False, True)
h.slit(B[1], 1.05, .42, .14, .38, 'stone')
h.slit(B[3], 1.05, .42, .14, .38, 'stone')

# Exterior stone staircase ascending to the raised porch landing with timber railing!
for i in range(6):
    h.block((-.58 + .20 * i, -1.16, 0), (.22, .54, 1.04 - .165 * i), 'stone', 0, 1.02 - .02 * i)
h.block((-.84, -1.16, 0), (.68, .56, 1.04), 'stone', 0, .98)
h.bar((-1.14, -1.42, 1.02), (-1.14, -1.42, 1.68), .036, 'timber', .90, 5)
h.bar((-.50, -1.42, 1.02), (-.50, -1.42, 1.68), .036, 'timber', .90, 5)
h.bar((.52, -1.42, .20), (.52, -1.42, .86), .036, 'timber', .90, 5)
h.bar((-1.14, -1.42, 1.62), (-.50, -1.42, 1.62), .030, 'timber', .92, 5)
h.bar((-.50, -1.42, 1.62), (.52, -1.42, .82), .030, 'timber', .92, 5)

# Colorful harbour laundry line hanging from timber brackets on the left wall!
h.bar((-1.38, -.68, 2.22), (-1.82, -.68, 2.22), .024, 'timber', .88, 4)
h.bar((-1.38, .66, 2.22), (-1.82, .66, 2.22), .024, 'timber', .88, 4)
h.bar((-1.64, -.70, 2.22), (-1.64, .68, 2.22), .012, 'iron', .80, 4)
h.cloth((-1.64, -.58, 2.20), (-1.64, -.16, 2.20), .56, 'cloth', .12, 1, (-1, 0, .2))
h.cloth((-1.64, -.08, 2.20), (-1.64, .26, 2.20), .48, 'plaster', .10, 1, (-1, 0, .2))
h.cloth((-1.64, .34, 2.20), (-1.64, .62, 2.20), .44, 'gold', .10, 1, (-1, 0, .2))

# Tall stone harbour chimney (smoke_0)
h.chimney(.86, .70, 2.75, 4.35, .40, 'stone')

# Harbour cargo props: fish barrels, crate, coiled rope & ivy
h.barrel(1.26, -1.26, .21, .48)
h.barrel(1.66, -1.04, .18, .42)
crate(h, 1.66, .52, 0, .42, .16)
h.ivy(B[0], 2.30, 1.04, .32, 4)
h.ivy(B[1], 1.55, 1.04, .85, 6)
h.shrub(-1.58, -1.32, .24, 12, 'gold')
h.shrub(1.58, 1.48, .24, 12, 'bloom')

h.done()
