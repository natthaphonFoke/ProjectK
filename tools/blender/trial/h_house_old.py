# --- h_house_old (2 x 2): บ้านปูนเก่าทรงตัวแอลคลุมเถาไอวี่และสวนลานเล็ก (อัปเกรดจากของเดิม 8 บรรทัด — 4x4 หน่วย)
# จุดเด่น: บ้านปูนครีมอบอุ่นผังตัวแอล (L-shape) หลังคาจั่วตัดกันสีเกาลัดดินเผา (ROOF='7e5848') มีหน้าต่างจั่วหลังคาและซุ้มประตูไม้
# ลานสวนปูแผ่นหินตรงมุมเว้า มีม้านั่งไม้ โอ่งหินดอกไม้ รั้วไม้เตี้ย เถาไอวี่เลื้อยฉ่ำ และปล่องไฟหิน (smoke_0)

ROOF = '7e5848'
SHUTTER = '687a56'

h = House('h_house_old')

# Left lower plaster wing + Right taller plaster & sand-quoin wing forming charming L-shape!
A = h.sides(-1.62, .42, -.32, 1.38, 0)
for w in A:
    h.sheet(w, 1.84, 'plaster', (.74, 1.00))
    h.stones(w, .52, 'stone', 5)
    h.corners(w, 1.82, 'sand')

C = h.sides(.08, 1.54, -1.08, 1.14, 0)
for w in C:
    h.sheet(w, 2.24, 'plaster', (.74, 1.02))
    h.stones(w, .56, 'stone', 5)
    h.corners(w, 2.20, 'sand')

h.gable(-1.62, .42, -.32, 1.38, 1.84, 3.06, 'x', .26, .22, .08, 'roof', 'timber')
h.gable(.08, 1.54, -1.08, 1.14, 2.24, 3.62, 'y', .24, .24, .06, 'roof', 'timber')
h.dormer(-.78, -.10, .58, 2.24, .60, .52)

# Cozy recessed arched door tucked into the inner L-corner with timber awning canopy & lantern!
h.door(A[0], 1.16, .72, 1.36, 'sand', True, True)
h.shed(A[0], .72, 1.56, 1.44, 1.76, .58, 'roof', True, 0)
h.lamp(A[0], .62, 1.24)

# Shuttered flower-box windows on all facades!
h.window(A[0], .42, .62, .42, .54, True, True)
h.window(C[0], .73, .66, .46, .60, True, True)
h.window(h.gables[2], .73, .34, .36, .46, True, True)
h.window(h.gables[3], .73, .34, .32, .42, False)
h.window(C[1], .62, .68, .42, .58, True, True)
h.window(C[1], 1.62, .68, .42, .58, True, True)
h.window(A[3], .86, .62, .42, .54, True, True)
h.window(A[2], .88, .62, .42, .54, True, True)
h.window(A[2], 1.66, .62, .38, .50, False)

# Warm stone chimney (smoke_0)
h.chimney(-1.18, .86, 2.05, 3.62, .40, 'stone')

# Lush cascading ivy draping across the warm cream plaster walls!
h.ivy(C[0], .18, 2.28, .22, 5)
h.ivy(C[0], 1.32, 1.82, .18, 4)
h.ivy(A[3], 1.22, 1.92, .55, 6)
h.ivy(C[1], 2.02, 2.15, .30, 5)
h.ivy(A[2], .95, 1.88, .75, 7)

# Tucked-in cobblestone garden courtyard: flagstone path, wooden bench, flower urn & picket fence!
h.block((-.46, -.74, 0), (.78, .54, .05), 'stone', 0, .96)
h.block((-.62, -1.24, 0), (.42, .30, .05), 'stone', .12, .98)
# Garden wooden bench under the left wing window
h.block((-1.18, -.70, .28), (.72, .24, .05), 'plank', 0, .95)
for sx in (-1.44, -.92):
    h.block((sx, -.70, 0), (.09, .20, .28), 'timber', 0, .86)
# Carved terracotta flower urn in the garden corner
h.limb([(-.10, -1.28, 0), (-.10, -1.28, .18), (-.10, -1.28, .34)], [.12, .18, .15], 'sand', 10, 1.00)
h.solid((-.10, -1.28, .42), (.16, .16, .14), 'leaf', lambda d: .72 + .26 * d.z, ICO1)
for ox, oy, col in ((-.06, -.05, 'bloom'), (.07, .04, 'gold'), (0, -.07, 'plaster')):
    h.solid((-.10 + ox, -1.28 + oy, .52), .05, col, lambda d: 1.05)

h.fence([(-1.86, -1.52), (-.32, -1.56)], .48)
h.shrub(-1.58, -.82, .28, 16, 'bloom')
h.shrub(-.22, -1.36, .22, 12, 'gold')
h.shrub(1.56, 1.34, .26, 12, 'bloom')

h.done()
