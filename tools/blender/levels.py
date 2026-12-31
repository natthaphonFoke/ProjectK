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
STREET={'l2_woodcutter':'b87a45','l2_quarry':'6a7a94','l2_hunter':'965a3c','l2_fishery':'4f8494','l2_farm':'c47c42','l2_herbalist':'7c9560','l2_bakery':'cf9650','l2_pasture':'b58a55','l2_orchard':'a85544','l2_carver':'6f8c72','l2_tailor':'a5606e','l2_potion_shop':'8a5a78'}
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
def cover(h,point,L,run,kind):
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
def roof(h,x0,x1,y0,y1,z,pts,axis='x',kind='shingle',over=.26,ends=.22,sag=.05,close=(1,1)):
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
        for i in range(n): a,b=i/n,(i+1)/n-.012/wide; h.quad([pos(l,a,z),pos(l,b,z),pos(l,b,max(z+.01,prof(b))),pos(l,a,max(z+.01,prof(a)))],'plank',dabs.R.choice([.74,.84,.93]),q)
        h.bar(pos(l,0,z)+q*.02,pos(l,1,z)+q*.02,.05)
        if axis=='y': w=house_kit.Side((x0,y0),(1,0),x1-x0,z) if u==0 else house_kit.Side((x1,y1),(-1,0),x1-x0,z)
        else: w=house_kit.Side((x0,y1),(0,-1),y1-y0,z) if u==0 else house_kit.Side((x1,y0),(0,1),y1-y0,z)
        h.gables.append(w)
    for c,t,m in((0,pts[0][1],-1),(1,pts[-1][1],1)):
        if t>z+.02: h.quad([pos(A,c,z),pos(B,c,z),pos(B,c,t),pos(A,c,t)],'plank',.88,(pos(0,1,0)-pos(0,0,0)).normalized()*m)
gab=lambda z,top,at=.5:[(0,z),(at,top),(1,z)]
barn=lambda z,top,k=.17:[(0,z),(k,z+(top-z)*.60),(.5,top),(1-k,z+(top-z)*.60),(1,z)]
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
# ---------- homes of the player's village: one family of painted shingles, low roofs, many shapes. The yard around them comes from HomeBuilder
# names: l2_st_<lot>_<shape>  s 1x1  w 2x1  n 1x2  m 2x2  b 3x2, 'up' has a second floor (HomeGrowth)
def eye(h,x0,x1,y0,y1,z,top,wide=.30,over=.12):
    """a small gable that looks out of a roof"""
    roof(h,x0,x1,y0,y1,z,gab(z,top),'y',over=over,ends=.10,sag=0,close=(1,0)); h.window(h.gables[-1],(x1-x0)/2,.07,wide,min(.34,(top-z)*.55),False)
def porch(h,x0,x1,y0,y1,z,back):
    """a board roof on posts with a wooden floor under it"""
    lean(h,x0,x1,y0,y1,z,back); h.block(((x0+x1)/2,(y0+y1)/2,0),(x1-x0-.05,y1-y0,.14),'plank',0,.95)
def step(h,x,y,w=.7): h.block((x,y,0),(w,.28,.12),'plank',0,1.0)
def upper(h,x0,x1,y0,y1,z,wall,out=.08):
    """a second floor that stands out a little; returns its walls"""
    for x in(x0+.05,(x0+x1)/2,x1-.05): h.bar((x,y0+.02,z-.22),(x,y0-out,z+.02),.04)
    return h.plank_box(x0-out,x1+out,y0-out,y1+out*.4,z,wall) or h.sides(x0-out,x1+out,y0-out,y1+out*.4,z)
@model('l2_st_s_gable','a96450','c8923e')
def _(h,s):
    W=cabin(h,-.70,.70,-.50,.74,.16,1.16,long(h,gab(1.16,1.78),'y',over=.20,ends=.18)); h.door(W[0],.42,.52,.92,'timber',False); h.window(W[0],1.02,.36,.32,.40,True,True); h.window(W[1],.65,.36,.34,.38,True); h.window(W[3],.65,.36,.34,.38,True); h.window(h.gables[0],.70,.10,.24,.24,False); h.chimney(.36,.40,1.2,2.05,.28,'stone'); step(h,-.28,-.70,.6)
@model('l2_st_s_hip','a96450','4f7f92')
def _(h,s):
    W=cabin(h,-.70,.70,-.52,.72,.16,1.20,four(h,1.95,0,over=.20),False); h.door(W[0],.96,.52,.94,'timber',False); h.window(W[0],.40,.36,.34,.42,True,True); h.window(W[1],.65,.36,.34,.40,True); h.window(W[3],.65,.36,.34,.40,True); h.chimney(-.42,.38,1.2,2.10,.28,'stone'); step(h,.26,-.70,.6)
@model('l2_st_s_long','a96450','5b7b66')
def _(h,s):
    W=cabin(h,-.72,.68,-.50,.74,.16,1.20,long(h,[(0,1.30),(.34,1.88),(1,1.08)],'x',over=.18,ends=.16),False); h.door(W[0],.42,.52,.94,'timber',False); h.window(W[0],1.00,.36,.34,.42,True,True); h.window(W[1],.62,.36,.34,.38,True); eye(h,.02,.56,-.52,.0,1.34,1.72,.22); h.chimney(-.42,.10,1.4,2.15,.28,'stone'); step(h,-.30,-.70,.6)
@model('l2_st_s_up','a96450','c8923e')
def _(h,s):
    W=cabin(h,-.66,.62,-.44,.72,.16,1.24,None); T=upper(h,-.66,.62,-.44,.72,1.24,2.16); hip(h,-.74,.70,-.52,.75,2.16,2.80,.30,over=.18); h.door(W[0],.42,.50,.94,'timber',False); h.window(W[0],.94,.36,.30,.42,True); h.window(W[1],.6,.36,.32,.40,True)
    for u in(.40,1.04): h.window(T[0],u,.26,.30,.40,True,u<.5)
    h.window(T[1],.62,.26,.32,.40,True); h.window(T[3],.62,.26,.32,.40,True); h.chimney(.34,.42,2.2,3.0,.28,'stone'); step(h,-.24,-.62,.6)
@model('l2_st_w_long','a96450','5b7b66')
def _(h,s):
    W=cabin(h,-1.60,1.50,-.48,.74,.18,1.22,long(h,gab(1.22,1.84),'x',over=.20,ends=.18)); h.door(W[0],1.55,.56,.96,'timber',False); [h.window(W[0],u,.36,.38,.42,True,True) for u in(.60,2.50)]; h.window(W[1],.6,.36,.36,.40,True); h.window(W[3],.6,.36,.36,.40,True); eye(h,-.45,.35,-.60,.10,1.28,1.74); h.chimney(1.0,.38,1.3,2.10,.30,'stone'); step(h,-.05,-.68)
@model('l2_st_w_hip','a96450','c8923e')
def _(h,s):
    W=cabin(h,-1.65,.70,-.50,.74,.18,1.24,four(h,1.94,1.20,over=.20),False); h.door(W[0],.62,.56,.98,'timber',False); h.window(W[0],1.62,.38,.56,.44,True,True); h.window(W[3],.6,.38,.36,.40,True); h.chimney(-.75,.30,1.4,2.22,.30,'stone'); step(h,-1.03,-.68)
    lean(h,.78,1.80,-.44,.70,1.12,1.38); h.logs(1.30,.45,0,.8,3,.09,'x'); bench(h,1.28,-.14,.8,.36,.44)
@model('l2_st_w_up','a96450','4f7f92')
def _(h,s):
    W=cabin(h,-1.62,1.52,-.44,.72,.18,1.24,None,False); roof(h,-.10,1.52,-.44,.72,1.24,gab(1.24,1.82),'x',over=.20,ends=.16); T=upper(h,-1.58,-.08,-.44,.72,1.24,2.18); roof(h,-1.66,.0,-.52,.75,2.18,gab(2.18,2.80),'y',over=.20,ends=.16); h.window(h.gables[-2],.83,.10,.28,.30,False)
    h.door(W[0],.62,.54,.96,'timber',False); [h.window(W[0],u,.38,.40,.42,True,True) for u in(1.30,2.45)]; [h.window(T[0],u,.28,.34,.42,True) for u in(.48,1.20)]; h.window(T[3],.62,.28,.36,.42,True); h.window(W[1],.6,.38,.36,.40,True); h.chimney(.95,.34,1.4,2.15,.30,'stone'); step(h,-1.0,-.62)
@model('l2_st_n_gable','a96450','4f7f92')
def _(h,s):
    W=cabin(h,-.70,.70,-1.30,.45,.18,1.24,long(h,gab(1.24,1.90),'y',over=.20,ends=.18)); h.door(W[0],.96,.54,.96,'timber',False); h.window(W[0],.40,.38,.32,.42,True,True); h.window(h.gables[0],.70,.10,.26,.28,False); [h.window(W[k],u,.38,.36,.42,True) for k in(1,3) for u in(.5,1.25)]; h.chimney(-.34,-.10,1.4,2.18,.30,'stone'); step(h,.26,-1.48)
    B=cabin(h,-.62,.62,.52,1.50,.14,1.02,None,False); roof(h,-.62,.62,.46,1.50,1.02,[(0,1.52),(1,1.04)],'x','board',over=.16,ends=.12,sag=0); h.window(B[2],.62,.34,.34,.36,True)
@model('l2_st_n_barn','a96450','c8923e')
def _(h,s):
    W=cabin(h,-.72,.72,-1.25,1.05,.18,1.24,long(h,barn(1.24,2.06,.18),'y',over=.12,ends=.20),False); h.door(W[0],.44,.54,.98,'timber',False); h.window(W[0],1.04,.38,.32,.44,True,True); h.window(h.gables[0],.72,.16,.36,.34,True); [h.window(W[k],u,.38,.36,.42,True) for k in(1,3) for u in(.55,1.65)]; h.chimney(.38,.50,1.5,2.35,.30,'stone'); step(h,-.28,-1.43); h.logs(.0,1.40,0,1.1,2,.10,'x')
@model('l2_st_n_up','a96450','5b7b66')
def _(h,s):
    W=cabin(h,-.66,.66,-1.25,.35,.18,1.24,None); T=upper(h,-.66,.66,-1.25,.35,1.24,2.18); roof(h,-.74,.74,-1.33,.38,2.18,gab(2.18,2.84),'y',over=.20,ends=.18); h.window(h.gables[0],.74,.12,.28,.30,False); h.door(W[0],.90,.52,.96,'timber',False); h.window(W[0],.38,.38,.30,.42,True); [h.window(T[0],u,.28,.32,.42,True,u<.6) for u in(.42,1.06)]; [h.window(T[k],.82,.28,.36,.42,True) for k in(1,3)]; [h.window(W[k],.8,.38,.36,.40,True) for k in(1,3)]
    B=cabin(h,-.66,.66,.42,1.50,.16,1.10,long(h,gab(1.10,1.62),'y',over=.18,ends=.14),False); h.window(B[1],.55,.34,.34,.38,True); h.chimney(-.30,1.00,1.2,1.95,.28,'stone'); step(h,.24,-1.43)
@model('l2_st_m_ell','a96450','c8923e')
def _(h,s):
    A=cabin(h,-1.55,1.45,.02,1.42,.20,1.26,long(h,gab(1.26,1.98),'x',over=.24,ends=.20)); C=cabin(h,-1.50,-.18,-1.18,.10,.20,1.26,long(h,gab(1.26,1.86),'y',over=.20,ends=.18),False); h.window(C[0],.66,.38,.50,.46,True,True); h.window(h.gables[2],.66,.10,.26,.26,False); h.window(C[3],.62,.38,.38,.42,True); h.door(A[0],1.80,.58,.98,'timber',False); h.window(A[0],2.52,.38,.36,.44,True,True); h.window(A[1],.70,.38,.38,.42,True); h.window(A[3],.70,.38,.38,.42,True)
    porch(h,-.10,1.40,-.72,-.02,1.02,1.26); h.chimney(.85,.72,1.6,2.40,.34,'stone')
@model('l2_st_m_hip','a96450','5b7b66')
def _(h,s):
    W=cabin(h,-1.42,1.32,-.62,1.28,.20,1.30,four(h,2.12,1.10,over=.28),False); h.door(W[0],1.38,.62,1.00,'timber',False); [h.window(W[0],u,.40,.44,.46,True,True) for u in(.55,2.22)]; [h.window(W[k],.95,.40,.42,.44,True) for k in(1,3)]; eye(h,-.42,.38,-.72,.10,1.44,1.90); h.chimney(.72,.58,1.6,2.45,.34,'stone'); step(h,-.05,-.84,.8)
@model('l2_st_m_clip','a96450','4f7f92')
def _(h,s):
    # the ends of a long ridge cut off, and a porch along the front
    W=cabin(h,-1.55,1.40,-.30,1.36,.20,1.28,four(h,2.04,2.05,over=.24)); h.door(W[0],.85,.60,1.00,'timber',False); [h.window(W[0],u,.40,.42,.44,True,True) for u in(1.70,2.46)]; [h.window(W[k],.84,.40,.40,.42,True) for k in(1,3)]; porch(h,-1.30,.35,-1.02,-.34,1.04,1.24); h.chimney(-.85,.80,1.5,2.36,.34,'stone'); h.barrel(.72,-.62,.18,.44)
@model('l2_st_m_barn','a96450','c8923e')
def _(h,s):
    W=cabin(h,-1.12,1.02,-.80,1.20,.20,1.28,None,False); roof(h,-1.12,1.02,-.80,1.20,1.28,barn(1.28,2.32,.17),'y',over=.16,ends=.22); h.door(W[0],.55,.62,1.02,'timber',False); h.window(W[0],1.48,.40,.54,.46,True,True); [h.window(h.gables[0],u,.12,.34,.38,True) for u in(.70,1.44)]; [h.window(W[k],u,.40,.38,.42,True) for k in(1,3) for u in(.55,1.45)]; h.chimney(.58,.55,1.8,2.62,.34,'stone'); step(h,-.57,-.98)
    lean(h,1.10,1.75,-.30,1.05,1.02,1.32); h.logs(1.44,.42,0,1.0,3,.09,'y')
@model('l2_st_m_slide','a96450','4f7f92')
def _(h,s):
    # high at the front, one long slope down to the back
    W=cabin(h,-1.35,1.20,-.62,1.32,.20,1.16,long(h,[(0,1.42),(.32,2.12),(1,1.14)],'x',over=.22,ends=.20),False); h.door(W[0],1.85,.60,1.00,'timber',False); h.window(W[0],.75,.40,.62,.48,True,True); [h.window(W[k],.85,.40,.40,.42,True) for k in(1,3)]; eye(h,-1.02,-.24,-.66,-.02,1.50,1.98); h.chimney(.70,.05,1.7,2.52,.34,'stone'); step(h,.50,-.82); sheet(h,V(.10,-.64,1.42),V(.92,-.64,1.42),V(.92,-1.10,1.20),V(.10,-1.10,1.20),'shutter',1.03,.04); [h.bar((x,-1.08,1.20),(x,-.64,1.02),.028) for x in(.16,.86)]
@model('l2_st_m_cross','a96450','5b7b66')
def _(h,s):
    A=cabin(h,-1.55,1.45,-.10,1.28,.20,1.24,long(h,gab(1.24,1.94),'x',over=.22,ends=.20)); C=cabin(h,-.66,.60,-.98,.10,.20,1.30,long(h,gab(1.30,1.98),'y',over=.20,ends=.18),False); h.door(C[0],.63,.60,1.02,'timber',False); h.window(h.gables[2],.63,.14,.28,.30,False); [h.window(A[0],u,.38,.38,.44,True,True) for u in(.45,2.56)]; [h.window(C[k],.5,.40,.34,.42,True) for k in(1,3)]; [h.window(A[k],.70,.38,.38,.42,True) for k in(1,3)]; h.chimney(-.95,.75,1.5,2.34,.34,'stone'); step(h,-.03,-1.16)
@model('l2_st_m_wing','a96450','c8923e')
def _(h,s):
    # a low wing and a higher one, roofs that cross
    A=cabin(h,-1.60,.35,.05,1.35,.20,1.18,long(h,gab(1.18,1.74),'x',over=.20,sag=.02)); C=cabin(h,.20,1.48,-.95,1.25,.20,1.56,long(h,gab(1.56,2.22),'y',over=.20,ends=.18),False); h.door(A[0],1.25,.56,.92,'timber',False); h.window(A[0],.50,.36,.42,.42,True,True); h.window(C[0],.64,.48,.46,.50,True,True); h.window(h.gables[2],.64,.10,.26,.28,False); [h.window(C[1],u,.48,.40,.46,True) for u in(.6,1.55)]; h.chimney(-.95,.75,1.3,2.10,.32,'stone'); step(h,-.35,-.12)
@model('l2_st_m_up','a96450','4f7f92')
def _(h,s):
    W=cabin(h,-1.10,1.00,-.72,1.15,.20,1.30,None); T=upper(h,-1.10,1.00,-.72,1.15,1.30,2.26); roof(h,-1.20,1.10,-.82,1.18,2.26,gab(2.26,3.02),'y',over=.24,ends=.22); h.door(W[0],.55,.62,1.02,'timber',False); h.window(W[0],1.48,.40,.50,.46,True,True); [h.window(T[0],u,.28,.38,.46,True,u<1) for u in(.55,1.15,1.75)]; h.window(h.gables[0],1.15,.14,.34,.36,True); [h.window(T[k],u,.28,.38,.44,True) for k in(1,3) for u in(.55,1.45)]; [h.window(W[k],.95,.40,.40,.42,True) for k in(1,3)]; h.chimney(.55,.60,2.5,3.30,.34,'stone'); step(h,-.55,-.92)
    lean(h,1.12,1.78,-.20,1.05,1.02,1.32); h.logs(1.45,.45,0,1.0,3,.09,'y')
@model('l2_st_m_uphip','a96450','c8923e')
def _(h,s):
    W=cabin(h,-1.30,.70,-.55,1.20,.20,1.30,None,False); T=upper(h,-1.30,.70,-.55,1.20,1.30,2.24); hip(h,-1.38,.78,-.63,1.23,2.24,2.98,.55,over=.24); h.door(W[0],1.40,.60,1.02,'timber',False); h.window(W[0],.58,.40,.50,.46,True,True); [h.window(T[0],u,.28,.40,.46,True,True) for u in(.60,1.56)]; [h.window(T[k],.92,.28,.40,.44,True) for k in(1,3)]; h.window(W[3],.85,.40,.40,.42,True); h.chimney(-.75,.62,2.4,3.22,.34,'stone'); step(h,.10,-.75)
    B=cabin(h,.78,1.62,.05,1.15,.16,1.06,None,False); roof(h,.74,1.62,.05,1.15,1.06,[(0,1.56),(1,1.08)],'y',over=.14,ends=.14,sag=0); h.window(B[0],.42,.34,.34,.38,True)
@model('l2_st_b_long','a96450','4f7f92')
def _(h,s):
    # a long house, a gable at each end
    A=cabin(h,-2.35,2.25,-.20,1.32,.20,1.28,long(h,gab(1.28,2.04),'x',over=.24,ends=.14)); G=[]
    for x in(-2.42,.98): C=cabin(h,x,x+1.36,-.92,.30,.20,1.34,long(h,gab(1.34,2.02),'y',over=.18,ends=.18),False); G.append(C); h.window(C[0],.68,.42,.54,.48,True,True); h.window(h.gables[-2],.68,.12,.28,.28,False)
    h.window(G[0][3],.6,.40,.38,.42,True); h.window(G[1][1],.6,.40,.38,.42,True); h.door(A[0],2.32,.68,1.04,'timber',False); [h.window(A[0],u,.40,.36,.44,True,True) for u in(1.60,3.02)]; h.chimney(-.85,.80,1.6,2.46,.36,'stone'); h.chimney(1.62,.80,1.6,2.40,.32,'stone'); step(h,-.03,-.42,.9)
@model('l2_st_b_wing','a96450','c8923e')
def _(h,s):
    A=cabin(h,-1.10,2.35,-.45,1.38,.20,1.32,four(h,2.18,1.75,over=.26),False); C=cabin(h,-2.45,-1.02,-1.10,1.20,.20,1.28,long(h,barn(1.28,2.20,.18),'y',over=.12,ends=.20)); h.door(A[0],.85,.66,1.04,'timber',False); [h.window(A[0],u,.40,.46,.48,True,True) for u in(1.78,2.72)]; h.window(C[0],.70,.40,.52,.46,True,True); h.window(h.gables[0],.70,.16,.34,.34,True); [h.window(C[3],u,.40,.38,.42,True) for u in(.6,1.65)]; h.window(A[1],.9,.40,.42,.44,True); eye(h,.55,1.40,-.56,.20,1.46,1.96); h.chimney(1.65,.60,1.7,2.54,.36,'stone'); step(h,-.25,-.66,.8); h.barrel(2.55,-.72,.19,.46)
@model('l2_st_b_up','a96450','5b7b66')
def _(h,s):
    # two floors in the middle, a low part on each side
    W=cabin(h,-1.10,1.10,-.72,1.28,.20,1.32,None); T=upper(h,-1.10,1.10,-.72,1.28,1.32,2.30); roof(h,-1.18,1.18,-.80,1.31,2.30,gab(2.30,3.06),'y',over=.24,ends=.22); h.window(h.gables[0],1.18,.14,.36,.38,True); h.door(W[0],1.10,.70,1.06,'timber',False); [h.window(W[0],u,.42,.36,.46,True,True) for u in(.42,1.78)]; [h.window(T[0],u,.30,.42,.46,True,True) for u in(.62,1.74)]
    for m in(-1,1): x0,x1=(-2.45,-1.14) if m<0 else (1.14,2.40); B=cabin(h,x0,x1,-.30,1.22,.18,1.18,long(h,gab(1.18,1.82),'x',over=.20,ends=.14),False); h.window(B[0],.62,.38,.44,.44,True,True); h.window(B[3 if m<0 else 1],.75,.38,.38,.42,True)
    h.chimney(-.60,.62,2.5,3.36,.36,'stone'); h.chimney(1.85,.70,1.4,2.20,.30,'stone'); step(h,0,-.92,.9)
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


def build(name):
    global OLD
    OLD=name.startswith(('old_','l2_home_')); make,_,_=M['l2_'+name[4:] if name.startswith('old_') else name]; dabs.R=house_kit.R=random.Random(19);  # dabs.start would empty the scene
    space={k:v for k,v in vars(house_kit).items() if not k.startswith('__')}
    h=house_kit.House(name); h.soft=True; h.shrub=lambda *a:bush(h,*a); space['h']=h; exec(compile(SHARED,'shared.py','exec'),space); make(h,space); h.done(); return bpy.data.objects[name]
def mark(title,at=(0,0,0)):
    node=bpy.data.objects.new(title,None); node.location=at; bpy.context.scene.collection.objects.link(node)
def write(names,out=None):
    """all the named models into one file; without a file it only tells their size"""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name in names:
        points=[v.co for v in build(name).data.vertices]; plain='l2_'+name[4:] if name.startswith('old_') else name; roof,cloth=M[plain][1:]; roof=STREET.get(name,roof)
        print('%-18s กว้าง %.2f ถึง %.2f  หน้าไปหลัง %.2f ถึง %.2f  สูง %.2f  %d จุด'%(name,*[f(p[k] for p in points) for k in(0,1) for f in(min,max)],max(p[2] for p in points),len(points)))
        if not name.startswith('camp_'): mark('paint_%s_%s_%s'%(name.removeprefix('l'),roof,cloth))
        for i,(x,up,z) in enumerate(FIRES.get(plain,[])+house_kit.TOPS.get(name,[])): mark('smoke_%s_%d'%(name.removeprefix('l'),i),(x,-z,up))
        for i,(x,up,z) in enumerate(FIRES.get(plain,[])): mark('fire_%s_%d'%(name.removeprefix('l'),i),(x,-z,.08))
    if out: bpy.ops.export_scene.gltf(filepath=os.path.abspath(out),export_materials='NONE')
if __name__=='__main__':
    if len(sys.argv)>1: write(sys.argv[1:])
    else: write([n for n in M if not n.startswith('l2_home_')],OUT); write([n for n in M if n.startswith('l2_home_')]+['old_'+n[3:] for n in STREET],OUT_THEMES)
