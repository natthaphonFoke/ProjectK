"""Build 24 Painterly World Props (Street, Market & Fantasy Decor) using ProjectK's
exact house_kit & house.gdshader painted style, exporting each prop as an individual
.glb into assets/incoming/world_props/<name>.glb.

Usage: model-python tools/blender/trial/build_world_props.py [name1 name2 ...]
(If no names are given, builds and exports all 24 props.)
"""
import math, os, sys
import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER_DIR = os.path.dirname(HERE)
OUT = os.path.join(BLENDER_DIR, '..', '..', 'assets', 'incoming', 'world_props')
os.makedirs(OUT, exist_ok=True)
sys.path.insert(0, BLENDER_DIR)
import dabs, house_kit
from mathutils import Matrix, Vector

# Load shared helpers once into a clean namespace template
_SHARED_SRC = open(os.path.join(HERE, 'shared.py'), encoding='utf8').read()

PROPS = {}

def prop(name, roof='9e5442', shutter='4d7672'):
    def deco(fn):
        PROPS[name] = (fn, roof, shutter)
        return fn
    return deco

# =============================================================================
# SET 1: STREET, PLAZA & FESTIVAL PROPS (8 props)
# =============================================================================

@prop('p_fence_wood', '8e5842', '58765c')
def build_p_fence_wood(h, s):
    """Tileable 2.0m rustic oak split-rail fence with stone post bases & vine sprigs."""
    for px in (-.94, 0.0, .94):
        h.block((px, 0, 0), (.18, .18, .16), 'stone', 0, .96)
        h.bar((px, 0, .14), (px, 0, .74), .054, 'timber', .90, 6)
        h.block((px, 0, .72), (.13, .13, .05), 'plank', 0, .98)
    for rz in (.34, .60):
        h.bar((-.98, 0, rz), (.98, 0, rz), .036, 'plank', .95, 5)
    # Diagonal rustic X-braces inside both bays
    for bx in (-.47, .47):
        h.bar((bx - .38, 0, .28), (bx + .38, 0, .60), .024, 'plank', .90, 4)
    # Tiny blooming vine sprigs at the base of the end posts
    h.shrub(-.84, -.10, .14, 6, 'bloom')
    h.shrub(.76, .08, .12, 5, 'gold')

@prop('p_fence_stone', '8e5842', '58765c')
def build_p_fence_stone(h, s):
    """Tileable 2.0m warm cobblestone medieval garden wall with dressed coping & ivy."""
    h.block((0, 0, 0), (1.96, .34, .18), 'stone', 0, .94)
    # Layered staggered warm masonry wall
    for row, z0 in ((0, .16), (1, .40)):
        for i in range(5):
            cx = -.78 + .39 * i + (.05 if row % 2 else -.03)
            h.block((cx, 0, z0), (.36, .28, .24), 'sand' if (i + row) % 2 else 'stone', s['R'].uniform(-.03, .03), s['R'].uniform(.90, 1.06))
    # Dressed limestone coping capstones & end pillars
    h.block((0, 0, .64), (1.98, .36, .10), 'plaster', 0, 1.03)
    for px in (-.92, .92):
        h.block((px, 0, 0), (.34, .40, .86), 'stone', 0, .98)
        h.block((px, 0, .86), (.40, .46, .08), 'sand', 0, 1.06)
    h.shrub(-.55, -.20, .14, 7, 'gold')
    h.shrub(.42, .18, .15, 7, 'bloom')

@prop('p_lamp_post', '525864', '4d7672')
def build_p_lamp_post(h, s):
    """Ornate medieval wrought-iron & stone street lamp with warm daylight lantern & flower basket."""
    h.block((0, 0, 0), (.42, .42, .16), 'stone', math.pi / 4, .98)
    h.limb([(0, 0, .14), (0, 0, .58)], [.14, .10], 'sand', 8, 1.02)
    h.bar((0, 0, .56), (0, 0, 2.22), .040, 'iron', .82, 6)
    h.solid((0, 0, 2.28), .070, 'gold', lambda d: 1.28)
    # Curved scrolled bracket arm extending forward (-Y)
    h.bar((0, 0, 2.08), (0, -.42, 2.12), .024, 'iron', .84, 5)
    h.bar((0, 0, 1.76), (0, -.28, 2.10), .018, 'iron', .82, 4)
    h.bar((0, -.40, 2.12), (0, -.40, 1.98), .012, 'iron', .82, 4)
    # Bright warm daylight-glowing lantern housing!
    h.block((0, -.40, 1.66), (.22, .22, .30), 'gold', math.pi / 4, 1.46)
    h.block((0, -.40, 1.62), (.26, .26, .05), 'iron', math.pi / 4, .82)
    h.spire(0, -.40, .19, 1.96, 2.12, 4, .03, 'iron', math.pi / 4)
    # Hanging blooming flower basket on the opposite arm (+Y)!
    h.bar((0, 0, 1.56), (0, .26, 1.56), .018, 'iron', .82, 4)
    h.limb([(0, .26, 1.26), (0, .26, 1.42)], [.09, .15], 'plank', 8, .92)
    h.solid((0, .26, 1.46), (.16, .16, .10), 'leaf', lambda d: .74 + .26 * d.z, s['ICO1'])
    for ox, oy, col in ((-.07, -.05, 'bloom'), (.07, .04, 'gold'), (0, .07, 'cloth')):
        h.solid((ox, .26 + oy, 1.52), .045, col, lambda d: 1.08)

@prop('p_bench', '8e5842', '4d7672')
def build_p_bench(h, s):
    """Carved stone-and-oak medieval town plaza park bench with backrest & iron armrests."""
    # Twin carved limestone pedestal legs
    for sx in (-.52, .52):
        h.block((sx, 0, 0), (.16, .48, .38), 'stone', 0, .98)
        h.block((sx, 0, .36), (.20, .52, .05), 'sand', 0, 1.04)
        # Backrest uprights & curved wrought-iron armrests
        h.bar((sx, .20, .38), (sx, .26, .88), .030, 'iron', .82, 5)
        h.bar((sx, -.20, .38), (sx, -.20, .62), .024, 'iron', .82, 4)
        h.bar((sx, -.20, .62), (sx, .22, .64), .024, 'iron', .82, 4)
    # Warm oak seat planks & backrest slats
    for sy in (-.14, 0.0, .14):
        h.block((0, sy, .41), (1.36, .12, .045), 'plank', 0, .96 + .04 * (sy == 0))
    for sz in (.62, .78):
        h.block((0, .24, sz), (1.36, .045, .11), 'plank', 0, .94)

@prop('p_signpost', '8e5842', '4d7672')
def build_p_signpost(h, s):
    """Crossroads wooden signpost with 3 directional arrow boards & hanging lantern."""
    h.block((0, 0, 0), (.44, .44, .22), 'stone', .2, .96)
    h.bar((0, 0, .18), (0, 0, 1.96), .062, 'timber', .90, 6)
    h.spire(0, 0, .11, 1.94, 2.12, 4, .02, 'roof', math.pi / 4)
    # 3 angled carved directional wooden arrow boards!
    for z_b, ang, col in ((1.64, .12, 'plank'), (1.34, 2.35, 'sand'), (1.06, -1.10, 'plank')):
        m = Matrix.Rotation(ang, 3, 'Z')
        at = lambda a, b, c: Vector((0, 0, z_b)) + m @ Vector((a, b, c))
        h.block(at(.26, 0, 0), (.56, .05, .18), col, ang, .98)
        # Arrow tip triangle
        p0, p1, p2 = at(.54, -.028, -.10), at(.54, -.028, .10), at(.72, -.028, 0)
        q0, q1, q2 = at(.54, .028, -.10), at(.54, .028, .10), at(.72, .028, 0)
        nm = m @ Vector((0, -1, 0))
        h.face([p0, p2, p1], col, 1.02, nm)
        h.face([q0, q1, q2], col, .92, -nm)
    # Tiny glowing trail lantern hanging from top arrow
    h.bar((.46, .05, 1.62), (.46, .05, 1.46), .010, 'iron', .82, 4)
    h.block((.46, .05, 1.28), (.13, .13, .18), 'gold', 0, 1.44)
    h.shrub(-.24, -.18, .15, 6, 'gold')

@prop('p_notice_board', '9e4c3e', '4d7672')
def build_p_notice_board(h, s):
    """Covered medieval village notice & hero quest board with pinned parchment posters."""
    for sx in (-.64, .64):
        h.block((sx, 0, 0), (.24, .24, .18), 'stone', 0, .96)
        h.bar((sx, 0, .16), (sx, 0, 1.64), .054, 'timber', .90, 6)
    h.block((0, 0, .44), (1.28, .09, 1.02), 'plank', 0, .92)
    h.block((0, 0, .40), (1.36, .13, .08), 'timber', 0, .86)
    h.block((0, 0, 1.46), (1.36, .13, .08), 'timber', 0, .86)
    h.gable(-.76, .76, -.30, .30, 1.62, 2.02, 'x', .14, .12, .03, 'roof', 'plank')
    # 6 pinned parchment quests & bounty notices on front & back!
    for px, pz, col in ((-.42, 1.12, 'plaster'), (-.12, 1.16, 'sand'), (.20, 1.10, 'plaster'),
                        (.46, 1.14, 'gold'), (-.30, .72, 'plaster'), (.16, .70, 'cloth')):
        h.block((px, -.062, pz), (.22, .02, .25), col, s['R'].uniform(-.06, .06), 1.12)
        h.solid((px, -.075, pz + .09), .018, 'cloth', lambda d: 1.20)
    h.shrub(-.76, -.16, .16, 7, 'bloom')

@prop('p_well', '9c5240', '4a7b84')
def build_p_well(h, s):
    """Storybook cobblestone village well with tiled gable roof, windlass & sparkling water."""
    s['disc'](h, 0, 0, .03, .82, 'stone', .94, 14)
    s['tower'](h, 0, 0, .54, .03, .66, 12, 'stone', 4)
    s['band'](h, 0, 0, .54, .66, .09, .08, 12, 'sand')
    # Sparkling sky-blue well water visible inside!
    s['disc'](h, 0, 0, .52, .45, 'magic', .88, 12)
    # Sturdy timber roof supports, crank windlass, rope & wooden water bucket!
    for sx in (-.58, .58):
        h.bar((sx, 0, .04), (sx, 0, 1.56), .055, 'timber', .90, 5)
        h.bar((sx, 0, 1.24), (sx * .65, 0, 1.56), .030, 'timber', .86, 4)
    h.bar((-.64, 0, 1.14), (.74, 0, 1.14), .036, 'timber', .90, 5)
    h.bar((.74, 0, 1.14), (.74, -.16, 1.26), .022, 'iron', .86, 4)
    h.bar((0, 0, 1.14), (0, 0, .86), .014, 'hay', .92, 4)
    h.limb([(0, 0, .64), (0, 0, .86)], [.11, .14], 'plank', 8, .94)
    h.gable(-.72, .72, -.52, .52, 1.56, 2.16, 'x', .14, .12, .03, 'roof', 'plank')
    # Extra bucket resting on the stone rim + flowers
    h.limb([(.46, -.46, .03), (.46, -.46, .28)], [.11, .14], 'plank', 8, .94)
    h.shrub(-.64, -.36, .18, 8, 'gold')

@prop('p_festival_arch', '9e4842', '487872')
def build_p_festival_arch(h, s):
    """Festive medieval street arch with colorful pennant bunting flags & twin warm lanterns."""
    for sx in (-.92, .92):
        h.block((sx, 0, 0), (.32, .32, .22), 'stone', 0, .96)
        h.bar((sx, 0, .20), (sx, 0, 2.38), .066, 'timber', .90, 6)
        h.solid((sx, 0, 2.46), .090, 'gold', lambda d: 1.30)
        # Hanging vertical banners on the outside of both posts
        h.cloth((sx + (0.08 if sx > 0 else -0.34), -.04, 2.18),
                (sx + (0.34 if sx > 0 else -0.08), -.04, 2.18), .88, 'cloth' if sx < 0 else 'shutter', .14)
        # Warm glowing lanterns hanging inside the arch!
        h.bar((sx, 0, 1.98), (sx * .74, 0, 1.98), .018, 'iron', .82, 4)
        h.block((sx * .76, 0, 1.74), (.16, .16, .22), 'gold', 0, 1.44)
    # Swagged overhead bunting rope draped with 7 colorful triangular festival pennants!
    pts = [Vector((-.92 + 1.84 * i / 14, 0, 2.24 - .34 * 4 * (i / 14) * (1 - i / 14))) for i in range(15)]
    for i in range(14):
        h.bar(pts[i], pts[i + 1], .014, 'plaster', 1.04, 4)
    cols = ('cloth', 'gold', 'shutter', 'bloom', 'gold', 'cloth', 'shutter')
    for i in range(7):
        a, b = pts[i * 2], pts[i * 2 + 2]
        tip = (a + b) * .5 - Vector((0, .03, .30))
        h.face([a, b, tip], cols[i], 1.10, Vector((0, -1, 0)))
        h.face([b, a, tip], cols[i], .98, Vector((0, 1, 0)))

# =============================================================================
# SET 2: MARKET, TRADE & WORKSHOP CLUTTER (8 props)
# =============================================================================

@prop('p_market_stall', 'b26440', '487872')
def build_p_market_stall(h, s):
    """Mini standalone striped crimson-cream merchant stall overflowing with goods."""
    for sx in (-.76, .76):
        h.bar((sx, -.36, 0), (sx, -.36, 1.62), .045, 'timber', .88, 5)
        h.bar((sx, .36, 0), (sx, .36, 1.94), .048, 'timber', .88, 5)
    # Striped canvas sloped roof with scalloped front valance!
    for i in range(6):
        x0, x1 = -.84 + .28 * i, -.84 + .28 * (i + 1)
        col = 'cloth' if i % 2 == 0 else 'plaster'
        h.quad([Vector((x0, .44, 1.98)), Vector((x1, .44, 1.98)),
                Vector((x1, -.48, 1.56)), Vector((x0, -.48, 1.56))], col, 1.06, Vector((0, -.40, .91)))
        h.quad([Vector((x0, -.48, 1.56)), Vector((x1, -.48, 1.56)),
                Vector((x1, -.48, 1.40)), Vector((x0, -.48, 1.40))], col, .94, Vector((0, -1, 0)))
    # Wooden counter table + front apron + overflowing fruit crates & golden loaves!
    h.block((0, 0, .62), (1.50, .64, .07), 'plank', 0, .96)
    h.block((0, -.28, .12), (1.44, .06, .50), 'plank', 0, .90)
    for cx, col in ((-.46, 'cloth'), (0.0, 'leaf'), (.46, 'gold')):
        h.block((cx, 0, .69), (.38, .36, .13), 'plank', .05, .90)
        for _ in range(8):
            h.solid((cx + s['R'].uniform(-.13, .13), s['R'].uniform(-.12, .12), .85), (.055, .055, .05), col, lambda d: .90 + .24 * d.z)
    h.barrel(-.94, .18, .18, .42)

@prop('p_wagon', '8e5842', '4d7672')
def build_p_wagon(h, s):
    """Detailed 4-spoked-wheel wooden merchant supply cart loaded with sacks, barrel & crate."""
    h.block((0, 0, .38), (1.28, .82, .09), 'plank', 0, .94)
    for sy in (-.38, .38):
        h.block((0, sy, .46), (1.28, .05, .30), 'plank', 0, .92)
    h.block((.62, 0, .46), (.05, .76, .30), 'plank', 0, .90)
    # Pulling shafts extending forward (-X)
    for sy in (-.26, .26):
        h.bar((-.60, sy, .42), (-1.18, sy, .30), .028, 'timber', .86, 4)
    # 4 wooden spoked wheels with iron rims!
    for sx in (-.38, .38):
        for sy in (-.44, .44):
            wc = Vector((sx, sy, .32))
            for k in range(8):
                a0, a1 = s['TAU'] * k / 8, s['TAU'] * (k + 1) / 8
                p0 = wc + Vector((.30 * math.cos(a0), 0, .30 * math.sin(a0)))
                p1 = wc + Vector((.30 * math.cos(a1), 0, .30 * math.sin(a1)))
                h.bar(p0, p1, .026, 'timber', .84, 4)
                if k % 2 == 0:
                    h.bar(wc, p0, .016, 'timber', .82, 4)
            h.solid(wc, .055, 'iron', lambda d: .84)
    # Cargo: wine barrel, wooden crate & bulging grain sacks!
    h.limb([(.24, -.16, .66), (.24, .22, .66)], [.18, .18], 'plank', 10, .92)
    s['crate'](h, -.28, .12, .47, .38, .12)
    for sx, sy, col in ((-.32, -.18, 'plaster'), (-.04, -.20, 'sand')):
        h.solid((sx, sy, .66), (.18, .16, .18), col, lambda d: .84 + .22 * d.z, s['ICO1'], .10)

@prop('p_barrels_cluster', '8e5842', '4d7672')
def build_p_barrels_cluster(h, s):
    """Trio of iron-hooped oak wine & ale barrels (2 upright + 1 tapped on a wooden rack)."""
    h.barrel(-.38, .16, .25, .58)
    h.barrel(.24, .34, .22, .50)
    # Horizontal tapped tavern cask resting on a carved wooden cradle!
    for sy in (-.46, -.10):
        h.block((.16, sy, 0), (.52, .08, .22), 'timber', 0, .86)
    h.limb([(.16, -.52, .38), (.16, -.02, .38)], [.24, .24], 'plank', 12, .94)
    for yy in (-.42, -.12):
        h.limb([(.16, yy - .02, .38), (.16, yy + .02, .38)], [.248, .248], 'iron', 12, .80)
    # Brass spigot tap + wooden ale mug resting on top!
    h.bar((.16, -.52, .32), (.16, -.64, .32), .022, 'gold', 1.24, 5)
    h.bar((.16, -.62, .32), (.16, -.62, .24), .014, 'gold', 1.22, 4)
    h.limb([(-.38, .16, .58), (-.38, .16, .74)], [.065, .072], 'gold', 8, 1.18)

@prop('p_crates_sacks', '8e5842', '4d7672')
def build_p_crates_sacks(h, s):
    """Merchant cargo cluster: 3 wooden crates (one overflowing with apples) & 2 grain sacks."""
    s['crate'](h, -.34, .18, 0, .48, .14)
    s['crate'](h, -.30, .20, .48, .36, -.22)
    # Open produce crate overflowing with bright red apples!
    h.block((.34, .12, 0), (.48, .44, .32), 'plank', -.12, .92)
    for _ in range(10):
        h.solid((.34 + s['R'].uniform(-.16, .16), .12 + s['R'].uniform(-.14, .14), .36), (.06, .06, .055), 'cloth', lambda d: .90 + .24 * d.z)
    # 2 bulging flour & grain sacks tied at the neck
    for sx, sy, sr, col in ((-.16, -.40, .22, 'plaster'), (.28, -.38, .20, 'sand')):
        h.solid((sx, sy, sr * .85), (sr, sr * .92, sr * 1.04), col, lambda d: .82 + .24 * d.z, s['ICO1'], .12)
        h.limb([(sx, sy, sr * 1.62), (sx, sy, sr * 2.06)], [sr * .26, sr * .40], col, 6, .96)

@prop('p_firewood_stump', '8c5a40', '58765c')
def build_p_firewood_stump(h, s):
    """Mini covered firewood shelter stacked with split logs beside a chopping stump & iron axe."""
    for sx in (-.68, .22):
        for sy in (.02, .56):
            h.bar((sx, sy, 0), (sx, sy, .96 if sy < .3 else 1.14), .042, 'timber', .88, 5)
    h.quad([Vector((-.78, .64, 1.18)), Vector((.32, .64, 1.18)),
            Vector((.32, -.08, .92)), Vector((-.78, -.08, .92))], 'roof', 1.02, Vector((0, -.34, .94)))
    h.logs(-.24, .28, 0, .72, 3, .092, 'x')
    # Wide oak chopping stump with embedded iron woodcutter's axe!
    SX, SY = .52, -.28
    h.limb([(SX, SY, 0), (SX, SY, .38)], [.26, .22], 'plank', 10, .86)
    s['disc'](h, SX, SY, .385, .22, 'gold', .94, 10)
    h.bar((SX + .02, SY, .38), (SX + .32, SY - .12, .84), .024, 'plank', .94, 4)
    h.quad([Vector((SX - .08, SY + .02, .36)), Vector((SX + .10, SY, .38)),
            Vector((SX + .08, SY, .56)), Vector((SX - .06, SY + .02, .54))], 'iron', 1.10, Vector((0, -1, 0)))

@prop('p_laundry_line', '8e5842', '487872')
def build_p_laundry_line(h, s):
    """Cozy village clothesline with 4 fluttering colorful garments & woven laundry basket."""
    for sx in (-.88, .88):
        h.bar((sx, 0, 0), (sx, 0, 1.62), .048, 'timber', .88, 5)
        h.bar((sx - .14, 0, 1.54), (sx + .14, 0, 1.54), .030, 'timber', .90, 4)
    # Gently sagging clothesline rope
    pts = [Vector((-.88 + 1.76 * i / 8, 0, 1.54 - .12 * 4 * (i / 8) * (1 - i / 8))) for i in range(9)]
    for i in range(8):
        h.bar(pts[i], pts[i + 1], .012, 'hay', .94, 4)
    for i, (ln, col) in enumerate(((.58, 'cloth'), (.52, 'plaster'), (.62, 'shutter'), (.48, 'gold'))):
        a, b = pts[i * 2], pts[i * 2 + 2]
        h.cloth((a.x + .04, -.02, a.z), (b.x - .04, -.02, b.z), ln, col, .12)
    # Woven laundry basket sitting underneath filled with folded white linens
    h.limb([(.42, -.24, 0), (.42, -.24, .28)], [.18, .24], 'hay', 10, .92)
    h.solid((.42, -.24, .32), (.20, .18, .10), 'plaster', lambda d: 1.04)

@prop('p_blacksmith_anvil', '5e5d66', '9c4e40')
def build_p_blacksmith_anvil(h, s):
    """Standalone smithing cluster: horned anvil with glowing bar, hammer, quench bucket & sword rack."""
    # Oak stump + classic black-iron horned anvil + glowing forged steel bar + hammer
    h.limb([(-.18, -.08, 0), (-.18, -.08, .44)], [.25, .22], 'timber', 10, .90)
    h.block((-.18, -.08, .44), (.28, .20, .10), 'iron', .18, .86)
    h.block((-.18, -.08, .54), (.54, .22, .13), 'iron', .18, 1.12)
    h.limb([(.08, -.03, .61), (.28, .01, .62)], [.080, .022], 'iron', 6, 1.08)
    h.block((-.24, -.10, .67), (.34, .06, .035), 'gold', .30, 1.48)
    h.bar((-.38, -.02, .69), (0.0, -.22, .78), .022, 'plank', .94, 4)
    h.block((-.40, -.01, .64), (.11, .18, .11), 'iron', .18, 1.04)
    # Quench water barrel with sparkling cerulean surface
    h.barrel(.56, -.12, .22, .48)
    s['disc'](h, .56, -.12, .485, .17, 'magic', .88, 10)
    # Compact rear wooden weapon stand with 3 forged swords!
    for sx in (-.46, .26):
        h.bar((sx, .46, 0), (sx, .46, .92), .038, 'timber', .88, 5)
    h.bar((-.50, .46, .68), (.30, .46, .68), .030, 'timber', .90, 4)
    for sx in (-.32, -.10, .12):
        h.limb([(sx, .44, .10), (sx, .44, .88)], [.014, .042], 'iron', 4, 1.10)
        h.block((sx, .44, .86), (.22, .05, .04), 'gold', 0, 1.24)

@prop('p_herb_alchemist_table', '506a78', 'a46b48')
def build_p_herb_alchemist_table(h, s):
    """Outdoor apothecary workbench crowded with glowing potions, mortar & dried herb rack."""
    h.block((0, 0, .60), (1.36, .64, .07), 'plank', 0, .95)
    h.block((0, 0, .20), (1.20, .50, .05), 'plank', 0, .86)
    for sx in (-.58, .58):
        for sy in (-.24, .24):
            h.bar((sx, sy, 0), (sx, sy, .60), .034, 'timber', .86, 4)
    # Rear wooden herb-drying rack rising above the back of the table
    for sx in (-.58, .58):
        h.bar((sx, .24, .64), (sx, .24, 1.42), .030, 'timber', .88, 4)
    h.bar((-.62, .24, 1.38), (.62, .24, 1.38), .024, 'timber', .90, 4)
    for hx, col in ((-.38, 'leaf'), (-.14, 'bloom'), (.12, 'gold'), (.38, 'leaf')):
        h.bar((hx, .24, 1.38), (hx, .24, 1.10), .010, 'hay', .90, 4)
        h.solid((hx, .24, 1.04), (.065, .065, .12), col, lambda d: .86 + .24 * d.z)
    # Colorful potion flasks (including 1 glowing sky-cyan mana potion!) + mortar & pestle!
    for px, py, col, li in ((-.46, -.10, 'cloth', 1.10), (-.26, .04, 'gold', 1.18),
                            (-.06, -.12, 'magic', .96), (.16, .02, 'bloom', 1.10)):
        h.solid((px, py, .76), (.075, .075, .09), col, lambda d, l=li: l)
        h.limb([(px, py, .83), (px, py, .94)], [.032, .026], col, 6, li)
    # Carved stone mortar & wooden pestle on the right
    h.limb([(.44, -.06, .66), (.44, -.06, .80)], [.08, .12], 'stone', 8, 1.00)
    h.bar((.44, -.06, .76), (.52, -.12, .94), .020, 'plank', .96, 4)

# =============================================================================
# SET 3: GARDEN, NATURE & ISEKAI FANTASY DECOR (8 props)
# =============================================================================

@prop('p_flower_planter', '8e5842', '4d7672')
def build_p_flower_planter(h, s):
    """Sculpted hexagonal marble-and-stone town square planter overflowing with vivid blossoms."""
    s['tower'](h, 0, 0, .62, 0, .42, 6, 'plaster', 3)
    s['band'](h, 0, 0, .62, 0, .10, .06, 6, 'stone')
    s['band'](h, 0, 0, .62, .42, .08, .08, 6, 'sand')
    s['disc'](h, 0, 0, .42, .54, 'timber', .60, 6)
    h.solid((0, 0, .52), (.44, .44, .26), 'leaf', lambda d: .66 + .32 * d.z, s['ICO2'], .14)
    cols = ('bloom', 'gold', 'cloth', 'plaster')
    for k in range(24):
        a = s['TAU'] * k / 24 + s['R'].uniform(-.1, .1)
        r = s['R'].uniform(.06, .42)
        z = .80 - r * .36 + s['R'].uniform(-.02, .06)
        h.solid((r * math.cos(a), r * math.sin(a), z), (.082, .082, .068), cols[k % 4], lambda d: .96 + .22 * d.z, s['ICO1'])

@prop('p_rose_arch', '8e5842', '58765c')
def build_p_rose_arch(h, s):
    """Romantic curved oak garden rose trellis arch draped in lush ivy & pink/gold roses."""
    for sx in (-.76, .76):
        h.block((sx, 0, 0), (.26, .44, .18), 'stone', 0, .96)
        for sy in (-.18, .18):
            h.bar((sx, sy, .16), (sx, sy, 1.48), .044, 'timber', .90, 5)
        for rz in (.45, .82, 1.18):
            h.bar((sx, -.18, rz), (sx, .18, rz), .026, 'plank', .92, 4)
    # Graceful semicircular wooden pergola arch overhead
    n = 10
    for sy in (-.18, .18):
        pts = [Vector((.76 * math.cos(math.pi * i / n), sy, 1.48 + .64 * math.sin(math.pi * i / n))) for i in range(n + 1)]
        for i in range(n):
            h.bar(pts[i], pts[i + 1], .042, 'timber', .90, 5)
    for i in range(1, n):
        x = .76 * math.cos(math.pi * i / n)
        z = 1.48 + .64 * math.sin(math.pi * i / n)
        h.bar((x, -.22, z), (x, .22, z), .026, 'plank', .92, 4)
    # Cascading lush greenery & bright pink/gold roses climbing up both sides and over the arch!
    for i in range(28):
        t = i / 27
        if t < .28:
            p = Vector((-.78, s['R'].uniform(-.24, .24), .24 + t / .28 * 1.24))
        elif t > .72:
            p = Vector((.78, s['R'].uniform(-.24, .24), .24 + (1 - t) / .28 * 1.24))
        else:
            ang = math.pi * (1 - (t - .28) / .44)
            p = Vector((.78 * math.cos(ang), s['R'].uniform(-.24, .24), 1.48 + .68 * math.sin(ang)))
        h.solid(p, (.11, .11, .09), 'leaf', lambda d: .70 + .28 * d.z, s['ICO1'])
        if i % 2 == 0:
            h.solid(p + Vector((0, -.08, .05)), .055, 'bloom' if i % 4 == 0 else 'gold', lambda d: 1.08)

@prop('p_vegetable_patch', '8e5842', '58765c')
def build_p_vegetable_patch(h, s):
    """Raised timber kitchen garden bed sprouting leafy cabbages, golden pumpkins & carrots."""
    # Sturdy timber sleeper frame & rich dark tilled earth
    for sy in (-.68, .68):
        h.block((0, sy, 0), (1.64, .10, .24), 'timber', 0, .88)
    for sx in (-.77, .77):
        h.block((sx, 0, 0), (.10, 1.36, .24), 'timber', 0, .86)
    h.block((0, 0, 0), (1.46, 1.26, .20), 'timber', 0, .58)
    # Row 1: Leafy green cabbages
    for cx in (-.46, -.10, .26, .54):
        h.solid((cx, -.36, .28), (.14, .14, .11), 'leaf', lambda d: .74 + .28 * d.z, s['ICO2'], .12)
        h.solid((cx, -.36, .35), (.08, .08, .06), 'plaster', lambda d: 1.02)
    # Row 2: Plump golden-orange pumpkins!
    for px, r in ((-.42, .17), (.08, .20), (.52, .15)):
        h.solid((px, .04, .20 + r * .72), (r, r, r * .76), 'gold', lambda d: .86 + .28 * d.z, s['ICO2'], .08)
        h.bar((px, .04, .20 + r * 1.38), (px + .03, .04, .20 + r * 1.72), .020, 'leaf', .76, 4)
    # Row 3: Bright orange carrots peeking out with lush leafy tops!
    for cx in (-.52, -.26, 0.0, .26, .52):
        h.solid((cx, .42, .22), (.055, .055, .06), 'cloth', lambda d: 1.10)
        h.solid((cx, .42, .32), (.10, .10, .10), 'leaf', lambda d: .78 + .24 * d.z, s['ICO1'])

@prop('p_beehive_garden', '8e5842', '58765c')
def build_p_beehive_garden(h, s):
    """Pair of cozy woven golden straw skep beehives on a timber bench with wildflowers & honey jar."""
    h.block((0, 0, .38), (1.28, .50, .06), 'plank', 0, .94)
    for sx in (-.52, .52):
        h.block((sx, 0, 0), (.12, .42, .38), 'timber', 0, .86)
    # 2 coiled golden straw dome skep beehives!
    for hx, scale in ((-.32, 1.0), (.28, .88)):
        for j in range(5):
            r = .24 * scale * math.cos(j / 5 * 1.32)
            z = .44 + .095 * scale * j
            h.limb([(hx, 0, z), (hx, 0, z + .09 * scale)], [r, r * .94], 'hay', 12, .94 + .04 * (j % 2))
        h.solid((hx, 0, .44 + .47 * scale), (.08 * scale, .08 * scale, .06 * scale), 'hay', lambda d: 1.00)
        h.solid((hx, -.22 * scale, .52), (.045, .03, .05), 'iron', lambda d: .45)
    # Glowing golden honey pot sitting on the right end + wildflowers!
    h.limb([(.52, -.10, .44), (.52, -.10, .54), (.52, -.10, .62)], [.06, .09, .07], 'gold', 8, 1.20)
    h.shrub(-.58, -.32, .20, 10, 'gold')
    h.shrub(.54, .30, .20, 10, 'bloom')

@prop('p_campfire_camp', '8e5842', '58765c')
def build_p_campfire_camp(h, s):
    """Adventurer's stone-ringed campfire burning bright in daylight + cooking tripod & 2 log seats."""
    for k in range(10):
        a = s['TAU'] * k / 10
        h.solid((.36 * math.cos(a), .36 * math.sin(a), .06), (.11, .09, .08), 'stone', lambda d: .86 + .20 * d.z)
    # Crossed charred firewood logs & bright orange-gold daylight campfire flames!
    for a in (.3, 1.35, 2.4):
        h.bar((-.28 * math.cos(a), -.28 * math.sin(a), .06), (.28 * math.cos(a), .28 * math.sin(a), .14), .045, 'timber', .68, 5)
    h.solid((0, 0, .20), (.18, .18, .24), 'gold', lambda d: 1.48)
    h.solid((.05, -.04, .28), (.11, .11, .28), 'cloth', lambda d: 1.45)
    h.solid((-.06, .04, .24), (.09, .09, .20), 'gold', lambda d: 1.46)
    # Timber cooking tripod & hanging black-iron stew cauldron!
    for k in range(3):
        a = s['TAU'] * k / 3 + .35
        h.bar((.46 * math.cos(a), .46 * math.sin(a), 0), (0, 0, 1.12), .028, 'timber', .84, 5)
    h.bar((0, 0, 1.10), (0, 0, .68), .012, 'iron', .80, 4)
    h.solid((0, 0, .54), (.18, .18, .15), 'iron', lambda d: .74 + .22 * d.z)
    # 2 cozy split-log adventurer seats flanking the campfire
    h.limb([(-.76, -.46, .16), (-.24, -.76, .16)], [.13, .13], 'plank', 8, .92)
    h.limb([(.76, -.46, .16), (.24, -.76, .16)], [.13, .13], 'plank', 8, .92)

@prop('p_hero_statue', '487872', 'c8a44e')
def build_p_hero_statue(h, s):
    """Monumental town square Hero Memorial: stepped pedestal + stone knight with golden greatsword."""
    # Stepped carved marble-and-stone pedestal with golden memorial plaque
    h.block((0, 0, 0), (1.16, 1.16, .18), 'stone', 0, .96)
    h.block((0, 0, .18), (.92, .92, .18), 'sand', 0, 1.00)
    h.block((0, 0, .36), (.68, .68, .76), 'plaster', 0, 1.03)
    h.block((0, 0, 1.12), (.78, .78, .10), 'gold', 0, 1.20)
    h.block((0, -.36, .66), (.38, .04, .24), 'gold', 0, 1.24)
    # Sculpted Heroic Knight Statue standing proud atop the plinth (Z = 1.22 -> 2.60)
    Z0 = 1.22
    for sx in (-.12, .12):
        h.limb([(sx, 0, Z0), (sx, 0, Z0 + .54)], [.085, .078], 'sand', 8, 1.00)
    h.block((0, 0, Z0 + .50), (.42, .26, .48), 'plaster', 0, 1.04)
    # Armored shoulder pauldrons & arms reaching forward to grip the greatsword hilt!
    for sd in (-1, 1):
        h.solid((sd * .25, 0, Z0 + .90), (.11, .11, .10), 'gold', lambda d: 1.22)
        h.bar((sd * .24, 0, Z0 + .86), (sd * .06, -.21, Z0 + .82), .058, 'plaster', 1.02, 6)
    # Flowing heroic cape draped down the knight's back
    h.quad([Vector((-.22, .14, Z0 + .94)), Vector((.22, .14, Z0 + .94)),
            Vector((.32, .28, Z0 + .08)), Vector((-.32, .28, Z0 + .08))], 'sand', .94, Vector((0, 1, .2)))
    # Helmeted hero head with golden crest plume!
    h.solid((0, 0, Z0 + 1.12), (.14, .15, .16), 'plaster', lambda d: .96 + .18 * d.z)
    h.solid((0, .02, Z0 + 1.28), (.05, .14, .09), 'gold', lambda d: 1.28)
    # Gleaming Golden Greatsword planted boldly in front of the hero & heraldic shield!
    h.bar((0, -.22, Z0 + .02), (0, -.22, Z0 + .98), .036, 'gold', 1.30, 5)
    h.bar((-.18, -.22, Z0 + .82), (.18, -.22, Z0 + .82), .028, 'gold', 1.28, 4)
    h.solid((0, -.22, Z0 + 1.02), .055, 'gold', lambda d: 1.32)

@prop('p_mana_crystal_shrine', '488086', 'c8a44e')
def build_p_mana_crystal_shrine(h, s):
    """Isekai roadside Mana Waystone: carved stone shrine with levitating cyan crystal & gold rune ring."""
    s['tower'](h, 0, 0, .68, 0, .20, 8, 'stone', 3)
    s['disc'](h, 0, 0, .205, .67, 'stone', 1.00, 8)
    s['tower'](h, 0, 0, .52, .20, .62, 8, 'plaster', 3)
    s['disc'](h, 0, 0, .625, .52, 'plaster', 1.05, 8)
    s['disc'](h, 0, 0, .635, .36, 'roof', .96, 8)
    s['band'](h, 0, 0, .54, .62, .08, .06, 8, 'gold')
    # Levitating faceted glowing sky-cyan Mana Crystal ('magic'!)
    CZ0, CZM, CZ1 = .92, 1.44, 1.98
    R_CR = .28
    c_pts = [Vector((R_CR * math.cos(s['TAU'] * k / 6), R_CR * math.sin(s['TAU'] * k / 6), CZM)) for k in range(6)]
    bp, tp = Vector((0, 0, CZ0)), Vector((0, 0, CZ1))
    for k in range(6):
        p0, p1 = c_pts[k], c_pts[(k + 1) % 6]
        h.face([p0, p1, tp], 'magic', .90 + .12 * (k % 2), (p1 - p0).cross(tp - p0).normalized())
        h.face([p1, p0, bp], 'magic', .78 + .10 * (k % 2), (p0 - p1).cross(bp - p1).normalized())
    # Orbiting tilted golden arcane rune ring!
    mt = Matrix.Rotation(.42, 3, 'X') @ Matrix.Rotation(.28, 3, 'Y')
    r_pts = [Vector((0, 0, CZM)) + mt @ Vector((.46 * math.cos(s['TAU'] * k / 14), .46 * math.sin(s['TAU'] * k / 14), 0)) for k in range(15)]
    h.limb(r_pts, [.024] * 15, 'gold', 5, 1.28)
    h.shrub(-.56, -.40, .18, 8, 'bloom')
    h.shrub(.54, .42, .16, 7, 'plaster')

@prop('p_ancient_ruin_arch', '58765c', 'c8a44e')
def build_p_ancient_ruin_arch(h, s):
    """Weathered mossy fantasy ruin stone archway with golden rune keystone & fallen marble blocks."""
    # Left full fluted ruin pillar + Right weathered broken pillar supporting an ancient arch
    for sx, top_z in ((-.72, 1.56), (.72, 1.56)):
        h.block((sx, 0, 0), (.48, .48, .22), 'stone', 0, .94)
        h.limb([(sx, 0, .20), (sx, 0, top_z)], [.18, .15], 'sand', 8, .98)
        h.block((sx, 0, top_z), (.44, .44, .12), 'plaster', 0, 1.02)
    # Semicircular weathered stone arch blocks + gleaming golden rune keystone!
    n = 7
    for i in range(n):
        a = math.pi * (i + .5) / n
        ax, az = .72 * math.cos(a), 1.66 + .62 * math.sin(a)
        col = 'gold' if i == 3 else ('plaster' if i % 2 else 'stone')
        li = 1.24 if i == 3 else .98
        h.block((ax, 0, az), (.28, .34, .24), col, 0, li)
    # Fallen tumbled marble column drum & moss/ivy draping the ruins!
    h.limb([(.26, -.54, .16), (.78, -.42, .16)], [.16, .15], 'sand', 8, .96)
    h.block((-.58, -.46, 0), (.36, .28, .20), 'stone', .35, .92)
    for k in range(14):
        a = math.pi * (.12 + .76 * k / 13)
        h.solid((.74 * math.cos(a), s['R'].uniform(-.18, .18), 1.68 + .64 * math.sin(a) + .12),
                (.11, .10, .09), 'leaf', lambda d: .66 + .28 * d.z, s['ICO1'])
    h.shrub(-.82, .24, .22, 10, 'gold')
    h.shrub(.82, .20, .20, 9, 'bloom')


# =============================================================================
# MAIN EXPORT LOOP
# =============================================================================
if __name__ == '__main__':
    targets = sys.argv[1:] if len(sys.argv) > 1 else list(PROPS.keys())
    for name in targets:
        if name not in PROPS:
            sys.exit(f'Unknown prop: {name}')
        fn, roof, shutter = PROPS[name]
        house_kit.R = dabs.start(9)
        house_kit.TOPS.clear()
        space = {k: v for k, v in vars(house_kit).items() if not k.startswith('__')}
        exec(compile(_SHARED_SRC, 'shared.py', 'exec'), space)

        h = house_kit.House(name)
        fn(h, space)
        h.done()

        made = [o.name for o in bpy.data.objects]
        if made != [name]:
            sys.exit(f'Expected single object {name}, got {made}')

        def mark(title, at=(0, 0, 0)):
            node = bpy.data.objects.new(title, None)
            node.location = at
            bpy.context.scene.collection.objects.link(node)

        mark('roof_' + roof)
        mark('shutter_' + shutter)

        out_path = os.path.join(OUT, name + '.glb')
        bpy.ops.export_scene.gltf(filepath=out_path, export_materials='NONE')

        verts = [v.co for v in bpy.data.objects[name].data.vertices]
        tris = len(bpy.data.objects[name].data.polygons)
        print(f'[{name}] {tris} polys | X:{min(p[0] for p in verts):.2f}..{max(p[0] for p in verts):.2f} '
              f'Y:{min(p[1] for p in verts):.2f}..{max(p[1] for p in verts):.2f} '
              f'Z:{min(p[2] for p in verts):.2f}..{max(p[2] for p in verts):.2f}')
