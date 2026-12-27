"""Rock faces, stairs and crags for high ground (view3d/cliffs_view.gd).
usage (repo root): python tools/blender/cliffs.py
Writes assets/models/cliffs.glb. One step of land is RISE units. A wall piece stands on the low ground at z 0, its back at y=0 under the high ground, its face towards -Y (Godot +Z)."""
import bpy, bmesh, math, os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import dabs, house_kit; R=dabs.start(47); house_kit.R=R; from house_kit import *; R=house_kit.R
RISE=2.3   # same as Relief.RISE
def rock(h,c,size,color='stone',n=18,box=.62,snow=False,rough=.12):
    """a chiselled boulder: the hull of random points between a ball (box 0) and a block (box 1), few large facets"""
    c=Vector(c); size=Vector(size); bm=bmesh.new()
    for i in range(n):
        p=Vector((R.gauss(0,1),R.gauss(0,1),R.gauss(0,1))).normalized(); m=max(abs(p.x),abs(p.y),abs(p.z)); p=p.lerp(p/m,box)*R.uniform(1-rough,1); bm.verts.new((p.x*size.x,p.y*size.y,p.z*size.z))
    bmesh.ops.convex_hull(bm,input=bm.verts); bmesh.ops.dissolve_limit(bm,angle_limit=.30,verts=bm.verts,edges=bm.edges); tone=R.uniform(-.05,.05); rnd=R.random()
    for f in bm.faces:
        f.normal_update(); d=f.normal; pts=[c+v.co for v in f.verts]
        if d.z<-.75 or len(pts)<3: continue
        l=.80+.26*d.z-.10*d.x-.04*d.y+tone+R.uniform(-.05,.05); is_cap=snow and d.z>.35
        h.face(pts,'plaster' if is_cap else color,[(1.06 if is_cap else l)+.10*((p.z-c.z)/size.z) for p in pts],d,(rnd+R.uniform(-.12,.12))%1)
    bm.free()
def fringe(h,x0,x1,z,y=-.42,n=26,drop=.16):
    """grass that hangs over the edge"""
    for i in range(n):
        x=R.uniform(x0,x1); h.dab((x,y+R.uniform(-.10,.22),z+R.uniform(-drop,.05)),(R.gauss(0,.3),-.7,.9),R.uniform(.09,.15),R.uniform(.05,.08),'leaf',R.uniform(.72,1.05),(0,-.3,1),None,6,.25)
def wall(h,w=1.06,row=None):
    """two rows of blocks, the upper one set back, loose stones at the foot"""
    x=-w
    while x<w-.12:
        b=min(R.uniform(.46,.86),w-x+.10); z=R.uniform(.52,.74)*RISE; rock(h,(x+b/2,-.36+R.uniform(-.09,.05),z*.42),(b*.56,.46,z*.60),R.choice(['stone','stone','slate']),18,.72); x+=b*.92
    x=-w-.06
    while x<w-.12:
        b=min(R.uniform(.50,.95),w-x+.12); z=R.uniform(.92,1.03)*RISE; rock(h,(x+b/2,-.20+R.uniform(-.06,.06),z*.72),(b*.56,.40,z*.32),R.choice(['stone','stone','sand','slate']),18,.74); x+=b*.92
    for i in range(R.randint(2,4)): r=R.uniform(.10,.22); rock(h,(R.uniform(-w,w)*.92,R.uniform(-1.05,-.72),r*.35),(r*1.2,r,r*.8),'stone',12,.4)
for k in range(4):
    h=House('c_wall_%d'%k); wall(h); fringe(h,-1.05,1.05,RISE+.02,-.46)
    if k in(1,3): h.ivy(Side((-1,-.62),(1,0),2,0),R.uniform(.5,1.4),R.uniform(1.3,1.8),.34,4)
    h.done()
for k in range(2):   # where a hill turns a corner: a bulge whose back is at the corner itself, face towards -Y
    h=House('c_corner_%d'%k)
    for x,y,z,b in((-.34,-.12,.66,.40),(.32,-.16,.60,.42),(0,-.34,.50,.44)): rock(h,(x,y,z*RISE*.42),(b,.42,z*RISE*.62),R.choice(['stone','slate']),18,.68)
    for x,b in((-.22,.42),(.24,.42)): rock(h,(x,.04,RISE*.72),(b,.42,RISE*R.uniform(.29,.33)),R.choice(['stone','sand','stone']),18,.70)
    r=.17; rock(h,(R.uniform(-.4,.4),-.86,r*.3),(r*1.2,r,r*.8),'stone',12,.4); fringe(h,-.55,.55,RISE+.02,-.22,16); h.done()
for k in range(3):   # shards that break the line of a mountain
    h=House('c_crag_%d'%k)
    for i in range([3,4,2][k]):
        a=TAU*i/3+k; d=.42*(i>0); t=R.uniform(1.5,2.3)*(1.25 if i==0 else .72); m=len(h.v); rock(h,(d*math.cos(a),d*math.sin(a),t*.40),(R.uniform(.34,.50),R.uniform(.32,.46),t*.62),R.choice(['stone','slate','slate']),20,.38)
    h.done()
for k in range(2):
    h=House('c_snow_%d'%k)
    for i in range([3,2][k]):
        a=TAU*i/3+k; d=.44*(i>0); t=R.uniform(1.5,2.2)*(1.25 if i==0 else .7); rock(h,(d*math.cos(a),d*math.sin(a),t*.40),(R.uniform(.36,.52),R.uniform(.34,.48),t*.60),R.choice(['stone','slate']),20,.42,True)
    h.done()
h=House('c_stairs')   # one cell long, climbs towards +Y (Godot -Z), low end at y -1
n=9; S=2.0/n
for i in range(n):
    z=RISE*(i+1)/n; y=-1+S*(i+.5); u=-.70
    while u<.68: w=min(R.uniform(.45,.85),.70-u); h.block((u+w/2,y,z-.36),(w*.99,S*1.12,.36),'stone',R.uniform(-.008,.008),R.uniform(.90,1.04)); u+=w
for s in(-1,1):
    for i in range(5):
        y=-1+.4*(i+.5); z=RISE*(i+.9)/5; h.block((s*.84,y,-.2),(.26,.42,z+.38),'stone',R.uniform(-.02,.02),R.uniform(.80,.95)); h.block((s*.84,y,z+.17),(.32,.43,.09),'stone',R.uniform(-.02,.02),1.08)
    h.block((s*.84,-1.0,-.2),(.34,.34,.92),'stone',0,.96); h.block((s*.84,-1.0,.72),(.40,.40,.09),'sand',0,1.08); h.block((s*.84,1.0,RISE-.4),(.34,.34,1.02),'stone',0,.98); h.block((s*.84,1.0,RISE+.62),(.40,.40,.09),'sand',0,1.08)
[h.dab((s*R.uniform(.92,1.02),R.uniform(-1,1),R.uniform(.1,.6)),(s,-.2,.5),.09,.06,'leaf',R.uniform(.7,1),None,None,6,.25) for s in(-1,1) for _ in range(9)]; h.done()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/cliffs.glb'),export_materials='NONE')
