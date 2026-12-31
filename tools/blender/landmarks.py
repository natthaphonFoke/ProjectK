"""The hero statue on the town square: assets/models/props/p_hero_statue.glb.
Usage: model-python tools/blender/landmarks.py  (then import in Godot, then tools/ui/icons.py card_hero_statue)
A travelling hero, both hands on a planted sword, on a plain plinth. The owner wants nothing around it (no torches, flags, flowers or gold)
and one lump of stone, rounded everywhere, with no piece that floats or shows a joint: so the parts are only rough clay here. They are modelled
one by one, melted into a single skin (voxel remesh), rubbed smooth only along the seams where two of them meet (so faces, fingers and folds
stay crisp), thinned out, and painted with the shade that gathers in the hollows.
One cell is 2 units, the front is -Y."""
import math, os, sys
import bpy
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import dabs, house_kit
from mathutils import Vector
from mathutils.bvhtree import BVHTree
OUT = os.path.join(HERE, '..', '..', 'assets', 'models', 'props')
TAU = math.tau
V = lambda *p: Vector(p)
# one weathered stone for all of it, in the shutter slot: the roof slot takes a tint of its own on every piece and fills with snow
STONE = '868a8f'
# the size of a grain of clay, triangles left after thinning out
BODY, HEAD = (.0048, 14500), (.0036, 6000)
# a seam reaches this far, and is rubbed this often
SEAM, RUBS = .024, 22


class Clay:
    """closed lumps, all in one mesh"""
    def __init__(s): s.v, s.f, s.part, s.parts = [], [], 'one', {}
    def grid(s, rows):
        """rings of points, closed at both ends"""
        b, n, b0 = len(s.v), len(rows[0]), len(s.f); s.v += [tuple(p) for r in rows for p in r]
        for i in range(len(rows) - 1):
            for j in range(n): k = (j + 1) % n; s.f.append((b + i * n + j, b + i * n + k, b + i * n + n + k, b + i * n + n + j))
        s.f += [tuple(b + j for j in range(n))[::-1], tuple(b + (len(rows) - 1) * n + j for j in range(n))]; s.parts.setdefault(s.part, []).extend(s.f[b0:])
    def tube(s, pts, n=16):
        """a limb through (point, radius), round at both ends"""
        P = [(Vector(p), r) for p, r in pts]; a, b = (P[0][0] - P[1][0]).normalized(), (P[-1][0] - P[-2][0]).normalized()
        ends = lambda p, r, d: [(p + d * r * h, r * math.sqrt(1 - h * h)) for h in (.45, .80, .97)]
        P = ends(*P[0], a)[::-1] + P + ends(*P[-1], b); rows = []
        for i, (p, r) in enumerate(P):
            d = (P[min(i + 1, len(P) - 1)][0] - P[max(i - 1, 0)][0]).normalized(); u = d.cross(V(0, 1, 0)); u = (u if u.length > .2 else d.cross(V(1, 0, 0))).normalized(); w = d.cross(u)
            rows.append([p + (u * math.cos(TAU * k / n) + w * math.sin(TAU * k / n)) * r for k in range(n)])
        s.grid(rows)
    def ball(s, c, r, n=16):
        c = Vector(c); s.grid([[c + V(r[0] * math.sin(a) * math.cos(TAU * k / n), r[1] * math.sin(a) * math.sin(TAU * k / n), r[2] * math.cos(a)) for k in range(n)] for a in [math.pi * (i + .15) / 10.3 for i in range(11)]])
    def box(s, x, y, z0, z1): s.grid([[V(a * x, b * y, z) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for z in (z0, z1)])


def plinth(h, top):
    """two steps, a plain block with a raised plate, a cornice; every block sinks into the next"""
    for r, z0, z1, l in ((.86, -.25, .13, .80), (.70, .08, .27, .90), (.52, .22, .37, .95), (.42, .30, top - .12, .92), (.465, top - .155, top - .055, .86), (.52, top - .10, top, 1.02)): h.block((0, 0, z0), (r * 2, r * 2, z1 - z0), 'shutter', 0, l)
    h.block((0, -.405, .48), (.60, .08, top - .25 - .48), 'shutter', 0, 1.0)


def writing(h, top):
    """the lines cut into the plate: a stroke of shade each"""
    n = 5; z0, z1 = .50, top - .25; step = (z1 - z0 - .10) / n
    for i in range(n):
        w = (.15, .22, .19, .22, .12)[i]; z = z1 - .05 - step * (i + .5); y = -.4475
        h.face([V(-w, y, z - .011), V(w, y, z - .011), V(w, y, z + .011), V(-w, y, z + .011)], 'shutter', .30, V(0, -1, 0), .5)


def hero(c, z, s):
    """s times a figure 1.8 high, standing on z"""
    P = lambda x, y, k: V(x * s, y * s, z + k * s)
    tube = lambda *q: c.tube([(P(*p[:3]), p[3] * s) for p in q]); ball = lambda p, r: c.ball(P(*p), [k * s for k in r])
    def loft(rings, fold=None, n=48): c.grid([[P(x + (rx + (fold(k, i) if fold else 0)) * math.cos(TAU * k / n), y + (ry + (fold(k, i) if fold else 0)) * math.sin(TAU * k / n), h) for k in range(n)] for i, (x, y, h, rx, ry) in enumerate(rings)])
    # boots and legs, a little apart
    c.part = 'legs'
    for x in (-1, 1):
        ball((x * .137, -.060, .035), (.066, .140, .062)); tube((x * .130, .012, .03, .066), (x * .130, .014, .20, .072), (x * .127, .018, .36, .088)); tube((x * .127, .017, .33, .100), (x * .126, .016, .37, .104)); tube((x * .125, .012, .34, .080), (x * .115, .0, .60, .096), (x * .090, .0, .84, .110))
        for k in (.10, .165, .23): loft([(x * .130, .014, k + d, e, e * 1.04) for d, e in ((-.014, .062), (-.011, .084), (.011, .084), (.014, .062))])
    # long coat, folds towards the hem, belt
    c.part = 'coat'
    loft([(0, .015, .425, .232, .185), (0, .015, .435, .256, .208), (0, .014, .475, .254, .206), (0, .014, .482, .236, .188), (0, .010, .62, .218, .172), (0, .004, .78, .192, .150), (0, 0, .95, .152, .118)], lambda k, i: (.022, .022, .022, .022, .016, .007, 0)[i] * math.cos(k * TAU / 6))
    loft([(0, 0, .872, .156, .124), (0, 0, .880, .192, .160), (0, 0, .946, .188, .156), (0, 0, .954, .154, .122)]); c.tube([(P(.040 * a, -.166, .913 + .036 * b), .011 * s) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))]); tube((.05, -.158, .905, .018), (.075, -.150, .80, .017), (.080, -.166, .735, .015))
    # chest, neck
    loft([(0, 0, .93, .146, .114), (0, -.004, 1.03, .158, .124), (0, -.010, 1.16, .188, .146), (0, -.008, 1.27, .208, .148), (0, 0, 1.36, .195, .124), (0, .005, 1.42, .120, .094), (0, .004, 1.46, .072, .072)])
    for x in (-1, 1): tube((x * .034, -.112, .965, .013), (x * .030, -.140, 1.06, .013), (x * .030, -.158, 1.16, .013), (x * .034, -.156, 1.26, .013)); tube((x * .030, -.152, .86, .013), (x * .036, -.176, .72, .014), (x * .046, -.196, .58, .015), (x * .056, -.208, .45, .015))
    for k in (1.00, 1.07, 1.14, 1.21): ball((0, -.128 - .16 * (k - .98) + .16 * max(0, k - 1.15), k), (.015, .016, .015))
    # arms, both hands folded over the pommel
    y = -.300
    for x in (-1, 1):
        c.part = 'arm%d' % x
        ball((x * .205, .0, 1.325), (.092, .088, .092)); tube((x * .210, .0, 1.32, .080), (x * .245, -.018, 1.22, .070), (x * .260, -.050, 1.115, .062)); tube((x * .260, -.050, 1.115, .062), (x * .180, -.170, 1.078, .060), (x * .080, -.265, 1.060, .046)); tube((x * .215, -.126, 1.086, .070), (x * .150, -.196, 1.074, .078), (x * .122, -.222, 1.069, .086)); tube((x * .262, -.030, 1.130, .070), (x * .258, -.052, 1.106, .070))
        c.part = 'sword'
        ball((x * .040, y + .006, 1.064 + (.022 if x > 0 else .0)), (.066, .060, .030))
        for k in range(4): d = .024 if x > 0 else 0; j = y - .046 + .030 * k; tube((x * .046, j, 1.094 + d, .0155), (x * .004, j - .004, 1.104 + d, .0155), (-x * .036, j - .004, 1.088 + d, .014), (-x * .054, j, 1.058 + d, .012))
    # the sword, point in the stone
    c.part = 'sword'
    c.grid([[P(a * w, y + b * d, k) for a, b in ((1, 0), (0, 1), (-1, 0), (0, -1))] for k, w, d in ((-.03, .016, .012), (.09, .036, .020), (.45, .046, .026), (.82, .052, .028))])
    tube((0, y, .80, .024), (0, y, 1.04, .023)); ball((0, y, 1.030), (.040, .040, .040)); tube((-.175, y, .825, .017), (-.09, y, .806, .022), (0, y, .802, .030), (.09, y, .806, .022), (.175, y, .825, .017)); [ball((q * .180, y, .826), (.028, .026, .028)) for q in (-1, 1)]; [ball((0, y, k), (.029, .029, .010)) for k in (.87, .91, .95, .99)]
    # cloak: a cowl round the shoulders, then long heavy folds, blown a little to one side
    c.part = 'cowl'
    loft([(0, .008, 1.225, .272, .178), (0, .008, 1.240, .304, .206), (0, .010, 1.310, .300, .200), (0, .010, 1.385, .226, .164), (0, .006, 1.440, .126, .118), (0, .004, 1.492, .116, .112), (0, .004, 1.500, .092, .088)], lambda k, i: (.020, .020, .013, .006, 0, 0, 0)[i] * math.cos(k * TAU / 5.3333)); ball((0, -.128, 1.425), (.034, .024, .034))
    c.part = 'cloak'; rows, cols, B = 21, 61, []
    for i in range(rows):
        t = i / (rows - 1); face, back = [], []
        for j in range(cols):
            u = 2 * j / (cols - 1) - 1; half = .225 + .150 * t ** .8; yy = .150 - .150 * abs(u) ** 2.6 * (1 - t * .30) + .11 * t ** 1.4 + (.008 + .038 * t) * (math.cos(u * 12.0 + t * 1.0) + .30 * math.cos(u * 25 + 1.5)); x = u * half + .05 * t ** 2.2; k = 1.36 - 1.29 * t
            face.append((x, yy, k))
        for j, (x, yy, k) in enumerate(face):      # as thick at its edges as in the middle
            a, b = face[max(j - 1, 0)], face[min(j + 1, cols - 1)]; d = V(b[1] - a[1], a[0] - b[0], 0).normalized() * .044; back.append(P(x + d.x, yy + d.y, k))
        B.append([P(*q) for q in face] + back[::-1])
    c.grid(B)


def head(c, z, s):
    P = lambda x, y, k: V(x * s, y * s, z + k * s)
    tube = lambda *q: c.tube([(P(*p[:3]), p[3] * s) for p in q]); ball = lambda p, r: c.ball(P(*p), [k * s for k in r])
    def loft(rings, n): c.grid([[P(x + rx * math.cos(TAU * k / n), y + ry * math.sin(TAU * k / n), h) for k in range(n)] for x, y, h, rx, ry in rings])
    tube((0, .010, 1.38, .066), (0, .0, 1.53, .060))
    # skull, jaw, brow, nose; the eyes look straight ahead
    loft([(0, -.046, 1.500, .024, .028), (0, -.032, 1.520, .054, .058), (0, -.016, 1.560, .080, .090), (0, -.006, 1.620, .093, .104), (0, .004, 1.690, .096, .108), (0, .010, 1.750, .076, .088), (0, .012, 1.780, .030, .034)], 28)
    tube((0, -.102, 1.665, .010), (0, -.124, 1.612, .014)); tube((0, -.112, 1.606, .017), (0, -.096, 1.602, .015)); tube((-.020, -.094, 1.576, .009), (0, -.099, 1.575, .009), (.020, -.094, 1.576, .009)); tube((-.016, -.090, 1.560, .010), (.016, -.090, 1.560, .010)); ball((0, -.088, 1.530), (.022, .018, .016))
    for x in (-1, 1): tube((x * .014, -.106, 1.664, .012), (x * .044, -.104, 1.675, .014), (x * .074, -.082, 1.668, .012)); ball((x * .041, -.088, 1.638), (.021, .014, .013)); ball((x * .094, .004, 1.630), (.016, .024, .034))
    # hair in heavy locks from the crown outwards
    ball((0, .022, 1.700), (.099, .106, .094)); lock = lambda *q: tube(*((*p, w) for p, w in zip(q, (.020, .030, .026, .009))))
    for k in range(15):
        q = math.radians(-14 + 208 * k / 14); i, j = math.cos(q), math.sin(q); o = .012 * (k % 2); lock((i * .040, .02 + j * .040, 1.792 + o * .4), (i * (.096 + o), .02 + j * (.100 + o), 1.735), (i * (.108 + o), .022 + j * (.116 + o), 1.655), (i * (.112 - o) + .014, .022 + j * (.122 - o), 1.575 - o * 1.8))
    for x, i, j in ((-.082, -.022, .0), (-.052, -.030, -.016), (-.018, -.022, .004), (.020, .022, -.012), (.054, .028, .0), (.084, .022, -.014)): lock((x * .4, -.020, 1.796), (x * .8, -.080, 1.772), (x + i * .4, -.112, 1.730), (x + i, -.120, 1.680 + j))
    for x, j, k in ((-.045, .02, 1.822), (.005, .0, 1.830), (.045, .05, 1.822)): lock((x * .5, -.03, 1.775), (x, j, 1.798), (x + .018, j + .035, 1.808), (x + .036, j + .070, k - .006))


def melt(c, grain, triangles):
    """the lumps as one skin: crisp where a lump is itself, round where two of them meet"""
    me = bpy.data.meshes.new('clay'); me.from_pydata(c.v, [], c.f); me.update(); o = bpy.data.objects.new('clay', me); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active = o; o.select_set(True)
    def do(kind, **kw):
        m = o.modifiers.new('m', kind); [setattr(m, k, v) for k, v in kw.items()]; bpy.ops.object.modifier_apply(modifier='m')
    do('REMESH', mode='VOXEL', voxel_size=grain, adaptivity=0); do('SMOOTH', factor=.5, iterations=2)
    if len(c.parts) > 1:
        trees = [BVHTree.FromPolygons(c.v, f) for f in c.parts.values()]; seam = o.vertex_groups.new(name='seam'); near = {}
        for v in o.data.vertices:
            d = sorted(q[3] for q in (tree.find_nearest(v.co, SEAM) for tree in trees) if q[0])
            if len(d) > 1: near.setdefault(round(1 - d[1] / SEAM, 1), []).append(v.index)
        for w, many in near.items(): seam.add(many, w, 'REPLACE')
        do('SMOOTH', factor=.6, iterations=RUBS, vertex_group='seam')
    me = o.data; me.calc_loop_triangles(); do('DECIMATE', ratio=min(1, triangles / len(me.loop_triangles)), use_collapse_triangulate=True); return o


def paint(h, lumps, floor):
    """bright where the sky falls on the stone, dark where the shade gathers in the hollows"""
    points, normals, faces = [], [], []
    for o in lumps:
        me = o.data; me.update(); b = len(points); points += [v.co.copy() for v in me.vertices]; normals += [n.vector.copy() for n in me.vertex_normals]; faces += [tuple(b + i for i in p.vertices) for p in me.polygons]
    b = len(points); r = .52; ground = [V(-r, -r, floor), V(r, -r, floor), V(r, r, floor), V(-r, r, floor)]; tree = BVHTree.FromPolygons(points + ground, faces + [(b, b + 1, b + 2, b + 3)])
    n = 48; rays = [V(math.sqrt(1 - q * q) * math.cos(i * 2.39996), math.sqrt(1 - q * q) * math.sin(i * 2.39996), q) for i in range(n) for q in [1 - (2 * i + 1) / n]]; light = []
    for p, m in zip(points, normals):
        far = lambda reach, near: (lambda seen: sum(1 for d in seen if tree.ray_cast(p + m * near, d, reach)[0] is None) / max(1, len(seen)))([d for d in rays if d.dot(m) > .12])
        light.append(.02 + .38 * far(.30, .010) + .52 * far(.06, .004) + .20 * m.z)
    for q in faces: h.face([points[i] for i in q], 'shutter', [light[i] for i in q], [normals[i] for i in q], .5)


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True); house_kit.R = dabs.start(9)
    name = 'p_hero_statue'; top = 1.30; h = house_kit.House(name); h.soft = True; plinth(h, top); writing(h, top)
    body, skull = Clay(), Clay(); hero(body, top - .01, 1.22); head(skull, top - .01, 1.22); lumps = [melt(body, *BODY), melt(skull, *HEAD)]; paint(h, lumps, top)
    for o in lumps: bpy.data.objects.remove(o)
    h.done()
    for mark in ('roof_' + STONE, 'shutter_' + STONE): bpy.context.scene.collection.objects.link(bpy.data.objects.new(mark, None))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + '.glb'), export_materials='NONE')
    v = [p.co for p in bpy.data.objects[name].data.vertices]; print(name, *('%s %.2f..%.2f' % (a, min(p[i] for p in v), max(p[i] for p in v)) for i, a in enumerate('XYZ')))


if __name__ == '__main__': build()
