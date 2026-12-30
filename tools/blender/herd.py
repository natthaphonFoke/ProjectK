"""The cow and the sheep: one smooth skin each, grown from balls, so nothing on them is hard or angular.
usage (repo root): python tools/blender/herd.py
Writes assets/models/herd.glb. These take the place of p_cow and p_sheep of painted.py (Look.mesh). Same UV maps as there."""
import bpy, math, random, os, sys
from mathutils import Vector, noise
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import dabs; from dabs import Shape, LEG, HEAD, ball_of
COLORS=['tint','bark','birch','rose','gold','white','dark','wood','beak','comb','sail','red','stem','snow','face','brown']
R=dabs.start(12); Shape.colors=COLORS; Shape.soft=True; ICO3=ball_of(3)
def grow(balls,fine,melt,most):
    """melts balls (centre, radii) into one skin; returns corners, their normals and triangles"""
    v,f=[],[]
    for c,r in balls:
        b=len(v); r=r if hasattr(r,'__len__') else(r,r,r); v+=[(c[0]+d.x*r[0],c[1]+d.y*r[1],c[2]+d.z*r[2]) for d in ICO3[0]]; f+=[[b+i for i in q] for q in ICO3[1]]
    me=bpy.data.meshes.new('skin'); me.from_pydata(v,[],f); o=bpy.data.objects.new('skin',me); bpy.context.scene.collection.objects.link(o)
    m=o.modifiers.new('a','REMESH'); m.mode='VOXEL'; m.voxel_size=fine
    m=o.modifiers.new('b','SMOOTH'); m.factor=.5; m.iterations=melt
    m=o.modifiers.new('c','DECIMATE'); m.ratio=1; o.update_tag(); bpy.context.view_layer.update()
    g=bpy.context.evaluated_depsgraph_get(); m.ratio=min(1,most/max(1,sum(len(p.vertices)-2 for p in o.evaluated_get(g).data.polygons))); bpy.context.view_layer.update()
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data; out=([x.co.copy() for x in e.vertices],[x.normal.copy() for x in e.vertices],[list(p.vertices) for p in e.polygons]); bpy.data.objects.remove(o); return out
def rod(pts,radii,step=.35):
    """balls along a bent line"""
    out=[]
    for (p,r),(q,s) in zip(zip(pts,radii),list(zip(pts,radii))[1:]):
        p,q=Vector(p),Vector(q); n=max(1,int((q-p).length/(min(r,s)*step)))
        out+=[(tuple(p.lerp(q,k/n)),r+(s-r)*k/n) for k in range(n)]
    return out+[(tuple(pts[-1]),radii[-1])]
def skin(t,made,color,light,part=lambda p:0):
    v,n,f=made
    for q in f:
        mid=sum((v[i] for i in q),Vector())/len(q); t.face([v[i] for i in q],color(mid),[light(v[i],n[i]) for i in q],[n[i] for i in q],0,part(mid))
def lit(low,high):
    # light from above, a little darker under the belly and at the feet
    return lambda p,n: max(.05,min(1,.60+.34*n.z+.14*((p.z-low)/(high-low)-.5)))
def eyes(t,x,y,z,r):
    for s in(-1,1): t.solid((s*x,y,z),(r*.8,r*.8,r*1.15),'dark'); t.solid((s*(x+r*.25),y-r*.62,z+r*.45),(r*.32,r*.3,r*.34),'white')
def on_leg(xs,ys,wide,hip): return lambda p: LEG if p.z<hip and any(abs(p.x-x)<wide and abs(p.y-y)<wide for x in xs for y in ys) else 0

# the cow: a round barrel on short legs, a big gentle head
t=Shape('p_cow'); t.hip=.36; t.neck=((0,-.34,.62),.26); X,Y=(-.15,.15),(-.25,.27)
balls=[((0,.12,.56),(.255,.33,.235)),((0,-.14,.57),(.235,.27,.225)),((0,.30,.60),(.215,.19,.195)),((0,-.30,.64),(.165,.19,.185))]
for x in X:
    for y in Y: balls+=rod([(x,y,.42),(x*1.02,y,.22),(x,y,.075)],[.105,.074,.066])
skin(t,grow(balls,.022,7,1500),lambda p:'snow' if noise.noise(Vector((p.x*3.1+4.2,p.y*3.4+1.3,p.z*3.0)))>.10 and p.z>.30 else 'brown',lit(.05,.8),on_leg(X,Y,.115,.34))
t.part=LEG
for x in X:
    for y in Y: t.limb([(x,y-.004,.075),(x,y-.008,.03),(x,y-.010,0)],[.066,.074,.070],'dark',12,.9)
t.part=HEAD
skin(t,grow(rod([(0,-.32,.64),(0,-.47,.73)],[.15,.135])+[((0,-.55,.77),(.150,.150,.150)),((0,-.62,.72),(.125,.13,.115))],.020,6,620),lambda p:'snow' if abs(p.x)<.036+.03*max(0,(.80-p.z)*4) and p.y<-.52 and p.z>.66 else 'brown',lit(.55,.95))
skin(t,grow([((0,-.725,.675),(.118,.088,.085)),((0,-.69,.68),(.115,.09,.085))],.020,4,240),lambda p:'white',lit(.58,.80))
for x in(-1,1):
    t.solid((x*.045,-.806,.692),(.016,.009,.012),'face'); t.limb([(x*.10,-.52,.865),(x*.155,-.525,.915),(x*.150,-.535,.985)],[.034,.026,.007],'beak',10,.95)
    ear=grow(rod([(x*.12,-.50,.82),(x*.20,-.50,.815),(x*.255,-.50,.775)],[.034,.050,.028]),.016,3,150); skin(t,ear,lambda p:'brown',lit(.7,.86)); t.dab((x*.205,-.551,.80),(x*.15,-1,.1),.034,.022,'rose',.95,None,x*.3,10)
eyes(t,.118,-.665,.785,.021)
for k in range(9): a=k*2.4; t.dab((.045*math.cos(a),-.545+.03*math.sin(a),.915),(.5*math.cos(a),-.6,1),.030,.052,'snow',R.uniform(.88,1),(0,-.3,1),a*.2,8)
t.part=0
t.solid((0,.20,.335),(.085,.095,.060),'rose',lambda d:.80); t.limb([(0,.475,.68),(0,.535,.60),(.012,.55,.44)],[.026,.018,.016],'brown',8,.85); t.solid((.014,.552,.40),(.034,.034,.062),'dark')
t.done()

# the sheep: a cloud of wool, a dark face and little legs
t=Shape('p_sheep'); t.hip=.26; t.neck=((0,-.22,.46),.20); X,Y=(-.105,.105),(-.15,.17)
t.part=LEG
for x in X:
    for y in Y: t.limb([(x,y,.28),(x,y,.12),(x,y-.004,.045)],[.050,.040,.036],'face',10,.85); t.limb([(x,y-.004,.05),(x,y-.010,0)],[.039,.044],'dark',10,.9)
t.part=0
wool=[((0,.03,.41),(.20,.27,.185))]
for k in range(34):
    z=1-1.72*(k+.5)/34; a=k*2.39996; q=math.sqrt(1-z*z); d=Vector((q*math.cos(a),q*math.sin(a),z)); wool.append((tuple(Vector((0,.03,.41))+Vector((d.x*.185,d.y*.255,d.z*.170))),R.uniform(.068,.088)))
skin(t,grow(wool,.018,2,1150),lambda p:'snow',lit(.2,.62))
t.solid((0,.325,.44),(.045,.05,.055),'snow',lambda d:.8)
t.part=HEAD
skin(t,grow(rod([(0,-.22,.46),(0,-.32,.52)],[.085,.080])+[((0,-.37,.535),(.088,.095,.095)),((0,-.425,.505),(.066,.075,.062))],.014,4,420),lambda p:'face',lit(.42,.66))
skin(t,grow([((x*.05,-.335+.02*abs(x),.622),.056) for x in(-1,0,1)]+[((0,-.295,.625),.066),((0,-.375,.632),.045)],.014,2,260),lambda p:'snow',lit(.52,.70))
for x in(-1,1): skin(t,grow(rod([(x*.075,-.335,.565),(x*.125,-.335,.553),(x*.160,-.335,.525)],[.022,.032,.018]),.010,3,110),lambda p:'face',lit(.48,.6)); t.solid((x*.022,-.497,.512),(.008,.006,.006),'dark')
for x in(-1,1): t.solid((x*.060,-.437,.555),(.020,.015,.023),'white'); t.solid((x*.063,-.449,.553),(.011,.009,.015),'dark')
t.part=0; t.done()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/herd.glb'),export_materials='NONE')
