# --- h_hunter (2 x 2): กระท่อมนายพรานและลานตากหนังสัตว์ (อัปเกรด — 4x4 หน่วย)
# จุดเด่น: กระท่อมซุงหลังคาชันมอสป่า (ROOF='6a7644') ชายคายื่นคลุมประตู มีเขากวางติดหน้าจั่ว ปล่องไฟหิน (smoke_0)
# ราวตากหนังสัตว์ 2 ผืน เป้ายิงธนูปักลูกศร คันธนู+ซองลูกศรข้างประตู กองไฟแคมป์สว่างกลางวันพร้อมหม้อต้ม ฟืน และพุ่มไม้ป่า
# สัดส่วน: อยู่ใน -2.02..+2.02 (ที่ดิน 2x2 ±2.15), สูง ~4.0 (< 9.0), สามเหลี่ยม <= 9,000

ROOF = '6a7644'
SHUTTER = 'a65842'

h = House('h_hunter')

# =============================================================================
# 1. STEEP WOODLAND LOG HUNTER'S LODGE WITH STAG ANTLER TROPHY (กระท่อมซุง+เขากวาง)
# =============================================================================
h.stone_box(-1.46, .74, -.60, 1.38, 0, .38, 'stone', 6)
W = h.log_box(-1.42, .70, -.56, 1.34, .36, 1.52)
h.gable(-1.42, .70, -.56, 1.34, 1.52, 3.52, 'y', .44, .36, .06, 'roof', 'plank')

# Front doorway with stone steps, lantern & windows on all 4 elevations
h.door(W[0], 1.06, .70, 1.26, 'timber', False, True)
h.block((-.36, -.82, 0), (1.02, .46, .20), 'stone', 0, .96)
h.block((-.36, -.72, .20), (.86, .28, .16), 'stone', 0, 1.02)
h.lamp(W[0], 1.56, 1.04)
h.window(W[0], .40, .44, .34, .44, False, True)
h.window(W[0], 1.74, .44, .34, .44, False)
g = h.gables[0]
h.window(g, 1.06, .38, .38, .46, True, True)
h.window(h.gables[1], 1.06, .38, .32, .40, False)
h.window(W[1], .95, .42, .38, .46, True, True)
h.window(W[3], .95, .42, .38, .46, True, True)

# Sculpted Stag Skull & Branching Ivory Antlers Trophy mounted on the front gable!
p = g.at(1.06, 1.24, .07)
h.solid(p, (.085, .06, .11), 'plaster', lambda d: 1.02 + .18 * d.z)
for sd in (-1, 1):
    h.bar(p + Vector((sd * .03, -.02, .06)), p + Vector((sd * .24, -.06, .26)), .018, 'plaster', 1.06, 4)
    h.bar(p + Vector((sd * .24, -.06, .26)), p + Vector((sd * .22, -.07, .48)), .013, 'plaster', 1.08, 4)
    h.bar(p + Vector((sd * .14, -.04, .17)), p + Vector((sd * .09, -.07, .35)), .012, 'plaster', 1.06, 4)

# Warm stone chimney (smoke_0)
h.chimney(.28, .78, 2.15, 3.92, .38, 'stone')

# =============================================================================
# 2. HIDE TANNING RACK, ARCHERY TARGET, HUNTER'S CAMPFIRE & GEAR
# =============================================================================
# Timber hide-drying frame with 2 stretched leather pelts!
for sx in (1.02, 1.88):
    h.bar((sx, -.78, 0), (sx, -.78, 1.38), .045, 'timber', .88, 5)
h.bar((.92, -.78, 1.32), (1.98, -.78, 1.32), .036, 'timber', .90, 5)
h.cloth((1.08, -.80, 1.28), (1.44, -.80, 1.28), .70, 'sand', .12)
h.cloth((1.50, -.80, 1.28), (1.82, -.80, 1.28), .58, 'timber', .14)

# Archery practice bullseye target with 2 feathered arrows stuck in the center!
TC = Vector((1.44, .76, .70))
h.limb([(TC.x, TC.y + .08, TC.z), (TC.x, TC.y - .08, TC.z)], [.38, .38], 'hay', 12, .92)
for i, (r, col) in enumerate(((.35, 'plaster'), (.25, 'cloth'), (.15, 'plaster'), (.07, 'gold'))):
    h.face([TC + Vector((r * math.cos(TAU * k / 12), -.086 - .006 * i, r * math.sin(TAU * k / 12))) for k in range(12)],
           col, 1.04, Vector((0, -1, .18)))
for sd in (-1, 1):
    h.bar((TC.x + sd * .28, TC.y + .18, 0), (TC.x + sd * .08, TC.y + .06, 1.18), .034, 'timber', .88, 5)
h.bar((TC.x + .06, TC.y - .38, TC.z + .08), (TC.x + .02, TC.y - .08, TC.z + .02), .012, 'plank', .96, 4)
h.dab((TC.x + .065, TC.y - .39, TC.z + .085), Z, .058, .042, 'cloth', 1.12)

# Cozy Hunter's Campfire Ring with bright daylight flames & cooking tripod!
FX, FY = -.92, -1.48
for k in range(8):
    a = TAU * k / 8
    h.solid((FX + .24 * math.cos(a), FY + .24 * math.sin(a), .05), (.085, .075, .06), 'stone', lambda d: .86 + .20 * d.z)
h.solid((FX, FY, .14), (.12, .12, .16), 'gold', lambda d: 1.48)
h.solid((FX + .03, FY - .02, .20), (.07, .07, .18), 'cloth', lambda d: 1.44)
for k in range(3):
    a = TAU * k / 3 + .3
    h.bar((FX + .32 * math.cos(a), FY + .32 * math.sin(a), 0), (FX, FY, .82), .020, 'timber', .84, 4)
h.solid((FX, FY, .44), (.12, .12, .10), 'iron', lambda d: .74 + .22 * d.z)

# Stacked woodland logs, barrel, ivy & forest shrubs
h.logs(-1.72, .42, 0, .86, 2, .095, 'y')
h.barrel(1.16, 1.36, .19, .44)
h.ivy(W[3], 1.32, 1.25, .42, 5)
h.ivy(W[2], 1.22, 1.35, .72, 6)
h.shrub(-1.68, -.88, .26, 12, 'bloom')
h.shrub( .94, -1.46, .20, 10, 'gold')

h.done()
