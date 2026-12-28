# --- h_armory (3 x 3): โรงตีอาวุธและคลังเกราะฮีโร่ (ชุด C — กลางน้ำ/ปลายน้ำผลิตดาบและเกราะให้ฮีโร่และกองปราบ)
# รูปทรงใหญ่ 3 ก้อน:
#   1) โถงโรงตีอาวุธหินเข้ม-โครงไม้ 2 ชั้น หลังคาหินชนวนเหล็ก (ROOF='5a5862') ประดับตราโล่-ทั่ง-ดาบทองขนาดใหญ่บนหน้าจั่ว
#   2) เตาหลอมหินขนาดใหญ่ด้านซ้ายพร้อมปล่องควันหนา เปลวไฟส้มทองลุกโชติช่วง เครื่องสูบลมไม้ และทั่งตีเหล็ก+ถังชุบน้ำใต้เพิงเปิดหน้า
#   3) ซุ้มจัดแสดงชุดเกราะและอาวุธฮีโร่ด้านหน้าขวา มีหุ่นโชว์เกราะอัศวินเหล็ก-ทอง 2 ตัว และแผงดาบใหญ่/ขวาน/โล่
# สัดส่วนผนังต่อหลังคา: ผนังหินสูง 2.18, หลังคาจั่วชันถึง 4.35, ปล่องเตาหลอมใหญ่ถึง 5.45
# จุดเด่นที่จำได้จากไกล: เตาหลอมไฟลุกส้มทองขนาดใหญ่ + ทั่งเหล็กหน้าเพิง + หุ่นโชว์เกราะอัศวิน 2 ตัว + แผงดาบ-โล่ + ตราหน้าจั่วทอง
# ของเล็กเล่าเรื่อง: หุ่นโชว์เกราะอัศวิน 2 ตัว, แผงดาบ/ขวาน/โล่, ทั่งตีเหล็ก, ถังน้ำชุบเหล็ก, กองถ่านหิน, ตราโล่-ดาบทอง

ROOF = '5a5862'
SHUTTER = '9c4842'

h = House('h_armory')

# =============================================================================
# HELPERS
# =============================================================================
def armor_mannequin(x, y, turn=0.0, trim='gold'):
    """Wooden stand displaying gleaming steel-and-gold knight armor & plumed helm."""
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((x, y, 0)) + m @ Vector((a, b, c2))
    # Wooden stand base & pole
    h.block(at(0, 0, 0), (.36, .36, .08), 'timber', turn, .86)
    h.bar(at(0, 0, .06), at(0, 0, 1.32), .030, 'timber', .84, 5)
    h.bar(at(-.26, 0, 1.04), at(.26, 0, 1.04), .024, 'timber', .84, 4)
    # Gleaming steel breastplate cuirass + golden trim + pauldrons
    h.limb([at(0, 0, .58), at(0, 0, .82), at(0, 0, 1.12)], [.14, .18, .19], 'slate', 8, 1.18)
    h.limb([at(0, 0, .56), at(0, 0, .63)], [.16, .16], trim, 8, 1.24)
    for sd in (-1, 1):
        h.solid(at(sd * .22, 0, 1.06), (.11, .11, .10), 'slate', lambda d: 1.12 + .18 * d.z)
        h.solid(at(sd * .22, 0, 1.02), (.115, .115, .03), trim, lambda d: 1.24)
    # Knight helmet + crimson crest plume!
    h.solid(at(0, 0, 1.32), (.12, .13, .14), 'slate', lambda d: 1.16 + .16 * d.z)
    h.block(at(0, -.11, 1.29), (.14, .03, .04), 'iron', turn, .55)  # visor slit
    h.solid(at(0, .03, 1.48), (.045, .13, .08), 'cloth', lambda d: 1.08)

def weapon_rack(cx, cy, turn=0.0):
    """Master armorer's wooden rack displaying greatswords, battleaxe, and kite shields."""
    m = Matrix.Rotation(turn, 3, 'Z')
    at = lambda a, b, c2: Vector((cx, cy, 0)) + m @ Vector((a, b, c2))
    for dx in (-.52, .52):
        h.bar(at(dx, -.18, 0), at(dx, 0, .82), .032, 'timber', .86, 4)
        h.bar(at(dx,  .18, 0), at(dx, 0, .82), .032, 'timber', .86, 4)
    h.bar(at(-.56, 0, .74), at(.56, 0, .74), .028, 'timber', .90, 4)
    h.bar(at(-.56, 0, .24), at(.56, 0, .24), .026, 'timber', .86, 4)
    # 3 gleaming greatswords standing upright
    for sx in (-.34, -.12, .10):
        h.bar(at(sx, .03, .12), at(sx, -.04, 1.28), .026, 'slate', 1.22, 4)
        h.bar(at(sx - .10, -.04, 1.04), at(sx + .10, -.04, 1.04), .020, 'gold', 1.24, 4)
        h.bar(at(sx, -.04, 1.04), at(sx, -.05, 1.30), .018, 'door', .88, 4)
        h.solid(at(sx, -.05, 1.32), .032, 'gold', lambda d: 1.26)
    # Battleaxe on the right slot
    h.bar(at(.34, .03, .06), at(.34, -.04, 1.36), .020, 'plank', .92, 4)
    h.block(at(.34, -.05, 1.18), (.28, .04, .18), 'slate', turn, 1.18)
    # Painted heraldic kite shield leaning against the rack!
    sp = [at(-.46, -.20, .72), at(-.12, -.20, .72), at(-.14, -.17, .36), at(-.29, -.15, .14), at(-.44, -.17, .36)]
    h.face(sp, 'cloth', 1.08, m @ Vector((0, -1, .2)).normalized())
    for p0, p1 in zip(sp, sp[1:] + [sp[0]]):
        h.bar(p0, p1, .020, 'gold', 1.22, 4)

# =============================================================================
# 1. STONE & TIMBER ARMORY HALL (โถงโรงตีอาวุธหิน-โครงไม้)
# =============================================================================
AX0, AX1 = -1.78, 1.78
AY0, AY1 = -0.35, 1.88
GZ1 = 1.98
ARIDGE = 4.28

B = h.stone_box(AX0, AX1, AY0, AY1, 0, GZ1, 'stone', 5, 'sand')
for w in B:
    h.slab(w, -.04, w.L + .04, -.02, .28, 0, .06, 'slate', .88)
h.gable(AX0 - .05, AX1 + .05, AY0 - .05, AY1 + .05, GZ1, ARIDGE, 'x', .28, .24, .06, 'roof', 'timber', (1, 1), 'timber')

# Projecting front gable over main entrance crowned with Golden Crossed-Swords Emblem!
h.gable(-0.92, 0.92, AY0 - .35, 0.78, GZ1, ARIDGE - .42, 'y', .20, .18, .03, 'roof', 'timber', (1, 0), 'timber')
g_f = h.gables[-1]
gu = g_f.L / 2
for sd in (-1, 1):
    h.bar(g_f.at(gu - sd * .38, .32, .08), g_f.at(gu + sd * .38, 1.04, .08), .028, 'gold', 1.24, 5)
h.solid(g_f.at(gu, .68, .12), (.20, .06, .24), 'cloth', lambda d: 1.08)
h.solid(g_f.at(gu, .68, .15), (.08, .04, .10), 'gold', lambda d: 1.28)

# Front heavy double doors, warm lanterns, and workshop windows
h.door(B[0], B[0].L / 2, .94, 1.54, 'sand', True, True)
for u in (.72, B[0].L - .72):
    h.window(B[0], u, .66, .44, .58, True, False)
for u in (.85, 1.78, 2.72):
    h.window(B[2], u, .66, .44, .58, False, False, False, 'sand')
h.window(B[1], 1.12, .66, .44, .58, True, False)
for g in (h.gables[0], h.gables[1]):
    h.window(g, g.L / 2, .32, .38, .50, False, False)

# =============================================================================
# 2. BLAZING BLAST FURNACE, ANVIL & FORGE PORCH (เตาหลอมไฟลุกและทั่งตีเหล็กด้านซ้าย)
# =============================================================================
# Open timber forge shelter extending on left (-X) & front-left!
h.shed(B[3], .06, B[3].L - .06, 1.38, 1.88, 1.08, 'roof', True, 0, .22)
FX, FY = -2.18, 0.92
# Massive stone blast furnace + tall chimney stack + blazing golden-orange forge hearth!
h.stone_box(FX - .45, FX + .45, FY - .48, FY + .48, 0, 1.95, 'slate', 5, 'stone')
h.chimney(FX, FY, 1.95, 5.45, .62, 'slate')
# Open blazing furnace mouth facing front (-Y)
h.block((FX, FY - .48, .66), (.58, .16, .58), 'iron', 0, .55)
h.solid((FX, FY - .54, .88), (.22, .12, .20), 'gold', lambda d: 1.48)
h.solid((FX, FY - .56, .96), (.14, .10, .22), 'cloth', lambda d: 1.45)

# Heavy Master Blacksmith's Iron Anvil on oak stump + water quench barrel + coal heap!
AX, AY = -1.62, -1.24
h.limb([(AX, AY, 0), (AX, AY, .48)], [.24, .21], 'timber', 9, .88)
h.block((AX, AY, .48), (.28, .20, .14), 'iron', .18, .85)
h.block((AX, AY, .62), (.54, .22, .14), 'iron', .18, .92)
h.limb([(AX + .22, AY + .04, .69), (AX + .44, AY + .08, .70)], [.085, .016], 'iron', 6, .95)
h.barrel(-2.22, -1.08, .22, .48)
disc(h, -2.22, -1.08, .46, .19, 'roof', 1.05, 10)  # quench water inside barrel
# Dark coal pile
rough(h, -2.28, -0.32, .28, 0, 'iron', .55, .45)
rough(h, -1.96, -0.42, .22, 0, 'iron', .55, .45)

# =============================================================================
# 3. HERO ARMOR DISPLAY & WEAPON RACK (ซุ้มหุ่นโชว์เกราะอัศวินและแผงดาบด้านหน้าขวา)
# =============================================================================
h.shed(B[0], B[0].L - 1.56, B[0].L - .06, 1.38, 1.84, 1.24, 'roof', True, 0, .22)
armor_mannequin( 0.84, -1.16,  0.18, 'gold')
armor_mannequin( 1.56, -1.16, -0.22, 'cloth')
weapon_rack( 0.88, -1.88, -0.14)

# Supply crates & barrels
crate(h, 2.15, 0.25, 0, .44, .15)
crate(h, 2.15, 0.25, .44, .32, -.20)
h.barrel(2.18, -0.38, .20, .46)
h.ivy(B[2], .55, 1.65, .42, 3, .068)
h.shrub(2.15, 1.72, .24, 10, 'bloom')

h.done()
