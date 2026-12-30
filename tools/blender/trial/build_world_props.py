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
OUT = os.environ.get('OUT') or os.path.join(BLENDER_DIR, '..', '..', 'assets', 'incoming', 'world_props')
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

@prop('p_notice_board', '9e5846', '4d7672')
def build_p_notice_board(h, s):
    """Covered medieval village notice & job/expedition board with pinned parchment flyers."""
    for sx in (-.64, .64):
        h.block((sx, 0, -.20), (.24, .24, .38), 'stone', 0, .96)
        h.bar((sx, 0, .16), (sx, 0, 1.64), .054, 'timber', .90, 6)
    h.block((0, 0, .44), (1.28, .09, 1.02), 'plank', 0, .92)
    h.block((0, 0, .40), (1.36, .13, .08), 'timber', 0, .86)
    h.block((0, 0, 1.46), (1.36, .13, .08), 'timber', 0, .86)
    h.gable(-.76, .76, -.30, .30, 1.62, 2.02, 'x', .14, .12, .03, 'roof', 'plank')
    # 6 pinned parchment job postings & scout expedition notices!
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

@prop('p_festival_arch', 'a85848', '528276')
def build_p_festival_arch(h, s):
    """Festive medieval street arch with colorful pennant bunting flags & twin warm lanterns."""
    for sx in (-.92, .92):
        h.block((sx, 0, -.20), (.32, .32, .42), 'stone', 0, .96)
        h.bar((sx, 0, .20), (sx, 0, 2.38), .066, 'timber', .90, 6)
        h.solid((sx, 0, 2.46), .090, 'gold', lambda d: 1.30)
        # Hanging vertical banners on the outside of both posts
        h.cloth((sx + (0.08 if sx > 0 else -0.34), -.04, 2.18),
                (sx + (0.34 if sx > 0 else -0.08), -.04, 2.18), .88, 'roof' if sx < 0 else 'shutter', .14)
        # Warm glowing lanterns hanging inside the arch!
        h.bar((sx, 0, 1.98), (sx * .74, 0, 1.98), .018, 'iron', .82, 4)
        h.block((sx * .76, 0, 1.74), (.16, .16, .22), 'gold', 0, 1.44)
    # Swagged overhead bunting rope draped with 7 colorful triangular festival pennants!
    pts = [Vector((-.92 + 1.84 * i / 14, 0, 2.24 - .34 * 4 * (i / 14) * (1 - i / 14))) for i in range(15)]
    for i in range(14):
        h.bar(pts[i], pts[i + 1], .014, 'plaster', 1.04, 4)
    cols = ('roof', 'gold', 'shutter', 'bloom', 'gold', 'roof', 'shutter')
    for i in range(7):
        a, b = pts[i * 2], pts[i * 2 + 2]
        tip = (a + b) * .5 - Vector((0, .03, .30))
        h.face([a, b, tip], cols[i], 1.10, Vector((0, -1, 0)))
        h.face([b, a, tip], cols[i], .98, Vector((0, 1, 0)))

# =============================================================================
# SET 2: MARKET, TRADE & WORKSHOP CLUTTER (8 props)
# =============================================================================

@prop('p_market_stall', 'c8964e', '587e64')
def build_p_market_stall(h, s):
    """Storybook European village plaza canopy stall (warm ochre-cream stripes, produce crates & barrel)."""
    for sx in (-.76, .76):
        h.bar((sx, -.36, -.20), (sx, -.36, 1.62), .045, 'timber', .88, 5)
        h.bar((sx, .36, -.20), (sx, .36, 1.94), .048, 'timber', .88, 5)
    # Striped sunlit ochre & cream canvas sloped roof with scalloped front valance!
    for i in range(6):
        x0, x1 = -.84 + .28 * i, -.84 + .28 * (i + 1)
        col = 'roof' if i % 2 == 0 else 'plaster'
        h.quad([Vector((x0, .44, 1.98)), Vector((x1, .44, 1.98)),
                Vector((x1, -.48, 1.56)), Vector((x0, -.48, 1.56))], col, 1.06, Vector((0, -.40, .91)))
        h.quad([Vector((x0, -.48, 1.56)), Vector((x1, -.48, 1.56)),
                Vector((x1, -.48, 1.40)), Vector((x0, -.48, 1.40))], col, .94, Vector((0, -1, 0)))
    # Wooden counter table + grounded skirt + overflowing fruit crates & golden loaves!
    h.block((0, 0, .62), (1.50, .64, .07), 'plank', 0, .96)
    h.block((0, -.28, -.16), (1.44, .06, .78), 'plank', 0, .90)
    for cx, col in ((-.46, 'bloom'), (0.0, 'shutter'), (.46, 'gold')):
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
            for k in range(20):
                a0, a1 = s['TAU'] * k / 20, s['TAU'] * (k + 1) / 20
                p0 = wc + Vector((.30 * math.cos(a0), 0, .30 * math.sin(a0)))
                p1 = wc + Vector((.30 * math.cos(a1), 0, .30 * math.sin(a1)))
                h.bar(p0, p1, .026, 'timber', .84, 4)
                if k % 5 == 0:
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

@prop('p_flower_planter', '8b7bb4', 'c97c88')
def build_p_flower_planter(h, s):
    """Option A: Low mossy cobblestone-edged cottage flowerbed hugging the ground with lavender, roses & ivy."""
    R = s['R']
    # Recessed buried foundation + dark soil mound (extends down to z=-0.22 so it never floats on slopes)
    h.block((0, 0, -.22), (1.18, .78, .36), 'timber', 0, .46)
    h.solid((0, 0, .12), (.60, .41, .14), 'timber', lambda d: .44 + .12 * d.z, s['ICO2'], .08)
    # Organic rounded mossy fieldstones & river cobbles hugging the ground in a low dry-stone ring
    rx, ry = .66, .46
    n_stones = 22
    for i in range(n_stones):
        a = s['TAU'] * i / n_stones + R.uniform(-.03, .03)
        ca, sa = math.cos(a), math.sin(a)
        px = math.copysign(abs(ca) ** .82, ca) * rx
        py = math.copysign(abs(sa) ** .82, sa) * ry
        col = ('stone', 'sand', 'stone', 'slate')[i % 4]
        rad_xy = R.uniform(.115, .155)
        rad_z = R.uniform(.095, .130)
        # Buried base cobble for slopes + rounded exposed stone top
        h.limb([(px, py, -.22), (px, py, .05)], [rad_xy * .92, rad_xy * .86], col, 7, R.uniform(.76, .88))
        h.solid((px, py, .09 + R.uniform(-.015, .025)), (rad_xy, rad_xy * R.uniform(.82, 1.05), rad_z),
                col, lambda n: .82 + .24 * n.z, s['ICO2'], .10)
        # Soft mossy cushions tucked between stones
        if i % 2 == 0:
            am = a + s['TAU'] / (n_stones * 2)
            mx = math.copysign(abs(math.cos(am)) ** .82, math.cos(am)) * (rx + .01)
            my = math.copysign(abs(math.sin(am)) ** .82, math.sin(am)) * (ry + .01)
            h.solid((mx, my, .14), (.075, .072, .048), 'leaf', lambda n: .62 + .28 * n.z, s['ICO1'])
    # Layered varied cottage foliage tufts (organic clusters instead of uniform domes)
    foliage_pts = [
        (-.40, -.12, .22, .18, .15, .12), (-.20, -.20, .20, .17, .14, .11),
        (.02, -.16, .22, .18, .15, .12), (.26, -.16, .21, .17, .14, .11),
        (.42, -.04, .21, .16, .14, .11), (-.36, .10, .24, .19, .16, .13),
        (-.12, .12, .26, .20, .17, .14), (.14, .14, .25, .19, .16, .13),
        (.34, .12, .23, .17, .14, .12), (0.0, .0, .25, .19, .16, .13),
        (-.24, .0, .23, .16, .14, .12), (.22, -.02, .23, .16, .14, .12),
    ]
    for fx, fy, fz, sx, sy, sz in foliage_pts:
        h.solid((fx, fy, fz), (sx, sy, sz), 'leaf', lambda n: .64 + .32 * n.z, s['ICO1'], .14)
    # Creeping ivy sprigs spilling gently over the front cobblestones
    for ix, iy, iz in ((-.50, -.38, .12), (-.42, -.45, .05), (.44, -.40, .12), (.52, -.34, .05), (-.60, .08, .11), (.12, -.46, .08)):
        h.solid((ix, iy, iz), (.095, .088, .058), 'leaf', lambda n: .64 + .28 * n.z, s['ICO1'])
    # Tall storybook lavender / periwinkle spires at back & center ('roof' = soft lavender)
    for lx, ly, lh in ((-.36, .14, .24), (-.22, .22, .28), (-.04, .22, .29), (.14, .20, .27), (.28, .14, .24), (-.10, .06, .25), (.08, .08, .24)):
        h.bar((lx, ly, .22), (lx + R.uniform(-.03, .03), ly + R.uniform(-.02, .02), .22 + lh), .016, 'leaf', .74, 4)
        for j in range(3):
            hz = .31 + j * (lh * .27)
            rad = .048 - j * .007
            h.solid((lx + R.uniform(-.015, .015), ly + R.uniform(-.015, .015), hz), (rad, rad, rad * 1.18), 'roof', lambda n: .88 + .22 * n.z, s['ICO1'])
    # Rich cottage bloom clusters: dusty roses ('shutter'), warm pinks ('bloom'), creamy daisies ('plaster') & marigolds ('gold')
    blooms = [
        (-.44, -.12, .30, 'shutter', .066), (-.35, -.18, .29, 'bloom', .058),
        (-.24, -.24, .27, 'plaster', .054), (-.14, -.14, .32, 'shutter', .066),
        (-.04, -.22, .28, 'gold', .052), (.08, -.16, .31, 'bloom', .064),
        (.20, -.22, .28, 'shutter', .062), (.32, -.16, .30, 'plaster', .054),
        (.42, -.08, .29, 'bloom', .060), (.36, .06, .32, 'shutter', .062),
        (-.42, .04, .31, 'gold', .054), (-.28, .04, .34, 'plaster', .056),
        (-.16, .02, .35, 'bloom', .062), (.02, -.02, .35, 'shutter', .064),
        (.18, .02, .34, 'gold', .054), (.28, -.04, .32, 'bloom', .058),
        (-.36, .18, .32, 'bloom', .056), (.22, .18, .32, 'plaster', .052),
        (-.06, -.28, .24, 'plaster', .048), (.14, -.28, .25, 'bloom', .050),
    ]
    for bx, by, bz, col, rad in blooms:
        h.solid((bx, by, bz), (rad, rad, rad * .82), col, lambda n: .94 + .22 * n.z, s['ICO1'])
        if col == 'plaster':
            h.solid((bx, by, bz + rad * .60), (.022, .022, .016), 'gold', lambda n: 1.12, s['ICO1'])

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

@prop('p_vegetable_patch', 'c66c3a', '688b52')
def build_p_vegetable_patch(h, s):
    """Option B: Rustic low timber-log cottage kitchen garden with cabbages, pumpkins, carrots, herbs & climbing trellis."""
    R = s['R']
    # Grounded foundation skirt + rich dark tilled soil bed (recessed cleanly inside logs, down to z=-0.22)
    h.block((0, 0, -.22), (1.44, 1.10, .40), 'timber', 0, .46)
    # 3 subtle tilled soil furrow rows
    for fy in (-.34, .0, .34):
        h.block((0, fy, .16), (1.34, .24, .06), 'timber', 0, .52)
    # Rustic low notched timber logs framing all 4 sides (2 stacked log courses, grounded skirt)
    for sy in (-.58, .58):
        h.block((0, sy, -.22), (1.50, .10, .28), 'timber', 0, .78)
        h.limb([(-.83, sy, .13), (.83, sy, .13)], [.072, .068], 'plank', 7, .90)
        h.limb([(-.80, sy, .23), (.80, sy, .23)], [.058, .056], 'timber', 7, .88)
    for sx in (-.75, .75):
        h.block((sx, 0, -.22), (.10, 1.12, .28), 'timber', 0, .76)
        h.limb([(sx, -.64, .17), (sx, .64, .17)], [.066, .064], 'plank', 7, .86)
    # Corner peg stakes locking the logs
    for sx in (-.75, .75):
        for sy in (-.58, .58):
            h.bar((sx, sy, -.18), (sx, sy, .32), .046, 'timber', .82, 6)
    # Rustic wooden A-frame climbing bean/tomato trellis at back-right corner!
    for tx in (.18, .44, .64):
        h.bar((tx, .16, .16), (tx - .02, .36, .98), .024, 'plank', .92, 5)
        h.bar((tx, .52, .16), (tx - .02, .36, .98), .024, 'plank', .88, 5)
    for hz in (.42, .68, .94):
        frac = (hz - .16) / .82
        h.bar((.14, .16 + frac * .20, hz), (.68, .16 + frac * .20, hz), .018, 'timber', .90, 4)
        if hz < .90:
            h.bar((.14, .52 - frac * .16, hz), (.68, .52 - frac * .16, hz), .018, 'timber', .86, 4)
    # Climbing vine leaves & tiny ripe tomatoes on the trellis
    for i in range(16):
        vx = R.uniform(.18, .64)
        vz = R.uniform(.30, .94)
        vy = .34 + R.uniform(-.14, .12) * (1.0 - (vz - .20) / .85)
        h.solid((vx, vy, vz), (.085, .075, .075), 'leaf' if i % 3 else 'shutter', lambda n: .68 + .28 * n.z, s['ICO1'])
        if i % 3 == 1:
            h.solid((vx, vy - .05, vz - .02), .036, 'roof', lambda n: 1.06, s['ICO1'])
    # Row 1 (front-left): 3 plump leafy cottage cabbages ('shutter' sage green + crinkled outer leaves)
    for cx in (-.52, -.20, .12):
        h.solid((cx, -.34, .27), (.145, .145, .105), 'shutter', lambda n: .74 + .28 * n.z, s['ICO2'], .12)
        for k in range(4):
            a = s['TAU'] * k / 4 + .4
            h.solid((cx + .09 * math.cos(a), -.34 + .09 * math.sin(a), .25), (.08, .08, .055), 'leaf', lambda n: .68 + .26 * n.z, s['ICO1'])
        h.solid((cx, -.34, .34), (.068, .068, .052), 'plaster', lambda n: .96 + .12 * n.z, s['ICO1'])
    # Row 2 (middle-left): 2 warm cottage pumpkins ('roof' orange-terracotta & 'gold') + leafy runner
    for px, py, r, col in ((-.46, .04, .165, 'roof'), (-.08, .02, .145, 'gold')):
        h.solid((px, py, .20 + r * .68), (r, r * .94, r * .74), col, lambda n: .86 + .28 * n.z, s['ICO2'], .08)
        h.bar((px, py, .20 + r * 1.32), (px + .03, py, .20 + r * 1.62), .018, 'leaf', .74, 4)
        h.solid((px + r * .85, py - .08, .23), (.10, .09, .05), 'leaf', lambda n: .68 + .24 * n.z, s['ICO1'])
    # Row 3 (back-left): bushy herbs & leafy greens
    for hx, hy in ((-.52, .36), (-.24, .36), (-.02, .34)):
        h.solid((hx, hy, .29), (.12, .11, .11), 'leaf', lambda n: .66 + .30 * n.z, s['ICO1'])
        h.solid((hx + .03, hy - .02, .36), (.07, .07, .06), 'shutter', lambda n: .80 + .22 * n.z, s['ICO1'])
    # Front-right corner: neat carrots ('roof') with feathery tops & sunny border marigolds ('gold')
    for cx, cy in ((.36, -.34), (.54, -.30), (.46, -.14), (.60, -.12)):
        h.solid((cx, cy, .22), (.042, .042, .052), 'roof', lambda n: 1.04, s['ICO1'])
        h.solid((cx, cy, .30), (.082, .082, .088), 'leaf', lambda n: .74 + .26 * n.z, s['ICO1'])
    for mx, my in ((-.62, -.44), (.62, -.42)):
        h.solid((mx, my, .28), (.075, .075, .06), 'leaf', lambda n: .68 + .26 * n.z, s['ICO1'])
        h.solid((mx, my, .33), (.044, .044, .036), 'gold', lambda n: 1.08, s['ICO1'])
    # Tiny storytelling detail: wooden-handled garden trowel resting on the front-right log
    h.bar((.20, -.56, .29), (.32, -.52, .30), .018, 'plank', .95, 5)
    h.block((.38, -.50, .28), (.11, .06, .016), 'iron', .28, .85)

@prop('p_wattle_garden', '907cb2', 'b8744a')
def build_p_wattle_garden(h, s):
    """Option C: Medieval woven wattle-twig cottage wildflower & herb patch with wicker basket & copper watering can."""
    R = s['R']
    cx_bed, cy_bed = -.10, .04
    rx, ry = .62, .45
    # Recessed rounded earth fill & buried slope skirt (tucked cleanly inside the woven wattle perimeter!)
    h.block((cx_bed, cy_bed, -.22), (.98, .66, .42), 'timber', 0, .44)
    h.solid((cx_bed, cy_bed, .16), (.56, .40, .14), 'timber', lambda n: .44 + .14 * n.z, s['ICO2'], .08)
    # 16 vertical hazel stakes around rounded-rectangle garden bed
    n_stakes = 16
    ring = []
    for i in range(n_stakes):
        a = s['TAU'] * i / n_stakes
        ca, sa = math.cos(a), math.sin(a)
        px = cx_bed + math.copysign(abs(ca) ** .78, ca) * rx
        py = cy_bed + math.copysign(abs(sa) ** .78, sa) * ry
        ring.append((px, py, ca, sa))
        h.bar((px, py, -.22), (px + R.uniform(-.01, .01), py + R.uniform(-.01, .01), .38 + R.uniform(-.02, .03)), .027, 'timber', R.uniform(.78, .92), 5)
    # 5 horizontal interwoven willow/wattle bands (lowest at -0.05 so slopes stay fully woven)
    for row, wz in enumerate((-.05, .04, .13, .22, .31)):
        pts = []
        col = 'plank' if row % 2 == 0 else 'hay'
        li = .88 if row % 2 == 0 else .80
        for i in range(n_stakes + 1):
            px, py, ca, sa = ring[i % n_stakes]
            weave = .026 if (i + row) % 2 == 0 else -.020
            pts.append((px + ca * weave, py + sa * weave, wz + R.uniform(-.006, .006)))
        h.limb(pts, [.024] * len(pts), col, 5, li)
    # Layered organic herb & wildflower foliage clusters inside the wattle fence
    for fx, fy, fz, sx, sy, sz in (
        (-.44, .10, .27, .19, .16, .13), (-.24, .18, .29, .20, .17, .14),
        (-.04, .16, .30, .20, .17, .15), (.18, .14, .28, .19, .16, .13),
        (.26, -.02, .26, .17, .15, .12), (-.38, -.08, .26, .18, .15, .12),
        (-.16, -.12, .27, .19, .16, .13), (.08, -.12, .26, .18, .15, .12),
        (-.10, .02, .29, .19, .16, .14),
    ):
        h.solid((fx, fy, fz), (sx, sy, sz), 'leaf', lambda n: .66 + .30 * n.z, s['ICO1'], .14)
    # Pastel wildflowers: lavender ('roof'), soft rose ('bloom'), buttercup ('gold') & chamomile ('plaster')
    flowers = [
        (-.48, .16, .40, 'roof', .062), (-.34, .24, .43, 'bloom', .060),
        (-.18, .26, .45, 'roof', .064), (.00, .22, .44, 'plaster', .054),
        (.16, .20, .41, 'gold', .054), (.28, .08, .39, 'bloom', .058),
        (-.44, -.04, .38, 'gold', .054), (-.28, -.10, .39, 'plaster', .054),
        (-.10, -.04, .42, 'bloom', .062), (.08, -.08, .39, 'roof', .058),
        (.22, -.14, .36, 'plaster', .052), (-.34, .06, .42, 'roof', .058),
        (-.04, .10, .44, 'gold', .052), (.12, .06, .41, 'bloom', .058),
        (-.20, -.20, .34, 'roof', .052), (.02, -.20, .35, 'bloom', .052),
        (-.38, .20, .38, 'plaster', .048), (.22, .14, .40, 'roof', .052),
    ]
    for fx, fy, fz, col, rad in flowers:
        h.solid((fx, fy, fz), (rad, rad, rad * .86), col, lambda n: .94 + .22 * n.z, s['ICO1'])
        if col == 'plaster':
            h.solid((fx, fy, fz + rad * .58), (.022, .022, .016), 'gold', lambda n: 1.12, s['ICO1'])
    # Storytelling prop 1: Cute woven wicker garden basket tucked beside front-right corner
    bx, by = .66, -.14
    h.limb([(bx, by, -.14), (bx, by, .02), (bx, by, .14), (bx, by, .24)], [.11, .12, .145, .16], 'hay', 10, .92)
    h.limb([(bx, by, .22), (bx, by, .26)], [.165, .155], 'plank', 10, .86)
    # Arched wicker handle + cut blooms peeking out of the basket
    h.limb([(bx - .14, by, .24), (bx - .09, by, .37), (bx, by, .41), (bx + .09, by, .37), (bx + .14, by, .24)], [.016] * 5, 'plank', 5, .88)
    h.solid((bx, by, .25), (.12, .11, .06), 'leaf', lambda n: .68 + .26 * n.z, s['ICO1'])
    for ox, oy, col in ((-.05, -.02, 'bloom'), (.04, .03, 'roof'), (.01, -.04, 'gold')):
        h.solid((bx + ox, by + oy, .30), (.048, .048, .042), col, lambda n: 1.02, s['ICO1'])
    # Storytelling prop 2: Classic hammered copper watering can ('shutter') sitting at front-right
    wx, wy = .44, -.46
    h.limb([(wx, wy, -.12), (wx, wy, .02), (wx, wy, .22), (wx, wy, .25)], [.095, .105, .092, .082], 'shutter', 10, 1.04)
    # Long spout + golden rose head
    h.limb([(wx - .08, wy - .02, .07), (wx - .22, wy - .08, .21), (wx - .26, wy - .10, .24)], [.024, .016, .014], 'shutter', 6, 1.00)
    h.solid((wx - .28, wy - .11, .25), (.038, .038, .032), 'gold', lambda n: 1.14, s['ICO1'])
    # Curved rear & top carrying handle
    h.limb([(wx + .08, wy + .02, .08), (wx + .16, wy + .05, .16), (wx + .11, wy + .03, .28), (wx - .02, wy - .01, .29), (wx - .06, wy - .02, .23)], [.015] * 5, 'shutter', 5, .94)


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
    h.limb([(0, 0, -.20), (0, 0, .03)], [.42, .40], 'timber', 10, .46)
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
        h.bar((.46 * math.cos(a), .46 * math.sin(a), -.18), (0, 0, 1.12), .028, 'timber', .84, 5)
    h.bar((0, 0, 1.10), (0, 0, .68), .012, 'iron', .80, 4)
    h.solid((0, 0, .54), (.18, .18, .15), 'iron', lambda d: .74 + .22 * d.z)
    # 2 cozy split-log adventurer seats flanking the campfire (grounded log supports)
    h.limb([(-.76, -.46, .16), (-.24, -.76, .16)], [.13, .13], 'plank', 8, .92)
    h.limb([(.76, -.46, .16), (.24, -.76, .16)], [.13, .13], 'plank', 8, .92)
    for sx, sy in ((-.66, -.52), (-.34, -.70), (.66, -.52), (.34, -.70)):
        h.bar((sx, sy, -.18), (sx, sy, .14), .06, 'timber', .82, 5)

@prop('p_hero_statue', '487872', 'c8a44e')
def build_p_hero_statue(h, s):
    """Monumental town square Hero Memorial: stepped pedestal + weathered stone knight with golden greatsword."""
    # Grounded stepped carved stone pedestal with golden memorial plaque (down to z=-0.20)
    h.block((0, 0, -.20), (1.16, 1.16, .38), 'stone', 0, .96)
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
# SET 4: WAREHOUSE OVERFLOW PILES — ALL 12 GOODS KINDS (12 props)
# =============================================================================

@prop('p_ovf_wood', '8e5842', '58765c')
def build_p_ovf_wood(h, s):
    """Overflowing pyramid stack of timber logs & cut planks bound by wooden stakes."""
    # Grounded timber skid base
    for sy in (-.42, .42):
        h.block((0, sy, -.16), (1.36, .16, .24), 'timber', 0, .86)
    # 4 side restraining stakes
    for sx in (-.62, .62):
        for sy in (-.38, .38):
            h.bar((sx, sy, -.16), (sx * 1.06, sy, .86), .045, 'timber', .88, 6)
    # Stacked log pyramid (4 + 3 + 2 logs along Y)
    rows = [
        (0.16, [-.42, -.14, .14, .42]),
        (0.40, [-.28, 0.0, .28]),
        (0.64, [-.14, .14]),
    ]
    for zc, xs in rows:
        for i, lx in enumerate(xs):
            jit = s['R'].uniform(-.04, .04)
            h.limb([(lx, -.58 + jit, zc), (lx, .58 + jit, zc)], [.12, .115], 'timber' if i % 2 else 'plank', 8, .92 + .06 * (i % 2))
            # Bright cut log end caps
            for ey in (-.59 + jit, .59 + jit):
                h.solid((lx, ey, zc), (.095, .025, .095), 'sand', lambda d: 1.06)
    # Spilled sawn planks leaning in front
    h.block((.48, -.54, -.04), (.46, .18, .08), 'plank', .32, 1.02)
    h.block((-.42, -.56, -.02), (.42, .16, .07), 'sand', -.24, 1.04)

@prop('p_ovf_stone', '7e7872', '58765c')
def build_p_ovf_stone(h, s):
    """Overflowing mound of dressed limestone & warm sandstone quarry blocks on a timber pallet."""
    # Grounded heavy timber pallet
    h.block((0, 0, -.16), (1.30, 1.12, .22), 'timber', 0, .86)
    # Bottom layer of big cut masonry blocks
    bottom = [
        (-.36, -.26, .48, .44, .32, 'stone', .06),
        (.24, -.24, .52, .44, .30, 'sand', -.05),
        (-.30, .26, .52, .42, .34, 'plaster', -.04),
        (.32, .24, .48, .44, .32, 'stone', .08),
    ]
    for x, y, w, d, ht, col, yaw in bottom:
        h.block((x, y, .05), (w, d, ht), col, yaw, s['R'].uniform(.94, 1.06))
    # Upper stacked blocks + keystone cap
    h.block((-.18, -.06, .36), (.48, .42, .28), 'sand', .18, 1.04)
    h.block((.24, .08, .35), (.44, .38, .26), 'plaster', -.14, 1.06)
    h.block((.02, .0, .62), (.40, .36, .24), 'stone', .28, 1.02)
    # Spilled cobble rocks around the pallet
    for ox, oy, r, col in ((-.68, -.32, .14, 'stone'), (.66, -.26, .13, 'sand'), (.18, -.64, .12, 'plaster'), (-.28, .62, .13, 'stone')):
        h.solid((ox, oy, .06), (r * 1.2, r, r * .8), col, lambda d: .86 + .20 * d.z, s['ICO1'])

@prop('p_ovf_crops', 'c28a38', '58765c')
def build_p_ovf_crops(h, s):
    """Overflowing tied golden wheat sheaves & bursting burlap grain sacks."""
    # Grounded wooden base planks
    h.block((0, 0, -.16), (1.30, 1.12, .20), 'plank', 0, .88)
    # 4 plump bulging burlap grain sacks (stacked 3 bottom + 1 top)
    sacks = [(-.34, -.16, .22, .30), (.18, -.24, .22, .28), (-.08, .24, .22, .30), (-.06, -.04, .50, .28)]
    for sx, sy, sz, sr in sacks:
        h.solid((sx, sy, sz), (sr * 1.15, sr * .95, sr * 1.12), 'plaster', lambda d: .86 + .18 * d.z, s['ICO2'])
        h.limb([(sx, sy, sz + sr * .78), (sx, sy, sz + sr * .98)], [.11, .06], 'sand', 7, .96)
        h.limb([(sx, sy, sz + sr * .80), (sx, sy, sz + sr * .85)], [.115, .115], 'timber', 7, .88)
    # 3 golden tied wheat sheaves leaning against the sacks
    for wx, wy, lean_x in ((.46, .12, -.14), (.34, .34, -.10), (-.48, .24, .12)):
        h.limb([(wx, wy, .02), (wx + lean_x * .5, wy, .44), (wx + lean_x, wy, .92)], [.20, .11, .24], 'gold', 8, 1.06)
        h.limb([(wx + lean_x * .45, wy, .40), (wx + lean_x * .55, wy, .48)], [.125, .125], 'roof', 8, .96)
    # Spilled golden grain mound at the front
    h.solid((.22, -.52, .06), (.28, .22, .12), 'gold', lambda d: .90 + .20 * d.z, s['ICO1'])

@prop('p_ovf_meat', '9c463c', '58765c')
def build_p_ovf_meat(h, s):
    """Overflowing butcher crates & salt-pork barrels heaped with smoked ham roasts."""
    h.block((0, 0, -.16), (1.28, 1.08, .20), 'timber', 0, .86)
    # Two rustic wooden salt-curing barrels + butcher crate
    for bx, by in ((-.38, .18), (.40, .20)):
        h.limb([(bx, by, .0), (bx, by, .30), (bx, by, .60)], [.21, .25, .21], 'plank', 9, .92)
        for rz in (.14, .46):
            h.limb([(bx, by, rz), (bx, by, rz + .04)], [.245, .245], 'iron', 9, .80)
    h.block((.0, -.20, .02), (.68, .50, .38), 'plank', .06, .95)
    h.block((.0, -.20, .38), (.72, .54, .05), 'timber', .06, .90)
    # Draped white butcher linen & smoked ham roasts heaped on top!
    h.block((-.04, -.20, .42), (.56, .42, .05), 'plaster', .08, 1.04)
    hams = [(-.16, -.22, .52, .18), (.14, -.18, .54, .19), (.0, -.04, .64, .17), (-.36, .18, .66, .16)]
    for hx, hy, hz, hr in hams:
        h.solid((hx, hy, hz), (hr * 1.25, hr * .85, hr * .78), 'roof', lambda d: .86 + .20 * d.z, s['ICO2'])
        h.solid((hx + hr * .95, hy, hz), (.06, .05, .05), 'plaster', lambda d: 1.08)
    # Small spice/salt sack beside crate
    h.solid((.48, -.34, .16), (.18, .16, .20), 'plaster', lambda d: .94, s['ICO1'])

@prop('p_ovf_bread', 'b87834', '6c8266')
def build_p_ovf_bread(h, s):
    """Overflowing bakery wicker baskets & wooden trays heaped with golden loaves."""
    h.block((0, 0, -.16), (1.28, 1.08, .20), 'plank', 0, .90)
    # Low baker's wooden table-crate + 3 overflowing woven bread baskets
    h.block((-.18, .08, .02), (.74, .62, .36), 'plank', -.05, .94)
    baskets = [(-.22, .08, .38, .26), (.38, -.12, .04, .26), (.24, .30, .04, .24), (-.42, -.34, .04, .22)]
    for bx, by, bz, br in baskets:
        h.limb([(bx, by, bz), (bx, by, bz + .26)], [br * .82, br], 'sand', 10, .92)
        h.limb([(bx, by, bz + .24), (bx, by, bz + .28)], [br * 1.04, br * 1.04], 'plank', 10, .90)
        # Plump golden boule loaves heaped inside
        for lx, ly, lz in ((-.07, -.04, .28), (.08, .03, .29), (0, .0, .38)):
            h.solid((bx + lx, by + ly, bz + lz), (.14, .11, .085), 'gold', lambda d: .88 + .24 * d.z, s['ICO2'])
            h.block((bx + lx, by + ly, bz + lz + .06), (.09, .025, .025), 'plaster', .4, 1.08)
    # Long crusty baguettes poking up out of the main basket
    for ang, ox in ((.22, -.30), (-.18, -.14)):
        h.limb([(ox, .08, .54), (ox + ang * .4, .02, .94)], [.055, .045], 'gold', 7, 1.04)

@prop('p_ovf_wool', 'c8b8a4', '58765c')
def build_p_ovf_wool(h, s):
    """Overflowing tied bales of fluffy cream & ivory raw wool strapped with leather bands."""
    h.block((0, 0, -.16), (1.30, 1.12, .20), 'timber', 0, .86)
    # 5 plump fluffy wool bales stacked in a cozy mound
    bales = [
        (-.32, -.20, .20, .36, .28, .24, .08, 'plaster'),
        (.28, -.18, .20, .36, .28, .24, -.10, 'sand'),
        (-.26, .28, .20, .36, .28, .24, -.06, 'plaster'),
        (.28, .26, .20, .34, .26, .24, .12, 'plaster'),
        (.0, .02, .52, .38, .30, .26, .22, 'plaster'),
    ]
    for bx, by, bz, rx, ry, rz, yaw, col in bales:
        h.solid((bx, by, bz), (rx, ry, rz), col, lambda d: .92 + .14 * d.z, s['ICO2'])
        # Soft fluffy puff tufts on sides
        for dx in (-.16, .16):
            h.solid((bx + dx, by, bz + .04), (rx * .55, ry * .78, rz * .78), col, lambda d: .96 + .10 * d.z, s['ICO1'])
        # Dark leather tie straps around each bale
        h.block((bx, by, bz - rz * .92), (.05, ry * 2.04, rz * 1.88), 'timber', yaw, .86)
    # Loose fluffy wool basket spilled in front
    h.limb([(.04, -.54, .0), (.04, -.54, .22)], [.16, .20], 'plank', 8, .90)
    h.solid((.04, -.54, .26), (.22, .20, .14), 'plaster', lambda d: 1.04, s['ICO2'])

@prop('p_ovf_cloth', 'b25c4c', '4f7c78')
def build_p_ovf_cloth(h, s):
    """Overflowing draper's crate & colorful hand-dyed pastel fabric bolts."""
    h.block((0, 0, -.16), (1.30, 1.12, .20), 'timber', 0, .86)
    # Open wooden draper crate base
    h.block((0, .06, .02), (1.06, .76, .34), 'plank', .04, .92)
    h.block((0, .06, .34), (1.10, .80, .05), 'timber', .04, .88)
    # Horizontal stacked bolts of hand-dyed cloth (sage-teal, dusty terracotta, warm ochre, cream)
    bolts = [
        (-.30, .08, .48, 'shutter', 1.06),
        (.02, .08, .48, 'roof', 1.04),
        (.32, .08, .48, 'gold', 1.06),
        (-.16, .08, .70, 'plaster', 1.06),
        (.16, .08, .70, 'shutter', 1.02),
        (.0, .08, .90, 'roof', 1.08),
    ]
    for bx, by, bz, col, li in bolts:
        h.limb([(bx, by - .36, bz), (bx, by + .36, bz)], [.125, .125], col, 9, li)
        # Rolled inner fabric spiral end cap
        for ey in (by - .37, by + .37):
            h.solid((bx, ey, bz), (.08, .02, .08), 'plaster', lambda d: 1.04)
    # Upright leaning fabric bolts & draped cloth edge in front!
    for ox, col in ((-.46, 'gold'), (.46, 'shutter')):
        h.limb([(ox, -.42, .02), (ox * .88, -.32, .78)], [.105, .10], col, 8, 1.04)
    h.block((.02, -.34, .06), (.34, .08, .36), 'roof', .08, 1.02)

@prop('p_ovf_ale', '9a5a38', '58765c')
def build_p_ovf_ale(h, s):
    """Overflowing pyramid of iron-hooped oak ale kegs, upright barrels & frothy crate."""
    h.block((0, 0, -.16), (1.32, 1.12, .20), 'timber', 0, .86)
    # 3 lying oak kegs on bottom + 2 on second row + 1 crowning keg
    kegs = [
        (-.36, .0, .24), (.0, .0, .24), (.36, .0, .24),
        (-.18, .0, .54), (.18, .0, .54),
        (.0, .0, .84),
    ]
    for kx, ky, kz in kegs:
        h.limb([(kx, ky - .34, kz), (kx, ky, kz), (kx, ky + .34, kz)], [.15, .185, .15], 'plank', 9, .94)
        for hy in (-.20, .20):
            h.limb([(kx, ky + hy - .02, kz), (kx, ky + hy + .02, kz)], [.18, .18], 'iron', 9, .78)
        # Brass tap spigot on front face
        h.limb([(kx, ky - .34, kz - .04), (kx, ky - .42, kz - .06)], [.028, .022], 'gold', 6, 1.15)
    # Upright overflow ale barrel & wooden mug crate beside the stack
    h.limb([(.56, -.36, .0), (.56, -.36, .28), (.56, -.36, .56)], [.16, .20, .16], 'timber', 9, .90)
    h.block((-.48, -.42, .02), (.38, .30, .26), 'plank', .22, .96)
    for mx in (-.55, -.41):
        h.limb([(mx, -.42, .26), (mx, -.42, .40)], [.055, .05], 'gold', 7, 1.12)

@prop('p_ovf_ore', '8c503c', '4a5864')
def build_p_ovf_ore(h, s):
    """Overflowing timber ore bin heaped with dark iron-ore boulders & glinting copper-iron veins."""
    h.block((0, 0, -.16), (1.30, 1.12, .20), 'timber', 0, .84)
    # Heavy mine-timber ore crib walls
    h.block((0, 0, .02), (1.06, .92, .36), 'timber', 0, .86)
    # Heaped jagged dark iron-ore boulders overflowing the crib!
    rocks = [
        (-.26, -.16, .34, .28, 'iron'), (.24, -.18, .36, .27, 'stone'),
        (-.22, .22, .38, .29, 'iron'), (.26, .20, .35, .26, 'iron'),
        (.0, .02, .56, .32, 'iron'), (-.14, -.04, .70, .22, 'stone'), (.16, .08, .66, .22, 'iron'),
    ]
    for rx, ry, rz, rad, col in rocks:
        h.solid((rx, ry, rz), (rad * 1.15, rad * .95, rad * .88), col, lambda d: .74 + .28 * d.z, s['ICO1'])
        # Gleaming metallic ore flecks (rust-copper & gold glint)
        h.solid((rx + rad * .42, ry - rad * .28, rz + rad * .22), (.07, .06, .06), 'roof' if col == 'iron' else 'gold', lambda d: 1.18)
    # Spilled ore chunks outside the crib
    for ox, oy, r in ((-.62, -.34, .14), (.62, -.28, .15), (.08, -.60, .13), (-.52, .44, .12)):
        h.solid((ox, oy, .06), (r * 1.2, r, r * .85), 'iron', lambda d: .78 + .22 * d.z, s['ICO1'])

@prop('p_ovf_tools', '8e5842', '4d7672')
def build_p_ovf_tools(h, s):
    """Overflowing smithy tool crates & barrel packed with pickaxes, hammers, saws & shovels."""
    h.block((0, 0, -.16), (1.28, 1.08, .20), 'timber', 0, .86)
    # Main open wooden tool crate + upright tool barrel
    h.block((-.16, .04, .02), (.78, .64, .42), 'plank', .05, .92)
    h.block((-.16, .04, .42), (.82, .68, .05), 'timber', .05, .88)
    h.limb([(.42, .12, .0), (.42, .12, .26), (.42, .12, .52)], [.18, .21, .18], 'plank', 9, .92)
    h.limb([(.42, .12, .14), (.42, .12, .18)], [.205, .205], 'iron', 9, .80)
    # Pickaxes & sledgehammers poking up out of crate & barrel!
    for tx, ty, lean in ((.38, .10, .18), (.48, .16, -.16), (-.32, .06, -.22), (-.04, .14, .16)):
        h.bar((tx, ty, .36), (tx + lean, ty - .06, 1.04), .030, 'timber', .92, 6)
        # Curved steel pickaxe / hammer head
        h.block((tx + lean, ty - .06, 1.00), (.34, .07, .09), 'iron', lean * 2.0, .86)
        h.block((tx + lean, ty - .06, 1.02), (.10, .09, .11), 'gold', lean * 2.0, 1.12)
    # Leaning saw & shovel in front of crate
    h.bar((-.28, -.42, .04), (.12, -.30, .78), .028, 'timber', .94, 5)
    h.block((-.32, -.44, .04), (.22, .04, .26), 'iron', .25, .88)
    # Coiled iron chains / spare metal ingots beside crate
    for ix in (.10, .28):
        h.block((ix, -.40, .02), (.14, .28, .09), 'iron', .18, .86)

@prop('p_ovf_fish', '7e5a44', '6c98a6')
def build_p_ovf_fish(h, s):
    """Overflowing fishmonger crates & brine barrels heaped with plump silver-teal fish & nets."""
    h.block((0, 0, -.16), (1.28, 1.08, .20), 'timber', 0, .86)
    # Two tilted fish crates + salt-brine barrel
    h.block((-.22, -.12, .02), (.72, .54, .34), 'plank', .14, .92)
    h.block((.34, .14, .02), (.62, .50, .30), 'plank', -.18, .90)
    h.limb([(-.38, .34, .0), (-.38, .34, .26), (-.38, .34, .52)], [.18, .21, .18], 'timber', 9, .88)
    # Plump painted silver-teal fish overflowing both crates and the barrel!
    fish_spots = [
        (-.36, -.16, .38, .20), (-.16, -.08, .42, -.35), (-.04, -.22, .40, .55), (-.22, .02, .48, .10),
        (.24, .12, .36, -.20), (.42, .18, .38, .42), (.32, .04, .44, -.55),
        (-.38, .34, .56, .30), (-.30, .38, .58, -.40),
    ]
    for fx, fy, fz, fyaw in fish_spots:
        dx, dy = math.cos(fyaw) * .16, math.sin(fyaw) * .16
        h.limb([(fx - dx, fy - dy, fz), (fx, fy, fz + .03), (fx + dx, fy + dy, fz)], [.03, .085, .05], 'shutter', 7, 1.08)
        # Silvery belly highlight
        h.solid((fx, fy, fz - .01), (.09, .05, .04), 'plaster', lambda d: 1.08)
    # Coiled cream fishing net rope draped in front
    h.solid((.28, -.44, .10), (.24, .20, .14), 'sand', lambda d: .94 + .12 * d.z, s['ICO1'])

@prop('p_ovf_fruit', 'b84c44', '58765c')
def build_p_ovf_fruit(h, s):
    """Overflowing orchard crates & wicker bushel baskets heaped with rosy apples & golden pears."""
    h.block((0, 0, -.16), (1.30, 1.10, .20), 'plank', 0, .88)
    # Two rustic orchard crates + two woven bushel baskets
    h.block((-.26, .10, .02), (.66, .56, .34), 'plank', -.08, .94)
    h.block((.34, -.12, .02), (.60, .52, .30), 'plank', .16, .92)
    for bx, by, br in ((-.36, -.36, .22), (.34, .34, .24)):
        h.limb([(bx, by, .02), (bx, by, .30)], [br * .80, br], 'sand', 9, .94)
    # Heaped mounds of rosy apples (roof), golden pears (gold) & sweet berries (bloom) + fresh leaves!
    piles = [
        (-.26, .10, .38, 'roof', 'gold'),
        (.34, -.12, .34, 'gold', 'roof'),
        (-.36, -.36, .32, 'bloom', 'roof'),
        (.34, .34, .32, 'roof', 'bloom'),
    ]
    for px, py, pz, c1, c2 in piles:
        for i in range(7):
            a = s['TAU'] * i / 6.0
            r = 0.0 if i == 6 else .13
            zh = .10 if i == 6 else .02 + (i % 2) * .04
            h.solid((px + r * math.cos(a), py + r * math.sin(a), pz + zh), .082, c1 if i % 2 == 0 else c2, lambda d: .90 + .22 * d.z)
        h.solid((px + .10, py - .08, pz + .11), (.08, .05, .04), 'leaf', lambda d: .96)
    # Spilled apples rolling on the ground
    for sx, sy, col in ((.02, -.52, 'roof'), (.16, -.46, 'gold'), (-.12, -.56, 'roof')):
        h.solid((sx, sy, .06), .068, col, lambda d: 1.04)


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
        # ของชิ้นเล็กที่เห็นใกล้: ขอบมนและเหลี่ยมถี่ขึ้น (dabs.Shape.soft)
        h.soft = True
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
