"""อาคารเลเวล 1 (ค่าย ผ้าใบ) และเลเวล 2 (หมู่บ้าน ไม้) ของทุกอาคาร ลงไฟล์เดียว assets/models/levels.glb ชื่อ l<เลเวล>_<ชนิดอาคาร>
รันจากโฟลเดอร์หลัก: python tools/blender/levels.py แล้ว godot --headless --path . --import
หนึ่งช่องคือ 2 หน่วย หน้าอาคารหันไปทาง -Y สีหลังคากับผ้าอยู่ใน @model(ชื่อ, หลังคา, ผ้าหรือบานหน้าต่าง) เกมอ่านจากจุดชื่อ paint_*
ใส่ชื่อโมเดลต่อท้ายเพื่อลองทำเฉพาะหลังนั้น จะไม่เขียนไฟล์ แค่บอกขนาด ต้องมี Python 3.13 และ pip install bpy==5.3.1"""
import os, sys, math, random
import bpy
from mathutils import Vector, Matrix
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE); sys.dont_write_bytecode=True
import dabs, house_kit
SHARED=open(os.path.join(HERE,'trial','shared.py'),encoding='utf8').read()
OUT=os.path.join(HERE,'..','..','assets','models','levels.glb')
V=lambda *a:Vector(a[0] if len(a)==1 else a); M={}
def model(n,roof,sh='5b7b66'):
    def d(f): M[n]=(f,roof,sh); return f
    return d
# ---------- camp pieces
def sheet(h,a,b,c,d,color='plaster',light=1.0,sag=.10,n=5):
    """hanging canvas a-b top edge, d-c low edge"""
    p=lambda u,v:(a.lerp(b,u)).lerp(d.lerp(c,u),v)-V(0,0,1)*sag*math.sin(math.pi*u)*math.sin(math.pi*v)*1.0
    nn=(b-a).cross(d-a).normalized(); nn=nn if nn.z>0 else -nn
    for i in range(n):
        for j in range(n):
            h.quad([p(i/n,j/n),p((i+1)/n,j/n),p((i+1)/n,(j+1)/n),p(i/n,(j+1)/n)],color,light*(.93+.05*((i+j)%2)),nn)
def hem(h,a,b,w=.13,color='shutter',n=9):
    """scalloped edge"""
    for i in range(n):
        p,q=a.lerp(b,i/n),a.lerp(b,(i+1)/n); k=(b-a).normalized().cross(V(0,0,1)); h.face([p,q,q.lerp(p,.12)-V(0,0,w),p.lerp(q,.5)-V(0,0,w*1.35),p.lerp(q,.12)-V(0,0,w)],color,1.0-.08*(i%2),k)
def pole(h,x,y,z,t=.05): h.bar((x,y,-.05),(x,y,z),t,'timber',.92,6)
def rope(h,a,b): h.bar(a,b,.014,'sand',.95,4); h.bar(V(*b)-V(0,0,.05),V(*b)+V(0,0,.16),.028,'timber',.9,4)
def fire(h,s,x,y,r=.34):
    for k in range(9): a=math.tau*k/9; h.solid((x+r*math.cos(a),y+r*math.sin(a),.05),.11,'stone',lambda d:.85+.18*d.z)
    for k in range(3): a=k*2.1; h.limb([(x+.2*math.cos(a),y+.2*math.sin(a),.05),(x-.05*math.cos(a),y-.05*math.sin(a),.24)],[.05,.04],'timber',6,.7)
    h.solid((x,y,.20),(.14,.14,.22),'gold',lambda d:1.4); h.solid((x,y,.30),(.08,.08,.16),'cloth',lambda d:1.4)
def cap(h,c,n,r,col='plank',l=1.1):
    n=n.normalized(); u=n.cross(V(0,0,1)); u=u.normalized() if u.length>.01 else V(1,0,0); w=u.cross(n); h.face([c+n*.012+(u*math.cos(k*math.tau/9)+w*math.sin(k*math.tau/9))*r*.98 for k in range(9)],col,l,n)
def logseat(h,x,y,turn,l=.9):
    d=V(math.cos(turn),math.sin(turn),0)*l/2; c=V(x,y,.17); h.limb([c-d,c+d],[.15,.14],'timber',8,.95)
    cap(h,c+d,d,.14); cap(h,c-d,-d,.15)
def roundtent(h,cx,cy,r,wall,top,n=12,stripe=True):
    p=lambda k,R0,z:V(cx+R0*math.cos(math.tau*(k+.5)/n-math.pi/2),cy+R0*math.sin(math.tau*(k+.5)/n-math.pi/2),z)
    for k in range(n):
        o=(p(k,1,0)+p(k+1,1,0)-V(2*cx,2*cy,0)).normalized(); col='shutter' if stripe and k%2 else 'plaster'
        if k!=n-1:
            h.quad([p(k,r,0),p(k+1,r,0),p(k+1,r,wall),p(k,r,wall)],'plaster',[.82,.82,1,1],o)
        else: h.quad([p(k,r*.97,0),p(k+1,r*.97,0),p(k+1,r*.97,wall),p(k,r*.97,wall)],'timber',.35,o)
        # canvas droops a little between the ridge and the edge
        A,B=r*1.14,r*.52; zA,zB=wall-.06,wall+(top-wall)*.42
        h.quad([p(k,A,zA),p(k+1,A,zA),p(k+1,B,zB),p(k,B,zB)],col,[.95,.95,1.03,1.03],(o+V(0,0,1)).normalized())
        h.face([p(k,B,zB),p(k+1,B,zB),V(cx,cy,top)],col,1.02,(o+V(0,0,.8)).normalized())
        a,b=p(k,A,zA),p(k+1,A,zA); h.face([a,b,b-V(0,0,.10),a.lerp(b,.5)-V(0,0,.22),a-V(0,0,.10)],'roof',.98,o)
        if k%2==0 and k!=n-1 and k!=0: rope(h,tuple(p(k,A,zA)),tuple(p(k,r*1.48,.02)))
    a,b=p(n-1,r,0),p(n,r,0); c,d=p(n-1,r,wall),p(n,r,wall); f=V(0,-.10,0)
    for e,g,m in((a,c,d),(b,d,c)):
        h.face([e+f,e.lerp(a if e is b else b,.22)+f*2,g.lerp(m,.42)+f,g+f],'sand',1.03,V(0,-1,0))
    h.bar((cx,cy,top-.1),(cx,cy,top+.35),.04,'timber')
# ---------- LEVEL 1
@model('l1_town_hall','a9713f','6f8f7c')
def _(h,s):
    roundtent(h,.15,.35,1.62,1.25,2.95)
    s['flagpole'](h,.15,.35,3.2,.75,'cloth',.62)
    fire(h,s,-1.0,-2.0,.32); logseat(h,-1.75,-1.65,1.1); logseat(h,-.55,-2.55,.1)
    # notice board and stores
    for x in(1.25,2.05): pole(h,x,-1.75,1.15,.045)
    h.block((1.65,-1.75,.55),(.82,.07,.52),'plank',0,1); h.block((1.5,-1.80,.66),(.22,.03,.28),'plaster',0,1.05); h.block((1.82,-1.80,.72),(.2,.03,.24),'sand',0,1.05)
    s['crate'](h,2.25,-.75,0,.42,.2); s['sack'](h,2.3,-.15,.2); h.barrel(-2.05,-.35)
@model('l1_woodcutter','a9835a','6f8f7c')
def _(h,s):
    for x in(-1.25,1.0): pole(h,x,.95,.75); pole(h,x,-.55,1.62)
    h.bar((-1.35,-.55,1.6),(1.1,-.55,1.6),.045,'timber'); h.bar((-1.35,.95,.74),(1.1,.95,.74),.045,'timber')
    a,b,c,d=V(-1.4,-.8,1.75),V(1.15,-.8,1.75),V(1.15,1.2,.62),V(-1.4,1.2,.62); sheet(h,a,b,c,d,'plaster',1.0,.14); hem(h,a,b)
    rope(h,(-1.25,-.55,1.6),(-1.75,-1.05,0)); rope(h,(1.0,-.55,1.6),(1.45,-1.0,0))
    h.logs(-.15,.45,0,1.7,3,.13,'x')
    h.limb([(-.75,-1.2,0),(-.75,-1.2,.36)],[.24,.21],'timber',9,.95); cap(h,V(-.75,-1.2,.36),V(0,0,1),.21); h.limb([(-.75,-1.2,.35),(-.75,-1.2,.37)],[.2,.2],'plank',9,1.12)
    h.bar((-.72,-1.2,.36),(-.42,-1.3,.86),.022,'plank'); h.block((-.76,-1.2,.34),(.16,.05,.2),'iron',.2,1.1)
    for x in(.35,1.15):
        h.bar((x,-1.5,0),(x,-1.0,.62),.035); h.bar((x,-1.0,0),(x,-1.5,.62),.035)
    h.limb([(.05,-1.25,.52),(1.5,-1.25,.52)],[.12,.11],'plank',8,.95); cap(h,V(.05,-1.25,.52),V(-1,0,0),.12); cap(h,V(1.5,-1.25,.52),V(1,0,0),.11)
    h.logs(1.62,.25,0,1.3,2,.12,'y')
@model('l1_storehouse','8f6b4a','6f8f7c')
def _(h,s):
    X,Y=1.75,1.05
    h.block((0,.2,-.02),(3.5,2.2,.16),'plank',0,.9)
    for x in(-X,0,X):
        for y in(-Y+.2,Y+.2): pole(h,x,y,1.35)
        pole(h,x,.2,2.05)
    h.bar((-X-.1,.2,2.02),(X+.1,.2,2.02),.05)
    for m in(-1,1):
        a,b=V(-X-.18,.2,2.1),V(X+.18,.2,2.1); y=.2+m*(Y+.3); d,c=V(-X-.18,y,1.22),V(X+.18,y,1.22); sheet(h,a,b,c,d,'plaster',1 if m<0 else .95,.12,7); hem(h,d,c,.14,'shutter',12)
    for x in(-X,X): rope(h,(x,-Y+.2,1.3),(x+math.copysign(.35,x),-Y-.45,0))
    z=.14
    for x,y,a,t in((-1.3,-.3,.5,.1),(-1.25,.4,.48,-.1),(-.7,.1,.46,.2),(1.3,.55,.5,.1)): s['crate'](h,x,y,z,a,t)
    s['crate'](h,-1.28,.05,.64,.42,.3)
    for x,y in((.15,-.35),(.5,-.2),(.3,.15)): s['sack'](h,x,y,.24)
    h.barrel(1.15,-.35,.22,.62); h.barrel(1.55,-.15,.22,.62)
    h.logs(-.2,-1.75,0,1.3,2,.12,'x'); s['crate'](h,1.15,-1.75,0,.42,.35)
@model('l1_quarry','a9835a','6f8f7c')
def _(h,s):
    top=V(-.35,-.15,2.15)
    for x,y in((-1.25,-.75),(.55,-.75),(-.35,1.0)): h.bar((x,y,-.05),tuple(top+(top-V(x,y,0))*.08),.055,'timber',.95,6)
    h.bar(tuple(top),(-.35,-.15,.95),.018,'sand'); h.block((-.35,-.15,.52),(.55,.42,.40),'stone',.2,1.05); h.bar((-.62,-.15,.93),(-.08,-.15,.93),.012,'sand')
    for x,y,r in((-.9,.75,.42),(-1.35,.35,.30),(-.35,1.15,.36),(.2,.85,.26)): s['rough'](h,x,y,r)
    for x,y,z,t in((1.0,-1.25,0,.1),(1.5,-1.1,0,-.1),(1.22,-1.18,.32,.3)): h.block((x,y,z),(.46,.36,.31),'stone',t,1.0)
    for x in(.75,1.75): pole(h,x,1.0,.95,.04); pole(h,x,-.15,1.4,.04)
    a,b,c,d=V(.6,-.35,1.5),V(1.9,-.35,1.5),V(1.9,1.2,.85),V(.6,1.2,.85); sheet(h,a,b,c,d,'plaster',1,.1); hem(h,a,b,.12,'shutter',6)
    h.block((1.25,.35,0),(.8,.45,.42),'plank',0,.95); h.bar((1.0,.3,.42),(1.45,.4,.47),.02,'iron')
    h.bar((-1.45,-1.25,0),(-1.05,-1.35,.6),.022,'plank'); h.bar((-1.25,-1.25,.62),(-.85,-1.42,.55),.022,'iron')
@model('l1_tavern','a9713f','a5553f')
def _(h,s):
    # one big fire with a pot, seats all round and an ale barrel under a small awning
    fire(h,s,-.35,-.75,.42)
    for x in(-1.0,.3): h.bar((x,-.75,0),(x,-.75,1.05),.04,'timber')
    h.bar((-1.1,-.75,1.02),(.4,-.75,1.02),.035,'timber'); h.bar((-.35,-.75,1.0),(-.35,-.75,.78),.012,'iron'); h.solid((-.35,-.75,.64),(.22,.22,.18),'iron',lambda d:.9+.3*d.z)
    logseat(h,-1.75,-.75,1.57,1.1); logseat(h,-.35,-1.85,0,1.2); logseat(h,1.05,-1.35,.95,1.0)
    for x in(-1.4,1.5): pole(h,x,1.7,1.35); pole(h,x,.35,1.95)
    a,b,c,d=V(-1.6,.1,2.05),V(1.7,.1,2.05),V(1.7,1.95,1.25),V(-1.6,1.95,1.25); sheet(h,a,b,c,d,'shutter',1.02,.16,7); hem(h,a,b,.17,'plaster',11)
    h.bar((-1.5,.35,1.93),(1.6,.35,1.93),.045)
    rope(h,(-1.4,.35,1.95),(-2.0,-.05,0)); rope(h,(1.5,.35,1.95),(2.1,-.05,0))
    h.block((0,.75,.62),(1.7,.5,.09),'plank',0,1.03)
    for x in(-.6,.6): h.barrel(x,.75,.24,.62)
    for x in(-.45,-.1,.4): h.limb([(x,.65,.70),(x,.65,.86)],[.055,.055],'gold',7,.9)
    h.barrel(-1.05,1.35,.24,.66); s['sack'](h,1.55,-.35,.2)
@model('l1_hunter','8f7350','6f8f7c')
def _(h,s):
    # a lean-to over a bed of straw, a hide on a frame and a rack of drying meat
    for x in(-1.45,.35): pole(h,x,-.05,1.55); pole(h,x,1.35,.62)
    h.bar((-1.55,-.05,1.53),(.45,-.05,1.53),.045)
    a,b,c,d=V(-1.6,-.3,1.68),V(.5,-.3,1.68),V(.5,1.55,.5),V(-1.6,1.55,.5); sheet(h,a,b,c,d,'shutter',1.0,.14); hem(h,a,b,.13,'sand',7)
    rope(h,(-1.45,-.05,1.5),(-1.85,-.65,0)); rope(h,(.35,-.05,1.5),(.75,-.6,0))
    h.solid((-.55,.65,.10),(.85,.42,.16),'hay',lambda d:.85+.2*d.z,dabs.ICO2,.12); h.block((-.95,.65,.20),(.42,.62,.12),'sand',.05,1.0)
    for x in(.85,1.75): h.bar((x,.95,0),(x,.75,1.45),.045)
    h.bar((.75,.93,.18),(1.85,.93,.18),.035); h.bar((.75,.76,1.38),(1.85,.76,1.38),.035)
    p=[(1.0,.28),(.94,.62),(1.02,.95),(.98,1.22),(1.3,1.12),(1.62,1.22),(1.58,.95),(1.66,.62),(1.6,.28),(1.3,.4)]
    h.face([V(x,.90-.17*(z-.18)/1.2-.05,z) for x,z in p],'plank',1.08,V(0,-1,.1)); h.face([V(x,.90-.17*(z-.18)/1.2+.02,z) for x,z in reversed(p)],'sand',.9,V(0,1,.1))
    for x,z in((1.0,.28),(.98,1.22),(1.62,1.22),(1.6,.28)): h.bar((x,.86,z),(.8 if x<1.3 else 1.8,.86,z+(.12 if z>1 else -.1)),.01,'sand')
    for x in(-.35,1.35): h.bar((x-.16,-1.25,0),(x+.03,-1.25,1.05),.032); h.bar((x+.16,-1.25,0),(x-.03,-1.25,1.05),.032)
    h.bar((-.45,-1.25,1.0),(1.45,-1.25,1.0),.03)
    for i in range(6): x=-.12+i*.26; h.solid((x,-1.25,.78),(.075,.05,.17),'roof' if i%2 else 'cloth',lambda d:.82+.2*d.z,dabs.ICO1,.1)
    h.bar((-1.55,-1.15,0),(-1.40,-.95,1.15),.022,'plank'); h.bar((-1.70,-1.05,0),(-1.45,-.95,1.2),.022,'plank')
    h.limb([(-1.25,-1.35,0),(-1.25,-1.35,.34)],[.23,.2],'timber',9,.95); cap(h,V(-1.25,-1.35,.34),V(0,0,1),.2)
@model('l1_fishery','8f7350','5f8792')
def _(h,s):
    # an awning, fish drying on lines, a net, and a raft pulled up in front
    for x in(-1.55,.15): pole(h,x,1.45,1.1); pole(h,x,.1,1.62)
    h.bar((-1.65,.1,1.6),(.25,.1,1.6),.045)
    a,b,c,d=V(-1.75,-.15,1.75),V(.35,-.15,1.75),V(.35,1.65,1.0),V(-1.75,1.65,1.0); sheet(h,a,b,c,d,'plaster',1.0,.14); hem(h,a,b,.14,'shutter',7)
    rope(h,(-1.55,.1,1.58),(-1.92,-.45,0))
    h.barrel(-1.2,.75,.23,.58); h.barrel(-.7,.95,.21,.52); s['crate'](h,-.15,.75,0,.44,.15); s['sack'](h,-1.35,.2,.18)
    for x in(.7,1.8): h.bar((x,1.35,0),(x,1.35,1.4),.045); h.bar((x,.25,0),(x,.25,1.4),.045); h.bar((x,.15,1.36),(x,1.45,1.36),.032)
    for y in(.35,.8,1.25):
        h.bar((.7,y,1.32),(1.8,y,1.32),.012,'sand')
        for i in range(4):
            x=.86+i*.26; h.solid((x,y,1.10),(.045,.035,.16),'stone',lambda d:.95+.2*d.z,dabs.ICO1,.05); h.face([V(x-.07,y,.90),V(x+.07,y,.90),V(x,y,.99)],'stone',1.05,V(0,-1,0)); h.face([V(x+.07,y,.90),V(x-.07,y,.90),V(x,y,.99)],'stone',.95,V(0,1,0))
    for i in range(6): y=-1.62+i*.2; h.limb([(-1.45,y,.12),(.55,y+.03,.12)],[.105,.1],'plank' if i%2 else 'timber',7,1.0); cap(h,V(.55,y+.03,.12),V(1,0,0),.1); cap(h,V(-1.45,y,.12),V(-1,0,0),.1)
    for x in(-1.05,.15): h.bar((x,-1.7,.24),(x,-.55,.24),.03,'sand')
    h.bar((-.45,-1.1,.2),(-.45,-1.1,1.35),.04); h.bar((-1.2,-1.35,.28),(.75,-.95,.34),.024,'plank'); h.block((.85,-.93,.30),(.34,.14,.05),'plank',.2,1.05)
    h.solid((1.35,-1.0,.14),(.36,.30,.17),'sand',lambda d:.75+.25*d.z,dabs.ICO2,.2)
    for k in range(6): a=k*1.05; h.solid((1.35+.34*math.cos(a),-1.0+.28*math.sin(a),.06),.055,'plank')
@model('l1_farm','8f7350','6f8f7c')
def _(h,s):
    # a small tool shelter and a scarecrow; the game grows the field around them
    for x in(-.75,.75): pole(h,x,.65,1.0); pole(h,x,-.45,1.5)
    h.bar((-.85,-.45,1.48),(.85,-.45,1.48),.045)
    a,b,c,d=V(-.95,-.7,1.62),V(.95,-.7,1.62),V(.95,.9,.9),V(-.95,.9,.9); sheet(h,a,b,c,d,'plaster',1.0,.12); hem(h,a,b,.13,'shutter',6)
    rope(h,(-.75,-.45,1.46),(-1.15,-1.0,0)); rope(h,(.75,-.45,1.46),(1.15,-1.0,0))
    h.solid((-.2,.2,.22),(.55,.42,.36),'hay',lambda d:.8+.25*d.z,dabs.ICO2,.16); s['sack'](h,.55,.05,.22); s['sack'](h,.45,.45,.2); s['crate'](h,-.62,-.55,0,.36,.2)
    h.bar((.35,-.75,0),(.62,-.45,1.3),.022,'plank'); h.block((.30,-.8,.0),(.3,.05,.1),'iron',.3,1.1)
    x,y=2.15,-1.1; h.bar((x,y,0),(x,y,1.75),.045); h.bar((x-.62,y,1.18),(x+.62,y,1.26),.035)
    h.limb([(x,y,.62),(x,y,.95),(x,y,1.30)],[.26,.2,.16],'shutter',8,1.0); h.limb([(x-.55,y,1.18),(x-.15,y,1.2)],[.085,.11],'shutter',7,1.03); h.limb([(x+.15,y,1.22),(x+.55,y,1.25)],[.11,.085],'shutter',7,1.03)
    h.solid((x,y,1.50),(.17,.16,.18),'sand',lambda d:.85+.2*d.z,dabs.ICO2,.06); h.limb([(x,y,1.60),(x,y,1.63)],[.32,.3],'hay',10,1.0); h.limb([(x,y,1.62),(x+.03,y,1.88)],[.17,.05],'hay',9,1.05)
    for e in(-.62,.62): h.solid((x+e,y,1.2),(.1,.05,.06),'hay',lambda d:1.0,dabs.ICO1,.3)
@model('l1_kitchen','a9713f','c08a4a')
def _(h,s):
    # one big pot for everyone
    fire(h,s,-.55,-.65,.42)
    for x,y in((-1.15,-.95),(.05,-.95),(-.55,.0)): h.bar((x,y,0),(-.55,-.63,1.55),.042)
    h.bar((-.55,-.65,1.5),(-.55,-.65,.95),.012,'iron')
    h.limb([(-.55,-.65,.36),(-.55,-.65,.48),(-.55,-.65,.72),(-.55,-.65,.90)],[.2,.34,.38,.33],'iron',12,1.15); h.limb([(-.55,-.65,.88),(-.55,-.65,.93)],[.38,.37],'iron',12,1.35); cap(h,V(-.55,-.65,.90),V(0,0,1),.33,'gold',.95)
    h.bar((-.45,-.62,.85),(-.2,-.5,1.28),.02,'plank')
    for x in(-1.55,1.6): pole(h,x,1.6,1.25); pole(h,x,.45,1.8)
    h.bar((-1.65,.45,1.78),(1.7,.45,1.78),.045)
    a,b,c,d=V(-1.75,.2,1.92),V(1.8,.2,1.92),V(1.8,1.82,1.15),V(-1.75,1.82,1.15); sheet(h,a,b,c,d,'plaster',1.0,.16,7); hem(h,a,b,.15,'shutter',12)
    rope(h,(-1.55,.45,1.76),(-1.95,-.1,0)); rope(h,(1.6,.45,1.76),(1.95,-.1,0))
    h.block((.1,.95,.56),(1.9,.55,.09),'plank',0,1.03)
    for x in(-.7,.9):
        for y in(.78,1.12): h.bar((x,y,0),(x,y,.58),.045)
    for x,c in((-.6,'cloth'),(-.38,'gold'),(-.48,'leaf')): h.solid((x,.95+.08*(c=='leaf'),.72),.1,c)
    h.limb([(.15,.95,.65),(.15,.95,.80)],[.1,.17],'roof',10,1.1); h.block((.65,.95,.65),(.36,.22,.05),'timber',.2,1.0); h.solid((.65,.95,.74),(.14,.08,.07),'sand')
    s['sack'](h,-1.25,1.1,.24); s['sack'](h,1.35,1.1,.22); h.barrel(1.35,.0,.22,.56)
    logseat(h,.75,-1.05,1.2,1.0); logseat(h,-.55,-1.75,0,1.1); h.logs(-1.7,-.55,0,.7,2,.09,'y')
@model('l1_herbalist','7f8f5a','6f8f7c')
def _(h,s):
    # a closed tent with bundles of herbs hanging in front
    X,Y0,Y1=1.05,-.25,1.6; top=1.95
    for y in(Y0,Y1): h.bar((-X-.08,y,-.02),(.10,y,top+.18),.045); h.bar((X+.08,y,-.02),(-.10,y,top+.18),.045)
    h.bar((0,Y0-.15,top),(0,Y1+.15,top),.045)
    for m in(-1,1): sheet(h,V(0,Y0-.1,top+.05),V(0,Y1+.1,top+.05),V(m*(X+.12),Y1+.1,.04),V(m*(X+.12),Y0-.1,.04),'plaster',1.0 if m<0 else .94,.06,6)
    h.face([V(-X,Y1,.02),V(X,Y1,.02),V(0,Y1,top)],'sand',.9,V(0,1,0)); h.face([V(-X,Y0,.02),V(X,Y0,.02),V(0,Y0,top)],'timber',.36,V(0,-1,0))
    h.face([V(-X,Y0-.03,.02),V(-.42,Y0-.08,.02),V(-.10,Y0-.05,1.3),V(0,Y0-.03,top)],'leaf',.95,V(0,-1,0)); h.face([V(X,Y0-.03,.02),V(.42,Y0-.08,.02),V(.10,Y0-.05,1.3),V(0,Y0-.03,top)],'leaf',.9,V(0,-1,0))
    for m in(-1,1): hem(h,V(m*(X+.12),Y0-.1,.16),V(m*(X+.12),Y1+.1,.16),.10,'leaf',8)
    for x in(-1.75,-.55): pole(h,x,-1.15,1.45,.04)
    h.bar((-1.85,-1.15,1.42),(-.45,-1.15,1.42),.035)
    for i,c in enumerate(('leaf','bloom','leaf','gold','leaf')):
        x=-1.62+i*.24; h.bar((x,-1.15,1.42),(x,-1.15,1.25),.01,'sand'); h.solid((x,-1.15,1.08),(.085,.08,.2),c,lambda d:.78+.25*d.z,dabs.ICO1,.25); h.solid((x,-1.15,1.22),(.045,.045,.05),'sand')
    h.block((1.15,-1.1,.52),(1.1,.5,.07),'plank',.08,1.03)
    for x,y in((.72,-1.3),(.72,-.95),(1.6,-1.25),(1.6,-.9)): h.bar((x,y,0),(x,y,.54),.035)
    h.limb([(.95,-1.1,.60),(.95,-1.1,.76)],[.08,.14],'stone',9,1.1); h.bar((.95,-1.1,.7),(1.05,-1.05,.92),.02,'plank')
    for x,c in((1.25,'shutter'),(1.42,'bloom'),(1.56,'gold')): h.limb([(x,-1.05,.59),(x,-1.05,.70),(x,-1.05,.76)],[.05,.055,.025],c,8,1.1)
    h.solid((-1.5,.35,.12),(.24,.24,.14),'plank',lambda d:.8+.2*d.z,dabs.ICO2); h.shrub(-1.5,.35,.2,12); h.shrub(-1.62,.95,.24,14,'gold'); h.shrub(1.62,.55,.22,10); s['pot'](h,1.6,1.2,.16,.24,'roof','leaf') if 0 else None
# ---------- LEVEL 2: logs, planks and thatch
def thatch(h,*a,**k): h.gable(*a,color='roof',fill='plank',**k)
@model('l2_town_hall','b59868','5b7b66')
def _(h,s):
    B=h.stone_box(-2.0,2.0,-.95,1.45,0,.30,'stone',5); W=h.log_box(-1.95,1.95,-.9,1.4,.30,1.55) or h.sides(-1.95,1.95,-.9,1.4,.30)
    thatch(h,-1.95,1.95,-.9,1.4,1.55,3.05,'x',.34,.32,.07)
    # porch on log posts
    for x in(-.75,.75): h.bar((x,-1.75,0),(x,-1.75,1.5),.085,'timber',1,8)
    h.gable(-.75,.75,-1.75,-.2,1.5,2.35,'y',.22,.12,.04,'roof','plank'); h.block((0,-1.35,0),(1.7,.95,.16),'plank',0,.95)
    h.door(W[0],1.95,.78,1.2,'timber',False)
    for u in(.65,3.25): h.window(W[0],u,.42,.42,.46,True,True)
    h.window(W[1],1.15,.42,.42,.46,True); h.window(W[3],1.15,.42,.42,.46,True); h.chimney(1.35,.55,1.6,3.35,.36,'stone')
    s['flagpole'](h,-2.15,-1.55,0,2.3,'cloth',.55); h.barrel(2.25,-.6); s['crate'](h,2.3,-1.15,0,.4,.2); logseat(h,-1.35,-1.9,.1,.9)
@model('l2_woodcutter','b59868','5b7b66')
def _(h,s):
    W=h.log_box(-1.55,.35,-.55,1.25,.0,1.35) or h.sides(-1.55,.35,-.55,1.25,0)
    thatch(h,-1.55,.35,-.55,1.25,1.35,2.5,'x',.28,.22,.05); h.door(W[0],.62,.6,1.05,'timber',False); h.window(W[0],1.4,.45,.36,.4,True); h.window(W[3],.9,.45,.36,.4,True)
    # open saw shed
    for y in(-.5,1.2): h.bar((1.65,y,0),(1.65,y,1.15),.065,'timber',1,7)
    h.quad([V(.3,-.75,1.62),V(1.9,-.75,1.08),V(1.9,1.42,1.08),V(.3,1.42,1.62)],'plank',.98,V(.3,0,.95))
    for i in range(7): y=-.7+i*.33; h.bar((.3,y,1.65),(1.9,y,1.11),.03,'timber',1.05)
    h.logs(1.05,.55,0,1.3,3,.13,'y')
    for x in(.55,1.25): h.bar((x,-1.5,0),(x,-1.0,.62),.035); h.bar((x,-1.0,0),(x,-1.5,.62),.035)
    h.limb([(.2,-1.25,.52),(1.65,-1.25,.52)],[.12,.11],'plank',8,.95); cap(h,V(.2,-1.25,.52),V(-1,0,0),.12); cap(h,V(1.65,-1.25,.52),V(1,0,0),.11); h.limb([(-.75,-1.35,0),(-.75,-1.35,.34)],[.22,.2],'timber',9,1); cap(h,V(-.75,-1.35,.34),V(0,0,1),.21); h.bar((-.75,-1.35,.34),(-.45,-1.45,.82),.022,'plank'); h.block((-.77,-1.35,.33),(.16,.05,.2),'iron',.2,1.1)
@model('l2_storehouse','b59868','5b7b66')
def _(h,s):
    for x in(-1.7,0,1.7):
        for y in(-.85,1.25): h.block((x,y,0),(.34,.34,.34),'stone',.1,1)
    h.block((0,.2,.32),(3.7,2.5,.12),'timber',0,.95); W=h.plank_box(-1.75,1.75,-.95,1.35,.44,1.75)
    h.gable(-1.75,1.75,-.95,1.35,1.75,3.0,'x',.32,.26,.05,'roof','plank')
    h.door(W[0],1.3,1.0,1.15,'timber',False); h.block((-.45,-1.25,0),(1.2,.5,.22),'plank',0,.95); h.block((-.45,-1.1,.2),(1.2,.3,.2),'plank',0,1)
    h.window(W[0],2.75,.55,.4,.4,False); h.window(W[1],1.15,.5,.42,.42,True)
    s['crate'](h,1.0,-1.45,0,.46,.15); s['crate'](h,1.5,-1.35,0,.42,-.2); s['sack'](h,-1.45,-1.35,.23); s['sack'](h,-1.8,-1.2,.2); h.barrel(1.95,-1.0,.21,.55)
@model('l2_quarry','b59868','5b7b66')
def _(h,s):
    W=h.stone_box(-1.6,.25,-.25,1.35,0,.55,'stone',6); W=h.plank_box(-1.55,.2,-.2,1.3,.55,1.4)
    h.gable(-1.55,.2,-.2,1.3,1.4,2.35,'x',.26,.22,.05,'roof','plank'); h.door(h.sides(-1.6,.25,-.25,1.35,0)[0],.6,.58,1.05,'timber',False); h.window(W[0],1.3,.18,.34,.36,True)
    # a crane made of beams
    h.bar((1.05,.55,0),(1.05,.55,2.3),.075,'timber',1,7); h.bar((.75,.55,2.2),(1.95,-.55,2.2),.06,'timber',1,6); h.bar((1.05,.55,1.4),(1.55,-.05,2.15),.045); h.bar((1.9,-.5,2.18),(1.9,-.5,1.05),.018,'sand'); h.block((1.9,-.5,.68),(.46,.38,.36),'stone',.3,1.05)
    for x,y,z,t in((.6,-1.35,0,.1),(1.1,-1.25,0,-.1),(.85,-1.3,.32,.3),(1.6,-1.4,0,.2)): h.block((x,y,z),(.46,.36,.31),'stone',t,1.0)
    for x,y,r in((1.55,1.1,.4),(1.1,1.35,.3),(-1.5,-1.05,.26),(-1.15,-1.35,.18)): s['rough'](h,x,y,r)
@model('l2_tavern','b59868','a5553f')
def _(h,s):
    h.stone_box(-1.8,1.35,-.65,1.5,0,.28,'stone',5); W=h.log_box(-1.75,1.3,-.6,1.45,.28,1.55) or h.sides(-1.75,1.3,-.6,1.45,.28)
    thatch(h,-1.75,1.3,-.6,1.45,1.55,2.95,'x',.32,.28,.06); h.door(W[0],1.0,.72,1.18,'timber',False); h.window(W[0],2.2,.4,.5,.48,True,True); h.window(W[1],1.0,.4,.42,.46,True); h.window(W[3],1.0,.4,.42,.46,True)
    h.chimney(-1.25,.7,1.6,3.3,.36,'stone')
    for x in(.15,1.75): pole(h,x,-1.65,1.25,.055)
    a,b,c,d=V(0,-.55,1.55),V(1.9,-.55,1.55),V(1.9,-1.8,1.22),V(0,-1.8,1.22); sheet(h,a,b,c,d,'shutter',1.02,.08); hem(h,c,d,.14,'plaster',8)
    s['sign'](h,W[0],.35,1.12,[]); s['table'](.95,-1.2,0) if 0 else h.block((.95,-1.2,.44),(1.1,.46,.07),'plank',0,1.05)
    for x in(.55,1.35): h.bar((x,-1.2,0),(x,-1.2,.45),.05)
    for y in(-1.62,-.8): logseat(h,.95,y,0,1.0)
    h.barrel(-1.45,-1.0,.23,.6); h.barrel(-1.0,-1.1,.23,.6); fire(h,s,-1.0,-1.95,.28)
# ---------- things of a camp, the game uses them as they are
@model('camp_well','a9713f','6f8f7c')
def _(h,s):
    # a hollow log over the spring, a crossbar and a bucket on a rope
    for k in range(10):
        a=math.tau*k/10; h.limb([(.44*math.cos(a),.44*math.sin(a),-.05),(.42*math.cos(a),.42*math.sin(a),.50+.05*(k%3))],[.145,.135],'plank' if k%2 else 'timber',7,1.0); cap(h,V(.42*math.cos(a),.42*math.sin(a),.50+.05*(k%3)),V(0,0,1),.13)
    h.face([V(.36*math.cos(math.tau*k/12),.36*math.sin(math.tau*k/12),.38) for k in range(12)],'glass',1.0,V(0,0,1))
    for x in(-.72,.72): h.bar((x,.02,-.05),(x*.97,0,1.42),.05); h.bar((x*1.02,-.16,1.26),(x*.94,.14,1.58),.032)
    h.bar((-.86,0,1.40),(.86,0,1.40),.05,'timber',1,7); h.bar((.86,0,1.40),(.98,0,1.18),.025)
    h.bar((.08,0,1.38),(.08,0,.98),.014,'sand'); h.limb([(.08,0,.72),(.08,0,.94)],[.11,.14],'plank',9,1.1); h.limb([(.08,0,.80),(.08,0,.84)],[.133,.136],'iron',9,1.0); h.bar((-.04,0,.93),(.08,0,1.02),.012,'iron'); h.bar((.20,0,.93),(.08,0,1.02),.012,'iron')
    h.limb([(-.62,-.62,0),(-.62,-.62,.24)],[.13,.16],'plank',9,1.05); cap(h,V(-.62,-.62,.20),V(0,0,1),.13,'glass',1.0)
@model('camp_seat','a9713f','6f8f7c')
def _(h,s):
    # half a log on two short feet, with a stump to put a cup on
    n=8; r=.21; L=.62
    P=lambda x,k:V(x,-r*math.cos(math.pi*k/n),.36-r*.85*math.sin(math.pi*k/n))
    for k in range(n): h.quad([P(-L,k),P(L,k),P(L,k+1),P(-L,k+1)],'timber',.98,V(0,-math.cos(math.pi*(k+.5)/n),-math.sin(math.pi*(k+.5)/n)))
    h.quad([V(-L,-r,.36),V(L,-r,.36),V(L,r,.36),V(-L,r,.36)],'plank',1.14,V(0,0,1))
    for x,m in((-L,-1),(L,1)): h.face([P(x,k) for k in range(n+1)],'plank',1.05,V(m,0,0))
    for x in(-.38,.38): h.block((x,0,0),(.13,.34,.24),'timber',0,.9)
    h.limb([(.98,.05,0),(.98,.05,.30)],[.19,.17],'timber',9,.95); cap(h,V(.98,.05,.30),V(0,0,1),.17); h.limb([(.96,.03,.31),(.96,.03,.41)],[.045,.05],'sand',8,1.1)
# where the smoke of an open fire starts, as the game counts it: x, up, towards the front
FIRES={'l1_town_hall':[(-1.0,.6,2.0)],'l1_tavern':[(-.35,1.0,.75)],'l1_kitchen':[(-.55,1.0,.65)],'l2_tavern':[(-1.0,.6,1.95)]}


def build(name):
    make,_,_=M[name]; dabs.R=house_kit.R=random.Random(19);  # dabs.start would empty the scene
    space={k:v for k,v in vars(house_kit).items() if not k.startswith('__')}
    h=house_kit.House(name); space['h']=h; exec(compile(SHARED,'shared.py','exec'),space); make(h,space); h.done(); return bpy.data.objects[name]
def mark(title,at=(0,0,0)):
    node=bpy.data.objects.new(title,None); node.location=at; bpy.context.scene.collection.objects.link(node)
if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name in sys.argv[1:] or M:
        points=[v.co for v in build(name).data.vertices]
        print('%-18s กว้าง %.2f ถึง %.2f  หน้าไปหลัง %.2f ถึง %.2f  สูง %.2f  %d จุด'%(name,*[f(p[k] for p in points) for k in(0,1) for f in(min,max)],max(p[2] for p in points),len(points)))
        if name[0]=='l': mark('paint_%s_%s_%s'%(name[1:],M[name][1],M[name][2]))
        for i,(x,up,z) in enumerate(FIRES.get(name,[])+house_kit.TOPS.get(name,[])): mark('smoke_%s_%d'%(name[1:],i),(x,-z,up))
        for i,(x,up,z) in enumerate(FIRES.get(name,[])): mark('fire_%s_%d'%(name[1:],i),(x,-z,.08))
    if len(sys.argv)<2: bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUT),export_materials='NONE')
