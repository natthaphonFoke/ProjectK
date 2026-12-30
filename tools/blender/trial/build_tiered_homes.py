"""Build the Tier 1/2/3 differentiated painterly residential house models for ProjectK (Option A):
Includes relaxed low-pitched roofs (~26-34 deg) mixed with gentle medium gables (~38 deg) so the skyline feels warm & natural:
- Tier 1 (Small All-Wood 1x1 Cabins, fits +-1.05, height ~2.0-2.4m):
    t1_wood_thatch  : Low-pitched (~30 deg) plank cabin with golden thatched roof, firewood & barrel
    t1_wood_shingle : Extra-low (~27 deg) wide-eave plank cabin with wood-shingle roof & chopping stump
    t1_log_cabin    : Gentle-gable (~38 deg) interlocking log cabin with mossy roof & firewood lean-to
    t1_wood_lean    : Low-pitched (~30 deg) plank cottage with side storage shed & log bench
- Tier 2 (2-Story Stone + Half-Timbered 2x2 Houses, fits +-2.05, height ~4.0-4.4m):
    t2_stone_timber : Relaxed low-roof (~30 deg) L-shaped 2-story stone ground + jettied half-timbered upper
    t2_low_gable    : Wide-eave chalet-style low-roof (~26 deg) 2-story stone+wood house with long wooden balcony
  (Paired with t2_townhouse, t2_arcade, t2_harbour copied from assets/incoming/fantasy_buildings)
- Tier 3 (Grand Multi-Wing Manors, balanced stately roofs):
    t3_grand_estate : 3x3 L-shaped 2.5-story grand estate (~32 deg roof) + balanced octagonal turret + courtyard fountain
    t3_low_manor    : 3x3 wide-eave low-roof (~26 deg) noble villa manor with arched stone portico, upper veranda & fountain
    t3_noble_villa  : 2x2 3-story noble manor (~31 deg roof) + balanced corner turret + arched portal
  (Paired with t3_courtyard_manor 4x4 copied from assets/incoming/fantasy_buildings/h_house_merged.glb)

Usage: model-python tools/blender/trial/build_tiered_homes.py [name1 name2 ...]
"""
import math
import os
import sys
import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER_DIR = os.path.dirname(HERE)
OUT = os.path.join(BLENDER_DIR, '..', '..', 'assets', 'models', 'homes')
os.makedirs(OUT, exist_ok=True)
sys.path.insert(0, BLENDER_DIR)
import dabs
import house_kit
from mathutils import Vector

_SHARED_SRC = open(os.path.join(HERE, 'shared.py'), encoding='utf8').read()

MODELS = {}


def model(name, roof='945c46', shutter='4e7a72'):
    def deco(fn):
        MODELS[name] = (fn, roof, shutter)
        return fn
    return deco


def _topiary(h, x, y, z=0.0):
    """Trimmed storybook stone urn with round topiary bush for Tier 3 manors."""
    h.limb([(x, y, z), (x, y, z + .14), (x, y, z + .34)], [.15, .11, .17], 'sand', 8, .96)
    h.solid((x, y, z + .54), (.22, .22, .24), 'leaf', lambda d: .74 + .32 * d.z)
    for k in range(8):
        a = k * math.tau / 8.0
        h.dab(Vector((x + .17 * math.cos(a), y + .17 * math.sin(a), z + .54 + .05 * math.sin(k * 2.1))),
              Vector((math.cos(a), math.sin(a), .4)), .08, .06, 'leaf' if k % 3 else 'bloom', .92)


def _mini_fountain(h, cx, cy):
    """Low stone courtyard basin fountain with shimmering water disc for Tier 3 manors."""
    n = 10
    r = .54
    for k in range(n):
        a = math.tau * k / n
        h.block((cx + r * math.cos(a), cy + r * math.sin(a), 0.0), (.18, .36, .34), 'stone', a, .96)
    h.face([Vector((cx + (r - .07) * math.cos(math.tau * k / n), cy + (r - .07) * math.sin(math.tau * k / n), .27))
            for k in range(n)], 'glass', 1.05, Vector((0, 0, 1)))
    h.limb([(cx, cy, .05), (cx, cy, .62), (cx, cy, .76)], [.16, .10, .18], 'sand', 8, 1.02)
    h.solid((cx, cy, .86), (.11, .11, .14), 'gold', lambda d: .85 + .22 * d.z)


# =============================================================================
# TIER 1 : SMALL ALL-WOOD CABINS (1x1 cell = 2x2 units, keep inside +-1.05)
# =============================================================================

@model('t1_wood_thatch', 'b88e4c', '5e7d58')
def build_t1_wood_thatch(h, s):
    """Low-pitched (~30 deg) 1x1 plank cabin with warm golden thatched roof, firewood & barrel."""
    h.block((-.04, .06, -.10), (1.44, 1.28, .22), 'timber', 0, .82)
    W = h.plank_box(-.74, .66, -.56, .68, .08, 1.22)
    # Relaxed low roof: wall 1.14m, gable rise only 0.62m (~30 deg) with cozy wide eaves!
    h.gable(-.74, .66, -.56, .68, 1.22, 1.84, 'x', .28, .24, .05, 'hay', 'plank')
    h.door(W[0], .50, .50, .98, 'timber', False)
    h.block((-.24, -.72, 0.0), (.62, .30, .10), 'plank', 0, .90)
    h.window(W[0], 1.06, .36, .28, .36, True, False)
    h.window(W[1], .62, .36, .28, .36, False, False)
    h.window(W[2], .70, .36, .30, .36, False, False)
    h.window(W[3], .62, .36, .28, .36, True, False)
    h.chimney(-.36, .34, 1.15, 2.08, .26, 'stone')
    h.logs(.84, .10, 0.0, .62, 3, .075, 'y')
    h.barrel(-.88, -.32, .15, .36)
    h.shrub(.76, -.66, .17, 10, 'gold')


@model('t1_wood_shingle', '8a6042', '567a64')
def build_t1_wood_shingle(h, s):
    """Extra-low (~27 deg) wide-eave 1x1 plank cabin with wood-shingle roof & chopping stump."""
    h.block((.02, .08, -.10), (1.38, 1.32, .22), 'timber', 0, .84)
    W = h.plank_box(-.66, .70, -.54, .70, .08, 1.26)
    # Extra-low relaxed chalet roof: gable rise only 0.54m (~27 deg) with generous eaves!
    h.gable(-.66, .70, -.54, .70, 1.26, 1.80, 'y', .28, .26, .04, 'roof', 'plank')
    h.door(W[0], .88, .50, 1.00, 'timber', False)
    h.shed(W[0], .50, 1.24, 1.04, 1.22, .40, 'roof', True, 0)
    h.block((.22, -.70, 0.0), (.60, .28, .10), 'plank', 0, .92)
    h.window(W[0], .34, .38, .28, .36, True, True)
    h.window(W[1], .62, .38, .28, .36, True, False)
    h.window(W[2], .68, .38, .30, .36, False, False)
    h.window(W[3], .62, .38, .28, .36, False, False)
    h.chimney(.32, .34, 1.25, 2.06, .26, 'stone')
    h.limb([(-.76, -.74, 0.0), (-.76, -.74, .26)], [.16, .14], 'timber', 8, .92)
    h.bar((-.76, -.74, .26), (-.58, -.82, .62), .018, 'plank')
    h.quad([Vector((-.84, -.74, .24)), Vector((-.70, -.70, .26)), Vector((-.71, -.72, .40)), Vector((-.83, -.75, .38))], 'iron', 1.05, Vector((0, -1, 0)))
    s['crate'](h, .82, -.12, 0.0, .24, .25)
    h.shrub(-.84, .18, .18, 12, 'bloom')


@model('t1_log_cabin', '687646', 'a25c42')
def build_t1_log_cabin(h, s):
    """Gentle-gable (~38 deg) 1x1 interlocking log cabin with mossy roof & firewood lean-to."""
    h.block((-.12, .06, -.10), (1.30, 1.26, .22), 'timber', 0, .80)
    W = h.log_box(-.76, .52, -.54, .66, .08, 1.22)
    # Softened medium-gentle gable (0.78m rise instead of 1.18m) for variety alongside low roofs
    h.gable(-.76, .52, -.54, .66, 1.22, 2.00, 'x', .26, .24, .06, 'roof', 'plank')
    h.door(W[0], .82, .48, .98, 'timber', False)
    h.block((.06, -.70, 0.0), (.56, .28, .09), 'plank', 0, .90)
    h.window(W[0], .34, .36, .26, .34, True, True)
    h.window(W[2], .64, .36, .28, .36, False, False)
    h.window(W[3], .60, .36, .28, .36, True, False)
    h.shed(W[1], .12, 1.08, .82, 1.08, .44, 'roof', True, 0)
    h.logs(.72, .08, 0.0, .68, 3, .075, 'y')
    h.chimney(-.40, .34, 1.20, 2.24, .26, 'stone')
    h.ivy(W[3], .48, 1.05, .36, 4)
    h.shrub(-.84, -.58, .18, 12, 'gold')


@model('t1_wood_lean', '9a6b48', '4e7a68')
def build_t1_wood_lean(h, s):
    """Low-pitched (~30 deg) 1x1 wood cottage with side storage lean-to, log bench & wildflowers."""
    h.block((.08, .06, -.10), (1.34, 1.28, .22), 'timber', 0, .82)
    W = h.plank_box(-.56, .74, -.54, .68, .08, 1.24)
    # Low country roof: 0.60m rise (~30 deg)
    h.gable(-.56, .74, -.54, .68, 1.24, 1.84, 'x', .26, .24, .05, 'hay', 'plank')
    S = h.plank_box(-.94, -.54, -.26, .58, .06, .88)
    h.shed(W[3], .12, .94, .82, 1.04, .42, 'roof', False, 0)
    h.door(W[0], .46, .48, .98, 'timber', False)
    h.window(W[0], .96, .38, .28, .36, True, True)
    h.window(W[1], .60, .38, .28, .36, True, False)
    h.window(W[2], .64, .38, .30, .36, False, False)
    h.chimney(.40, .36, 1.22, 2.08, .25, 'stone')
    h.limb([(.16, -.80, .18), (.76, -.80, .18)], [.11, .11], 'timber', 7, .94)
    h.shrub(-.78, -.64, .18, 14, 'bloom')
    h.barrel(.86, -.44, .14, .34)


# =============================================================================
# TIER 2 : 2-STORY STONE + HALF-TIMBERED HOUSES (2x2 cell = 4x4 units, +-2.05)
# =============================================================================

@model('t2_stone_timber', '8f5646', '4a7a70')
def build_t2_stone_timber(h, s):
    """2x2 Relaxed low-roof (~30 deg) L-shaped 2-story stone ground + jettied half-timbered upper."""
    # Main rear 2-story wing with lower, warmer roof (0.92m rise instead of 1.46m!)
    B1 = h.stone_box(-1.62, 1.56, -.30, 1.38, 0.0, 1.54, 'stone', 5, 'sand')
    W1 = h.timber_box(-1.72, 1.66, -.40, 1.46, 1.54, 2.98, .86, .44)
    h.gable(-1.72, 1.66, -.40, 1.46, 2.98, 3.90, 'x', .34, .28, .05, 'roof', 'timber')
    # Forward projecting left wing with matching low gable (~30 deg)
    B2 = h.stone_box(-1.60, .06, -1.26, -.22, 0.0, 1.54, 'stone', 5, 'sand')
    W2 = h.timber_box(-1.68, .14, -1.36, -.22, 1.54, 2.92, .82, .42)
    h.gable(-1.68, .14, -1.36, .10, 2.92, 3.74, 'y', .30, .26, .04, 'roof', 'timber')
    for ux in (-1.40, -.76, -.12):
        h.block((ux, -1.30, 1.38), (.11, .24, .18), 'timber', 0, .90)
    for ux in (.44, 1.18):
        h.block((ux, -.34, 1.38), (.11, .24, .18), 'timber', 0, .90)
    h.door(B1[0], 2.38, .74, 1.36, 'sand', True, True)
    h.shed(B1[0], 1.88, 2.96, 1.46, 1.76, .64, 'roof', True, 0)
    h.lamp(B1[0], 1.86, 1.24)
    h.block((.76, -.54, 0.0), (1.02, .50, .10), 'stone', 0, .98)
    h.window(B2[0], .83, .58, .44, .56, True, True)
    h.window(W2[0], .50, .44, .38, .54, True, True)
    h.window(W2[0], 1.32, .44, .38, .54, True, True)
    h.window(W1[0], 2.36, .46, .42, .56, True, True)
    h.window(W1[1], .92, .46, .42, .56, True, True)
    h.window(B1[1], .84, .58, .42, .54, False, True)
    h.window(W1[3], .92, .46, .42, .56, True, False)
    h.window(W2[3], .58, .46, .38, .54, True, True)
    for u in (.84, 1.72, 2.60):
        h.window(W1[2], u, .46, .42, .56, True, u != 1.72)
    h.window(B1[2], 1.04, .58, .44, .54, False, False)
    h.window(B1[2], 2.24, .58, .44, .54, False, False)
    h.chimney(-1.02, .86, 2.8, 4.32, .38, 'stone')
    h.ivy(B2[0], .14, 1.65, .24, 4)
    h.ivy(B1[1], .24, 1.75, .44, 5)
    h.ivy(B1[2], 1.40, 1.80, .80, 6)
    h.barrel(1.74, -.46, .18, .42)
    h.shrub(1.66, -1.16, .24, 20, 'bloom')
    h.shrub(-1.68, -1.48, .22, 16, 'gold')


@model('t2_low_gable', 'a4684a', '4e7a6c')
def build_t2_low_gable(h, s):
    """2x2 Wide-eave low-roof (~26 deg) Alpine/Ghibli chalet: stone ground + timber upper + full front balcony!"""
    # Broad stone ground floor + wide half-timbered upper floor
    B = h.stone_box(-1.58, 1.58, -.82, 1.24, 0.0, 1.56, 'stone', 5, 'sand')
    W = h.timber_box(-1.62, 1.62, -.86, 1.28, 1.56, 2.98, .82, .42)
    # Very gentle, wide-eaved low chalet roof: only 0.78m rise (~26 deg) with deep overhanging eaves (0.38m)!
    h.gable(-1.62, 1.62, -.86, 1.28, 2.98, 3.76, 'x', .38, .32, .04, 'roof', 'timber')

    # Full-width sunny wooden front balcony on 2nd floor supported by heavy timber brackets!
    bal_y0, bal_y1, bal_z = -1.46, -.84, 1.56
    h.block((0.0, (bal_y0 + bal_y1) * .5, bal_z - .04), (3.18, .66, .09), 'plank', 0, .94)
    for bx in (-1.42, -.52, .52, 1.42):
        # Diagonal timber brackets under balcony
        h.bar((bx, -.86, 1.06), (bx, -1.36, 1.52), .055, 'timber', .88)
        # Balcony railing posts
        h.bar((bx, bal_y0 + .05, bal_z), (bx, bal_y0 + .05, bal_z + .56), .045, 'timber', .92)
    # Top & mid balcony rails + side return rails
    h.bar((-1.48, bal_y0 + .05, bal_z + .54), (1.48, bal_y0 + .05, bal_z + .54), .042, 'timber', .96)
    h.bar((-1.48, bal_y0 + .05, bal_z + .28), (1.48, bal_y0 + .05, bal_z + .28), .028, 'plank', .92)
    for sx in (-1.46, 1.46):
        h.bar((sx, bal_y0 + .05, bal_z + .54), (sx, -.86, bal_z + .54), .040, 'timber', .94)
        h.bar((sx, bal_y0 + .05, bal_z + .28), (sx, -.86, bal_z + .28), .026, 'plank', .90)
    # Blooming flower boxes perched right along the balcony railing!
    for fx in (-.96, 0.0, .96):
        h.block((fx, bal_y0 - .02, bal_z + .44), (.54, .18, .16), 'timber', 0, .90)
        h.solid((fx, bal_y0 - .04, bal_z + .60), (.24, .12, .11), 'leaf', lambda d: .78 + .25 * d.z)
        col_b = 'bloom' if fx != 0.0 else 'gold'
        for dx in (-.16, -.05, .06, .16):
            h.dab(Vector((fx + dx, bal_y0 - .10, bal_z + .66)), Vector((0, -.7, .7)), .06, .05, col_b, 1.04)

    # Cozy stone arched entrance under balcony + warm lantern + wooden bench
    h.door(B[0], 1.58, .78, 1.36, 'sand', True, True)
    h.block((0.0, -1.04, 0.0), (1.16, .48, .10), 'stone', 0, .98)
    h.lamp(B[0], 1.02, 1.24)
    h.lamp(B[0], 2.14, 1.24)
    h.window(B[0], .56, .58, .42, .54, True, True)
    h.window(B[0], 2.60, .58, .42, .54, True, True)

    # Upper windows + balcony doorway
    h.door(W[0], 1.62, .62, 1.18, 'timber', False)
    h.window(W[0], .62, .44, .44, .56, True, True)
    h.window(W[0], 2.62, .44, .44, .56, True, True)
    # Side & rear windows
    for side_w in (W[1], W[3]):
        h.window(side_w, 1.06, .44, .44, .56, True, True)
    for side_b in (B[1], B[3]):
        h.window(side_b, 1.02, .58, .42, .54, False, True)
    for u in (.84, 1.62, 2.40):
        h.window(W[2], u, .44, .42, .56, True, u != 1.62)
    h.window(B[2], .96, .58, .44, .54, False, False)
    h.window(B[2], 2.20, .58, .44, .54, False, False)

    # Warm chimney + firewood under balcony + ivy & shrubs
    h.chimney(1.06, .66, 2.9, 4.18, .38, 'stone')
    h.logs(-1.18, -1.10, 0.0, .62, 3, .075, 'x')
    h.barrel(1.36, -1.14, .17, .40)
    h.ivy(B[1], .30, 1.80, .48, 5)
    h.ivy(B[2], 1.50, 1.85, .85, 6)
    h.shrub(1.74, -.72, .22, 16, 'bloom')
    h.shrub(-1.74, -.64, .22, 14, 'gold')


# =============================================================================
# TIER 3 : GRAND MULTI-WING MANORS (Stately & Balanced Proportions)
# =============================================================================

@model('t3_grand_estate', '6e4158', 'd8a84a')
def build_t3_grand_estate(h, s):
    """3x3 Grand L-shaped 2.5-story noble estate (~32 deg stately roof) + octagonal turret + fountain."""
    B1 = h.stone_box(-2.68, 2.58, .12, 2.54, 0.0, 1.82, 'stone', 5, 'sand')
    W1 = h.timber_box(-2.78, 2.68, .02, 2.64, 1.82, 3.64, .88, .48)
    # Lowered stately gable (~32 deg, 1.24m rise instead of 2.08m!) with generous eaves
    h.gable(-2.78, 2.68, .02, 2.64, 3.64, 4.88, 'x', .36, .30, .06, 'roof', 'timber')
    h.dormer(-1.30, .20, .95, 3.92, .64, .50)
    h.dormer(1.12, .20, .95, 3.92, .64, .50)
    h.dormer(-1.05, 2.46, 1.65, 3.92, .64, .50)
    h.dormer(1.05, 2.46, 1.65, 3.92, .64, .50)

    # Projecting West (left) 2-story noble wing with matching relaxed roof (~31 deg)
    B2 = h.stone_box(-2.64, -.58, -2.26, .20, 0.0, 1.72, 'stone', 5, 'sand')
    W2 = h.timber_box(-2.72, -.50, -2.36, .20, 1.72, 3.42, .84, .44)
    h.gable(-2.72, -.50, -2.36, .60, 3.42, 4.44, 'y', .32, .26, .05, 'roof', 'timber', (1, 0))

    # Balanced octagonal stone corner turret (not overly spiky!)
    tx, ty = 1.74, -.42
    s['tower'](h, tx, ty, .84, 0.0, 4.46, 8, 'sand', 5, .98)
    s['band'](h, tx, ty, .84, 1.82, .14, .08, 8, 'stone')
    s['band'](h, tx, ty, .84, 3.48, .14, .08, 8, 'stone')
    s['band'](h, tx, ty, .84, 4.34, .16, .12, 8, 'timber')
    h.spire(tx, ty, 1.08, 4.48, 6.08, 8, .14, 'roof')
    h.bar((tx, ty, 6.02), (tx, ty, 6.50), .026, 'gold')
    h.solid((tx, ty, 6.28), (.11, .11, .12), 'gold', lambda d: .88 + .20 * d.z)
    h.quad([Vector((tx, ty, 6.40)), Vector((tx + .32, ty, 6.44)), Vector((tx, ty, 6.52)), Vector((tx - .16, ty, 6.46))],
           'gold', 1.05, Vector((0, -1, 0)))

    # Grand arched main entrance on B1 facing courtyard + stone steps + lamps + topiary urns
    h.door(B1[0], 3.16, .96, 1.56, 'sand', True, True)
    h.block((.48, -.20, 0.0), (1.42, .62, .14), 'sand', 0, 1.02)
    h.block((.48, -.10, .14), (1.18, .38, .12), 'sand', 0, 1.05)
    h.lamp(B1[0], 2.48, 1.38)
    h.lamp(B1[0], 3.84, 1.38)
    _topiary(h, -.28, -.32)
    _topiary(h, 1.24, -.32)
    h.door(B2[0], 1.03, .76, 1.40, 'sand', True, True)
    h.lamp(B2[0], 1.58, 1.30)

    for u in (2.40, 3.30, 4.18):
        h.window(W1[0], u, .54, .44, .64, True, True)
    for u in (.92, 1.98, 3.10, 4.18):
        h.window(W1[2], u, .54, .44, .64, True, u in (.92, 3.10))
    for u in (1.15, 2.65, 4.15):
        h.window(B1[2], u, .64, .46, .62, False, False)
    h.window(W1[1], 1.35, .54, .44, .64, True, True)
    h.window(W1[3], 1.35, .54, .44, .64, True, True)
    h.window(W2[0], .62, .50, .42, .60, True, True)
    h.window(W2[0], 1.60, .50, .42, .60, True, True)
    for u in (.75, 1.72):
        h.window(W2[1], u, .50, .42, .60, True, True)
        h.window(W2[3], u, .50, .42, .60, True, u < 1.2)
    for k in (1, 3, 5, 7):
        a = k * math.tau / 8.0
        wx, wy = tx + .85 * math.cos(a), ty + .85 * math.sin(a)
        h.block((wx, wy, 3.74), (.16, .16, .46), 'glass', a, .95)

    h.chimney(-2.12, 1.88, 3.8, 5.42, .44, 'stone')
    h.chimney(2.04, 1.88, 3.8, 5.34, .44, 'stone')
    _mini_fountain(h, .62, -1.56)
    h.fence([(-.54, -2.52), (.02, -2.54)])
    h.fence([(1.32, -2.54), (2.56, -2.50), (2.68, -1.45)])
    h.banner(W1[0], 4.65, 1.60, .42, .95)
    h.ivy(B2[0], .18, 2.2, .25, 5)
    h.ivy(B1[2], 1.6, 2.8, 1.1, 8)
    h.ivy(B2[3], .9, 2.4, .7, 6)
    h.shrub(-2.62, -2.52, .28, 24, 'bloom')
    h.shrub(2.58, -2.26, .26, 22, 'gold')


@model('t3_low_manor', '8e5144', 'c89a48')
def build_t3_low_manor(h, s):
    """3x3 Wide-eave low-roof (~26 deg) Grand Villa Manor: stone arcade portico + upper veranda + fountain, no spiky tower!"""
    # Broad, regal 2-story main manor villa (no pointy spire — horizontal Mediterranean/Ghibli grandeur!)
    B1 = h.stone_box(-2.64, 2.64, -.16, 2.44, 0.0, 1.84, 'sand', 5, 'stone')
    W1 = h.timber_box(-2.72, 2.72, -.24, 2.52, 1.84, 3.58, .90, .46)
    # Wide low-pitched villa roof (~26 deg, only 1.06m rise!) with deep eaves
    h.gable(-2.72, 2.72, -.24, 2.52, 3.58, 4.64, 'x', .40, .34, .05, 'roof', 'timber')
    # Central elevated sunlit belvedere attic pavilion (low wide roof on top — stately focal point!)
    V = h.timber_box(-1.08, 1.08, .22, 2.02, 3.58, 4.88, .72, .44)
    h.gable(-1.08, 1.08, .22, 2.02, 4.88, 5.56, 'x', .30, .26, .03, 'roof', 'timber')
    for u in (.56, 1.60):
        h.window(V[0], u, .32, .38, .50, True, True)
        h.window(V[2], u, .32, .38, .50, True, False)
    h.window(V[1], .90, .32, .38, .50, True, False)
    h.window(V[3], .90, .32, .38, .50, True, False)

    # Twin symmetrical low-roofed front wings framing a grand courtyard & stone portico!
    for side in (-1, 1):
        x0, x1 = (-2.62, -1.04) if side < 0 else (1.04, 2.62)
        BW = h.stone_box(x0, x1, -2.02, -.10, 0.0, 1.72, 'stone', 5, 'sand')
        WW = h.timber_box(x0 - .06, x1 + .06, -2.10, -.10, 1.72, 3.16, .82, .42)
        h.gable(x0 - .06, x1 + .06, -2.10, .20, 3.16, 3.84, 'y', .30, .26, .04, 'roof', 'timber', (1, 0))
        h.window(BW[0], .79, .62, .44, .58, True, True)
        h.window(WW[0], .85, .42, .44, .56, True, True)
        outer = WW[3] if side < 0 else WW[1]
        h.window(outer, .96, .42, .44, .56, True, True)
        inner = WW[1] if side < 0 else WW[3]
        h.window(inner, .96, .42, .42, .54, True, True)
        h.ivy(BW[3] if side < 0 else BW[1], .85, 1.70, .48, 5)

    # Open stone-pillared front veranda/balcony connecting the twin wings across the center!
    h.block((0.0, -.76, 1.78), (2.20, 1.12, .12), 'sand', 0, 1.00)
    for px in (-.92, -.32, .32, .92):
        h.block((px, -1.24, 0.0), (.24, .24, 1.80), 'sand', 0, .98)
        h.bar((px, -1.26, 1.84), (px, -1.26, 2.40), .045, 'timber', .94)
    h.bar((-.98, -1.26, 2.38), (.98, -1.26, 2.38), .048, 'timber', .96)
    h.bar((-.98, -1.26, 2.12), (.98, -1.26, 2.12), .030, 'plank', .92)
    h.door(B1[0], 2.64, .96, 1.56, 'stone', True, True)
    h.block((0.0, -.46, 0.0), (1.36, .62, .12), 'sand', 0, 1.02)
    h.lamp(B1[0], 1.98, 1.38)
    h.lamp(B1[0], 3.30, 1.38)
    h.door(W1[0], 2.72, .74, 1.34, 'timber', False)
    h.window(W1[0], 1.88, .50, .42, .60, True, True)
    h.window(W1[0], 3.56, .50, .42, .60, True, True)

    # Rich rear & side fenestration
    for u in (.92, 2.04, 3.38, 4.52):
        h.window(W1[2], u, .50, .44, .62, True, u in (.92, 3.38))
    for u in (1.10, 2.64, 4.18):
        h.window(B1[2], u, .64, .46, .62, False, False)
    h.window(W1[1], 1.38, .50, .44, .62, True, True)
    h.window(W1[3], 1.38, .50, .44, .62, True, True)

    # Courtyard fountain, topiary urns, low stone garden wall & twin chimneys
    _mini_fountain(h, 0.0, -2.02)
    _topiary(h, -.96, -2.28)
    _topiary(h, .96, -2.28)
    h.fence([(-2.56, -2.44), (-1.28, -2.46)])
    h.fence([(1.28, -2.46), (2.56, -2.44)])
    h.chimney(-2.06, 1.84, 3.6, 5.10, .44, 'stone')
    h.chimney(2.06, 1.84, 3.6, 5.10, .44, 'stone')
    h.ivy(B1[2], 1.80, 2.4, 1.1, 7)
    h.shrub(-2.62, -2.36, .26, 20, 'bloom')
    h.shrub(2.62, -2.36, .26, 20, 'gold')


@model('t3_noble_villa', '485a82', 'e0b050')
def build_t3_noble_villa(h, s):
    """2x2 3-story noble manor villa with lowered stately roof (~31 deg) & balanced corner turret."""
    B = h.stone_box(-1.52, 1.38, -.84, 1.36, 0.0, 1.70, 'sand', 4, 'stone')
    W1 = h.timber_box(-1.62, 1.48, -.94, 1.46, 1.70, 3.16, .82, .44)
    W2 = h.timber_box(-1.66, 1.52, -1.00, 1.48, 3.16, 4.30, .82, .42)
    # Lowered ~31 deg roof (0.92m rise instead of 1.66m!) so the 3 stories stand out cleanly
    h.gable(-1.66, 1.52, -1.00, 1.48, 4.30, 5.22, 'x', .32, .26, .05, 'roof', 'timber')
    h.dormer(-.36, -.78, .22, 4.50, .58, .46)
    h.dormer(.64, -.78, .22, 4.50, .58, .46)

    tx, ty = 1.04, -.74
    s['tower'](h, tx, ty, .58, 0.0, 4.26, 8, 'stone', 5, .96)
    s['band'](h, tx, ty, .58, 1.70, .12, .07, 8, 'sand')
    s['band'](h, tx, ty, .58, 3.16, .12, .07, 8, 'sand')
    h.spire(tx, ty, .76, 4.28, 5.56, 8, .12, 'roof')
    h.bar((tx, ty, 5.50), (tx, ty, 5.88), .022, 'gold')
    h.solid((tx, ty, 5.72), (.09, .09, .10), 'gold', lambda d: .88 + .20 * d.z)

    h.door(B[0], 1.18, .82, 1.46, 'stone', True, True)
    h.block((-.34, -1.10, 0.0), (1.16, .48, .12), 'stone', 0, 1.00)
    h.lamp(B[0], .62, 1.32)
    h.lamp(B[0], 1.72, 1.32)
    _topiary(h, -1.18, -1.18)
    _topiary(h, .42, -1.18)

    h.window(B[0], .42, .60, .38, .54, False, True)
    for W in (W1, W2):
        h.window(W[0], .66, .40, .40, .52, True, True)
        h.window(W[0], 1.62, .40, .40, .52, True, True)
        h.window(W[2], .88, .40, .42, .52, True, True)
        h.window(W[2], 2.18, .40, .42, .52, True, True)
        h.window(W[3], 1.20, .40, .42, .52, True, True)
        h.window(W[1], 1.50, .40, .40, .52, True, False)
    h.window(B[2], .95, .60, .44, .56, False, False)
    h.window(B[2], 1.95, .60, .44, .56, False, False)

    h.chimney(-1.05, .86, 4.3, 5.62, .38, 'stone')
    h.chimney(.84, .88, 4.3, 5.48, .34, 'stone')
    h.banner(W1[0], 2.24, 1.26, .36, .80)
    h.ivy(B[3], .80, 2.4, .55, 6)
    h.ivy(B[2], 1.40, 2.6, .85, 7)


if __name__ == '__main__':
    targets = sys.argv[1:] if len(sys.argv) > 1 else list(MODELS.keys())
    for name in targets:
        if name not in MODELS:
            sys.exit(f'Unknown model: {name}')
        fn, roof, shutter = MODELS[name]
        house_kit.R = dabs.start(19)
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

        smokes = house_kit.TOPS.get(name, [])
        for i, top in enumerate(smokes):
            mark(f'smoke_{i}', top)
        mark('roof_' + roof)
        mark('shutter_' + shutter)

        out_path = os.path.join(OUT, name + '.glb')
        bpy.ops.export_scene.gltf(filepath=out_path, export_materials='NONE')

        verts = [v.co for v in bpy.data.objects[name].data.vertices]
        tris = len(bpy.data.objects[name].data.polygons)
        print(f'[{name}] {tris} polys | smoke={len(smokes)} | '
              f'X:{min(p[0] for p in verts):.2f}..{max(p[0] for p in verts):.2f} '
              f'Y:{min(p[1] for p in verts):.2f}..{max(p[1] for p in verts):.2f} '
              f'Z:{min(p[2] for p in verts):.2f}..{max(p[2] for p in verts):.2f}')
