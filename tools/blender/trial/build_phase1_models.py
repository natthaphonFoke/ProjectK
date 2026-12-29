"""Build all 13 Phase 1 Missing Painterly 3D Models for ProjectK (Art Batch 1):
- Starter Housing (2): h_tent (Tier 0), h_starter_hut (Tier 1)
- Downstream Craft Shops (3): h_tailor, h_kitchen, h_carver
- Exploration & Evacuation Props (2): p_scout_camp, p_evac_wagon
- 3 Rival Culture Architectures (6):
    Culture A (Warm Stone Plaza): rival_stone_house (2x2), rival_stone_manor (3x3)
    Culture B (Forest Steep-Gable): rival_timber_house (2x2), rival_timber_manor (3x3)
    Culture C (Alpine Snow-Peak): rival_snow_house (2x2), rival_snow_manor (3x3)

Usage: model-python tools/blender/trial/build_phase1_models.py [name1 name2 ...]
"""
import math, os, sys
import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER_DIR = os.path.dirname(HERE)
OUT = os.path.join(BLENDER_DIR, '..', '..', 'assets', 'incoming', 'phase1_models')
os.makedirs(OUT, exist_ok=True)
sys.path.insert(0, BLENDER_DIR)
import dabs, house_kit
from mathutils import Matrix, Vector

_SHARED_SRC = open(os.path.join(HERE, 'shared.py'), encoding='utf8').read()

MODELS = {}

def model(name, roof='9e5442', shutter='4d7672'):
    def deco(fn):
        MODELS[name] = (fn, roof, shutter)
        return fn
    return deco


def _awning(h, x0, x1, y_wall, y_front, z_top, z_bot, stripes, c1, c2):
    """Build a crisp striped storybook shop awning extending toward -Y."""
    dx = (x1 - x0) / stripes
    for i in range(stripes):
        ax0, ax1 = x0 + dx * i, x0 + dx * (i + 1)
        col = c1 if i % 2 == 0 else c2
        h.quad([Vector((ax0, y_wall, z_top)), Vector((ax1, y_wall, z_top)),
                Vector((ax1, y_front, z_bot)), Vector((ax0, y_front, z_bot))],
               col, 1.05, Vector((0, -.45, .89)))
        h.quad([Vector((ax0, y_front, z_bot)), Vector((ax1, y_front, z_bot)),
                Vector((ax1, y_front, z_bot - .12)), Vector((ax0, y_front, z_bot - .12))],
               col, .92, Vector((0, -1, 0)))


def _snow_cap(h, x0, x1, y0, y1, z_eave, z_top, axis='x', over=0.28):
    """Add thick alpine storybook snow-frost crust along roof eaves & ridge."""
    if axis == 'x':
        # Ridge snow cap along X
        h.block(((x0 + x1) * .5, (y0 + y1) * .5, z_top - .04), (x1 - x0 + over * 1.9, .30, .14), 'plaster', 0, 1.10)
        # Soft snow banks clinging to both lower eaves
        for ey in (y0 - over * .85, y1 + over * .85):
            h.block(((x0 + x1) * .5, ey, z_eave - .06), (x1 - x0 + over * 1.8, .26, .14), 'plaster', 0, 1.08)
            for k in range(5):
                sx = x0 - over * .4 + (x1 - x0 + over * .8) * (k + .5) / 5.0
                h.solid((sx, ey, z_eave - .04), (.22, .16, .11), 'plaster', lambda d: 1.04 + .08 * d.z)
    else:
        h.block(((x0 + x1) * .5, (y0 + y1) * .5, z_top - .04), (.30, y1 - y0 + over * 1.9, .14), 'plaster', 0, 1.10)
        for ex in (x0 - over * .85, x1 + over * .85):
            h.block((ex, (y0 + y1) * .5, z_eave - .06), (.26, y1 - y0 + over * 1.8, .14), 'plaster', 0, 1.08)
            for k in range(5):
                sy = y0 - over * .4 + (y1 - y0 + over * .8) * (k + .5) / 5.0
                h.solid((ex, sy, z_eave - .04), (.16, .22, .11), 'plaster', lambda d: 1.04 + .08 * d.z)


# =============================================================================
# 1. STARTER HOUSING (Tier 0 Tent + Tier 1 Starter Hut)
# =============================================================================

@model('h_tent', 'c8a878', '5b7b66')
def build_h_tent(h, s):
    """Tier 0: Pioneer A-frame canvas tent + side supply lean-to, stone hearth ring & log seat (2x2)."""
    # Main pitched canvas A-frame tent (slightly off-center for organic pioneer camp silhouette)
    cx, cy = -.28, .20
    w, l, top = 1.18, 1.24, 1.86
    # Grounded low wooden sleeping platform & timber ridge frame
    h.block((cx, cy, -.14), (w * 1.95, l * 1.90, .20), 'timber', 0, .86)
    h.bar((cx, cy - l - .14, -.12), (cx, cy - l - .14, top + .10), .055, 'timber', .88, 6)
    h.bar((cx, cy + l + .14, -.12), (cx, cy + l + .14, top + .10), .055, 'timber', .88, 6)
    h.bar((cx, cy - l - .18, top), (cx, cy + l + .18, top), .050, 'timber', .90, 6)
    # Pitched cream canvas tent walls with warm patched trim stripe
    for side in (-1, 1):
        p0 = Vector((cx + side * w, cy - l, .02))
        p1 = Vector((cx + side * w, cy + l, .02))
        p2 = Vector((cx, cy + l, top))
        p3 = Vector((cx, cy - l, top))
        n = Vector((side * .82, 0, .57))
        h.quad([p0, p1, p2, p3] if side > 0 else [p1, p0, p3, p2], 'plaster', 1.02 if side > 0 else .94, n)
        # Decorative sage-olive cloth band along the lower hem
        bm0 = p0.lerp(p3, .22)
        bm1 = p1.lerp(p2, .22)
        h.quad([p0 + n * .015, p1 + n * .015, bm1 + n * .015, bm0 + n * .015] if side > 0
               else [p1 + n * .015, p0 + n * .015, bm0 + n * .015, bm1 + n * .015], 'shutter', .96, n)
        # Pegged guy ropes & wooden stakes
        for gy in (cy - .85, cy, cy + .85):
            h.bar((cx + side * w, gy, .08), (cx + side * (w + .34), gy, -.08), .016, 'sand', .94, 4)
            h.bar((cx + side * (w + .34), gy, -.12), (cx + side * (w + .36), gy, .18), .028, 'timber', .86, 4)
    # Back triangular canvas closure + matching sage lower hem stripe
    h.face([Vector((cx - w, cy + l, .02)), Vector((cx + w, cy + l, .02)), Vector((cx, cy + l, top))], 'plaster', .92, Vector((0, 1, 0)))
    bh_l = Vector((cx - w, cy + l + .015, .02)).lerp(Vector((cx, cy + l + .015, top)), .22)
    bh_r = Vector((cx + w, cy + l + .015, .02)).lerp(Vector((cx, cy + l + .015, top)), .22)
    h.quad([Vector((cx - w, cy + l + .015, .02)), Vector((cx + w, cy + l + .015, .02)), bh_r, bh_l], 'shutter', .92, Vector((0, 1, 0)))
    # Open front tent flaps folded back + dark cozy interior & rolled blanket bedroll inside!
    h.face([Vector((cx - w * .88, cy - l + .06, .02)), Vector((cx + w * .88, cy - l + .06, .02)), Vector((cx, cy - l + .06, top * .92))],
           'timber', .35, Vector((0, -1, 0)))
    for side in (-1, 1):
        h.face([Vector((cx + side * w, cy - l, .02)), Vector((cx + side * .52, cy - l - .16, .04)),
                Vector((cx + side * .22, cy - l - .10, top * .72)), Vector((cx, cy - l, top))],
               'sand', 1.00, Vector((side * .3, -.95, 0)))
    h.limb([(cx - .38, cy - .15, .14), (cx + .38, cy - .15, .14)], [.16, .16], 'shutter', 8, .96)
    h.limb([(cx - .32, cy - .48, .12), (cx + .30, cy - .48, .12)], [.13, .13], 'roof', 8, 1.02)
    # Side canvas supply tarp leaning to the right (+X) with crate & barrel underneath
    h.bar((cx + w + .05, cy - .70, 1.05), (1.62, cy - .70, .92), .032, 'timber', .88, 5)
    h.bar((cx + w + .05, cy + .70, 1.05), (1.62, cy + .70, .92), .032, 'timber', .88, 5)
    for gy in (cy - .70, cy + .70):
        h.bar((1.62, gy, -.12), (1.62, gy, .96), .036, 'timber', .88, 5)
    h.quad([Vector((cx + .68, cy - .74, 1.18)), Vector((1.66, cy - .74, .92)),
            Vector((1.66, cy + .74, .92)), Vector((cx + .68, cy + .74, 1.18))], 'roof', .98, Vector((.24, 0, .97)))
    h.barrel(1.26, cy + .24)
    h.block((1.24, cy - .32, .0), (.48, .44, .42), 'plank', .18, .94)
    # Cozy pioneer hearth fire ring + kettle & log bench in front (-Y)
    fx, fy = .68, -1.24
    for k in range(8):
        a = s['TAU'] * k / 8.0
        h.solid((fx + .34 * math.cos(a), fy + .34 * math.sin(a), .04), .11, 'stone', lambda d: .88 + .18 * d.z)
    h.solid((fx, fy, .10), (.18, .18, .20), 'gold', lambda d: 1.38)
    h.solid((fx, fy, .20), (.10, .10, .16), 'cloth', lambda d: 1.44)
    # Sitting log & lantern pole beside tent flap (with iron hanging chain)
    h.limb([(-1.26, -1.26, .16), (-.24, -1.42, .16)], [.16, .15], 'timber', 8, .90)
    h.bar((-1.42, -.92, -.12), (-1.42, -.92, 1.48), .032, 'timber', .88, 5)
    h.bar((-1.42, -.92, 1.42), (-1.16, -.92, 1.42), .020, 'iron', .82, 4)
    h.bar((-1.16, -.92, 1.42), (-1.16, -.92, 1.24), .016, 'iron', .82, 4)
    h.block((-1.16, -.92, 1.04), (.18, .18, .22), 'gold', math.pi / 4, 1.42)


@model('h_starter_hut', '9b7850', '5b785c')
def build_h_starter_hut(h, s):
    """Tier 1: Humble rough-hewn timber & wattle-daub starter cottage with steep weathered roof (2x2)."""
    # Modest single-story hut with rough cobble footing & rustic timber-framed walls
    B = h.stone_box(-1.38, 1.16, -.78, 1.06, 0, .44, 'stone', 4, 'sand')
    W = h.timber_box(-1.42, 1.20, -.82, 1.10, .44, 1.72, .86, .0)
    # Steep cozy weathered shingle/thatch gable roof (warm golden-brown 'roof')
    h.gable(-1.42, 1.20, -.82, 1.10, 1.72, 3.42, 'x', .30, .26, .10, 'roof', 'timber')
    # Simple low arched timber porch & plank door
    h.door(W[0], .88, .68, 1.26, 'timber', False, False)
    h.block((-.54, -.98, -.10), (.84, .36, .16), 'stone', 0, .94)
    # Modest single shuttered front window + back & side windows
    h.window(W[0], 1.88, .38, .44, .50, True, True)
    h.window(W[2], 1.24, .38, .44, .50, True, False)
    h.window(W[3], .96, .38, .42, .48, True, False)
    h.window(h.gables[0], .96, .34, .30, .38, False)
    # Small rustic fieldstone hearth chimney sticking out right gable
    h.chimney(1.18, .28, .0, 3.18, .42, 'stone')
    # Side firewood lean-to + stacked logs against left wall
    h.bar((-1.42, -.42, 1.18), (-1.86, -.42, .86), .028, 'timber', .88, 4)
    h.bar((-1.42, .72, 1.18), (-1.86, .72, .86), .028, 'timber', .88, 4)
    for ly in (-.42, .72):
        h.bar((-1.86, ly, -.12), (-1.86, ly, .90), .032, 'timber', .88, 4)
    h.quad([Vector((-1.42, -.46, 1.20)), Vector((-1.90, -.46, .86)),
            Vector((-1.90, .76, .86)), Vector((-1.42, .76, 1.20))], 'plank', .92, Vector((-.6, 0, .8)))
    for k in range(5):
        h.limb([(-1.74, -.34 + .24 * k, .14), (-1.50, -.34 + .24 * k, .14)], [.09, .085], 'timber', 7, .90)
    # Tiny starter herb/veggie box & water barrel in front
    h.block((.56, -1.24, -.10), (.92, .46, .30), 'plank', 0, .92)
    h.block((.56, -1.24, .18), (.82, .36, .08), 'timber', 0, .62)
    for hx in (.28, .56, .84):
        h.solid((hx, -1.24, .28), (.13, .13, .11), 'leaf', lambda d: .74 + .26 * d.z, s['ICO1'])
    h.barrel(1.52, -.88)
    h.shrub(-1.32, -1.04, .18, 6, 'gold')


# =============================================================================
# 2. DOWNSTREAM CRAFT SHOPS (Tailor, Chef's Kitchen, Stone/Wood Carver)
# =============================================================================

@model('h_tailor', '98525c', '4c7c78')
def build_h_tailor(h, s):
    """Downstream Shop: Whimsical Tailor & Dressmaker Shop with striped awning, mannequin & fabric bolts (2x2)."""
    B = h.stone_box(-1.58, 1.38, -.64, 1.36, 0, 1.60, 'stone', 4, 'plaster')
    W = h.timber_box(-1.68, 1.48, -.74, 1.46, 1.60, 2.58, .78, .0)
    h.gable(-1.68, 1.48, -.74, 1.46, 2.58, 4.18, 'x', .28, .24, .08, 'roof', 'timber')
    h.dormer(.10, -.68, .40, 2.98, .72, .56)
    h.chimney(-1.26, .92, 2.60, 4.26, .36, 'stone')
    # Door, big boutique display window, lantern & sage-cream striped shop awning
    h.door(B[0], .64, .74, 1.38, 'sand', True, True)
    h.window(B[0], 1.98, .48, 1.06, .76, False, True)
    h.lamp(B[0], 1.14, 1.24)
    _awning(h, -.28, 1.34, -.64, -1.28, 1.54, 1.20, 6, 'shutter', 'plaster')
    # Upper & rear windows with flower boxes
    h.window(W[0], .72, .22, .48, .56, True, True)
    h.window(W[0], 2.24, .22, .48, .56, True, True)
    h.window(B[2], .90, .54, .48, .56, True, True)
    h.window(B[2], 2.04, .54, .48, .56, True, True)
    h.window(B[3], .98, .54, .46, .56, True, True)
    h.window(h.gables[0], 1.10, .38, .36, .46, False)
    h.window(h.gables[1], 1.10, .38, .36, .46, False)
    # Hanging tailor sign (golden spool/needle emblem on wrought-iron bracket)
    h.bar((-1.54, -.64, 2.10), (-1.54, -1.22, 2.10), .020, 'iron', .82, 4)
    h.block((-1.54, -1.04, 1.66), (.05, .38, .34), 'timber', 0, .92)
    h.limb([(-1.54, -1.04, 1.72), (-1.54, -1.04, 1.94)], [.07, .07], 'gold', 8, 1.22)
    # Outdoor Dressmaker Mannequin wearing a pastel sage-and-rose gown beside the shop window!
    mx, my = .86, -1.34
    h.limb([(mx, my, -.08), (mx, my, .68)], [.09, .04], 'timber', 7, .88)
    h.limb([(mx, my, .42), (mx, my, .96), (mx, my, 1.28)], [.28, .12, .16], 'shutter', 10, 1.06)
    h.solid((mx, my, 1.38), (.07, .07, .09), 'sand', lambda d: 1.02)
    # Outdoor Display Rack of colorful rolled cloth bolts!
    h.block((-.06, -1.32, -.08), (.92, .48, .48), 'plank', 0, .94)
    for bx, col in ((-.32, 'roof'), (-.06, 'gold'), (.20, 'shutter')):
        h.limb([(bx, -1.52, .52), (bx, -1.12, .52)], [.105, .105], col, 9, 1.06)
    h.limb([(-.36, -1.32, .72), (.24, -1.32, .72)], [.095, .095], 'plaster', 9, 1.06)
    h.ivy(B[1], .95, 1.65, .75, 5)
    h.shrub(-1.66, -1.08, .20, 8, 'bloom')


@model('h_kitchen', 'b85c3c', '5d7c58')
def build_h_kitchen(h, s):
    """Downstream Shop: Cozy Chef's Bistro, Soup & Pastry House with chimney, counter & café table (2x2)."""
    # L-shaped warm bistro building + stone hearth kitchen wing
    B = h.stone_box(-1.62, 1.18, -.52, 1.42, 0, 1.58, 'sand', 4, 'stone')
    W = h.timber_box(-1.70, 1.26, -.60, 1.50, 1.58, 2.50, .82, .0)
    h.gable(-1.70, 1.26, -.60, 1.50, 2.50, 4.06, 'x', .28, .24, .08, 'roof', 'timber')
    h.dormer(-.24, -.54, .36, 2.88, .66, .52)
    # Stout stone bistro chimney with smoke_0
    h.chimney(1.18, .66, .0, 4.38, .46, 'stone')
    # Wide arched bistro doorway & serving hatch window + warm gold-cream striped awning
    h.door(B[0], .62, .74, 1.38, 'stone', True, True)
    h.window(B[0], 1.92, .48, 1.02, .68, False, True)
    h.lamp(B[0], 1.12, 1.26)
    _awning(h, -.28, 1.18, -.52, -1.24, 1.50, 1.18, 6, 'gold', 'plaster')
    # Bistro serving counter under awning packed with pies, cakes & golden pastries!
    h.block((.44, -1.04, -.08), (1.38, .46, .68), 'plank', 0, .94)
    h.block((.44, -1.04, .60), (1.44, .52, .06), 'sand', 0, 1.04)
    for px, col in ((.02, 'gold'), (.42, 'roof'), (.84, 'plaster')):
        h.limb([(px, -1.04, .66), (px, -1.04, .78)], [.13, .12], col, 9, 1.08)
        h.solid((px, -1.04, .82), .05, 'bloom' if col == 'plaster' else 'gold', lambda d: 1.16)
    # Outdoor stone stew hearth & bubbling copper cauldron on right (+X)!
    h.block((1.52, -.48, -.08), (.68, .68, .48), 'stone', 0, .96)
    h.limb([(1.52, -.48, .40), (1.52, -.48, .72)], [.22, .26], 'iron', 10, .82)
    h.solid((1.52, -.48, .74), (.20, .20, .06), 'gold', lambda d: 1.24)
    # Outdoor cozy café table & stools in front-left!
    h.limb([(-.98, -1.36, -.08), (-.98, -1.36, .54)], [.07, .07], 'timber', 7, .88)
    h.limb([(-.98, -1.36, .52), (-.98, -1.36, .58)], [.38, .38], 'plank', 10, .96)
    h.limb([(-.98, -1.36, .58), (-.98, -1.36, .70)], [.06, .055], 'plaster', 7, 1.10)
    for sx in (-1.46, -.50):
        h.limb([(sx, -1.36, -.08), (sx, -1.36, .34)], [.14, .14], 'plank', 8, .92)
    # Windows on sides & back
    h.window(B[2], .80, .54, .46, .56, True, True)
    h.window(B[2], 1.92, .54, .46, .56, True, True)
    h.window(B[3], .94, .54, .46, .56, True, True)
    h.window(h.gables[0], 1.06, .36, .34, .44, False)
    h.window(h.gables[1], 1.06, .36, .34, .44, False)
    h.shrub(1.56, -1.26, .18, 7, 'gold')


@model('h_carver', '6d737a', '6c7c66')
def build_h_carver(h, s):
    """Downstream Shop: Stone & Wood Sculptor's Workshop with open carving shed & half-carved statue (2x2)."""
    # Main stone-and-timber studio building on rear half (+Y)
    B = h.stone_box(-1.62, 1.44, -.16, 1.48, 0, 1.66, 'stone', 5, 'sand')
    W = h.timber_box(-1.70, 1.52, -.24, 1.56, 1.66, 2.54, .82, .0)
    h.gable(-1.70, 1.52, -.24, 1.56, 2.54, 4.10, 'x', .28, .24, .08, 'roof', 'timber')
    h.chimney(-1.30, 1.02, 2.56, 4.16, .36, 'stone')
    h.door(B[0], .68, .74, 1.38, 'sand', True, True)
    h.window(B[0], 2.10, .54, .64, .62, True, True)
    h.lamp(B[0], 1.24, 1.26)
    h.window(B[2], .92, .56, .48, .56, True, True)
    h.window(B[2], 2.10, .56, .48, .56, True, True)
    h.window(B[3], .84, .56, .44, .56, True, True)
    h.window(h.gables[0], .92, .36, .34, .42, False)
    # Open front timber carving porch canopy (-Y) raised slightly so marble statue shines clearly
    for sx in (-1.56, -.10, 1.38):
        h.bar((sx, -1.52, -.12), (sx, -1.52, 1.66), .055, 'timber', .88, 6)
    h.bar((-1.62, -1.52, 1.62), (1.44, -1.52, 1.62), .055, 'timber', .90, 6)
    h.quad([Vector((-1.64, -.16, 2.02)), Vector((1.48, -.16, 2.02)),
            Vector((1.48, -1.62, 1.60)), Vector((-1.64, -1.62, 1.60))], 'roof', .98, Vector((0, -.28, .96)))
    # Centerpiece: Half-carved white marble hero statue standing forward in bright light on stone pedestal!
    px, py = .54, -1.16
    h.block((px, py, -.08), (.62, .62, .46), 'sand', 0, 1.02)
    h.block((px, py, .38), (.52, .52, .10), 'plaster', 0, 1.06)
    h.limb([(px, py, .48), (px, py, 1.14)], [.17, .19], 'plaster', 10, 1.08)
    h.solid((px, py, 1.28), .12, 'plaster', lambda d: 1.10)
    # Sculpted shield & dramatic carved wing/cloak crest beside statue + sculptor's mallet workbench!
    h.block((px + .22, py + .04, .82), (.16, .28, .44), 'plaster', .20, 1.06)
    h.block((px - .20, py - .08, .72), (.14, .22, .36), 'plaster', -.16, 1.08)
    h.block((-.76, -1.04, -.08), (.94, .48, .56), 'plank', .06, .92)
    h.block((-.76, -1.04, .48), (.34, .28, .26), 'plaster', .22, 1.06)
    h.bar((-.38, -1.04, .52), (-.38, -.84, .66), .024, 'timber', .92, 5)
    h.block((-.38, -.82, .64), (.14, .08, .08), 'iron', .2, .84)
    # Raw marble blocks & timber log waiting to be carved
    h.block((1.54, -.96, -.08), (.46, .46, .44), 'plaster', .14, 1.02)
    h.limb([(-1.58, -1.06, .16), (-1.18, -.78, .16)], [.14, .14], 'timber', 8, .90)


# =============================================================================
# 3. EXPLORATION & EVACUATION EVENT PROPS (2 props)
# =============================================================================

@model('p_scout_camp', '9e6844', '58765c')
def build_p_scout_camp(h, s):
    """Exploration Rescue Event Prop: Open-front scout lean-to tarp facing -Y, map scroll, pack & glowing beacon lantern."""
    # Grounded low timber & earth camp footprint
    h.block((0, 0, -.16), (1.36, 1.32, .18), 'timber', 0, .80)
    # Angled scout canvas lean-to shelter with TALL OPEN FRONT facing -Y (24° gentle pitch so roof shows clearly!)
    for sx in (-.52, .52):
        h.bar((sx, -.22, -.14), (sx, -.22, .96), .036, 'timber', .88, 5)
        h.bar((sx, .48, -.12), (sx, .48, .64), .032, 'timber', .86, 5)
        h.bar((sx, -.22, .92), (sx, .48, .62), .028, 'timber', .86, 5)
    h.bar((-.54, -.22, .92), (.54, -.22, .92), .032, 'timber', .90, 5)
    # Solid 4cm-thick warm olive canvas tarp (top + underside + edges -> never culled from any angle!)
    t = Vector((0, 0, -.04))
    p_tl, p_tr = Vector((-.58, -.26, .95)), Vector((.58, -.26, .95))
    p_br, p_bl = Vector((.58, .52, .62)), Vector((-.58, .52, .62))
    h.quad([p_tl, p_tr, p_br, p_bl], 'shutter', 1.04, Vector((0, .39, .92)))
    h.quad([p_bl + t, p_br + t, p_tr + t, p_tl + t], 'sand', .84, Vector((0, -.39, -.92)))
    h.quad([p_tl + t, p_tr + t, p_tr, p_tl], 'shutter', .94, Vector((0, -1, 0)))
    h.quad([p_br + t, p_bl + t, p_bl, p_br], 'shutter', .88, Vector((0, 1, 0)))
    h.quad([p_bl + t, p_tl + t, p_tl, p_bl], 'shutter', .92, Vector((-1, 0, 0)))
    h.quad([p_tr + t, p_br + t, p_br, p_tr], 'shutter', .92, Vector((1, 0, 0)))
    # Rolled sage bedroll & dropped leather explorer rucksack clearly visible under the open tarp!
    h.limb([(-.36, .18, .14), (.32, .18, .14)], [.12, .12], 'sand', 8, .96)
    h.solid((-.28, -.10, .20), (.24, .20, .24), 'roof', lambda d: .90 + .16 * d.z, s['ICO2'])
    # UNROLLED CREAM MAP SCROLL on low wooden crate + gleaming brass compass right out front!
    h.block((.20, -.30, -.04), (.46, .34, .22), 'plank', .14, .94)
    h.block((.20, -.30, .18), (.42, .30, .04), 'plaster', .20, 1.10)
    h.limb([(.02, -.38, .22), (.10, -.18, .22)], [.038, .038], 'sand', 7, .98)
    h.solid((.24, -.28, .24), (.07, .07, .04), 'gold', lambda d: 1.32)
    # Bright glowing rescue beacon lantern hanging from front-right scout staff (with iron chain!)
    h.bar((.60, -.46, -.14), (.60, -.46, 1.40), .034, 'timber', .88, 5)
    h.bar((.60, -.46, 1.34), (.36, -.46, 1.34), .020, 'iron', .82, 4)
    h.bar((.36, -.46, 1.34), (.36, -.46, 1.18), .016, 'iron', .82, 4)
    h.block((.36, -.46, 1.00), (.20, .20, .26), 'gold', math.pi / 4, 1.50)
    # Small stone camp fire ring in front-left (-X, -Y)
    for k in range(6):
        a = s['TAU'] * k / 6.0
        h.solid((-.36 + .20 * math.cos(a), -.52 + .20 * math.sin(a), .04), .085, 'stone', lambda d: .90)
    h.solid((-.36, -.52, .10), (.11, .11, .16), 'gold', lambda d: 1.44)


@model('p_evac_wagon', '8c5a3c', '4f746c')
def build_p_evac_wagon(h, s):
    """Evacuation Prop: Covered pioneer evacuation wagon with curved cream canvas canopy, spoked wheels & trunks."""
    # Grounded axle shadow pad so it sits solidly on slopes
    h.block((0, 0, -.14), (1.28, 1.66, .16), 'timber', 0, .78)
    # Wagon chassis & wooden side boards (along Y, front shafts pointing -Y)
    h.block((0, .06, .36), (1.06, 1.68, .14), 'timber', 0, .88)
    for sx in (-.50, .50):
        h.block((sx, .06, .48), (.08, 1.66, .42), 'plank', 0, .94)
    h.block((0, .86, .48), (1.06, .08, .36), 'plank', 0, .92)
    # Front driver bench & twin hitch shafts (-Y)
    h.block((0, -.76, .62), (.98, .28, .10), 'plank', 0, .96)
    for sx in (-.34, .34):
        h.bar((sx, -.76, .40), (sx * .85, -1.52, .44), .036, 'timber', .90, 5)
    # Curved cream canvas pioneer hoop canopy!
    hoops = 7
    for i in range(hoops):
        a0 = math.pi * i / hoops
        a1 = math.pi * (i + 1) / hoops
        x0, z0 = .54 * math.cos(a0), .86 + .66 * math.sin(a0)
        x1, z1 = .54 * math.cos(a1), .86 + .66 * math.sin(a1)
        m = (a0 + a1) * .5
        n = Vector((math.cos(m), 0, math.sin(m)))
        h.quad([Vector((x0, -.64, z0)), Vector((x1, -.64, z1)),
                Vector((x1, .88, z1)), Vector((x0, .88, z0))], 'plaster', 1.00 + .06 * math.sin(m), n)
    # Strapped survivor supply chest, rolled sage bedroll & barrel peeking out rear tailgate!
    h.block((0, .68, .50), (.78, .54, .44), 'roof', 0, .92)
    h.block((0, .68, .72), (.80, .56, .05), 'gold', 0, 1.12)
    h.limb([(-.34, .82, 1.04), (.34, .82, 1.04)], [.14, .14], 'shutter', 8, .98)
    h.limb([(.62, .24, .54), (.62, .24, .88)], [.14, .14], 'plank', 8, .92)
    # 4 spoked wooden wagon wheels with iron rims
    for sx in (-.60, .60):
        for wy, wr in ((-.46, .34), (.54, .42)):
            for k in range(10):
                a0, a1 = s['TAU'] * k / 10.0, s['TAU'] * (k + 1) / 10.0
                h.bar((sx, wy + wr * math.cos(a0), wr + wr * math.sin(a0)),
                      (sx, wy + wr * math.cos(a1), wr + wr * math.sin(a1)), .034, 'iron', .82, 4)
            for sp in range(4):
                a = math.pi * sp / 4.0
                h.bar((sx, wy - wr * math.cos(a), wr - wr * math.sin(a)),
                      (sx, wy + wr * math.cos(a), wr + wr * math.sin(a)), .020, 'timber', .92, 4)
    # Glowing brass lantern suspended by iron hook from front canopy hoop
    h.bar((-.44, -.64, 1.24), (-.44, -.74, 1.24), .018, 'iron', .82, 4)
    h.bar((-.44, -.74, 1.24), (-.44, -.74, 1.14), .016, 'iron', .82, 4)
    h.block((-.44, -.74, .98), (.16, .16, .20), 'gold', math.pi / 4, 1.44)


# =============================================================================
# 4. RIVAL CULTURE A: WARM SUNLIT STONE PLAZA CITY (House 2x2 + Manor 3x3)
# =============================================================================

@model('rival_stone_house', 'c46c46', 'd4a44e')
def build_rival_stone_house(h, s):
    """Culture A (Warm Stone Plaza): 2-story sunlit cream-ochre limestone townhouse with balcony & awning (2x2)."""
    # Full dressed warm limestone masonry (no dark half-timbering — distinct sunlit southern European plaza culture!)
    B = h.stone_box(-1.58, 1.54, -.72, 1.32, 0, 1.72, 'sand', 5, 'plaster')
    U = h.stone_box(-1.54, 1.50, -.68, 1.28, 1.72, 3.06, 'plaster', 4, 'sand')
    # Stringcourse stone cornice molding between stories
    h.block((-.02, .30, 1.66), (3.26, 2.18, .12), 'sand', 0, 1.06)
    # Warm low-pitched terracotta gable roof (sunlit plaza silhouette)
    h.gable(-1.58, 1.54, -.72, 1.32, 3.06, 4.18, 'x', .30, .24, .05, 'roof', 'sand')
    h.chimney(1.12, .86, 3.00, 4.46, .36, 'sand')
    # Arched limestone doorway + sunlit ochre-cream striped piazza awning
    h.door(B[0], .72, .78, 1.44, 'stone', True, True)
    h.window(B[0], 2.12, .52, .82, .74, True, True)
    _awning(h, -.10, 1.34, -.72, -1.30, 1.56, 1.24, 6, 'shutter', 'plaster')
    # Upper recessed windows + carved limestone & wood flower balcony
    h.window(U[0], .86, .28, .48, .72, True, True)
    h.window(U[0], 2.12, .28, .48, .72, True, True)
    h.block((-.02, -.92, 1.70), (1.92, .48, .12), 'sand', 0, 1.04)
    for bx in (-.92, -.46, 0.0, .46, .92):
        h.bar((bx, -1.12, 1.78), (bx, -1.12, 2.30), .028, 'iron', .82, 4)
    h.bar((-.94, -1.12, 2.30), (.94, -1.12, 2.30), .030, 'timber', .92, 5)
    # Side & rear windows + terracotta amphora pots + climbing plaza ivy
    h.window(B[2], .90, .58, .52, .64, True, True)
    h.window(B[2], 2.18, .58, .52, .64, True, True)
    h.window(U[2], 1.54, .30, .56, .66, True, True)
    h.window(B[3], .98, .58, .48, .64, True, True)
    h.ivy(B[1], .95, 2.40, .85, 6)
    for ax in (-1.42, 1.42):
        h.limb([(ax, -1.04, -.08), (ax, -1.04, .28), (ax, -1.04, .46)], [.14, .18, .11], 'roof', 9, 1.02)
        h.solid((ax, -1.04, .54), (.16, .16, .12), 'leaf', lambda d: .80 + .22 * d.z, s['ICO1'])
        h.solid((ax, -1.04, .62), .06, 'bloom', lambda d: 1.12)


@model('rival_stone_manor', 'c26842', 'd2a24a')
def build_rival_stone_manor(h, s):
    """Culture A (Warm Stone Plaza): Grand L-shaped sunlit limestone patrician manor with cupola tower (3x3)."""
    # Main wide sunlit limestone hall wing (back)
    B1 = h.stone_box(-2.54, 2.46, -.36, 2.34, 0, 1.92, 'sand', 6, 'plaster')
    U1 = h.stone_box(-2.50, 2.42, -.32, 2.30, 1.92, 3.46, 'plaster', 5, 'sand')
    h.block((-.04, .99, 1.86), (5.16, 2.86, .14), 'sand', 0, 1.06)
    h.gable(-2.54, 2.46, -.36, 2.34, 3.46, 4.86, 'x', .32, .26, .06, 'roof', 'sand')
    # Forward sunlit loggia wing (-X, -Y)
    B2 = h.stone_box(-2.54, -.12, -2.18, -.28, 0, 1.92, 'sand', 5, 'plaster')
    U2 = h.stone_box(-2.50, -.16, -2.14, -.32, 1.92, 3.36, 'plaster', 4, 'sand')
    h.gable(-2.54, -.12, -2.18, -.28, 3.36, 4.54, 'y', .28, .24, .05, 'roof', 'sand')
    # Grand octagonal limestone bell-cupola stair tower at inner courtyard corner!
    tx, ty = 1.68, -.92
    s['tower'](h, tx, ty, .94, 0, 4.65, 8, 'sand', 6, 1.02)
    s['band'](h, tx, ty, .94, 1.90, .14, .08, 8, 'plaster')
    s['band'](h, tx, ty, .94, 3.42, .14, .08, 8, 'plaster')
    s['band'](h, tx, ty, .94, 4.56, .16, .10, 8, 'sand')
    h.spire(tx, ty, 1.12, 4.68, 6.26, 8, .12, 'roof')
    h.solid((tx, ty, 6.32), .12, 'gold', lambda d: 1.24)
    # Colonnaded limestone archway terrace & grand doors
    h.door(B2[0], 1.18, .92, 1.62, 'stone', True, True)
    h.door(B1[0], 2.86, .88, 1.56, 'stone', True, True)
    _awning(h, -.04, 1.24, -.36, -1.16, 1.72, 1.38, 6, 'shutter', 'plaster')
    # Upper arched patrician windows & wrought-iron balconies
    for u in (.72, 1.72):
        h.window(U2[0], u, .30, .48, .78, True, True)
    for u in (.92, 2.38, 3.74):
        h.window(U1[0], u, .32, .52, .80, True, True)
        h.window(U1[2], u, .32, .52, .76, True, True)
    h.window(B1[2], 1.32, .62, .56, .72, True, True)
    h.window(B1[2], 3.58, .62, .56, .72, True, True)
    h.chimney(-1.82, 1.74, 3.40, 5.24, .42, 'sand')
    # Courtyard terracotta fountain basin & blooming urns
    h.limb([(.42, -1.52, -.08), (.42, -1.52, .42)], [.46, .52], 'sand', 10, 1.02)
    h.limb([(.42, -1.52, .38), (.42, -1.52, .44)], [.42, .42], 'shutter', 10, 1.04)
    h.ivy(B2[3], .92, 2.60, 1.10, 7)
    h.shrub(-2.46, -2.34, .24, 9, 'bloom')


# =============================================================================
# 5. RIVAL CULTURE B: DEEP FOREST STEEP-GABLE VILLAGE (House 2x2 + Manor 3x3)
# =============================================================================

@model('rival_timber_house', '6b7b4e', '8c5a3c')
def build_rival_timber_house(h, s):
    """Culture B (Forest Steep-Gable Village): Fairy-tale woodland cottage with ultra-steep mossy roof (2x2)."""
    # Mossy river-stone plinth + rich timber-beamed lower & cantilevered upper floor
    B = h.stone_box(-1.46, 1.42, -.68, 1.24, 0, 1.34, 'stone', 5, 'timber')
    W = h.timber_box(-1.60, 1.56, -.82, 1.38, 1.34, 2.26, .76, .0)
    # Dramatic ultra-steep mossy woodland gable roof (distinct fairy-tale peak silhouette!)
    h.gable(-1.60, 1.56, -.82, 1.38, 2.26, 4.68, 'y', .34, .28, .12, 'roof', 'timber')
    h.dormer(1.12, -.42, .62, 2.86, .58, .54)
    # Decorative carved crossed timber ridge finials on front gable!
    h.bar((-.18, -1.10, 4.46), (.22, -1.10, 4.96), .036, 'timber', .92, 5)
    h.bar((.18, -1.10, 4.46), (-.22, -1.10, 4.96), .036, 'timber', .92, 5)
    # Cozy timber-canopied woodland entrance porch
    h.door(B[0], 1.44, .74, 1.28, 'timber', True, True)
    for sx in (-.48, .44):
        h.bar((sx, -1.18, -.10), (sx, -1.18, 1.32), .048, 'timber', .88, 6)
    h.gable(-.56, .52, -1.24, -.64, 1.32, 2.02, 'y', .18, .16, .06, 'roof', 'timber')
    h.lamp(B[0], 1.98, 1.12)
    # Warm wood-shuttered windows & abundant forest ivy/moss
    h.window(B[0], .56, .46, .44, .54, True, True)
    h.window(B[0], 2.34, .46, .44, .54, True, True)
    h.window(W[0], 1.58, .22, .54, .58, True, True)
    h.window(B[2], 1.44, .48, .52, .56, True, True)
    h.window(W[2], 1.58, .22, .50, .54, True, True)
    h.window(B[3], .96, .48, .48, .54, True, True)
    h.window(h.gables[0], 1.10, .44, .36, .46, False)
    h.window(h.gables[1], 1.10, .44, .36, .46, False)
    h.chimney(-1.24, .82, 2.20, 4.52, .38, 'stone')
    h.ivy(B[1], .92, 2.20, 1.00, 8)
    h.ivy(B[3], .84, 1.90, .85, 6)
    h.shrub(-1.54, -1.04, .24, 9, 'bloom')
    h.shrub(1.48, -.98, .22, 8, 'gold')


@model('rival_timber_manor', '5f7348', '94603e')
def build_rival_timber_manor(h, s):
    """Culture B (Forest Steep-Gable Village): Grand woodland timber lodge manor with twin sweeping gables (3x3)."""
    # Heavy mossy stone foundation + grand cross-gable woodland timber lodge
    B1 = h.stone_box(-2.56, 2.48, -.44, 2.26, 0, 1.62, 'stone', 6, 'timber')
    W1 = h.timber_box(-2.68, 2.60, -.56, 2.38, 1.62, 2.74, .82, .0)
    h.gable(-2.68, 2.60, -.56, 2.38, 2.74, 5.56, 'x', .36, .30, .13, 'roof', 'timber')
    # Dramatic front-projecting steep cross-gable wing (-Y) with cantilevered timber gallery!
    B2 = h.stone_box(-1.26, 1.24, -2.12, -.34, 0, 1.62, 'stone', 5, 'timber')
    W2 = h.timber_box(-1.38, 1.36, -2.26, -.44, 1.62, 2.74, .80, .0)
    h.gable(-1.38, 1.36, -2.26, -.44, 2.74, 5.42, 'y', .34, .28, .12, 'roof', 'timber')
    # Crossed timber ridge finials on front gable peak
    h.bar((-.22, -2.56, 5.20), (.24, -2.56, 5.74), .042, 'timber', .92, 5)
    h.bar((.22, -2.56, 5.20), (-.24, -2.56, 5.74), .042, 'timber', .92, 5)
    # Grand timber entrance porch & cantilevered wooden balcony gallery
    h.door(B2[0], 1.25, .92, 1.48, 'timber', True, True)
    h.block((0, -2.44, 1.56), (2.28, .48, .12), 'timber', 0, .92)
    for bx in (-1.04, -.52, 0.0, .52, 1.04):
        h.bar((bx, -2.64, 1.66), (bx, -2.64, 2.26), .036, 'timber', .90, 5)
    h.bar((-1.08, -2.64, 2.26), (1.08, -2.64, 2.26), .040, 'plank', .96, 5)
    # Tall hunting-lodge stone hearth chimney rising on right wing
    h.chimney(2.42, .88, .0, 5.78, .54, 'stone')
    # Windows across all facades & lush woodland ivy
    h.window(W2[0], .68, .24, .48, .60, True, True)
    h.window(W2[0], 2.04, .24, .48, .60, True, True)
    h.window(W1[0], .68, .24, .48, .58, True, True)
    h.window(W1[0], 4.54, .24, .48, .58, True, True)
    h.window(B1[2], 1.42, .56, .54, .64, True, True)
    h.window(B1[2], 3.58, .56, .54, .64, True, True)
    h.window(W1[2], 2.52, .26, .62, .62, True, True)
    h.window(h.gables[2], 1.36, .48, .42, .54, False)
    h.ivy(B2[3], .92, 2.20, 1.00, 7)
    h.ivy(B2[1], .92, 2.20, 1.00, 7)
    h.shrub(-1.92, -1.68, .28, 10, 'bloom')
    h.shrub(1.94, -1.64, .26, 9, 'gold')


# =============================================================================
# 6. RIVAL CULTURE C: ALPINE SNOW-PEAK MOUNTAIN TOWN (House 2x2 + Manor 3x3)
# =============================================================================

@model('rival_snow_house', '475e78', 'c88a42')
def build_rival_snow_house(h, s):
    """Culture C (Alpine Snow-Peak): Steep 55° slate-blue snow-frosted mountain chalet with heavy stone base (2x2)."""
    # Heavy alpine stone ground floor + dressed pale stone quoins + warm pine-timber upper chalet
    B = h.stone_box(-1.54, 1.46, -.68, 1.30, 0, 1.52, 'stone', 6, 'sand')
    W = h.timber_box(-1.66, 1.58, -.80, 1.42, 1.52, 2.40, .78, .0)
    # Steep snow-shedding slate-blue alpine gable roof + thick pale snow-frosted crust on ridge & eaves!
    h.gable(-1.66, 1.58, -.80, 1.42, 2.40, 4.58, 'x', .36, .28, .06, 'roof', 'timber')
    _snow_cap(h, -1.66, 1.58, -.80, 1.42, 2.40, 4.58, 'x', .36)
    # Oversized stout mountain-hearth stone chimney (for harsh winters!)
    h.chimney(1.12, .72, .0, 4.74, .52, 'stone')
    h.block((1.12, .72, 4.70), (.62, .62, .10), 'plaster', 0, 1.08)
    # Deep recessed storm porch & warm glowing amber hearth windows
    h.door(B[0], .72, .74, 1.34, 'stone', True, True)
    h.window(B[0], 2.04, .52, .56, .58, True, False)
    h.lamp(B[0], 1.28, 1.24)
    # Warm glowing lantern glass panes accent in upper alpine loft
    h.window(W[0], .86, .20, .48, .54, True, False)
    h.window(W[0], 2.28, .20, .48, .54, True, False)
    h.window(B[2], .94, .52, .48, .56, True, False)
    h.window(B[2], 2.08, .52, .48, .56, True, False)
    h.window(h.gables[0], 1.12, .44, .34, .44, False)
    h.window(h.gables[1], 1.12, .44, .34, .44, False)
    # Stacked winter firewood shelter tucked safely under front-right deep eave!
    for k in range(5):
        h.limb([(.42 + .18 * k, -1.04, .14), (.42 + .18 * k, -.74, .14)], [.085, .085], 'timber', 7, .90)
        if k < 4:
            h.limb([(.51 + .18 * k, -1.02, .30), (.51 + .18 * k, -.74, .30)], [.082, .082], 'plank', 7, .94)
    # Soft snowdrift banks beside the stone entrance steps
    h.solid((-1.42, -1.02, .08), (.34, .26, .16), 'plaster', lambda d: 1.04 + .08 * d.z, s['ICO1'])
    h.solid((1.44, -.98, .08), (.30, .24, .14), 'plaster', lambda d: 1.04 + .08 * d.z, s['ICO1'])


@model('rival_snow_manor', '435872', 'cc8e44')
def build_rival_snow_manor(h, s):
    """Culture C (Alpine Snow-Peak): Grand alpine stone-and-pine fortress manor with steep snow spire turret (3x3)."""
    # Massive alpine stone main keep-hall + steep snow-frosted pine gable
    B1 = h.stone_box(-2.56, 2.34, -.44, 2.28, 0, 1.88, 'stone', 7, 'sand')
    W1 = h.timber_box(-2.66, 2.44, -.54, 2.38, 1.88, 3.04, .84, .0)
    h.gable(-2.66, 2.44, -.54, 2.38, 3.04, 5.66, 'x', .38, .30, .06, 'roof', 'timber')
    _snow_cap(h, -2.66, 2.44, -.54, 2.38, 3.04, 5.66, 'x', .38)
    # Forward projecting snow-porch wing (-X, -Y)
    B2 = h.stone_box(-2.46, -.12, -2.06, -.36, 0, 1.88, 'stone', 5, 'sand')
    W2 = h.timber_box(-2.54, -.04, -2.14, -.44, 1.88, 2.94, .82, .0)
    h.gable(-2.54, -.04, -2.14, -.44, 2.94, 5.06, 'y', .34, .26, .06, 'roof', 'timber')
    _snow_cap(h, -2.54, -.04, -2.14, -.44, 2.94, 5.06, 'y', .34)
    # Soaring octagonal alpine stone watch-turret with ultra-steep snow-frosted conical spire!
    tx, ty = 1.66, -1.04
    s['tower'](h, tx, ty, .96, 0, 4.78, 8, 'stone', 7, .96)
    s['band'](h, tx, ty, .96, 1.88, .14, .08, 8, 'sand')
    s['band'](h, tx, ty, .96, 3.46, .14, .08, 8, 'sand')
    s['band'](h, tx, ty, .96, 4.68, .16, .12, 8, 'plaster')
    h.spire(tx, ty, 1.18, 4.82, 7.26, 8, .14, 'roof')
    # Snow-frosted ring on turret eaves & spire cap
    h.solid((tx, ty, 7.28), .14, 'plaster', lambda d: 1.12)
    # Double alpine hearth chimneys
    h.chimney(-1.78, 1.68, 3.00, 5.96, .52, 'stone')
    h.chimney(1.66, 1.68, 3.00, 5.82, .48, 'stone')
    # Covered winter entrance & warm amber shuttered windows
    h.door(B2[0], 1.16, .88, 1.56, 'stone', True, True)
    h.lamp(B2[0], 1.84, 1.38)
    h.window(W2[0], .72, .26, .48, .64, True, False)
    h.window(W2[0], 1.76, .26, .48, .64, True, False)
    for u in (1.02, 2.48, 3.84):
        h.window(W1[0], u, .28, .50, .64, True, False)
        h.window(W1[2], u, .28, .50, .64, True, False)
    h.window(B1[2], 1.38, .62, .54, .68, True, False)
    h.window(B1[2], 3.46, .62, .54, .68, True, False)
    # Winter firewood stack & snowdrifts around entrance
    for k in range(5):
        h.limb([(.12 + .18 * k, -1.04, .14), (.12 + .18 * k, -.62, .14)], [.09, .09], 'timber', 7, .90)
    for sx, sy in ((-2.48, -2.26), (.42, -2.02), (2.48, -.42)):
        h.solid((sx, sy, .10), (.42, .32, .18), 'plaster', lambda d: 1.05 + .06 * d.z, s['ICO1'])


# =============================================================================
# MAIN EXPORT LOOP
# =============================================================================
if __name__ == '__main__':
    targets = sys.argv[1:] if len(sys.argv) > 1 else list(MODELS.keys())
    for name in targets:
        if name not in MODELS:
            sys.exit(f'Unknown model: {name}')
        fn, roof, shutter = MODELS[name]
        house_kit.R = dabs.start(11)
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
