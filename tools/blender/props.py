"""Things that stand around houses and roads, painted from the G010 props sheet.
usage (repo root): python tools/blender/props.py
Writes assets/models/props.glb (one mesh per thing, no material) and assets/models/props.png (the shared atlas)."""
import bpy, math, random, cv2, numpy as np, os
from mathutils import Vector, Matrix
IMG=cv2.imread('assets/incoming/G010-props.jpg'); IH,IW=IMG.shape[:2]
f=IMG.astype(np.float32); hi,lo=f.max(2),f.min(2); sat=(hi-lo)/np.maximum(hi,1)
alpha=((sat>.30)|(hi<110)).astype(np.uint8); alpha=cv2.morphologyEx(alpha,cv2.MORPH_CLOSE,np.ones((3,3)))
core=cv2.erode(alpha,np.ones((3,3)))>0
_,lab=cv2.distanceTransformWithLabels((~core).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
pal=np.zeros((lab.max()+1,3),np.uint8); pal[lab[core]]=IMG[core]; RGB=pal[lab]
WHEEL,FLOWERS=(1697,532,1782,634),dict(red=(1528,780,1594,838),yellow=(1586,722,1668,788),gold=(1652,774,1724,826),white=(1596,824,1652,866),pink=(1326,748,1384,802),rose=(1434,716,1512,784))
card=np.zeros_like(alpha)          # only flowers and the wheel are cut out, everything else is used solid
for x0,y0,x1,y1 in [WHEEL,*FLOWERS.values()]: card[y0:y1,x0:x1]=1
for x0,y0,x1,y1 in FLOWERS.values():     # one bunch each, nothing of its neighbours
    n,l,st,_=cv2.connectedComponentsWithStats(cv2.morphologyEx(alpha[y0:y1,x0:x1],cv2.MORPH_OPEN,np.ones((3,3)))); alpha[y0:y1,x0:x1]=l==1+st[1:,4].argmax(); alpha[y0:y1,[x0,x1-1]]=0; alpha[y0,x0:x1]=0
RGB[card==0]=IMG[card==0]; alpha[card==0]=1
cv2.imwrite('assets/models/props.png',np.dstack([RGB,cv2.GaussianBlur(alpha*255,(3,3),0)]))
bpy.ops.wm.read_factory_settings(use_empty=True); R=random.Random(5)
WOOD,DARK,IRON,END=(1210,640,1232,668),(1393,132,1401,300),(1857,700,1863,780),(172,768,238,794)
STAVES,LID=(1030,828,1068,884),(1026,803,1070,818)
class Prop:
    def __init__(s,name): s.name=name; s.v,s.f,s.uv,s.n=[],[],[],[]
    def face(s,pts,uvs,norms=None):
        pts=[Vector(p) for p in pts]; n=(pts[1]-pts[0]).cross(pts[2]-pts[0]); b=len(s.v); s.v+=[tuple(p) for p in pts]; s.f.append(tuple(range(b,b+len(pts)))); s.uv+=list(uvs); s.n+=[tuple(Vector(q).normalized()) for q in (norms or [n]*len(pts))]
    def quad(s,pts,uv):
        """pts: bottom left, bottom right, top right, top left seen from outside; uv: rectangle, or the four painted corners in that order"""
        if len(uv)==4 and not hasattr(uv[0],'__len__'): x0,y0,x1,y1=uv; uv=[(x0,y1),(x1,y1),(x1,y0),(x0,y0)]
        s.face(pts,uv)
    def box(s,c,d,uv,top=None,turn=0,front=None):
        c=Vector(c); x,y,z=[k/2 for k in d]; m=Matrix.Rotation(turn,3,'Z'); q=lambda a,b,e:c+m@Vector((a*x,b*y,e*z))
        for a,b in(((-1,-1),(1,-1)),((1,-1),(1,1)),((1,1),(-1,1)),((-1,1),(-1,-1))): s.quad([q(*a,-1),q(*b,-1),q(*b,1),q(*a,1)],front if front and a==(-1,-1) else uv)
        s.quad([q(-1,-1,1),q(1,-1,1),q(1,1,1),q(-1,1,1)],top or uv); s.quad([q(-1,1,-1),q(1,1,-1),q(1,-1,-1),q(-1,-1,-1)],uv)
    def lathe(s,at,rings,uv,n=12,cap=None,m=None,repeat=2):
        """rings: (height, radius) from the bottom; the painting goes round, mirrored so that it has no seam"""
        at=Vector(at); m=m or Matrix.Identity(3); x0,y0,x1,y1=uv; h0,h1=rings[0][0],rings[-1][0]; d=[Vector((math.cos(2*math.pi*k/n),math.sin(2*math.pi*k/n),0)) for k in range(n+1)]
        u=lambda k:x0+(x1-x0)*abs((k*repeat*2/n)%2-1); t=lambda h:y1-(y1-y0)*(h-h0)/max(h1-h0,1e-6)
        for (a,ra),(b,rb) in zip(rings,rings[1:]):
            for k in range(n): sl=Vector((0,0,(ra-rb)/max(abs(b-a),.01)*.7)); s.face([at+m@(d[k]*ra+Vector((0,0,a))),at+m@(d[k+1]*ra+Vector((0,0,a))),at+m@(d[k+1]*rb+Vector((0,0,b))),at+m@(d[k]*rb+Vector((0,0,b)))],[(u(k),t(a)),(u(k+1),t(a)),(u(k+1),t(b)),(u(k),t(b))],[m@(d[k]+sl),m@(d[k+1]+sl),m@(d[k+1]+sl),m@(d[k]+sl)])
        if cap:
            cx,cy,w,h=(cap[0]+cap[2])/2,(cap[1]+cap[3])/2,(cap[2]-cap[0])/2,(cap[3]-cap[1])/2
            for (z,r),sg in((rings[-1],1),(rings[0],-1)): s.face([at+m@(d[k*sg]*r+Vector((0,0,z))) for k in range(n)],[(cx+w*d[k*sg].x,cy-h*d[k*sg].y) for k in range(n)])
    def pole(s,a,b,r,uv=WOOD,n=6,cap=END,r1=None):
        a,b=Vector(a),Vector(b); z=(b-a).normalized(); x=(Vector((0,1,0)) if abs(z.y)<.9 else Vector((1,0,0))).cross(z).normalized(); s.lathe(a,[(0,r),((b-a).length,r if r1 is None else r1)],uv,n,cap,Matrix((x,z.cross(x),z)).transposed(),1)
    def flowers(s,at,kind,w,n=3):
        x0,y0,x1,y1=FLOWERS[kind]; h=w*(y1-y0)/(x1-x0); at=Vector(at)
        for k in range(n): a=math.pi*k/n+.3; d=Vector((math.cos(a),math.sin(a),0))*w/2; s.face([at-d,at+d,at+d+Vector((0,0,h)),at-d+Vector((0,0,h))],[(x0,y1),(x1,y1),(x1,y0),(x0,y0)],[(0,0,1)]*2+[(d.x,d.y,1)]*2)
    def barrel(s,at,h=.42,r=.155,lying=None):
        m=Matrix.Rotation(lying,3,'Z')@Matrix.Rotation(math.pi/2,3,'X') if lying is not None else None; s.lathe(at,[(h*t,r*k) for t,k in((0,.8),(.2,.94),(.5,1),(.8,.94),(1,.8))],STAVES,12,LID,m,2)
    def crate(s,at,d=.36,turn=0):
        face=[(1129,658),(1168,677),(1168,638),(1129,621)]; brace=[(1169,678),(1201,663),(1201,628),(1169,640)]; at=Vector(at)+Vector((0,0,d/2)); m=Matrix.Rotation(turn,3,'Z'); q=lambda a,b,e:at+m@Vector((a,b,e))*d/2
        for (a,b),uv in((((-1,-1),(1,-1)),face),(((1,-1),(1,1)),brace),(((1,1),(-1,1)),face),(((-1,1),(-1,-1)),brace)): s.quad([q(*a,-1),q(*b,-1),q(*b,1),q(*a,1)],uv)
        s.quad([q(-1,-1,1),q(1,-1,1),q(1,1,1),q(-1,1,1)],[(1610,510),(1638,523),(1670,512),(1643,500)])
    def sack(s,at,h=.32,r=.13,lean=0):
        s.lathe(at,[(0,r*.8),(h*.12,r),(h*.42,r*.98),(h*.7,r*.6),(h*.8,r*.32),(h*.9,r*.42),(h,r*.5)],(1252,634,1276,682),10,(1254,632,1264,638),Matrix.Rotation(lean,3,'X'),2)
    def done(s):
        me=bpy.data.meshes.new(s.name); me.from_pydata(s.v,[],s.f); l=me.uv_layers.new(name='UVMap')
        for i,(x,y) in enumerate(s.uv): l.data[i].uv=(x/IW,1-y/IH)
        me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.normals_split_custom_set(s.n); bpy.context.scene.collection.objects.link(bpy.data.objects.new(s.name,me)); print(s.name,'triangles',sum(len(f)-2 for f in s.f))
p=Prop('barrels'); p.barrel((-.2,.02,0)); p.barrel((.16,-.06,0),.40,.15); p.done()
p=Prop('barrel'); p.barrel((0,0,0)); p.sack((.27,-.05,0)); p.done()
p=Prop('crates'); p.crate((-.2,0,0),.36,.15); p.crate((.2,.03,0),.34,-.2); p.crate((-.05,.02,.36),.28,.5); p.done()
p=Prop('crate'); p.crate((-.1,0,0),.34,.2); p.barrel((.24,.02,0),.36,.13); p.done()
p=Prop('sacks'); p.sack((-.17,0,0)); p.sack((.1,.05,0),.34); p.sack((.0,-.2,0),.26,.12,-.12); p.done()
p=Prop('logs')      # a stack of felled trunks
for row,n in enumerate((4,3,2)):
    for k in range(n): x=(k-(n-1)/2)*.2; z=.1+row*.17; p.pole((x,-.5+R.uniform(-.05,.05),z),(x,.5+R.uniform(-.05,.05),z),.1,DARK,8)
p.done()
p=Prop('firewood')  # split wood between two stakes
for row in range(4):
    for k in range(6): p.pole(((k-2.5)*.115+R.uniform(-.01,.01),-.17+R.uniform(-.02,.02),.06+row*.105),((k-2.5)*.115,.17,.06+row*.105),.056,WOOD,5)
for x in(-.37,.37): p.box((x,0,.27),(.05,.05,.54),DARK)
p.done()
STONE=(690,994,716,1008); p=Prop('blocks')   # cut stone, ready to be carried off
for x,y,z,t in((-.25,.02,.11,.05),(.2,0,.11,-.04),(-.02,.03,.33,.1),(.05,-.36,.11,.5)): p.box((x,y,z),(.42,.3,.21),(646,1031,676,1046),(664,990,694,1000),t)
p.done()
def pot(p,at,s,kind): p.lathe(at,[(0,s*.32),(s*.55,s*.45),(s*.6,s*.5),(s*.75,s*.5)],(1412,846,1438,882),10,(1414,850,1432,856),None,1); p.flowers(Vector(at)+Vector((0,0,s*.66)),kind,s*1.5)
p=Prop('pots'); pot(p,(-.2,0,0),.27,'red'); pot(p,(.12,.06,0),.24,'pink'); pot(p,(.02,-.2,0),.2,'white'); p.done()
p=Prop('planter'); p.lathe((0,0,0),[(0,.15),(.1,.18),(.22,.18),(.30,.165)],(1668,828,1702,866),12,(1026,803,1070,818),None,2); p.flowers((0,0,.24),'gold',.52); p.done()
p=Prop('urn'); p.box((0,0,.03),(.3,.3,.06),(1356,849,1374,855)); p.lathe((0,0,.06),[(0,.12),(.06,.07),(.13,.07),(.17,.16),(.24,.19),(.40,.17),(.44,.21),(.47,.2)],(1352,806,1370,836),12,(1356,806,1370,812),None,2); p.flowers((0,0,.44),'rose',.6,4); p.done()
# well with a tiled roof
p=Prop('well'); p.lathe((0,0,0),[(0,.42),(.36,.42)],(1410,276,1470,312),16,None,None,2); p.lathe((0,0,.36),[(0,.46),(.08,.46)],(1430,262,1475,276),16,None,None,2); n=16
for k in range(n):
    d=lambda j:Vector((math.cos(2*math.pi*j/n),math.sin(2*math.pi*j/n),0)); a,b=d(k),d(k+1); up=Vector((0,0,.44)); p.quad([a*.46+up,b*.46+up,b*.32+up,a*.32+up],(1440,262,1456,268)); p.quad([b*.32+Vector((0,0,.1)),a*.32+Vector((0,0,.1)),a*.32+up,b*.32+up],(1424,240,1440,254))
p.face([d(k)*.33+Vector((0,0,.2)) for k in range(n)],[(1452+6*d(k).x,248+3*d(k).y) for k in range(n)],[(0,0,1)]*n)
for x in(-.47,.47): p.box((x,0,.58),(.08,.08,1.16),DARK); p.quad([(x*1.09,-.4,.98),(x*1.09,.4,.98),(x*1.09,.02,1.3),(x*1.09,-.02,1.3)][::1 if x>0 else -1],(1210,640,1218,668))
p.pole((-.56,0,.78),(.6,0,.78),.045,(1412,190,1430,206)); p.pole((.6,0,.78),(.6,0,.62),.016,IRON); p.pole((.6,0,.62),(.72,0,.62),.018,WOOD); p.pole((0,0,.78),(0,0,.56),.008,WOOD,4); p.lathe((0,0,.42),[(0,.06),(.14,.075)],(1452,222,1466,244),8,(1446,214,1464,222))
for s in(-1,1):
    e,t=Vector((0,s*.5,.90)),Vector((0,0,1.34)); a,b=Vector((-.62,0,0)),Vector((.62,0,0)); q=[a+e,b+e,b+t,a+t] if s<0 else [b+e,a+e,a+t,b+t]; roof=[(1422,186),(1548,148),(1514,78),(1394,116)]
    p.quad(q,roof); dn=Vector((0,0,-.05)); p.quad([q[3]+dn,q[2]+dn,q[1]+dn,q[0]+dn],DARK); p.quad([q[0]+dn,q[1]+dn,q[1],q[0]],(1210,640,1232,646))
    for i,j in((1,2),(3,0)): p.quad([q[i]+dn,q[j]+dn,q[j],q[i]],(1210,640,1232,646))
p.box((0,0,1.35),(1.26,.07,.05),(1430,130,1470,140)); p.done()
# hand cart
p=Prop('cart'); PL=[(1688,564),(1765,528),(1765,498),(1688,535)]; FR=[(1605,556),(1650,574),(1650,548),(1590,524)]
for s in(-1,1): q=[(-.42*-s*-1,s*.27,.3),(.42*-s*-1,s*.27,.3),(.46*-s*-1,s*.31,.56),(-.46*-s*-1,s*.31,.56)]; p.quad(q[::-1] if s>0 else q[::-1],PL); p.quad(q,PL)
for s in(-1,1): q=[(s*.42,-.27*s,.3),(s*.42,.27*s,.3),(s*.46,.31*s,.56),(s*.46,-.31*s,.56)]; p.quad(q,FR); p.quad(q[::-1],FR)
p.box((0,0,.29),(.84,.54,.03),WOOD)
for s in(-1,1):
    x0,y0,x1,y1=WHEEL
    for k in(0,.03): y=s*(.33+k); q=[(-.27+.08,y,0),(.27+.08,y,0),(.27+.08,y,.54),(-.27+.08,y,.54)]; p.face(q,[(x0,y1),(x1,y1),(x1,y0),(x0,y0)],[(0,s,.3)]*4)
    p.pole((-.42,s*.2,.28),(-.95,s*.18,.16),.022); p.box((-.36,s*.2,.14),(.04,.04,.28),DARK)
p.pole((.08,-.36,.27),(.08,.36,.27),.025,DARK); p.crate((-.2,.05,.31),.25,.2); p.sack((.12,-.08,.31),.27,.12); p.barrel((.28,.1,.31),.3,.11); p.done()
# street lamp: an oak post with an iron arm and a lantern, and its glass as a mesh of its own
p=Prop('lamp'); p.box((0,0,.06),(.17,.17,.12),(1430,284,1452,300)); p.box((0,0,.82),(.075,.075,1.6),DARK); p.box((.12,0,1.56),(.3,.035,.035),IRON); p.pole((0,0,1.34),(.17,0,1.55),.012,IRON,4)
g=Vector((.23,0,1.36)); p.pole(g+Vector((0,0,.13)),g+Vector((0,0,.19)),.008,IRON,4); p.lathe(g+Vector((0,0,.09)),[(0,.085),(.05,.02)],(1806,672,1826,684),4); p.box(g+Vector((0,0,-.1)),(.1,.1,.02),IRON)
for x in(-1,1):
    for y in(-1,1): p.pole(g+Vector((x*.045,y*.045,-.09)),g+Vector((x*.06,y*.06,.09)),.007,IRON,4)
p.done(); p=Prop('lamp_glass'); p.lathe(g,[(-.09,.05),(.09,.07)],(1812,694,1820,706),4,(1812,694,1820,706)); p.done()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/props.glb'),export_materials='NONE')
