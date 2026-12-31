"""กำแพงด้านหน้า 3 เลเวลตามภาพที่เจ้าของเลือก (T119, assets/incoming/G020-level*.png) เจ้าของเลือกแล้ว
1 ไม้ 2 ไม้ผสมหิน 3 หิน แต่ละเลเวลมี w<เลเวล>_wall (หนึ่งช่อง) _gate _look (หอคอยสังเกต) _archer (หอธนู) ด้านนอกเมืองหันไปทาง -Y
บานประตูแยกเป็น w<เลเวล>_shut (ปิด) _open (เปิด) และ _broken (พัง) เกมสลับเอง (view3d/rampart_model.gd)
รัน: python tools/blender/walls.py [ไฟล์ออก.glb] ไม่ใส่ชื่อคือเขียนลงเกม หินแต่ละก้อนเบาลงและตัดด้านที่ฝังในกำแพงออก"""
import math, os, random, sys
import bpy
import dabs, levels as L
from levels import V, bush, cone, hip, roof, gab, puff, berry, dabs, long
from wall_ideas import archway, lamp, beacon, pennant as _pennant
pennant=dabs.unseen(_pennant)
L.M.clear(); model=L.model; STONE_BALL=(dabs.ICO1[0],dabs.ICO1[1]); Q=random.Random(23); TAU=math.tau; Z=V(0,0,1); U=Q.uniform
# ---------- small parts
def rubble(h,x0,x1,y0,y1,z,taper=.0,sides=(0,1,3),big=.21,top=True):
    """a fieldstone wall of single rounded stones"""
    h.stone_box(x0+.05,x1-.05,y0+.05,y1-.05,0,z-.03,'stone',0,None)
    for k,w in enumerate(h.sides(x0,x1,y0,y1,0)):
        if k not in sides: continue
        n=max(2,round(z/(big*1.35))); m=max(2,round(w.L/(big*2.0)))
        for j in range(n):
            for i in range(m+(j%2)):
                u=w.L*(i+.5-(j%2)*.5)/m; u=min(max(u,.10),w.L-.10); v=z*(j+.5)/n; c=w.at(u+U(-.04,.04),v+U(-.02,.02),-.05-taper*v); a=w.L/m*.56*U(.86,1.04); b=z/n*.60*U(.88,1.06); t=U(.80,1.16)
                r=(a if abs(w.d.x)>.5 else .11,a if abs(w.d.y)>.5 else .11,b); h.solid(tuple(c),r,'sand' if Q.random()<.50 else 'stone',lambda d,t=t:(.74+.22*d.z)*t,shell(k,STONE_BALL),.10)
    if top:
        n=max(2,round((x1-x0)/.34)); [h.solid((x0+(x1-x0)*(i+.5)/n,(y0+y1)/2+U(-.05,.05),z-.02),((x1-x0)/n*.56,(y1-y0)*.52,.10),'stone',lambda d:.86+.24*d.z,STONE_BALL,.08) for i in range(n)]
def shell(side,ico):
    """the half of a stone that shows outside a wall"""
    d=((0,-1),(1,0),(0,1),(-1,0))[side]; vs,fs=ico; return vs,[f for f in fs if sum(vs[i].x*d[0]+vs[i].y*d[1] for i in f)/len(f)>-.12]
def moss(h,x0,x1,y,z,n=5,r=.12): [puff(h,(U(x0,x1),y+U(-.05,.05),z+U(-.03,.03)),r*U(.7,1.25),'leaf',14,.075,.55) for _ in range(n)]
def flowers(h,x0,x1,y=-.6,n=6): [bush(h,x0+(x1-x0)*(i+Q.random())/n,y-U(0,.3),U(.12,.24),Q.choice((0,8,10)),Q.choice(('bloom','gold','plaster','cloth'))) for i in range(n)]
def log(h,x,y,z0,z,r=.13,tip=True):
    a,b=V(x,y,z0),V(x+U(-.02,.02),y,z); h.limb([a,b],[r,r*.92],'timber' if Q.random()<.4 else 'plank',9,U(.86,1.06))
    if tip: h.limb([b,b+Z*r*2.3],[r*.92,.012],'plank',9,1.42)
def straps(h,x0,x1,y,z): h.bar((x0,y,z),(x1,y,z),.028,'iron',1.1); [h.solid((x0+(x1-x0)*t,y-.02,z),(.035,.03,.035),'iron',lambda d:1.1) for t in(.15,.5,.85)]
def doors(h,w,zs,rise,y,planks=5):
    """two shut leaves under an arch, iron straps and rings"""
    for e in(-1,1):
        for i in range(planks):
            x=(i+.5)/planks; H=zs+rise*math.sqrt(max(0,1-(x)**2)); h.block((e*w*x,y,.03),(w/planks-.014,.09,H-.05),'door',0,U(.98,1.22))
        for z in(.35,zs*.62+.32,zs+.10): straps(h,e*w*.95,e*w*.30,y-.06,z)
        c=V(e*.17,y-.09,zs*.72); [h.bar(c+V(.09*math.cos(TAU*k/8),0,.09*math.sin(TAU*k/8)),c+V(.09*math.cos(TAU*(k+1)/8),0,.09*math.sin(TAU*(k+1)/8)),.018,'iron',1.2) for k in range(8)]
def corbels(h,w,z,out=.16,step=.34,color='sand'):
    n=max(2,round(w.L/step)); [h.slab(w,w.L*(i+.5)/n-.07,w.L*(i+.5)/n+.07,z-.18,z,-.02,out,color,U(.9,1.05)) for i in range(n)]
def crenels(h,x0,x1,y0,y1,z,sides=(0,1,2,3),step=.50,t=.16,H=.30,color='sand'):
    for k,w in enumerate(h.sides(x0,x1,y0,y1,z)):
        if k not in sides: continue
        h.slab(w,0,w.L,0,.12,-t,0,color,.98); n=max(2,round(w.L/step))
        for i in range(n): u=w.L*(i+.5)/n; h.slab(w,u-w.L/n*.31,u+w.L/n*.31,.12,.12+H,-t,0,color,U(.93,1.07)); h.slab(w,u-w.L/n*.35,u+w.L/n*.35,.12+H,.17+H,-t-.025,.03,'stone',1.05)
def buttress(h,x,y,z,w=.36,d=.40):
    h.stone_box(x-w/2,x+w/2,y-d,y,0,z*.55,'sand',4,None,.0); h.stone_box(x-w/2+.03,x+w/2-.03,y-d*.68,y,z*.55,z,'sand',3)
    for a,b,c,e in((w/2,d,z*.55,.10),(w/2-.03,d*.68,z,.22)): h.quad([V(x-a-.02,y-b-.02,c),V(x+a+.02,y-b-.02,c),V(x+a+.02,y,c+e),V(x-a-.02,y,c+e)],'stone',1.06,V(0,-.6,.8)); [h.face([V(x+s*a,y-b,c),V(x+s*a,y,c+e),V(x+s*a,y,c)],'sand',.9,V(s,0,0)) for s in(-1,1)]
@dabs.unseen
def flag(h,x,y,z,w=.40,l=1.0,cols=('shutter',),emblem=True):
    """a long banner with a split tail on a pole"""
    n=len(cols); h.bar((x-w/2-.07,y,z),(x+w/2+.07,y,z),.024); 
    for i,c in enumerate(cols): a,b=x-w/2+w*i/n,x-w/2+w*(i+1)/n; g=lambda q:z-l+.20*(1-abs(q-x)/(w/2)); h.face([V(a,y-.01,z),V(b,y-.01,z),V(b,y-.03,g(b)),*([V(x,y-.03,g(x))] if a<x<b else []),V(a,y-.03,g(a))],c,1.05,V(0,-1,0))
    if emblem: h.solid((x,y-.03,z-l*.40),(w*.20,.02,w*.20),'gold',lambda d:1.1)
def torch(h,x,y,z): h.bar((x,y+.10,z-.12),(x,y-.10,z+.16),.034,'timber'); h.limb([(x,y-.10,z+.14),(x,y-.12,z+.24)],[.05,.075],'iron',8,.9); h.solid((x,y-.12,z+.32),(.075,.075,.12),'gold',lambda d:1.5); h.solid((x,y-.12,z+.42),(.04,.04,.10),'cloth',lambda d:1.45)
def rail(h,x0,x1,y,z,cross=False,H=.42):
    n=max(1,round((x1-x0)/.66)); w=(x1-x0)/n
    for i in range(n+1): h.bar((x0+i*w,y,z),(x0+i*w,y,z+H+.05),.042)
    h.bar((x0,y,z+H),(x1,y,z+H),.036); 
    if cross: [(h.bar((x0+i*w,y,z+.04),(x0+(i+1)*w,y,z+H),.028),h.bar((x0+(i+1)*w,y,z+.04),(x0+i*w,y,z+H),.028)) for i in range(n)]
    else: h.bar((x0,y,z+H*.5),(x1,y,z+H*.5),.028)
def deck(h,x0,x1,y0,y1,z,along=False):
    n=max(2,round(((y1-y0) if along else (x1-x0))/.22))
    for i in range(n):
        if along: h.block(((x0+x1)/2,y0+(y1-y0)*(i+.5)/n,z-.06),(x1-x0,(y1-y0)/n-.014,.06),'plank',0,U(.92,1.1))
        else: h.block((x0+(x1-x0)*(i+.5)/n,(y0+y1)/2,z-.06),((x1-x0)/n-.014,y1-y0,.06),'plank',0,U(.92,1.1))
def straw(h,x0,x1,y0,y1,z,top,over=.26,ends=.24):
    """a thick straw roof, ragged at the edge, with crossed poles at both ends"""
    roof(h,x0,x1,y0,y1,z,gab(z,top),'x','thatch',over=over,ends=ends); ym=(y0+y1)/2; k=(top-z)/(y1-ym)
    for s in(-1,1):
        nn=V(0,s*k,1).normalized(); D=(y1-ym)+over; rows=9
        for j in range(rows):
            n=round((x1-x0+2*ends)/.055)
            for i in range(n):
                x=x0-ends+(x1-x0+2*ends)*(i+Q.random())/n; d=D*(rows-1-j)/rows+U(-.05,.04); e=min(d+D/rows*U(1.5,2.1),D+U(-.02,.07)); lift=.13+.012*j
                c=lambda q,o:V(x+o,ym+s*q,top-k*q)+nn*(lift-(.05*(q-d)/(e-d)));  w=U(.022,.042); t=U(-.03,.03); h.quad([c(max(d,0),-w),c(max(d,0),w),c(e,w*.35+t),c(e,-w*.35+t)],'roof',U(.80,1.16)*(.90+.12*j/rows),nn)
    h.limb([(x0-ends,ym,top+.10),(x1+ends,ym,top+.10)],[.12,.12],'roof',8,1.02)
    for x in(x0-ends+.05,x1+ends-.05): [h.limb([(x,ym-s*.34,top-.34*k*.75),(x,ym+s*.30,top+.42)],[.05,.042],'timber',7,1.05) for s in(-1,1)]
def cart(h,x,y,t):
    m=L.Matrix.Rotation(t,3,'Z'); at=lambda a,b,c:V(x,y,0)+m@V(a,b,c)
    h.block(at(0,0,.30),(.92,.56,.06),'plank',t); [h.block(at(0,b,.36),(.92,.05,.22),'plank',t,U(.95,1.08)) for b in(-.27,.27)]; [h.block(at(a,0,.36),(.05,.56,.22),'plank',t) for a in(-.45,.45)]
    for b in(-.36,.36):
        c=at(.12,b,.28); g=lambda k,r:c+m@V(r*math.cos(TAU*k/12),0,r*math.sin(TAU*k/12)); [h.bar(g(k,.27),g(k+1,.27),.03) for k in range(12)]; [h.bar(g(k*2,.27),g(k*2+6,.27),.016) for k in range(3)]; h.solid(tuple(c),(.06,)*3,'iron')
    [h.bar(at(-.4,b,.32),at(-1.15,b*.8,.06),.03) for b in(-.2,.2)]
def cobbles(h,x0,x1,y0,y1,z=.02,color='stone'):
    ny=round((y1-y0)/.30)
    for j in range(ny):
        nx=round((x1-x0)/.36); o=U(-.1,.1)
        for i in range(nx): x=x0+(x1-x0)*(i+.5)/nx+o; y=y0+(y1-y0)*(j+.5)/ny; n=7; r=.185; h.face([V(x+r*U(.86,1.05)*math.cos(TAU*k/n),y+r*.80*U(.86,1.05)*math.sin(TAU*k/n),z+U(0,.012)) for k in range(n)],'sand' if Q.random()<.86 else color,U(.74,1.0),Z)
def roses(h,x,y,z0,z1,n=14,w=.3):
    for i in range(n): t=Q.random(); p=(x+U(-w,w)*(1-t*.5),y-U(.05,.12),z0+(z1-z0)*t); berry(h,p,U(.045,.07),Q.choice(('bloom','bloom','cloth')))
# ================= 1: logs on fieldstone
def palisade(h,x0,x1,z=2.05,foot=.62):
    rubble(h,x0,x1,-.34,.30,foot); n=round((x1-x0)/.25); [log(h,x0+(x1-x0)*(i+.5)/n,0,foot-.1,z+U(-.12,.12),(x1-x0)/n*.52) for i in range(n)]; h.bar((x0,.15,1.5),(x1,.15,1.5),.05); moss(h,x0,x1,-.30,foot,5)
def catwalk(h,x0,x1,z=1.92,foot=.62):
    rubble(h,x0,x1,-.34,.30,foot); n=round((x1-x0)/.25); [log(h,x0+(x1-x0)*(i+.5)/n,0,foot-.1,z-.06,(x1-x0)/n*.52,False) for i in range(n)]
    deck(h,x0,x1,-.42,.72,z+.06); rail(h,x0,x1,-.38,z+.06); rail(h,x0,x1,.68,z+.06); m=max(1,round((x1-x0)/.7)); [h.bar((x0+(x1-x0)*(i+.5)/m,-.12,z-.42),(x0+(x1-x0)*(i+.5)/m,-.40,z),.04) for i in range(m)]; moss(h,x0,x1,-.30,foot,5)
TIMBER=('c4a03c','4e8a6a')
@model('w1_wall',*TIMBER)
def _(h,s): palisade(h,-1,1); flowers(h,-.9,.9,-.55,3); h.ivy(h.sides(-1,1,-.15,.2,0)[0],U(.5,1.5),1.5,.35,4,.065)
@model('w1_walk',*TIMBER)
def _(h,s): catwalk(h,-1,1); flowers(h,-.9,.9,-.55,3)
def hut(h,x,y,z0,z,r=.80,top=1.42,brace=True,xr=None):
    """four posts from the stone foot, a cross on every side, a floor with a plank parapet and a straw roof"""
    X=xr or r; P=[(-X,-r),(X,-r),(X,r),(-X,r)]
    for a,b in P: h.limb([(x+a,y+b,z0-.1),(x+a,y+b,z+top)],[.085,.075],'timber',8,U(.95,1.08))
    for k in range(4):
        (a,b),(c,d)=P[k],P[(k+1)%4]
        if brace: h.bar((x+a,y+b,z0+.08),(x+c,y+d,z-.12),.05); h.bar((x+c,y+d,z0+.08),(x+a,y+b,z-.12),.05); h.bar((x+a,y+b,z-.10),(x+c,y+d,z-.10),.07)
        for u,v,q in((a,b,1),(c,d,-1)): g=V(c-a,d-b,0).normalized()*q; h.bar(V(x+u,y+v,z+top-.42),V(x+u,y+v,z+top-.04)+g*.36,.036)
    deck(h,x-X-.16,x+X+.16,y-r-.16,y+r+.16,z)
    for w in h.sides(x-X-.10,x+X+.10,y-r-.10,y+r+.10,z):
        n=round(w.L/.21); [h.slab(w,w.L*i/n+.008,w.L*(i+1)/n-.008,0,.50+U(-.03,.05),-.05,.02,'plank' if Q.random()<.6 else 'timber',U(.92,1.1)) for i in range(n)]; h.slab(w,0,w.L,.36,.44,.02,.06,'timber',1.05)
    straw(h,x-X,x+X,y-r,y+r,z+top,z+top+.66)
@model('w1_gate',*TIMBER)
def _(h,s):
    for e in(-1,1):
        x=e*2.12; rubble(h,x-.98,x+.98,-.98,.95,1.18,.10,(0,1,2,3),.24); moss(h,x-.8,x+.8,-.8,1.22,7,.15); hut(h,x,-.02,1.15,2.45,.72,1.62)
        h.block((x,.45,1.15),(1.4,.08,1.25),'plank',0,.8); lamp(h,e*1.12,-.98,3.72); h.bar((e*1.30,-.98,3.72),(e*1.05,-.98,3.72),.02,'iron')
        h.limb([(e*1.12,-.10,0),(e*1.12,-.10,2.35)],[.11,.10],'timber',8,1.0); h.bar((e*1.10,-.12,1.55),(e*.62,-.12,2.22),.055)
        h.bar((e*1.05,-2.45,.18),(e*1.10,-.16,2.10),.022,'iron',1.0); [h.solid(tuple(V(e*1.05,-2.45,.18).lerp(V(e*1.10,-.16,2.10),(i+.5)/17)),(.035,.05,.05),'iron',lambda d:1.0) for i in range(17)]; h.bar((e*1.05,-2.45,0),(e*1.05,-2.45,.42),.07)
        catwalk(h,*sorted((e*3.1,e*4.0)),1.92); log(h,e*4.0,-.05,0,2.55,.15)
    h.limb([(-1.3,-.12,2.34),(1.3,-.12,2.34)],[.10,.10],'timber',8,1.0); deck(h,-1.3,1.3,-.40,.40,2.52); rail(h,-1.3,1.3,-.38,2.52,True); rail(h,-1.3,1.3,.38,2.52)
    n=8; [h.bar((1.04*math.cos(math.pi*i/n),-.05,1.30+.78*math.sin(math.pi*i/n)),(1.04*math.cos(math.pi*(i+1)/n),-.05,1.30+.78*math.sin(math.pi*(i+1)/n)),.05) for i in range(n)]
    n=11; [h.block((0,-.35-2.15*(i+.5)/n,.10-.05*i/n),(2.0,2.15/n-.015,.07),'plank',0,U(.95,1.12)) for i in range(n)]; [h.bar((e*.98,-.35,.14),(e*.98,-2.5,.08),.05) for e in(-1,1)]
    h.barrel(1.55,-1.45,.20,.48); h.barrel(1.98,-1.35,.16,.32); cart(h,3.25,-1.75,.35); flowers(h,-3.9,-1.4,-1.25,8); flowers(h,2.6,3.9,-.75,4); s['rough'](h,-1.75,-1.85,.24,0); s['rough'](h,-2.05,-1.7,.14,0)
@model('w1_look',*TIMBER)
def _(h,s):
    # tall and thin: two crossed bays, a bell for the alarm
    rubble(h,-.86,.86,-.86,.86,.85,.08,(0,1,2,3),.23); moss(h,-.7,.7,-.7,.9,5,.13)
    for a in(-.62,.62):
        for b in(-.62,.62): h.limb([(a*1.05,b*1.05,.7),(a*.92,b*.92,4.2)],[.095,.08],'timber',8,1.0)
    for z0,z1 in((.95,2.45),(2.55,4.0)):
        P=[(-.6,-.6),(.6,-.6),(.6,.6),(-.6,.6)]
        for k in range(4): (a,b),(c,d)=P[k],P[(k+1)%4]; h.bar((a,b,z0),(c,d,z1),.045); h.bar((c,d,z0),(a,b,z1),.045); h.bar((a,b,z1+.04),(c,d,z1+.04),.055)
    hut(h,0,0,4.1,4.25,.62,1.55,False); h.limb([(0,-.05,5.15),(0,-.05,5.05),(0,-.05,4.92)],[.05,.12,.16],'gold',10,1.15); lamp(h,.72,-.86,5.45); flowers(h,-.9,.9,-1.05,4)
    for e in(-.16,.16): h.bar((e,1.25,0),(e,.72,4.3),.034)
    for i in range(14): t=(i+.6)/14.5; h.bar((-.16,1.25-.53*t,4.3*t),(.16,1.25-.53*t,4.3*t),.022)
@model('w1_archer',*TIMBER)
def _(h,s):
    # low and wide: open to the sky in front, targets of straw and spare arrows
    rubble(h,-1.25,1.25,-1.05,1.05,.95,.08,(0,1,2,3),.25); moss(h,-1.1,1.1,-.9,1.0,8,.15); hut(h,0,.0,.9,2.0,.86,1.55,True,1.08)
    for x in(-.75,0,.75): h.block((x,-1.0,2.12),(.34,.05,.30),'door',0,.7)
    for x in(-.40,.40): h.limb([(x,-1.03,2.27),(x,-1.08,2.27)],[.20,.20],'cloth',12,1.0); h.solid((x,-1.09,2.27),(.05,.03,.05),'gold')
    h.barrel(1.6,-.75,.18,.42); [h.bar((1.6+U(-.08,.08),-.75+U(-.08,.08),.3),(1.6+U(-.16,.16),-.75+U(-.14,.14),.95),.014,'sand') for _ in range(8)]; flowers(h,-1.2,1.0,-1.25,5)
    for e in(-.17,.17): h.bar((e,1.75,0),(e,1.02,2.05),.036)
    for i in range(7): t=(i+.6)/7.5; h.bar((-.17,1.75-.73*t,2.05*t),(.17,1.75-.73*t,2.05*t),.024)
# ================= 2: pale stone with timber walks and blue roofs
STONE=('4f8a96','4a92a0')
def footing(h,x0,x1,y,z=.55): h.stone_box(x0,x1,y-.05,y+.05,0,z,'stone',5)
def torchlit(h,x,y,z): torch(h,x,y,z)
def gallery(h,x0,x1,z=1.62):
    h.stone_box(x0,x1,-.32,.36,0,z,'sand',6); footing(h,x0,x1,-.34,.52); moss(h,x0,x1,-.42,.5,3,.10); W=h.sides(x0,x1,-.32,.36,0); corbels(h,W[0],z,.30,.34,'timber'); deck(h,x0,x1,-.66,.62,z+.06); n=max(1,round((x1-x0)/1.0)); w=(x1-x0)/n
    k=round((x1-x0)/.20); [h.block((x0+(x1-x0)*(i+.5)/k,-.63,z+.06),((x1-x0)/k-.012,.05,.42),'plank',0,U(.9,1.08)) for i in range(k)]; h.bar((x0,-.65,z+.50),(x1,-.65,z+.50),.045); h.bar((x0,.58,z+.45),(x1,.58,z+.45),.035)
    for i in range(n+1):
        x=min(max(x0+i*w,x0+.04),x1-.04)
        for y in(-.62,.58): h.bar((x,y,z),(x,y,z+1.12),.05); [h.bar((x,y,z+.80),(x+q*.26,y,z+1.08),.032) for q in(-1,1) if x0-.01<x+q*.26<x1+.01]
    roof(h,x0,x1,-.62,.58,z+1.10,gab(z+1.10,z+1.62),'x','board',over=.26,ends=.0)
@model('w2_wall',*STONE)
def _(h,s): gallery(h,-1,1); buttress(h,0,-.34,1.05,.34,.36); flowers(h,-.9,.9,-.75,3)
def keep(h,x,r,z,roof_top):
    """a stone tower, a timber gallery that juts out, a steep blue roof"""
    W=h.stone_box(x-r,x+r,-r,r,0,z,'sand',7,'stone'); footing(h,x-r,x+r,-r,.55); [corbels(h,w,z,.24,.32,'timber') for w in W]; g=r+.26; deck(h,x-g,x+g,-g,g,z+.07); h.stone_box(x-r*.72,x+r*.72,-r*.72,r*.72,z,z+1.50,'sand',4)
    C=h.sides(x-r*.72,x+r*.72,-r*.72,r*.72,z); h.door(C[0],r*.72,.42,.80,'timber',False,True); h.slit(C[1],r*.72,.35,.14,.42,'stone')
    for w in h.sides(x-g,x+g,-g,g,z+.07): n=round(w.L/.20); [h.slab(w,w.L*i/n+.007,w.L*(i+1)/n-.007,0,.44,-.05,0,'plank',U(.9,1.1)) for i in range(n)]; h.slab(w,0,w.L,.40,.48,-.07,.03,'timber',1.0); [h.bar(w.at(u,.40,-.06),w.at(u,1.48,-.06),.05) for u in(.06,w.L/2,w.L-.06)]; [h.bar(w.at(u,1.12,-.06),w.at(u+q*.26,1.44,-.06),.03) for u,q in((.06,1),(w.L/2,1),(w.L/2,-1),(w.L-.06,-1))]
    hip(h,x-g+.04,x+g-.04,-g+.04,g-.04,z+1.52,roof_top,0,'shingle',.16); return W
@model('w2_gate',*STONE)
def _(h,s):
    # a square tower with teeth on the left, the tall one on the right
    x=-2.05; W=h.stone_box(x-.88,x+.88,-.88,.88,0,2.85,'sand',7,'stone'); footing(h,x-.88,x+.88,-.88,.6); [corbels(h,w,2.85,.12,.34) for w in W]; h.block((x,0,2.85),(1.98,1.98,.10),'sand',0,1.0); crenels(h,x-.99,x+.99,-.99,.99,2.95); flag(h,x,-.92,2.42,.42,1.12); torch(h,x+.62,-.95,1.25)
    keep(h,2.05,.86,3.25,6.25); flag(h,2.05,-.90,2.75,.42,1.12); torch(h,1.42,-.93,1.25); moss(h,-2.9,-1.2,-.95,.45,5,.13); moss(h,1.2,2.9,-.95,.45,5,.13)
    archway(h,-.92,.92,-.52,.52,1.10,2.42,'sand','stone'); [h.stone_box(*sorted((e*.92,e*1.2)),-.52,.52,0,2.42,'sand',4) for e in(-1,1)]; w=h.sides(-1.2,1.2,-.52,.52,0)[0]; corbels(h,w,2.42,.12,.30); crenels(h,-1.2,1.2,-.62,.52,2.42,(0,2),.42)
    # the paved way with low stone sides
    cobbles(h,-.98,.98,-3.0,-.45); 
    for e in(-1,1):
        for i in range(8): y=-.72-i*.30; h.block((e*1.12,y,0),(.24,.285,.52-.028*i),'sand',0,U(.93,1.07)); h.block((e*1.12,y,.52-.028*i),(.31,.29,.06),'stone',0,1.04)
        h.block((e*1.12,-3.12,0),(.36,.36,.50),'sand'); h.block((e*1.12,-3.12,.50),(.44,.44,.09),'stone',0,1.05)
    flowers(h,-3.0,-1.5,-1.15,5); flowers(h,1.5,3.0,-1.15,5); h.barrel(-1.62,-1.3,.17,.40)
@model('w2_look',*STONE)
def _(h,s): W=keep(h,0,.68,4.25,7.05); [h.slit(W[0],.68,z,.12,.44,'stone') for z in(1.3,2.9)]; h.slit(W[1],.68,2.1,.12,.44,'stone'); lamp(h,.90,-1.0,5.35); h.ivy(W[0],.25,2.6,.3,7,.07); flowers(h,-.8,.8,-.95,4)
@model('w2_archer',*STONE)
def _(h,s):
    # wide and low, a timber shooting gallery under a plank roof
    W=h.stone_box(-1.12,1.12,-1.0,1.0,0,1.95,'sand',7,'stone'); footing(h,-1.12,1.12,-1.0,.55); [corbels(h,w,1.95,.28,.34,'timber') for w in W]; deck(h,-1.42,1.42,-1.30,1.30,2.02); [h.slit(W[0],u,.95,.13,.46,'stone') for u in(.55,1.12,1.69)]
    for w in h.sides(-1.40,1.40,-1.28,1.28,2.02):
        n=round(w.L/.20); [h.slab(w,w.L*i/n+.007,w.L*(i+1)/n-.007,0,.30 if i%5==2 else .56,-.05,0,'plank',U(.9,1.1)) for i in range(n)]; [h.bar(w.at(u,0,-.05),w.at(u,1.50,-.05),.055) for u in(.05,w.L/2,w.L-.05)]
    hip(h,-1.36,1.36,-1.24,1.24,3.50,4.45,.5,'shingle',.18); flag(h,-.75,-1.36,2.42,.34,.85); flag(h,.75,-1.36,2.42,.34,.85); torch(h,0,-1.08,1.0); flowers(h,-1.1,1.1,-1.3,5); moss(h,-1,1,-1.05,.5,4)
# ================= 3: a stone citadel with clay roofs
CLAY=('c4683f','4a8fa0')
def rampart(h,x0,x1,z=2.0): h.stone_box(x0,x1,-.42,.42,0,z,'sand',7); W=h.sides(x0,x1,-.42,.42,0); corbels(h,W[0],z,.12,.30); h.block(((x0+x1)/2,-.03,z),(x1-x0,1.02,.08),'sand',0,1.0); crenels(h,x0,x1,-.54,.46,z+.06,(0,2),.50); return W
@model('w3_wall',*CLAY)
def _(h,s): W=rampart(h,-1,1); buttress(h,0,-.42,1.50,.36,.42); h.ivy(W[0],Q.choice((.35,1.65)),1.8,.30,6,.07); flowers(h,-.9,.9,-.85,3)
def round_tower(h,s,x,r,z,top,cone_top,n=16):
    W=s['tower'](h,x,0,r,0,z,n,'sand',7); s['band'](h,x,0,r,.0,.28,.09,n,'stone'); s['band'](h,x,0,r,.62,.07,.04,n,'sand')
    for k in range(n): a=TAU*k/n; h.block((x+(r+.05)*math.cos(a),(r+.05)*math.sin(a),z-.18),(.22,.12,.18),'sand',a,U(.9,1.05))
    C=s['tower'](h,x,0,r+.13,z,top,n,'sand',4); s['band'](h,x,0,r+.13,z-.02,.09,.04,n,'sand'); [h.slit(C[k],C[k].L/2,(top-z)*.16,.18,.40,'stone') for k in range(0,n,2)]
    cone(h,x,0,r+.15,top-.02,cone_top,'shingle',n,.12); pennant(h,x,0,cone_top+.18,'cloth',.75); return W
@dabs.unseen
def bunting(h,a,b,sag=.28,n=7):
    a,b=V(*a),V(*b); p=lambda t:a.lerp(b,t)-Z*sag*math.sin(math.pi*t)
    for i in range(n): u,v=p(i/n),p((i+1)/n); h.bar(u,v,.010,'timber'); m=u.lerp(v,.5); d=(v-u)*.36; h.face([m-d,m+d,m-Z*.24],('cloth','gold','shutter','plaster')[i%4],1.08,V(0,-1,0))
@model('w3_gate',*CLAY)
def _(h,s):
    for e in(-1,1):
        x=e*2.05; W=round_tower(h,s,x,.92,3.0,3.92,5.55); k=12 if e<0 else 11; [h.slit(W[j],W[j].L/2,z,.13,.42,'stone') for j,z in((10,1.95),(13,1.95))]; flag(h,x+.05,-1.02,1.92,.40,1.05,('shutter','plaster','cloth'),False)
        [h.ivy(W[j],.15,3.0-abs(q)*.4,.30,8,.075) for q,j in enumerate((8,9) if e<0 else (14,15))]; roses(h,x-.72,-.62,.3,1.7,12,.22) if e<0 else roses(h,x+.74,-.60,.3,1.6,12,.22); h.bar((e*.92,.1,2.3),(e*.92,.1,3.75),.03)
    archway(h,-.95,.95,-.62,.62,1.15,2.45,'sand','sand'); [h.stone_box(*sorted((e*.95,e*1.35)),-.62,.62,0,2.45,'sand',5) for e in(-1,1)]; w=h.sides(-1.3,1.3,-.62,.62,0)[0]; corbels(h,w,2.45,.13,.30); h.block((0,-.03,2.45),(2.6,1.45,.08),'sand'); crenels(h,-1.3,1.3,-.76,.66,2.51,(0,2),.46)
    n=11
    for i in range(n): a=math.pi*(i+.5)/n; h.block((1.06*math.cos(a),-.66,1.15+.92*math.sin(a)-.09),(.24,.12,.20),'sand' if i%2 else 'stone',0,1.06)
    [flag(h,e*1.12,-.70,2.28,.24,.62,('cloth',)) for e in(-1,1)]
    c=V(0,-.80,2.52); h.face([c+V(-.22,0,.20),c+V(.22,0,.20),c+V(.22,0,-.06),c+V(0,0,-.32),c+V(-.22,0,-.06)],'stone',1.15,V(0,-1,0)); h.face([c+V(-.15,-.02,.14),c+V(.15,-.02,.14),c+V(.15,-.02,-.04),c+V(0,-.02,-.22),c+V(-.15,-.02,-.04)],'shutter',1.1,V(0,-1,0))
    bunting(h,(-.92,.1,3.7),(.92,.1,3.7)); cobbles(h,-1.1,1.1,-3.0,-.60); flowers(h,-3.0,-1.4,-1.25,6); flowers(h,1.4,3.0,-1.25,6); s['rough'](h,-1.5,-2.0,.16,0)
@model('w3_look',*CLAY)
def _(h,s): W=round_tower(h,s,0,.66,4.6,5.5,7.0,14); [h.slit(W[j],W[j].L/2,z,.12,.44,'stone') for j,z in((9,1.2),(10,2.5),(11,3.7))]; h.ivy(W[8],.15,3.2,.25,8,.07); flag(h,.02,-.74,3.45,.34,.95,('shutter','plaster','cloth'),False); lamp(h,.62,-.62,4.6); flowers(h,-.8,.8,-.95,4)
@model('w3_archer',*CLAY)
def _(h,s):
    # wide and open: teeth all round, no roof
    n=18; r=1.18; W=s['tower'](h,0,0,r,0,2.25,n,'sand',7); s['band'](h,0,0,r,0,.28,.09,n,'stone')
    for k in range(n): a=TAU*k/n; h.block(((r+.05)*math.cos(a),(r+.05)*math.sin(a),2.05),(.24,.14,.20),'sand',a,U(.9,1.05))
    C=s['tower'](h,0,0,r+.15,2.22,2.52,n,'sand',2); s['band'](h,0,0,r+.15,2.20,.08,.04,n,'sand'); h.face([V((r+.14)*math.cos(TAU*k/n),(r+.14)*math.sin(TAU*k/n),2.40) for k in range(n)],'plank',.95,Z)
    for k in range(n//2+3): a=TAU*k/(n//2+3); h.block(((r+.05)*math.cos(a),(r+.05)*math.sin(a),2.50),(.22,.40,.36),'sand',a,U(.94,1.06)); h.block(((r+.05)*math.cos(a),(r+.05)*math.sin(a),2.86),(.28,.46,.05),'stone',a,1.05)
    [h.slit(W[j],W[j].L/2,1.15,.13,.50,'stone') for j in(11,13,15)]; dabs.unseen(lambda h:h.bar((0,.2,2.4),(0,.2,4.0),.045))(h); pennant(h,0,.2,3.2,'cloth',.95); h.barrel(-.55,.2,.17,.40); [h.bar((-.55+U(-.07,.07),.2+U(-.07,.07),2.6),(-.55+U(-.15,.15),.2+U(-.12,.12),3.15),.013,'sand') for _ in range(7)]; h.barrel(.55,.1,.16,2.75)
    flag(h,.0,-1.40,2.12,.40,.98,('shutter','plaster','cloth'),False); h.ivy(W[10],.2,1.9,.3,7,.07); roses(h,-.85,-.92,.2,1.2,9,.2); flowers(h,-1.1,1.1,-1.35,5)
# ================= the doors of each gate: shut, open, broken
def leaves(h,w,H,y,n=5):
    """both leaves swung back against the inside of the gate"""
    for e in(-1,1): [h.block((e*w,y+.12+i*w/n,.03),(.09,w/n-.014,H*(.80+.20*math.sqrt(max(0,1-(i/n)**2)))),'door',0,U(.95,1.18)) for i in range(n)]; [h.bar((e*(w-.06),y+.08,z),(e*(w-.06),y+w*.8,z),.028,'iron',1.1) for z in(.35,H*.62)]
def grating(h,w,z0,zs,rise,y):
    for i in range(7): x=-w*.80+i*w*.267; top=zs+rise*math.sqrt(max(0,1-(x/w)**2)); h.bar((x,y,z0+.12),(x,y,top),.026,'iron'); h.limb([(x,y,z0+.14),(x,y,z0)],[.03,.004],'iron',5)
    z=z0+.24
    while z<zs+.6: h.bar((-w*.94,y,z),(w*.94,y,z),.022,'iron'); z+=.24
def splinters(h,w,H,y,seed):
    """one leaf hangs, the other lies in pieces on the way"""
    q=random.Random(seed)
    for i in range(3): h.block((-w+.10+i*.20,y+.05*i,.03),(.18,.09,H*q.uniform(.45,.9)),'door',.10*i,q.uniform(.7,.95))
    for i in range(11): a=q.uniform(0,TAU); r=q.uniform(.25,.62); x,b=q.uniform(-w*.8,w*.8),y+q.uniform(-1.2,1.5); h.bar((x-r*math.cos(a),b-r*math.sin(a),.05),(x+r*math.cos(a),b+r*math.sin(a),q.uniform(.06,.30)),.055,'door' if i%3 else 'timber',q.uniform(.7,1.0))
    h.bar((w*.2,y-.5,.06),(w*.9,y-.2,.12),.03,'iron')
for n,(w,zs,rise,y,colors) in {1:(1.0,1.30,.72,.02,TIMBER),2:(.90,1.10,.78,-.30,STONE),3:(.93,1.15,.78,-.18,CLAY)}.items():
    @model('w%d_shut'%n,*colors)
    def _(h,s,n=n,w=w,zs=zs,rise=rise,y=y): grating(h,w,.02,zs,rise,y) if n==2 else doors(h,w,zs,rise,y); n==2 and doors(h,w,zs,rise,.10)
    @model('w%d_open'%n,*colors)
    def _(h,s,n=n,w=w,zs=zs,rise=rise,y=y): leaves(h,w,zs+rise*.55,.10 if n==2 else y); n==2 and grating(h,w,1.30,zs,rise,y)
    @model('w%d_broken'%n,*colors)
    def _(h,s,n=n,w=w,zs=zs,rise=rise,y=y): splinters(h,w,zs+rise,y,n)
if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name in L.M:
        o=L.build(name); P=[v.co for v in o.data.vertices]; print('%-9s กว้าง %.2f..%.2f หน้าไปหลัง %.2f..%.2f สูง %.2f สามเหลี่ยม %d'%(name,min(p.x for p in P),max(p.x for p in P),min(p.y for p in P),max(p.y for p in P),max(p.z for p in P),sum(len(f.vertices)-2 for f in o.data.polygons))); L.mark('paint_%s_%s_%s'%(name,L.M[name][1],L.M[name][2]))
    bpy.ops.export_scene.gltf(filepath=sys.argv[1] if len(sys.argv)>1 else os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','assets/models/walls.glb')),export_materials='NONE')
