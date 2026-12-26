"""Builds textured 3D houses from the G009 and G011 turnaround sheets and exports GLB files.
usage (repo root): python tools/blender/turnaround.py <townhouse|harbour_house|stone_cottage|inn|forest_cottage|
farm_barn|woodcutter_lodge|hunter_lodge|stonecutter|town_hall|storehouse|house_arcade|house_old|house_merged>
All numbers are pixels in the sheet; 100 px = 1 model unit."""
import bpy, math, random, sys, cv2, numpy as np
from mathutils import Vector
NAME=sys.argv[1]; SRC='assets/incoming/%s-%s.jpg'%('G009' if NAME in('townhouse','harbour_house','stone_cottage') else 'G011',NAME.replace('_','-')); R=random.Random(3)
IMG=cv2.imread(SRC); IH,IW=IMG.shape[:2]
bpy.ops.wm.read_factory_settings(use_empty=True)
GLASS=[]
V,F,UV=[],[],[]           # one mesh, one texture per house
def setup(cf,cr,cb,cl,g,wood):
    globals().update(C=dict(F=cf,R=cr,B=cb,L=cl),G=g,WOOD=wood)
AXIS=[0,0,False]          # where roof() and barge() stand; True turns the ridge front to back
def place(x=0,y=0,turn=False): AXIS[:]=[x,y,turn]
def quad(ps,uvs):
    if AXIS!=[0,0,False]: x,y,t=AXIS; ps=[(x+p[1],y+p[0],p[2]) if t else (x+p[0],y+p[1],p[2]) for p in ps]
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
    chimney(x,y,.46,255,148,(1204,918,1254,980),(1203,902,1255,914)); block((x,y,Z(138.6)),(.34,.34,.02),(380,470,386,474))
    # canopy and steps
    a,b=(180-313)/100,(300-313)/100
    for i in range(3): bar((a,-1.52-i*.19,Z(392+i*9)),(b,-1.52-i*.19,Z(392+i*9)),.24,.05,(120,300+i*15,240,314+i*15),(0,-.42,1))
    for x in(a+.1,b-.1): bar((x,-1.47,Z(448)),(x,-1.9,Z(416)),.08,.08); bar((x,-1.52,Z(400)),(x,-1.52,Z(450)),.09,.09)
    bar(((192-313)/100,-1.72,.05),((288-313)/100,-1.72,.05),.5,.11,(194,554,286,564)); bar(((196-313)/100,-1.62,.15),((284-313)/100,-1.62,.15),.3,.11,(194,543,286,553))
def gable_at(view,cx,prof,hw,y1,out,src=None,t=6,mirror=1):
    """gable wall anywhere: cx = ridge pixel in the view; src = (view, ridge pixel) to borrow paint from"""
    top=[(d,z+t) for d,z in prof if d<hw]
    for (d0,z0),(d1,z1) in zip(prof,prof[1:]):
        if d0<hw<=d1: top.append((hw,z0+(z1-z0)*(hw-d0)/(d1-d0)+t))
    ring=[(-d,z) for d,z in top[::-1]]+top[1:]+[(hw,y1),(-hw,y1)]; u=src if src else cx
    quad([pt(view,cx+d,z,out/100) for d,z in ring],[(u+mirror*max(-hw+2,min(hw-2,d)),z+1) for d,z in ring])
def dormer(view,cx,hw,peak,eave,base,rhw,out,depth,slate,tx=None):
    """cx = pixel of its position, tx = pixel of its painting; depth = how far its ridge runs back into the roof"""
    tx=tx or cx; P=lambda x,y,o:pt(view,cx+x,y,o/100); f=[(-hw,base),(hw,base),(hw,eave),(0,peak+8),(-hw,eave)]
    quad([P(x,y,out) for x,y in f],[(tx+x*.92,y-1) for x,y in f]); x0,y0,x1,y1=slate; w=WOOD
    for s in(-1,1):
        quad([P(s*hw,base,out),P(s*hw,base,out-depth),P(s*hw,eave,out-depth),P(s*hw,eave,out)],[(tx-hw*.8,eave+3),(tx-hw*.7,eave+3),(tx-hw*.7,eave+6),(tx-hw*.8,eave+6)])
        for d,uv in((0,[(x0,y0),(x1,y0),(x1,y1),(x0,y1)]),(5,[(w[0],w[1]),(w[2],w[1]),(w[2],w[3]),(w[0],w[3])])):
            quad([P(0,peak+d,out+9),P(0,peak+d,out-depth),P(s*rhw,eave+8+d,out-depth),P(s*rhw,eave+8+d,out+9)],uv)
        bar(P(0,peak+4,out+9),P(s*rhw,eave+12,out+9),.06,.08)
def rail(a,b,z0,z1,cross=0,n=8):
    """balustrade from a to b (x, y); z0 floor row, z1 rail row; cross = number of X panels"""
    a=Vector((*a,0)); b=Vector((*b,0)); q=lambda t,z:tuple(a.lerp(b,t)[:2])+(Z(z),)
    bar(q(0,z1),q(1,z1),.07,.06); bar(q(0,z0-6),q(1,z0-6),.05,.05)
    k=cross or 1
    for i in range(k+1): bar(q(i/k,z0),q(i/k,z1-5),.08,.08)
    if cross:
        for i in range(k): bar(q(i/k,z0-6),q((i+1)/k,z1),.04,.04); bar(q(i/k,z1),q((i+1)/k,z0-6),.04,.04)
    else:
        for i in range(1,n): bar(q(i/n,z0),q(i/n,z1),.04,.04)
def chimney(x,y,w,z0,z1,uv,cap,pots=None):
    c=[(x+a*w/2,y+b*w/2) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))]; x0,y0,x1,y1=uv; n=max(1,round((Z(z1)-Z(z0))/((y1-y0)/(x1-x0)*w)))
    for k in range(4):
        for i in range(n):
            a,b=c[k],c[(k+1)%4]; l=Z(z0)+(Z(z1)-Z(z0))*i/n; h=Z(z0)+(Z(z1)-Z(z0))*(i+1)/n
            quad([(*a,l),(*b,l),(*b,h),(*a,h)],[(x0,y1),(x1,y1),(x1,y0),(x0,y0)])
    block((x,y,Z(z1)),(w+.09,w+.09,.1),cap)
    for d in(-.08,.08) if pots else (): bar((x+d,y,Z(z1)+.04),(x+d,y,Z(z1)+.2),.11,.11,pots)

def inn():
    setup(383,832.5,1215,1701,609,(1060,487,1370,495))
    IMG[232:300,1064:1108]=IMG[232:300,1116:1160]; IMG[232:300,1294:1338]=IMG[232:300,1236:1280]   # roof without painted chimneys
    chim=(876,226,904,290)
    IMG[446:484,300:552]=IMG[446:484,1056:1308]; d=IMG[425:446,818:846].copy(); IMG[446:484,714:952]=IMG[446:484,1060:1298]; IMG[446:484,818:846]=cv2.resize(d,(28,38))
    IMG[395:609,1680:1712]=IMG[395:609,1640:1672]
    W=170; body(W,122,386,497); body(162,117,497,609)
    P=[(0,232),(70,303),(146,386)]
    gable_at('R',832.5,P,122,387,170); gable_at('L',1701,P,122,387,170,832.5,mirror=-1)
    roof(P,184,(1034,1392,236,1032,1393,384)); barge(P,180,9,13,10)
    for i in range(12): block((-1.68+i*.306,0,Z(230)),(.295,.17,.12),(1130,235,1150,240))
    # tower: every quarter is painted from the view that faces it
    cx,cy=(194-383)/100,-1.0; TX=dict(F=194,L=1780,B=1404)
    def ring(r0,y0,r1,y1,n=48,tr=None):
        for k in range(n):
            q=[]; t=[]; m=(k+.5)*360/n-180; v='F' if -45<m<90 else 'L' if -135<m<=-45 else 'B'
            for a,(rr,yy) in((k,(r0,y0)),(k+1,(r0,y0)),(k+1,(r1,y1)),(k,(r1,y1))):
                h=math.radians(a*360/n-180); q.append((cx+rr/100*math.sin(h),cy-rr/100*math.cos(h),Z(yy)))
                e=min(tr or 97,97); t.append((TX[v]+e*{'F':math.sin(h),'L':math.cos(h),'B':-math.sin(h)}[v],yy))
            quad(q,t)
    ring(98,352,98,472); ring(98,472,102,473); ring(102,473,102,480); ring(102,480,99,481); ring(99,481,99,588); ring(99,588,103,590); ring(103,590,103,609)
    C8=[(114,350),(86,315),(55,262),(30,210),(15,176),(2,146)]
    for k in range(8):
        A=[math.radians(k*45-22.5+j*11.25) for j in range(5)]
        for (r0,y0),(r1,y1) in zip(C8,C8[1:]):
            for j in range(4):
                p=lambda a,rr,yy:(cx+rr/100*math.sin(a),cy-rr/100*math.cos(a),Z(yy)); u=lambda j,rr,yy:(194+rr*.95*math.sin(math.radians(20+j*10)),yy-1)
                quad([p(A[j],r0,y0),p(A[j+1],r0,y0),p(A[j+1],r1,y1),p(A[j],r1,y1)],[u(j,r0,y0),u(j+1,r0,y0),u(j+1,r1,y1),u(j,r1,y1)])
        for (r0,y0),(r1,y1) in zip(C8,C8[1:]): a=A[0]; bar((cx+r0/100*math.sin(a),cy-r0/100*math.cos(a),Z(y0)),(cx+r1/100*math.sin(a),cy-r1/100*math.cos(a),Z(y1)),.05,.05,(1130,300,1160,306))
    for k in range(24):
        a=math.radians(k*15); f=lambda rr,yy:(cx+rr/100*math.sin(a),cy-rr/100*math.cos(a),Z(yy)); bar(f(96,357),f(110,354),.08,.08)
        b=a+math.radians(15); g=lambda t:(cx+1.0*math.sin(t),cy-1.0*math.cos(t),Z(355)); bar(g(a),g(b),.06,.08)
    iron=(191,112,195,116); slate=(1130,300,1230,372)
    bar((cx,cy,Z(150)),(cx,cy,Z(98)),.03,.03,iron); bar((cx-.17,cy,Z(130)),(cx+.17,cy,Z(130)),.025,.025,iron); bar((cx,cy-.17,Z(130)),(cx,cy+.17,Z(130)),.025,.025,iron)
    block((cx+.03,cy,Z(113)),(.15,.03,.09),iron); block((cx+.1,cy,Z(108)),(.05,.03,.12),iron); block((cx-.06,cy,Z(108)),(.05,.03,.12),iron)
    dormer('F',194,17,250,282,319,24,190,55,slate); dormer('L',1801,17,250,282,319,24,279,55,slate,1780)
    for x in(360,471): dormer('F',x,23,275,314,353,34,118,80,slate)
    for x in(284,513): chimney((x-383)/100,.59,.32,310,205,chim,(877,211,904,215),(877,200,882,206))
    for e in(-1,1): bar((e*1.82,0,Z(238)),(e*1.82,0,Z(198)),.035,.035,iron)
    # balconies on the front and the right end
    x0,x1=(296-383)/100,1.7
    block(((x0+x1+.3)/2,-1.37,Z(490)),(x1+.3-x0,.42,.12),None); bar((1.85,-1.2,Z(490)),(1.85,1.2,Z(490)),.32,.12)
    rail((x0,-1.55),(x1+.27,-1.55),484,449,5); rail((x1+.27,-1.55),(x1+.27,1.18),484,449,5); rail((x1+.27,1.18),(x1,1.18),484,449)
    for x in(x0+.1,.32,x1-.08): bar((x,-1.17,Z(545)),(x,-1.52,Z(497)),.08,.08)
    for y in(-1.1,0,1.1): bar((1.62,y,Z(545)),(1.98,y,Z(497)),.08,.08)
    relief('B',1041,484,1389,498,122,6); 
    for v,xs in(('B',(1060,1370)),('R',(720,941)),('F',(537,))):
        for x in xs: relief(v,x-6,500,x+6,597,162 if v=='R' else 117,4)
    for v,xs in(('B',(1050,1378)),('R',(715,950)),('F',(546,))):
        for x in xs: relief(v,x-6,390,x+6,482,170 if v=='R' else 122,4)
    for a in((339,406,381,451),(449,406,491,451)): frame('F',*a,122,3,4)
    for a in((340,522,380,566),): frame('F',*a,117,3,4)
    for v,o,l in(('F',122,((322,408,340,450),(381,408,398,450),(432,408,450,450),(491,408,508,450))),('F',117,((321,526,340,569),(381,526,400,569))),('R',170,((796,306,815,346),(850,306,869,346))),('R',162,((738,526,757,567),(797,526,815,567),(848,526,866,567),(906,526,924,567)))):
        for a in l: relief(v,*a,o,5)
    for a in((758,522,796,566),(867,522,905,566),(817,305,849,346)): frame('R',*a,170 if a[1]<500 else 162,3,4)
    for a in((1101,406,1138,452),(1227,406,1251,440),(1306,406,1331,452),(1101,516,1139,566)): frame('B',*a,122 if a[1]<500 else 117,3,4)
    frame('B',1288,527,1338,606,117,5,7)
    for k in range(9): t=math.pi*(k+.5)/9; block(pt('F',455+29*math.cos(t),541-26*math.sin(t),1.2),(.13,.12,.13),(424,560,430,575))
    for s in(-1,1):
        for y in(543,563,583): block(pt('F',455+s*29,y+11,1.2),(.12,.12,.19),(424,560,430,575))
    GLASS.extend([(112,388,134,440),(180,388,206,440),(255,388,275,440),(112,512,140,562),(176,512,212,562),(182,280,204,316),(1769,280,1791,316),(345,310,374,346),(457,310,486,346),(1700,388,1719,440),(1766,388,1794,440),(1842,388,1862,440),(1836,512,1862,562),(757,406,792,452),(873,406,908,452)])

def forest_cottage():
    setup(298,825.5,1262,1690.5,509,(692,465,960,470))
    IMG[198:270,1600:1643]=IMG[198:270,1650:1693]; plas=IMG[374:426,1328:1464].copy()
    def pl(x0,y0,x1,y1): IMG[y0:y1,x0:x1]=cv2.resize(plas[:min(52,y1-y0),:min(136,x1-x0)],(x1-x0,y1-y0))
    door=IMG[380:470,411:461].copy(); pl(370,338,507,380); pl(386,376,411,470); pl(461,376,508,470); pl(282,430,392,470); IMG[380:470,411:461]=door
    IMG[462:474,282:520]=cv2.resize(IMG[462:474,84:276],(238,12)); IMG[472:509,282:520]=cv2.resize(IMG[472:509,84:276],(238,37)); IMG[336:372,508:512]=IMG[336:372,512:516]
    L=[(0,199),(60,277),(121,357)]; Q=[(0,213),(50,284),(99,357)]
    for a,b,o in((80,279,138),(360,519,138),(279,360,111)): face('F',a,352,b,474,o/100); face('F',a-1,472,b+1,509,(o+3)/100)
    for a,b,o in((1283,1480,138),(1042,1204,138),(1204,1283,85)): face('B',a,352,b,474,o/100); face('B',a-1,472,b+1,509,(o+3)/100)
    for v,a,b,o in(('R',688,963,221),('L',1553,1828,218),('R',688,963,-19),('L',1553,1828,-62)): face(v,a,352,b,474,o/100); face(v,a-1,472,b+1,509,(o+(3 if o>0 else 1))/100)
    gable_at('F',179,L,99,353,138); gable_at('B',1381,L,99,353,138); gable_at('F',439,Q,79,353,138); gable_at('B',1121,Q,79,353,138)
    R1=(676,975,206,674,976,353); L1=(1541,1840,206,1541,1840,353)
    cap=(700,199,720,204)
    place(-1.19,0,True); roof(L,150,L1); barge(L,148,8,12,8); [block((-1.36+i*.302,0,Z(197)),(.29,.16,.12),cap) for i in range(10)]
    place(1.41,0,True); roof(Q,150,R1); barge(Q,148,8,12,8); [block((-1.36+i*.302,0,Z(211)),(.29,.16,.12),cap) for i in range(10)]
    place(.14,0); roof([(0,239),(126,357)],104,(700,900,206,700,900,353)); [block((-.85+i*.3,0,Z(237)),(.29,.15,.11),cap) for i in range(7)]
    place()
    chimney(-.51,.69,.34,290,176,(1301,184,1329,262),(1298,169,1330,181)); block((-.51,.69,Z(170.5)),(.22,.22,.02),(1112,386,1114,390))
    iron=(174,166,182,169); bar((-1.19,-1.4,Z(200)),(-1.19,-1.4,Z(158)),.03,.03,iron); bar((-1.36,-1.4,Z(181)),(-1.02,-1.4,Z(181)),.025,.025,iron); block((-1.19,-1.4,Z(167)),(.15,.03,.06),iron)
    # timber that stands off the walls
    for v,a,b,o in(('F',80,279,138),('F',360,519,138),('B',1283,1480,138),('B',1042,1204,138),('R',688,963,221),('L',1553,1828,218)):
        relief(v,a-1,463,b+1,473,o,5)
        for x in(a+5,b-5): relief(v,x-6,362,x+6,463,o,4)
        if v in 'FB': relief(v,a+6 if b-a>180 else a+4,325,b-6,334,o,5)
    W=[('F',160,374,200,428,138),('F',303,374,333,427,111),('F',165,286,192,324,138),('F',426,286,452,324,138),('B',1108,372,1138,430,138),('B',1111,286,1136,322,138),('B',1368,286,1395,322,138),('B',1228,374,1257,428,85),('R',748,373,783,427,221),('R',868,373,904,427,221),('L',1671,373,1707,427,218)]
    for v,x0,y0,x1,y1,o in W: frame(v,x0,y0,x1,y1,o,4,4)
    for v,o,l in(('F',138,((136,374,158,428),(202,374,222,428))),('F',111,((283,376,301,427),(336,376,353,427))),('R',221,((728,375,746,428),(785,375,803,428),(848,375,866,428),(906,375,924,428))),('L',218,((1647,375,1669,428),(1709,375,1731,428)))):
        for a in l: relief(v,*a,o,6)
    frame('F',408,378,464,470,138,5,5)
    # porch
    x0,x1=(284-298)/100,(519-298)/100
    for i in range(14): x=x0+(i+.5)*(x1-x0)/14; bar((x,-1.12,Z(475)),(x,-2.06,Z(475)),(x1-x0)/14*.94,.07)
    bar((x0,-2.04,Z(481)),(x1,-2.04,Z(481)),.07,.1); a,b=(394-298)/100,(472-298)/100
    for x in(x0+.06,a,b,x1-.06): bar((x,-2.0,0),(x,-2.0,Z(480)),.09,.09)
    rail((x0+.03,-2.02),(a,-2.02),471,433,2); rail((b,-2.02),(x1-.04,-2.02),471,433,1); rail((x1-.04,-2.02),(x1-.04,-1.4),471,433,1); rail((x0+.03,-2.02),(x0+.03,-1.44),471,433,1)
    for i in range(4): bar((a+.04,-2.14-i*.11,Z(478+i*8)),(b-.04,-2.14-i*.11,Z(478+i*8)),.13,.05)
    for x in(a,b): bar((x,-2.06,Z(476)),(x,-2.5,Z(507)),.05,.12); bar((x,-2.06,Z(433)),(x,-2.47,Z(460)),.06,.06); bar((x,-2.47,Z(509)),(x,-2.47,Z(456)),.08,.08)
    c0,c1=(384-298)/100,(504-298)/100; plank=(1330,433,1460,437)
    for i in range(8): x=c0+(i+.5)*(c1-c0)/8; bar((x,-1.36,Z(341)),(x,-2.14,Z(374)),(c1-c0)/8*.94,.05)
    for x in(c0+.1,c1-.1): bar((x,-2.0,Z(472)),(x,-2.0,Z(372)),.08,.08); bar((x,-1.4,Z(376)),(x,-2.02,Z(376)),.06,.07)
    bar((c0+.04,-2.0,Z(373)),(c1-.04,-2.0,Z(373)),.07,.08)
def wall(view,x0,y0,x1,y1,out,uv=None):
    """plain wall; uv = another rectangle of the sheet to take the paint from"""
    u=uv or (x0,y0,x1,y1); quad([pt(view,x,y,out/100) for x,y in((x0,y1),(x1,y1),(x1,y0),(x0,y0))],[(u[0]+2,u[3]-1),(u[2]-2,u[3]-1),(u[2]-2,u[1]+1),(u[0]+2,u[1]+1)])
def tower(x0,x1,y0,y1,z0,z1,uv):
    """upright box (x, y in units, rows for height), the same paint on all four sides"""
    c=[(x0,y0),(x1,y0),(x1,y1),(x0,y1)]; a,b,d,e=uv
    for k in range(4): p,q=c[k],c[(k+1)%4]; quad([(*p,Z(z0)),(*q,Z(z0)),(*q,Z(z1)),(*p,Z(z1))],[(a,e),(d,e),(d,b),(a,b)])
    quad([(*p,Z(z1)) for p in c],[(a,b+8),(d,b+8),(d,b),(a,b)])
def ridge(n,hx,y,uv,w=.16,h=.12):
    for i in range(n): block((-hx+(i+.5)*2*hx/n,0,Z(y)),(2*hx/n*.96,w,h),uv)
def posts(view,xs,y0,y1,out,d=4,hw=7):
    for x in xs: relief(view,x-hw,y0,x+hw,y1,out,d)

def farm_barn():
    setup(304,764.5,1227.5,1690.5,564,(165,370,435,381))
    P=[(0,180),(90,268),(211,384)]
    for v,h,o,b in(('F',164,179,170),('B',164,179,170),('R',179,164,185),('L',179,164,185)):
        c=C[v]; wall(v,c-h,366,c+h,522,o); wall(v,c-b,520,c+b,564,o+6)
    gable_at('F',304,P,164,368,179,t=24); gable_at('B',1227.5,P,164,368,179,t=24)
    place(0,0,True); roof(P,206,(576,954,186,560,968,384),24,34,.035)
    for w,h in((.5,.07),(.38,.15),(.22,.21)): block((0,0,Z(181)),(4.14,w,h),(600,184,930,206))
    bar((-2.15,0,Z(210)),(2.15,0,Z(210)),.2,.2); barge(P,196,9,13,28); place()
    for v in 'FB': c=C[v]; relief(v,c-164,367,c+164,383,179,7); posts(v,(c-155,c+155),383,519,179,5,8)
    for v in 'RL':
        c=C[v]; posts(v,(c-171,c,c+171),388,519,164,5,8)
        for x in(c-85,c+85): relief(v,x-44,421,x-22,479,164,5); relief(v,x+22,421,x+44,479,164,5); relief(v,x-29,415,x+29,423,164,7); relief(v,x-28,478,x+28,488,164,7); GLASS.append((x-20,424,x+20,478))
    relief('F',216,420,391,563,179,9); relief('F',212,407,395,421,179,13); relief('F',263,288,345,366,179,6); relief('F',256,276,351,288,179,9)
    relief('B',1196,280,1260,334,179,6); relief('B',1192,271,1264,280,179,9); relief('B',1192,334,1263,342,179,9)
    bar((0,-1.98,Z(222)),(0,-1.98,Z(258)),.03,.03,(300,235,306,250))

def woodcutter_lodge():
    setup(327,801,1274,1742,521,(690,314,910,328))
    IMG[172:222,122:186]=IMG[172:222,196:260]
    P=[(0,173),(190,322)]
    # log room on the left half, open shelter on the right half
    L=(1594,322,1890,488); LB=(1592,488,1897,521)
    for v,a,b,o in(('F',110,350,148),('B',1251,1491,148)): wall(v,a,326,b,489,o); wall(v,a+3 if v=='F' else a+5,487,b-3,521,o+3)
    wall('L',1594,322,1890,489,217); wall('L',1590,487,1898,521,217); wall('R',653,322,949,489,23,L); wall('R',649,487,953,521,21,LB)
    gable_at('L',1742,P,148,324,217,t=9); gable_at('R',801,P,148,316,205,t=9)
    roof(P,232,(101,551,174,95,560,320)); barge(P,228,9,14,11); ridge(15,2.32,172,(205,174,232,180))
    chimney(-1.72,0,.5,240,140,(1423,150,1471,214),(1423,133,1471,145)); block((-1.72,0,Z(133.8)),(.3,.3,.02),(148,800,160,820))
    for s in(-1,1): bar((-2.17,s*1.4,Z(331)),(2.1,s*1.4,Z(331)),.14,.14)
    bar((2.0,-1.55,Z(321)),(2.0,1.55,Z(321)),.16,.17)
    for y in(-1.38,0,1.38):
        bar((2.0,y,Z(482)),(2.0,y,Z(328)),.17,.17,WOOD); tower(1.84,2.16,y-.17,y+.17,521,478,(510,480,542,520))
    for s in(-1,1): bar((.25,s*1.4,Z(390)),(.72,s*1.4,Z(336)),.1,.1); bar((1.92,s*1.4,Z(390)),(1.42,s*1.4,Z(336)),.1,.1)
    for y,d in((-1.33,1),(0,-1),(0,1),(1.33,-1)): bar((2.0,y,Z(385)),(2.0,y+d*.52,Z(332)),.1,.1)
    for v,o in(('F',148),('B',148),('L',217)):
        for x in {'F':(130,329),'B':(1270,1469),'L':(1605,1880)}[v]: relief(v,x-10,331,x+10,486,o,7)
    relief('F',194,374,267,510,148,5); relief('F',178,361,283,374,148,8); relief('F',181,374,194,511,148,7); relief('F',267,374,279,511,148,7); block(((230-327)/100,-1.6,Z(515)),(1.05,.26,.12),(182,511,278,519))
    relief('B',1336,372,1405,430,148,6); relief('B',1330,363,1410,372,148,9); relief('B',1330,430,1410,438,148,9)
    relief('L',1710,372,1776,430,217,6); relief('L',1702,363,1783,372,217,9); relief('L',1702,430,1783,438,217,9)
    # a chopping block and a stack of logs in the shelter
    for z,n in((0,5),(1,4),(2,3)):
        for i in range(n): x=.55; y=.3+i*.2+z*.1; bar((.4,y,.1+z*.17),(1.5,y,.1+z*.17),.17,.17,(150,398,176,410))
    tower(1.05,1.4,-.75,-.4,521,493,(110,400,122,412))

def hunter_lodge():
    setup(296,791,1275,1708,563,(1135,363,1400,373))
    IMG[900:940,1200:1400]=IMG[389:429,646:846]  # keep the porch roof
    IMG[380:563,634:850]=cv2.resize(IMG[380:563,1712:1866],(216,183))
    P=[(0,181),(192,376)]
    for v,h,o,b in(('F',149,161,154),('B',149,161,154),('R',161,149,166),('L',161,149,166)):
        c=C[v]; wall(v,c-h,360,c+h,511,o); wall(v,c-b,509,c+b,563,o+5); relief(v,c-h,497,c+h,510,o,5); posts(v,(c-h+7,c+h-7),376,497,o,4,8)
    gable_at('F',296,P,149,362,161,t=9); gable_at('B',1275,P,149,362,161,t=9)
    place(0,0,True); roof(P,185,(614,966,187,605,973,375)); barge(P,182,9,14,10); bar((-2.0,0,Z(181)),(2.0,0,Z(181)),.17,.17)
    for e in(-1.86,1.86):
        for s in(-1,1): bar((e+s*.04,-s*.2,Z(203)),(e+s*.04,s*.3,Z(143)),.09,.14)
    place()
    for v in 'FB': c=C[v]; relief(v,c-149,360,c+149,375,161,7)
    frame('F',277,276,316,335,161,4,5); 
    for a in((1257,278,1292,332),(1186,418,1222,472),(1328,418,1363,472)): frame('B',*a,161,4,4); w=a[2]-a[0]; relief('B',a[0]-23,a[1]+1,a[0]-2,a[3]-2,161,6); relief('B',a[2]+2,a[1]+1,a[2]+23,a[3]-2,161,6)
    frame('L',1764,417,1799,474,149,4,4); GLASS.append((706,417,760,474))
    for k in range(10):
        q=lambda a:pt('F',297+41*math.cos(a),457-40*math.sin(a),1.65); bar(q(k*math.pi/10),q((k+1)*math.pi/10),.1,.1)
    for s in(-1,1): bar(pt('F',297+s*41,457,1.65),pt('F',297+s*41,541,1.65),.1,.1)
    block((0.01,-1.78,Z(552)),(1.04,.34,.22),(250,543,342,561)); block((.01,-2.0,Z(558)),(.9,.16,.1),(250,543,342,552))
    bone=(290,379,302,392); A=[(300,380),(316,371),(332,362),(343,345),(341,322)]
    for s in(-1,1):
        q=lambda p,o=1.75:pt('F',296+s*(p[0]-296),p[1],o)
        for a,b in zip(A,A[1:]): bar(q(a),q(b),.04,.04,bone)
        for a,b in(((325,366),(327,338)),((316,371),(312,350)),((343,345),(334,330))): bar(q(a),q(b,1.82),.03,.03,bone)
    bar(pt('F',296,376,1.72),pt('F',297,410,1.76),.12,.09,bone)
    # chimney on the left wall, porch on the right wall
    y=.49; tower(-1.86,-1.45,y-.48,y+.48,563,428,(1614,430,1702,560)); tower(-1.8,-1.4,y-.38,y+.38,428,404,(1628,404,1690,428)); chimney(-1.44,y,.5,404,154,(1636,168,1682,400),(1634,146,1684,161)); block((-1.44,y,Z(147.6)),(.28,.28,.02),(141,805,156,834))
    x0,x1=1.49,2.27; a,b=-1.34,.46
    for i in range(9): yy=a-.06+(b-a+.12)*(i+.5)/9; bar((x0,yy,Z(387)),(2.52,yy,Z(431)),(b-a+.12)/9*.96,.06,(1210+i*18,904,1226+i*18,934))
    for i in range(6): xx=x0+(i+.5)*(x1+.06-x0)/6; bar((xx,a,Z(546)),(xx,b,Z(546)),.125,.08)
    for yy in(a+.05,b-.05): bar((x1,yy,0),(x1,yy,Z(428)),.11,.11); rail((x0,yy),(x1,yy),546,493,0,6); bar((x0,yy,Z(425)),(x1,yy,Z(425)),.08,.08)
    rail((x1,a+.05),(x1,b-.05),546,493,0,14); bar((x1,a,Z(428)),(x1,b,Z(428)),.09,.09)

def stonecutter():
    setup(305,777,1248.5,1719.5,524,(630,336,920,350))
    IMG[188:250,132:200]=IMG[188:250,214:282]
    P=[(0,188),(203,338)]
    wall('F',109,344,337,524,163); wall('B',1054,344,1444,524,171); wall('L',1549,336,1891,524,196); wall('R',614,336,948,524,30,(1552,336,1886,524)); 
    gable_at('L',1719.5,P,171,338,196,t=9)
    roof(P,214,(102,510,190,92,518,336)); barge(P,210,9,13,11); ridge(14,2.14,187,(215,190,240,196))
    chimney(-1.4,.84,.5,285,152,(1365,162,1409,240),(1363,143,1411,155)); block((-1.4,.84,Z(145.6)),(.3,.3,.02),(152,708,170,738))
    x=1.84; bar((x,-1.7,Z(343)),(x,1.7,Z(343)),.17,.17); bar((x,0,Z(335)),(x,0,Z(205)),.15,.15)
    for s in(-1,1):
        bar((x,s*.07,Z(330)),(x,s*.66,Z(282)),.1,.1); bar((x,s*1.98,Z(343)),(x,0,Z(205)),.13,.13)
        bar((-1.9,s*1.62,Z(345)),(1.98,s*1.62,Z(345)),.13,.13)
        bar((x,s*1.55,Z(395)),(x,s*1.1,Z(350)),.09,.09); bar((x,s*.04,Z(395)),(x,s*.5,Z(350)),.09,.09)
    for y in(-1.6,0,1.6): bar((x,y,Z(500)),(x,y,Z(343)),.17,.17); tower(x-.15,x+.15,y-.15,y+.15,524,500,(476,503,503,522))
    bar((.41,-1.6,Z(500)),(.41,-1.6,Z(343)),.17,.17); tower(.26,.56,-1.75,-1.45,524,500,(476,503,503,522))
    bar((.45,-1.6,Z(400)),(.92,-1.6,Z(352)),.09,.09); bar((1.78,-1.6,Z(400)),(1.3,-1.6,Z(352)),.09,.09)
    for v,o,xs in(('F',163,(109,)),('B',171,(1054,1444)),('L',196,(1549,1891))):
        for e in xs:
            y=358; k=0
            while y<500:
                w=30 if k%2 else 22; q=e+w if e<C[v] else e-w; relief(v,min(e,q),y,max(e,q),y+19,o,4); y+=21; k+=1
    relief('F',155,400,212,514,163,5); relief('F',145,385,223,398,163,9); block(((183-305)/100,-1.74,Z(519)),(.78,.24,.11),(148,514,220,523))
    relief('F',232,399,255,455,163,6); relief('F',294,399,315,455,163,6); relief('F',246,388,302,398,163,9); relief('F',248,455,300,464,163,9); frame('F',257,400,292,453,163,3,3)
    # cut blocks waiting in the shelter
    for a,b,c,h in((.75,1.0,.0,.3),(1.2,1.05,.0,.3),(.95,1.0,.3,.28),(1.3,-.6,.0,.32)): tower(a,a+.4,b,b+.32,524-c*100,524-(c+h)*100,(1662,430,1700,456))

def town_hall():
    setup(304,776,1246,1716,621,(130,490,480,498))
    IMG[196:246,643:680]=IMG[196:246,285:322]; IMG[196:246,1813:1850]=IMG[196:246,285:322]
    body(189,161.5,383,500)
    for v,h,o in(('B',180,153),('R',153,180),('L',153,180)): c=C[v]; wall(v,c-h,498,c+h,621,o)
    P=[(0,223),(184,380)]; gable_at('R',776,P,161,385,189); gable_at('L',1716,P,161,385,189)
    roof(P,204,(1055,1436,226,1046,1446,379)); barge(P,200,8,12,10); ridge(14,2.04,221,(1080,223,1105,229))
    # arcade: a real passage behind three open arches
    st=(1290,585,1330,612); D=.62; ops=((201,40),(303,40),(407,40))
    def top(x):
        for c,h in ops:
            if abs(x-c)<h: return 562-39*math.sqrt(max(0,1-((x-c)/h)**2))
        return 621
    xs=sorted({123,483}|{round(c-h+h*2*i/16,2) for c,h in ops for i in range(17)}); f=lambda x,y,o:pt('F',x,y,o)
    for a,b in zip(xs,xs[1:]):
        op=top((a+b)/2)<621; ta,tb=(min(top(a),562),min(top(b),562)) if op else (621,621)
        quad([f(a,ta,1.53),f(b,tb,1.53),f(b,498,1.53),f(a,498,1.53)],[(a,ta-1),(b,tb-1),(b,499),(a,499)])
        if op: quad([f(a,ta,1.53),f(b,tb,1.53),f(b,tb,1.53-D),f(a,ta,1.53-D)],[(st[0],st[1]),(st[2],st[1]),(st[2],st[3]),(st[0],st[3])])
    for c,h in ops:
        for x in(c-h,c+h): quad([f(x,621,1.53),f(x,562,1.53),f(x,562,1.53-D),f(x,621,1.53-D)],[(st[0],st[3]),(st[0],st[1]),(st[2],st[1]),(st[2],st[3])])
        for k in range(9):
            t=math.pi*(k+.5)/9; block(f(c+46*math.cos(t),562-45*math.sin(t),1.55),(.15,.1,.14),(126,600,142,615))
        for s in(-1,1): relief('F',c+s*47-8,570,c+s*47+8,620,153,5); relief('F',c+s*47-11,560,c+s*47+11,570,153,8)
    wall('F',123,500,485,621,153-D*100,(1066,500,1426,621)); quad([f(123,619,1.53),f(485,619,1.53),f(485,619,1.53-D),f(123,619,1.53-D)],[(st[0],st[1]),(st[2],st[1]),(st[2],st[3]),(st[0],st[3])])
    for v,h,o in(('F',189,161),('B',189,161),('R',161,189),('L',161,189)):
        c=C[v]; relief(v,c-h-2,488,c+h+2,500,o,7); posts(v,(c-h+7,c+h-7),385,488,o,4,6)
        for k in range(9): x=c-h+20+k*(2*h-40)/8; bar(pt(v,x,504,(o-9)/100),pt(v,x,504,(o+4)/100),.1,.08)
        for x in((c-107,c,c+107) if v in 'FB' else (c-72,c+72) ): frame(v,x-18,398,x+18,460,o,4,5)
    for v in 'RL': relief(v,C[v]-160,373,C[v]+160,384,189,6); frame(v,C[v]-19,299,C[v]+19,343,189,4,5)
    for x in(704,846): frame('R',x-17,532,x+17,584,180,3,5)
    for x in(1645,1788): frame('L',x-17,532,x+17,584,180,3,5)
    for x in(1141,1350): frame('B',x-14,535,x+14,578,153,3,4)
    relief('B',1217,527,1275,538,153,6); relief('B',1225,538,1268,613,153,4)
    # clock tower
    t=-1.145; w=.385; q=lambda v,x0,x1,out,uv,px:quad([pt(v,x0,350,out),pt(v,x1,350,out),pt(v,x1,184,out),pt(v,x0,184,out)],[(px[0],345),(px[1],345),(px[1],186),(px[0],186)])
    q('F',265.5,342.5,1.53,0,(267,341)); q('R',623,700,w,0,(625,698)); q('L',1792,1869,w,0,(1795,1867)); q('B',1207.5,1284.5,-.76,0,(1867,1795))
    for z,e in((257,.045),(188,.06)):
        for a,b in(((-1,-1),(1,-1)),((1,-1),(1,1)),((1,1),(-1,1)),((-1,1),(-1,-1))): bar((a[0]*(w+e/2),t+a[1]*(w+e/2),Z(z)),(b[0]*(w+e/2),t+b[1]*(w+e/2),Z(z)),.07,.07,(1290,585,1330,600))
    SP=[(47,184),(31,152),(17,115),(3,78)]
    for (r0,y0),(r1,y1) in zip(SP,SP[1:]):
        for a,b in(((-1,-1),(1,-1)),((1,-1),(1,1)),((1,1),(-1,1)),((-1,1),(-1,-1))):
            g=lambda c,rr,yy:(c[0]*rr/100,t+c[1]*rr/100,Z(yy)); quad([g(a,r0,y0),g(b,r0,y0),g(b,r1,y1),g(a,r1,y1)],[(303-r0*.92,y0-3),(303+r0*.92,y0-3),(303+r1*.8,y1),(303-r1*.8,y1)])
    quad([(-.47,t-.47,Z(184)),(.47,t-.47,Z(184)),(.47,t+.47,Z(184)),(-.47,t+.47,Z(184))],[(130,490),(480,490),(480,498),(130,498)])
    bar((0,t,Z(80)),(0,t,Z(46)),.03,.03,(290,150,310,160)); block((0,t,Z(77)),(.08,.08,.08),(290,150,310,160))
    for k in range(16): g=lambda a:pt('F',304+22*math.cos(a),297-22*math.sin(a),1.55); bar(g(k*math.pi/8),g((k+1)*math.pi/8),.05,.05)

def quoins(view,h,o,y0,y1,step,wide,narrow,d=4):
    """corner stones on both edges of a wall"""
    for s in(-1,1):
        y=y0; k=0
        while y+step-2<=y1: e=C[view]+s*h; w=wide if k%2 else narrow; relief(view,min(e,e-s*w),y,max(e,e-s*w),y+step-2,o,d); y+=step; k+=1
def shutters(view,x0,y0,x1,y1,o,w=20,d=5):
    for a,b in((x0-w-1,x0-1),(x1+1,x1+w+1)): relief(view,a,y0,b,y1,o,d)

def storehouse():
    setup(285.5,772,1217,1666.5,562,(130,373,440,385))
    IMG[286:322,279:295]=IMG[286:322,296:312]   # the hook is modelled, not painted
    P=[(0,120),(195,286)]
    body(137,160,386,562); body(165,188,284,387)
    gable_at('F',285.5,P,165,286,188,1217,t=10); gable_at('B',1217,P,165,286,188,t=10)
    place(0,0,True); roof(P,204,(574,966,126,568,973,281),12,20,.04); barge(P,194,11,17,15); ridge(13,2.05,119,(600,115,628,124),.19,.13); place()
    for v,h,o,q,u in(('F',165,188,137,160),('B',165,188,137,160),('R',188,165,160,137),('L',188,165,160,137)):
        c=C[v]; relief(v,c-h-3,372,c+h+3,386,o,6); posts(v,(c-h+8,c+h-8),290,371,o,5,8); quoins(v,q,u,396,562,21,30,22)
        for k in range(7): x=c-h+14+k*(2*h-28)/6; bar(pt(v,x,392,(u-3)/100),pt(v,x,392,(o+1)/100),.12,.11)
        for x in(c-q+22,c,c+q-22)[::1 if v in 'RL' else 2]: bar(pt(v,x,428,(u+2)/100),pt(v,x,394,(o-5)/100),.11,.11)
        if v in 'FB': relief(v,c-150,271,c+150,285,188,6)
    relief('F',205,425,365,441,160,11); relief('F',210,441,226,561,160,7); relief('F',345,441,361,561,160,7); relief('F',249,288,321,371,188,5)
    for v,xs in(('R',(684,819)),('L',(1580,1714)),('B',(1147,))):
        o=160 if v=='B' else 137
        for x in xs:
            relief(v,x-8,433,x+48,444,o,9); relief(v,x-7,490,x+47,501,o,9); relief(v,x-9,445,x-1,489,o,5); relief(v,x+41,445,x+49,489,o,5)
            for k in range(4): bar(pt(v,x+6+k*9.5,490,(o+4)/100),pt(v,x+6+k*9.5,444,(o+4)/100),.03,.03,(687,470,692,480))
    iron=(526,204,534,214); rope=(523,206,525,214)
    bar((0,-1.7,Z(177)),(0,-2.62,Z(177)),.13,.14); bar((0,-2.3,Z(184)),(0,-1.9,Z(226)),.1,.1)
    for k in range(8):
        g=lambda a:(0,-2.42+.09*math.cos(a),Z(210)+.09*math.sin(a)); bar(g(k*math.pi/4),g((k+1)*math.pi/4),.08,.06,iron)
    bar((0,-2.42,Z(186)),(0,-2.42,Z(204)),.05,.05,iron); bar((0,-2.51,Z(210)),(0,-2.51,Z(296)),.03,.03,(1060,376,1300,380))
    for a,b in(((-2.51,296),(-2.51,306)),((-2.51,306),(-2.44,314)),((-2.44,314),(-2.51,321)),((-2.51,321),(-2.58,314))): bar((0,a[0],Z(a[1])),(0,b[0],Z(b[1])),.045,.045,iron)

def house_arcade():
    setup(331.5,805.5,1280.5,1752,596,(1062,442,1500,452))
    P=[(0,119),(72,213),(134,289),(182,332)]
    body(228,154,331,452); gable(P,228,154,332); roof(P,243,(1048,1512,126,1035,1524,328)); barge(P,238,10,17,13); ridge(16,2.38,117,(1100,115,1128,124))
    # closed back part, open arcade in front
    f=38; wall('B',1057,452,1504,596,147); wall('F',108,452,555,596,f,(1057,452,1504,596)); wall('R',768,452,952.5,596,223); wall('L',1605,452,1790,596,223,(1605,452,1822,596))
    for v,h,o in(('F',228,154),('B',228,154),('R',154,228),('L',154,228)):
        c=C[v]; relief(v,c-h-2,440,c+h+2,453,o,6); posts(v,(c-h+7,c+h-7),335,440,o,5,7)
        for k in range(10): x=c-h+16+k*(2*h-32)/9; bar(pt(v,x,458,(o-12)/100),pt(v,x,458,(o+3)/100),.11,.1)
    for v in 'RL': relief(v,C[v]-152,322,C[v]+152,334,228,6); bar(pt(v,C[v],135,2.3),pt(v,C[v],215,2.3),.09,.1)
    relief('B',1057,578,1504,595,147,3); posts('B',(1067,1495),462,578,147,5,8)
    foot=(533,579,553,594); T=[]
    for x in(118,225,331,435,541): X=(x-331.5)/100; T.append((X,-1.42))
    T+=[(-2.13,-.45),(2.13,-.45)]
    for X,Y in T: bar((X,Y,Z(585)),(X,Y,Z(452)),.17,.17,(1100,442,1500,452)); tower(X-.12,X+.12,Y-.12,Y+.12,596,577,foot)
    def brace(a,b):
        """curved timber from two posts up to the beam between them"""
        a,b=Vector((*a,0)),Vector((*b,0)); d=(b-a); l=d.length; d/=l; r=min(.5,l/2-.03)
        for p,u in((a,d),(b,-d)):
            q=lambda t:tuple(p+u*(.05+r*(1-math.cos(t))))[:2]+(Z(462)-.5*(1-math.sin(t)),)
            for k in range(4): bar(q(k*math.pi/8),q((k+1)*math.pi/8),.09,.08)
    for i in range(4): brace(T[i],T[i+1])
    brace(T[0],T[5]); brace(T[4],T[6])
    bar((-2.2,-1.42,Z(458)),(2.2,-1.42,Z(458)),.15,.14)
    # door, stairs
    relief('F',160,502,210,594,f,5); st=(156,582,162,594)
    for k in range(9): t=math.pi*(k+.5)/9; block(pt('F',185+30*math.cos(t),519-28*math.sin(t),(f+2)/100),(.12,.12,.12),(162,494,172,500))
    for s in(-1,1):
        for y in range(5): block(pt('F',185+s*30,528+y*14.5,(f+2)/100),(.11,.12,.13),(162,494,172,500))
    n=10; X=lambda t:(490-t*120-331.5)/100; H=lambda t:Z(548-t*88); y0,y1=-.42,-.95; mid=(y0+y1)/2; plank=(1060,442,1200,452)
    for i in range(n): t=(i+.5)/n; block((X(t),mid,H(t)),(.14,y1-y0,.05),plank)
    for y in(y0,y1): bar((X(0)+.05,y,H(0)-.06),(X(1),y,H(1)-.06),.06,.16)
    bar((X(0),y1,H(0)+.45),(X(1),y1,H(1)+.45),.06,.06)
    for i in range(6): t=i/5; bar((X(t),y1,H(t)),(X(t),y1,H(t)+.45),.045,.045)
    for i in range(3): block(((512-331.5)/100,-.42-.27-i*.12,Z(591-(2-i)*17)),(.44,.55,.12),plank)
    # dormers and windows
    for x in(228,433): dormer('F',x,33,181,232,291,42,136,86,(1100,140,1180,205)); relief('F',x-21,233,x+21,279,136,3); GLASS.append((x-20,234,x+20,278)); relief('F',x-34,281,x+34,291,136,6)
    for x in(180,310,441): frame('F',x,357,x+42,402,154,4,5)
    for x in(1133,1259,1387): frame('B',x,357,x+42,402,154,4,5)
    for x in(1259,1387): frame('B',x,503,x+42,549,147,4,5)
    for x in(725,851): frame('R',x,357,x+34,402,228,4,5); shutters('R',x,355,x+34,403,228)
    for x in(1644,1737,1833): frame('L',x,357,x+32,402,228,4,5); shutters('L',x,355,x+32,403,228,17)
    frame('R',780,223,832,272,228,5,6); frame('L',1727,223,1779,272,228,5,6); frame('R',829,503,868,549,223,4,5)
    relief('B',1132,500,1179,594,147,6)

def house_old():
    setup(342,827.5,1284,1737.5,603,(1110,288,1500,293))
    IMG[900:972,1200:1236]=IMG[124:196,1077:1113]; IMG[156:200,1066:1128]=IMG[156:200,1130:1192]; chim=(1202,912,1234,964)
    P=[(0,157),(160,283)]
    body(221,130,282,603); gable(P,221,130,283); roof(P,241,(1060,1514,160,1045,1524,281)); barge(P,235,10,14,12); ridge(15,2.38,154,(1200,151,1228,159),.17,.12)
    for i in range(12):
        for s in(-1,1): bar((-2.1+i*.382,s*1.27,Z(291)),(-2.1+i*.382,s*1.52,Z(288)),.1,.1)
    for v in 'RL':
        for s in(-1,1): bar(pt(v,C[v]+s*62,226,2.18),pt(v,C[v]+s*62,226,2.38),.12,.12)
    for v,h,o in(('F',221,130),('B',221,130),('R',130,221),('L',130,221)):
        quoins(v,h,o,293,536,20.3,25,18,3); c=C[v]
        for s in(-1,1): e=c+s*(h+3); relief(v,min(e,e-s*38),540,max(e,e-s*38),603,o,9)
    # balcony
    x0,x1=(319-342)/100,(539-342)/100; y=-1.84
    block(((x0+x1)/2,-1.57,Z(431)),(x1-x0,.56,.1),(320,426,538,436)); rail((x0+.04,y),(x1-.04,y),428,382,0,17)
    for x in(x0+.04,x1-.04): rail((x,y+.09),(x,-1.3),428,382,0,5)
    for x in(x0+.1,(x0+x1)/2,x1-.1): bar((x,-1.3,Z(474)),(x,-1.76,Z(438)),.09,.09)
    # openings
    for a in((233,327,271,385),(470,323,504,376),(337,493,364,531)): frame('F',*a,130,3,4)
    for a in((810,321,848,383),(860,491,886,531)): frame('R',*a,221,3,4)
    for a in((1717,321,1756,383),(1679,491,1706,531)): frame('L',*a,221,3,4)
    for a in((1140,326,1177,385),(1140,481,1177,540)): frame('B',*a,130,3,4); shutters('B',a[0],a[1]-1,a[2],a[3]+1,130,24)
    relief('B',1345,325,1391,386,130,5)
    for v,o,l in(('F',130,((223,316,283,326),(224,386,280,394),(461,314,515,323),(345,313,410,324),(329,485,372,493),(330,531,372,539),(212,468,302,483),(214,484,228,583),(286,484,300,583))),('B',130,((1130,316,1185,325),(1130,386,1185,394),(1130,470,1185,480),(1131,541,1185,549),(1337,315,1398,325),(1338,386,1398,394),(1322,468,1411,482),(1324,483,1338,596),(1397,483,1411,596))),('R',221,((798,310,861,321),(799,384,861,393),(851,481,896,490),(851,531,896,539))),('L',221,((1705,310,1767,321),(1704,384,1766,393),(1670,481,1715,490),(1670,531,1715,539)))):
        for a in l: relief(v,*a,o,6)
    st=(395,540,411,556)
    for k in range(11): t=math.pi*(k+.5)/11; block(pt('F',461+58*math.cos(t),528-58*math.sin(t),1.32),(.17,.12,.17),st)
    for s in(-1,1):
        for q in range(4): block(pt('F',461+s*58,538+q*18.5,1.32),(.17,.12,.175),st)
    for i,w in enumerate((.92,.8)): block(((256-342)/100,-1.52+i*.1,Z(598-i*11)),(w,.42-i*.1,.11),(212,586,300,604))
    block(((1367-1284)/-100,1.4,Z(599)),(.72,.2,.08),(1322,597,1412,602))
    chimney(1.91,0,.44,230,133,chim,(1077,120,1113,130)); block((1.91,0,Z(127.5)),(.3,.3,.02),(430,560,490,580))

def house_merged():
    setup(325,810,1263,1713,588,(1055,365,1470,374))
    IMG[900:962,1200:1234]=IMG[96:158,1067:1101]; chim=(1202,904,1232,958)
    IMG[120:160,1060:1106]=IMG[120:160,1110:1156]; IMG[120:160,1420:1466]=IMG[120:160,1370:1416]
    P=[(0,125),(174,284)]
    body(213,153,283,376); body(210,150,376,480); body(205,147,480,588); gable(P,213,153,284); roof(P,229,(1041,1484,128,1037,1489,279)); barge(P,224,10,15,12); ridge(15,2.27,123,(1130,120,1158,126))
    # three front gables; the middle one is a bay down to the ground
    Q=[(0,170),(82,285)]; tile=(1120,1340,160,1115,1345,272)
    for x,yy,out in((-1.39,-1.18,157),(1.38,-1.18,157),(-.01,-1.26,178)):
        place(x,yy,True); hx=62 if out==157 else 70; roof(Q,hx,tile,8); barge(Q,hx-3,9,13,10); [block((-hx/100+(i+.5)*hx/250,0,Z(168)),(hx/260,.14,.1),(1130,120,1158,126)) for i in range(5)]; place()
        gable_at('F',325+x*100,Q,75,285,out,t=9); bar(pt('F',325+x*100,186,(out+3)/100),pt('F',325+x*100,276,(out+3)/100),.08,.08); bar(pt('F',325+x*100-52,241,(out+3)/100),pt('F',325+x*100+52,241,(out+3)/100),.07,.08); relief('F',325+x*100-74,274,325+x*100+74,284,out,6)
        for s in(-1,1): bar(pt('F',325+x*100+s*30,274,(out+2)/100),pt('F',325+x*100+s*3,243,(out+2)/100),.06,.07)
    c=324
    wall('F',247,283,401,480,178); wall('R',632,283,664,480,76,(634,283,656,480)); wall('L',1859,283,1891,480,78,(1868,283,1889,480))
    wall('F',255,480,393,588,166); wall('R',644,480,668,588,68,(646,480,663,588)); wall('L',1855,480,1879,588,70,(1859,480,1876,588)); x0,y0,x1,y1=WOOD
    quad([(a,-b,Z(480)) for a,b in((-.78,1.78),(.76,1.78),(.76,1.4),(-.78,1.4))],[(x0,y0),(x1,y0),(x1,y1),(x0,y1)])
    for y in(363,467): relief('F',245,y,403,y+13,178,6)
    for x in(254,394): relief('F',x-7,286,x+7,362,178,5); relief('F',x-7,378,x+7,466,178,5)
    for x in(262,386): bar(pt('F',x,512,1.66),pt('F',x,482,1.76),.1,.1)
    for v,h,o in(('F',213,153),('B',213,153),('R',153,213),('L',153,213)):
        k=C[v]; relief(v,k-h-2,363,k+h+2,376,o,6); relief(v,k-h+1,467,k+h-1,480,o-3,6); posts(v,(k-h+7,k+h-7),286,363,o,5,6); posts(v,(k-h+10,k+h-10),378,467,o-3,5,6); quoins(v,h-7,o-7,488,588,20,24,18,3)
        for i in range(9): x=k-h+18+i*(2*h-36)/8; bar(pt(v,x,382,(o-8)/100),pt(v,x,382,(o+3)/100),.1,.09); bar(pt(v,x,486,(o-12)/100),pt(v,x,486,o/100),.1,.09)
        if v in 'RL': relief(v,k-150,273,k+150,284,213,6)
    for v,xs in(('F',(169,446)),('B',(1130,1248,1379)),('R',(722,865)),('L',(1626,1769))):
        o=153 if v in 'FB' else 213
        for x in xs:
            for y,d in((294,0),(395,3),(504,7)):
                if x==1248 and y==504: continue
                frame(v,x,y,x+33,y+44,o-d,4,4); shutters(v,x,y-1,x+33,y+45,o-d,18)
                if y==504: relief(v,x-6,y+46,x+39,y+53,o-d,8); relief(v,x-6,y-8,x+39,y-1,o-d,7)
    for y in(294,395): frame('F',282,y,366,y+44,178,4,4)
    frame('R',786,203,836,246,213,4,5); frame('L',1688,203,1738,246,213,4,5)
    st=(284,530,294,546)
    for k in range(9): t=math.pi*(k+.5)/9; block(pt('F',324+36*math.cos(t),523-36*math.sin(t),1.68),(.13,.12,.135),st)
    for s in(-1,1):
        for q in range(3): block(pt('F',324+s*36,533+q*17,1.68),(.13,.12,.16),st)
    for i,wd in enumerate((.98,.84)): block((-.01,-1.86+i*.09,Z(584-i*7)),(wd,.4-i*.1,.08),(275,578,372,588))
    relief('B',1187,497,1244,505,146,7); relief('B',1187,505,1196,577,146,5); relief('B',1235,505,1244,577,146,5); block(((1215-1263)/-100,1.54,Z(583)),(.6,.24,.1),(1190,578,1242,587))
    for x in(-1.80,1.79): chimney(x,0,.34,200,100,chim,(1068,89,1100,97)); block((x,0,Z(94)),(.2,.2,.02),(300,520,302,522))

globals()[NAME]()
if NAME=='townhouse':
    GLASS+=[(328,540,434,610),(676,540,782,610),(1252,540,1358,612),(1697,540,1803,612),(295,200,341,249),(698,418,733,458),(829,418,863,458),(1616,418,1650,458),(1747,418,1782,458),(755,192,805,242),(1675,192,1725,242)]
# lit windows: only the bluish dark panes inside the window rectangles glow
GLOW=np.zeros_like(IMG)
for x0,y0,x1,y1 in [tuple(map(round,r)) for r in GLASS]:
    a=IMG[y0:y1,x0:x1].astype(int); k=(a[...,0]>=a[...,2]+4)&(a.max(2)<175); k=cv2.morphologyEx(k.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((4,4),np.uint8))>0; GLOW[y0:y1,x0:x1][k]=(70,165,255)
if NAME in('storehouse','house_arcade','house_old','house_merged'):   # spread paint over the background so edges show no pale line
    bg=np.zeros((IH+2,IW+2),np.uint8); cv2.floodFill(IMG.copy(),bg,(4,IH-4),0,(6,)*3,(6,)*3,4|cv2.FLOODFILL_MASK_ONLY|255<<8)
    bg=cv2.dilate((bg[1:-1,1:-1]>0).astype(np.uint8),np.ones((5,5),np.uint8)); _,lab=cv2.distanceTransformWithLabels(bg,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
    pal=np.zeros((lab.max()+1,3),np.uint8); pal[lab[bg==0]]=IMG[bg==0]; IMG[:]=pal[lab]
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
