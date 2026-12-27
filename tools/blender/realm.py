"""The table with the map of the world: land, sea, mountains, roads, the four towns and the four lairs. No textures.
usage (repo root): python tools/blender/realm.py
Writes assets/models/realm.glb. The places come from view3d/realm.gd. x is the same, z of the game is -y here."""
import bpy, math, os, sys, re
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import dabs; from dabs import *
R=dabs.start(21)
Shape.colors=['grass','meadow','teal','sand','sea','rock','snow','road','roof','plaster','timber','dark','gold','red','leaf','shallow']
SRC=open('view3d/realm.gd').read(); nums=lambda name:[(float(a),-float(b)) for a,b in re.findall(r'Vector2\((-?[\d.]+), (-?[\d.]+)\)',SRC[SRC.index('const '+name):].split('\n\n')[0].split('## ')[0])]
HOME=nums('HOME')[0]; SITES=nums('SITES'); BENDS=nums('BENDS'); assert len(SITES)==len(BENDS)==8
W,H=15.6,9.8
Z=Vector((0,0,1)); V=lambda x,y,z=0:Vector((x,y,z))
def road_at(i,t): a=Vector(HOME).lerp(Vector(BENDS[i]),t); return a.lerp(Vector(BENDS[i]).lerp(Vector(SITES[i]),t),t)
ROADS=[[road_at(i,k/40) for k in range(41)] for i in range(8)]
smooth=lambda a,b,x:(lambda t:t*t*(3-2*t))(max(0,min(1,(x-a)/(b-a))))
RIVER=[Vector(p) for p in((-6.2,6.6),(-5.6,4.6),(-7.4,3.0),(-7.0,1.6),(-8.8,.2),(-9.2,-1.6),(-11.6,-2.6))]
def river(x,y):
    p=Vector((x,y)); best=9
    for a,b in zip(RIVER,RIVER[1:]): d=b-a; t=max(0,min(1,(p-a).dot(d)/d.length_squared)); best=min(best,(p-a-d*t).length)
    return best
def land(x,y):
    """above 0 is land; the sea lies in the south-west"""
    n=noise.noise(Vector((x*.35,y*.35,3)))*1.3+noise.noise(Vector((x*.9,y*.9,7)))*.35
    return min(9,(x+12.6)*.9+max(0,(y+3.6))*.55+n*.9,(x+15.5)*.8+n)
def height(x,y):
    l=land(x,y)
    if l<0: return max(-.5,l*.35)
    z=.10+.16*smooth(0,1.5,l)+.13*noise.noise(Vector((x*.45,y*.45,1)))
    for cx,cy,r,h in((6.6,-5.6,2.3,.75),(9.6,-6.8,1.8,.4),(-10.4,6.2,2.8,.55),(11.4,6.4,3.2,.55),(-4.6,4.8,1.8,.25),(4.2,5.6,1.7,.3),(13.4,2.6,1.8,.35)): z+=h*smooth(r,0,math.hypot(x-cx,y-cy))
    k=smooth(.50,.12,river(x,y)); return z*(1-k)-.16*k
near_road=lambda x,y:min((Vector((x,y))-p).length for r in ROADS for p in r[::2])
near_site=lambda x,y:min(math.hypot(x-a,y-b) for a,b in SITES+[HOME])
class Map(Shape):
    soft=True
    def dab(s,*a,**k): s.soft=False; Shape.dab(s,*a,**k); s.soft=True   # strokes are small and many
    def quad(s,p,color,light=1,norm=None,moves=0.0,rnd=0.0): s.face(p,color,light,norm or(Vector(p[1])-Vector(p[0])).cross(Vector(p[2])-Vector(p[0])),rnd,moves)
    def block(s,c,size,color,turn=0,light=1):
        x,y,h=size[0]/2,size[1]/2,size[2]; m=Matrix.Rotation(turn,3,'Z'); c=Vector(c); p=lambda i,j,k:c+m@Vector((i*x,j*y,k*h))
        for n,q,l in(((0,-1,0),[(-1,-1,0),(1,-1,0),(1,-1,1),(-1,-1,1)],.92),((1,0,0),[(1,-1,0),(1,1,0),(1,1,1),(1,-1,1)],.80),((0,1,0),[(1,1,0),(-1,1,0),(-1,1,1),(1,1,1)],.7),((-1,0,0),[(-1,1,0),(-1,-1,0),(-1,-1,1),(-1,1,1)],.84),((0,0,1),[(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)],1)):
            s.quad([p(*a) for a in q],color,l*light,m@Vector(n))
    def house(s,x,y,size=1,turn=0,roof='roof',wall='plaster',base=None):
        z=height(x,y) if base is None else base; m=Matrix.Rotation(turn,3,'Z'); o=V(x,y,z-.03); p=lambda a,b,c:o+m@Vector((a,b,c))*size; w,d,h,t=.24,.30,.26,.27
        s.block(o,(w*2*size,d*2*size,(h+.03)*size),wall,turn)
        for e in(-1,1): s.quad([p(-w,e*d,h),p(w,e*d,h),p(0,e*d,h+t)],wall,.95 if e<0 else .7,m@V(0,e,0))
        for e in(-1,1):
            for i in range(3):
                f,g=i/3,(i+1)/3; q=lambda k,yy:p(e*(w+.07)*(1-k),yy,h-.06+(t+.09)*k+.012*(2-i)); s.quad([q(f,-d-.07),q(f,d+.07),q(g+.04,d+.07),q(g+.04,-d-.07)],roof,(.92 if e<0 else .72)+.09*i,m@V(e*.7,0,.8))
        s.quad([p(-.055,-d-.012,0),p(.055,-d-.012,0),p(.055,-d-.012,.16),p(-.055,-d-.012,.16)],'timber',.6,m@V(0,-1,0)); s.quad([p(-.04,-d-.012,.27),p(.04,-d-.012,.27),p(.04,-d-.012,.36),p(-.04,-d-.012,.36)],'dark',.9,m@V(0,-1,0))
        for e in(-1,1):
            for b in(-.12,.12): s.quad([p(e*(w+.01),b-.045,.09),p(e*(w+.01),b+.045,.09),p(e*(w+.01),b+.045,.19),p(e*(w+.01),b-.045,.19)],'dark',.9,m@V(e,0,0))
        s.block(p(.12,.14,h+.05),(.08*size,.08*size,.28*size),'rock',turn)
    def tree(s,x,y,size=1,color='leaf',tall=False,base=None):
        z=height(x,y) if base is None else base; s.soft=False; s.limb([(x,y,z-.03),(x,y,z+.25*size)],[.045*size,.03*size],'timber',5,.6)
        for i in range(3 if tall else 1):
            r=(.24-.055*i)*size if tall else .27*size; c=V(x,y,z+(.30+.24*i if tall else .42)*size); s.solid(c,(r*.86,r*.86,r*(1.1 if tall else .9)),color,lambda d:.42+.4*d.z,ICO1,.25)
            for k in range(9): q=1-1.7*(k+.5)/9; a=k*2.4+R.random(); f=math.sqrt(max(0,1-q*q)); d=V(f*math.cos(a),f*math.sin(a),q); s.dab(c+V(d.x,d.y,d.z*(1.2 if tall else 1))*r,d+V(R.gauss(0,.3),R.gauss(0,.3),.2),r*.54,r*.42,color,max(.2,min(1.08,.72+.34*d.z+.12*(d.x*-.5-d.y*.5)+R.gauss(0,.07))),d+V(0,0,.4),None,6,.5); s.soft=False
        s.soft=True
    def peak(s,x,y,r,h,snow=.55,turn=0,base=None,mouth=None):
        """a mountain with worn ridges and gullies, snow that runs down the gullies. mouth (x, y, half width): the foot is cut back there to make room for a cave"""
        z=(height(x,y) if base is None else base)-.1; n=max(26,int(56*min(1.1,r))); rows=max(10,int(20*min(1.1,r))); o=turn*3+x
        ridge=lambda a,b,f,k:1-2.2*abs(noise.noise(V(a*f/r**.6,b*f/r**.6,o+k)))
        def at(j,i):
            a=TAU*j/n; t=i/rows; d=V(math.cos(a),math.sin(a)); q=t*r*(1+.24*noise.noise(V(d.x*1.2,d.y*1.2,o))+.05*noise.noise(V(d.x*4,d.y*4,o))*t); px,py=x+d.x*q,y+d.y*q
            low=min(1,t*3.2)*min(1,(1-t)*2.6); c=.68*ridge(px,py,1.5,1)+.32*ridge(px,py,3.6,7); up=(1-t)**1.12*(1+.10*math.sin(a*2+o)*t)+(.26*(c-.45)+.05*noise.noise(V(px*5,py*5,o)))*low
            if mouth: py=max(py,mouth[1]-1.6*max(0,abs(px-mouth[0])-mouth[2]))
            return V(px,py,z+h*max(0,up)),c
        P=[[at(j,i) for i in range(rows+1)] for j in range(n)]
        def shade(j,i):
            p,c=P[j%n][i]; a=P[(j+1)%n][max(i,1)][0]-P[(j-1)%n][max(i,1)][0]; b=P[j%n][min(i+1,rows)][0]-P[j%n][max(i-1,0)][0]; m=b.cross(a)
            m=(m if m.z>0 else -m).normalized() if m.length>1e-6 and i>0 else V(0,0,1); return p,m,max(.40,min(1.08,.62+.40*(-m.x*.55-m.y*.38+m.z*.42)+.20*(c-.45)+.10*noise.noise(V(p.x*2,p.y*2,p.z*6))))
        Q=[[shade(j,i) for i in range(rows+1)] for j in range(n)]
        for j in range(n):
            for i in range(rows):
                q=[Q[j][i],Q[j][i+1],Q[(j+1)%n][i+1],Q[(j+1)%n][i]]; q=q[1:] if i==0 else q; mid=sum((e[0] for e in q),V(0,0))/len(q); white=(mid.z-z)/h+.16*noise.noise(V(mid.x*2.2,mid.y*2.2,3))-.16*(P[j][i][1]-.45)>snow-.04
                s.face([e[0] for e in q],'snow' if white else 'rock',[min(1.1,e[2]+(.10 if white else 0)) for e in q],[e[1] for e in q])
    def rock(s,x,y,r,color='rock',z=None): s.solid((x,y,(height(x,y) if z is None else z)+r*.3),(r,r*.85,r*.75),color,lambda d:.68+.32*d.z-.14*d.x,ICO1,.5)
m=Map('r_land'); step=.36; NX,NY=int(2*W/step),int(2*H/step); at=lambda i,j:(-W+2*W*i/NX,-H+2*H*j/NY)
JIT={}
def spot(i,j):
    if (i,j) not in JIT: x,y=at(i,j); x+=R.uniform(-.13,.13); y+=R.uniform(-.13,.13); JIT[i,j]=V(x,y,height(x,y))
    return JIT[i,j]
lie=lambda x,y,e=.12:V(height(x-e,y)-height(x+e,y),height(x,y-e)-height(x,y+e),2*e).normalized()
# the slab: rounded corners, layers of earth on the side
inside=lambda x,y:max(abs(x)-(W-1.6),0)**2+max(abs(y)-(H-1.6),0)**2<1.6**2
def tone_at(x,y):
    l=land(x,y)
    if l<.0: return 'sea' if l<-.9 else 'shallow'
    if l<.5: return 'sand'
    if river(x,y)<.30: return 'shallow'
    n=noise.noise(V(x*.38,y*.38,11)); return 'teal' if n>.30 else 'meadow' if n<-.16 else 'grass'
for i in range(NX):
    for j in range(NY):
        c=at(i+.5,j+.5)
        if not inside(*c): continue
        q=[spot(i,j),spot(i+1,j),spot(i+1,j+1),spot(i,j+1)]; wet=land(*c)<.45 or river(*c)<.34; n=[lie(p.x,p.y) for p in q]
        m.face(q,'sand' if wet else 'grass',[.92+.10*noise.noise(V(p.x,p.y,2))-(e.x*.5+e.y*.25)*.5 for p,e in zip(q,n)],[V(e.x*.5,e.y*.5,1) for e in n])
        # one sheet of water lies under the land, the shore is where they cross
        if min(p.z for p in q)<.02: m.quad([V(p.x,p.y,0) for p in q],'sea' if land(*c)<-1.0 else 'shallow',.92+.06*noise.noise(V(c[0],c[1],5)),Z)
# strokes over the ground
for k in range(5600):
    x,y=R.uniform(-W,W),R.uniform(-H,H)
    if not inside(x*1.03,y*1.04): continue
    t=tone_at(x+R.gauss(0,.45),y+R.gauss(0,.45)); l=land(x,y)
    if l<0:
        if t=='sand': continue
        m.dab((x,y,.012),Z,R.uniform(.10,.30),R.uniform(.02,.05),'snow' if R.random()<.10 else t,R.uniform(.88,1.08),Z,0,6); continue
    z=height(x,y); e=.2; n=V(height(x-e,y)-height(x+e,y),height(x,y-e)-height(x,y+e),2*e).normalized()
    if river(x,y)<.36:
        if z<-.03: m.dab((x,y,.012),Z,R.uniform(.10,.22),R.uniform(.03,.05),'snow' if R.random()<.15 else 'shallow',R.uniform(.88,1.05),Z,R.uniform(-.4,.4),6)
        continue
    if t in('sea','shallow'): t='sand'
    m.dab(V(x,y,z)+n*.012,n,R.uniform(.20,.42),R.uniform(.10,.20),t,R.uniform(.84,1.06)-n.x*.35,Z,R.random()*TAU,6)
# foam along the shore
for k in range(900):
    x,y=R.uniform(-W,2),R.uniform(-H,H); l=land(x,y)
    if -.30<l<-.08 and inside(x*1.02,y*1.03): m.dab((x,y,.016),Z,R.uniform(.10,.20),.03,'snow',1,Z,R.uniform(-.5,.5),6)
rim=[]
for k in range(120):
    a=TAU*k/120; lo,hi=0,30
    for _ in range(24):
        mid=(lo+hi)/2; lo,hi=(mid,hi) if inside(mid*math.cos(a),mid*math.sin(a)) else (lo,mid)
    rim.append((lo*math.cos(a),lo*math.sin(a)))
for k in range(120):
    a,b=rim[k],rim[(k+1)%120]; n=V(a[0]+b[0],a[1]+b[1],0).normalized(); za,zb=[max(0,height(*p)) for p in(a,b)]; sea=land(*a)<0 and land(*b)<0
    for lo,hi,c,l in((-1.5,-.95,'dark',.9),(-.95,-.5,'timber',.62),(-.5,-.16,'timber',.86),(-.16,None,'sea' if sea else 'grass',.62)): m.quad([V(*[v*1.0 for v in a],lo),V(*b,lo),V(*b,zb+.02 if hi is None else hi),V(*a,za+.02 if hi is None else hi)],c,l*(.8+.25*max(0,-n.y)),n)
# roads: short strokes of pale earth
for r in ROADS:
    long=0
    for a,b in zip(r,r[1:]):
        long+=(b-a).length; d=(b-a).normalized()
        for k in range(2):
            p=a.lerp(b,R.random())+Vector((-d.y,d.x))*R.gauss(0,.045)
            if (p-Vector(HOME)).length>.8 and min((p-Vector(s)).length for s in SITES)>.5: m.dab((p.x,p.y,height(p.x,p.y)+.028),Z,R.uniform(.10,.16),R.uniform(.05,.08),'road',R.uniform(.88,1.05),Z,math.atan2(d.y,d.x),6)
# bridges where a road meets the river
for i,r in enumerate(ROADS):
    hit=[p for p in r if river(p.x,p.y)<.16]
    if hit:
        p=hit[len(hit)//2]; q=r[min(r.index(p)+1,40)]; t=math.atan2(q.y-p.y,q.x-p.x)
        for k in range(-3,4): m.block((p.x+.16*k*math.cos(t),p.y+.16*k*math.sin(t),.24+.05*(1-(k/3)**2)),(.13,.34,.04),'timber',t,1.25)
        for e in(-1,1): m.limb([(p.x-.5*math.cos(t)-e*.17*math.sin(t),p.y-.5*math.sin(t)+e*.17*math.cos(t),.36),(p.x-e*.17*math.sin(t),p.y+e*.17*math.cos(t),.44),(p.x+.5*math.cos(t)-e*.17*math.sin(t),p.y+.5*math.sin(t)+e*.17*math.cos(t),.36)],[.018]*3,'timber',4,.9)
# mountains
for x,y,r,h,s in((12.2,7.4,1.5,2.5,.52),(13.6,5.9,1.3,1.9,.6),(10.4,7.9,1.2,1.7,.6),(13.9,7.9,1.2,1.7,.55),(8.6,8.4,.9,1.0,.8),(-12.4,7.8,1.4,2.2,.5),(-10.6,8.3,1.3,1.8,.6),(-13.6,6.4,1.2,1.6,.62),(-8.4,8.5,1.0,1.2,.78),(-6.4,8.4,.8,.9,.9),(13.9,-1.6,.9,.9,.9),(14.3,3.3,.9,1.2,.8)): m.peak(x,y,r,h,s,R.random()*3)
# woods
def free(x,y,road=.38,site=1.25): return inside(x*1.05,y*1.07) and land(x,y)>.9 and river(x,y)>.42 and near_road(x,y)>road and near_site(x,y)>site
WOODS=[(-1.6,-1.9,1.2),(2.6,2.6,1.5),(-2.0,4.6,1.6),(7.4,3.0,1.5),(3.4,-7.6,1.3),(-6.0,-5.2,1.3),(9.4,-3.6,1.1),(1.8,7.4,1.8),(-8.4,4.4,1.2),(12.8,-5.6,1.4),(-3.4,1.9,1.0),(2.2,-3.6,1.1),(6.4,7.6,1.2),(-7.6,-7.6,1.2),(12.8,.8,.9)]
for cx,cy,r in WOODS:
    for k in range(int(30*r)):
        a=R.random()*TAU; q=r*math.sqrt(R.random()); x,y=cx+q*math.cos(a),cy+q*math.sin(a)
        if free(x,y): m.tree(x,y,R.uniform(.72,1.15),R.choice(['leaf','leaf','teal','grass']),R.random()<(.75 if y>3 else .3))
for k in range(150):
    x,y=R.uniform(-W,W),R.uniform(-H,H)
    if free(x,y,.4,1.0): m.tree(x,y,R.uniform(.6,.9),R.choice(['leaf','teal','grass','leaf','gold']),R.random()<.3) if R.random()<.45 else m.rock(x,y,R.uniform(.06,.15))
# ---- our town
x,y=HOME
for a,q,t,c in((.2,.62,.3,'roof'),(1.2,.70,-.4,'gold'),(2.3,.64,.9,'roof'),(3.3,.66,.1,'teal'),(4.3,.68,-.6,'roof'),(5.3,.66,.5,'gold')): m.house(x+q*math.cos(a),y+q*math.sin(a)*.8,.78,t,c)
m.house(x,y,1.35,0,'red'); m.block((x-.02,y-.02,height(x,y)+.55),(.22,.22,.42),'plaster'); [m.quad([V(x-.02+.16*i,y-.02+.16*j,height(x,y)+.97),V(x-.02+.16*k,y-.02+.16*l,height(x,y)+.97),V(x-.02,y-.02,height(x,y)+1.32)],'red',L,(i+k,j+l,.8)) for i,j,k,l,L in((-1,-1,1,-1,1),(1,-1,1,1,.8),(1,1,-1,1,.7),(-1,1,-1,-1,.9))]
# ---- 0 the port: houses along the shore, a pier, boats and a lighthouse
x,y=SITES[0]
for a,b,t,c in((.35,.35,.4,'gold'),(.75,-.15,.1,'roof'),(.1,.85,.8,'red'),(.85,.45,-.3,'teal'),(.55,.95,.2,'roof')): m.house(x+a,y+b,.80,t,c)
for k in range(8): m.block((x-.15-.16*k,y-.32-.05*k,.07),(.14,.26,.035),'timber',.3,1.2)
for k in(1,4,7): [m.limb([(x-.15-.16*k,y-.32-.05*k+e*.12,-.2),(x-.15-.16*k,y-.32-.05*k+e*.12,.16)],[.022,.022],'timber',5) for e in(-1,1)]
def boat(x,y,t,c='snow',z=0):
    r=Matrix.Rotation(t,3,'Z'); p=lambda a,b,h:V(x,y,z)+r@V(a,b,h)
    for e in(-1,1):
        for i in range(4): a,b=-.30+.15*i,-.15+.15*i; w=lambda q:.13*(1-(q/.32)**2)+.01; m.quad([p(a,e*w(a)*.6,-.02),p(b,e*w(b)*.6,-.02),p(b,e*w(b),.11),p(a,e*w(a),.11)],'timber',.95 if e<0 else .75,r@V(0,e,.2)); m.quad([p(a,0,.06),p(b,0,.06),p(b,e*w(b),.10),p(a,e*w(a),.10)],'timber',.6,Z)
    m.limb([p(.02,0,.05),p(.02,0,.62)],[.016,.010],'timber',5)
    for i in range(3): a,b=i/3,(i+1)/3; m.quad([p(.0,0,.16+.42*a),p(.0,0,.16+.42*b),p(-.30*(1-b)-.02,.02,.16+.42*b),p(-.30*(1-a)-.02,.02,.16+.42*a)],c,.88+.05*i,r@V(0,-1,.4),1,.5)
boat(x-1.35,y-.05,.5,'snow'); boat(x-.9,y-1.1,-.4,'red'); boat(x-2.4,y-1.6,.2,'snow'); boat(x-2.6,y+1.2,.9,'gold')
lx,ly=x-.55,y+1.15; m.rock(lx,ly,.34,z=.02); lz=.22; m.limb([(lx,ly,lz),(lx,ly,lz+1.0)],[.17,.11],'plaster',9); m.limb([(lx,ly,lz+.36),(lx,ly,lz+.60)],[.152,.140],'red',9); m.limb([(lx,ly,lz+1.0),(lx,ly,lz+1.15)],[.09,.09],'gold',8,1.1); m.limb([(lx,ly,lz+1.15),(lx,ly,lz+1.32)],[.14,.01],'red',8)
# ---- 1 the hill of weavers: houses on a rise and long cloths in the wind
x,y=SITES[1]
for a,b,t,c in((0,.15,.2,'teal'),(.62,.30,-.3,'roof'),(-.62,.28,.5,'roof'),(.35,-.45,.1,'teal'),(-.35,-.42,-.2,'roof')): m.house(x+a,y+b,.84,t,c)
for i,(a,b,c) in enumerate(((-1.15,-.45,'red'),(-1.05,.1,'gold'),(1.10,-.2,'teal'),(1.15,.35,'red'),(-.1,-.95,'gold'))):
    p=V(x+a,y+b,height(x+a,y+b)); [m.limb([p+V(e*.26,0,0),p+V(e*.26,0,.5)],[.018,.014],'timber',5) for e in(-1,1)]; m.limb([p+V(-.28,0,.48),p+V(.28,0,.48)],[.012,.012],'timber',4)
    for k in range(4): u0,u1=-.22+.11*k,-.22+.11*(k+1); m.quad([p+V(u0,0,.47),p+V(u1,0,.47),p+V(u1,-.05,.10),p+V(u0,-.05,.10)],c,R.uniform(.88,1.05),(0,-1,.3),1,.6)
# ---- 2 the grey mine: a dark mouth in the rock, a wheel tower and heaps of ore
x,y=SITES[2]; m.peak(x+.5,y+1.15,1.25,1.7,.7,.4,mouth=(x+.20,y+.40,.40)); z=height(x,y)
m.quad([V(x-.02,y+.34,z),V(x+.42,y+.30,z),V(x+.42,y+.34,z+.40),V(x+.20,y+.38,z+.52),V(x-.02,y+.38,z+.40)],'dark',.4,(0,-1,.1)); m.block((x-.06,y+.28,z),(.07,.08,.46),'timber'); m.block((x+.46,y+.26,z),(.07,.08,.46),'timber'); m.block((x+.20,y+.27,z+.44),(.62,.09,.07),'timber')
for a,b,t in((-.65,.05,.3),(-.45,-.55,-.2),(.45,-.60,.2),(1.0,-.15,-.5)): m.house(x+a,y+b,.80,t,'rock')
tx,ty=x-.95,y+.65; tz=height(tx,ty); [m.limb([(tx+.16*i,ty+.16*j,tz),(tx+.05*i,ty+.05*j,tz+.75)],[.026,.02],'timber',4) for i in(-1,1) for j in(-1,1)]
for k in range(10): a,b=TAU*k/10,TAU*(k+1)/10; m.limb([(tx+.15*math.cos(a),ty-.06,tz+.80+.15*math.sin(a)),(tx+.15*math.cos(b),ty-.06,tz+.80+.15*math.sin(b))],[.018,.018],'dark',4,1.4)
for a,b,r in((-.05,-.22,.12),(.12,-.28,.09),(-.95,-.25,.14),(1.05,.35,.12)): m.rock(x+a,y+b,r,'rock'); m.rock(x+a+.05,y+b-.05,r*.4,'gold',height(x+a,y+b)+r*.6)
# ---- 3 the plain of grain: golden fields and the foot of a windmill
x,y=SITES[3]
for a,b,t,c in((.55,.25,.3,'roof'),(-.1,.5,-.2,'gold'),(.75,-.35,.1,'gold'),(.1,-.25,.5,'roof')): m.house(x+a,y+b,.80,t,c)
for a,b,t in((-1.35,-.35,.15),(-1.25,.55,-.1),(1.75,.05,.2),(-.55,-1.05,0),(1.45,-.95,-.2)):
    r=Matrix.Rotation(t,3,'Z')
    for k in range(70): p=V(x+a,y+b)+r@V(R.uniform(-.42,.42),round(R.uniform(-3,3))/3*.30,0); h=height(p.x,p.y); m.dab(p+V(0,0,h+.09),(R.gauss(0,.3),-1,.5),.035,.10,'gold',R.uniform(.78,1.08),Z,0,5,.5)
wx,wy=x-.55,y+1.05; wz=height(wx,wy); m.limb([(wx,wy,wz-.02),(wx,wy,wz+.95)],[.27,.17],'plaster',9); m.limb([(wx,wy,wz+.95),(wx,wy,wz+1.22)],[.23,.02],'roof',9); m.block((wx,wy-.25,wz),(.13,.05,.22),'timber'); WHEEL=(wx,wy-.24,wz+.88)
# ---- 4 the gorge of wolves: two dark walls of rock, dead trees and bones
x,y=SITES[4]
for e,a in((-1,-.72),(1,.72)):
    for k in range(4): m.peak(x+a+e*R.uniform(-.05,.30),y-.75+.55*k,.46,R.uniform(.75,1.35),2,R.random()*3)
def dead(x,y,s=1):
    z=height(x,y); m.limb([(x,y,z),(x+.03,y,z+.35*s),(x-.05*s,y,z+.62*s)],[.04*s,.028*s,.008],'dark',5,1.2)
    for a,h in((.5,.30),(2.6,.40),(4.4,.34)): m.limb([(x+.02,y,z+h*s),(x+.18*s*math.cos(a),y+.18*s*math.sin(a),z+(h+.16)*s)],[.018*s,.006],'dark',4,1.2)
dead(x-.1,y-.85); dead(x+.2,y+.55,.8); dead(x-.28,y+.1,.7); dead(x+1.35,y-.7,.9)
for a,b in((.05,-.35),(.22,-.15),(-.12,-.5)): m.limb([(x+a,y+b,height(x+a,y+b)+.03),(x+a+.14,y+b+.05,height(x+a,y+b)+.05)],[.022,.018],'snow',5)
# ---- 5 the camp under red hills: tents, a fence of stakes, a fire
x,y=SITES[5]; m.peak(x+1.0,y+.95,.85,.95,2,1); m.peak(x+.2,y+1.25,.75,.75,2,2)
def tent(x,y,s,t,c):
    z=height(x,y); r=Matrix.Rotation(t,3,'Z'); p=lambda a,b,h:V(x,y,z)+r@V(a,b,h)*s
    for e in(-1,1): [m.quad([p(e*.30*(1-f),-.30,.42*f),p(e*.30*(1-f),.30,.42*f),p(e*.30*(1-f-.5),.30,.42*(f+.5)),p(e*.30*(1-f-.5),-.30,.42*(f+.5))],c,(.98 if e<0 else .74)+.1*f,r@V(e*.8,0,.6)) for f in(0,.5)]
    m.quad([p(-.26,-.29,0),p(.26,-.29,0),p(0,-.29,.37)],c,.62,r@V(0,-1,0)); m.quad([p(-.09,-.30,0),p(.09,-.30,0),p(0,-.30,.28)],'dark',.6,r@V(0,-1,0)); m.limb([p(0,-.34,.40),p(0,-.34,.52)],[.014*s,.010*s],'timber',4)
tent(x-.40,y+.15,1.15,.3,'red'); tent(x+.42,y+.22,1.0,-.35,'red'); tent(x+.05,y-.48,.9,.1,'roof')
for k in range(26):
    a=TAU*k/30-.9; q=1.02+.03*math.sin(k*3); m.limb([(x+q*math.cos(a),y+q*.85*math.sin(a),height(x+q*math.cos(a),y+q*.85*math.sin(a))-.03),(x+q*math.cos(a),y+q*.85*math.sin(a),height(x+q*math.cos(a),y+q*.85*math.sin(a))+R.uniform(.24,.32))],[.034,.012],'timber',5,R.uniform(.85,1.1))
def fire(x,y,s=1):
    z=height(x,y)
    for k in range(5): a=TAU*k/5; m.limb([(x+.10*s*math.cos(a),y+.10*s*math.sin(a),z),(x,y,z+.12*s)],[.02*s,.014*s],'timber',4)
    for k in range(6): a=TAU*k/6; m.dab((x+.03*s*math.cos(a),y+.03*s*math.sin(a),z+.13*s),(math.cos(a),math.sin(a),.1),.045*s,.12*s,'gold' if k%2 else 'red',1.15,Z,0,5,.5)
fire(x+.02,y-.02)
# ---- 6 the den of goblins: a mound full of round holes, mushrooms and a crooked pole
x,y=SITES[6]; z=height(x,y); m.solid((x,y+.35,z+.05),(1.05,.80,.72),'timber',lambda d:.62+.36*d.z-.16*d.x,ICO2,.18)
for k in range(110): q=1-.95*R.random(); a=R.random()*TAU; f=math.sqrt(1-q*q); d=V(f*math.cos(a),f*math.sin(a),q); m.dab(V(x,y+.35,z+.05)+V(d.x*1.04,d.y*.80,d.z*.72),d,.12,.07,'timber' if q<.35 and R.random()<.7 else R.choice(['grass','leaf','meadow']),R.uniform(.80,1.1),d)
for a,b,h,r in((-.42,-.40,.16,.17),(.18,-.50,.20,.20),(.70,-.22,.15,.13),(-.12,-.18,.50,.12)):
    c=V(x+a,y+b,z+h); d=(c-V(x,y+.35,z)).normalized(); d=V(d.x*.4,-1,.25).normalized(); m.dab(c+d*.10,d,r*1.35,r*1.35,'timber',.85,d,0,10); m.dab(c+d*.125,d,r,r,'dark',.35,d,0,10)
def mushroom(x,y,s,c='red'): z=height(x,y); m.limb([(x,y,z),(x,y,z+.16*s)],[.035*s,.028*s],'snow',6); m.solid((x,y,z+.17*s),(.12*s,.12*s,.07*s),c,lambda d:.75+.3*d.z,ICO1); [m.dab((x+.06*s*math.cos(q),y+.06*s*math.sin(q),z+.235*s),(math.cos(q)*.4,math.sin(q)*.4,1),.018*s,.018*s,'snow',1) for q in(.4,2.5,4.6)]
mushroom(x-.75,y-.60,1.5); mushroom(x-.92,y-.42,1.0); mushroom(x+.62,y-.72,1.2,'gold'); mushroom(x+.98,y-.55,1.6); mushroom(x-1.15,y+.2,1.1,'gold')
m.limb([(x-.18,y-.85,height(x-.18,y-.85)),(x-.12,y-.85,z+.35),(x-.20,y-.85,z+.72)],[.035,.028,.02],'timber',5); m.solid((x-.20,y-.87,z+.72),(.085,.07,.085),'snow',lambda d:.8+.2*d.z,ICO1); [m.dab((x-.20+e*.032,y-.94,z+.725),(0,-1,0),.018,.024,'dark',.4,None,0,6) for e in(-1,1)]
# ---- 7 the cave of ogres: the biggest mouth in the mountain, giant bones and old gold
x,y=SITES[7]; m.peak(x+.1,y+1.25,1.75,2.5,.62,1.1,mouth=(x+.05,y+.17,.50)); z=height(x,y)
m.dab((x+.05,y+.14,z+.36),(0,-1,.12),.46,.52,'rock',.6,None,0,12); m.dab((x+.05,y+.10,z+.32),(0,-1,.12),.36,.42,'dark',.3,None,0,12)
for a,h in((-.26,.20),(-.10,.27),(.12,.27),(.30,.18)): m.face([V(x+.05+a-.05,y+.07,z+.72-abs(a)*.4),V(x+.05+a+.05,y+.07,z+.72-abs(a)*.4),V(x+.05+a,y+.05,z+.72-abs(a)*.4-h*.7)],'rock',.95,(0,-1,0))
for a,b,t,l in((-.65,-.35,.5,.46),(.70,-.45,-.6,.40),(.35,-.75,1.2,.34)):
    p=V(x+a,y+b,height(x+a,y+b)+.05); d=V(math.cos(t),math.sin(t),0)*l/2; m.limb([p-d,p+d],[.036,.036],'snow',6); [m.solid(p+d*e+V(-d.y,d.x,0)*f*.16,(.05,.05,.045),'snow',lambda q:.85+.15*q.z) for e in(-1,1) for f in(-1,1)]
for k in range(16): a=R.random()*TAU; q=R.uniform(0,.16); m.dab((x-.18+q*math.cos(a),y-.28+q*.7*math.sin(a),height(x,y)+.03+.10*(1-q/.16)),(R.gauss(0,.4),R.gauss(-.3,.4),1),.04,.035,'gold',R.uniform(.95,1.15))
m.rock(x-.75,y+.1,.22); m.rock(x+.8,y+.05,.26); dead(x-1.25,y-.35,1.2); dead(x+1.35,y-.3,1.0)
m.done(); print('wheel',[round(v,3) for v in(WHEEL[0],WHEEL[2],-WHEEL[1])]); print('heights',[round(height(*p),2) for p in SITES+[HOME]])
# the sails of the windmill turn around their own middle
b=Map('r_sails')
for k in range(4):
    a=TAU*k/4; d=V(math.cos(a),0,math.sin(a)); s=V(-d.z,0,d.x); b.limb([(0,0,0),d*.66],[.020,.012],'timber',4)
    for i in range(3): u,w=.16+.16*i,.16+.16*(i+1)-.02; b.quad([d*u+s*.015,d*w+s*.015,d*w+s*.15,d*u+s*.15],'snow' if i%2==0 else 'plaster',1,(0,-1,.2))
b.solid((0,0,0),.05,'timber'); b.done()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/realm.glb'),export_materials='NONE')
