"""Builds textured 3D houses from the G009 turnaround sheets and exports GLB files.
usage (repo root): python tools/blender/turnaround.py <townhouse|harbour_house|stone_cottage>
All numbers are pixels in the sheet; 100 px = 1 model unit."""
import bpy, math, random, sys, cv2, numpy as np
from mathutils import Vector
NAME=sys.argv[1]; SRC='assets/incoming/G009-%s.jpg'%NAME.replace('_','-'); R=random.Random(3)
IMG=cv2.imread(SRC); IH,IW=IMG.shape[:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
GLASS=[]
V,F,UV=[],[],[]           # one mesh, one texture per house
def setup(cf,cr,cb,cl,g,wood):
    globals().update(C=dict(F=cf,R=cr,B=cb,L=cl),G=g,WOOD=wood)
def quad(ps,uvs):
    b=len(V); V.extend(tuple(p) for p in ps); F.append(tuple(range(b,b+len(ps)))); UV.append([tuple(u) for u in uvs])
Z=lambda py:(G-py)/100
def pt(view,px,py,out):
    """world point for a sheet pixel; out = distance of the plane from the house centre"""
    d=(px-C[view])/100
    return {'F':(d,-out,Z(py)),'B':(-d,out,Z(py)),'R':(out,d,Z(py)),'L':(-out,-d,Z(py))}[view]
def face(view,x0,y0,x1,y1,out,inset=2):
    quad([pt(view,x,y,out) for x,y in((x0,y1),(x1,y1),(x1,y0),(x0,y0))],
         [(x0+inset,y1-inset),(x1-inset,y1-inset),(x1-inset,y0+inset),(x0+inset,y0+inset)])
def body(hw,hd,y0,y1,inset=2):
    """storey: half width, half depth, top and bottom pixel rows; painted on all four sides"""
    for v,h,o in(('F',hw,hd),('B',hw,hd),('R',hd,hw),('L',hd,hw)): face(v,C[v]-h,y0,C[v]+h,y1,o/100,inset)
    x0,y0_,x1,y1_=WOOD
    for y in(y0,y1): quad([(a*hw/100,b*hd/100,Z(y)) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))],[(x0,y0_),(x1,y0_),(x1,y1_),(x0,y1_)])
def relief(view,x0,y0,x1,y1,wall,depth,i=3):
    """raise a painted rectangle off the wall; its edges reuse the colour next to the edge"""
    a,b=wall/100,(wall+depth)/100; face(view,x0,y0,x1,y1,b,1)
    c=[(x0,y1),(x1,y1),(x1,y0),(x0,y0)]; n=[(x0+i,y1-i),(x1-i,y1-i),(x1-i,y0+i),(x0+i,y0+i)]
    for k in range(4):
        j=(k+1)%4; quad([pt(view,*c[k],a),pt(view,*c[j],a),pt(view,*c[j],b),pt(view,*c[k],b)],[n[k],n[j],n[j],n[k]])
def frame(view,x0,y0,x1,y1,wall,depth=5,t=7):
    GLASS.append((x0,y0,x1,y1))
    for r in((x0,y0,x1,y0+t),(x0,y1-t,x1,y1),(x0,y0+t,x0+t,y1-t),(x1-t,y0+t,x1,y1-t)): relief(view,*r,wall,depth,2)
def bar(a,b,w,h,uv=None,up=(0,0,1)):
    """box from a to b with width w and height h, textured from a rectangle of the sheet"""
    a,b=Vector(a),Vector(b); d=(b-a).normalized(); up=Vector(up)
    if abs(d.dot(up))>.95: up=Vector((0,1,0))
    s=d.cross(up).normalized()*w/2; u=s.cross(d).normalized()*h/2
    x0,y0,x1,y1=uv or WOOD; T=[(x0,y1),(x1,y1),(x1,y0),(x0,y0)]
    r=[(-1,-1),(1,-1),(1,1),(-1,1)]; A=[a+s*i+u*j for i,j in r]; B=[b+s*i+u*j for i,j in r]
    for k in range(4): j=(k+1)%4; quad([A[k],B[k],B[j],A[j]],T)
    quad(A,T); quad(B[::-1],T)
def block(c,s,uv): bar((c[0]-s[0]/2,c[1],c[2]),(c[0]+s[0]/2,c[1],c[2]),s[1],s[2],uv)
def blobs(c,s,n,uv,r=.045):
    """flowers and leaves: little diamonds coloured by random pixels of a painted area"""
    for _ in range(n):
        p=Vector(c)+Vector((R.uniform(-1,1)*s[0]/2,R.uniform(-1,1)*s[1]/2,R.uniform(-1,1)*s[2]/2)); q=r*R.uniform(.7,1.3)
        t=(R.uniform(uv[0],uv[2]),R.uniform(uv[1],uv[3])); e=[p+Vector(k)*q for k in((1,0,0),(0,1,0),(-1,0,0),(0,-1,0))]
        for k in range(4):
            for z in(q,-q): quad([e[k],e[(k+1)%4],p+Vector((0,0,z))],[t]*3)
def roof(prof,hx,tex,thick=9,cols=1,wave=0):
    """prof: [(offset from ridge, pixel row)]; tex: (top left, top right, row, bottom left, bottom right, row)"""
    a0,a1,ya,b0,b1,yb=tex; n=cols*6 if wave else 6; pr=[]
    for (d0,z0),(d1,z1) in zip(prof,prof[1:]):
        for k in range(4): pr.append((d0+(d1-d0)*k/4,z0+(z1-z0)*k/4))
    pr.append(prof[-1]); y0,y1=prof[0][1],prof[-1][1]
    for s in(-1,1):
        P=lambda i,j,o:((i/n*2-1)*hx/100, s*pr[j][0]/100, Z(pr[j][1])+(wave*abs(math.sin(math.pi*cols*i/n)) if not o else -thick/100))
        def T(i,j):
            v=(pr[j][1]-y0)/(y1-y0); l=a0+(b0-a0)*v; r=a1+(b1-a1)*v; return(l+(r-l)*i/n,ya+(yb-ya)*v)
        for j in range(len(pr)-1):
            for i in range(n): quad([P(i,j,0),P(i+1,j,0),P(i+1,j+1,0),P(i,j+1,0)],[T(i,j),T(i+1,j),T(i+1,j+1),T(i,j+1)])
            w=WOOD; quad([P(0,j,1),P(n,j,1),P(n,j+1,1),P(0,j+1,1)],[(w[0],w[1]),(w[2],w[1]),(w[2],w[3]),(w[0],w[3])])
        m=len(pr)-1
        for i in range(n): quad([P(i,m,0),P(i+1,m,0),P(i+1,m,1),P(i,m,1)],[T(i,m-1),T(i+1,m-1),T(i+1,m),T(i,m)])
def barge(prof,hx,w,h,drop=0):
    for e in(-1,1):
        for s in(-1,1):
            for (d0,z0),(d1,z1) in zip(prof,prof[1:]): bar((e*hx/100,s*d0/100,Z(z0+drop)),(e*hx/100,s*(d1+2)/100,Z(z1+drop+1)),w/100,h/100)
def gable(prof,hw,hd,y1,t=6):
    """triangle wall under the roof, painted from the two side views"""
    top=[(d,z+t) for d,z in prof if d<hd]; 
    for (d0,z0),(d1,z1) in zip(prof,prof[1:]):
        if d0<hd<=d1: top.append((hd,z0+(z1-z0)*(hd-d0)/(d1-d0)+t))
    ring=[(-d,z) for d,z in top[::-1]]+top[1:]+[(hd,y1),(-hd,y1)]
    for v in 'RL': quad([pt(v,C[v]+d,z,hw/100) for d,z in ring],[(C[v]+max(-hd+2,min(hd-2,d)),z+1) for d,z in ring])
def patch(dst,src):
    x0,y0,x1,y1=dst; IMG[y0:y1,x0:x1]=cv2.resize(IMG[src[1]:src[3],src[0]:src[2]],(x1-x0,y1-y0)) if (src[2]-src[0],src[3]-src[1])!=(x1-x0,y1-y0) else IMG[src[1]:src[3],src[0]:src[2]].copy()

def townhouse():
    setup(318.5,779,1239,1699,661,(160,366,470,376))
    # our own gable: the painted gold ornament is removed and timber framing takes its place
    hsv=cv2.cvtColor(IMG,cv2.COLOR_BGR2HSV); m=np.zeros((IH,IW),np.uint8)
    for cx in(780,1700):
        for x0,x1,y0,y1 in((cx-100,cx-32,185,362),(cx+32,cx+100,185,362),(cx-34,cx+34,248,362),(cx-12,cx+12,160,184)):
            h=hsv[y0:y1,x0:x1]; m[y0:y1,x0:x1]=((h[...,0]<52)|(h[...,2]<120)).astype(np.uint8)*255
    m=cv2.dilate(m,np.ones((7,7),np.uint8)); 
    for cx in(780,1700):
        m[:,cx-101:cx-99]=0
    IMG[:]=cv2.inpaint(IMG,m,5,cv2.INPAINT_TELEA)
    body(158,146,500,661); body(163,149,376,502); body(171,159,285,378)
    P=[(0,97),(70,175),(110,215),(150,247),(190,280)]
    gable(P,171,159,286); roof(P,190,(1068,1412,101,1062,1418,281)); barge(P,191,12,22,4)
    for i in range(13): block((-1.8+i*.3,0,Z(97)),(.28,.16,.13),(1084,103,1096,108))
    for v,h,o,d in(('F',171,159,0),('B',171,159,0),('R',159,171,0),('L',159,171,0)):
        c=C[v]; relief(v,c-h-4,363,c+h+4,378,o,7); relief(v,c-h+6,495,c+h-6,510,o-8,6)
        for k in range(6): 
            x=c-h+36+k*(2*h-72)/5; bar(pt(v,x,386,(o-12)/100),pt(v,x,386,(o+3)/100),.13,.11); bar(pt(v,x,517,(o-15)/100),pt(v,x,517,(o-2)/100),.13,.11)
        for s in(-1,1): relief(v,c+s*(h-8)-8,293,c+s*(h-8)+8,363,o,4); relief(v,c+s*(h-16)-8,388,c+s*(h-16)+8,495,o-9,4); relief(v,c+s*(h-23)-9,512,c+s*(h-23)+9,634,o-13,4)
    for v in 'RL':
        c=C[v]; o=1.73
        bar(pt(v,c-92,268,o),pt(v,c+92,268,o),.1,.13); bar(pt(v,c,268,o),pt(v,c,363,o),.1,.13)
        for s in(-1,1): bar(pt(v,c+s*88,358,o),pt(v,c+s*4,276,o),.08,.11); bar(pt(v,c+s*48,268,o),pt(v,c+s*48,363,o),.08,.1)
        relief(v,c-9,378,c+9,495,163,5)
        for a in range(16):
            q=lambda k:pt(v,c+27*math.cos(k*math.pi/8),217+27*math.sin(k*math.pi/8),o); bar(q(a),q(a+1),.1,.08)
    for v in 'FB':
        c=C[v]
        for a,b in((232,275),(355,398)):
            a+=c-318.5; b+=c-318.5; frame(v,a,390,b,452,149,4); bar(pt(v,a-10,468,1.57),pt(v,b+10,468,1.57),.18,.12); blobs(pt(v,(a+b)/2,455,1.58),(.62,.16,.12),60,(228,451,276,463))
    for v,x0,x1,fl in(('F',328,434,1),('R',676,782,1),('B',1252,1358,0),('L',1697,1803,0)):
        o=146 if v in 'FB' else 158; bar(pt(v,x0-5,616,(o+6)/100),pt(v,x1+5,616,(o+6)/100),.18,.12)
        if fl: blobs(pt(v,(x0+x1)/2,603,(o+8)/100),(1.05,.16,.13) if v=='F' else (.16,1.05,.13),110,(332,598,430,609))
        for k in range(12):
            q=lambda a:pt(v,(x0+x1)/2+51*math.cos(a),586-41*math.sin(a),(o+2)/100); bar(q(k*math.pi/12),q((k+1)*math.pi/12),.09,.08)
    for k in range(9): # stone arch
        t=math.pi*(k+.5)/9; p=pt('F',250+44*math.cos(t),580-41*math.sin(t),1.49); block(p,(.17,.14,.17),(200,585,212,605))
    for s in(-1,1):
        for y in(590,612,635): block(pt('F',250+s*44,y+8,1.49),(.17,.14,.22),(200,585,212,605))
    block(pt('F',250,652,1.55),(.9,.4,.16),(380,642,410,658)); frame('R',825,545,878,660,158,5,6)
    frame('B',1151,545,1203,606,146,5)
    # dormer
    y=1.52; w=.37; zt,zb=Z(172),Z(262); A=[(-.36,-y,zb),(.36,-y,zb),(.36,-y,Z(200)),(0,-y,Z(160)),(-.36,-y,Z(200))]
    quad(A,[(318+p[0]*100,G-p[2]*100) for p in A])
    for s in(-1,1): quad([(s*.36,-y,zb),(s*.36,-.6,zb),(s*.36,-.6,Z(200)),(s*.36,-y,Z(200))],[(628,248),(640,248),(640,215),(628,215)])
    for s in(-1,1):
        quad([(0,-1.66,Z(148)),(0,-.3,Z(148)),(s*.52,-.3,Z(205)),(s*.52,-1.66,Z(205))],[(620,148),(716,148),(690,205),(620,205)])
        quad([(0,-1.66,Z(155)),(0,-.3,Z(155)),(s*.52,-.3,Z(212)),(s*.52,-1.66,Z(212))],[(WOOD[0],WOOD[1]),(WOOD[2],WOOD[1]),(WOOD[2],WOOD[3]),(WOOD[0],WOOD[3])])
        bar((0,-1.66,Z(151)),(s*.54,-1.66,Z(209)),.08,.1)
    bar((0,-1.68,Z(147)),(0,-.3,Z(147)),.12,.1,(1084,103,1096,108)); relief('F',295,200,341,249,152,4)

def harbour_house():
    setup(350,825,1276,1727.5,562,(1200,900,1428,908))
    IMG[884:914,1190:1438]=cv2.resize(IMG[388:396,164:384],(248,30)); IMG[912:954,1192:1334]=cv2.resize(IMG[407:429,1666:1786],(142,42)); IMG[920:946,1200:1326]=IMG[405:431,1663:1789]  # keep wood before patching
    patch((168,325,398,452),(1120,262,1340,372)); patch((244,325,312,388),(244,280,312,335)); patch((1655,398,1795,440),(1610,350,1660,392))
    P=[(0,139),(170,220)]
    body(216,140,225,562); gable(P,216,140,226); roof(P,231,(126,573,140,118,581,223),8,22,.045); barge(P,226,8,12,11)
    for i in range(15): block((-2.17+i*.31,0,Z(137)),(.3,.2,.13),(152,139,164,144))
    for i in range(9):
        for s in(-1,1): bar((-2.05+i*.51,s*1.3,Z(233)),(-2.05+i*.51,s*1.62,Z(226)),.1,.1)
    for v in 'FBRL':
        o,h=(140,216) if v in 'FB' else (216,140)
        for s in(-1,1):
            y=236; k=0
            while y<540:
                w=22 if k%2 else 15; e=C[v]+s*h; relief(v,min(e,e-s*w),y,max(e,e-s*w),y+20,o,3); y+=21.5; k+=1
    # balcony
    f=1.4; x0,x1=(158-350)/100,(390-350)/100; block(((x0+x1)/2,-f-.28,Z(392)),(x1-x0,.58,.1),None)
    for i in range(20): x=x0+.05+i*(x1-x0-.1)/19; bar((x,-f-.53,Z(388)),(x,-f-.53,Z(343)),.045 if i%19 else .08,.045 if i%19 else .08)
    for x in(x0+.04,x1-.04):
        for k in range(5): bar((x,-f-.08-k*.11,Z(388)),(x,-f-.08-k*.11,Z(343)),.045,.045)
        bar((x,-f,Z(341)),(x,-f-.57,Z(341)),.08,.08)
    bar((x0,-f-.53,Z(341)),(x1,-f-.53,Z(341)),.09,.08)
    for x in(x0+.13,x1-.13): bar((x,-f-.45,Z(396)),(x,-f,Z(440)),.09,.09); bar((x,-f-.02,Z(396)),(x,-f-.02,Z(442)),.09,.09)
    for r in((182,285,211,330),(357,295,389,337),(449,284,511,354),(474,440,514,501)): frame('F',*r,140,4,8)
    for v,rs in(('R',((791,260,857,345),(791,427,857,512))),('B',((1346,265,1412,350),(1346,429,1412,513))),('L',((1693,260,1758,347),))):
        for r in rs: frame(v,*r,216 if v in 'RL' else 140,5,12)
    for a,b in((1673,1700),(1750,1778)): relief('L',a,270,b,336,216,5)
    frame('F',243,267,312,388,140,4,11)
    for k in range(9): t=math.pi*(k+.5)/9; block(pt('F',274+46*math.cos(t),480-44*math.sin(t),1.42),(.17,.14,.17),(222,490,234,505))
    for s in(-1,1):
        for y in(488,510,532): block(pt('F',274+s*46,y+9,1.42),(.17,.14,.21),(222,490,234,505))
    # side door canopy and steps
    a=-(1662-1727.5)/100; b=-(1788-1727.5)/100
    for i in range(6): y=a+(b-a)*(i+.5)/6; bar((-2.14,y,Z(402)),(-2.7,y,Z(430)),abs(b-a)/6*.95,.05,(1206+i*18,922,1220+i*18,944))
    for y in(a-.12,b+.12): bar((-2.16,y,Z(462)),(-2.55,y,Z(426)),.08,.08); bar((-2.18,y,Z(412)),(-2.18,y,Z(466)),.08,.08)
    y=-(1725-1727.5)/100; bar((-2.1,y,.05),(-2.48,y,.05),.82,.1,(1690,552,1760,561)); bar((-2.1,y,.14),(-2.32,y,.14),.72,.1,(1690,543,1760,551)); frame('L',1689,434,1762,543,216,4,7)

def stone_cottage():
    setup(313,794,1257.5,1714,562,(370,410,436,418))
    patch((420,138,500,246),(330,138,410,246)); IMG[182:246,420:500]=IMG[182:246,300:380]
    patch((178,384,302,422),(200,500,202,502)); IMG[384:422,178:302]=cv2.resize(IMG[384:408,300:344],(124,38))
    P=[(0,181),(90,277),(182,371)]
    chim=cv2.imread(SRC)[138:240,432:490]; IMG[900:1002,1200:1258]=chim
    body(198,149,372,562); gable(P,198,149,373); roof(P,217,(112,517,183,98,529,369)); barge(P,213,9,13,12)
    for i in range(14): block((-2.02+i*.312,0,Z(180)),(.3,.17,.13),(120,184,132,189))
    for v in 'FBRL':
        o,h=(149,198) if v in 'FB' else (198,149)
        for s in(-1,1):
            y=382; k=0
            while y<545:
                w=33 if k%2 else 24; e=C[v]+s*h; relief(v,min(e,e-s*w),y,max(e,e-s*w),y+17,o,4); y+=18.5; k+=1
    for v,x in(('F',344),('B',1109),('L',1653)):
        o=198 if v=='L' else 149; x-=0
        relief(v,x,420,x+30,491,o,6); relief(v,x+88,420,x+118,491,o,6); relief(v,x+23,408,x+95,419,o,8); relief(v,x+25,490,x+94,501,o,10); frame(v,x+32,420,x+87,489,o,3,5)
    relief('L',1688,278,1741,290,198,6); relief('L',1689,336,1738,347,198,8); frame('L',1697,290,1731,336,198,3,5)
    frame('F',204,420,275,541,149,5,5)
    # chimney
    x,y=1.48,.12; t=(1202,918,1256,985)
    bar((x,y,Z(255)),(x,y,Z(152)),.46,.46,(1202,985,1256,920)); 
    block((x,y,Z(147)),(.58,.58,.17),(1203,902,1255,916)); block((x,y,Z(138.6)),(.34,.34,.02),(380,470,386,474))
    # canopy and steps
    a,b=(180-313)/100,(300-313)/100
    for i in range(3): bar((a,-1.52-i*.19,Z(392+i*9)),(b,-1.52-i*.19,Z(392+i*9)),.24,.05,(120,300+i*15,240,314+i*15),(0,-.42,1))
    for x in(a+.1,b-.1): bar((x,-1.47,Z(448)),(x,-1.9,Z(416)),.08,.08); bar((x,-1.52,Z(400)),(x,-1.52,Z(450)),.09,.09)
    bar(((192-313)/100,-1.72,.05),((288-313)/100,-1.72,.05),.5,.11,(194,554,286,564)); bar(((196-313)/100,-1.62,.15),((284-313)/100,-1.62,.15),.3,.11,(194,543,286,553))
globals()[NAME]()
if NAME=='townhouse':
    GLASS+=[(328,540,434,610),(676,540,782,610),(1252,540,1358,612),(1697,540,1803,612),(295,200,341,249),(698,418,733,458),(829,418,863,458),(1616,418,1650,458),(1747,418,1782,458),(755,192,805,242),(1675,192,1725,242)]
# lit windows: only the bluish dark panes inside the window rectangles glow
GLOW=np.zeros_like(IMG)
for x0,y0,x1,y1 in [tuple(map(round,r)) for r in GLASS]:
    a=IMG[y0:y1,x0:x1].astype(int); k=(a[...,0]>=a[...,2]+4)&(a.max(2)<175); k=cv2.morphologyEx(k.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((4,4),np.uint8))>0; GLOW[y0:y1,x0:x1][k]=(70,165,255)
me=bpy.data.meshes.new(NAME); me.from_pydata(V,[],F); l=me.uv_layers.new(name='UVMap'); i=0
for u in UV:
    for x,y in u: l.data[i].uv=(x/IW,1-y/IH); i+=1
o=bpy.data.objects.new(NAME,me); bpy.context.scene.collection.objects.link(o)
import os,tempfile
p=os.path.join(tempfile.mkdtemp(),NAME+'.png'); cv2.imwrite(p,IMG)
m=bpy.data.materials.new(NAME); m.use_nodes=True; n=m.node_tree.nodes; t=n.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(p)
b=[k for k in n if k.type=='BSDF_PRINCIPLED'][0]; m.node_tree.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.9; q=p.replace('.png','_glow.png'); cv2.imwrite(q,GLOW); e=n.new('ShaderNodeTexImage'); e.image=bpy.data.images.load(q); m.node_tree.links.new(e.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=1; m.use_backface_culling=False; me.materials.append(m)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/%s.glb'%NAME),export_image_format='JPEG',export_yup=True)
print(NAME,'faces',len(F))
