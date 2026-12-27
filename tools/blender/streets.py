"""Bridges, piers, quays and what stands on a plaza (sim/streets.gd).
usage (repo root): python tools/blender/streets.py
Writes assets/models/streets.glb. One cell is 2 units. The way runs along Y; edge pieces stand at +X; stalls look towards -Y (+Z in Godot)."""
import bpy, math, os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import dabs, house_kit; R=dabs.start(33); house_kit.R=R; from house_kit import *; R=house_kit.R
def box(h,x0,x1,y0,y1,z0,z1,color,light=1): h.block(((x0+x1)/2,(y0+y1)/2,z0),(x1-x0,y1-y0,z1-z0),color,0,light)
def round_wall(h,r,z0,z1,n,color='stone',count=6,light=1.0,turn=0.0):
    for k in range(n):
        a,b=[Vector((r*math.cos(turn+TAU*(k+q)/n),r*math.sin(turn+TAU*(k+q)/n))) for q in(0,1)]; w=Side(a,b-a,(b-a).length,z0); h.sheet(w,z1-z0,color,(.70*light,.95*light),2); h.stones(w,z1-z0,color,count,0,.8)
def rim(h,r,z,t,out,n,color='sand',turn=0.0,inn=.14):
    for k in range(n):
        A,B=[Vector((math.cos(turn+TAU*(k+q)/n),math.sin(turn+TAU*(k+q)/n),0)) for q in(0,1)]; o=(A+B).normalized(); c=Z*z; l=R.uniform(.96,1.08); g=.012
        A2,B2=A.lerp(B,g),A.lerp(B,1-g); h.quad([c+A2*(r+out),c+B2*(r+out),c+B2*(r+out)+Z*t,c+A2*(r+out)+Z*t],color,.92*l,o); h.quad([c+A2*(r+out)+Z*t,c+B2*(r+out)+Z*t,c+B2*(r-inn)+Z*t,c+A2*(r-inn)+Z*t],color,1.08*l,Z); h.quad([c+B2*(r-inn),c+A2*(r-inn),c+A2*(r-inn)+Z*t,c+B2*(r-inn)+Z*t],color,.6*l,-o)
# --- wooden way over the water: planks, beams and piles
for k in range(2):
    h=House('s_deck_%d'%k); n=11
    for i in range(n):
        a=-1+2*i/n; l=R.choice([.80,.88,.95,1.02]); e0,e1=R.uniform(.0,.05),R.uniform(.0,.05); z=.045+R.uniform(-.006,.008)
        h.quad([Vector((-1.03+e0,a+.010,z)),Vector((1.03-e1,a+.010,z)),Vector((1.03-e1,a+2/n-.010,z)),Vector((-1.03+e0,a+2/n-.010,z))],'plank',l,Z)
        for x,e in((-1.03+e0,-1),(1.03-e1,1)): h.quad([Vector((x,a+.01,z)),Vector((x,a+2/n-.01,z)),Vector((x,a+2/n-.01,z-.07)),Vector((x,a+.01,z-.07))],'plank',l*.72,Vector((e,0,0)))
    h.quad([Vector((-1,-1,.02)),Vector((1,-1,.02)),Vector((1,1,.02)),Vector((-1,1,.02))],'timber',.35,Z)
    for x in(-.80,.80): box(h,x-.07,x+.07,-1,1,-.17,-.03,'timber',.75); y=(-.35,.45)[k]; h.bar((x+R.uniform(-.05,.05)*1.5,y,-1.9),(x,y,.0),.085,'timber',.80,7)
    box(h,-.95,.95,y-.07,y+.07,-.30,-.17,'timber',.62); h.done()
# the last boards on the land, at +Y
h=House('s_sill')
for i in range(4): a=.98+i*.16; z=.045-.008*i; w=1.0-R.uniform(0,.08); h.quad([Vector((-w,a,z)),Vector((w,a,z)),Vector((w,a+.145,z)),Vector((-w,a+.145,z))],'plank',R.choice([.82,.92,1.0]),Z); h.quad([Vector((-w,a+.145,z)),Vector((w,a+.145,z)),Vector((w,a+.145,z-.06)),Vector((-w,a+.145,z-.06))],'plank',.6,Vector((0,1,0)))
for x in(-1.0,1.0): h.solid((x*1.04,1.50,.02),(.16,.13,.10),'stone',lambda d:.75+.28*d.z,ICO2,.14); h.solid((x*1.12,1.22,.0),(.12,.13,.09),'stone',lambda d:.75+.28*d.z,ICO2,.14)
h.done()
# hand rail at +X
h=House('s_rail'); X=.95
for y in(-.66,.0,.66): h.bar((X,y,-.10),(X+R.uniform(-.01,.01),y,.62),.050,'timber',R.uniform(.92,1.05),6); h.solid((X,y,.63),(.062,.062,.035),'timber',lambda d:1.05,ICO1)
for a,b,z in((-1.0,0,.55),(0,1.0,.55)): h.bar((X,a,z),(X,b,z+R.uniform(-.012,.012)),.034,'plank',1.02,5)
h.bar((X,-1,.30),(X,1,.30),.024,'plank',.88,5); h.done()
# mooring post with a rope, at +X
h=House('s_moor'); h.bar((.92,.0,-1.9),(.90,.02,.50),.085,'timber',.92,8); h.limb([(.90,.02,.47),(.90,.02,.54)],[.10,.085],'sand',8,1.05); [h.limb([(.90,.02,.26+i*.045),(.90,.02,.295+i*.045)],[.105,.105],'hay',8,.85+.08*i) for i in range(3)]; h.done()
# --- stone bridge: cobbles, and at +X a low wall over an arch
for k in range(2):
    h=House('s_stone_%d'%k); h.quad([Vector((-1.05,-1,.03)),Vector((1.05,-1,.03)),Vector((1.05,1,.03)),Vector((-1.05,1,.03))],'stone',.55,Z)
    for i in range(6):
        x=-1.0; row=-1+2*(i+.5)/6
        while x<.98:
            w=min(R.uniform(.26,.46),1.0-x); w=w if 1.0-x-w>.14 else 1.0-x; z=.05+R.uniform(-.004,.010); g=.014; l=R.uniform(.90,1.10); c=R.choice(['stone','stone','stone','sand']); q=.045
            h.face([Vector((x+g+q,row-1/6+g,z)),Vector((x+w-g-q,row-1/6+g,z)),Vector((x+w-g,row-1/6+g+q,z)),Vector((x+w-g,row+1/6-g-q,z)),Vector((x+w-g-q,row+1/6-g,z)),Vector((x+g+q,row+1/6-g,z)),Vector((x+g,row+1/6-g-q,z)),Vector((x+g,row-1/6+g+q,z))],c,l,Z); x+=w
    h.quad([Vector((-1,-1,-.10)),Vector((1,-1,-.10)),Vector((1,1,-.10)),Vector((-1,1,-.10))],'stone',.4,-Z); h.done()
h=House('s_wall'); X=1.04; n=12; arch=lambda t:-1.10+.94*math.sqrt(max(0,1-(t/.80)**2)) if abs(t)<.80 else -1.6
for i in range(n):   # the face above the arch
    a,b=-1+2*i/n,-1+2*(i+1)/n; h.quad([Vector((X,a,min(.02,arch(a)))),Vector((X,b,min(.02,arch(b)))),Vector((X,b,.05)),Vector((X,a,.05))],'stone',R.uniform(.72,.84),Vector((1,0,0)))
    if abs(a)<.8 or abs(b)<.8: h.quad([Vector((X,a,arch(a))),Vector((X,b,arch(b))),Vector((-.2,b,arch(b))),Vector((-.2,a,arch(a)))],'stone',.42,Vector((0,-(a+b)/2,-.6)))
for i in range(9):   # arch stones
    t0,t1=math.pi*(i+.04)/9,math.pi*(i+.96)/9; p=lambda t,r:Vector((X+.035,-math.cos(t)*.80*r,-1.10+.94*math.sin(t)*r)); h.quad([p(t0,1),p(t1,1),p(t1,1.20),p(t0,1.20)],'sand' if i%2 else 'stone',R.uniform(.92,1.08),Vector((1,0,.1)))
for a,b in((-1,-.36),(-.36,.32),(.32,1)): box(h,X-.17,X+.05,a+.008,b-.008,.02,.36,'stone',R.uniform(.88,1.02))
for a,b in((-1,-.5),(-.5,.05),(.05,.52),(.52,1)): box(h,X-.21,X+.09,a+.006,b-.006,.36,.45,'sand',R.uniform(.98,1.10))
for y in(-.72,.12,.70): h.solid((X+.05,y,-.02),(.05,.13,.08),'stone',lambda d:.95,ICO1,.1)
h.ivy(Side((X+.04,-1),(0,1),2,-.55),1.55,.85,.30,5,.05); h.done()
# post at the ends of the wall
h=House('s_post'); box(h,-.17,.17,-.17,.17,-.3,.62,'stone',.98); box(h,-.21,.21,-.21,.21,.62,.72,'sand',1.06); h.solid((0,0,.86),(.14,.14,.15),'stone',lambda d:.80+.28*d.z,ICO2); h.done()
h=House('s_apron'); [h.solid((x,1.10+R.uniform(0,.16),.0),(.17,.12,.055),'stone',lambda d:.78+.26*d.z,ICO2,.08) for x in(-.78,-.42,-.05,.33,.70)]; h.done()
# --- quay: a paved edge above the water at +Y
h=House('s_quay')
for a,b in((-1,-.42),(-.42,.22),(.22,.66),(.66,1)): box(h,a+.008,b-.008,.72,1.12,-.05,.085,'sand',R.uniform(.96,1.10))
x=-1
while x<.98: w=min(R.uniform(.28,.5),1-x); w=w if 1-x-w>.14 else 1-x; box(h,x+.012,x+w-.012,.40,.71,-.05,.05,'stone',R.uniform(.92,1.08)); x+=w
w=Side((1,1.08),(-1,0),2,-1.7); h.sheet(w,1.66,'stone',(.5,.80),3); h.stones(w,1.60,'stone',4); [h.solid((x,1.14,-.42),(.16,.05,.05),'leaf',lambda d:.6,ICO1,.1) for x in(-.5,.35)]; h.done()
h=House('s_bollard'); h.limb([(0,0,.03),(0,0,.34)],[.10,.085],'iron',8,1.0); h.solid((0,0,.37),(.125,.125,.06),'iron',lambda d:1.0+.3*d.z,ICO2); h.limb([(0,0,.12),(0,0,.20)],[.125,.125],'hay',8,.95); h.done()
# --- fountain: a round pool, a column with a bowl, and a star on top
h=House('s_fountain'); n=16; disc(h,0,0,.035,1.62,'sand',.90,24)
for k in range(24): a=TAU*k/24; h.block((1.50*math.cos(a),1.50*math.sin(a),.03),(.22,.36,.03),'stone' if k%3 else 'sand',a,R.uniform(.88,1.08))
round_wall(h,1.18,0,.40,n,'stone',6); rim(h,1.18,.40,.10,.08,n); round_wall(h,1.30,0,.12,n,'sand',3); disc(h,0,0,.36,1.06,'shutter',.98,n)
for r0,m in((.90,12),(.62,9)): [h.dab((r0*math.cos(TAU*k/m+r0),r0*math.sin(TAU*k/m+r0),.372),Z,.14,.026,'plaster',1.06,Vector((-math.sin(TAU*k/m+r0),math.cos(TAU*k/m+r0),0))) for k in range(m)]
h.limb([(0,0,.2),(0,0,.52),(0,0,.62),(0,0,.98)],[.34,.27,.17,.14],'stone',10,1.0); h.limb([(0,0,.98),(0,0,1.08),(0,0,1.20)],[.18,.48,.60],'sand',n,1.04); rim(h,.60,1.18,.06,.04,n,'stone',0,.08); disc(h,0,0,1.20,.54,'shutter',1.10,n)
h.limb([(0,0,1.18),(0,0,1.62)],[.12,.08],'stone',9); h.solid((0,0,1.70),(.15,.15,.08),'sand',lambda d:.95+.2*d.z,ICO2)
for k in range(5): a=TAU*k/5+math.pi/2; b=a+TAU/10; c=Vector((0,0,2.02)); p=lambda t,r:c+Vector((math.cos(t)*r,0,math.sin(t)*r)); [h.face([p(a,.30),p(b,.12),c+Vector((0,s*.07,0))],'gold',1.08,Vector((0,s,.2))) or h.face([p(a,.30),p(a-TAU/10,.12),c+Vector((0,s*.07,0))],'gold',.86,Vector((0,s,.0))) for s in(-1,1)]
for k in range(8):
    a=TAU*k/8+.2; d=Vector((math.cos(a),math.sin(a),0)); t0=Vector((-d.y,d.x,0))*.055; f=lambda t:d*(.60+.26*t**.6)+Z*(1.21-.83*t*t)
    for i in range(4): u,v=i/4,(i+1)/4; h.face([f(u)-t0,f(u)+t0,f(v)+t0*1.3,f(v)-t0*1.3],'plaster' if k%2 else 'shutter',1.12,d+Z*.2)
for k in range(4): a=TAU*k/4+math.pi/4; pot(h,1.52*math.cos(a),1.52*math.sin(a),.17,.24,'roof','bloom' if k%2 else 'gold')
h.done()
# --- market stalls
def goods(h,kind):
    tops=[(-.50,-.18),(-.17,-.20),(.16,-.18),(.49,-.20)]
    if kind==0:
        for i,(x,y) in enumerate(tops):
            crate(h,x,y,.50,.27,R.uniform(-.08,.08)); c=('cloth','leaf','gold','bloom')[i]; [h.solid((x+(q%3-1)*.075,y+(q//3-1)*.075,.71),(.050,.050,.050),c,lambda d:.80+.28*d.z,ICO1) for q in range(9)]
        sack(h,-.62,.42,.15,'sand'); h.barrel(.60,.40,.15,.36)
    elif kind==1:
        for i,x in enumerate((-.52,-.24,.04,.32,.56)): c=('cloth','shutter','gold','bloom','plaster')[i]; h.limb([(x-.02,-.38,.57),(x+.02,.06,.57)],[.085,.085],c,8,1.0); h.limb([(x,-.36,.70),(x+.01,.02,.70)],[.07,.07],('gold','bloom','cloth','plaster','shutter')[i],8,1.05)
        for i in range(3): h.cloth((-.55+i*.40,.44,1.28),(-.25+i*.40,.44,1.28),.62,('bloom','shutter','gold')[i],0,.95)
    else:
        for x,y in tops: pot(h,x,y+.02,.115,.16,'roof',('bloom','gold','plaster','cloth')[tops.index((x,y))])
        for x in(-.36,.02,.38): h.solid((x,.12,.58),(.13,.09,.06),'hay',lambda d:.80+.25*d.z,ICO2)
        h.barrel(-.64,.42,.14,.34); crate(h,.60,.42,0,.30,.2)
for kind,(c1,c2) in enumerate((('cloth','plaster'),('shutter','plaster'),('gold','cloth'))):
    h=House('s_stall_%d'%kind)
    for x in(-.76,.76):
        h.bar((x,-.42,0),(x,-.42,1.42),.036,'timber',1.0,6); h.bar((x,.44,0),(x,.44,1.72),.036,'timber',.95,6); h.bar((x,-.42,1.38),(x,.44,1.70),.026,'timber',.9,5)
    h.bar((-.80,-.42,1.40),(.80,-.42,1.40),.028); h.bar((-.80,.44,1.70),(.80,.44,1.70),.028)
    box(h,-.74,.74,-.42,.18,.44,.50,'plank',1.0); w=Side((-.72,-.40),(1,0),1.44,.06); [h.slab(w,i*.18+.008,i*.18+.172,0,.38,-.02,.0,'plank',R.uniform(.78,.96)) for i in range(8)]
    m=8
    for i in range(m):   # striped cloth, a scalloped edge in front
        a,b=-.88+1.76*i/m,-.88+1.76*(i+1)/m; c=c1 if i%2 else c2; y=lambda t:-.62+1.18*t; z=lambda t:1.36+.38*t-.06*math.sin(math.pi*t)
        for q in range(3): t0,t1=q/3,(q+1)/3; h.quad([Vector((a,y(t0),z(t0))),Vector((b,y(t0),z(t0))),Vector((b,y(t1),z(t1))),Vector((a,y(t1),z(t1)))],c,1.02+.03*q,Vector((0,-.3,1)),.5)
        h.quad([Vector((a,y(0),z(0)-.015)),Vector((a,y(1),z(1)-.015)),Vector((b,y(1),z(1)-.015)),Vector((b,y(0),z(0)-.015))],c,.62,-Z,.5)
        h.face([Vector((a,y(0),z(0))),Vector((a,y(0)-.02,z(0)-.12)),Vector(((a+b)/2,y(0)-.025,z(0)-.20)),Vector((b,y(0)-.02,z(0)-.12)),Vector((b,y(0),z(0)))],c,.96,Vector((0,-1,.2)),.5)
    goods(h,kind); h.done()
# stone ring around a tree
h=House('s_ring'); n=10; round_wall(h,.50,0,.22,n,'stone',7); rim(h,.50,.22,.06,.05,n,'sand',0,.12); disc(h,0,0,.20,.44,'leaf',.55,n); [h.shrub(.27*math.cos(a),.27*math.sin(a),.12,6,c) for a,c in((.4,'bloom'),(2.5,'gold'),(4.6,'plaster'))]; h.done()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/streets.glb'),export_materials='NONE')
