"""Trees, bushes, rocks and flowers for the 3D view, painted from the G010 nature sheet.
usage (repo root): python tools/blender/nature.py
Writes assets/models/nature.glb (one mesh per plant, no material) and assets/models/nature.png (the shared atlas)."""
import bpy, math, random, cv2, numpy as np, os
from mathutils import Vector, noise
IMG=cv2.imread('assets/incoming/G010-nature.jpg'); IH,IW=IMG.shape[:2]
# atlas: background and grey shadows become transparent, colours spread outwards so edges stay clean
f=IMG.astype(np.float32); hi,lo=f.max(2),f.min(2); sat=(hi-lo)/np.maximum(hi,1)
alpha=((sat>.30)|(hi<70)).astype(np.uint8); alpha=cv2.morphologyEx(alpha,cv2.MORPH_CLOSE,np.ones((3,3)))
core=cv2.erode(alpha,np.ones((3,3)))>0
_,lab=cv2.distanceTransformWithLabels((~core).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
pal=np.zeros((lab.max()+1,3),np.uint8); pal[lab[core]]=IMG[core]; RGB=pal[lab]
for x0,y0,x1,y1 in((1325,930,1455,1045),(322,430,345,545),(762,470,778,540),(1602,488,1622,560)):   # rock and bark are used solid
    alpha[y0:y1,x0:x1]=1; RGB[y0:y1,x0:x1]=IMG[y0:y1,x0:x1]
A=cv2.GaussianBlur(alpha*255,(3,3),0)
cv2.imwrite('assets/models/nature.png',np.dstack([RGB,A]))
bpy.ops.wm.read_factory_settings(use_empty=True)
class Plant:
    def __init__(s,name): s.name,s.v,s.f,s.uv,s.n=name,[],[],[],[]
    def face(s,pts,uvs,norms):
        b=len(s.v); s.v+=[tuple(p) for p in pts]; s.f.append(tuple(range(b,b+len(pts)))); s.uv+=uvs; s.n+=[tuple(Vector(n).normalized()) for n in norms]
    def done(s):
        me=bpy.data.meshes.new(s.name); me.from_pydata(s.v,[],s.f); l=me.uv_layers.new(name='UVMap')
        for i,(x,y) in enumerate(s.uv): l.data[i].uv=(x/IW,1-y/IH)
        me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.normals_split_custom_set(s.n)
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(s.name,me)); print(s.name,sum(len(f)-2 for f in s.f))
def ico(sub):
    import bmesh
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=1); r=([v.co.copy() for v in bm.verts],[[v.index for v in f.verts] for f in bm.faces]); bm.free(); return r
def trunk(p,h,r0,r1,uv,n=6):
    x0,y0,x1,y1=uv
    for k in range(n):
        a,b=2*math.pi*k/n,2*math.pi*(k+1)/n; d=lambda t:Vector((math.cos(t),math.sin(t),0)); u=lambda j:x0+(x1-x0)*abs((j%n)*2/n-1)
        q=[d(a)*r0,d(b)*r0,d(b)*r1+Vector((0,0,h)),d(a)*r1+Vector((0,0,h))]; p.face(q,[(u(k),y1),(u(k+1),y1),(u(k+1),y0),(u(k),y0)],[d(a),d(b),d(b),d(a)])
def crown(p,c,r,box,cards,card,size,rnd,sub=1,squash=.85):
    """lumpy solid core painted with a whole crown, plus leaf cards that break up the outline"""
    c=Vector(c); x0,y0,x1,y1=box; vs,fs=ico(sub)
    def uv(d): return((x0+x1)/2+d.x*(x1-x0)*.42,(y0+y1)/2-d.z*(y1-y0)*.42)
    off=Vector((rnd.random()*9,rnd.random()*9,0)); pos=[c+Vector((d.x,d.y,d.z*squash))*r*(.86+.22*noise.noise(d*1.7+off)) for d in vs]
    for f in fs: p.face([pos[i] for i in f],[uv(vs[i]) for i in f],[vs[i] for i in f])
    for k in range(cards):
        z=1-1.7*(k+.5)/cards; a=k*2.39996+rnd.random()*.5; d=Vector((math.sqrt(max(0,1-z*z))*math.cos(a),math.sqrt(max(0,1-z*z))*math.sin(a),z))
        o=c+Vector((d.x,d.y,d.z*squash))*r*.93; side=d.cross(Vector((0,0,1))); side=side.normalized() if side.length>.1 else Vector((1,0,0)); up=side.cross(d).normalized()
        up=(up+d*rnd.uniform(-.2,.7)).normalized(); s=size*r*rnd.uniform(.85,1.2); cx0,cy0,cx1,cy1=card
        if rnd.random()<.5: cx0,cx1=cx1,cx0
        q=[o-side*s-up*s*.8,o+side*s-up*s*.8,o+side*s+up*s*.8,o-side*s+up*s*.8]
        p.face(q,[(cx0,cy1),(cx1,cy1),(cx1,cy0),(cx0,cy0)],[(x-c)+Vector((0,0,r*.25)) for x in q])
OAK,MAPLE,BUSH=(150,110,520,420),(660,185,890,440),(146,658,386,842)
rnd=random.Random(4)
p=Plant('oak'); trunk(p,1.7,.2,.13,(322,430,345,545))
for c,r,k in(((0,0,2.75),1.0,15),((.75,.15,2.2),.72,11),((-.7,.3,2.25),.74,11),((.05,-.75,2.2),.72,11),((-.1,.75,2.45),.6,7)): crown(p,c,r,OAK,k,BUSH,.52,rnd)
p.done()
p=Plant('maple'); trunk(p,1.4,.13,.08,(762,470,778,540))
for c,r,k in(((0,0,1.95),.86,14),((.12,.05,2.75),.68,12),((-.45,-.2,2.2),.5,7)): crown(p,c,r,MAPLE,k,BUSH,.52,rnd)
p.done()
p=Plant('spruce'); trunk(p,.9,.13,.08,(1602,488,1622,560)); T=8
for i in range(T):
    t=i/(T-1); z=.62+3.0*t; R=1.12*(1-t)**.85+.13; h=.95-.35*t; n=18; turn=i*.7
    top=Vector((0,0,z+h)); ring=[]
    for k in range(n):
        a=2*math.pi*k/n+turn; r=R*((1.0 if k%2==0 else .70)+rnd.uniform(-.06,.06)); ring.append(Vector((r*math.cos(a),r*math.sin(a),z-(.10 if k%2==0 else -.10)*R)))
    row=lambda zz:515-(zz-.5)/4.05*365
    half=lambda zz:max(8,112*(1-(zz-.5)/4.2))
    for k in range(n):
        a,b=ring[k],ring[(k+1)%n]; q=[a,b,top]; uv=[(1612+(v.x*.9+v.y*.35)/1.2*half(z)*.8,min(512,row(v.z)+ (14 if v is not top else -10))) for v in q]
        ns=[Vector((v.x,v.y,.55*R)) for v in(a,b)]+[Vector((a.x+b.x,a.y+b.y,1.2*R))]; p.face(q,uv,ns)
p.done()
p=Plant('bush'); crown(p,(0,0,.32),.42,BUSH,12,BUSH,.7,rnd,squash=.8); p.done()
p=Plant('rosebush'); crown(p,(0,0,.3),.36,(800,715,945,840),10,(782,700,962,848),.75,rnd,squash=.8); p.done()
for name,s in(('rock_big',(.78,.62,.85)),('rock_small',(.42,.36,.3))):
    p=Plant(name); vs,fs=ico(2); o=Vector((len(name)*3.1,1.7,0)); m=[]
    for d in vs:
        q=Vector((round(d.x*2.2)/2.2,round(d.y*2.2)/2.2,round(d.z*2.2)/2.2)).lerp(d,.55)*(.9+.35*noise.noise(d*1.3+o)); m.append(Vector((q.x*s[0],q.y*s[1],max(-.05,q.z*s[2]+s[2]*.25))))
    for f in fs:
        q=[m[i] for i in f]; n=(q[1]-q[0]).cross(q[2]-q[0])
        if n.length<1e-6 or max(v.z for v in q)<0: continue
        p.face(q,[(1390+(v.x*.8+v.y*.6)/s[0]*55,1035-min(1,max(0,v.z/(s[2]*1.3)))*98) for v in q],[n]*3)
    p.done()
for name,box,w,h in(('grass',(690,936,848,1048),.62,.42),('wheat',(888,908,1045,1046),.62,.62),('pink',(100,932,258,1050),.55,.42),('yellow',(303,932,455,1050),.55,.42),('purple',(503,922,648,1048),.52,.46)):
    p=Plant(name)
    for k in range(3):
        a=math.pi*k/3+.3; d=Vector((math.cos(a),math.sin(a),0))*w/2; u=Vector((0,0,h)); p.face([-d,d,d+u,u-d],[(box[0],box[3]),(box[2],box[3]),(box[2],box[1]),(box[0],box[1])],[(0,0,1)]*4)
    p.done()
# things for the shared yards: a ring of stones with logs, a log to sit on, a tripod
BARK,STONE=(322,430,345,545),(1335,940,1445,1035)
def pole(p,a,b,r0,r1,uv=BARK,n=6,cap=(330,470,340,480)):
    a,b=Vector(a),Vector(b); d=(b-a).normalized(); s=d.cross(Vector((0,0,1)) if abs(d.z)<.9 else Vector((1,0,0))).normalized(); u=s.cross(d); x0,y0,x1,y1=uv
    q=lambda k:s*math.cos(2*math.pi*k/n)+u*math.sin(2*math.pi*k/n)
    for k in range(n): m=lambda j:x0+(x1-x0)*abs((j%n)*2/n-1); p.face([a+q(k)*r0,a+q(k+1)*r0,b+q(k+1)*r1,b+q(k)*r1],[(m(k),y1),(m(k+1),y1),(m(k+1),y0),(m(k),y0)],[q(k),q(k+1),q(k+1),q(k)])
    for c,r,e in((a,r0,-d),(b,r1,d)): p.face([c+q(k)*r for k in range(n)],[(cap[0]+(cap[2]-cap[0])*(k%2),cap[1]) for k in range(n)],[e]*n)
p=Plant('campfire'); vs,fs=ico(1)
for k in range(11):
    a=2*math.pi*k/11; c=Vector((.36*math.cos(a),.36*math.sin(a),.03)); s=Vector((rnd.uniform(.085,.12),rnd.uniform(.075,.1),rnd.uniform(.07,.1))); m=[c+Vector((v.x*s.x,v.y*s.y,v.z*s.z)) for v in vs]
    for f in fs: q=[m[i] for i in f]; w=(q[1]-q[0]).cross(q[2]-q[0]); p.face(q,[(1390+(v-c).x/s.x*45,985-(v-c).z/s.z*40) for v in q],[w]*3)
for k in range(5): a=2*math.pi*k/5+.3; pole(p,(.25*math.cos(a),.25*math.sin(a),.03),(-.03*math.cos(a+.5),-.03*math.sin(a+.5),.26),.045,.035)
p.done()
p=Plant('bench'); pole(p,(-.34,0,.13),(.34,.02,.13),.14,.125,n=9); p.done()
p=Plant('tripod')
for k in range(3): a=2*math.pi*k/3+.5; pole(p,(.42*math.cos(a),.42*math.sin(a),0),(-.04*math.cos(a),-.04*math.sin(a),.98),.022,.016,n=5)
p.done()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/nature.glb'),export_materials='NONE')
