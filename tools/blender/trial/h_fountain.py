# --- h_fountain (2 x 2): จัตุรัสน้ำพุหินอ่อน-ทองกลางเมือง (อัปเกรดระดับแลนด์มาร์ก — 4x4 หน่วย)
# รูปทรงใหญ่ 3 ก้อน:
#   1) ลานหินอ่อน-หินปูแปดเหลี่ยมเรียงวงกลมพร้อมม้านั่งหิน-ไม้ 4 ด้าน และกระถางดอกไม้ 4 มุม (โคมให้ผู้เล่นวางเองจากหมวดตกแต่ง)
#   2) บ่อน้ำพุหินอ่อนแปดเหลี่ยมขอบแกะสลัก น้ำสีฟ้าเทอร์ควอยซ์ใสพรายฟอง + ชามน้ำพุ 2 ชั้นพร้อมสายน้ำพุ้งโค้ง 8 สาย
#   3) ยอดลูกทองเล็ก ทองมีจุดเดียว ที่เหลือเป็นหิน
# สัดส่วน: อยู่ใน -2.02..+2.02 (ที่ดิน 2x2 ±2.15), สูง ~2.6 (< 9.0), สามเหลี่ยม <= 9,000

ROOF = '4a7b84'
SHUTTER = '78c0c4'  # น้ำเทอร์ควอยซ์ ใช้ช่องสีบานหน้าต่างเพราะอาคารนี้ไม่มีหน้าต่าง

h = House('h_fountain')

# =============================================================================
# 1. OCTAGONAL TOWN SQUARE STONE PLAZA (ลานปูหินแปดเหลี่ยมกลางจัตุรัส)
# =============================================================================
disc(h, 0, 0, .035, 1.98, 'sand', .94, 16)
disc(h, 0, 0, .042, 1.54, 'stone', 1.00, 16)
for ring_r, cnt in ((1.76, 20), (1.38, 16)):
    for k in range(cnt):
        a = TAU * k / cnt
        h.block((ring_r * math.cos(a), ring_r * math.sin(a), .032),
                (.24, .34, .032), 'stone' if (k + cnt) % 3 else 'sand', a, R.uniform(.88, 1.08))

# =============================================================================
# 2. ORNATE 3-TIER MARBLE & GOLD FOUNTAIN BASIN (บ่อน้ำพุหินอ่อน 3 ชั้น + สายน้ำ 8 สาย)
# =============================================================================
# Carved outer marble basin wall with gold trim collar
tower(h, 0, 0, 1.18, 0, .48, 12, 'plaster', 4)
band(h, 0, 0, 1.18, .0, .14, .09, 12, 'stone')
band(h, 0, 0, 1.18, .48, .10, .10, 12, 'sand')
band(h, 0, 0, 1.24, .54, .045, .03, 12, 'sand')
# Inner basin wall lining
for k in range(12):
    a, b = TAU * k / 12, TAU * (k + 1) / 12
    A = Vector((math.cos(a), math.sin(a), 0))
    B2 = Vector((math.cos(b), math.sin(b), 0))
    h.quad([A * 1.04 + Z * .56, B2 * 1.04 + Z * .56, B2 * 1.04 + Z * .36, A * 1.04 + Z * .36], 'sand', .74, -(A + B2))

# Sparkling turquoise water pool with bright painted foam ripples!
disc(h, 0, 0, .46, 1.06, 'shutter', 1.04, 16)
disc(h, 0, 0, .466, .88, 'shutter', .82, 14)
for r0 in (.84, .60):
    for k in range(10):
        a = TAU * k / 10 + r0
        h.dab((r0 * math.cos(a), r0 * math.sin(a), .474), Z, .14, .032, 'plaster', 1.12, Vector((-math.sin(a), math.cos(a), 0)))

# Central sculpted pedestal -> Middle Shell Bowl -> Upper Chalice Bowl!
h.limb([(0, 0, .36), (0, 0, .64), (0, 0, .86), (0, 0, 1.32)], [.30, .20, .15, .22], 'plaster', 12, 1.02)
band(h, 0, 0, .20, .86, .06, .04, 12, 'sand')
# Middle carved marble shell bowl (R = 0.66)
h.limb([(0, 0, 1.30), (0, 0, 1.40), (0, 0, 1.54)], [.22, .56, .68], 'plaster', 14, 1.05)
band(h, 0, 0, .68, 1.52, .05, .035, 14, 'sand')
disc(h, 0, 0, 1.525, .62, 'shutter', 1.10, 14)
# Upper chalice pedestal & top bowl (R = 0.36)
h.limb([(0, 0, 1.50), (0, 0, 1.98)], [.13, .10], 'plaster', 10, 1.04)
h.limb([(0, 0, 1.96), (0, 0, 2.06), (0, 0, 2.16)], [.12, .30, .38], 'plaster', 12, 1.06)
band(h, 0, 0, .38, 2.14, .045, .028, 12, 'sand')
disc(h, 0, 0, 2.145, .33, 'shutter', .90, 12)

# 8 graceful shimmering parabolic water arcs cascading from upper -> middle -> main pool!
for k in range(8):
    a = TAU * k / 8 + .20
    dv = Vector((math.cos(a), math.sin(a), 0))
    tv = Vector((-dv.y, dv.x, 0))
    for r0, z0, z1, out, w_s in ((.65, 1.53, .47, .26, .052), (.35, 2.15, 1.53, .16, .036)):
        for i in range(4):
            u, v = i / 4, (i + 1) / 4
            fn = lambda t: dv * (r0 + out * (t ** .65)) + Z * (z0 + (z1 - z0) * t * t)
            s0 = tv * w_s
            h.face([fn(u) - s0, fn(u) + s0, fn(v) + s0, fn(v) - s0], 'plaster' if k % 2 else 'shutter', 1.08, dv + Z * .25)

h.limb([(0, 0, 2.14), (0, 0, 2.40)], [.10, .05], 'plaster', 8, 1.04)
h.solid((0, 0, 2.48), (.11, .11, .12), 'gold', lambda d: 1.05 + .15 * d.z)

# =============================================================================
# 3. ม้านั่ง 4 ด้าน และกระถางดอกไม้ 4 มุม
# =============================================================================
# 4 cardinal stone-and-timber square benches facing the fountain
for a in (-math.pi / 2, 0, math.pi / 2, math.pi):
    bx, by = 1.72 * math.cos(a), 1.72 * math.sin(a)
    h.block((bx, by, .28), (.26, .84, .065), 'plank', a, .96)
    for sd in (-1, 1):
        lx = bx + sd * .30 * -math.sin(a)
        ly = by + sd * .30 * math.cos(a)
        h.block((lx, ly, .03), (.22, .10, .26), 'stone', a, .98)

# 4 diagonal carved marble flower urns 
for k in range(4):
    a = TAU * k / 4 + math.pi / 4
    px, py = 1.66 * math.cos(a), 1.66 * math.sin(a)
    h.block((px, py, .03), (.48, .48, .32), 'plaster', a, 1.02)
    h.block((px, py, .35), (.54, .54, .05), 'sand', a, 1.06)
    h.solid((px, py, .42), (.25, .25, .18), 'leaf', lambda d: .65 + .30 * d.z, ICO2, .14)
    for j in range(10):
        t, u = R.uniform(0, TAU), R.uniform(0, .22)
        h.solid((px + u * math.cos(t), py + u * math.sin(t), .54 + R.uniform(-.04, .05) - u * .28),
                (.048, .048, .042), ('bloom', 'gold', 'plaster', 'cloth')[(k + j) % 4], lambda d: .92 + .22 * d.z, ICO1)

h.done()
