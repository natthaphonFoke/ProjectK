"""Builds a rigged, animated villager from a character turnaround sheet and exports a GLB.
usage (repo root): python tools/blender/person.py [farmer|woodcutter|miner|hunter]
Body parts are lofted from the painted silhouettes; the front, back and side paintings are projected on them."""
import bpy, math, cv2, numpy as np, os, tempfile
from mathutils import Vector, Matrix
import sys
NAME=sys.argv[1] if len(sys.argv)>1 else 'farmer'
CF,GROUND,S=290,1037,0.95/890           # front view centre, ground row, units per pixel (0.95 tall)
SIDE=712                                 # body axis in the second view; fourth view = 2300-x, back view = 1444-x
def figure(img):
    """mask of everything the plain background cannot reach from the border"""
    bg=np.median(img[:60].reshape(-1,3),0); near=(np.abs(img.astype(int)-bg).max(2)<16).astype(np.uint8); h,w=near.shape
    ff=near.copy(); cv2.floodFill(ff,np.zeros((h+2,w+2),np.uint8),(5,5),2)
    n,lab,st,_=cv2.connectedComponentsWithStats((ff==1).astype(np.uint8),connectivity=4)   # background shut in between the boots or under an arm
    for i in range(1,n):
        if st[i,4]>900: ff[lab==i]=2
    return cv2.morphologyEx((ff!=2).astype(np.uint8),cv2.MORPH_OPEN,np.ones((3,3)))>0
IMG=cv2.imread('assets/incoming/G011-farmer.jpg'); IH,IW=IMG.shape[:2]; MASK=figure(IMG); BREAD=IMG[470:520,1040:1110].copy()
# Every other sheet is moved onto the farmer's: head top, scale, and the body axis in the front, second, back and fourth view.
# So one skeleton, one set of tools and one set of poses fit everybody. Tables below are pixels on the farmer's sheet.
SHEETS=dict(woodcutter=(118,.957,316,745,1154,1567),miner=(130,.978,320,760,1187,1609),hunter=(166,1.04,276,681,1053,1425))
if NAME in SHEETS:
    top,k,*axes=SHEETS[NAME]; src=cv2.imread('assets/incoming/G011-%s.jpg'%NAME); m=figure(src).astype(np.uint8)*255; rake=IMG[200:1037,1760:1925].copy(); rakem=MASK[200:1037,1760:1925].copy()
    IMG=np.full_like(IMG,220); MASK=np.zeros((IH,IW),bool)
    for x,(at,lo,hi) in zip(axes,((290,20,540),(712,541,850),(1154,880,1430),(1588,1450,1758))):
        M=np.float32([[k,0,at-x*k],[0,k,146-top*k]]); IMG[:,lo:hi]=cv2.warpAffine(src,M,(IW,IH),flags=cv2.INTER_AREA,borderValue=(220,)*3)[:,lo:hi]; MASK[:,lo:hi]=cv2.warpAffine(m,M,(IW,IH))[:,lo:hi]>127
    IMG[200:1037,1760:1925]=rake; MASK[200:1037,1760:1925]=rakem
FEM=NAME in('miner','hunter')
C=dict(torso=([283,300,318,560,632],[238,212,194,200,184],[346,368,387,384,397]),arm_in=[232,222,206,192,175],arm_out=[178,160,146,130],pouches=[(166,226,553,644)],legs=None,depth=None)
C.update(dict(farmer={},
 woodcutter=dict(torso=([283,300,318,560,632],[238,212,194,196,178],[346,368,388,386,402]),pouches=[(165,230,540,618)]),
 miner=dict(torso=([283,300,318,490,632],[242,214,199,214,190],[340,366,382,369,390]),pouches=[(158,212,542,642)],legs=(755,[(600,190,284,296,390),(747,182,264,319,393)])),
 hunter=dict(torso=([283,300,318,490,632],[238,215,208,214,198],[342,364,372,362,392]),arm_in=[232,222,208,190,165],arm_out=[157,143,132,114],pouches=[(178,225,514,585),(351,401,514,585)],
  legs=(852,[(600,198,286,296,390),(649,198,284,299,388),(701,197,275,313,384),(753,197,271,318,383),(795,200,263,320,385),(821,193,256,320,386),(852,185,261,318,396)])))[NAME])
# spread figure colours over the background so no grey shows at the edges
core=cv2.erode(MASK.astype(np.uint8),np.ones((5,5)))>0
_,lab=cv2.distanceTransformWithLabels((~core).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
pal=np.zeros((lab.max()+1,3),np.uint8); pal[lab[core]]=IMG[core]; TEX=pal[lab]; TEX[470:520,1930:2000]=BREAD
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.fps=24
V,F,UV,W=[],[],[],[]
def world(x,y,row): return ((x-CF)*S,-(y-SIDE)*S,(GROUND-row)*S)   # y = pixel in the second view, larger = further forward
def interp(tab,row,k): return float(np.interp(row,[t[0] for t in tab],[t[k] for t in tab]))
def loft(rows,xs,ys,weight,side,n=20,power=2.0,uvshift=0,caps=(.55,.55),flank=0):
    """xs(row), ys(row) -> extents in pixels; side: which painting covers the flanks ('R','L' or None), below row flank"""
    base=len(V); R=[]
    for i,row in enumerate(rows):
        x0,x1=xs(row); y0,y1=ys(row); k=caps[0] if i==0 else caps[1] if i==len(rows)-1 else 1
        cx,cy,a,b=(x0+x1)/2,(y0+y1)/2,(x1-x0)/2*k,(y1-y0)/2*k; R.append((cx,cy,a,b,row))
        for j in range(n):
            t=2*math.pi*j/n; c,s=math.cos(t),math.sin(t); e=2/power
            V.append(world(cx+a*abs(c)**e*(1 if c>=0 else -1),cy+b*abs(s)**e*(1 if s>=0 else -1),row)); W.append(weight(row,cx+a*c))
    def uv(i,j,view):
        cx,cy,a,b,row=R[i]; p=V[base+i*n+j%n]; x=p[0]/S+CF; y=-p[1]/S+SIDE; q=.9
        if view=='F': return(cx+(x-cx)*q,row)
        if view=='B': return(1444-(cx+(x-cx)*q),row)
        y=cy+(y-cy)*q-uvshift; return(y,row) if view=='R' else (2300-y,row)
    for i in range(len(rows)-1):
        for j in range(n):
            t=2*math.pi*(j+.5)/n; c,s=math.cos(t),math.sin(t)
            v='F' if s>0 else 'B'
            if side and rows[i]>=flank and abs(c)>.72 and (side=='both' or (c<0)==(side=='R')): v='R' if c<0 else 'L'
            F.append((base+i*n+j,base+i*n+(j+1)%n,base+(i+1)*n+(j+1)%n,base+(i+1)*n+j)); UV.append([uv(i,j,v),uv(i,j+1,v),uv(i+1,j+1,v),uv(i+1,j,v)])
    for i in(0,len(rows)-1):
        F.append(tuple(base+i*n+j for j in range(n))); UV.append([uv(i,j,'F') for j in range(n)])
def span(row,lo,hi):
    r=np.where(MASK[int(min(max(row,0),IH-1)),lo:hi])[0]; return (lo+r.min(),lo+r.max()) if len(r) else ((lo+hi)/2-2,(lo+hi)/2+2)
def smooth(rows,f,k=2):
    a=np.array([f(r) for r in rows],float); b=np.array([a[max(0,i-k):i+k+1].mean(0) for i in range(len(a))]); return lambda r:tuple(np.interp(r,rows,b[:,j]) for j in(0,1))
def mix(v,a,b): return min(1,max(0,(v-a)/(b-a)))
rng=lambda a,b,s:list(range(a,b,s))+[b]
# legs and boots
LEG=[(600,648,768),(700,650,768),(760,646,762),(820,637,745),(862,632,736),(880,630,720),(905,638,716),(950,641,713),(985,640,732),(1008,640,764),(1025,640,775),(1036,640,775)]
for side,lo,hi in(('R',140,291),('L',291,440)):
    rows=rng(600,1036,12); top=(190,287) if side=='R' else (293,390)
    def f(r,top=top,lo=lo,hi=hi,o=1 if side=='R' else 3):
        if C['legs'] and r<C['legs'][0]: return interp(C['legs'][1],r,o),interp(C['legs'][1],r,o+1)
        return top if r<668 else span(r,lo,hi)
    xs=smooth(rows,f,1)
    def wl(row,x,side=side):
        k=mix(row,775,825); return {'thigh'+side:1-k,'shin'+side:k}
    loft(rows,xs,lambda r:(interp(LEG,r,1)+14,interp(LEG,r,2)+14),wl,side,20,2.3,14,(.6,.97),705)   # above row 705 a hand is painted over the leg
# torso with shirt hem
TOR=[(283,668,742),(300,652,758),(330,634,768),(360,628,777),(420,628,786),(480,638,789),(530,642,784),(575,632,788),(632,622,791)]
rows=rng(283,632,10)
if NAME!='farmer':   # depth from the second view, with a little less behind than a cloak would give
    TOR=[(r,max(a+(4 if FEM else 0),span(r,560,840)[0]),min(b+4,max(b-14,span(r,560,840)[1]))) for r,a,b in TOR]
def tx(r):
    a,b=span(r,60,520); lo=np.interp(r,C['torso'][0],C['torso'][1]); hi=np.interp(r,C['torso'][0],C['torso'][2]); return(max(a,lo),min(b,hi))
def wt(row,x):
    k=mix(row,545,632)*.55; h=mix(row,480,560); s=1 if x<CF else 0; c=mix(abs(x-CF),0,50)*.5+.5
    return {'spine':(1-h),'hips':h*(1-k),'thighR':h*k*(c if s else 1-c),'thighL':h*k*(1-c if s else c)}
loft(rows,smooth(rows,tx,1),lambda r:(interp(TOR,r,1),interp(TOR,r,2)),wt,None,28,2.4,0,(.8,.9))
# arms: rolled sleeve, forearm, hand
ARM=[(300,630,698),(350,620,695),(420,616,692),(480,614,694),(512,622,695),(530,638,690),(580,664,712),(620,676,738),(655,682,736),(668,690,730)]
for side in 'RL':
    rows=rng(306,666,9)
    def ax(r,side=side):
        a,b=span(r,40,540); inner=np.interp(r,[306,330,400,470,500],C['arm_in'])
        if r<505: e=(a,max(inner,a+30))
        else: e=span(r,40,int(np.interp(r,[505,535,560,600],C['arm_out'])))
        if side=='L':
            inner=580-inner; e=(min(inner,b-30),b) if r<505 else span(r,420 if NAME!='hunter' else 580-int(np.interp(r,[505,535,560,600],C['arm_out'])),540)
        return e
    def wa(row,x,side=side):
        k=mix(row,478,520); s=1-mix(row,306,350); return {'spine':s*.4*(1-k),'arm'+side:(1-s*.4)*(1-k),'fore'+side:k}
    loft(rows,smooth(rows,ax,1),lambda r:(interp(ARM,r,1),interp(ARM,r,2)),wa,side,16,2.1,0,(.7,.5))
# neck and head
rows=rng(262,312,10); loft(rows,lambda r:(264,316) if FEM else (257,322),lambda r:(676,734 if FEM else 744),lambda r,x:{'head':1-mix(r,275,300),'spine':mix(r,275,300)},'both',16,2,0,(1,1))
rows=rng(146,290,8)
hx=smooth(rows,lambda r:(max(span(r,215,365)[0],227),min(span(r,215,365)[1],355)) if NAME=='hunter' else span(r,215,365 if NAME!='miner' or r<235 else 352) if r<272 else (290-np.interp(r,[272,290],[38,20]),290+np.interp(r,[272,290],[38,20])),1)
def hy(r):
    if NAME=='hunter': a,b=span(r,560,830); return max(a,np.interp(r,[146,262,290],[600,612,640])),min(b,np.interp(r,[146,255,272,290],[790,768,752,728]))
    a,b=span(r,640,800); a=max(a,np.interp(r,[146,262,275,290],[640,662,690,712])); return(a,min(b,np.interp(r,[146,200,290],[790,768,764])))
loft(rows,hx,smooth(rows,hy,1),lambda r,x:{'head':1},'both',28,2.15,0,(.45,.6))
NOSE=0 if NAME=='farmer' else max(span(r,640,800)[1] for r in range(225,256))-776
loft(rng(218,248,6),lambda r:(290-np.interp(r,[218,240,248],[4,10,7]),290+np.interp(r,[218,240,248],[4,10,7])),lambda r:(750+NOSE,np.interp(r,[218,240,248],[767,778,770])+NOSE),lambda r,x:{'head':1},None,8,2,0,(.5,.6))
# ears, pouch
if not FEM:
  for s in(-1,1): loft(rng(212,246,6),lambda r,s=s:(290+s*47-6,290+s*47+6),lambda r:(702,720),lambda r,x:{'head':1},'both',8,2,0,(.5,.5))
for x0,x1,r0,r1 in C['pouches']: loft(rng(r0,r1,9),lambda r:(x0,x1),lambda r:(664 if x0<290 else 690,742 if x0<290 else 778),lambda r,x:{'hips':1},None,14,3.2,0,(.85,.8))
def swing(row,x,most):
    """cloth hangs from the hips and is pushed by the thighs"""
    k=mix(row,540,720)*most; c=mix(x,220,360); return {'hips':1-k,'thighR':k*(1-c),'thighL':k*c}
if NAME=='miner':
    ap=[(505,212,368,712,794),(560,196,384,704,798),(640,184,391,700,800),(745,170,393,700,804)]
    loft(rng(505,745,20),lambda r:(interp(ap,r,1),interp(ap,r,2)),lambda r:(interp(ap,r,3),interp(ap,r,4)),lambda r,x:swing(r,x,.75),'both',24,2.6,0,(.96,1))
    loft(rng(256,404,10),lambda r:(341-np.interp(r,[256,300,380,404],[10,14,14,5]),341+np.interp(r,[256,300,380,404],[10,14,14,5])),lambda r:np.interp(r,[256,300,340,404],[715,752,770,778])+np.array([0,24]),lambda r,x:{'spine':1},None,8,2,0,(.6,.5))
def pipe(a,b,r0,r1,uv,weight,n=10):
    a,b=Vector(a),Vector(b); d=(b-a).normalized(); s=d.cross(Vector((1,0,0)) if weight=={'tool':1} else Vector((0,1,0))).normalized(); u=s.cross(d); o=len(V); x0,y0,x1,y1=uv; at=lambda k:x0+(x1-x0)*abs((k%n)*2/n-1)
    for p,r in((a,r0),(b,r1)):
        for k in range(n): t=2*math.pi*k/n; V.append(tuple(p+(s*math.cos(t)+u*math.sin(t))*r)); W.append(weight)
    for k in range(n): j=(k+1)%n; F.append((o+k,o+j,o+n+j,o+n+k)); UV.append([(at(k),y1),(at(k+1),y1),(at(k+1),y0),(at(k),y0)])
    F.append(tuple(o+n+k for k in range(n))); UV.append([(x0+(x1-x0)*.5,y0+4)]*n)
if NAME=='hunter':
    # cloak: an open sheet behind the shoulders, painted with the back view
    CL=[(300,62,636,722),(322,94,598,722),(360,112,588,706),(420,128,586,690),(520,146,580,676),(640,154,566,664),(740,162,552,652),(838,166,540,640)]; rows=rng(300,838,20); n=22; o=len(V)
    for r in rows:
        w,yb,yc=[interp(CL,r,k) for k in(1,2,3)]
        for k in range(n+1):
            t=math.radians(-90+180*k/n); a,b=math.sin(t),math.cos(t); a,b=[math.copysign(abs(v)**(2/2.7),v) for v in(a,b)]; f=mix(r,420,838)*5*math.sin(k*2.1)
            V.append(world(290+w*a,yc-(yc-yb)*b-f,r)); h=mix(r,430,640); q=swing(r,290+w*a,.22); W.append({'spine':1-h*.75,**{g:v*h*.75 for g,v in q.items()}})
    for i in range(len(rows)-1):
        for k in range(n):
            u=lambda i,k:(1154-interp(CL,rows[i],1)*float(np.interp(rows[i],[330,440,620,700],[.97,.84,.84,.94]))*math.copysign(abs(math.sin(math.radians(-90+180*k/n)))**.9,k-n/2),rows[i]-(3 if i==len(rows)-1 else 0)); F.append((o+i*(n+1)+k,o+i*(n+1)+k+1,o+(i+1)*(n+1)+k+1,o+(i+1)*(n+1)+k)); UV.append([u(i,k),u(i,k+1),u(i+1,k+1),u(i+1,k)])
    hood=[(276,240,340,640,728),(288,220,360,602,744),(304,208,372,592,752),(326,200,380,600,756)]
    loft(rng(276,326,10),lambda r:(interp(hood,r,1),interp(hood,r,2)),lambda r:(interp(hood,r,3),interp(hood,r,4)),lambda r,x:{'spine':1},'both',24,2.3,0,(.85,.9))
    loft(rng(296,378,12),lambda r:(290-np.interp(r,[296,340,378],[62,54,14]),290+np.interp(r,[296,340,378],[62,54,14])),lambda r:(np.interp(r,[296,340,378],[584,574,586]),640),lambda r,x:{'spine':1},None,16,2.2,0,(.8,.8))
    # quiver across the back, painted from the drawing beside the figure
    TEX[4:104,1200:1270]=cv2.resize(src[520:730,1834:1886],(70,100),interpolation=cv2.INTER_AREA); TEX[4:104,1280:1310]=cv2.resize(src[440:478,1845:1857],(30,100),interpolation=cv2.INTER_AREA)
    lo,up=Vector(world(262,556,560)),Vector(world(340,560,322)); d=(up-lo).normalized(); pipe(lo,up,.036,.046,(1200,4,1270,104),{'spine':1})
    for i in range(5): a=i*1.257; e=up+Vector((math.cos(a),math.sin(a),0))*.024; pipe(e,e+d*(.075+.012*(i%3)),.004,.004,(1828,320,1838,900),{'spine':1},4); pipe(e+d*.04,e+d*(.09+.012*(i%3)),.013,.009,(1280,4,1310,104),{'spine':1},4)
PARTS={'body':(0,len(V))}
# the tools, all in one frame; the rake is modelled around its lower grip: pole along +Z, teeth pointing to -Y
def box(c,s,uv):
    b=len(V)
    for x in(-1,1):
        for y in(-1,1):
            for z in(-1,1): V.append((c[0]+x*s[0]/2,c[1]+y*s[1]/2,c[2]+z*s[2]/2)); W.append({'tool':1})
    for f in((0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)): F.append(tuple(b+i for i in f)); UV.append([(uv[0],uv[3]),(uv[2],uv[3]),(uv[2],uv[1]),(uv[0],uv[1])])
pole=(1828,320,1838,1000); iron=(1770,222,1820,232); plain=(1796,226,1800,229); L=.86
box((0,0,L/2),(.018,.018,L),pole); box((0,0,.045),(.026,.026,.09),(1829,250,1841,300)); box((0,0,0),(.2,.022,.022),iron)
for i in range(8): box((-.0875+i*.025,-.03,-.008),(.007,.055,.009),iron)
def part(name): PARTS[name]=(max(b for a,b in PARTS.values()),len(V))
part('rake')
box((0,0,.27),(.022,.03,.6),pole)
def wedge(rows,uv):
    """blade seen from the side: (y, z from, z to, thickness)"""
    o=len(V); x0,y0,x1,y1=uv
    for y,a,b,t in rows:
        for x,z in((-t,a),(t,a),(t,b),(-t,b)): V.append((x/2,y,z)); W.append({'tool':1})
    for i in range(len(rows)-1):
        for k in range(4): j=(k+1)%4; F.append((o+4*i+k,o+4*i+j,o+4*i+4+j,o+4*i+4+k)); UV.append([(x0,y0),(x1,y0),(x1,y1),(x0,y1)])
    for i in(0,len(rows)-1): F.append(tuple(o+4*i+k for k in range(4))); UV.append([(x0,y0),(x1,y0),(x1,y1),(x0,y1)])
wedge([(.02,-.034,.034,.03),(-.03,-.032,.036,.026),(-.07,-.036,.055,.016),(-.115,-.045,.085,.003)],plain)
box((0,.025,0),(.032,.03,.06),iron); part('axe')
box((0,0,.27),(.022,.03,.6),pole); box((0,0,0),(.034,.08,.045),iron)
for d in(-1,1): wedge([(d*y,z-h,z+h,t) for y,z,h,t in((.03,0,.021,.028),(.09,.007,.016,.02),(.15,.026,.01,.013),(.195,.048,.002,.004))],plain)
part('pick')
for k in range(-6,6): p=lambda k:(0,-.10*(1-(k/6)**2)+.10,.4+k*.045); r=lambda k:.012-.0065*(k/6)**2; pipe(p(k),p(k+1),r(k),r(k+1),(1828,320,1838,420),{'tool':1},6)
box((0,.1,.4),(.003,.003,.54),iron); part('bow')
box((0,-.02,0),(.075,.05,.05),(1930,470,2000,520)); part('bread')
def egg(c,r,uv,lat=6,lon=10,z0=-1,z1=1):
    """ellipsoid, or a slice of one, painted with one small rectangle"""
    b=len(V); x0,y0,x1,y1=uv
    for i in range(lat+1):
        z=z0+(z1-z0)*i/lat; q=math.sqrt(max(0,1-z*z))
        for j in range(lon): a=2*math.pi*j/lon; V.append((c[0]+r[0]*q*math.cos(a),c[1]+r[1]*q*math.sin(a),c[2]+r[2]*z)); W.append({'tool':1})
    for i in range(lat):
        for j in range(lon):
            k=(j+1)%lon; F.append((b+i*lon+j,b+i*lon+k,b+i*lon+lon+k,b+i*lon+lon+j)); UV.append([(x0,y1),(x1,y1),(x1,y0),(x0,y0)])
    for i in(0,lat): F.append(tuple(b+i*lon+j for j in range(lon))); UV.append([(x0+(x1-x0)*(j%2),y0) for j in range(lon)])
bread=(1930,470,2000,520)
egg((0,0,0),(.07,.07,.06),pole,4,10,-.9,.1); egg((0,0,.0),(.058,.058,.012),bread,2,10); part('bowl')
box((0,0,.2),(.016,.016,.4),pole); egg((0,0,0),(.032,.032,.025),pole,3,8); part('ladle')
egg((0,.02,0),(.088,.055,.115),pole,6,10); box((0,-.012,.2),(.03,.018,.22),(1829,250,1841,300)); box((0,.012,.325),(.036,.018,.06),pole); box((0,-.035,-.0),(.05,.006,.05),iron)
for k in(-1,0,1): box((k*.008,-.034,.1),(.002,.002,.36),bread)
part('lute')

def mesh(name,a,b):
    fs=[(f,u) for f,u in zip(F,UV) if a<=f[0]<b]
    me=bpy.data.meshes.new(name); me.from_pydata(V[a:b],[],[tuple(i-a for i in f) for f,_ in fs]); l=me.uv_layers.new(name='UVMap'); i=0
    for _,u in fs:
        for x,y in u: l.data[i].uv=(x/IW,1-y/IH); i+=1
    import bmesh
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    if name=='body': me.polygons.foreach_set('use_smooth',[len(p.vertices)==4 for p in me.polygons])
    return me
OBS={}
for k,(a,b) in PARTS.items(): OBS[k]=bpy.data.objects.new(k,mesh(k,a,b)); sc.collection.objects.link(OBS[k])
p=os.path.join(tempfile.mkdtemp(),NAME+'.png'); cv2.imwrite(p,TEX)
mt=bpy.data.materials.new(NAME); mt.use_nodes=True; n=mt.node_tree.nodes; t=n.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(p)
b=[k for k in n if k.type=='BSDF_PRINCIPLED'][0]; mt.node_tree.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.95
for o in OBS.values(): o.data.materials.append(mt)
# skeleton
ad=bpy.data.armatures.new('rig'); rig=bpy.data.objects.new('rig',ad); sc.collection.objects.link(rig); bpy.context.view_layer.objects.active=rig; bpy.ops.object.mode_set(mode='EDIT')
J=dict(hips=((290,712,610),(290,712,540),None),spine=((290,712,540),(290,708,300),'hips'),head=((290,712,285),(290,712,150),'spine'))
for s,d in(('R',-1),('L',1)):
    J['arm'+s]=((290+d*106,668,330),(290+d*150,656,500),'spine'); J['fore'+s]=((290+d*150,656,500),(290+d*213,708,630),'arm'+s)
    J['thigh'+s]=((290+d*52,720,630),(290+d*68,712,800),'hips'); J['shin'+s]=((290+d*68,712,800),(290+d*88,692,1000),'thigh'+s)
for k,(a,c,par) in J.items():
    e=ad.edit_bones.new(k); e.head=world(*a); e.tail=world(*c); e.parent=ad.edit_bones[par] if par else None
e=ad.edit_bones.new('tool'); e.head=(0,0,0); e.tail=(0,0,.2)
bpy.ops.object.mode_set(mode='OBJECT')
for n,ob in OBS.items():
    for k in ad.bones.keys(): ob.vertex_groups.new(name=k)
    a,b=PARTS[n]
    for i in range(a,b):
        for k,v in W[i].items():
            if v>0.001: ob.vertex_groups[k].add([i-a],v,'REPLACE')
    ob.parent=rig; md=ob.modifiers.new('a','ARMATURE'); md.object=rig
# animation: rotations are given around world axes in the rest pose
X,Y,Zx=Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1)); PB=rig.pose.bones
def turn(name,*rots):
    q=Matrix.Identity(3)
    for ax,deg in rots: q=Matrix.Rotation(math.radians(deg),3,ax)@q
    r=ad.bones[name].matrix_local.to_3x3(); PB[name].rotation_mode='QUATERNION'; PB[name].rotation_quaternion=(r.inverted()@q@r).to_quaternion()
def put_tool(m): bpy.context.view_layer.update(); PB['tool'].matrix=m@ad.bones['tool'].matrix_local
def hand(s): bpy.context.view_layer.update(); b=PB['fore'+s]; return b.head.lerp(b.tail,1.0)
def key(f):
    for b in PB:
        b.keyframe_insert('rotation_quaternion',frame=f); b.keyframe_insert('location',frame=f)
def action(name,frames,pose,step=2):
    a=bpy.data.actions.new(name); rig.animation_data_create(); rig.animation_data.action=a
    for f in range(0,frames+1,step):
        for b in PB: b.rotation_mode='QUATERNION'; b.rotation_quaternion=(1,0,0,0); b.location=(0,0,0)
        pose(f/frames); bpy.context.view_layer.update(); key(f)
    tr=rig.animation_data.nla_tracks.new(); tr.name=name; tr.strips.new(name,0,a); rig.animation_data.action=None
DOWN=33   # brings the arms from the drawn A-pose to the sides
def hip_drop(z): PB['hips'].location=ad.bones['hips'].matrix_local.to_3x3().inverted()@Vector((0,0,z))
def upright_tool():   # carried in the right hand like a staff
    h=hand('R'); put_tool(Matrix.Translation(Vector((h.x-.012,h.y-.02,1.0)))@Matrix.Rotation(math.pi,4,'Y')@Matrix.Rotation(0,4,'Z'))
def idle(t):
    s=math.sin(2*math.pi*t); turn('spine',(X,.8*s)); turn('head',(X,-.8*s),(Zx,5*math.sin(2*math.pi*t)))
    turn('armR',(Y,-DOWN+10),(X,-14)); turn('foreR',(X,-48)); turn('armL',(Y,DOWN+s)); turn('foreL',(X,-8)); upright_tool()
def walk(t):
    a=2*math.pi*t; s=math.sin(a)
    for k,d in(('R',1),('L',-1)):
        turn('thigh'+k,(X,-27*s*d)); turn('shin'+k,(X,8+44*max(0,math.cos(a)*d)))
    hip_drop(-.012+.012*math.cos(2*a)); turn('spine',(X,4),(Zx,5*s)); turn('head',(X,-3),(Zx,-5*s))
    turn('armL',(Y,DOWN),(X,-24*s)); turn('foreL',(X,-16-8*s)); turn('armR',(Y,-DOWN+10),(X,-14+4*s)); turn('foreR',(X,-48)); upright_tool()
def work(t):
    s=.5-.5*math.cos(2*math.pi*t)      # 0 = reaching out, 1 = pulled in
    turn('spine',(X,22-12*s)); turn('head',(X,2)); turn('thighL',(X,-16)); turn('shinL',(X,10)); turn('thighR',(X,12)); turn('shinR',(X,6)); hip_drop(-.025)
    g=Vector((.27,-.45+.09*s,.03)); up=(Vector((-.05,-.12+.03*s,.7))-g).normalized()
    x=X-up*up.x; x.normalize(); y=up.cross(x); put_tool(Matrix.Translation(g)@Matrix((x,y,up)).transposed().to_4x4())
    reach('R',g+up*.66,(-DOWN+14,-30,-70,35)); reach('L',g+up*.52,(DOWN-14,-50,-40,-35))
LAST={}
def reach(k,goal,start):
    """bend one arm until its hand is on the goal"""
    rest=start; a=list(LAST.get(k,start))
    def cost(v):
        turn('arm'+k,(X,v[1]),(Y,v[0])); turn('fore'+k,(X,v[2]),(Zx,v[3])); d=1 if k=='L' else -1; return (hand(k)-goal).length+.0002*sum(abs(p-q) for p,q in zip(v,rest))+(1 if v[2]>-3 or v[2]<-125 or v[0]*d>24 or v[0]*d<-25 or abs(v[3])>75 else 0)
    best=cost(a); d=16
    while d>.5:
        better=False
        for i in range(4):
            for e in(d,-d):
                b=a[:]; b[i]+=e; c=cost(b)
                if c<best-1e-6: a,best,better=b,c,True
        if not better: d/=2
    cost(a); LAST[k]=a; m=(hand(k)-goal).length; WORST[0]=max(WORST[0],m); print('  hand',k,[round(v) for v in a],[round(v,2) for v in goal],[round(v,2) for v in PB['arm'+k].head],round(m,3)) if os.environ.get('DEBUG') else None
WORST=[0]
def hold(g,up):
    """put the tool with its head at g and its handle towards up"""
    up=up.normalized(); x=X-up*up.x; x.normalize(); put_tool(Matrix.Translation(g)@Matrix((x,up.cross(x),up)).transposed().to_4x4()); return up
def chop(t):
    k=np.interp(t,[0,.12,.55,.62,.8,1],[1,1,1,0,0,1]) if t<.62 else np.interp(t,[.62,.74,1],[0,0,1]); k=float(k); k=k*k*(3-2*k)   # 1 = raised, 0 = struck
    turn('spine',(X,20-22*k),(Zx,-6*k)); turn('head',(X,4*k)); turn('thighL',(X,-20)); turn('shinL',(X,14)); turn('thighR',(X,12)); turn('shinR',(X,8)); hip_drop(-.02)
    h=Vector((.0,-.27+.07*k,.47+.24*k)); a=math.radians(-18+128*k); d=Vector((0,-math.cos(a),math.sin(a))); g=h+d*.33; up=hold(g,-d)
    reach('R',g+up*.27,(-DOWN+14,-30,-70,35)); reach('L',g+up*.45,(DOWN-14,-50,-40,-35))
def shoot(t):
    k=float(np.interp(t,[0,.35,.6,.65,1],[0,1,1,0,0]))
    turn('spine',(Zx,-38)); turn('head',(Zx,38)); turn('thighL',(X,-14)); turn('shinL',(X,8)); turn('thighR',(X,14)); turn('shinR',(X,6)); hip_drop(-.012)
    c=Vector((.03,-.36,.72)); put_tool(Matrix.Translation(c-Vector((0,0,.4)))); reach('L',c,(DOWN-14,-60,-12,-20)); reach('R',Vector((-.03,-.27+.12*k,.73)),(-DOWN+14,-50,-80,35))
def eat(t):
    k=.5-.5*math.cos(2*math.pi*t); turn('head',(X,8*k)); turn('armL',(Y,DOWN)); turn('foreL',(X,-8)); reach('R',Vector((-.05,-.2+.04*k,.6+.17*k)),(-DOWN+14,-30,-90,35))
    h=hand('R'); put_tool(Matrix.Translation(h+Vector((.01,-.02,.02))))
SEAT=-.18
def legs(lean=0):
    hip_drop(SEAT); turn('spine',(X,6+lean))
    for k,d in(('R',-1),('L',1)): turn('thigh'+k,(X,-84),(Zx,7*d)); turn('shin'+k,(X,80))
def rest_hand(k,dz=0): d=1 if k=='L' else -1; reach(k,Vector((d*.1,-.2,.315+dz)),(d*(DOWN-14),-30,-60,-35*d))
def sit(t):
    s=math.sin(2*math.pi*t); legs(1.5*s); turn('head',(X,-3+2*s),(Zx,16*math.sin(2*math.pi*t)))
    g=max(0,math.sin(4*math.pi*t))*(1 if t<.5 else 0); reach('R',Vector((-.1,-.2-.03*g,.315+.12*g)),(-DOWN+14,-30,-60,35)); rest_hand('L')
def sing(t):
    s=math.sin(2*math.pi*t); c=abs(math.cos(2*math.pi*t)); legs(-4); turn('spine',(X,2),(Y,7*s)); turn('head',(X,-10),(Y,5*s))
    for k,d in(('R',-1),('L',1)): reach(k,Vector((d*(.025+.09*c)+.05*s,-.24,.5)),(d*(DOWN-14),-50,-60,-35*d))
def play(t):
    s=math.sin(2*math.pi*t); st=math.sin(8*math.pi*t); legs(0); turn('head',(X,6+3*s),(Zx,-8)); g=Vector((-.03,-.175,.44)); up=Vector((.8,-.1,.42)).normalized(); x=Vector((0,1,0)).cross(up).normalized(); put_tool(Matrix.Translation(g)@Matrix((x,up.cross(x),up)).transposed().to_4x4())
    reach('R',g+Vector((-.01,-.06,.03*st)),(-DOWN+14,-40,-80,50)); reach('L',g+up*(.24+.02*s)+Vector((0,-.02,-.01)),(DOWN-14,-40,-70,-35))
def supper(t):
    k=.5-.5*math.cos(2*math.pi*t); legs(2); turn('head',(X,10-6*k)); b=Vector((.05,-.21,.43)); put_tool(Matrix.Translation(b+Vector((0,-.01,.05)))); reach('L',b,(DOWN-14,-50,-70,-45)); reach('R',Vector((-.03,-.22+.03*k,.5+.13*k)),(-DOWN+14,-50,-90,45))
def cook(t):
    a=2*math.pi*t; turn('spine',(X,14)); turn('head',(X,6)); turn('thighL',(X,-10)); turn('shinL',(X,6)); turn('thighR',(X,8)); turn('shinR',(X,4)); hip_drop(-.01)
    g=Vector((.05*math.cos(a),-.46+.04*math.sin(a),.4)); h=Vector((-.03,-.3,.68)); up=hold(g,h-g); reach('R',g+up*.36,(-DOWN+14,-40,-60,35)); turn('armL',(Y,DOWN-6)); turn('foreL',(X,-14))
action('idle',48,idle,4); action('walk',24,walk); action('work',36,work); LAST.clear(); action('chop',30,chop,1); LAST.clear(); action('shoot',48,shoot); LAST.clear(); action('eat',24,eat)
for n,l,f in(('sit',96,sit),('sing',48,sing),('play',48,play),('supper',36,supper),('cook',36,cook)): LAST.clear(); action(n,l,f)
for b in PB: b.rotation_quaternion=(1,0,0,0); b.location=(0,0,0)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/%s.glb'%NAME),export_image_format='JPEG',export_animation_mode='NLA_TRACKS',export_force_sampling=True)
print(NAME,'faces',len(F),'worst hand miss',round(WORST[0],3))
