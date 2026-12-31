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
OUT=os.path.join(HERE,'..','..','assets','models','levels.glb'); OUT_THEMES=os.path.join(HERE,'..','..','assets','models','themes.glb')
# the player's village speaks one language: painted shingles in warm colours. Roofs of straw, grass, slate and boat boards are kept for other villages in themes.glb:
# the wooden homes l2_home_* and the first version of these buildings, named old_*
OLD=False
def one(kind,is_main=False): return 'shingle' if not OLD and (kind in('thatch','sod','slate','hull') or is_main and kind=='board') else kind
low=lambda old,new:old if OLD else new
V=lambda *a:Vector(a[0] if len(a)==1 else a); M={}
def model(n,roof,sh='5b7b66'):
    def d(f): M[n]=(f,roof,sh); return f
    return d
# ---------- soft things: a dim inside under round strokes that turn to the camera, like the trees of the game
def puff(h,c,r,color='leaf',count=None,size=.12,squash=.88,dark=.30,long=1.0,seed=0):
    c=V(*c); q=random.Random(hash((round(c.x*50),round(c.y*50),round(c.z*50),seed))); count=count or max(12,int(75*(r/.4)**1.6)); low=dark if color=='leaf' else .62
    h.solid(c,(r*.78,r*.78,r*.78*squash),color,lambda d:low+.22*(d.z+1)/2,dabs.ICO1,.12)
    for k in range(count):
        z=1-1.75*(k+.5)/count; a=k*2.39996+q.random()*.8; w=math.sqrt(max(0,1-z*z)); d=V(w*math.cos(a),w*math.sin(a),z); p=c+V(d.x,d.y,d.z*squash)*r*q.uniform(.84,1.08); g=q.uniform(.80,1.25)*size
        l=max(.05,min(1.1,(.52+.46*d.z if color=='leaf' else (.56+.30*d.z if color=='hay' else .86+.20*d.z))+q.gauss(0,.08))); h.facing_dab(p,g*long,g*q.uniform(.62,.86)/long,color,l,d*.7+V(0,0,.5))
def berry(h,p,r,color):
    """a round fruit or flower with a light spot"""
    p=V(*p); h.facing_dab(p,r,r,color,.80,V(0,-.3,1)); h.facing_dab(p+V(0,-.03,r*.45),r*.42,r*.36,color,1.12,V(0,-.3,1))
def bush(h,x,y,r=.3,blooms=0,color='bloom'):
    """takes the place of the stiff shrub of house_kit"""
    puff(h,(x,y,r*.72),r*1.02,'leaf',size=max(.075,r*.36)); q=random.Random(int(x*91+y*37)+5)
    for k in range(min(blooms,10)): a=k*2.4+q.random(); e=q.uniform(.15,1.2); berry(h,(x+r*1.12*math.cos(a)*math.cos(e),y+r*1.12*math.sin(a)*math.cos(e),r*.74+r*.98*math.sin(e)),r*.13+.018,color)
def hay(h,x,y,r,tall=.8,seed=1):
    puff(h,(x,y,r*tall*.55),r*.95,'hay',int(150*r/.36),.085,tall,long=2.3,seed=seed)
def fleece(h,x,y,z,r): puff(h,(x,y,z),r,'plaster',34,.085,.85)
def crown(h,x,y,z,r,fruit=None):
    """a small tree top of several puffs"""
    for dx,dy,dz,k in((0,0,.22,.74),(-.62,.12,-.18,.60),(.60,-.10,-.12,.62),(.06,.58,-.05,.56),(-.02,-.58,-.16,.58)): puff(h,(x+dx*r,y+dy*r,z+dz*r),r*k,'leaf',size=.13,dark=.18+.12*(dz>0))
    if fruit:
        q=random.Random(int(x*100)+7)
        for k in range(15): a=k*2.4+q.random(); e=q.uniform(-.35,.9); berry(h,(x+r*1.16*math.cos(a)*math.cos(e),y+r*1.16*math.sin(a)*math.cos(e),z+r*.98*math.sin(e)),.068,fruit)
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
    hay(h,-.55,.65,0.64,0.35); h.block((-.95,.65,.20),(.42,.62,.12),'sand',.05,1.0)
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
    hay(h,-.2,.2,0.48,0.74); s['sack'](h,.55,.05,.22); s['sack'](h,.45,.45,.2); s['crate'](h,-.62,-.55,0,.36,.2)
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
    h.solid((-1.5,.35,.12),(.24,.24,.14),'plank',lambda d:.8+.2*d.z,dabs.ICO2); bush(h,-1.5,.35,.2,12); bush(h,-1.62,.95,.24,14,'gold'); bush(h,1.62,.55,.22,10); s['pot'](h,1.6,1.2,.16,.24,'roof','leaf') if 0 else None
# ---------- LEVEL 2: logs, planks and thatch
# seen from above a building is its roof: every one gets its own shape, stuff and colour, and most are low
def clay(h,point,L,run):
    """small brick-orange tiles, each its own tone"""
    h.tiles(point,L,run,'roof',.21,.21,.0,.035); h.quad([point(0,0,-.05),point(1,0,-.05),point(1,1,-.05),point(0,1,-.05)],'timber',.4,V(0,0,-1))
    for k in range(5): h.quad([point(k/5,.01,-.004),point((k+1)/5,.01,-.004),point((k+1)/5,1,-.004),point(k/5,1,-.004)],'roof',.62)
def cover(h,point,L,run,kind):
    if kind=='clay': return clay(h,point,L,run)
    """one slope; point(u along the eave, v up, lift) gives the place"""
    grid=lambda n,m,f:[f(i/n,(i+1)/n,j/m,(j+1)/m) for i in range(n) for j in range(m)]
    R=dabs.R; up=V(0,0,1); col={'slate':'slate','board':'plank'}.get(kind,'roof')   # hull: boards painted in the colour of the roof
    grid(6,1,lambda a,b,c,d:(h.quad([point(a,c,-.004),point(b,c,-.004),point(b,d,-.004),point(a,d,-.004)],col,1.0 if kind=='sod' else .66,up,.5),h.quad([point(a,c,-.07),point(b,c,-.07),point(b,d,-.07),point(a,d,-.07)],'timber',.35,-up)))
    if kind=='shingle': h.tiles(point,L,run,'roof',.25,.31)
    elif kind=='slate': h.tiles(point,L,run,'slate',.30,.40,.06,.06)
    elif kind=='thatch':
        h.tiles(point,L,run,'roof',.42,.12,0,.10)
        for i in range(6): h.bar(point(i/6,.01,.0),point((i+1)/6,.01,.0),.065,'roof',.80,6)
    elif kind in('board','hull'):
        n=max(3,round(L/.26))
        for i in range(n): a,b=i/n+.004,(i+1)/n-.004; e=R.uniform(-.03,.0); h.quad([point(a,e,.03),point(b,e,.03),point(b,1,.03),point(a,1,.03)],col,R.uniform(.80,1.08),up,R.random())
        for v in(.22,.72): h.bar(point(0,v,.05),point(1,v,.05),.028,'timber',1.0)
    elif kind=='sod':
        n,m=max(4,round(L/.3)),max(3,round(run/.3)); H={}
        z=lambda i,j:H.setdefault((i,j),R.uniform(.05,.12))
        for i in range(n):
            for j in range(m): h.quad([point(i/n,j/m,z(i,j)),point((i+1)/n,j/m,z(i+1,j)),point((i+1)/n,(j+1)/m,z(i+1,j+1)),point(i/n,(j+1)/m,z(i,j+1))],'roof',R.uniform(.96,1.05),up,.5)   # leaves have holes in the game
        for k in range(int(L*run*85)):
            l=R.uniform(.62,1.02); h.facing_dab(point(R.uniform(.02,.98),R.uniform(.03,.99),R.uniform(.10,.15)),R.uniform(.10,.15),R.uniform(.07,.11),'leaf',l,V(0,0,1))
        for k in range(int(L*run*3)): berry(h,point(R.uniform(.06,.94),R.uniform(.1,.92),.20),R.uniform(.03,.045),R.choice(['bloom','gold','plaster']))
        h.bar(point(0,.0,.05),point(1,.0,.05),.06,'timber',.95,6)
def roof(h,x0,x1,y0,y1,z,pts,axis='x',kind='shingle',over=.26,ends=.22,sag=.05,close=(1,1),fill='plank'):
    """a long roof with any section: pts are (0..1 across, height), front to back, or left to right when the ridge runs along y"""
    kind=one(kind)
    if axis=='x': A,B,C,D=x0,x1,y0,y1; pos=lambda l,c,t:V(l,C+(D-C)*c,t)
    else: A,B,C,D=y0,y1,x0,x1; pos=lambda l,c,t:V(C+(D-C)*c,l,t)
    out=lambda t:(pos(1,0,0)-pos(0,0,0))*t; wide=D-C; top=max(t for _,t in pts); P=[list(q) for q in pts]
    prof=lambda c:next(a[1]+(b[1]-a[1])*(c-a[0])/(b[0]-a[0]) for a,b in zip(pts,pts[1:]) if c<=b[0]+1e-6)
    for i,j in((0,1),(-1,-2)):
        k=(P[j][1]-P[i][1])/(P[j][0]-P[i][0]); d=over/wide*(-1 if i==0 else 1)/math.hypot(1,k/wide)*1.05; P[i]=[P[i][0]+d,P[i][1]+k*d]
    low=min(t for _,t in P); L=B-A+2*ends; dip=lambda u,t:sag*(1-(2*u-1)**2)*(t-low)/(top-low)
    for a,b in zip(P,P[1:]):
        if a[1]>b[1]: a,b=b,a
        e,f=pos(0,a[0],a[1]),pos(0,b[0],b[1]); n=(f-e).cross(out(1)).normalized(); n=n if n.z>0 else -n
        def point(u,v,l=0,a=a,b=b,n=n): c,t=a[0]+(b[0]-a[0])*v,a[1]+(b[1]-a[1])*v; return pos(A-ends+L*u,c,t-dip(u,t)+.06)+n*l
        cover(h,point,L,(f-e).length,kind)
        for u in(0,1): q=out(.02 if u else -.02); h.bar(point(u,-.01,.0)+q,point(u,1,.0)+q,.06,'timber',.95)
    for i,(c,t) in enumerate(P):
        peak=t>=top-1e-6
        if not peak and i in(0,len(P)-1): continue
        for k in range(6):
            q=[pos(A-ends+L*u,c,t-dip(u,t)+(.12 if kind!='thatch' else .15)) for u in(k/6,(k+1)/6)]; h.bar(q[0],q[1],{'thatch':.12,'sod':.085}.get(kind,.065) if peak else .045,{'board':'timber','hull':'timber','sod':'timber','slate':'slate'}.get(kind,'roof'),.92,6)
        if kind=='thatch' and peak and 0<i<len(P)-1:
            for k in range(5):
                l=A+(B-A)*(k+.5)/5; m=.30/wide
                for g in(-1,1): h.bar(pos(l-.10,c-g*m,t-.05),pos(l+.10,c+g*m*.2,t+.30),.022,'timber')
    for u,on in zip((0,1),close):
        if not on: continue
        l=B if u else A; q=out(1 if u else -1); n=max(4,round(wide/.19))
        for i in range(0 if fill!='plank' else n): a,b=i/n,(i+1)/n-.012/wide; h.quad([pos(l,a,z),pos(l,b,z),pos(l,b,max(z+.01,prof(b))),pos(l,a,max(z+.01,prof(a)))],'plank',dabs.R.choice([.74,.84,.93]),q)
        h.bar(pos(l,0,z)+q*.02,pos(l,1,z)+q*.02,.05)
        if axis=='y': w=house_kit.Side((x0,y0),(1,0),x1-x0,z) if u==0 else house_kit.Side((x1,y1),(-1,0),x1-x0,z)
        else: w=house_kit.Side((x0,y1),(0,-1),y1-y0,z) if u==0 else house_kit.Side((x1,y0),(0,1),y1-y0,z)
        h.gables.append(w)
        if fill!='plank':   # a wall of plaster or stone, plaster gets a wooden frame
            g=lambda x,w=w,flip=(axis=='x')==(u==0):prof(min(1,max(0,1-x/w.L if flip else x/w.L)))-z; m=10
            for i in range(m): a,b=w.L*i/m,w.L*(i+1)/m; h.quad([w.at(a,0),w.at(b,0),w.at(b,max(.005,g(b))),w.at(a,max(.005,g(a)))],{'t':'plaster','y':'hay','s':'stone'}[fill],.96,w.n,.5)
            H=top-z; c=max(range(1,20),key=lambda i:g(w.L*i/20))/20*w.L
            if fill=='s':
                for i in range(int(w.L*H*3)): a=dabs.R.uniform(.2,.32); x,y=dabs.R.uniform(.1,w.L-.1-a),dabs.R.uniform(0,H*.8); 0 if y+.15>min(g(x),g(x+a)) else h.quad([w.at(x,y,.02),w.at(x+a,y,.02),w.at(x+a,y+.14,.02),w.at(x,y+.14,.02)],'stone',dabs.R.choice([.76,.88,1.05]),w.n)
            else:
                h.beam(w,(0,.05),(w.L,.05),.12,.055); h.beam(w,(c,0),(c,H-.05),.09,.045)
                for d in(-1,1): x=c+d*w.L*.27; h.beam(w,(x,0),(x,max(.05,g(x)-.03)),.075,.04); h.beam(w,(c+d*w.L*.25,.06),(c+d*.04,H*.60),.07,.036)
    for c,t,m in((0,pts[0][1],-1),(1,pts[-1][1],1)):
        if t>z+.02: h.quad([pos(A,c,z),pos(B,c,z),pos(B,c,t),pos(A,c,t)],{'t':'plaster','y':'hay','s':'stone'}.get(fill,'plank'),.92,(pos(0,1,0)-pos(0,0,0)).normalized()*m)
gab=lambda z,top,at=.5:[(0,z),(at,top),(1,z)]
barn=lambda z,top,k=.17:[(0,z),(k,z+(top-z)*.60),(.5,top),(1-k,z+(top-z)*.60),(1,z)]
round_top=lambda z,top:[(0,z),(.07,z+(top-z)*.34),(.22,z+(top-z)*.70),(.5,top),(.78,z+(top-z)*.70),(.93,z+(top-z)*.34),(1,z)]
def hip(h,x0,x1,y0,y1,z,top,ridge=.5,kind='shingle',over=.30):
    """slopes on all four sides; ridge 0 makes a pyramid"""
    kind=one(kind)
    xm,ym=(x0+x1)/2,(y0+y1)/2; X=(x1-x0)/2; Y=(y1-y0)/2; k=(top-z)/min(X,Y); e=z-over*k*.85; X+=over; Y+=over
    d=V(ridge/2,0,0) if X>=Y else V(0,ridge/2,0); a=[V(xm-X,ym-Y,e),V(xm+X,ym-Y,e),V(xm+X,ym+Y,e),V(xm-X,ym+Y,e)]; m=V(xm,ym,top)
    t=[m-d,m+d,m+d,m-d] if X>=Y else [m-d,m-d,m+d,m+d]
    slopes(h,a,t,kind)
    if ridge: h.bar(m-d+V(0,0,.10),m+d+V(0,0,.10),.12 if kind=='thatch' else .07,'roof',.92,6)
def slopes(h,a,t,kind):
    N=len(a); mid=sum(a,V(0,0,0))/N
    for i in range(N):
        p,q,c,d=a[i],a[(i+1)%N],t[(i+1)%N],t[i]; n=(q-p).cross((c+d)/2-p).normalized(); n=n if n.z>0 else -n
        def point(u,v,l=0,p=p,q=q,c=c,d=d,n=n): return p.lerp(q,u).lerp(d.lerp(c,u),v)+n*l+V(0,0,.05)
        cover(h,point,((q-p).length+(c-d).length)/2,((c+d)/2-(p+q)/2).length,kind); h.bar(p+V(0,0,.09),d+V(0,0,.11),.06,'timber' if kind in('sod','board') else 'roof',.88,6); h.bar(p,q,.04,'timber',.9)
def cone(h,x,y,r,z,top,kind='thatch',n=10,over=.30):
    k=(top-z)/r; ring=[V(x+(r+over)*math.cos(math.tau*(i+.5)/n-math.pi/2),y+(r+over)*math.sin(math.tau*(i+.5)/n-math.pi/2),z-over*k*.7) for i in range(n)]
    slopes(h,ring,[V(x,y,top)]*n,kind); h.limb([(x,y,top-.02),(x,y,top+.16),(x,y,top+.30)],[.13,.09,.02],'roof',7,.95)
def roundwall(h,x,y,r,z,wall,n=10):
    """staves in a ring; returns the front side"""
    p=lambda k,t,R0=r:V(x+R0*math.cos(math.tau*k/n-math.pi/2),y+R0*math.sin(math.tau*k/n-math.pi/2),t)
    for i in range(n):
        a,b=i-.5,i+.5; o=(p(i,0)-V(x,y,0)).normalized(); h.quad([p(a,0,r+.06),p(b,0,r+.06),p(b,z,r+.06),p(a,z,r+.06)],'stone',.95,o)
        for k in range(4): e,f=p(a,0).lerp(p(b,0),k/4+.01),p(a,0).lerp(p(b,0),(k+1)/4-.01); h.quad([e+V(0,0,z),f+V(0,0,z),f+V(0,0,wall),e+V(0,0,wall)],'plank',dabs.R.choice([.76,.86,.96]),o)
        h.bar(p(a,z),p(a,wall),.05); h.bar(p(a,wall),p(b,wall),.05)
    a,b=p(-.5,0),p(.5,0); return house_kit.Side((a.x,a.y),(b.x-a.x,b.y-a.y),(b-a).length,z)
@model('l2_town_hall','7d5873','5b7b66')
def _(h,s):
    B=h.stone_box(-2.0,2.0,-.95,1.45,0,.30,'stone',5); W=h.log_box(-1.95,1.95,-.9,1.4,.30,1.55) or h.sides(-1.95,1.95,-.9,1.4,.30)
    hip(h,-1.95,1.95,-.9,1.4,1.55,2.45,1.9,'shingle',.34)
    L=h.plank_box(-.72,.72,-.22,.78,2.0,2.72) or h.sides(-.72,.72,-.22,.78,2.0); [h.window(L[0],u,.36,.28,.26,False) for u in(.38,1.06)]; hip(h,-.72,.72,-.22,.78,2.72,3.22,.55,'shingle',.20); h.bar((0,.28,3.2),(0,.28,3.62),.028,'timber'); h.solid((0,.28,3.66),.065,'gold')
    # porch on log posts
    for x in(-.75,.75): h.bar((x,-1.75,0),(x,-1.75,1.5),.085,'timber',1,8)
    roof(h,-.75,.75,-1.75,-.55,1.5,gab(1.5,2.02),'y',over=.2,ends=.1,close=(1,0)); h.block((0,-1.35,0),(1.7,.95,.16),'plank',0,.95)
    h.door(W[0],1.95,.78,1.2,'timber',False)
    for u in(.65,3.25): h.window(W[0],u,.42,.42,.46,True,True)
    h.window(W[1],1.15,.42,.42,.46,True); h.window(W[3],1.15,.42,.42,.46,True); h.chimney(1.35,.55,1.6,2.75,.36,'stone')
    s['flagpole'](h,-2.15,-1.55,0,2.3,'cloth',.55); h.barrel(2.25,-.6); s['crate'](h,2.3,-1.15,0,.4,.2); logseat(h,-1.35,-1.9,.1,.9)
@model('l2_woodcutter','3f7d2e','5b7b66')
def _(h,s):
    W=h.log_box(-1.55,.35,-.55,1.25,.0,1.35) or h.sides(-1.55,.35,-.55,1.25,0)
    roof(h,-1.55,.35,-.55,1.25,1.35,[(0,1.42),(1,2.12)],'y',one('board',True),over=.22,ends=.24,sag=0); h.door(W[0],.62,.6,1.05,'timber',False); h.window(W[0],1.4,.45,.36,.4,True); h.window(W[3],.9,.45,.36,.4,True)
    # open saw shed
    for y in(-.5,1.2): h.bar((1.65,y,0),(1.65,y,1.15),.065,'timber',1,7)
    roof(h,.55,1.80,-.62,1.28,1.1,[(0,1.62),(1,1.12)],'y',low('sod','board'),over=.14,ends=.12,sag=0,close=(0,0))
    h.logs(1.05,.55,0,1.3,3,.13,'y')
    for x in(.55,1.25): h.bar((x,-1.5,0),(x,-1.0,.62),.035); h.bar((x,-1.0,0),(x,-1.5,.62),.035)
    h.limb([(.2,-1.25,.52),(1.65,-1.25,.52)],[.12,.11],'plank',8,.95); cap(h,V(.2,-1.25,.52),V(-1,0,0),.12); cap(h,V(1.65,-1.25,.52),V(1,0,0),.11); h.limb([(-.75,-1.35,0),(-.75,-1.35,.34)],[.22,.2],'timber',9,1); cap(h,V(-.75,-1.35,.34),V(0,0,1),.21); h.bar((-.75,-1.35,.34),(-.45,-1.45,.82),.022,'plank'); h.block((-.77,-1.35,.33),(.16,.05,.2),'iron',.2,1.1)
@model('l2_storehouse','557596','5b7b66')
def _(h,s):
    for x in(-1.7,0,1.7):
        for y in(-.85,1.25): h.block((x,y,0),(.34,.34,.34),'stone',.1,1)
    h.block((0,.2,.32),(3.7,2.5,.12),'timber',0,.95); W=h.plank_box(-1.75,1.75,-.95,1.35,.44,1.75)
    roof(h,-1.75,1.75,-.95,1.35,1.75,barn(1.75,2.80),over=.20)
    h.door(W[0],1.3,1.0,1.15,'timber',False); h.block((-.45,-1.25,0),(1.2,.5,.22),'plank',0,.95); h.block((-.45,-1.1,.2),(1.2,.3,.2),'plank',0,1)
    h.window(W[0],2.75,.55,.4,.4,False); h.window(W[1],1.15,.5,.42,.42,True)
    s['crate'](h,1.0,-1.45,0,.46,.15); s['crate'](h,1.5,-1.35,0,.42,-.2); s['sack'](h,-1.45,-1.35,.23); s['sack'](h,-1.8,-1.2,.2); h.barrel(1.95,-1.0,.21,.55)
@model('l2_quarry','8b8f98','5b7b66')
def _(h,s):
    W=h.stone_box(-1.6,.25,-.25,1.35,0,.55,'stone',6); W=h.plank_box(-1.55,.2,-.2,1.3,.55,1.4)
    roof(h,-1.55,.2,-.2,1.3,1.4,[(0,1.4),(1,1.92)],'x','slate',sag=0); h.door(h.sides(-1.6,.25,-.25,1.35,0)[0],.6,.58,1.05,'timber',False); h.window(W[0],1.3,.18,.34,.36,True)
    # a crane made of beams
    h.bar((1.05,.55,0),(1.05,.55,2.3),.075,'timber',1,7); h.bar((.75,.55,2.2),(1.95,-.55,2.2),.06,'timber',1,6); h.bar((1.05,.55,1.4),(1.55,-.05,2.15),.045); h.bar((1.9,-.5,2.18),(1.9,-.5,1.05),.018,'sand'); h.block((1.9,-.5,.68),(.46,.38,.36),'stone',.3,1.05)
    for x,y,z,t in((.6,-1.35,0,.1),(1.1,-1.25,0,-.1),(.85,-1.3,.32,.3),(1.6,-1.4,0,.2)): h.block((x,y,z),(.46,.36,.31),'stone',t,1.0)
    for x,y,r in((1.55,1.1,.4),(1.1,1.35,.3),(-1.5,-1.05,.26),(-1.15,-1.35,.18)): s['rough'](h,x,y,r)
@model('l2_tavern','9c5044','a5553f')
def _(h,s):
    h.stone_box(-1.8,1.35,-.65,1.5,0,.28,'stone',5); W=h.log_box(-1.75,1.3,-.6,1.45,.28,1.55) or h.sides(-1.75,1.3,-.6,1.45,.28)
    roof(h,-1.75,1.3,-.6,1.45,1.55,[(0,1.55),(.66,2.55),(1,1.95)]); roof(h,-1.25,-.25,-.72,.5,1.62,gab(1.62,2.30),'y',over=.16,ends=.14,close=(1,0)); h.window(h.gables[-1],.5,.08,.26,.26,False); h.door(W[0],1.0,.72,1.18,'timber',False); h.window(W[0],2.2,.4,.5,.48,True,True); h.window(W[1],1.0,.4,.42,.46,True); h.window(W[3],1.0,.4,.42,.46,True)
    h.chimney(.75,.95,1.6,2.95,.36,'stone')
    for x in(.15,1.75): pole(h,x,-1.65,1.25,.055)
    a,b,c,d=V(0,-.55,1.55),V(1.9,-.55,1.55),V(1.9,-1.8,1.22),V(0,-1.8,1.22); sheet(h,a,b,c,d,'shutter',1.02,.08); hem(h,c,d,.14,'plaster',8)
    s['sign'](h,W[0],.35,1.12,[]); s['table'](.95,-1.2,0) if 0 else h.block((.95,-1.2,.44),(1.1,.46,.07),'plank',0,1.05)
    for x in(.55,1.35): h.bar((x,-1.2,0),(x,-1.2,.45),.05)
    for y in(-1.62,-.8): logseat(h,.95,y,0,1.0)
    h.barrel(-1.45,-1.0,.23,.6); h.barrel(-1.0,-1.1,.23,.6); fire(h,s,-1.0,-1.95,.28)
# ---------- the rest of level 2
def cabin(h,x0,x1,y0,y1,z,wall,top=None,logs=True,base=True):
    """a small wooden house; top puts the roof on; returns its four walls, the front one first"""
    if base: h.stone_box(x0-.05,x1+.05,y0-.05,y1+.05,0,z,'stone',5)
    W=(h.log_box if logs else h.plank_box)(x0,x1,y0,y1,z,wall) or h.sides(x0,x1,y0,y1,z)
    if top: top((x0,x1,y0,y1,wall))
    return W
long=lambda h,pts,axis='x',kind='shingle',**k:lambda b:roof(h,*b,pts,axis,kind,**k)
four=lambda h,top,ridge=.5,kind='shingle',**k:lambda b:hip(h,*b,top,ridge,kind,**k)
def lean(h,x0,x1,y0,y1,za,zb,posts=(0,1)):
    """a plank roof on posts, high at the back edge y1"""
    for i in posts: x=(x0+.12,x1-.12)[i]; pole(h,x,y0+.12,za-.04,.055)
    h.quad([V(x0,y0,za),V(x1,y0,za),V(x1,y1,zb),V(x0,y1,zb)],'plank',.97,V(0,-.3,.95)); h.quad([V(x0,y1,zb-.05),V(x1,y1,zb-.05),V(x1,y0,za-.05),V(x0,y0,za-.05)],'timber',.5,V(0,0,-1))
    n=max(3,int((x1-x0)/.3))
    for i in range(n+1): x=x0+(x1-x0)*i/n; h.bar((x,y0,za+.02),(x,y1,zb+.02),.026,'timber',1.0)
def bench(h,x,y,w=1.1,d=.46,z=.52,turn=0.0):
    m=Matrix.Rotation(turn,3,'Z'); h.block((x,y,z),(w,d,.07),'plank',turn,1.05)
    for a in(-w/2+.1,w/2-.1):
        for b in(-d/2+.08,d/2-.08): p=V(x,y,0)+m@V(a,b,0); h.bar(p,p+V(0,0,z),.035)
@model('l2_hunter','5c7048','5b7b66')
def _(h,s):
    W=cabin(h,-1.45,.45,-.35,1.4,.18,.55,long(h,gab(.55,low(2.72,2.42)),'y',over=.24,ends=.30)); h.door(W[0],.95,.6,1.05,'timber',False)
    # antlers over the door
    c=W[0].at(.95,1.52,.05)
    for m in(-1,1): h.limb([c,c+V(m*.16,-.04,.12),c+V(m*.20,-.05,.30)],[.026,.022,.012],'sand',5,1.05); h.limb([c+V(m*.16,-.04,.12),c+V(m*.30,-.05,.20)],[.018,.01],'sand',5,1.05)
    for x in(.95,1.8): h.bar((x,1.15,0),(x,.95,1.55),.05)
    h.bar((.85,1.13,.2),(1.9,1.13,.2),.035); h.bar((.85,.96,1.48),(1.9,.96,1.48),.035)
    p=[(1.10,.30),(1.04,.66),(1.10,1.0),(1.06,1.32),(1.38,1.2),(1.70,1.32),(1.66,1.0),(1.72,.66),(1.66,.30),(1.38,.42)]
    h.face([V(x,1.08-.16*(z-.2)/1.3-.05,z) for x,z in p],'plank',1.1,V(0,-1,.1)); h.face([V(x,1.08-.16*(z-.2)/1.3+.02,z) for x,z in reversed(p)],'sand',.9,V(0,1,.1))
    for x in(.55,1.75): h.bar((x-.16,-1.2,0),(x+.03,-1.2,1.1),.034); h.bar((x+.16,-1.2,0),(x-.03,-1.2,1.1),.034)
    h.bar((.45,-1.2,1.05),(1.85,-1.2,1.05),.032)
    for i in range(5): x=.72+i*.22; h.solid((x,-1.2,.82),(.07,.05,.17),'roof' if i%2 else 'cloth',lambda d:.84+.2*d.z,dabs.ICO1,.1)
    h.barrel(.8,.15,.2,.5); h.logs(-1.1,-1.25,0,.9,2,.1,'x')
@model('l2_fishery','4f9098','4f7f92')
def _(h,s):
    # a hut on stilts with a plank deck and a boat
    for x in(-1.6,-.6,.4):
        for y in(-.45,1.35): h.bar((x,y,-.1),(x,y,.42),.075,'timber',.9,7)
    h.block((-.6,.05,.36),(2.35,3.1,.09),'plank',0,.98)
    for i in range(8): y=-1.4+i*.4; h.bar((-1.78,y,.455),(.58,y,.455),.012,'timber',.7)
    W=cabin(h,-1.6,.35,-.1,1.4,.45,1.45,long(h,gab(1.45,1.98),'y','hull',ends=.28),False,False); h.door(W[0],.60,.58,.98,'timber',False); h.window(W[0],1.4,.36,.36,.38,True); h.window(W[1],.75,.36,.34,.38,True)
    h.block((-.6,-1.68,.18),(.8,.26,.09),'plank',0,1.0)
    for x in(.85,1.8): h.bar((x,1.4,0),(x,1.4,1.45),.045); h.bar((x,.35,0),(x,.35,1.45),.045); h.bar((x,.25,1.42),(x,1.5,1.42),.032)
    for y in(.5,.95,1.35):
        h.bar((.85,y,1.38),(1.8,y,1.38),.012,'sand')
        for i in range(4): x=.97+i*.23; h.solid((x,y,1.16),(.042,.032,.16),'stone',lambda d:.95+.2*d.z,dabs.ICO1,.05); h.face([V(x-.06,y,.97),V(x+.06,y,.97),V(x,y,1.06)],'stone',1.05,V(0,-1,0)); h.face([V(x+.06,y,.97),V(x-.06,y,.97),V(x,y,1.06)],'stone',.95,V(0,1,0))
    # the boat
    C=lambda t:V(1.35,-1.65+1.6*t,0); w=lambda t:.36*math.sin(math.pi*min(1,.12+t*.82))**.6; n=8
    for i in range(n):
        a,b=i/n,(i+1)/n
        for m in(-1,1):
            q=lambda t,k:C(t)+V(m*w(t)*(.55+.45*k),0,.06+.34*k+.10*abs(2*t-1)**3*k)
            h.quad([q(a,0),q(b,0),q(b,1),q(a,1)],'shutter',[.8,.8,1.05,1.05],V(m,0,.2)); h.quad([q(a,1)-V(m*.04,0,0),q(b,1)-V(m*.04,0,0),q(b,0),q(a,0)],'plank',.8,V(-m,0,.4)); h.bar(q(a,1),q(b,1),.024,'timber')
        h.quad([C(a)+V(-w(a)*.55,0,.08),C(a)+V(w(a)*.55,0,.08),C(b)+V(w(b)*.55,0,.08),C(b)+V(-w(b)*.55,0,.08)],'plank',.85,V(0,0,1))
    for t in(.35,.65): h.block(tuple(C(t)+V(0,0,.26)),(w(t)*1.7,.14,.035),'plank',0,1.1)
    h.barrel(-1.35,-.75,.2,.5) if 0 else s['crate'](h,.1,-.95,.45,.38,.2); h.barrel(-1.4,-.7,.19,.95)
@model('l2_farm','d6b452','a85a4a')
def _(h,s):
    # a plank barn with a wide door, a hay loft and a scarecrow
    W=cabin(h,-1.3,1.3,-.75,1.05,.14,1.42,four(h,2.55,1.1,'thatch',over=.36),False); h.door(W[0],1.3,1.05,1.2,'timber',False); h.window(W[1],.9,.6,.4,.42,True); h.window(W[3],.9,.6,.4,.42,True)
    
    hay(h,-1.65,-.55,0.36,0.89); s['sack'](h,.95,-1.05,.22); s['sack'](h,1.3,-.95,.2); h.barrel(-.95,-1.1,.19,.46)
    x,y=2.3,-1.0; h.bar((x,y,0),(x,y,1.75),.045); h.bar((x-.6,y,1.2),(x+.6,y,1.26),.035)
    h.limb([(x,y,.62),(x,y,.95),(x,y,1.30)],[.26,.2,.16],'cloth',8,1.0); h.limb([(x-.55,y,1.2),(x-.15,y,1.22)],[.085,.11],'cloth',7,1.03); h.limb([(x+.15,y,1.22),(x+.55,y,1.25)],[.11,.085],'cloth',7,1.03)
    h.solid((x,y,1.50),(.17,.16,.18),'sand',lambda d:.85+.2*d.z,dabs.ICO2,.06); h.limb([(x,y,1.60),(x,y,1.63)],[.32,.3],'hay',10,1.0); h.limb([(x,y,1.62),(x+.03,y,1.88)],[.17,.05],'hay',9,1.05)
@model('l2_kitchen','c4835c','b8683f')
def _(h,s):
    W=cabin(h,-1.6,.55,-.2,1.5,.18,1.4,four(h,2.25,.0)); [h.bar((-.525+x,.65+y,1.95),(-.525+x,.65+y,2.46),.04) for x in(-.22,.22) for y in(-.22,.22)]; hip(h,-.80,-.25,.375,.925,2.46,2.80,0,'shingle',.12); h.door(W[0],.6,.62,1.08,'timber',False); h.window(W[0],1.5,.4,.5,.42,True,True); h.window(W[1],.85,.42,.38,.42,True); 
    lean(h,.6,1.9,-.35,1.45,1.2,1.65)
    # a clay oven under the lean-to
    h.block((1.25,.75,0),(.95,.95,.42),'stone',0,1.0); h.solid((1.25,.75,.55),(.44,.44,.42),'sand',lambda d:.8+.25*d.z,dabs.ICO2,.06); h.block((1.25,.30,.42),(.34,.06,.28),'timber',0,.4); h.solid((1.25,.29,.50),(.13,.05,.10),'gold',lambda d:1.35)
    a=h.sides(-1.6,.55,-.2,1.5,.18)[0]
    x0,x1=-.35,.75; c,d=V(x0,-.22,1.42),V(x1,-.22,1.42); e,f=V(x1,-.95,1.12),V(x0,-.95,1.12); sheet(h,c,d,e,f,'shutter',1.03,.05); hem(h,f,e,.12,'plaster',7)
    for x in(x0+.06,x1-.06): pole(h,x,-.9,1.12,.035)
    bench(h,.2,-.72,1.0,.4,.58); s['pot'](h,-.05,-.72,.09,.16,'roof') if 0 else h.limb([(-.05,-.72,.65),(-.05,-.72,.80)],[.09,.14],'roof',10,1.1)
    h.solid((.28,-.72,.72),(.13,.08,.07),'sand'); h.solid((.52,-.72,.72),.08,'cloth'); h.solid((.44,-.62,.72),.07,'gold')
    bench(h,-.9,-1.35,1.1,.42,.46); logseat(h,-.9,-1.78,0,1.0) if 0 else None
    for y in(-1.0,-1.72): h.block((-.9,y,.24),(1.0,.18,.05),'plank',0,1.0); [h.bar((x,y,0),(x,y,.25),.03) for x in(-1.3,-.5)]
    s['sack'](h,1.65,-.2,.2); h.logs(1.35,-1.0,0,.9,2,.09,'x')
@model('l2_herbalist','3f7d2e','5b7b66')
def _(h,s):
    W=cabin(h,-.85,1.45,-.25,1.45,.18,1.4,long(h,gab(1.4,2.05),'x','sod')); h.door(W[0],1.55,.6,1.08,'timber',False); h.window(W[0],.65,.42,.5,.44,True,True); h.window(W[3],.85,.42,.38,.42,True); h.chimney(1.0,.9,1.5,2.6,.34,'stone')
    for u in(.35,.6,.85,1.1):
        p=W[0].at(u,1.18,.09); h.bar(p,p-V(0,0,.12),.01,'sand'); h.solid(tuple(p-V(0,0,.24)),(.065,.06,.13),('leaf','bloom','leaf','gold')[int(u*4)%4],lambda d:.8+.25*d.z,dabs.ICO1,.25)
    # herbs in a bed of logs
    for y in(-1.65,-.75): h.limb([(-1.75,y,.10),(.05,y,.10)],[.10,.10],'timber',7,1.0); cap(h,V(.05,y,.10),V(1,0,0),.1); cap(h,V(-1.75,y,.10),V(-1,0,0),.1)
    for x in(-1.72,.02): h.limb([(x,-1.65,.09),(x,-.75,.09)],[.09,.09],'timber',7,.95)
    h.block((-.85,-1.2,0),(1.7,.86,.10),'door',0,.8)
    for i in range(4):
        for j in range(2): bush(h,-1.5+i*.43,-1.42+j*.44,.17,9,('bloom','gold','plaster','bloom')[(i+j)%4])
    bench(h,1.35,-1.05,.95,.42,.52); h.limb([(1.15,-1.05,.59),(1.15,-1.05,.74)],[.07,.13],'stone',9,1.1)
    for x,c in((1.42,'shutter'),(1.56,'bloom'),(1.70,'gold')): h.limb([(x,-1.02,.59),(x,-1.02,.70),(x,-1.02,.76)],[.05,.055,.025],c,8,1.1)
    h.barrel(-1.2,.35,.21,.52); h.ivy(W[3],.5,1.2,.4,4)
@model('l2_bakery','cfa44c','c8923e')
def _(h,s):
    W=cabin(h,-1.6,.5,-.3,1.45,.18,1.4,long(h,[(0,1.4),(.32,2.30),(1,1.4)],'x','thatch'),False); h.door(W[0],.6,.62,1.08,'timber',False); h.window(W[0],1.5,.42,.56,.44,True); h.window(W[3],.9,.42,.38,.42,True)
    # a big clay oven with its own chimney
    h.block((1.2,.55,0),(1.25,1.35,.44),'stone',0,1.0); h.solid((1.2,.6,.62),(.58,.60,.54),'sand',lambda d:.8+.25*d.z,dabs.ICO2,.05); h.block((1.2,-.02,.44),(.42,.08,.36),'timber',0,.35); h.solid((1.2,-.03,.54),(.16,.05,.12),'gold',lambda d:1.4); h.solid((1.2,-.05,.52),(.09,.05,.08),'cloth',lambda d:1.35); h.chimney(1.2,1.0,.8,2.1,.32,'stone')
    c,d=V(-.45,-.32,1.42),V(.65,-.32,1.42); e,f=V(.65,-1.02,1.14),V(-.45,-1.02,1.14); sheet(h,c,d,e,f,'gold',1.0,.05); hem(h,f,e,.12,'plaster',7)
    for x in(-.39,.59): pole(h,x,-.97,1.14,.035)
    bench(h,.1,-.80,1.0,.42,.58)
    for i in range(5): h.solid((-.25+i*.17,-.80+.06*(i%2),.70),(.085,.06,.05),'sand' if i%2 else 'gold',lambda d:.85+.2*d.z)
    for x,y in((-1.3,-.7),(-1.62,-.85),(-1.4,-1.05)): s['sack'](h,x,y,.21,'plaster')
    h.logs(1.35,-1.15,0,1.0,2,.10,'x'); h.bar((1.75,-.2,0),(1.6,-.1,1.35),.022,'plank'); h.block((1.6,-.1,1.32),(.24,.03,.3),'plank',.2,1.1)
@model('l2_pasture','d6b452','5f97a3')
def _(h,s):
    # a paddock of split logs; the middle stays open for the animals
    E=2.72
    def rail(a,b):
        a,b=V(*a,0),V(*b,0); n=max(1,round((b-a).length/1.1))
        for i in range(n+1): p=a.lerp(b,i/n); h.limb([p-V(0,0,.05),p+V(0,0,.78)],[.075,.065],'timber',7,1.0); cap(h,p+V(0,0,.78),V(0,0,1),.065)
        for z in(.30,.58):
            for i in range(n): p,q=a.lerp(b,i/n),a.lerp(b,(i+1)/n); h.bar(p+V(0,0,z+random.Random(i*7+int(z*10)).uniform(-.03,.03)),q+V(0,0,z),.045,'plank',1.0,6)
    for a,b in(((-.65,-E),(-E,-E)),((-E,-E),(-E,E)),((-E,E),(E,E)),((E,E),(E,-E)),((E,-E),(.65,-E))): rail(a,b)
    # the gate stands open
    for z in(.24,.46,.68): h.bar((.65,-E,z),(1.05,-E+1.05,z),.035,'plank',1.05)
    h.bar((.65,-E,.2),(1.05,-E+1.05,.70),.03); h.bar((1.05,-E+1.05,.15),(1.05,-E+1.05,.75),.04)
    # an open shed at the back
    for x in(-2.35,-.35): pole(h,x,1.05,1.02,.07); pole(h,x,2.35,1.48,.07)
    roof(h,-2.4,-.3,1.0,2.4,1.0,[(0,1.02),(1,1.50)],'x','thatch',over=.16,close=(0,0),sag=0); hay(h,-1.4,1.9,0.56,0.39)
    h.block((1.5,2.2,.18),(1.3,.44,.24),'plank',0,.95); h.block((1.5,2.2,.34),(1.14,.30,.09),'shutter',0,1.15)
    hay(h,2.15,1.3,0.36,0.83)
@model('l2_weaver','6d74a3','5f6fae')
def _(h,s):
    W=cabin(h,-1.55,.75,-.15,1.45,.18,1.42,long(h,gab(1.42,2.12,.34),'y',ends=.26)); h.door(W[0],.62,.62,1.08,'timber',False); h.window(W[0],1.62,.42,.5,.44,True,True); h.window(W[1],.8,.42,.4,.42,True)
    # a loom outside and cloth drying
    for x in(-.05,1.0): h.bar((x,-1.15,0),(x,-1.05,1.35),.045)
    h.bar((-.13,-1.06,1.30),(1.08,-1.06,1.30),.04); h.bar((-.13,-1.14,.32),(1.08,-1.14,.32),.04)
    for i in range(13): x=.08+i*.066; h.bar((x,-1.13,.34),(x,-1.07,1.28),.007,'plaster',1.0)
    h.quad([V(.06,-1.155,.36),V(.90,-1.155,.36),V(.90,-1.13,.80),V(.06,-1.13,.80)],'shutter',1.05,V(0,-1,.1)); h.quad([V(.90,-1.12,.36),V(.06,-1.12,.36),V(.06,-1.09,.80),V(.90,-1.09,.80)],'shutter',.9,V(0,1,.1))
    for z in(.48,.62): h.quad([V(.06,-1.165,z),V(.90,-1.165,z),V(.90,-1.16,z+.05),V(.06,-1.16,z+.05)],'gold',1.0,V(0,-1,.1))
    for y in(-.5,1.35): h.bar((1.7,y,0),(1.7,y,1.55),.045)
    h.bar((1.7,-.5,1.48),(1.7,1.35,1.48),.014,'sand')
    for y,c,l in((-.32,'cloth',.85),(.22,'gold',.75),(.74,'shutter',.9)):
        for m in(-1,1): h.quad([V(1.7+m*.02,y,1.48),V(1.7+m*.02,y+.44,1.48),V(1.7+m*.06,y+.44,1.48-l),V(1.7+m*.06,y,1.48-l)],c,1.0 if m>0 else .88,V(m,0,.1))
    for x,y in((-1.2,-.7),(-.85,-.85),(-1.25,-1.05)): fleece(h,x,y,.16,.2)
@model('l2_orchard','cbb058','a65644')
def _(h,s):
    # young trees on stakes, a small shed and crates of fruit
    W=cabin(h,-2.45,-1.0,1.05,2.35,.12,1.2,four(h,1.98,0,'thatch',over=.24),False); h.door(W[0],.85,.6,.95,'timber',False); h.window(W[1],.7,.4,.34,.36,True)
    for x,y,r,c in((-1.75,-.75,.62,'cloth'),(.35,-.35,.70,'cloth'),(1.95,.55,.66,'gold'),(.75,1.75,.62,'gold'),(1.85,-1.55,.58,'cloth')):
        h.limb([(x,y,0),(x+.04,y,.6),(x,y+.03,1.05)],[.11,.09,.07],'timber',7,.95); h.bar((x+.28,y,0),(x+.24,y,1.05),.028); h.bar((x,y,.72),(x+.26,y,.74),.012,'sand')
        crown(h,x,y,1.42,r,c)
    for z in(0,1): 
        for i in range(5): h.bar((-.62-.02*z,-1.62+.5*z,.0+.0),(-.62-.02*z,-1.62+.5*z,.0+.01),.01) if 0 else None
    for m in(-1,1): h.bar((.22+m*.17,-1.0,0),(.30+m*.10,-.60,1.35),.028,'plank')
    for i in range(5): t=(i+.7)/5.4; h.bar((.22-.17+.09*t,-1.0+.4*t,1.35*t),(.22+.17-.01*t,-1.0+.4*t,1.35*t),.022,'plank')
    for x,y,c in((-.75,-1.95,'cloth'),(-.2,-2.1,'gold'),(-1.25,-2.1,'cloth')):
        s['crate'](h,x,y,0,.42,.1); [berry(h,(x-.12+.12*(k%3),y-.08+.16*(k//3),.45),.08,c) for k in range(6)]
    E=2.75; h.fence([(-.4,-E),(-E,-E),(-E,.6)],.5); h.fence([(.6,-E),(E,-E),(E,E),(-.4,E)],.5)
@model('l2_training_yard','9b5f58','b5433a')
def _(h,s):
    W=cabin(h,-2.4,-.1,1.1,2.40,.12,1.25,four(h,1.80,1.2,over=.26)); h.door(W[0],.6,.62,1.0,'timber',False); h.window(W[0],1.6,.4,.42,.38,True)
    def dummy(x,y,t):
        m=Matrix.Rotation(t,3,'Z'); at=lambda a,b,c:V(x,y,0)+m@V(a,b,c)
        h.bar(at(0,0,0),at(0,0,1.15),.055,'timber',.95,6); h.limb([at(-.5,0,.96),at(.5,0,.98)],[.045,.045],'timber',6,1.0); puff(h,at(0,0,.80),.25,'hay',110,.075,1.3,long=2.2); h.solid(tuple(at(0,0,1.30)),(.17,.16,.18),'sand',lambda d:.85+.2*d.z,dabs.ICO2,.06)
        h.limb([at(0,0,.70),at(0,0,.76)],[.26,.255],'timber',10,.85)
    dummy(-1.6,-.5,.2); dummy(-.35,.15,-.15)
    def target(x,y,t):
        m=Matrix.Rotation(t,3,'Z'); at=lambda a,b,c:V(x,y,0)+m@V(a,b,c)
        for e in(-.36,.36): h.bar(at(e,.05,0),at(e*.55,0,1.45),.036)
        h.bar(at(0,.5,0),at(0,.02,1.35),.036); n=m@V(0,-1,0); c=at(0,-.05,.92); h.limb([c-n*.05,c+n*.05],[.44,.44],'hay',14,1.0)
        for r,col in((.42,'plaster'),(.28,'cloth'),(.13,'gold')):
            u=m@V(1,0,0); h.face([c+n*(.056+.004*(1-r))+u*r*math.cos(k*math.tau/14)+V(0,0,1)*r*math.sin(k*math.tau/14) for k in range(14)],col,1.05,n)
    target(1.0,2.05,-.1); target(2.05,1.75,-.35)
    # a ring of logs on sand
    for k in range(9): a,b=math.tau*k/9,math.tau*(k+.86)/9; h.limb([(1.15+1.25*math.cos(a),-1.1+1.25*math.sin(a),.10),(1.15+1.25*math.cos(b),-1.1+1.25*math.sin(b),.10)],[.10,.095],'timber' if k%2 else 'plank',7,1.0)
    h.face([V(1.15+1.15*math.cos(k*math.tau/18),-1.1+1.15*math.sin(k*math.tau/18),.07) for k in range(18)],'sand',.90,V(0,0,1)); q=random.Random(3); [h.facing_dab(V(1.15+t*math.cos(a),-1.1+t*math.sin(a),.09),.07,.03,'hay',.9,V(0,0,1)) for a,t in((q.uniform(0,6.28),q.uniform(.75,1.05)) for _ in range(40))]
    # practice swords on a rack
    for x in(-2.45,-1.35): h.bar((x,-1.9,0),(x,-1.9,.85),.045)
    h.bar((-2.55,-1.9,.78),(-1.25,-1.9,.78),.035)
    for i in range(5): x=-2.3+i*.2; h.bar((x,-2.05,.02),(x+.02,-1.92,.98),.024,'plank',1.1); h.bar((x-.07,-1.99,.62),(x+.09,-1.99,.62),.018,'timber')
    s['flagpole'](h,-2.55,.65,0,2.2,'cloth',.55); h.fence([(-.5,-2.75),(-2.75,-2.75),(-2.75,.3)],.5); h.fence([(.6,-2.75),(2.75,-2.75),(2.75,2.75),(.2,2.75)],.5)
@model('l2_carver','6a8a62','6c7c66')
def _(h,s):
    W=cabin(h,-1.55,.45,-.1,1.45,.18,1.30,None,False); roof(h,-1.55,-.45,-.1,1.45,1.30,gab(1.30,low(2.55,2.22)),'y',over=.18,ends=.24); roof(h,-.36,.45,-.1,1.45,1.30,[(0,1.72),(1,1.34)],'y','board',over=.12,ends=.16,sag=0); h.door(W[0],.6,.62,1.05,'timber',False); h.window(W[0],1.45,.42,.42,.42,True); h.window(W[3],.8,.42,.38,.42,True)
    lean(h,.5,1.9,-.55,1.4,1.25,1.7); bench(h,1.2,.1,1.1,.5,.56)
    # a carved bear, half finished, and small birds on the bench
    h.limb([(-.35,-1.15,0),(-.35,-1.15,.30)],[.27,.25],'timber',10,.95); cap(h,V(-.35,-1.15,.30),V(0,0,1),.25)
    h.solid((-.35,-1.15,.58),(.22,.19,.30),'plank',lambda d:.85+.25*d.z,dabs.ICO2,.05); h.solid((-.35,-1.19,.96),(.16,.15,.15),'plank',lambda d:.9+.2*d.z,dabs.ICO2,.04)
    for m in(-1,1): h.solid((-.35+m*.12,-1.17,1.09),.05,'plank'); h.solid((-.35+m*.19,-1.24,.62),(.07,.09,.15),'plank',lambda d:.9+.2*d.z)
    h.solid((-.35,-1.33,.93),(.07,.06,.05),'timber')
    for x in(.85,1.15,1.45): h.solid((x,.08,.70),(.10,.06,.07),'plank',lambda d:1.0+.2*d.z); h.solid((x+.08,.08,.78),.045,'plank',lambda d:1.05+.2*d.z)
    h.logs(1.25,-1.15,0,1.1,3,.11,'x'); hay(h,-.95,-1.3,0.30,0.35); h.barrel(-1.4,-.6,.2,.48)
@model('l2_tailor','a5606e','98525c')
def _(h,s):
    W=cabin(h,-1.5,.75,-.1,1.5,.18,1.42,None,False); T=h.plank_box(-1.35,.10,-.18,1.42,1.42,2.10) or h.sides(-1.35,.10,-.18,1.42,1.42); roof(h,-1.35,.10,-.18,1.42,2.10,gab(2.10,low(3.05,2.75)),'y',over=.2); h.window(T[0],.72,.10,.40,.40,True,True); roof(h,.14,.75,-.1,1.5,1.42,[(0,1.92),(1,1.46)],'y','shingle',over=.16,ends=.18,sag=0); h.door(W[0],.62,.62,1.08,'timber',False); h.window(W[0],1.6,.4,.6,.5,False,True); h.window(W[1],.8,.42,.4,.42,True)
    c,d=V(-.35,-.12,1.44),V(.85,-.12,1.44); e,f=V(.85,-.85,1.14),V(-.35,-.85,1.14); sheet(h,c,d,e,f,'shutter',1.05,.05); hem(h,f,e,.12,'plaster',8)
    for x in(-.29,.79): pole(h,x,-.80,1.14,.035)
    # clothes on two stands and rolls of cloth
    for x,y,c in((-.95,-1.0,'shutter'),(1.35,-.55,'gold')):
        h.bar((x,y,0),(x,y,.55),.035); h.block((x,y,0),(.36,.36,.05),'timber',.4,1); h.limb([(x,y,.42),(x,y,.72),(x,y,.95),(x,y,1.12),(x,y,1.22)],[.27,.18,.15,.18,.07],c,10,1.05); h.limb([(x,y,.80),(x,y,.85)],[.165,.16],'sand',10,1.0); h.solid((x,y,1.30),.055,'timber')
    bench(h,.2,-1.15,1.15,.44,.52)
    for i,c in enumerate(('cloth','shutter','gold','leaf')): x=-.2+i*.24; h.limb([(x,-1.36,.67),(x,-.94,.67)],[.085,.085],c,9,1.05); cap(h,V(x,-1.36,.67),V(0,-1,0),.083,c,1.2)
    h.bar((1.15,.2,0),(1.15,.2,1.5),.04); h.bar((1.15,1.4,0),(1.15,1.4,1.5),.04); h.bar((1.15,.2,1.42),(1.15,1.4,1.42),.013,'sand')
    for y,c in((.32,'plaster'),(.80,'cloth')):
        for m in(-1,1): h.quad([V(1.15+m*.02,y,1.42),V(1.15+m*.02,y+.4,1.42),V(1.15+m*.05,y+.4,.72),V(1.15+m*.05,y,.72)],c,1.0 if m>0 else .88,V(m,0,.1))
@model('l2_bell_hall','46807e','4f7f8c')
def _(h,s):
    # an open tower of four logs with a bell under a plank roof, buckets below
    for x in(-.75,.75):
        for y in(-.35,1.15): h.limb([(x*1.18,(y-.4)*1.18+.4,-.05),(x*.86,(y-.4)*.86+.4,3.05)],[.10,.08],'timber',7,1.0)
    k=lambda z:1.18-.32*(z+.05)/3.1
    for z in(.95,2.05,2.95):
        P=[V(x*.75*k(z),(y*.75)*k(z)+.4,z) for x,y in((-1,-1),(1,-1),(1,1),(-1,1))]; [h.bar(P[i],P[(i+1)%4],.055) for i in range(4)]
    for a,b in(((-1,-1),(1,-1)),((1,-1),(1,1)),((1,1),(-1,1)),((-1,1),(-1,-1))):
        p=lambda q,z:V(q[0]*.75*k(z),q[1]*.75*k(z)+.4,z); h.bar(p(a,.95),p(b,2.05),.038); h.bar(p(b,.95),p(a,2.05),.038)
    h.block((0,.4,2.02),(1.45,1.45,.07),'plank',0,1.0); hip(h,-.72,.72,-.32,1.12,3.0,3.75,0,'shingle',.24)
    c=(0,.4); h.bar((-.62,.4,2.98),(.62,.4,2.98),.05); h.limb([(*c,2.92),(*c,2.84),(*c,2.66),(*c,2.50),(*c,2.43)],[.06,.16,.20,.27,.31],'gold',12,1.12); h.solid((*c,2.40),.06,'iron'); h.bar((0,.4,2.38),(0,-.45,.75),.012,'sand')
    for m in(-1,1): h.bar((-1.45+m*.17,-.35,0),(-.98+m*.15,.15,2.08),.03,'plank')
    for i in range(7): t=(i+.6)/7; h.bar((-1.62+.47*t,-.35+.5*t,2.08*t),(-1.28+.45*t,-.35+.5*t,2.08*t),.024,'plank')
    bench(h,1.35,-.75,.9,.4,.42)
    for x,y,z in((1.15,-.75,.49),(1.5,-.75,.49),(.65,-1.2,0),(1.05,-1.35,0),(1.45,-1.3,0)): h.limb([(x,y,z),(x,y,z+.24)],[.11,.145],'plank',9,1.08); h.limb([(x,y,z+.12),(x,y,z+.16)],[.133,.138],'iron',9,1.0); cap(h,V(x,y,z+.20),V(0,0,1),.13,'shutter',1.2)
    h.barrel(-1.35,1.25,.26,.7); h.barrel(1.4,1.2,.26,.7); cap(h,V(1.4,1.2,.71),V(0,0,1),.2,'shutter',1.2)
# ---------- wooden homes by neighbourhood, now the themes of other villages (themes.glb, HomeRules.THEMES)
@model('l2_home_log','3f7d2e','c8923e')
def _(h,s):
    # low and long under a grass roof, with a porch
    W=cabin(h,-1.45,1.25,-.45,1.25,.22,1.32,long(h,gab(1.32,1.92),'x','sod',over=.30)); h.door(W[0],1.35,.62,.98,'timber',False); h.window(W[0],.52,.36,.42,.42,True,True); h.window(W[0],2.18,.36,.42,.42,True,True); h.window(W[1],.85,.36,.42,.42,True); h.chimney(.70,.70,1.3,2.45,.38,'stone')
    h.block((-.05,-.86,.0),(1.9,.72,.20),'plank',0,.95); h.block((-.05,-1.32,0),(.8,.22,.10),'plank',0,1.0); h.block((.62,-.72,.20),(.55,.28,.26),'plank',0,1.08); h.barrel(1.52,-.45,.19,.46); h.logs(-1.78,.45,0,1.1,3,.09,'y')
@model('l2_home_loft','a96a55','4f7f92')
def _(h,s):
    # narrow and tall, the only sharp one
    W=cabin(h,-.85,.85,-.75,1.15,.24,1.95,long(h,gab(1.95,3.35),'y',over=.24,ends=.26),False); h.door(W[0],.50,.60,1.15,'timber',False); h.window(W[0],1.25,.50,.38,.46,True,True); h.window(W[1],.55,.46,.40,.48,True); h.window(W[1],1.35,.46,.40,.48,True); h.window(W[3],.95,.46,.40,.48,True)
    h.window(h.gables[0],.85,.22,.42,.46,True,True); h.block((-.35,-1.0,0),(.7,.28,.13),'plank',0,1.0); h.chimney(-.50,.70,2.4,3.65,.32,'stone'); h.barrel(1.18,-.35,.2,.5); lean(h,.88,1.55,.1,1.1,1.05,1.4); h.logs(1.2,.6,0,.7,3,.09,'y')
@model('l2_home_long','d6b452','a85a4a')
def _(h,s):
    # wide straw roof that comes down on every side
    h.stone_box(-1.45,1.25,-.55,1.25,0,.22,'stone',6); W=h.plank_box(-1.4,1.2,-.5,1.2,.22,1.25) or h.sides(-1.4,1.2,-.5,1.2,.22); hip(h,-1.4,1.2,-.5,1.2,1.25,2.35,1.0,'thatch',.36)
    h.door(W[0],1.55,.62,.94,'timber',False); h.window(W[0],.62,.34,.50,.40,True,True); h.window(W[3],.85,.34,.40,.40,True); h.chimney(-.75,.55,1.5,2.75,.36,'stone'); h.block((.15,-.76,0),(.8,.3,.12),'stone'); bench(h,-.85,-.92,.8,.28,.34); bush(h,-1.62,-.75,.24,12); bush(h,.95,-.95,.2,8,'gold')
@model('l2_home_wing','587a90','c8923e')
def _(h,s):
    # one low wing, one high, two roofs that cross
    A=cabin(h,-1.60,.35,.05,1.35,.22,1.22,long(h,gab(1.22,1.72),'x','board',sag=.02)); h.stone_box(.15,1.50,-1.0,1.25,0,.22,'stone',5); C=h.plank_box(.2,1.45,-.95,1.2,.22,1.72) or h.sides(.2,1.45,-.95,1.2,.22); roof(h,.2,1.45,-.95,1.2,1.72,gab(1.72,2.45),'y')
    h.door(A[0],1.25,.58,.92,'timber',False); h.window(A[0],.50,.36,.44,.40,True,True); h.window(C[0],.62,.55,.46,.50,True,True); h.window(C[1],.6,.55,.42,.48,True); h.window(C[1],1.5,.55,.42,.48,True); h.chimney(-.95,.75,1.3,2.25,.32,'stone')
    h.block((-.35,-.20,0),(.7,.3,.12),'plank'); logseat(h,-.95,-.80,.15,.95); bush(h,-1.55,-.45,.24,12); h.fence([(-1.7,-.7),(-1.7,-1.25),(-.35,-1.25)],.42)
@model('l2_home_round','cdaa50','6f8f7c')
def _(h,s):
    # a round hut with a straw hat and a small lean-to
    w=roundwall(h,-.15,.25,1.22,.20,1.25,10); cone(h,-.15,.25,1.22,1.25,2.45); h.door(w,w.L/2,.56,.92,'timber',False)
    for k in(2,8): a=math.tau*k/10-math.pi/2; o=V(math.cos(a),math.sin(a),0); d=V(-o.y,o.x,0); c=V(-.15,.25,0)+o*1.17-d*.36; h.window(house_kit.Side((c.x,c.y),(d.x,d.y),.72,.20),.36,.34,.34,.36,True)
    h.block((-.15,-1.12,0),(.7,.3,.10),'stone'); bush(h,-1.35,-.75,.26,14); bush(h,1.05,-.85,.2,8,'gold'); h.logs(1.42,.55,0,.9,3,.09,'y'); h.barrel(.75,-1.05,.18,.44)
@model('l2_home_slope','93a08a','5b7b66')
def _(h,s):
    # high front, one long slope to the back
    W=cabin(h,-1.25,1.05,-.55,1.25,.22,1.22,long(h,[(0,2.15),(1,1.22)],'x','board',sag=0)); h.door(W[0],.62,.62,1.08,'timber',False); h.window(W[0],1.60,.42,.62,.50,False,True); h.window(W[1],.8,.38,.40,.40,True); [h.window(house_kit.Side((-1.25,-.55),(1,0),2.3,1.22),u,.36,.30,.28,False) for u in(.5,1.15,1.8)]
    c,d=V(-1.05,-.57,1.55),V(-.15,-.57,1.55); e,f=V(-.15,-1.05,1.30),V(-1.05,-1.05,1.30); sheet(h,c,d,e,f,'shutter',1.03,.04); [h.bar((x,-1.03,1.30),(x,-.57,1.05),.03) for x in(-1.0,-.2)]
    h.chimney(.65,.65,1.4,2.45,.34,'stone'); h.block((-.62,-.80,0),(.75,.3,.12),'plank'); h.fence([(1.2,-.6),(1.75,-.6),(1.75,.9),(1.2,.9)],.42); [bush(h,1.48,y,.17,9,c) for y,c in((-.3,'bloom'),(.15,'gold'),(.58,'plaster'))]
# homes go by neighbourhood (HomeRules): FIELD straw, WOODS grass and boards, LAKE pale boards on stilts, CRAG slate and stone, STREET painted shingles
@model('l2_home_stack','d6b452','c8923e')
def _(h,s):
    # field: a slim house under a high straw hood
    W=cabin(h,-.95,.85,-.75,1.05,.20,1.55,long(h,gab(1.55,2.85),'y','thatch',over=.30,ends=.24),False); h.door(W[0],.55,.6,1.05,'timber',False); h.window(W[0],1.32,.42,.36,.42,True,True); h.window(h.gables[0],.9,.18,.36,.36,True); h.window(W[1],.9,.42,.42,.44,True); h.window(W[3],.9,.42,.42,.44,True)
    lean(h,.9,1.6,-.1,1.0,1.0,1.4); hay(h,1.25,.5,.34,.9); h.block((-.4,-1.0,0),(.7,.28,.11),'stone'); bush(h,-1.3,-.6,.24,8,'gold'); h.barrel(1.2,-.55,.18,.44)
@model('l2_home_tent','3f7d2e','6f8f7c')
def _(h,s):
    # woods: the roof is the house, grass down to the ground
    W=cabin(h,-1.05,1.05,-.7,1.15,.14,.42,long(h,gab(.42,2.30),'y','sod',over=.22,ends=.26,sag=.02)); h.door(W[0],1.05,.6,1.02,'timber',False); h.window(h.gables[0],1.05,.85,.30,.30,False); h.chimney(.42,.60,1.3,2.55,.32,'stone')
    h.block((0,-1.0,0),(.8,.3,.10),'plank'); h.logs(-1.25,-1.05,0,.7,2,.09,'x'); bush(h,1.25,-1.0,.26,6,'plaster'); h.limb([(.72,-1.35,0),(.72,-1.35,.30)],[.17,.15],'timber',9,.95); cap(h,V(.72,-1.35,.30),V(0,0,1),.15)
def stilts(h,x0,x1,y0,y1,z,deck=.62):
    """a floor on posts with a deck in front"""
    for x in(x0+.08,(x0+x1)/2,x1-.08):
        for y in(y0-deck+.08,y0+.05,y1-.08): h.bar((x,y,-.15),(x,y,z-.02),.07,'timber',.9,8)
    h.block(((x0+x1)/2,(y0-deck+y1)/2,z-.09),(x1-x0+.12,y1-y0+deck+.06,.09),'plank',0,.98)
    for i in range(int((y1-y0+deck)/.22)): y=y0-deck+.12+i*.22; h.bar((x0-.05,y,z+.004),(x1+.05,y,z+.004),.008,'timber',.7)
def steps(h,x,y,z):
    for i in range(2): h.block((x,y-.10-.2*i,z*(.62-.34*i)-.04),(.62,.20,.07),'plank',0,1.0)
@model('l2_home_pier','4f9098','c8923e')
def _(h,s):
    # lake: low and wide on stilts, a deck with a rail
    z=.42; stilts(h,-1.5,1.2,-.35,1.2,z,.75); W=cabin(h,-1.4,1.1,-.3,1.15,z,1.42,long(h,gab(1.42,1.98),'x','shingle',over=.30,sag=.02),False,False); h.door(W[0],1.6,.6,.90,'shutter',False); h.window(W[0],.65,.32,.52,.42,True,True); h.window(W[1],.7,.32,.42,.40,True); h.chimney(-.75,.6,1.5,2.35,.30,'stone')
    for a,b in((-1.5,-.35),(.75,1.2)): h.bar((a,-1.05,z+.40),(b,-1.05,z+.40),.03); [h.bar((x,-1.05,z),(x,-1.05,z+.42),.032) for x in(a,b)]
    steps(h,.2,-1.1,z); h.barrel(-1.25,-.72,.17,z+.40) if 0 else s['crate'](h,-1.15,-.72,z,.34,.2); h.bar((1.0,-.9,z),(1.0,-.9,1.35),.03); h.bar((1.0,-.9,1.33),(1.0,-1.25,1.33),.02)
@model('l2_home_keel','3f7f92','4f7f92')
def _(h,s):
    # lake: an old boat turned over makes the roof
    z=.34; stilts(h,-.95,.95,-.55,1.2,z,.5); arch=[(0,1.12),(.07,1.52),(.24,1.92),(.5,2.14),(.76,1.92),(.93,1.52),(1,1.12)]
    W=cabin(h,-.85,.85,-.5,1.15,z,1.12,long(h,arch,'y','hull',over=.10,ends=.26,sag=0),False,False); h.door(W[0],.85,.6,.95,'shutter',False); h.window(W[1],.8,.22,.42,.36,True); h.window(W[3],.8,.22,.42,.36,True)
    h.bar((0,-.78,2.26),(0,1.42,2.26),.06,'timber'); h.limb([(0,-.76,2.26),(0,-.98,2.36),(0,-1.08,2.58)],[.06,.05,.03],'timber',8,1.0); steps(h,0,-1.05,z)
    for m in(-1,1): h.bar((1.35+m*.03,-.6,.0),(1.2,-.1,1.25),.022,'plank')
    h.barrel(1.3,.45,.19,.46); h.solid((-1.25,-.2,.12),(.24,.20,.14),'sand',lambda d:.75+.25*d.z,dabs.ICO2,.2)
@model('l2_home_net','6fa9a4','a85a4a')
def _(h,s):
    # lake: narrow and high, one slope to the wind
    z=.40; stilts(h,-.85,.75,-.5,1.1,z,.55); W=cabin(h,-.8,.7,-.45,1.05,z,1.75,long(h,[(0,1.80),(1,2.55)],'y','hull',over=.22,ends=.24,sag=0),False,False); h.door(W[0],.48,.56,.98,'shutter',False); h.window(W[0],1.12,.72,.34,.42,False,True); h.window(W[1],.75,1.35,.44,.40,True); h.window(W[1],.75,.45,.44,.42,True); h.window(W[3],.75,.55,.44,.42,True); steps(h,-.32,-1.0,z)
    for y in(-.4,.9): h.bar((1.55,y,0),(1.55,y,1.25),.04)
    h.bar((1.55,-.5,1.22),(1.55,1.0,1.22),.025)
    for i in range(7): y=-.35+i*.2; h.solid((1.55,y,1.0),(.03,.04,.14),'stone',lambda d:.95+.2*d.z,dabs.ICO1,.05)
@model('l2_home_ledge','8b8f98','5b7b66')
def _(h,s):
    # crag: thick stone below, a long slate slope at the back
    W=h.stone_box(-1.35,1.15,-.6,1.2,0,.85,'stone',7); h.plank_box(-1.3,1.1,-.55,1.15,.85,1.35); W=h.sides(-1.35,1.15,-.6,1.2,0); roof(h,-1.3,1.1,-.55,1.15,1.35,[(0,1.62),(.30,2.12),(1,1.30)],'x','slate',sag=0); h.door(W[0],.65,.6,1.08,'timber',False); h.window(W[0],1.75,.50,.46,.44,True,True); h.window(W[1],.9,.45,.40,.42,True); h.chimney(.62,.05,1.6,2.75,.38,'stone')
    h.block((-.7,-.82,0),(.8,.3,.12),'stone'); s['rough'](h,1.45,-.5,.28); s['rough'](h,1.6,-.05,.2); bush(h,-1.6,-.55,.2,6,'bloom')
@model('l2_home_keep','8b8f98','a85a4a')
def _(h,s):
    # crag: a small square tower
    h.stone_box(-.85,.75,-.6,1.0,0,1.25,'stone',9); W=h.sides(-.85,.75,-.6,1.0,0); P=h.plank_box(-.95,.85,-.7,1.1,1.25,2.05) or h.sides(-.95,.85,-.7,1.1,1.25); [h.bar((x,-.6,1.02),(x,-.72,1.25),.04) for x in(-.75,-.05,.65)]; hip(h,-.95,.85,-.7,1.1,2.05,2.85,0,'slate',.24)
    h.door(W[0],.8,.6,1.05,'timber',False); h.window(P[0],.9,.18,.5,.42,True,True); h.window(P[1],.9,.18,.42,.42,True); h.window(P[3],.9,.18,.42,.42,True); h.chimney(.45,.75,2.1,3.0,.30,'stone'); h.block((-.05,-.82,0),(.75,.3,.12),'stone')
    lean(h,.80,1.55,-.2,.9,1.0,1.35); h.logs(1.18,.35,0,.8,3,.09,'y'); s['rough'](h,-1.2,-.4,.26); s['rough'](h,-1.25,.05,.18)
@model('l2_home_cave','757b86','5b7b66')
def _(h,s):
    # crag: low, half sunk between boulders, one slate slope
    h.stone_box(-1.45,1.05,-.45,1.15,0,1.2,'stone',9); W=h.sides(-1.45,1.05,-.45,1.15,0); roof(h,-1.45,1.05,-.45,1.15,1.2,[(0,1.22),(1,1.85)],'x','slate',over=.28,sag=0); h.door(W[0],1.6,.6,.98,'timber',False); h.window(W[0],.65,.42,.55,.42,True,True); h.window(W[1],.8,.45,.4,.4,True); h.chimney(-.95,.8,1.5,2.4,.36,'stone')
    for x,y,r in((1.35,.7,.42),(1.45,.15,.30),(-1.65,.9,.36)): s['rough'](h,x,y,r)
    h.block((.15,-.66,0),(.75,.3,.10),'stone'); bush(h,1.35,-.4,.2,7,'gold')
@model('l2_home_barn','8a6a8c','c8923e')
def _(h,s):
    # street: two floors under a bent roof, its short side to the road
    W=cabin(h,-1.05,.95,-.75,1.15,.22,1.45,None,False); T=h.plank_box(-1.12,1.02,-.88,1.2,1.45,1.72) or h.sides(-1.12,1.02,-.88,1.2,1.45); roof(h,-1.12,1.02,-.88,1.2,1.72,barn(1.72,2.85,.18),'y',over=.16,ends=.2); h.door(W[0],.55,.62,1.08,'timber',False); h.window(W[0],1.45,.42,.52,.46,True,True); [h.window(h.gables[0],u,.08,.36,.44,True,True) for u in(.62,1.52)]
    h.window(W[1],.95,.42,.44,.46,True); h.window(W[3],.95,.42,.44,.46,True); h.chimney(.55,.75,2.0,3.1,.32,'stone'); h.block((-.5,-1.0,0),(.75,.3,.13),'plank'); bush(h,1.25,-.55,.22,8); h.barrel(-1.35,-.5,.18,.44)
# ---------- homes of the player's village: white plaster in a wooden frame on a stone foot, under brick-orange tiles, after the picture the owner chose (31 Dec).
# The yard around them comes from HomeBuilder. names: l2_st_<lot>_<shape>  s 1x1  w 2x1  n 1x2  m 2x2  b 3x2, 'up' has a second floor (HomeGrowth)
BRICK,TEAL,GREEN,BLUE='b85c3c','4f8a86','5b7b66','4f7f92'
def shell(h,x0,x1,y0,y1,z,top,k='t',foot=True):
    """walls: t white plaster in a frame, y the same in ochre, s field stones; returns the four walls, the front one first"""
    if foot: h.stone_box(x0-.06,x1+.06,y0-.06,y1+.06,0,z,'stone',6)
    return h.stone_box(x0,x1,y0,y1,z,top,'stone',9) if k=='s' else h.timber_box(x0,x1,y0,y1,z,top,.95,.42,(0,1,2,3),.075,{'t':'plaster','y':'hay'}[k])
def tiled(h,x0,x1,y0,y1,z,pts,axis='x',k='t',over=.20,ends=.16,close=(1,1),sag=.05):
    """a tiled roof; returns its gable walls"""
    n=len(h.gables); roof(h,x0,x1,y0,y1,z,pts,axis,'clay',over,ends,sag,close,k); return h.gables[n:]
def home(h,x0,x1,y0,y1,wall,top,axis='x',k='t',z=.18,pts=None,**o): W=shell(h,x0,x1,y0,y1,z,wall,k); return W,tiled(h,x0,x1,y0,y1,wall,pts or gab(wall,top),axis,k,**o)
def floor2(h,x0,x1,y0,y1,z,wall,k='t',out=.10):
    """a second floor that stands out over the first on the ends of its beams; returns its walls"""
    n=max(3,round((x1-x0)/.42))
    for i in range(n+1): x=x0+.05+(x1-x0-.1)*i/n; h.bar((x,y0+.1,z-.05),(x,y0-out-.05,z-.05),.045)
    return h.timber_box(x0-out,x1+out,y0-out,y1,z,wall,.90,.40,(0,1,2,3),.075,{'t':'plaster','y':'hay'}[k])
def eye(h,x,y0,ym,wall,top,a=.52,b=.40,at=.22):
    """a dormer on the front slope of a roof whose ridge runs along x"""
    k=(top-wall)/(ym-y0); y=y0+at*(ym-y0); h.dormer(x,y,min(ym+.05,y+(b+a*.52)/k),wall+k*(y-y0)-.02,a,b)
def moss(h,x0,x1,y0,ym,wall,top,n=3):
    """green that grows on the front slope"""
    k=(top-wall)/(ym-y0)
    for i in range(n):
        x,v=dabs.R.uniform(x0+.1,x1-.1),dabs.R.uniform(.0,.75)
        for j in range(16): a,b=x+dabs.R.gauss(0,.13),max(-.1,v+dabs.R.gauss(0,.10)); h.facing_dab(V(a,y0+b*(ym-y0),wall+k*b*(ym-y0)+.13),dabs.R.uniform(.05,.09),dabs.R.uniform(.04,.07),'leaf',dabs.R.uniform(.72,1.0),V(0,-.5,.8))
def stack(h,x,y,shoulder,top,a=.46):
    """a chimney built up from the ground outside the wall"""
    h.stone_box(x-a/2,x+a/2,y-a/2,y+a/2,0,shoulder,'stone',9); h.block((x,y,shoulder),(a+.05,a+.05,.07),'stone',0,1.05); h.chimney(x,y,shoulder+.05,top,.32,'stone')
def porch(h,x0,x1,y0,y1,z,back,rail=True):
    """a tiled roof on posts, a wooden floor under it"""
    h.block(((x0+x1)/2,(y0+y1)/2+.03,0),(x1-x0-.04,y1-y0,.16),'plank',0,.95)
    for x in(x0+.08,x1-.08): h.bar((x,y0+.1,.1),(x,y0+.1,z),.05); h.bar((x,y0+.1,z-.30),(x+(.2 if x<(x0+x1)/2 else -.2),y0+.1,z-.04),.03)
    h.bar((x0,y0+.1,z),(x1,y0+.1,z),.05); clay(h,lambda u,v,l=0:V(x0-.06+(x1-x0+.12)*u,y0+(y1-y0)*v,z+.03+(back-z)*v+l),x1-x0,math.hypot(y1-y0,back-z))
    if rail:
        for v in(.30,.52): h.bar((x0+.08,y0+.1,v),(x0+(x1-x0)*.45,y0+.1,v),.022)
def step(h,x,y,w=.7): h.block((x,y,0),(w,.30,.13),'stone',0,1.04)
def awning(h,x0,x1,y0,y1,z,back,n=6):
    """striped cloth over a small stall"""
    for i in range(n): a,b=x0+(x1-x0)*i/n,x0+(x1-x0)*(i+1)/n; c='cloth' if i%2 else 'plaster'; sheet(h,V(a,y0,z),V(b,y0,z),V(b,y1,back),V(a,y1,back),c,1.0,.04,3); hem(h,V(a,y0,z),V(b,y0,z),.10,c,2)
    for x in(x0+.05,x1-.05): pole(h,x,y0+.05,z,.03)
@model('l2_st_s_gable',BRICK,GREEN)
def _(h,s):
    W,G=home(h,-.70,.62,-.52,.74,1.18,1.92,'x'); h.door(W[0],.90,.48,.90,'timber',False); h.window(W[0],.36,.36,.32,.40,False,True); h.window(W[1],.62,.36,.32,.40,False,True); h.window(G[1],.63,.12,.24,.28,False); stack(h,-.72,.12,1.25,2.35,.42); moss(h,-.6,.6,-.52,.11,1.18,1.92,2); step(h,.20,-.72,.6); h.ivy(W[0],.12,1.1,.14,2)
@model('l2_st_s_hip',BRICK,TEAL)
def _(h,s):
    W=shell(h,-.68,.68,-.50,.72,.18,1.20); hip(h,-.68,.68,-.50,.72,1.20,2.02,.35,'clay',.20); h.door(W[0],.94,.48,.92,'timber',False); h.window(W[0],.38,.38,.34,.42,True,True); h.window(W[1],.6,.38,.34,.40,True); h.window(W[3],.6,.38,.34,.40,True); eye(h,-.02,-.50,.11,1.20,1.98,.44,.34,.28); h.chimney(-.40,.42,1.3,2.25,.30,'stone'); step(h,.26,-.70,.6)
@model('l2_st_s_long',BRICK,BLUE)
def _(h,s):
    # stone below, the gable to the street
    W,G=home(h,-.66,.66,-.52,.72,1.16,1.96,'y','s',ends=.18); 
    h.door(W[0],.42,.52,.92,'sand',False,True); h.window(W[0],1.0,.38,.32,.40,False,True); h.window(G[0],.66,.18,.28,.32,False,True); h.window(W[1],.62,.36,.32,.38,True); h.window(W[3],.62,.36,.32,.38,True); h.chimney(.36,.40,1.3,2.18,.30,'stone'); step(h,-.24,-.72,.6); h.ivy(W[0],1.22,1.2,.14,3)
@model('l2_st_s_up',BRICK,TEAL)
def _(h,s):
    # the tall ochre one
    W=shell(h,-.62,.60,-.44,.72,.22,1.24,'s'); T=floor2(h,-.62,.60,-.44,.72,1.24,2.16,'y'); G=tiled(h,-.72,.70,-.54,.72,2.16,gab(2.16,2.92),'y','y',.18,.16); h.door(W[0],.84,.48,.92,'timber',False); h.window(W[0],.34,.40,.28,.38,False,True)
    for u in(.40,1.02): h.window(T[0],u,.26,.30,.42,True,True)
    h.window(G[0],.71,.14,.26,.30,False); h.window(T[1],.62,.26,.32,.40,True); h.window(T[3],.62,.26,.32,.40,True); h.chimney(.32,.42,2.3,3.15,.28,'stone'); step(h,.22,-.64,.6)
@model('l2_st_w_long',BRICK,GREEN)
def _(h,s):
    # a small house with a wood shelter against its side
    W,G=home(h,-1.55,.62,-.50,.74,1.20,1.98,'x'); h.door(W[0],.62,.52,.94,'timber',False); h.window(W[0],1.55,.38,.46,.42,True,True); h.window(W[3],.6,.36,.36,.40,False,True); h.window(G[0],.62,.16,.26,.30,False); eye(h,-.35,-.50,.12,1.20,1.98,.54,.40); stack(h,.72,.36,1.3,2.40,.40); moss(h,-1.4,.5,-.5,.12,1.2,1.98,2); step(h,-.93,-.70); h.ivy(W[0],.10,1.3,.10,3); bench(h,0,-.72,.7,.28,.34)
    lean(h,.96,1.72,-.44,.66,.98,1.24); h.logs(1.34,.38,0,.6,3,.09,'x'); h.barrel(1.32,-.22,.17,.42)
@model('l2_st_w_hip',BRICK,TEAL)
def _(h,s):
    # stone cottage with a porch of its own
    W,G=home(h,-1.55,.42,-.48,.74,1.20,1.96,'x','s'); h.door(W[0],1.42,.52,.94,'timber',False); h.window(W[0],.58,.38,.46,.42,False,True); h.window(W[3],.6,.38,.34,.40,False,True); eye(h,-.95,-.48,.13,1.20,1.96,.50); stack(h,-1.58,.35,1.3,2.35,.40); moss(h,-1.4,.3,-.48,.13,1.2,1.96,4)
    lean(h,.46,1.62,-.52,.70,1.04,1.30); h.logs(1.05,.42,0,.9,3,.09,'x'); h.barrel(.72,-.30,.16,.40); h.barrel(1.40,-.28,.17,.42); step(h,-.13,-.68); h.ivy(W[0],1.0,1.2,.10,2)
@model('l2_st_w_up',BRICK,TEAL)
def _(h,s):
    W=shell(h,-1.55,1.48,-.42,.72,.20,1.24); tiled(h,-.05,1.48,-.42,.72,1.24,gab(1.24,1.94),'x','t',.20,.14); T=floor2(h,-1.50,-.08,-.42,.72,1.24,2.16); G=tiled(h,-1.60,.02,-.52,.72,2.16,gab(2.16,2.94),'y','t',.18,.16); h.window(G[0],.81,.14,.30,.34,False,True)
    h.door(W[0],.66,.54,.94,'timber',False); [h.window(W[0],u,.38,.38,.42,False,True) for u in(1.32,2.42)]; [h.window(T[0],u,.28,.34,.42,True,True) for u in(.46,1.16)]; [h.window(T[k],.58,.28,.34,.42,True) for k in(1,3)]; h.window(W[1],.58,.38,.36,.40,False,True); h.chimney(.95,.38,1.5,2.28,.32,'stone'); step(h,-.90,-.62)
@model('l2_st_n_gable',BRICK,GREEN)
def _(h,s):
    W,G=home(h,-.68,.68,-1.28,.45,1.22,2.04,'y'); h.door(W[0],.94,.50,.94,'timber',False); h.window(W[0],.38,.38,.34,.42,True,True); h.window(G[0],.68,.16,.28,.32,False,True); [h.window(W[k],u,.38,.34,.42,k==1,True) for k in(1,3) for u in(.5,1.25)]; stack(h,.72,.18,1.3,2.40,.38); step(h,.26,-1.48,.6)
    B=shell(h,-.60,.60,.52,1.46,.14,1.0,'s'); tiled(h,-.60,.60,.46,1.46,1.0,[(0,1.52),(1,1.02)],'x','s',.14,.10,(1,1),0); h.window(B[2],.60,.34,.32,.36,False); h.ivy(W[0],.06,1.3,.12,2)
@model('l2_st_n_barn',BRICK,TEAL)
def _(h,s):
    # the round roof, stone below
    W,G=home(h,-.70,.70,-1.22,1.02,1.20,2.10,'y','s',pts=round_top(1.20,2.10),over=.10,ends=.20); h.door(W[0],.44,.54,.96,'sand',False,True); h.window(W[0],1.04,.38,.32,.42,False,True); h.window(G[0],.70,.20,.36,.38,False,True); [h.window(W[k],u,.38,.34,.42,True) for k in(1,3) for u in(.55,1.60)]; h.chimney(.36,.50,1.6,2.45,.32,'stone'); step(h,-.26,-1.42,.6); h.ivy(W[0],1.30,1.5,.12,3); h.logs(0,1.36,0,1.1,2,.10,'x')
@model('l2_st_n_up',BRICK,BLUE)
def _(h,s):
    W=shell(h,-.64,.64,-1.20,.35,.22,1.24,'s'); T=floor2(h,-.64,.64,-1.20,.35,1.24,2.16); G=tiled(h,-.74,.74,-1.30,.35,2.16,gab(2.16,3.0),'y','t',.18,.16); h.window(G[0],.74,.16,.28,.32,False,True); h.door(W[0],.88,.50,.94,'sand',False,True); h.window(W[0],.36,.40,.28,.38,False,True); [h.window(T[0],u,.28,.32,.42,True,True) for u in(.42,1.06)]; [h.window(T[k],.82,.28,.36,.42,True) for k in(1,3)]; [h.window(W[k],.8,.38,.34,.40,False) for k in(1,3)]
    B,_=home(h,-.62,.62,.42,1.46,1.08,1.72,'y','t',.16,None,over=.16,ends=.12); h.window(B[1],.55,.34,.34,.38,False,True); h.chimney(-.32,1.02,1.2,2.05,.28,'stone'); step(h,.24,-1.42,.6)
@model('l2_st_m_ell',BRICK,GREEN)
def _(h,s):
    # the angled house of the picture: a porch in the corner
    A,_=home(h,-1.50,1.45,.02,1.40,1.26,2.12,'x'); C,G=home(h,-1.46,-.18,-1.12,.10,1.26,2.02,'y',over=.18,ends=.16); h.window(C[0],.64,.38,.52,.46,False,True); h.window(G[0],.64,.16,.28,.32,False,True); h.window(C[3],.60,.38,.38,.42,True); h.door(A[0],1.80,.56,.98,'timber',False); h.window(A[0],2.52,.38,.36,.44,False,True); [h.window(A[k],.70,.38,.38,.42,True) for k in(1,3)]; [h.window(A[2],u,.38,.36,.42,True) for u in(.7,2.2)]
    porch(h,-.12,1.45,-.70,-.02,1.06,1.30); eye(h,.68,.02,.71,1.26,2.12,.54,.42,.30); h.chimney(-.55,1.0,1.7,2.62,.36,'stone'); step(h,.35,-.86,.8); h.ivy(C[0],.10,1.2,.10,2)
@model('l2_st_m_hip',BRICK,TEAL)
def _(h,s):
    W=shell(h,-1.36,1.05,-.45,1.24,.20,1.28); hip(h,-1.36,1.05,-.45,1.24,1.28,2.26,.75,'clay',.24); h.door(W[0],1.72,.58,.98,'timber',False); h.window(W[0],.66,.40,.56,.46,True,True); h.window(W[1],.6,.40,.36,.44,True); h.window(W[3],1.1,.40,.40,.44,False,True); h.window(W[2],.8,.40,.38,.44,True); eye(h,-.62,-.45,.40,1.28,2.26,.58,.42,.22); h.chimney(.55,.70,1.6,2.64,.36,'stone')
    porch(h,-.02,1.05,-1.02,-.46,1.04,1.26); step(h,.40,-1.16,.7); h.ivy(W[0],.08,1.4,.12,3); h.barrel(1.34,-.12,.17,.42); h.logs(1.36,.62,0,.8,2,.09,'y')
@model('l2_st_m_clip',BRICK,GREEN)
def _(h,s):
    # field stones, moss on the tiles, a wood shelter at the side
    W,G=home(h,-1.50,.55,-.45,1.30,1.32,2.22,'x','s'); h.door(W[0],1.42,.58,1.0,'timber',False); h.window(W[0],.62,.40,.48,.46,False,True); h.window(W[3],.85,.40,.40,.42,False,True); h.window(G[0],.87,.18,.30,.34,False); moss(h,-1.4,.4,-.45,.42,1.32,2.22,7); h.chimney(-.95,.72,1.7,2.68,.36,'stone'); h.ivy(W[0],.16,1.4,.14,3); step(h,-.08,-.66)
    porch(h,.62,1.68,-.40,1.10,1.02,1.02+.38,False); h.logs(1.18,.72,.16,.8,3,.10,'x'); h.barrel(.92,-.08,.17,.42); bench(h,-.95,-.72,.8,.30,.36)
@model('l2_st_m_barn',BRICK,TEAL)
def _(h,s):
    # the round roof with a small stall
    W,G=home(h,-1.30,.62,-.80,1.18,1.30,2.44,'y','s',pts=round_top(1.30,2.44),over=.12,ends=.22); h.door(W[0],.52,.62,1.04,'sand',False,True); h.window(W[0],1.38,.40,.44,.46,False,True); h.window(G[0],.96,.24,.52,.46,False,True); [h.window(W[3],u,.40,.38,.42,True) for u in(.55,1.45)]; h.window(W[1],1.4,.40,.36,.42,False); h.chimney(.24,.60,1.9,2.84,.36,'stone'); step(h,-.78,-1.0); h.ivy(W[0],1.78,1.9,.14,4)
    awning(h,.70,1.72,-.62,.42,1.06,1.42); h.block((1.21,-.42,0),(.92,.34,.50),'plank',0,1.0); [h.solid((x,-.42,.56),.075,c) for x,c in((.92,'bloom'),(1.10,'gold'),(1.28,'leaf'),(1.46,'bloom'))]; house_kit.crate(h,1.30,.72,0,.36); h.barrel(.95,.78,.17,.42)
@model('l2_st_m_slide',BRICK,GREEN)
def _(h,s):
    # high at the front, one long slope down to the back, a porch on the street
    W,G=home(h,-1.32,1.22,-.45,1.34,1.26,2.16,'x',pts=[(0,1.30),(.40,2.16),(1,1.12)]); h.door(W[0],1.85,.58,.98,'timber',False); h.window(W[0],.72,.40,.58,.48,True,True); [h.window(W[k],.85,.40,.38,.42,True) for k in(1,3)]; eye(h,-.70,-.45,.27,1.30,2.16,.56,.42,.24); stack(h,-1.38,.30,1.4,2.62,.44); porch(h,.05,1.22,-1.02,-.46,1.04,1.26); step(h,.52,-1.12); h.ivy(W[0],.14,1.2,.10,2)
@model('l2_st_m_cross',BRICK,TEAL)
def _(h,s):
    # a high front gable to one side, the kitchen lower beside it
    C,G=home(h,-1.45,.12,-.92,1.22,1.36,2.36,'y',over=.20,ends=.18); A,E=home(h,.10,1.48,-.15,1.22,1.12,1.84,'x','s',over=.18,ends=.14,close=(0,1)); h.door(C[0],1.12,.56,1.0,'timber',False); h.window(C[0],.45,.42,.40,.46,True,True); h.window(G[0],.78,.24,.38,.42,False,True); h.window(A[0],.78,.36,.40,.42,False,True); h.window(E[-1],.68,.12,.24,.26,False); [h.window(C[3],u,.42,.38,.44,True) for u in(.7,1.6)]; h.window(C[2],.8,.42,.38,.44,True); stack(h,1.50,.60,1.2,2.30,.42); step(h,-.32,-1.12); moss(h,.3,1.4,-.15,.53,1.12,1.84,2); h.ivy(C[0],1.50,1.6,.08,3); bench(h,.80,-.42,.8,.30,.36)
@model('l2_st_m_wing',BRICK,BLUE)
def _(h,s):
    # an ochre wing against a white house
    A,_=home(h,-1.55,.30,.10,1.32,1.16,1.86,'x','y'); C,G=home(h,.16,1.44,-.92,1.24,1.54,2.36,'y',over=.18,ends=.16); h.door(A[0],1.20,.54,.90,'timber',False); h.window(A[0],.50,.36,.42,.42,True,True); h.window(C[0],.64,.48,.46,.52,True,True); h.window(G[0],.64,.18,.28,.32,False,True); [h.window(C[1],u,.48,.38,.46,True) for u in(.6,1.55)]; h.window(C[3],1.75,.48,.34,.44,False,True); eye(h,-1.05,.10,.71,1.16,1.86,.48,.36); h.chimney(-.45,.95,1.4,2.32,.34,'stone'); step(h,-.35,-.10); h.ivy(C[0],1.18,1.5,.10,3)
@model('l2_st_m_up',BRICK,TEAL)
def _(h,s):
    # the ochre town cottage with a balcony
    W=shell(h,-1.10,.98,-.66,1.14,.22,1.30,'y'); T=floor2(h,-1.10,.98,-.66,1.14,1.30,2.24,'y'); G=tiled(h,-1.20,1.08,-.76,1.14,2.24,gab(2.24,3.18),'y','y',.20,.20); h.door(W[0],1.50,.58,1.0,'timber',False); h.window(W[0],.58,.40,.50,.46,True,True); [h.window(T[0],u,.28,.38,.46,True) for u in(.48,1.80)]; h.door(T[0],1.14,.42,.78,'timber',False); h.window(G[0],1.14,.18,.34,.38,False,True); [h.window(T[k],u,.28,.36,.44,True,k==1) for k in(1,3) for u in(.50,1.35)]; [h.window(W[k],.95,.40,.38,.42,True) for k in(1,3)]; h.chimney(.55,.62,2.6,3.42,.36,'stone'); step(h,.40,-.88)
    h.block((-.06,-1.0,1.28),(1.0,.44,.06),'plank',0,1.0)
    for x in(-.52,-.06,.40): h.bar((x,-1.19,1.30),(x,-1.19,1.66),.024)
    h.bar((-.54,-1.19,1.66),(.42,-1.19,1.66),.03); [h.bar((x,-.72,.98),(x,-1.18,1.28),.032) for x in(-.48,.36)]; lean(h,1.10,1.72,-.10,1.05,1.0,1.28); h.logs(1.42,.50,0,.9,3,.09,'y')
@model('l2_st_m_uphip',BRICK,GREEN)
def _(h,s):
    W=shell(h,-1.30,.66,-.52,1.16,.22,1.30,'s'); T=floor2(h,-1.30,.66,-.52,1.16,1.30,2.22); hip(h,-1.40,.76,-.62,1.16,2.22,3.14,.55,'clay',.22); h.door(W[0],1.38,.58,1.0,'sand',False,True); h.window(W[0],.56,.42,.44,.44,False,True); [h.window(T[0],u,.28,.40,.46,True,True) for u in(.60,1.56)]; [h.window(T[k],u,.28,.34,.44,True) for k in(1,3) for u in(.50,1.25)]; eye(h,-.32,-.62,.27,2.22,3.14,.48,.38,.26); h.chimney(-.82,.70,2.6,3.44,.34,'stone'); step(h,.08,-.74); h.ivy(W[0],.12,2.0,.14,4)
    B=shell(h,.74,1.58,.05,1.12,.16,1.04,'t'); tiled(h,.70,1.58,.05,1.12,1.04,[(0,1.58),(1,1.06)],'y','t',.14,.12,(1,1),0); h.window(B[0],.42,.34,.34,.38,False,True)
@model('l2_st_b_long',BRICK,TEAL)
def _(h,s):
    # a farm family's house that grew bit by bit: the white gable first, a long kitchen, then a stone shed and a wood shelter
    C,G=home(h,-2.05,-.48,-1.05,1.22,1.40,2.42,'y',over=.20,ends=.18); A,_=home(h,-.50,1.15,-.10,1.24,1.20,1.98,'x',close=(0,1)); B=shell(h,1.15,2.02,.10,1.18,.14,.98,'s'); tiled(h,1.10,2.02,.10,1.18,.98,[(0,1.52),(1,1.00)],'y','s',.14,.12,(1,1),0)
    h.window(C[0],.52,.42,.48,.48,True,True); h.window(G[0],.78,.24,.40,.44,False,True); [h.window(C[3],u,.42,.38,.44,True) for u in(.7,1.6)]; h.door(A[0],.52,.60,.98,'timber',False); h.window(A[0],1.22,.38,.40,.42,False,True); h.window(A[2],.8,.40,.38,.42,True); h.door(B[0],.44,.46,.78,'timber',False); porch(h,-.40,.62,-.78,-.12,1.02,1.22); eye(h,.55,-.10,.57,1.20,1.98,.52,.40); h.chimney(-.20,.85,1.6,2.72,.38,'stone')
    step(h,.08,-.94,.8); h.ivy(C[0],1.40,1.9,.12,4); moss(h,-.3,1.0,-.1,.57,1.2,1.98,3); h.barrel(1.00,-.40,.17,.42); h.logs(1.62,-.22,0,.7,3,.09,'x'); bench(h,-1.25,-1.32,.8,.28,.34)
@model('l2_st_b_wing',BRICK,GREEN)
def _(h,s):
    # a white house against a small round stone barn, with a stall for what the garden gives
    A,_=home(h,-.85,1.35,-.35,1.30,1.28,2.24,'x',close=(0,1)); C,G=home(h,-2.10,-.82,-.98,1.14,1.24,2.24,'y','s',pts=round_top(1.24,2.24),over=.10,ends=.18); h.door(A[0],.62,.58,1.0,'timber',False); h.window(A[0],1.56,.40,.54,.48,True,True); h.door(C[0],.64,.70,1.02,'sand',False,True); h.window(G[0],.64,.22,.36,.38,False,True); h.window(C[3],1.2,.40,.36,.42,False,True); h.window(A[1],.9,.40,.40,.44,True); h.window(A[2],.8,.40,.38,.44,True); eye(h,.55,-.35,.47,1.28,2.24,.58,.42); h.chimney(-.35,.90,1.8,2.78,.38,'stone')
    step(h,-.23,-.58,.8); step(h,-1.46,-1.18,.8); h.ivy(C[0],.10,1.6,.10,4); moss(h,-.6,1.2,-.35,.47,1.28,2.24,3)
    awning(h,1.45,2.35,-.75,.35,1.04,1.40); h.block((1.90,-.52,0),(.80,.34,.50),'plank',0,1.0); [h.solid((x,-.52,.56),.075,c) for x,c in((1.66,'bloom'),(1.84,'gold'),(2.02,'leaf'),(2.18,'bloom'))]; house_kit.crate(h,2.0,.62,0,.36); h.barrel(1.62,.72,.17,.42)
@model('l2_st_b_up',BRICK,TEAL)
def _(h,s):
    # stone below, white above under a big gable; the old one-storey house still leans on its side
    W=shell(h,-.62,1.42,-.70,1.26,.22,1.34,'s'); T=floor2(h,-.62,1.42,-.70,1.26,1.34,2.28); G=tiled(h,-.72,1.52,-.80,1.26,2.28,gab(2.28,3.28),'y','t',.20,.20); h.window(G[0],1.12,.20,.36,.40,False,True); h.door(W[0],.58,.66,1.06,'sand',False,True); h.window(W[0],1.45,.42,.46,.46,False,True); h.window(T[0],.62,.30,.44,.48,True,True); h.window(T[0],1.62,.30,.36,.48,False,True); [h.window(T[1],u,.30,.38,.46,True,u<1) for u in(.55,1.40)]; h.window(T[3],.95,.30,.40,.46,True)
    B,E=home(h,-2.05,-.64,-.25,1.20,1.18,1.98,'x','y',over=.18,ends=.14,close=(1,0)); h.window(B[0],.72,.38,.46,.44,True,True); h.window(B[3],.75,.38,.38,.42,False,True); eye(h,-1.42,-.25,.47,1.18,1.98,.52,.40); h.chimney(.95,.66,2.7,3.58,.38,'stone')
    step(h,-.04,-.94,.9); h.ivy(W[0],1.98,1.9,.10,5); bench(h,-1.35,-.55,.8,.30,.36); lean(h,1.60,2.30,-.10,1.0,1.02,1.30); h.logs(1.94,.50,0,.9,3,.09,'y'); h.barrel(1.92,-.36,.17,.42)
# ---------- storybook homes of a medieval land with magic. The owner chose these (hat, tall, tree, tower) and four of the row above (31 Dec): nothing may lean
# the other homes l2_st_* stay here as sources, the game file holds only what the game builds
def curve(q,k=1.7,flat=.30): return flat*q+(1-flat)*max(0,q)**k   # low and wide at the eave, steep at the ridge
def swoop(h,x0,x1,y0,y1,z,top,axis='x',over=.26,ends=.22,lift=.16,k=1.7,flat=.42,fill='t',close=(1,1)):
    """a tiled roof with hollow slopes and a nearly straight ridge; returns the gable walls"""
    if axis=='x': A,B,C,D=x0,x1,y0,y1; pos=lambda l,c,t:V(l,C+(D-C)*c,t)
    else: A,B,C,D=y0,y1,x0,x1; pos=lambda l,c,t:V(C+(D-C)*c,l,t)
    half=(D-C)/2; H=top-z; o=over/half; g=[]; prof=lambda q:z+H*(curve(q,k,flat) if q>=0 else q*flat*.55)
    for sd in(0,1):
        def point(u,v,l=0,sd=sd):
            q=-o+(1+o)*v; c=q/2 if sd==0 else 1-q/2; return pos(A-ends+(B-A+2*ends)*u,c,prof(q)+lift*(2*u-1)**2*max(0,q)-.02+.06+l*.8)+(pos(0,0,0)-pos(0,1,0)).normalized()*l*.5*(1 if sd==0 else -1)
        run=math.hypot(half+over,H)*1.05; h.tiles(point,B-A+2*ends,run,'roof',.21,.23,0,.045); n=8
        for i in range(6):
            for j in range(n): a,b,c,d=i/6,(i+1)/6,j/n,(j+1)/n; h.quad([point(a,c,-.01),point(b,c,-.01),point(b,d,-.01),point(a,d,-.01)],'roof',.6); h.quad([point(a,c,-.08),point(b,c,-.08),point(b,d,-.08),point(a,d,-.08)],'timber',.45,V(0,0,-1))
        for u in(0,1): h.limb([point(u,j/n,.0) for j in range(n+1)],[.06]*(n+1),'timber',6,.95)
    for i in range(10): a,b=[pos(A-ends+(B-A+2*ends)*u,.5,top+.12+lift*(2*u-1)**2) for u in(i/10,(i+1)/10)]; h.bar(a,b,.075,'roof',.95,7)
    for u,on in zip((0,1),close):
        if not on: continue
        if axis=='y': w=house_kit.Side((x0,y0),(1,0),x1-x0,z) if u==0 else house_kit.Side((x1,y1),(-1,0),x1-x0,z)
        else: w=house_kit.Side((x0,y1),(0,-1),y1-y0,z) if u==0 else house_kit.Side((x1,y0),(0,1),y1-y0,z)
        e=lambda x:prof(1-abs(2*x/w.L-1))-z; m=14
        for i in range(m): a,b=w.L*i/m,w.L*(i+1)/m; h.quad([w.at(a,0),w.at(b,0),w.at(b,max(.004,e(b))),w.at(a,max(.004,e(a)))],{'t':'plaster','y':'hay','s':'stone'}[fill],.97,w.n,.5)
        h.beam(w,(0,.05),(w.L,.05),.12,.055); h.beam(w,(w.L/2,0),(w.L/2,H-.1),.09,.045); h.beam(w,(w.L*.27,H*.30),(w.L*.73,H*.30),.08,.05) if H>.9 else 0
        for d in(-1,1): h.beam(w,(w.L/2+d*w.L*.24,.06),(w.L/2+d*.04,H*.55),.07,.036)
        h.gables.append(w); g.append(w)
    return g
def hat(h,x,y,r,z,top,over=.26,tip=(0,0),n=12,k=1.75,flat=.20):
    """a round roof like a wizard's hat: wide brim, a straight point"""
    R0=r+over; H=top-z; rad=lambda v:R0*(max(0,1-v)**k*(1-flat)+max(0,1-v)*flat)+.015; mid=lambda v:V(x+tip[0]*max(0,v)**2.4,y+tip[1]*max(0,v)**2.4,z-over*.35+(H+over*.35)*v)
    for i in range(n):
        a0,a1=[math.tau*(j-.5)/n-math.pi/2 for j in(i,i+1)]
        def point(u,v,l=0,a0=a0,a1=a1): a=a0+(a1-a0)*u; o=V(math.cos(a),math.sin(a),0); return mid(v)+o*(rad(v)+l*.7)+V(0,0,l*.6)
        h.tiles(point,math.tau*R0/n*.55,math.hypot(R0,H),'roof',.21,.21,0,.04)
        for j in range(10): p=[point(0,j/10,-.01),point(1,j/10,-.01),point(1,(j+1)/10,-.01),point(0,(j+1)/10,-.01)]; h.quad(p,'roof',.62)
        e,f=point(0,0,-.02),point(1,0,-.02); h.face([e,f,V(x,y,z-.02)],'timber',.45,V(0,0,-1)); h.bar(e,f,.035,'timber',.95)
    c=mid(1); return c
def drum(h,x,y,r,z0,z1,kind='s',n=12):
    """a round wall of field stones, or of white plaster between posts; returns the side k steps from the front"""
    p=lambda k,t,q=r:V(x+q*math.cos(math.tau*k/n-math.pi/2),y+q*math.sin(math.tau*k/n-math.pi/2),t)
    W=[]
    for i in range(n):
        a,b=p(i-.5,0),p(i+.5,0); w=house_kit.Side((a.x,a.y),(b.x-a.x,b.y-a.y),(b-a).length,z0); W.append(w)
        if kind=='s': h.sheet(w,z1-z0,'sand',(.62,.80)); h.stones(w,z1-z0,'sand',11)
        else:
            h.sheet(w,z1-z0,'plaster',(.88,1.0)); h.beam(w,(0,0),(0,z1-z0),.09,.05); h.beam(w,(0,.05),(w.L,.05),.10,.05); h.beam(w,(0,z1-z0-.05),(w.L,z1-z0-.05),.10,.05)
            if i%2: h.beam(w,(.05,.10),(w.L-.05,z1-z0-.10),.06,.035)
    return W
def moon(h,w,u,v,r=.20,box=False):
    """a round window in a wooden ring"""
    n=14; q=lambda R0,k,o:w.at(u+R0*math.cos(math.tau*k/n),v+R0*math.sin(math.tau*k/n),o); h.face([q(r,k,.05) for k in range(n)],'glass',.9,w.n,dabs.R.random())
    for k in range(n): h.quad([q(r,k,.075),q(r,k+1,.075),q(r+.07,k+1,.06),q(r+.07,k,.06)],'timber',dabs.R.uniform(.9,1.06),w.n)
    h.slab(w,u-.013,u+.013,v-r,v+r,.05,.066,'plaster',.95); h.slab(w,u-r,u+r,v-.013,v+.013,.05,.066,'plaster',.95)
    if box:
        h.slab(w,u-r-.08,u+r+.08,v-r-.19,v-r-.07,.03,.16,'timber',.9)
        for i in range(12): h.dab(w.at(u+dabs.R.uniform(-r-.05,r+.05),v-r-.05+dabs.R.uniform(-.03,.09),dabs.R.uniform(.09,.19)),w.n+V(0,0,.6),.055,.045,dabs.R.choice(['leaf','leaf','bloom','gold']),dabs.R.uniform(.85,1.05),w.n+V(0,0,.5))
def rounddoor(h,w,u,r=.44):
    """a round wooden door in a ring of stones"""
    n=16; v=r+.04; q=lambda R0,k,o:w.at(u+R0*math.cos(math.tau*k/n),v+R0*math.sin(math.tau*k/n),o); h.face([q(r,k,.05) for k in range(n)],'shutter',.95,w.n,.5)
    for k in range(n): h.quad([q(r,k,.10),q(r,k+1,.10),q(r+.12,k+1,.08),q(r+.12,k,.08)],'sand',dabs.R.uniform(.86,1.05),w.n); h.quad([q(r,k,.05),q(r,k+1,.05),q(r,k+1,.10),q(r,k,.10)],'sand',.7,w.n)
    for i in(-2,-1,0,1,2): x=i*r*.34; y=math.sqrt(r*r-x*x)*.97; h.slab(w,u+x-.008,u+x+.008,v-y,v+y,.05,.058,'timber',.6)
    h.slab(w,u-r*.80,u+r*.45,v+.13,v+.19,.055,.075,'iron',.9); h.slab(w,u-r*.80,u+r*.45,v-.22,v-.16,.055,.075,'iron',.9); h.solid(w.at(u+r*.55,v,.10),.04,'gold')
def lantern(h,p,drop=.22,s=1.0):
    p=V(*p); h.bar(p,p-V(0,0,drop),.010,'iron'); c=p-V(0,0,drop+.17*s); h.block(c,(.13*s,.13*s,.17*s),'glass',0,1.3); h.block(c+V(0,0,.17*s),(.18*s,.18*s,.04),'gold',0,1.0); h.block(c-V(0,0,.03),(.16*s,.16*s,.03),'gold',0,.9)
    for a in(-1,1):
        for b in(-1,1): h.bar(c+V(a*.065*s,b*.065*s,0),c+V(a*.065*s,b*.065*s,.17*s),.010,'gold')
def crystal(h,x,y,s=1.0,n=4):
    for i in range(n): a=i*2.4; t=V(x+.07*s*math.cos(a),y+.07*s*math.sin(a),0); u=V(.10*math.cos(a),.10*math.sin(a),1); l=s*(.42-.07*i); h.limb([t,t+u*l*.7,t+u*l],[.05*s,.055*s,.004],'magic',5,1.0)
def shroom(h,x,y,s=1.0,col='cloth'):
    h.limb([(x,y,0),(x+.01,y,.16*s),(x,y,.24*s)],[.045*s,.035*s,.04*s],'plaster',8,.95); h.solid((x,y,.25*s),(.14*s,.14*s,.09*s),col,lambda d:.80+.25*d.z); [h.dab(V(x+.08*s*math.cos(a),y+.08*s*math.sin(a),.325*s),V(math.cos(a),math.sin(a),1.6),.022*s,.022*s,'plaster',1.05) for a in(0,2.1,4.2)]
def tall(h,x,y,z0,z1,a=.40,seed=0):
    """an upright chimney of big stones with a clay pot"""
    n=max(4,round((z1-z0)/.20)); q=random.Random(seed)
    for i in range(n): s=a*(1.12-.14*i/n)+(.03 if i%2 else 0); h.block((x,y,z0+(z1-z0)*i/n),(s,s,(z1-z0)/n+.01),'sand',0,q.choice([.66,.74,.82,.90]))
    h.block((x,y,z1),(a+.10,a+.10,.09),'stone',0,1.1); h.block((x,y,z1+.09),(a*.50,a*.50,.14),'roof',0,.9); house_kit.TOPS.setdefault(h.name,[]).append((round(x,2),round(z1+.3,2),round(-y,2)))
def climb(h,pts,r=.06,every=.10,size=.10,blooms=0):
    """a vine or branch with leaves along it"""
    h.limb(pts,[r*(1-.6*i/len(pts)) for i in range(len(pts))],'timber',7,.8)
    for a,b in zip(pts,pts[1:]):
        a,b=V(*a),V(*b)
        for i in range(max(2,int((b-a).length/every))): p=a.lerp(b,dabs.R.random())+V(*[dabs.R.gauss(0,size*.7) for _ in range(3)]); h.facing_dab(p,size*dabs.R.uniform(.7,1.2),size*dabs.R.uniform(.6,.9),'leaf',dabs.R.uniform(.6,1.0),V(0,-.5,.8)); blooms and dabs.R.random()<blooms and berry(h,p+V(0,-.06,.04),.045,'bloom')
@model('l2_fan_hat','b85c3c','4f8a86')
def _(h,s):
    # the witch's cottage: stone below, white above, a bent hat of tiles, a small tower with a hat of its own
    x,y=.30,.12; A=drum(h,x,y,1.02,0,1.18); h.stone_box(-1.52,-.45,-.42,.92,0,.18); L=h.timber_box(-1.48,-.45,-.38,.88,.18,1.10,.8,.42,(0,1,2,3),.08)
    swoop(h,-1.48,-.30,-.38,.88,1.10,2.02,'x',over=.24,ends=.18,lift=.05,close=(1,0)); h.window(L[0],.46,.32,.42,.42,True,True); moon(h,L[3],.62,.52,.19,True); moon(h,h.gables[0],.63,.36,.15)
    for k in range(12): a=math.tau*k/12; h.bar((x+.95*math.cos(a),y+.95*math.sin(a),.98),(x+1.17*math.cos(a),y+1.17*math.sin(a),1.20),.045)
    B=drum(h,x,y,1.16,1.18,2.20,'t'); c=hat(h,x,y,1.16,2.20,4.05,.24); h.solid(c+V(0,0,.10),.085,'gold'); h.solid(c+V(0,0,.26),.05,'magic')
    rounddoor(h,A[0],A[0].L/2,.44); step(h,x,y-1.16,.8); [h.window(B[k],B[k].L/2,.26,.30,.42,False,True) for k in(0,2,10,4)]; moon(h,A[2],A[2].L/2,.62,.17,True); moon(h,A[10],A[10].L/2,.62,.17)
    # the tower stands on a bracket at the back corner
    tx,ty=1.18,.72; h.limb([(tx-.18,ty-.10,.55),(tx-.05,ty-.03,1.0),(tx,ty,1.35)],[.05,.24,.40],'stone',12,.8); T=drum(h,tx,ty,.42,1.35,2.75,'t',8); [h.window(T[k],T[k].L/2,.78,.20,.34,False) for k in(0,2,7)]; m=hat(h,tx,ty,.42,2.75,3.85,.20,(0,0),10); h.solid(m+V(0,0,.08),.07,'gold')
    tall(h,-.92,.72,1.5,2.75,.34,3); s0=x-.62
    h.bar((s0,y-1.0,1.12),(s0-.05,y-1.36,1.18),.028); lantern(h,(s0-.05,y-1.34,1.18),.08); climb(h,[(1.12,-.82,0),(1.22,-.72,.55),(1.16,-.80,1.1),(1.28,-.70,1.55),(1.05,-1.02,2.0)],.05,.05,.10,.25)
    crystal(h,-.72,-.92,1.1); crystal(h,-.52,-1.06,.7,3); shroom(h,1.35,-.95,1.1); shroom(h,1.52,-.80,.8); bush(h,-1.40,-.72,.22,6); house_kit.pot(h,-.28,-1.12,.12,.2,'roof','bloom')
@model('l2_fan_tall','b85c3c','4f7f92')
def _(h,s):
    # the tall house: each floor a little wider than the one below, walls upright (the owner wants nothing that leans), roof slopes hollow
    W=shell(h,-.95,.85,-.62,1.05,.20,1.22,'s'); T=floor2(h,-.95,.85,-.62,1.05,1.22,2.12,'t',.13); h.door(W[0],.55,.56,1.0,'sand',False,True); h.window(W[0],1.32,.40,.38,.44,False,True); [h.window(T[0],u,.26,.36,.46,True,u>1) for u in(.48,1.55)]; [h.window(T[k],.9,.26,.40,.44,True,True) for k in(1,3)]; moon(h,W[1],.8,.56,.18); h.window(T[2],.9,.26,.40,.44,True)
    G=swoop(h,-1.08,.98,-.75,1.05,2.12,3.78,'y',over=.26,ends=.26,lift=.08,k=1.5,flat=.55); h.window(G[0],1.03,.16,.32,.44,False,True); moon(h,G[0],1.03,.92,.12)
    # a side dormer wing with its own swooping roof
    n0=len(h.v); B=shell(h,.90,1.62,-.10,.92,.16,1.06,'t'); g=swoop(h,.78,1.62,-.10,.92,1.06,1.92,'x',over=.20,ends=.16,lift=.05,close=(0,1)); h.window(B[0],.36,.32,.32,.40,False,True); moon(h,g[0],.51,.34,.13); h.window(B[1],.5,.32,.34,.38,True)
    tall(h,-1.18,.40,0,3.35,.44,8)
    # balcony, sign, lanterns
    h.block((.60,-.98,1.20),(.72,.42,.06),'plank',0,1.0); [h.bar((x,-1.17,1.22),(x,-1.17,1.58),.022) for x in(.27,.60,.93)]; h.bar((.25,-1.17,1.58),(.95,-1.17,1.58),.028); [h.bar((x,-.64,.90),(x,-1.12,1.20),.03) for x in(.32,.88)]
    h.bar((-.98,-.74,1.62),(-1.0,-1.22,1.66),.026,'iron'); lantern(h,(-1.0,-1.18,1.65),.10,1.1); lantern(h,(-.02,-.86,1.17),.06,.85)
    climb(h,[(.78,-.70,0),(.92,-.72,.5),(.80,-.80,1.0),(1.02,-.82,1.6),(.92,-.90,2.2)],.045,.05,.10,.12); moss_=[h.facing_dab(V(-1.0+dabs.R.gauss(0,.10),dabs.R.uniform(-.7,.9),2.45+dabs.R.gauss(0,.05)),.07,.05,'leaf',dabs.R.uniform(.7,1.0),V(-.6,0,.8)) for _ in range(0)]
    step(h,-.40,-.86,.8); h.barrel(1.18,-.42,.17,.42); house_kit.crate(h,1.46,-.40,0,.30,.3); crystal(h,-.92,-.92,.8,3); bush(h,-1.32,-.42,.20,5); house_kit.pot(h,.02,-.92,.11,.18,'roof','bloom')
@model('l2_fan_tree','b85c3c','5b7b66')
def _(h,s):
    # the old tree's house: a low white cottage with a sweeping roof, held in the roots of a tree that grew through it
    W=shell(h,-1.35,.95,-.55,.98,.16,1.12); swoop(h,-1.35,.95,-.55,.98,1.12,2.42,'x',over=.40,ends=.26,lift=.08,k=1.6,flat=.40); G=h.gables
    rounddoor(h,W[0],1.62,.45); step(h,.27,-.78,.8); h.window(W[0],.62,.30,.52,.44,True,True); moon(h,W[1],.62,.52,.20,True); moon(h,W[3],.8,.52,.20,True); [moon(h,g,.76,.42,.16) for g in G]
    # an eyebrow gable over the door
    e=swoop(h,-.12,.70,-.92,.10,1.42,2.06,'y',over=.16,ends=.10,lift=.03,k=1.4,flat=.6,close=(1,0)); moon(h,e[0],.37,.22,.12); [h.bar((x,-.90,.0),(x,-.90,1.42),.045) for x in(-.20,.78)]; h.bar((-.26,-.90,1.40),(.84,-.90,1.40),.05)
    # the tree
    tr=[(1.05,.55,-.05),(1.02,.55,.6),(.90,.50,1.4),(.98,.45,2.2),(.80,.40,2.9)]; h.limb(tr,[.42,.32,.27,.25,.19],'timber',12,.80)
    for a,b,c in(((1.3,.1,0),(1.12,.32,.35),(1.0,.45,.9)),((1.62,.7,0),(1.30,.62,.3),(1.05,.55,.8)),((.9,1.35,0),(1.0,1.0,.4),(1.0,.6,1.0)),((1.15,-.42,0),(1.10,.0,.42),(.98,.42,1.2))): h.limb([a,b,c],[.05,.12,.15],'timber',8,.78)
    for q in([(.92,.48,1.9),(.40,.25,2.45),(-.15,.15,2.75)],[(.95,.45,2.3),(1.45,.30,2.75),(1.62,.15,2.95)],[(.85,.42,2.7),(.70,.85,3.1),(.55,1.0,3.3)],[(.82,.40,2.8),(.95,-.05,3.05),(1.0,-.35,3.15)]): h.limb(q,[.13,.09,.05],'timber',8,.85)
    for x,y,z,r in((.78,.45,3.45,.66),(.05,.20,3.02,.50),(1.48,.25,3.12,.52),(.55,.98,3.35,.48),(-.45,.42,3.12,.44),(.10,.75,3.42,.46),(1.02,-.28,3.32,.48),(.45,-.05,3.62,.46)): puff(h,(x,y,z),r,'leaf',size=.14)
    q=random.Random(4); [berry(h,(.75+q.gauss(0,.55),.2+q.gauss(0,.35)-.35,3.35+q.gauss(0,.28)),.05,'bloom') for _ in range(26)]
    lantern(h,(-.30,-.05,2.85),.22,1.05); lantern(h,(.29,-.96,1.40),.05,.85); lantern(h,(1.60,-.02,2.88),.50,1.05); lantern(h,(1.05,-.45,2.95),.72,.95); tall(h,-.98,.55,1.7,3.0,.34,5)
    for i in range(3): x=-1.1+.42*i; moss(h,x-.2,x+.3,-.55,.21,1.12,1.95,1)
    climb(h,[(-1.30,-.62,0),(-1.36,-.66,.5),(-1.24,-.70,1.0),(-1.05,-.86,1.35),(-.70,-.62,1.60)],.045,.05,.10,.3)
    shroom(h,1.30,-.72,1.3); shroom(h,1.52,-.58,.9); shroom(h,1.44,-.86,.7); crystal(h,-1.02,-.92,.9); bush(h,-.62,-.86,.17,5); h.barrel(-1.58,.35,.16,.40); h.logs(-1.60,.80,0,.5,2,.08,'y')
@model('l2_fan_tower','b85c3c','4f8a86')
def _(h,s): tower(h)
@model('l2_fan_slim','b85c3c','4f8a86')
def _(h,s): tower(h,True)
def tower(h,is_slim=False):
    # a home that is a tower: a narrow foot, four floors, a balcony, a kitchen leaning on its side
    n=10; A=drum(h,0,0,.80,0,1.28,'s',n); A2=drum(h,0,0,.74,1.28,2.16,'s',n)
    ring=lambda r,z,k:V(r*math.cos(math.tau*k/n-math.pi/2),r*math.sin(math.tau*k/n-math.pi/2),z)
    for k in range(n): h.quad([ring(.80,1.28,k-.5),ring(.80,1.28,k+.5),ring(.74,1.33,k+.5),ring(.74,1.33,k-.5)],'sand',1.0,V(0,0,1)); h.bar(ring(.81,1.27,k-.5),ring(.81,1.27,k+.5),.045,'sand',1.0,6)
    for k in range(n): h.bar(ring(.72,1.92,k-.5),ring(.92,2.18,k-.5),.045)
    B=drum(h,0,0,.92,2.16,2.98,'t',n); C=drum(h,0,0,.88,2.98,3.78,'t',n); hat(h,0,0,.88,3.78,5.45,.24,(0,0),n,1.7,.24)
    h.solid((0,0,5.53),.08,'gold'); h.bar((0,0,5.5),(0,0,5.95),.018,'iron'); h.face([V(.01,0,5.92),V(.36,.02,5.82),V(.01,0,5.70)],'cloth',1.0,V(0,-1,.2),[0,.8,0],1); h.face([V(.01,.004,5.92),V(.36,.024,5.82),V(.01,.004,5.70)],'cloth',.8,V(0,1,.2),[0,.8,0],1)
    m=lambda W,k:(W[k%n],W[k%n].L/2)
    h.door(A[0],A[0].L/2,.46,1.0,'sand',False,True); h.block((0,-.98,0),(.72,.36,.13),'stone',0,1.04); [moon(h,*m(A,k),.70,.14,k==1) for k in(1,-2)]; h.window(*m(A2,1),.24,.24,.40,False,True); h.window(*m(A2,-1),.24,.24,.40,False,True); h.window(*m(A2,4),.24,.24,.40,False)
    [h.window(*m(B,k),.22,.30,.42,False,True) for k in(0,2,-2,5)]; [h.window(*m(C,k),.18,.26,.40,False) for k in(2,-2,4,6)]; h.door(C[0],C[0].L/2,.36,.66,'timber',False)
    # the balcony before the top room
    for k in(-1,0,1):
        a,b,c,d=ring(.86,2.98,k-.5),ring(.86,2.98,k+.5),ring(1.24,2.98,k+.5),ring(1.24,2.98,k-.5); h.quad([a,b,c,d],'plank',1.05,V(0,0,1)); h.quad([V(*q)-V(0,0,.07) for q in(a,b,c,d)],'timber',.5,V(0,0,-1)); h.bar(d-V(0,0,.03),c-V(0,0,.03),.045); h.bar(d+V(0,0,.36),c+V(0,0,.36),.028)
        for i in range(3): p=d.lerp(c,i/3); h.bar(p,p+V(0,0,.36),.018)
        h.bar(ring(.88,2.62,k),ring(1.16,2.94,k),.032)
    for k in(-1.5,1.5): h.bar(ring(.88,3.34,k),ring(1.24,3.34,k),.028); h.bar(ring(1.24,2.98,k),ring(1.24,3.36,k),.032); h.bar(ring(.88,2.95,k),ring(1.24,2.95,k),.04)
    q=random.Random(6); [h.dab(ring(1.27,3.02,q.uniform(-1.4,1.4))+V(0,0,q.uniform(-.10,.10)),V(0,-1,.4),.055,.045,q.choice(['leaf','leaf','bloom','gold']),q.uniform(.85,1.05),V(0,-.6,.6)) for _ in range(46)]
    # a small gable in the hat
    e=swoop(h,-.24,.24,-.86,-.05,4.06,4.52,'y',over=.12,ends=.08,lift=.0,k=1.3,flat=.7,close=(1,0)); w=h.timber_box(-.24,.24,-.86,-.10,3.80,4.06,.5,None,(),.06); moon(h,e[0],.24,.10,.10)
    # the kitchen, only where the land is wide enough
    if not is_slim: K=shell(h,.62,1.42,-.34,.62,.14,.98,'t'); swoop(h,.50,1.42,-.34,.62,.98,1.66,'x',over=.18,ends=.14,lift=.04,close=(0,1)); h.window(K[0],.46,.30,.32,.38,True,True); moon(h,K[1],.48,.46,.15)
    tall(h,*((-.30,.86) if is_slim else (-.92,.30)),0,4.15,.36,2); lantern(h,(-.38,-1.16,2.94),.12,.95); lantern(h,(.38,-1.16,2.94),.12,.95)
    climb(h,[(-.62,-.62,0),(-.56,-.66,.6),(-.66,-.52,1.2),(-.50,-.62,1.8),(-.72,-.66,2.4),(-.78,-.52,2.9)],.05,.045,.10,.22)
    house_kit.pot(h,-.44,-1.02,.11,.18,'roof','bloom'); crystal(h,.60,-.78,.8,3)
    if not is_slim: h.barrel(.95,-.62,.16,.40); shroom(h,1.25,-.60,.9); bush(h,-1.02,-.30,.18,5)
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
# ---------- the healers: a green cross marks them at every level
def cross(h,c,r,n,col='shutter',back='plaster'):
    """a green cross on a round white board that faces n"""
    c=V(*c); n=V(*n).normalized(); u=V(0,0,1).cross(n).normalized(); w=n.cross(u); at=lambda a,b,o:c+(u*a+w*b)*r+n*o
    h.limb([c-n*.03,c+n*.02],[r,r],'timber',16,.95); h.face([at(.90*math.cos(k*math.tau/16),.90*math.sin(k*math.tau/16),.028) for k in range(16)],back,1.08,n)
    for a,b in((.60,.20),(.20,.60)): h.face([at(-a,-b,.036),at(a,-b,.036),at(a,b,.036),at(-a,b,.036)],col,1.05,n)
def cot(h,x,y,turn=0.0,color='shutter'):
    """a low bed: white pillow and a folded blanket"""
    m=Matrix.Rotation(turn,3,'Z'); at=lambda a,b,c:V(x,y,0)+m@V(a,b,c)
    for a in(-.27,.27):
        for b in(-.62,.62): h.bar(at(a,b,0),at(a,b,.34),.03)
    h.block(at(0,0,.26),(.62,1.36,.07),'plank',turn,1.0); h.block(at(0,0,.33),(.58,1.30,.10),'plaster',turn,1.02); h.block(at(0,-.22,.42),(.61,.84,.05),color,turn,1.05); h.solid(tuple(at(0,.48,.47)),(.21,.13,.08),'plaster',lambda d:1.0+.1*d.z,dabs.ICO2,.05)
def bottles(h,x,y,z,n=4,step=.16,colors=('cloth','gold','leaf','bloom','shutter')):
    for i in range(n): q=x+i*step; h.limb([(q,y,z),(q,y,z+.11),(q,y,z+.17),(q,y,z+.21)],[.055,.062,.026,.03],colors[i%len(colors)],8,1.15)
@model('l1_infirmary','a9713f','4e8a6a')
def _(h,s):
    # a round white tent with a green cross, and two beds in the shade beside it
    roundtent(h,-.95,.75,1.35,1.05,2.35,12,False)
    pole(h,-.95,-1.35,1.75,.045); cross(h,(-.95,-1.41,1.50),.30,(0,-1,.05))
    for x in(.75,2.45): pole(h,x,1.75,1.10); pole(h,x,-.55,1.70)
    a,b,c,d=V(.6,-.80,1.80),V(2.6,-.80,1.80),V(2.6,2.0,1.05),V(.6,2.0,1.05); sheet(h,a,b,c,d,'plaster',1.0,.14,7); hem(h,a,b,.15,'shutter',8)
    h.bar((.65,-.55,1.68),(2.55,-.55,1.68),.045); rope(h,(.75,-.55,1.66),(.45,-1.25,0)); rope(h,(2.45,-.55,1.66),(2.75,-1.25,0))
    cot(h,1.15,.30); cot(h,2.05,.30,0,'cloth')
    bench(h,1.1,-1.65,1.1,.44,.52); bottles(h,.75,-1.6,.59,3); h.limb([(1.45,-1.65,.59),(1.45,-1.65,.70)],[.12,.17],'stone',10,1.1)
    fire(h,s,-2.05,-1.55,.26); h.solid((-2.05,-1.55,.50),(.17,.17,.15),'iron',lambda d:.9+.3*d.z)
    for x in(-2.28,-1.82): h.bar((x,-1.55,0),(x,-1.55,.80),.03)
    h.bar((-2.36,-1.55,.78),(-1.74,-1.55,.78),.026); h.bar((-2.05,-1.55,.78),(-2.05,-1.55,.62),.01,'iron')
    logseat(h,-.2,-2.25,.1,1.0); bush(h,-2.35,.1,.22,10); bush(h,2.5,-2.05,.2,8,'gold')
@model('l2_infirmary','5f9a86','4e8a6a')
def _(h,s):
    # a long white-walled ward with a porch for the beds
    W=cabin(h,-2.2,1.0,.1,2.2,.2,1.5,four(h,2.75,1.5),False); h.door(W[0],1.6,.8,1.2,'timber',False); h.window(W[0],.65,.45,.5,.55,True,True); h.window(W[0],2.6,.45,.5,.55,True,True)
    for u in(.6,1.5): h.window(W[1],u,.45,.42,.5,True); h.window(W[3],u,.45,.42,.5,True)
    cross(h,(-.6,-.42,2.02),.34,(0,-1,.12)); h.bar((-.6,-.38,1.60),(-.6,-.38,2.36),.04)
    lean(h,1.0,2.65,-.35,2.15,1.35,1.75)
    cot(h,1.42,.85); cot(h,2.2,.85,0,'cloth')
    # a covered step before the door
    a,b,c,d=V(-1.15,.05,1.55),V(-.05,.05,1.55),V(-.05,-.75,1.25),V(-1.15,-.75,1.25); sheet(h,a,b,c,d,'shutter',1.03,.05); hem(h,d,c,.11,'plaster',6)
    for x in(-1.08,-.12): pole(h,x,-.70,1.25,.04)
    for y in(-2.25,-1.35): h.limb([(-2.3,y,.10),(-.75,y,.10)],[.10,.10],'timber',7,1.0)
    for x in(-2.3,-.75): h.limb([(x,-2.25,.09),(x,-1.35,.09)],[.09,.09],'timber',7,.95)
    h.block((-1.52,-1.8,0),(1.5,.86,.10),'door',0,.8)
    for i in range(4):
        for j in range(2): bush(h,-2.08+i*.38,-2.02+j*.44,.16,8,('bloom','gold','plaster','bloom')[(i+j)%4])
    bench(h,1.1,-1.15,1.2,.44,.52); bottles(h,.68,-1.12,.59,4); h.limb([(1.5,-1.15,.59),(1.5,-1.15,.72)],[.12,.17],'stone',10,1.1)
    for k,l in enumerate((.62,.46)): h.block((2.3,-1.7,k*.09),(.95-k*.12,l,.09),'plank',.1,1.0)
    h.barrel(.35,-1.9,.2,.5); h.chimney(-1.5,1.55,1.8,3.0,.34,'stone'); h.ivy(W[3],1.7,1.3,.35,4)
@model('l2_potion_shop','8a5a78','a46b48')
def _(h,s):
    # a steep little shop: a striped counter, shelves of bottles and one giant flask over the door
    W=cabin(h,-1.9,.9,-.1,2.0,.2,1.5,long(h,gab(1.5,low(3.05,2.62)),'x','shingle',over=.30),False); h.door(W[0],2.2,.72,1.2,'timber',False); h.window(W[1],1.05,.45,.45,.5,True); h.window(W[3],1.05,.45,.45,.5,True)
    a,b,c,d=V(-1.85,-.12,1.62),V(-.15,-.12,1.62),V(-.15,-1.15,1.22),V(-1.85,-1.15,1.22); sheet(h,a,b,c,d,'shutter',1.03,.06); hem(h,d,c,.14,'plaster',10)
    for x in(-1.78,-.22): pole(h,x,-1.08,1.22,.045)
    bench(h,-1.0,-.80,1.6,.5,.62); bottles(h,-1.62,-.72,.69,5,.17); h.solid((-.55,-.80,.82),(.15,.15,.14),'bloom',lambda d:1.0+.25*d.z); h.limb([(-.55,-.80,.93),(-.55,-.80,1.05)],[.05,.06],'plaster',8,1.1)
    for k,z in enumerate((.50,.92)): h.block((-1.0,-.16,z),(1.4,.16,.05),'timber',0,1.0); bottles(h,-1.55,-.18,z+.05,7,.18,('gold','leaf','cloth','bloom','shutter') if k else ('cloth','bloom','gold','leaf','shutter'))
    # the big flask hangs from a beam
    h.bar((.30,-.05,2.02),(.30,-.95,2.10),.045); h.bar((.30,-.80,2.08),(.30,-.80,1.94),.012,'iron')
    h.solid((.30,-.80,1.56),(.25,.25,.24),'cloth',lambda d:1.0+.28*d.z,dabs.ICO2,.02); h.limb([(.30,-.80,1.76),(.30,-.80,1.88)],[.09,.075],'plaster',9,1.1); h.limb([(.30,-.80,1.87),(.30,-.80,1.95)],[.08,.09],'plank',9,1.0)
    # drying herbs and crates of empty bottles under a lean-to
    lean(h,.95,2.5,.1,1.9,1.3,1.65)
    for i in range(5): x=1.15+i*.28; h.bar((x,.22,1.28),(x,.22,1.14),.01,'sand'); h.solid((x,.22,.98),(.075,.07,.17),('leaf','bloom','leaf','gold','leaf')[i],lambda d:.8+.25*d.z,dabs.ICO1,.25)
    s['crate'](h,1.4,1.2,0,.55,.1); s['crate'](h,2.05,1.3,0,.5,.25); bottles(h,1.25,1.2,.56,3,.15); h.barrel(2.2,.6,.2,.5)
    logseat(h,.9,-1.7,.15,1.1); bush(h,-2.3,-.6,.24,12); bush(h,-2.35,.2,.2,8,'gold'); bush(h,1.9,-1.1,.24,12); h.chimney(-1.35,1.45,1.9,3.35,.34,'stone')
# where the smoke of an open fire starts, as the game counts it: x, up, towards the front
FIRES={'l1_infirmary':[(-2.05,.8,1.55)],'l1_town_hall':[(-1.0,.6,2.0)],'l1_tavern':[(-.35,1.0,.75)],'l1_kitchen':[(-.55,1.0,.65)],'l2_tavern':[(-1.0,.6,1.95)]}


# the first wooden workplaces, kept for other villages as old_*, then the ones of the player's village
FORMER={n:M[n] for n in M if n.startswith('l2_') and not n.startswith(('l2_home_','l2_st_','l2_fan_'))}
exec(compile(open(os.path.join(HERE,'works.py'),encoding='utf8').read(),'works.py','exec'))
def build(name):
    global OLD
    OLD=name.startswith(('old_','l2_home_')); make,_,_=FORMER['l2_'+name[4:]] if name.startswith('old_') else M[name]; dabs.R=house_kit.R=random.Random(19);  # dabs.start would empty the scene
    space={k:v for k,v in vars(house_kit).items() if not k.startswith('__')}
    h=house_kit.House(name); h.soft=True; h.shrub=lambda *a:bush(h,*a); space['h']=h; exec(compile(SHARED,'shared.py','exec'),space); make(h,space); h.done(); return bpy.data.objects[name]
def mark(title,at=(0,0,0)):
    node=bpy.data.objects.new(title,None); node.location=at; bpy.context.scene.collection.objects.link(node)
def write(names,out=None):
    """all the named models into one file; without a file it only tells their size"""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name in names:
        points=[v.co for v in build(name).data.vertices]; plain='l2_'+name[4:] if name.startswith('old_') else name; roof,cloth=(FORMER if name.startswith('old_') else M)[plain][1:]
        print('%-18s กว้าง %.2f ถึง %.2f  หน้าไปหลัง %.2f ถึง %.2f  สูง %.2f  %d จุด'%(name,*[f(p[k] for p in points) for k in(0,1) for f in(min,max)],max(p[2] for p in points),len(points)))
        if not name.startswith('camp_'): mark('paint_%s_%s_%s'%(name.removeprefix('l'),roof,cloth))
        for i,(x,up,z) in enumerate(FIRES.get(plain,[])+house_kit.TOPS.get(name,[])): mark('smoke_%s_%d'%(name.removeprefix('l'),i),(x,-z,up))
        for i,(x,up,z) in enumerate(FIRES.get(plain,[])): mark('fire_%s_%d'%(name.removeprefix('l'),i),(x,-z,.08))
    if out: bpy.ops.export_scene.gltf(filepath=os.path.abspath(out),export_materials='NONE')
CHOSEN=['l2_st_s_gable','l2_st_w_long','l2_st_m_cross','l2_st_b_long','l2_st_b_up']   # s_gable is w_long for a small piece of land
if __name__=='__main__':
    if len(sys.argv)>1: write(sys.argv[1:])
    else: write([n for n in M if not n.startswith('l2_home_') and (not n.startswith('l2_st_') or n in CHOSEN)],OUT); write([n for n in M if n.startswith('l2_home_')]+['old_'+n[3:] for n in FORMER],OUT_THEMES)
