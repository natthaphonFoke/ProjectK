"""Build the Tier 1/2/3 differentiated painterly residential house models for ProjectK (Option A):
- Tier 1 (Small All-Wood 1x1 Cabins, fits +-1.05, height ~2.5-2.8m):
    t1_wood_thatch  : Plank cabin with warm golden thatched roof, firewood & barrel
    t1_wood_shingle : Plank cabin with warm wood-shingle roof, door canopy & chopping stump
    t1_log_cabin    : Interlocking log cabin with mossy roof, firewood lean-to & herb box
    t1_wood_lean    : Cozy plank cottage with side storage lean-to, log bench & wildflowers
- Tier 2 (2-Story Stone + Half-Timbered 2x2 House, fits +-2.05, height ~4.8m):
    t2_stone_timber : L-shaped 2-story stone ground + jettied half-timbered upper + porch
  (Paired with t2_townhouse, t2_arcade, t2_harbour copied from assets/incoming/fantasy_buildings)
- Tier 3 (Grand Multi-Wing Manors with Spire Turrets):
    t3_grand_estate : 3x3 L-shaped 2.5-story grand estate + octagonal corner spire tower + courtyard fountain
    t3_noble_villa  : 2x2 tall 3-story noble manor + corner turret + stone arched portal + topiary urns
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
    """Low stone courtyard basin fountain with shimmering water disc for Tier 3 estate."""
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
# TIER 1 : SMALL ALL-WOOD CABINS (1x1 cell = 2x2 units, keep inside +-1.02)
# =============================================================================

@model('t1_wood_thatch', 'b88e4c', '5e7d58')
def build_t1_wood_thatch(h, s):
    """Small 1x1 plank cabin with warm golden thatched roof, firewood & barrel."""
    # Grounded low timber sill + all-plank 1-story walls
    h.block((-.04, .06, -.10), (1.44, 1.28, .22), 'timber', 0, .82)
    W = h.plank_box(-.74, .66, -.56, .68, .08, 1.18)
    h.gable(-.74, .66, -.56, .68, 1.18, 2.30, 'x', .24, .22, .08, 'hay', 'plank')
    # Cozy plank door, small wood windows on all sides
    h.door(W[0], .50, .50, .96, 'timber', False)
    h.block((-.24, -.72, 0.0), (.62, .30, .10), 'plank', 0, .90)
    h.window(W[0], 1.06, .34, .28, .36, True, False)
    h.window(W[1], .62, .34, .28, .36, False, False)
    h.window(W[2], .70, .34, .30, .36, False, False)
    h.window(W[3], .62, .34, .28, .36, True, False)
    # Short rustic chimney & storytelling wood props
    h.chimney(-.36, .36, 1.15, 2.52, .26, 'stone')
    h.logs(.84, .10, 0.0, .62, 3, .075, 'y')
    h.barrel(-.88, -.32, .15, .36)
    h.shrub(.76, -.66, .17, 10, 'gold')


@model('t1_wood_shingle', '8a6042', '567a64')
def build_t1_wood_shingle(h, s):
    """Small 1x1 plank cabin with warm wood-shingle gable roof, mini awning & chopping stump."""
    h.block((.02, .08, -.10), (1.38, 1.32, .22), 'timber', 0, .84)
    W = h.plank_box(-.66, .70, -.54, .70, .08, 1.22)
    h.gable(-.66, .70, -.54, .70, 1.22, 2.40, 'y', .24, .22, .06, 'roof', 'plank')
    # Door with small wooden rain canopy & timber doorstep
    h.door(W[0], .88, .50, .98, 'timber', False)
    h.shed(W[0], .50, 1.24, 1.02, 1.24, .42, 'roof', True, 0)
    h.block((.22, -.70, 0.0), (.60, .28, .10), 'plank', 0, .92)
    # Windows on all 4 sides + gable peep window
    h.window(W[0], .34, .36, .28, .36, True, True)
    h.window(W[1], .62, .36, .28, .36, True, False)
    h.window(W[2], .68, .36, .30, .36, False, False)
    h.window(W[3], .62, .36, .28, .36, False, False)
    h.window(h.gables[0], .68, .22, .20, .26, False)
    # Chimney + chopping block with axe + crate
    h.chimney(.32, .34, 1.25, 2.60, .26, 'stone')
    h.limb([(-.76, -.74, 0.0), (-.76, -.74, .26)], [.16, .14], 'timber', 8, .92)
    h.bar((-.76, -.74, .26), (-.58, -.82, .62), .018, 'plank')
    h.quad([Vector((-.84, -.74, .24)), Vector((-.70, -.70, .26)), Vector((-.71, -.72, .40)), Vector((-.83, -.75, .38))], 'iron', 1.05, Vector((0, -1, 0)))
    s['crate'](h, .82, -.12, 0.0, .24, .25)
    h.shrub(-.84, .18, .18, 12, 'bloom')


@model('t1_log_cabin', '687646', 'a25c42')
def build_t1_log_cabin(h, s):
    """Small 1x1 interlocking log cabin with mossy roof, side firewood lean-to & herb planter."""
    h.block((-.12, .06, -.10), (1.30, 1.26, .22), 'timber', 0, .80)
    W = h.log_box(-.76, .52, -.54, .66, .08, 1.20)
    h.gable(-.76, .52, -.54, .66, 1.20, 2.38, 'x', .24, .22, .07, 'roof', 'plank')
    h.door(W[0], .82, .48, .96, 'timber', False)
    h.block((.06, -.70, 0.0), (.56, .28, .09), 'plank', 0, .90)
    h.window(W[0], .34, .34, .26, .34, True, True)
    h.window(W[2], .64, .34, .28, .36, False, False)
    h.window(W[3], .60, .34, .28, .36, True, False)
    # Cozy right-side firewood lean-to roof + stacked logs
    h.shed(W[1], .12, 1.08, .82, 1.08, .44, 'roof', True, 0)
    h.logs(.72, .08, 0.0, .68, 3, .075, 'y')
    h.chimney(-.40, .34, 1.20, 2.60, .26, 'stone')
    h.ivy(W[3], .48, 1.05, .36, 4)
    h.shrub(-.84, -.58, .18, 12, 'gold')


@model('t1_wood_lean', '9a6b48', '4e7a68')
def build_t1_wood_lean(h, s):
    """Small 1x1 wood cottage with rustic side lean-to shed, log bench & wildflowers."""
    h.block((.08, .06, -.10), (1.34, 1.28, .22), 'timber', 0, .82)
    W = h.plank_box(-.56, .74, -.54, .68, .08, 1.24)
    h.gable(-.56, .74, -.54, .68, 1.24, 2.42, 'x', .24, .22, .08, 'hay', 'plank')
    # Small side storage shed attached to left (-X)
    S = h.plank_box(-.94, -.54, -.26, .58, .06, .88)
    h.shed(W[3], .12, .94, .82, 1.06, .42, 'roof', False, 0)
    h.door(W[0], .46, .48, .96, 'timber', False)
    h.window(W[0], .96, .36, .28, .36, True, True)
    h.window(W[1], .60, .36, .28, .36, True, False)
    h.window(W[2], .64, .36, .30, .36, False, False)
    h.chimney(.40, .36, 1.22, 2.58, .25, 'stone')
    # Cozy front log bench & wildflowers
    h.limb([(.16, -.80, .18), (.76, -.80, .18)], [.11, .11], 'timber', 7, .94)
    h.shrub(-.78, -.64, .18, 14, 'bloom')
    h.barrel(.86, -.44, .14, .34)


# =============================================================================
# TIER 2 : 2-STORY STONE + HALF-TIMBERED HOUSE (2x2 cell = 4x4 units, +-2.05)
# =============================================================================

@model('t2_stone_timber', '8f5646', '4a7a70')
def build_t2_stone_timber(h, s):
    """2x2 L-shaped 2-story stone ground + jettied half-timbered upper house with front porch."""
    # Main rear 2-story wing (stone bottom + overhanging timbered upper)
    B1 = h.stone_box(-1.62, 1.56, -.30, 1.38, 0.0, 1.54, 'stone', 5, 'sand')
    W1 = h.timber_box(-1.72, 1.66, -.40, 1.46, 1.54, 3.00, .86, .44)
    h.gable(-1.72, 1.66, -.40, 1.46, 3.00, 4.46, 'x', .28, .24, .08, 'roof', 'timber')
    h.dormer(.52, -.24, .48, 3.44, .58, .50)
    # Forward projecting left gable wing (-X, -Y) creating an L-shaped courtyard nook
    B2 = h.stone_box(-1.60, .06, -1.26, -.22, 0.0, 1.54, 'stone', 5, 'sand')
    W2 = h.timber_box(-1.68, .14, -1.36, -.22, 1.54, 2.94, .82, .42)
    h.gable(-1.68, .14, -1.36, .10, 2.94, 4.22, 'y', .24, .22, .06, 'roof', 'timber')
    # Timber corbels under jettied upper floor
    for ux in (-1.40, -.76, -.12):
        h.block((ux, -1.30, 1.38), (.11, .24, .18), 'timber', 0, .90)
    for ux in (.44, 1.18):
        h.block((ux, -.34, 1.38), (.11, .24, .18), 'timber', 0, .90)
    # Arched stone entrance in the cozy L-nook + timber rain canopy + lantern
    h.door(B1[0], 2.38, .74, 1.36, 'sand', True, True)
    h.shed(B1[0], 1.88, 2.96, 1.46, 1.80, .64, 'roof', True, 0)
    h.lamp(B1[0], 1.86, 1.24)
    h.block((.76, -.54, 0.0), (1.02, .50, .10), 'stone', 0, .98)
    # Shuttered windows + flower boxes across all 4 elevations
    h.window(B2[0], .83, .58, .44, .56, True, True)
    h.window(W2[0], .50, .46, .38, .54, True, True)
    h.window(W2[0], 1.32, .46, .38, .54, True, True)
    h.window(h.gables[2], .91, .28, .32, .42, True)
    h.window(W1[0], 2.36, .48, .42, .56, True, True)
    h.window(W1[1], .92, .48, .42, .56, True, True)
    h.window(B1[1], .84, .58, .42, .54, False, True)
    h.window(W1[3], .92, .48, .42, .56, True, False)
    h.window(W2[3], .58, .48, .38, .54, True, True)
    for u in (.84, 1.72, 2.60):
        h.window(W1[2], u, .48, .42, .56, True, u != 1.72)
    h.window(B1[2], 1.04, .58, .44, .54, False, False)
    h.window(B1[2], 2.24, .58, .44, .54, False, False)
    # Chimney + ivy + cozy yard props
    h.chimney(-1.02, .86, 2.8, 4.92, .38, 'stone')
    h.ivy(B2[0], .14, 1.65, .24, 4)
    h.ivy(B1[1], .24, 1.75, .44, 5)
    h.ivy(B1[2], 1.40, 1.80, .80, 6)
    h.barrel(1.74, -.46, .18, .42)
    h.shrub(1.66, -1.16, .24, 20, 'bloom')
    h.shrub(-1.68, -1.48, .22, 16, 'gold')


# =============================================================================
# TIER 3 : GRAND MULTI-WING MANORS WITH SPIRE TURRETS
# =============================================================================

@model('t3_grand_estate', '6e4158', 'd8a84a')
def build_t3_grand_estate(h, s):
    """3x3 Grand L-shaped 2.5-story noble estate with octagonal spire turret, gallery & courtyard fountain."""
    # Main grand rear hall (2.5 stories: tall stone ground + overhanging timbered 2nd floor + steep gabled roof)
    B1 = h.stone_box(-2.68, 2.58, .12, 2.54, 0.0, 1.82, 'stone', 5, 'sand')
    W1 = h.timber_box(-2.78, 2.68, .02, 2.64, 1.82, 3.68, .88, .48)
    h.gable(-2.78, 2.68, .02, 2.64, 3.68, 5.76, 'x', .32, .26, .10, 'roof', 'timber')
    # Twin dormers front & rear
    h.dormer(-1.30, .20, 1.05, 4.18, .66, .56)
    h.dormer(1.12, .20, 1.05, 4.18, .66, .56)
    h.dormer(-1.05, 2.46, 1.55, 4.18, .66, .56)
    h.dormer(1.05, 2.46, 1.55, 4.18, .66, .56)

    # Projecting West (left) 2-story noble wing (-X, -Y) framing the front courtyard
    B2 = h.stone_box(-2.64, -.58, -2.26, .20, 0.0, 1.72, 'stone', 5, 'sand')
    W2 = h.timber_box(-2.72, -.50, -2.36, .20, 1.72, 3.44, .84, .44)
    h.gable(-2.72, -.50, -2.36, .60, 3.44, 5.06, 'y', .28, .24, .08, 'roof', 'timber', (1, 0))

    # Soaring octagonal stone corner turret at East-Front junction (+X, -Y) with conical spire & golden finial!
    tx, ty = 1.74, -.42
    s['tower'](h, tx, ty, .84, 0.0, 4.86, 8, 'sand', 5, .98)
    s['band'](h, tx, ty, .84, 1.82, .14, .08, 8, 'stone')
    s['band'](h, tx, ty, .84, 3.58, .14, .08, 8, 'stone')
    s['band'](h, tx, ty, .84, 4.74, .16, .12, 8, 'timber')
    h.spire(tx, ty, 1.06, 4.88, 7.32, 8, .16, 'roof')
    # Golden roof finial + weathervane bar on spire apex
    h.bar((tx, ty, 7.26), (tx, ty, 7.82), .026, 'gold')
    h.solid((tx, ty, 7.56), (.11, .11, .12), 'gold', lambda d: .88 + .20 * d.z)
    h.quad([Vector((tx, ty, 7.72)), Vector((tx + .34, ty, 7.76)), Vector((tx, ty, 7.84)), Vector((tx - .16, ty, 7.78))],
           'gold', 1.05, Vector((0, -1, 0)))

    # Grand arched main entrance on B1 facing courtyard + stone steps + lamps + topiary urns
    h.door(B1[0], 3.16, .96, 1.56, 'sand', True, True)
    h.block((.48, -.20, 0.0), (1.42, .62, .14), 'sand', 0, 1.02)
    h.block((.48, -.10, .14), (1.18, .38, .12), 'sand', 0, 1.05)
    h.lamp(B1[0], 2.48, 1.38)
    h.lamp(B1[0], 3.84, 1.38)
    _topiary(h, -.28, -.32)
    _topiary(h, 1.24, -.32)

    # Secondary arched wing door on B2
    h.door(B2[0], 1.03, .76, 1.40, 'sand', True, True)
    h.lamp(B2[0], 1.58, 1.30)

    # Rich mullioned windows with golden-trimmed shutters & flower boxes on all elevations
    for u in (2.40, 3.30, 4.18):
        h.window(W1[0], u, .58, .44, .64, True, True)
    for u in (.92, 1.98, 3.10, 4.18):
        h.window(W1[2], u, .58, .44, .64, True, u in (.92, 3.10))
    for u in (1.15, 2.65, 4.15):
        h.window(B1[2], u, .64, .46, .62, False, False)
    h.window(W1[1], 1.35, .58, .44, .64, True, True)
    h.window(W1[3], 1.35, .58, .44, .64, True, True)
    h.window(W2[0], .62, .52, .42, .60, True, True)
    h.window(W2[0], 1.60, .52, .42, .60, True, True)
    h.window(h.gables[2], 1.11, .34, .38, .50, True)
    for u in (.75, 1.72):
        h.window(W2[1], u, .52, .42, .60, True, True)
        h.window(W2[3], u, .52, .42, .60, True, u < 1.2)
    # Turret slit/arched upper windows
    for k in (1, 3, 5, 7):
        a = k * math.tau / 8.0
        wx, wy = tx + .85 * math.cos(a), ty + .85 * math.sin(a)
        h.block((wx, wy, 3.92), (.16, .16, .48), 'glass', a, .95)

    # Twin noble stone chimneys
    h.chimney(-2.12, 1.88, 3.8, 6.26, .44, 'stone')
    h.chimney(2.04, 1.88, 3.8, 6.18, .44, 'stone')

    # Courtyard fountain + low stone garden wall + noble hanging banner + ivy
    _mini_fountain(h, .62, -1.56)
    h.fence([(-.54, -2.52), (.02, -2.54)])
    h.fence([(1.32, -2.54), (2.56, -2.50), (2.68, -1.45)])
    h.banner(W1[0], 4.65, 1.65, .42, .95)
    h.ivy(B2[0], .18, 2.2, .25, 5)
    h.ivy(B1[2], 1.6, 2.8, 1.1, 8)
    h.ivy(B2[3], .9, 2.4, .7, 6)
    h.shrub(-2.62, -2.52, .28, 24, 'bloom')
    h.shrub(2.58, -2.26, .26, 22, 'gold')


@model('t3_noble_villa', '485a82', 'e0b050')
def build_t3_noble_villa(h, s):
    """2x2 Tall 3-story noble manor villa with stone turret, arched portal & topiary (for upgraded 2x2 Tier 3)."""
    # Tall stone ground floor + 2nd floor half-timbered + 3rd steep attic gable
    B = h.stone_box(-1.52, 1.38, -.84, 1.36, 0.0, 1.72, 'sand', 4, 'stone')
    W1 = h.timber_box(-1.62, 1.48, -.94, 1.46, 1.72, 3.24, .82, .44)
    W2 = h.timber_box(-1.66, 1.52, -1.00, 1.48, 3.24, 4.42, .82, .42)
    h.gable(-1.66, 1.52, -1.00, 1.48, 4.42, 6.08, 'x', .28, .24, .08, 'roof', 'timber')
    h.dormer(-.36, -.78, .22, 4.78, .60, .52)
    h.dormer(.64, -.78, .22, 4.78, .60, .52)

    # Corner octagonal stone turret on Front-Right (+X, -Y) rising to 6.55m!
    tx, ty = 1.04, -.74
    s['tower'](h, tx, ty, .58, 0.0, 4.48, 8, 'stone', 5, .96)
    s['band'](h, tx, ty, .58, 1.72, .12, .07, 8, 'sand')
    s['band'](h, tx, ty, .58, 3.24, .12, .07, 8, 'sand')
    h.spire(tx, ty, .76, 4.50, 6.32, 8, .14, 'roof')
    h.bar((tx, ty, 6.26), (tx, ty, 6.68), .022, 'gold')
    h.solid((tx, ty, 6.50), (.09, .09, .10), 'gold', lambda d: .88 + .20 * d.z)

    # Grand arched doorway + steps + topiary urns
    h.door(B[0], 1.18, .82, 1.46, 'stone', True, True)
    h.block((-.34, -1.10, 0.0), (1.16, .48, .12), 'stone', 0, 1.00)
    h.lamp(B[0], .62, 1.32)
    h.lamp(B[0], 1.72, 1.32)
    _topiary(h, -1.18, -1.18)
    _topiary(h, .42, -1.18)

    # Windows on all stories & elevations
    h.window(B[0], .42, .60, .38, .54, False, True)
    for W in (W1, W2):
        h.window(W[0], .66, .42, .40, .54, True, True)
        h.window(W[0], 1.62, .42, .40, .54, True, True)
        h.window(W[2], .88, .42, .42, .54, True, True)
        h.window(W[2], 2.18, .42, .42, .54, True, True)
        h.window(W[3], 1.20, .42, .42, .54, True, True)
        h.window(W[1], 1.50, .42, .40, .54, True, False)
    h.window(B[2], .95, .60, .44, .56, False, False)
    h.window(B[2], 1.95, .60, .44, .56, False, False)

    # Twin chimneys + banner + ivy
    h.chimney(-1.05, .86, 4.4, 6.42, .38, 'stone')
    h.chimney(.84, .88, 4.4, 6.22, .34, 'stone')
    h.banner(W1[0], 2.24, 1.32, .36, .82)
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
