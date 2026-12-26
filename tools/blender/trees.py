"""Trees and bushes for the 3D view. Shapes follow assets/incoming/G011-trees.jpg, leaves are the painted branches of G011-branches.jpg.
usage (repo root): python tools/blender/trees.py
Writes assets/models/trees.glb (one mesh per tree, no material, second UV map x = light, 1 is open sky) and assets/models/trees.png."""
import bpy, bmesh, math, random, os, cv2, numpy as np
from mathutils import Vector, noise
A=cv2.imread('assets/incoming/G011-branches.jpg'); K=A.shape[0]/1932   # boxes below are measured on a 1932 px wide view
B=cv2.imread('assets/incoming/G011-trees.jpg')
CELL,COLS=512,3; W,H=CELL*COLS,CELL*3+256
BOX=dict(oak1=(90,85,595,612),oak2=(700,85,1230,612),oak3=(1315,95,1860,608),birch=(80,700,585,1245),maple=(700,700,1240,1245),apple=(1335,710,1850,1242),spruce=(95,1320,575,1838),spruce_blue=(705,1320,1222,1838),bush=(1322,1422,1858,1832))
RGB=np.zeros((H,W,3),np.uint8); ALPHA=np.zeros((H,W),np.uint8); CARD={}
for i,(name,b) in enumerate(BOX.items()):
    x0,y0,x1,y1=[int(v*K) for v in b]; s=(CELL-16)/max(x1-x0,y1-y0); a=cv2.resize(A[y0:y1,x0:x1],None,fx=s,fy=s,interpolation=cv2.INTER_AREA); h,w=a.shape[:2]
    leaf=(a.min(2)<176).astype(np.uint8)
    solid=cv2.erode(leaf,np.ones((3,3),np.uint8))>0; _,lab=cv2.distanceTransformWithLabels((~solid).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
    pal=np.zeros((lab.max()+1,3),np.uint8); pal[lab[solid]]=a[solid]; X,Y=i%COLS*CELL+(CELL-w)//2,i//COLS*CELL+(CELL-h)//2
    RGB[i//COLS*CELL:(i//COLS+1)*CELL,i%COLS*CELL:(i%COLS+1)*CELL]=np.median(a[solid],0); RGB[Y:Y+h,X:X+w]=pal[lab]; ALPHA[Y:Y+h,X:X+w]=cv2.GaussianBlur(leaf*255,(3,3),0); CARD[name]=(X,Y,X+w,Y+h)
BARK={}
for i,(name,(x0,y0,x1,y1)) in enumerate(dict(oak=(296,480,342,575),birch=(724,400,740,560),spruce=(1056,512,1076,592),apple=(1404,520,1426,590),maple=(1768,500,1782,592)).items()):
    a=cv2.resize(B[y0:y1,x0:x1],(240,248),interpolation=cv2.INTER_CUBIC); X=i*256; Y=CELL*3
    RGB[Y:Y+256,X:X+256]=cv2.copyMakeBorder(a,4,4,8,8,cv2.BORDER_REPLICATE); ALPHA[Y:Y+256,X:X+256]=255; BARK[name]=(X+12,Y+8,X+244,Y+248)
cv2.imwrite('assets/models/trees.png',np.dstack([RGB,ALPHA]))

bpy.ops.wm.read_factory_settings(use_empty=True); R=random.Random(11)
class Tree:
    def __init__(s,name,middle,size):
        """middle, size: ellipsoid around the whole crown; it decides how leaves catch the light"""
        s.name,s.mid,s.size=name,Vector(middle),Vector(size); s.v,s.f,s.uv,s.n,s.light=[],[],[],[],[]
    def face(s,pts,uvs,norms,light):
        b=len(s.v); s.v+=[tuple(p) for p in pts]; s.f.append(tuple(range(b,b+len(pts)))); s.uv+=uvs; s.n+=[tuple(Vector(n).normalized()) for n in norms]; s.light+=light
    def out(s,p): d=Vector(p)-s.mid; return Vector((d.x/s.size.x,d.y/s.size.y,d.z/s.size.z))
    def shade(s,p,deep=0):
        """darker towards the inside and the underside of the crown"""
        d=s.out(p); r=min(1,d.length); return max(.42,min(1.25,.58+.42*r*r+.32*d.z-deep))
    def limb(s,pts,radii,bark,n=7,light=1):
        x0,y0,x1,y1=BARK[bark]; pts=[Vector(p) for p in pts]; rings=[]; run=0
        for i,p in enumerate(pts):
            d=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized(); a=d.cross(Vector((0,1,0)) if abs(d.y)<.9 else Vector((1,0,0))).normalized(); b=a.cross(d); run+=(p-pts[i-1]).length if i else 0
            rings.append((p,[a*math.cos(2*math.pi*k/n)+b*math.sin(2*math.pi*k/n) for k in range(n)],radii[i],run))
        u=lambda k:x0+(x1-x0)*abs((k%n)*2/n-1); t=lambda r:y1-(y1-y0)*min(1,r/max(run,1.2))
        for (p,q,r,a),(p2,q2,r2,a2) in zip(rings,rings[1:]):
            for k in range(n): j=(k+1)%n; s.face([p+q[k]*r,p+q[j]*r,p2+q2[j]*r2,p2+q2[k]*r2],[(u(k),t(a)),(u(k+1),t(a)),(u(k+1),t(a2)),(u(k),t(a2))],[q[k],q[j],q2[j],q2[k]],[light]*4)
    def spray(s,base,along,normal,length,card,fold=.0,flip=False,dark=0,width=1,rows=1):
        """one painted branch from its stem, slightly folded along the middle so it has depth from every side"""
        x0,y0,x1,y1=CARD[card]; along=along.normalized(); side=along.cross(normal).normalized(); normal=side.cross(along); w=length*(x1-x0)/(y1-y0)/2*width; base=Vector(base)
        for a,b,ua,ub in((-1,0,x0,(x0+x1)/2),(0,1,(x0+x1)/2,x1)):
            if flip: ua,ub=x0+x1-ua,x0+x1-ub
            f=lambda k,l:base+along*l*length+side*w*k-normal*fold*w*abs(k); q=[f(a,0),f(b,0),f(b,1),f(a,1)]
            s.face(q,[(ua,y1),(ub,y1),(ub,y0),(ua,y0)],[s.out(p)+Vector((0,0,.35))+normal*.25 for p in q],[s.shade(p,dark) for p in q])
    def clump(s,c,r,cards,count,size,squash=.8,droop=0):
        """a rounded mass of leaves: a dark lumpy inside and sprays that stand off it"""
        c=Vector(c); bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=1,radius=1); vs=[v.co.copy() for v in bm.verts]; fs=[[v.index for v in f.verts] for f in bm.faces]; bm.free()
        x0,y0,x1,y1=CARD[cards[0]]; mx,my=(x0+x1)/2,y0+(y1-y0)*.52; pos=[c+Vector((d.x,d.y,d.z*squash))*r*(.52+.2*noise.noise(d*1.4+c)) for d in vs]
        for f in fs: s.face([pos[i] for i in f],[(mx+vs[i].x*(x1-x0)*.13,my-vs[i].z*(y1-y0)*.13) for i in f],[s.out(pos[i])+vs[i]*.4 for i in f],[s.shade(pos[i],.22) for i in f])
        for k in range(count):
            z=1-1.75*(k+.5)/count; a=k*2.39996+R.random()*.7; q=math.sqrt(max(0,1-z*z)); d=Vector((q*math.cos(a),q*math.sin(a),z)); up=Vector((0,0,1))-d*z
            up=up.normalized() if up.length>.15 else Vector((math.cos(a),math.sin(a),0)); w=R.uniform(-1.9,1.9); al=(up*math.cos(w)+d.cross(up)*math.sin(w)+d*R.uniform(.1,.55)+Vector((0,0,-droop))).normalized(); l=r*size*R.uniform(.85,1.2)
            d=(d+Vector((R.gauss(0,.22),R.gauss(0,.22),R.gauss(0,.22)))).normalized(); s.spray(c+Vector((d.x,d.y,d.z*squash))*r*R.uniform(.6,.95)-al*l*.5,al,d,l,cards[k%len(cards)],R.uniform(.15,.4),R.random()<.5)
    def done(s):
        me=bpy.data.meshes.new(s.name); me.from_pydata(s.v,[],s.f); l=me.uv_layers.new(name='UVMap'); g=me.uv_layers.new(name='Light')
        for i,(x,y) in enumerate(s.uv): l.data[i].uv=(x/W,1-y/H); g.data[i].uv=(s.light[i],0)
        me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.normals_split_custom_set(s.n)
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(s.name,me)); print(s.name,'triangles',sum(len(f)-2 for f in s.f))
def bend(a,b,lift,n=3): a,b=Vector(a),Vector(b); return [a.lerp(b,i/n)+Vector((0,0,lift*math.sin(math.pi*i/n))) for i in range(n+1)]

# oak: thick trunk with roots, separate clumps on visible limbs
OAK=['oak1','oak2','oak3']; t=Tree('oak',(0,0,2.25),(1.65,1.55,1.25))
t.limb([(0,0,-.05),(0,0,.12),(.02,0,.5),(.0,.02,1.1),(.02,0,1.7)],[.40,.27,.205,.19,.13],'oak',9,.75)
for k in range(5): a=k*1.257+.4; t.limb([(.16*math.cos(a),.16*math.sin(a),.22),(.36*math.cos(a),.36*math.sin(a),.05),(.52*math.cos(a),.52*math.sin(a),-.05)],[.10,.07,.03],'oak',5,.7)
for c,r in(((0,.05,3.0),.68),((.98,.1,2.45),.62),((-.95,-.15,2.5),.62),((.35,-.85,2.4),.6),((-.3,.9,2.4),.6),((1.15,-.55,1.8),.44),((-1.2,.45,1.8),.46),((-.75,-.85,1.8),.42),((.65,.95,1.8),.44)):
    t.limb(bend((0,0,1.15),(c[0]*.85,c[1]*.85,c[2]-.1),-.1),[.115,.08,.06,.03],'oak',5,.6); t.clump(c,r,OAK,18,1.15)
t.done()
# birch: slim white trunk, small hanging clumps
t=Tree('birch',(0,0,2.5),(.95,.95,1.4)); t.limb([(0,0,-.05),(.0,0,.25),(.03,.02,1.3),(-.02,.03,2.4),(.03,0,3.5)],[.12,.085,.07,.05,.015],'birch',7,.95)
for i in range(11):
    f=i/10; a=i*2.4; r=(.62-.45*f)*(.85+.3*R.random()); z=1.55+2.05*f; c=(r*math.cos(a),r*math.sin(a),z)
    t.limb(bend((0,0,z-.45),c,.05,2),[.028,.02,.01],'birch',4,.85); t.clump(c,.43-.13*f,['birch'],10,1.5,.95,.45)
t.done()
# maple: straight trunk, uneven egg shaped crown
t=Tree('maple',(0,0,2.1),(1.05,1.0,1.15)); t.limb([(0,0,-.05),(0,0,.12),(.02,0,.9),(0,.02,2.0)],[.17,.11,.09,.05],'maple',7,.8)
for c,r in(((0,0,2.75),.52),((.5,.1,2.3),.5),((-.5,-.05,2.25),.5),((.05,-.5,2.05),.48),((-.05,.52,2.1),.48),((.62,-.3,1.65),.38),((-.6,.35,1.6),.38),((-.4,-.55,1.6),.34)):
    t.limb(bend((0,0,.95),(c[0]*.8,c[1]*.8,c[2]-.1),0,2),[.05,.035,.015],'maple',4,.6); t.clump(c,r,['maple'],16,1.15)
t.done()
# apple: crooked short trunk, wide low crown with fruit
t=Tree('apple',(0,0,1.65),(1.1,1.05,.85)); t.limb([(0,0,-.05),(.02,0,.1),(.10,.02,.4),(-.02,0,.75),(.04,0,1.0)],[.2,.125,.10,.10,.08],'apple',7,.8)
for c,r in(((0,0,2.05),.5),((.6,.1,1.7),.46),((-.6,-.05,1.7),.46),((.05,-.62,1.6),.45),((0,.62,1.62),.45),((.55,-.5,1.35),.33),((-.55,.5,1.35),.33)):
    t.limb(bend((.03,0,.9),(c[0]*.85,c[1]*.85,c[2]-.1),-.04,2),[.065,.045,.015],'apple',5,.6); t.clump(c,r,['apple'],16,1.15)
t.done()
# spruce: whorls of long drooping branches around a dark cone
for name in('spruce','spruce_blue'):
    t=Tree(name,(0,0,2.1),(1.15,1.15,2.1)); t.limb([(0,0,-.05),(0,0,.1),(0,0,1.0),(0,0,3.9)],[.17,.12,.10,.02],'spruce',7,.7); x0,y0,x1,y1=CARD[name]; T=10
    for i in range(4):   # dark inside
        z0,z1=.75+i*.75,.75+(i+1)*.75; r0,r1=[.60*(1-(z-.7)/3.3)+.02 for z in(z0,z1)]
        for k in range(8):
            d=lambda j:Vector((math.cos(j*math.pi/4),math.sin(j*math.pi/4),0)); mx=(x0+x1)/2; u=lambda j:mx+(j-k-.5)*50; t.face([d(k)*r0+Vector((0,0,z0)),d(k+1)*r0+Vector((0,0,z0)),d(k+1)*r1+Vector((0,0,z1)),d(k)*r1+Vector((0,0,z1))],[(u(k),y0+300),(u(k+1),y0+300),(u(k+1),y0+230),(u(k),y0+230)],[d(k),d(k+1),d(k+1),d(k)],[.5]*4)
    for i in range(T):
        f=i/(T-1); z=.85+2.85*f**.95; l=(1.18*(1-f)**.85+.30); m=8 if f<.55 else 6
        for k in range(m):
            a=2*math.pi*(k+.5*(i%2))/m+R.uniform(-.12,.12); d=Vector((math.cos(a),math.sin(a),0)); al=(d+Vector((0,0,.10+.5*f-.42*(1-f)))).normalized(); t.spray((0,0,z+.16*(1-f)),al,Vector((0,0,1))+d*.25,l*R.uniform(.9,1.1),name,.42,k%2==0,-.05,.72)
    for k in range(3): a=k*math.pi/3; t.spray((0,0,3.45),Vector((0,0,1)),Vector((math.cos(a),math.sin(a),0)),.85,name,0,False,-.2,.6)
    t.done()
t=Tree('bush',(0,0,.25),(.55,.55,.5)); t.clump((0,0,.3),.36,['bush'],10,1.5,.8)
for k in range(3): a=k*math.pi/3+.2; t.spray((0,0,-.03),Vector((0,0,1)),Vector((math.cos(a),math.sin(a),0)),.72,'bush',0,k==1,-.1)
t.done()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/trees.glb'),export_materials='NONE')
