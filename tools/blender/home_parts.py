"""The parts that the game joins into homes (view3d/home_builder.gd): one storey of wall, one step of roof, porches, posts, garden walls.
usage (repo root): python tools/blender/home_parts.py
Writes assets/models/home_parts.glb. A wall part is 1 unit wide with its lower left corner at the origin, seen from outside (-Y).
A roof part is 1 unit of eave from x 0 to 1; its ridge stands over y=0 and its eave lies towards -Y. Every roof has the same slope."""
import bpy, math, os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import dabs, house_kit; R=dabs.start(31); house_kit.R=R; from house_kit import *; R=house_kit.R
G,U=1.30,1.15          # ground floor, upper floor
PITCH=1.12             # rise of a roof for each unit of depth
OVER=.24               # the eave stands this far out of the wall
HALVES=(.75,1.0,1.3,1.65)   # half the depth of a house that has its own roof parts
face=lambda L=1,z=0:Side((0,0),(1,0),L,z)
def low_wall(h,pts,t=.32,gap=()):
    """dry stones around a garden"""
    for q,(a,b) in enumerate(zip(pts,pts[1:])):
        a,b=Vector((*a,0)),Vector((*b,0)); L=(b-a).length; d=(b-a)/L; turn=math.atan2(d.y,d.x); u=0
        while u<L-.05:
            w=min(R.uniform(.17,.32),L-u); c=a+d*(u+w/2); k=t*R.uniform(.80,1.12); h.block(c-Z*.06,(w*.98,R.uniform(.15,.20),k*.55+.06),R.choice(['stone','stone','slate','sand']),turn+R.uniform(-.05,.05),R.uniform(.80,1.02)); h.block(c+Z*k*.52,(w*.86,R.uniform(.13,.18),k*.46),R.choice(['stone','stone','sand']),turn+R.uniform(-.10,.10),R.uniform(.88,1.08)); u+=w
def path(h,pts,r=.15):
    """flat stones to the door"""
    for a,b in zip(pts,pts[1:]):
        a,b=Vector((*a,0)),Vector((*b,0)); n=max(1,round((b-a).length/.27))
        for i in range(n+1):
            c=a.lerp(b,i/n)+Vector((R.uniform(-.05,.05),R.uniform(-.05,.05),0)); s=r*R.uniform(.8,1.2); k=6; t=R.random()*6; h.face([c+Vector((s*math.cos(t+TAU*j/k)*R.uniform(.85,1.1),s*.86*math.sin(t+TAU*j/k)*R.uniform(.85,1.1),.035)) for j in range(k)],R.choice(['stone','sand']),R.uniform(.85,1.05),Z,R.random())
def beds(h,x0,x1,y0,y1,rows=2,what=None):
    """rows of vegetables or flowers in dark soil"""
    for k in range(rows):
        y=y0+(y1-y0)*(k+.5)/rows; hh=(y1-y0)/rows*.36; h.block(((x0+x1)/2,y,-.02),(x1-x0,hh*2,.08),'door',0,.72); n=max(2,int((x1-x0)/.17)); crop=what or R.choice(['cabbage','flower','leek'])
        for i in range(n):
            c=Vector((x0+(x1-x0)*(i+.5)/n,y,.06))
            if crop=='cabbage': h.solid(c+Z*.05,(.075,.075,.065),'leaf',lambda d:.75+.35*d.z,ICO1,.15,0,None,R.random()); [h.dab(c+Vector((.07*math.cos(a),.07*math.sin(a),.05)),Vector((math.cos(a),math.sin(a),.8)),.06,.05,'leaf',R.uniform(.85,1.1),None,None,6,.25) for a in(.3,2.4,4.5)]
            elif crop=='leek': [h.limb([c,c+Vector((R.uniform(-.05,.05),R.uniform(-.05,.05),R.uniform(.14,.24)))],[.014,.006],'leaf',4,R.uniform(.8,1.1)) for _ in range(4)]
            else: [h.dab(c+Vector((R.uniform(-.07,.07),R.uniform(-.06,.06),R.uniform(.05,.17))),Vector((R.uniform(-.4,.4),-.4,1)),.05,.045,R.choice(['leaf','leaf','bloom','gold','plaster']),R.uniform(.8,1.1),None,None,6,.25) for _ in range(7)]
def awning(h,w,u0,u1,v,out=.55,color='cloth',drop=.22):
    """a striped cloth over a shop window"""
    n=max(3,round((u1-u0)/.20))
    for i in range(n):
        a,b=u0+(u1-u0)*i/n,u0+(u1-u0)*(i+1)/n; c=color if i%2==0 else 'plaster'; nn=(w.n*drop+Z*out).normalized()
        h.quad([w.at(a,v-drop,out),w.at(b,v-drop,out),w.at(b,v,.04),w.at(a,v,.04)],c,1.0,nn,.5); h.quad([w.at(a,v-drop-.09,out),w.at(b,v-drop-.09,out),w.at(b,v-drop,out),w.at(a,v-drop,out)],c,.92,w.n,.5)
    for u in(u0+.03,u1-.03): h.bar(w.at(u,v-drop-.36,.02),w.at(u,v-drop,out-.02),.014,'iron')
def stall(h,w,u0,u1,out=.42):
    """goods on a board under an awning"""
    h.slab(w,u0,u1,.42,.47,.10,out,'plank',1.0); [h.bar(w.at(u,0,out-.05),w.at(u,.42,out-.05),.025) for u in(u0+.05,u1-.05)]
    for i in range(int((u1-u0)/.13)): c=w.at(u0+.08+i*.13,.52,.14+.18*(i%2)); h.solid(c,.052,R.choice(['cloth','gold','leaf','bloom','hay']),lambda d:.8+.3*d.z)
def sign(h,w,u,v,color='gold',kind=0):
    """a painted board on an iron arm"""
    a=w.at(u,v,.02); b=w.at(u,v,.52); h.bar(a,b,.016,'iron'); h.bar(w.at(u,v-.22,.02),w.at(u,v,.30),.011,'iron'); c=w.at(u,v-.24,.34); d=w.d
    for s in(-1,1): h.quad([c-w.n*.17-Z*.13+d*.02*s,c+w.n*.17-Z*.13+d*.02*s,c+w.n*.17+Z*.13+d*.02*s,c-w.n*.17+Z*.13+d*.02*s],'timber',1.05,d*s,.5); h.dab(c+d*.032*s,d*s,.095,.075 if kind else .095,color,1.08,d*s,0,8 if kind==0 else 4)
def pennants(h,a,b,n=7,sag=.22):
    a,b=Vector(a),Vector(b); q=[a.lerp(b,i/n)-Z*sag*math.sin(math.pi*i/n) for i in range(n+1)]; [h.bar(x,y,.008,'iron') for x,y in zip(q,q[1:])]; d=(b-a).normalized(); o=d.cross(Z).normalized()
    for i in range(n): m=(q[i]+q[i+1])/2; h.face([m-d*.07,m+d*.07,m-Z*.17],['cloth','gold','shutter','plaster'][i%4],1.02,o,[.1,.1,.9],1)
def tree(h,x,y,t=1.5,r=.55,bloom=None):
    """a small garden tree"""
    h.limb([(x,y,0),(x+.04,y,t*.55),(x-.02,y+.03,t*.8)],[.07,.05,.03],'timber',6); c=Vector((x,y,t)); h.solid(c-Z*.03,(r*.74,r*.74,r*.62),'leaf',lambda d:.50+.18*d.z)
    for i in range(int(230*r)):
        d=Vector((R.gauss(0,1),R.gauss(0,1),R.gauss(.15,.9))).normalized(); p=c+Vector((d.x*r,d.y*r,d.z*r*.82))*(1+.10*math.sin(d.x*5+d.y*4)); h.dab(p,d+Vector((R.gauss(0,.35),R.gauss(0,.35),R.gauss(.1,.3))),R.uniform(.09,.14),R.uniform(.06,.09),bloom if bloom and i%3==0 else 'leaf',.66+.36*d.z,d+Z*.2,None,6,.25)
def line_of_wash(h,a,b,z=1.25):
    a,b=Vector((*a,0)),Vector((*b,0)); d=(b-a).normalized(); o=d.cross(Z); [h.bar(p,p+Z*z,.026) for p in(a,b)]; h.bar(a+Z*(z-.05),b+Z*(z-.05),.007,'iron'); L=(b-a).length; u=.12
    while u<L-.25: w=R.uniform(.20,.34); h.cloth(a+d*u+Z*(z-.05),a+d*min(u+w,L-.08)+Z*(z-.05),R.uniform(.34,.56),R.choice(['plaster','cloth','shutter','sand']),.04,1.03,o,3); u+=w+.06
def stilts(h,x0,x1,y0,y1,z,step=.95):
    """a plank deck on posts that reach under the water"""
    nx,ny=max(1,round((x1-x0)/step)),max(1,round((y1-y0)/step))
    for i in range(nx+1):
        for j in range(ny+1):
            x,y=x0+.10+(x1-x0-.2)*i/nx,y0+.10+(y1-y0-.2)*j/ny; h.bar((x+R.uniform(-.04,.04),y,-.85),(x,y,z),.072,'timber',R.uniform(.72,.95),7)
            if i<nx and j in(0,ny) : h.bar((x,y,z*.25),(x+(x1-x0-.2)/nx,y,z-.08),.026,'timber',.8)
    n=round((y1-y0)/.20)
    for i in range(n): a,b=y0+(y1-y0)*i/n,y0+(y1-y0)*(i+1)/n; h.quad([Vector((x0,a+.012,z)),Vector((x1,a+.012,z)),Vector((x1,b,z)),Vector((x0,b,z))],'plank',R.choice([.78,.86,.94]),Z)
    h.quad([Vector((x0,y0,z-.012)),Vector((x1,y0,z-.012)),Vector((x1,y1,z-.012)),Vector((x0,y1,z-.012))],'timber',.35,Z)
    for a,b in(((x0,y0),(x1,y0)),((x1,y0),(x1,y1)),((x1,y1),(x0,y1)),((x0,y1),(x0,y0))): h.bar((*a,z-.07),(*b,z-.07),.06)
def rail(h,pts,z,t=.44):
    for a,b in zip(pts,pts[1:]):
        a,b=Vector((*a,z)),Vector((*b,z)); n=max(1,round((b-a).length/.5)); [h.bar(a.lerp(b,i/n),a.lerp(b,i/n)+Z*t,.028) for i in range(n+1)]; h.bar(a+Z*t,b+Z*t,.030); h.bar(a+Z*t*.5,b+Z*t*.5,.016)
def steps(h,x,y,z,w=.72,n=4,run=.62):
    for i in range(n): h.block((x,y+run*(i+.5)/n,z*(i+.6)/n-.05),(w,run/n*1.15,.06),'plank',0,R.uniform(.85,1.0))
    [h.bar((x+s*w/2,y,-.05),(x+s*w/2,y+run,z-.05),.035) for s in(-1,1)]
def boat(h,x,y,z=0,turn=0,L=1.15):
    m=Matrix.Rotation(turn,3,'Z'); p=lambda u,v,k:Vector((x,y,z))+m@Vector((u*L/2,v,k)); n=6
    for i in range(n):
        a,b=-1+2*i/n,-1+2*(i+1)/n; f=lambda t:.26*(1-abs(t)**2.4); k=lambda t:.24+.12*t*t
        for s in(-1,1): h.quad([p(a,0,.0+.10*abs(a)**3),p(b,0,.10*abs(b)**3),p(b,s*f(b),k(b)),p(a,s*f(a),k(a))],'plank',.82+.1*(i%2),m@Vector((0,s,-.2)),R.random()); h.quad([p(a,s*f(a)*.88,k(a)),p(b,s*f(b)*.88,k(b)),p(b,s*f(b),k(b)+.01),p(a,s*f(a),k(a)+.01)],'timber',1.05,Z); h.quad([p(a,0,.05+.10*abs(a)**3),p(b,0,.05+.10*abs(b)**3),p(b,s*f(b)*.88,k(b)),p(a,s*f(a)*.88,k(a))],'timber',.62,m@Vector((0,-s,1)))
    for u in(-.4,.25): h.block(p(u,0,.17),(.12,.44,.03),'plank',turn,1.0)
def basket(h,x,y,r=.14,what='bloom'): h.limb([(x,y,0),(x,y,r*1.1)],[r*.75,r],'hay',9,.8); [h.solid((x+R.uniform(-r,r)*.6,y+R.uniform(-r,r)*.6,r*1.15),r*.33,what,lambda d:.8+.25*d.z) for _ in range(6)]
def lotus(h,x,y,r=.25): h.shrub(x,y,r,R.choice([0,14,20]),R.choice(['bloom','gold','plaster']))

# ===== walls, 1 unit wide
def frame(h,w,t,rail=.5,ends=True):
    """beams of one timbered bay; bays share their posts"""
    for u in(.0,1.0): h.beam(w,(u,0),(u+R.uniform(-.01,.01),t),.095,.045)
    h.beam(w,(-.03,.05),(1.03,.05),.10,.055); h.beam(w,(-.03,t-.05),(1.03,t-.05),.10,.055)
    if rail: h.beam(w,(0,t*rail),(1,t*rail+R.uniform(-.02,.02)),.07,.038)
def wall(name,kind,t,what,k=0):
    h=House('%s_%s%s'%(kind+('u' if t==U else 'g'),what,k if k else '')); w=face()
    if kind=='t':
        h.sheet(w,t,'plaster',(.86,1.0))
        if what=='blank':
            frame(h,w,t,.5 if k!=2 else None)
            if k==0: h.beam(w,(.05,t*.94),(.95,t*.08),.075,.034)
            elif k==1: h.beam(w,(.95,t*.48),(.05,t*.06),.07,.034)
            else: h.beam(w,(.06,t*.90),(.5,.08),.07,.034); h.beam(w,(.94,t*.90),(.5,.08),.07,.034)
        elif what=='win':
            frame(h,w,t,None); v=.40 if t==U else .50; h.beam(w,(0,v-.07),(1,v-.07),.07,.038); h.window(w,.5,v,.34,.50,True,k>0)
            if k==2: h.beam(w,(.04,v-.10),(.32,.08),.06,.034); h.beam(w,(.96,v-.10),(.68,.08),.06,.034)
        elif what=='door': frame(h,w,t,None); h.door(w,.5,.60,1.10,'timber',True)
    elif kind in('s','w'):
        c='stone' if kind=='s' else 'plaster'; h.sheet(w,t,c,(.70,.94) if kind=='s' else(.76,1.0)); h.stones(w,t if kind=='s' else .5,'stone',7 if kind=='s' else 9); 
        if kind=='w': h.beam(w,(-.03,t-.05),(1.03,t-.05),.10,.055)
        if kind=='s': h.stones(w,t,'slate',1.6); h.stones(w,t,'sand',1.0)
        if what=='win': h.window(w,.5,.46 if t==U else .54,.32,.46,True,k>0,False,'timber' if kind=='w' or k==1 else 'sand')
        elif what=='slit': h.slit(w,.5,.45,.16,.36)
        elif what=='door': h.door(w,.5,.60,1.12,'sand' if kind=='s' else 'timber',True,kind=='s')
    elif kind=='p':
        n=6
        for i in range(n): a,b=i/n,(i+1)/n; l=R.choice([.72,.80,.88,.96]); h.quad([w.at(a,0),w.at(b-.012,0),w.at(b-.012,t),w.at(a,t)],'plank',[l*.8,l*.8,l,l],w.n); h.quad([w.at(b-.012,0,-.01),w.at(b,0,-.01),w.at(b,t,-.01),w.at(b-.012,t,-.01)],'plank',.35,w.n)
        for u in(0,1): h.beam(w,(u,0),(u,t),.11,.05)
        h.beam(w,(-.03,t-.05),(1.03,t-.05),.10,.055); h.beam(w,(-.03,.06),(1.03,.06),.10,.05)
        if what=='blank' and k==1: h.beam(w,(.05,.12),(.95,t*.9),.08,.045)
        elif what=='win': h.window(w,.5,.42 if t==U else .50,.32,.44,k==0,k>0)
        elif what=='door': h.door(w,.5,.58,1.08,'timber',True)
    h.done()
for t in(G,U):
    for k in(0,1,2): wall('',  't',t,'blank',k); wall('','t',t,'win',k)
    for kind in 'swp':
        for k in(0,1): wall('',kind,t,'blank',k); wall('',kind,t,'win',k)
    wall('','s',t,'slit')
for kind in 'tswp': wall('',kind,G,'door')
# a wide opening for a workshop or a shop, with its awning and goods
for k,c in enumerate(('cloth','shutter','gold')):
    h=House('shop_%d'%k); w=face(); h.sheet(w,G,'plaster',(.80,1.0)); h.stones(w,.38,'stone',9); h.beam(w,(-.03,G-.05),(1.03,G-.05),.10,.055); [h.beam(w,(u,0),(u,G),.095,.045) for u in(0,1)]
    h.slab(w,.12,.88,.42,1.0,0,.04,'timber',.9); h.quad([w.at(.17,.47,.045),w.at(.83,.47,.045),w.at(.83,.96,.045),w.at(.17,.96,.045)],'glass',.75,w.n,R.random()); awning(h,w,.06,.94,1.20,.52,c); stall(h,w,.10,.90); h.done()
# corner stones, the foot of a wall, beam ends under a floor that leans out
for n,t in(('g',G),('u',U)):
    h=House('corner_'+n)
    for i in range(int(t/.23)):
        a,b=(.30,.18) if i%2 else(.18,.30); z=i*.23+.01; l=R.uniform(.88,1.06); c=R.choice(['sand','sand','stone']); h.block((a/2-.035,b/2-.035,z),(a,b,.21),c,0,l)
    h.done()
h=House('foot'); w=face(1,-.45); h.slab(w,-.03,1.03,0,.55,-.02,.055,'stone',.86); h.stones(Side((0,-.055),(1,0),1,-.45),.55,'stone',9); h.done()
h=House('joists'); [h.block((u,-.10,-.13),(.09,.24,.13),'timber') for u in(.12,.38,.62,.88)]; h.quad([Vector((0,-.10,-.005)),Vector((1,-.10,-.005)),Vector((1,.05,-.005)),Vector((0,.05,-.005))],'timber',.45,-Z); h.done()
# ===== roofs. the slope of 1 unit runs from the ridge (y=0, z=half*PITCH) to the eave
def slope(name,half,color,x0=0,x1=1,k=0):
    h=House(name); top=half*PITCH; reach=half+OVER; hay=color=='hay'
    def point(u,v,l=0): return Vector((x0+(x1-x0)*u,-reach*(1-v),-OVER*PITCH+reach*PITCH*v+.05))+Vector((0,-PITCH,1)).normalized()*l
    h.tiles(point,x1-x0,reach*math.hypot(1,PITCH),color,.21 if hay else .185,.20 if hay else .22,.02,.085 if hay else .045)
    h.quad([point(0,.01,-.004),point(1,.01,-.004),point(1,1,-.004),point(0,1,-.004)],color,.62 if not hay else .5,Vector((0,-PITCH,1)),.5); h.quad([point(0,0,-.05),point(1,0,-.05),point(1,1,-.05),point(0,1,-.05)],'timber',.35,-Z)
    n=max(1,round((x1-x0)/.32))
    for i in range(n):
        a,b=x0+(x1-x0)*i/n,x0+(x1-x0)*(i+1)/n; z=top+.105+(.05 if hay else 0); y=-.11 if not hay else -.17; l=R.uniform(.80,1.0)*(1 if i%2 else .9); h.quad([Vector((a,0,z)),Vector((b,0,z)),Vector((b,y,z-(.10 if not hay else .17))),Vector((a,y,z-(.10 if not hay else .17)))],color,l,(0,-1,1.4))
    return h,point
def verge(name,half,color,side):
    """the end of a roof that hangs over its gable, with a board along the edge"""
    x0,x1=(-.20,0) if side<0 else(0,.20); h,point=slope(name,half,color,x0,x1); u=0 if side<0 else 1; o=Vector((side,0,0)); a,b=point(u,-.01,.035),point(u,1,.045); q=Z*.13; r=R.random()
    h.quad([a+o*.03,b+o*.03,b+o*.03-q,a+o*.03-q],'timber',.95,o,r); h.quad([a-o*.05,b-o*.05,b+o*.03,a+o*.03],'timber',1.02,Z,r); h.quad([a-o*.02,b-o*.02,b-o*.02-q,a-o*.02-q],'timber',.5,-o,r); h.done()
def hip(name,half,color):
    """the end of a roof that slopes back on all three sides: it takes half+OVER of length, the end wall is at x=0"""
    h=House(name); reach=half+OVER; top=half*PITCH; hay=color=='hay'; row,wide,lift=(.21,.20,.085) if hay else(.185,.22,.045); apex=Vector((half,0,top+.05)); z0=-OVER*PITCH+.05
    corner=[Vector((-OVER,-reach,z0)),Vector((-OVER,reach,z0)),Vector((half,-reach,z0)),Vector((half,reach,z0))]
    def fan(a,b,c,d,n):   # eave a-b, upper edge c-d
        n=n.normalized(); point=lambda u,v,l=0:a.lerp(b,u).lerp(c.lerp(d,u),v)+n*l
        h.tiles(point,(b-a).length*.8,reach*math.hypot(1,PITCH),color,row,wide,.02,lift); h.quad([point(0,.01,-.004),point(1,.01,-.004),point(1,1,-.004),point(0,1,-.004)],color,.6,n,.5); h.quad([point(0,0,-.05),point(1,0,-.05),point(1,1,-.05),point(0,1,-.05)],'timber',.35,-Z)
    fan(corner[1],corner[0],apex,apex,Vector((-PITCH,0,1))); fan(corner[0],corner[2],apex,apex,Vector((0,-PITCH,1))); fan(corner[3],corner[1],apex,apex,Vector((0,PITCH,1)))
    for c in corner[:2]: h.bar(c+Z*.07,apex+Z*.07,.05 if not hay else .08,color,.92)
    h.done()
for color,n in(('roof','r'),('hay','h')):
    for i,half in enumerate(HALVES):
        for k in(0,1): slope('%s%d_%d'%(n,i,k),half,color)[0].done()
        verge('%s%d_left'%(n,i),half,color,-1); verge('%s%d_right'%(n,i),half,color,1); hip('%s%d_hip'%(n,i),half,color)
# moss and small plants that lie on a slope of half 1
for k in(0,1):
    h=House('moss_%d'%k); n=Vector((0,-PITCH,1)).normalized(); reach=1+OVER
    for c in range(7):
        u,v=R.random(),R.random()**1.4
        for i in range(R.choice([6,9,13])):
            a,b=u+R.gauss(0,.10),min(1,max(.0,v+R.gauss(0,.07)))
            if 0<a<1: h.dab(Vector((a,-reach*(1-b),-OVER*PITCH+reach*PITCH*b+.05))+n*R.uniform(.06,.10),n+Vector((R.gauss(0,.2),R.gauss(0,.2),0)),R.uniform(.05,.10),R.uniform(.035,.06),'leaf',R.uniform(.6,1.05),n+Z*.3,None,6,.25)
    h.done()
# gables of half 1; the game scales them
def gable_end(name,fill,window=False,hatch=False):
    h=House(name); w=Side((-1,0),(1,0),2,0); H=PITCH; L=2; r=lambda x:H*(1-abs(2*x/L-1))
    if fill in('timber','plaster'):
        h.face([w.at(0,0),w.at(L,0),w.at(1,H)],'plaster',[.90,.90,1],w.n,.5); h.beam(w,(0,.04),(L,.04),.11,.055)
        if fill=='timber':
            h.beam(w,(1,0),(1,H*.98),.09,.045) if not window else None
            for d in(-1,1): h.beam(w,(1+d*.60,.05),(1+d*.10,H*.62),.075,.04); h.beam(w,(1+d*.52,.04),(1+d*.52,r(1.52)),.07,.04)
            h.beam(w,(.48,H*.50),(1.52,H*.50),.07,.042)
    elif fill=='plank':
        for i in range(11): a,b=L*i/11,L*(i+1)/11-.012; l=R.choice([.72,.82,.92]); h.quad([w.at(a,0),w.at(b,0),w.at(b,max(.01,r(b))),w.at(a,max(.01,r(a)))],'plank',l,w.n)
        h.beam(w,(0,.04),(L,.04),.10,.05)
    else:
        h.face([w.at(0,0),w.at(L,0),w.at(1,H)],'stone',[.86,.86,.95],w.n,.5)
        for i in range(17):
            a,b=R.uniform(.20,.36),.15; u=R.uniform(.2,1.8-a); v=round(R.uniform(0,H*.8)/.17)*.17
            if v+b<min(r(u),r(u+a)): h.quad([w.at(u,v,.02),w.at(u+a,v,.02),w.at(u+a,v+b,.02),w.at(u,v+b,.02)],R.choice(['stone','stone','slate','sand']),R.choice([.78,.88,1.04]),w.n)
    if window: h.window(w,1,.20,.28,.38,fill!='stone',False,False,'timber')
    if hatch:   # a loft door with a hoist
        h.slab(w,.74,1.26,.10,.66,0,.05,'timber',.95); [h.quad([w.at(.79+i*.14,.14,.058),w.at(.915+i*.14,.14,.058),w.at(.915+i*.14,.62,.058),w.at(.79+i*.14,.62,.058)],'plank',R.uniform(.8,1),w.n) for i in range(3)]; h.bar(w.at(1,H*.80,0),w.at(1,H*.80,.62),.045); h.bar(w.at(1,H*.55,.0),w.at(1,H*.79,.34),.028); h.bar(w.at(1,H*.80,.54),w.at(1,-.55,.54),.010,'sand'); h.solid(w.at(1,H*.80,.54)-Z*.06,.055,'iron')
    h.done()
for n,fill in(('t','timber'),('s','stone'),('p','plank'),('w','plaster')): gable_end('gable_'+n,fill); gable_end('gable_%s_win'%n,fill,True)
gable_end('gable_t_hatch','timber',False,True); gable_end('gable_p_hatch','plank',False,True)
# ===== things on a house
h=House('chimney'); h.chimney(0,0,0,1.55,.29,'slate'); h.block((0,0,1.16),(.35,.35,.06),'slate',0,.95); h.done()
h=House('chimney_wide'); h.chimney(0,0,0,1.5,.46,'stone'); h.done()
h=House('stack'); [(h.sheet(w,1,'stone',(.78,.95),2),h.stones(w,1,'stone',9)) for w in h.sides(-.30,.30,-.36,.02,0)]; h.done()   # an outside chimney breast of 1 unit
h=House('dormer'); h.dormer(0,0,.72,0,.56,.46,False); h.done()
for k in(0,1):   # a roof of 1 unit that leans on a wall, on posts
    h=House('porch_%s'%('h' if k else 'r')); w=face(); h.shed(w,0,1,.86,1.20,.86,'hay' if k else 'roof',True); h.done()
h=House('porch_rail'); h.bar((0,-.78,.42),(1,-.78,.42),.028); h.bar((0,-.78,.20),(1,-.78,.20),.022); h.quad([Vector((0,-.86,.03)),Vector((1,-.86,.03)),Vector((1,0,.03)),Vector((0,0,.03))],'plank',.86,Z); h.quad([Vector((0,-.86,-.10)),Vector((1,-.86,-.10)),Vector((1,-.86,.03)),Vector((0,-.86,.03))],'timber',.8,(0,-1,0)); h.done()
h=House('balcony'); [h.block((u,-.24,-.10),(.07,.50,.09),'timber') for u in(.12,.88)]; [h.bar((u,0,-.38),(u,-.42,-.08),.028) for u in(.12,.88)]
for i in range(3): h.block((.5,-.09-.16*i,-.01),(1,.15,.035),'plank',0,R.uniform(.85,1))
h.bar((0,-.46,.40),(1,-.46,.40),.030); [h.bar((u,-.46,0),(u,-.46,.40),.020) for u in(.02,.18,.34,.5,.66,.82,.98)]
for i in range(16): h.dab(Vector((R.uniform(.05,.95),-.50,R.uniform(.30,.46))),Vector((0,-1,.5)),.05,.045,R.choice(['leaf','leaf','bloom','gold']),R.uniform(.8,1.05),None,None,6,.25)
h.done()
for k in(0,1,2):
    h=House('ivy_%d'%k); w=face(); h.ivy(w,.5,[1.5,2.3,2.9][k],.42,[4,5,6][k]); h.done()
h=House('blooms'); w=face()   # roses that climb beside a door
h.ivy(w,.5,1.7,.30,3,.05); [h.dab(w.at(R.uniform(.15,.85),R.uniform(.35,1.6),R.uniform(.06,.10)),w.n+Z*.3,.058,.05,R.choice(['bloom','bloom','plaster']),R.uniform(.9,1.1),w.n+Z*.4,None,6,.25) for _ in range(20)]; h.done()
for k,c in enumerate(('gold','shutter','cloth')): h=House('sign_%d'%k); sign(h,face(),.5,.0,c,k%2); h.done()
h=House('lantern'); h.lamp(face(),.5,0); h.done()
for k,c in enumerate(('gold','cloth','shutter')):   # a long cloth on a pole
    h=House('banner_%d'%k); h.bar((0,0,0),(0,-.62,.10),.024); h.cloth(Vector((0,-.14,.02)),Vector((0,-.58,.09)),.95,c,.16,1.02,(1,0,.1)); h.cloth(Vector((.012,-.26,-.18)),Vector((.012,-.46,-.15)),.24,'plaster',0,1,(1,0,.1),2); h.done()
# ===== posts, decks and steps
h=House('post'); h.bar((0,0,0),(0,0,1),.085,'timber',.9,7); h.done()
h=House('pier'); [(h.sheet(w,1,'stone',(.70,.90),2),h.stones(w,1,'stone',9)) for w in h.sides(-.24,.24,-.24,.24,0)]; h.done()
h=House('brace'); h.bar((0,0,-.55),(.45,0,-.04),.040); h.done()
h=House('deck')
for i in range(5): h.quad([Vector((0,-1+i*.2+.012,0)),Vector((1,-1+i*.2+.012,0)),Vector((1,-.8+i*.2,0)),Vector((0,-.8+i*.2,0))],'plank',R.choice([.78,.86,.94]),Z)
h.quad([Vector((0,-1,-.012)),Vector((1,-1,-.012)),Vector((1,0,-.012)),Vector((0,0,-.012))],'timber',.35,Z); h.quad([Vector((0,-1,-.10)),Vector((1,-1,-.10)),Vector((1,0,-.10)),Vector((0,0,-.10))],'timber',.35,-Z); h.done()
h=House('deck_edge'); h.block((.5,0,-.14),(1.04,.08,.15),'timber',0,.95); h.done()
h=House('deck_rail'); rail(h,[(0,0),(1,0)],0); h.done()
h=House('steps'); steps(h,.5,-.72,1,.70,6,.72); [h.bar((.5+s*.34,-.72,.42),(.5+s*.34,0,1.40),.026) for s in(-1,1)]; [h.bar((.5+s*.34,-.70,0),(.5+s*.34,-.70,.44),.026) for s in(-1,1)]; h.done()   # up 1 unit
h=House('ladder'); [h.bar((x,-.34,0),(x,0,1),.026) for x in(.36,.64)]; [h.bar((.36,-.34*(1-v),v),(.64,-.34*(1-v),v),.018) for v in(.12,.30,.48,.66,.84)]; h.done()
# ===== what ties homes together
h=House('gate')   # a stone arch over a way of 2 units, x -1..1
for s in(-1,1): h.stone_box(min(s*1.02,s*.62),max(s*1.02,s*.62),-.24,.24,-.2,1.35,'stone',8)
n=9
for i in range(n):
    a,b=math.pi*i/n,math.pi*(i+1)/n; q=[(.62,a),(.62,b),(1.02,b),(1.02,a)]; l=R.uniform(.82,1.05); c=R.choice(['stone','stone','sand'])
    for y in(-.25,.25): h.quad([Vector((-r*math.cos(t),y,1.35+min(r,1.0)*math.sin(t)*.86)) for r,t in q],c,l,(0,y,0))
    h.quad([Vector((-.62*math.cos(a),-.25,1.35+.533*math.sin(a))),Vector((-.62*math.cos(b),-.25,1.35+.533*math.sin(b))),Vector((-.62*math.cos(b),.25,1.35+.533*math.sin(b))),Vector((-.62*math.cos(a),.25,1.35+.533*math.sin(a)))],'stone',.55,(0,0,-1))
h.block((0,0,2.14),(2.1,.52,.14),'stone',0,1.0); h.gable(-1.02,1.02,-.24,.24,2.24,2.62,'x',.14,.08,.0,'roof','plank'); h.ivy(Side((-1.02,-.25),(1,0),.4,0),.2,2.2,.18,4); h.done()
h=House('wash')   # washing on a line of 2 units between two walls, x -1..1, y=0
q=[Vector((-1+2*i/8,0,-.16*math.sin(math.pi*i/8))) for i in range(9)]; [h.bar(a,b,.008,'sand') for a,b in zip(q,q[1:])]; u=-.82
while u<.70: w0=R.uniform(.20,.32); s0=-.16*math.sin(math.pi*(u+1)/2); s1=-.16*math.sin(math.pi*(u+w0+1)/2); h.cloth(Vector((u,0,s0)),Vector((u+w0,0,s1)),R.uniform(.30,.50),R.choice(['plaster','plaster','cloth','shutter','sand']),.04,1.03,(0,-1,.2),3); u+=w0+R.uniform(.05,.12)
h.done()
h=House('flags'); pennants(h,(-1,0,0),(1,0,0),9,.26); h.done()
h=House('beam'); h.bar((-1,0,0),(1,0,0),.055,'timber',.95,6); h.done()
for k in(0,1): h=House('gwall_%d'%k); low_wall(h,[(0,0),(1,0)],.44); h.done()
h=House('gwall_end'); h.block((0,0,-.1),(.24,.24,.62),'stone',0,.92); h.block((0,0,.52),(.28,.28,.06),'stone',0,1.05); h.done()
h=House('wicket'); [h.block((x,0,-.1),(.22,.24,.74),'stone',0,.95) for x in(.0,1.0)]; [h.quad([Vector((.16+i*.14,-.02,.08)),Vector((.28+i*.14,-.02,.08)),Vector((.28+i*.14,-.02,.50)),Vector((.16+i*.14,-.02,.50))],'plank',R.uniform(.85,1.05),(0,-1,0)) for i in range(5)]; [h.bar((.14,-.03,v),(.86,-.03,v),.024) for v in(.17,.41)]; h.done()
h=House('gfence'); h.fence([(0,0),(1,0)],.42); h.done()
h=House('gbeds'); beds(h,.05,.95,-.42,.42,2); h.done()
h=House('gflowers'); beds(h,.05,.95,-.38,.38,2,'flower'); h.done()
h=House('gpath'); path(h,[(.5,-1),(.5,0)],.17); h.done()
h=House('gtree'); tree(h,0,0,1.55,.60); h.done()
h=House('gtree_bloom'); tree(h,0,0,1.45,.55,'bloom'); h.done()
h=House('gshrub'); h.shrub(0,0,.24,14,'bloom'); h.done()
h=House('gshrub_green'); h.shrub(0,0,.28); h.done()
h=House('gwash'); line_of_wash(h,(-.8,0),(.8,0),1.1); h.done()
h=House('gwood'); h.logs(0,0,0,.9,3,.09); h.done()
h=House('gstump'); h.limb([(0,0,0),(0,0,.30)],[.20,.17],'plank',9,.9); disc(h,0,0,.302,.165,'gold',.85); h.bar((.02,0,.28),(.34,.10,.62),.022,'timber'); h.block((-.02,-.01,.29),(.05,.20,.12),'iron',.3,1.1); h.done()
h=House('gbarrel'); h.barrel(0,0,.17,.40); h.barrel(.36,.10,.14,.34); h.done()
h=House('gsacks'); sack(h,0,0,.17); sack(h,.30,.08,.15,'hay'); crate(h,-.34,.06,0,.32,.2); h.done()
h=House('ghay'); h.solid((0,0,.34),(.42,.42,.40),'hay',lambda d:.70+.3*d.z,ICO2,.10); h.solid((.52,.18,.22),(.28,.28,.26),'hay',lambda d:.70+.3*d.z,ICO2,.10); h.done()
h=House('gnet'); [h.bar((x,0,0),(x,0,.98),.024) for x in(-.55,.55)]; h.bar((-.6,0,.95),(.6,0,.95),.02); h.cloth((-.51,-.01,.95),(.51,-.01,.95),.64,'sand',.18,.8,(0,-1,.2),5); [h.solid((x,-.03,.32+.12*abs(x)),.035,'gold') for x in(-.4,-.2,0,.2,.4)]; h.done()
h=House('gherbs'); [h.bar((x,0,0),(x,0,1.0),.022) for x in(-.4,.4)]; h.bar((-.45,0,.98),(.45,0,.98),.02); [[h.dab(Vector((x+R.gauss(0,.03),R.gauss(0,.03),.93-.05*j)),Vector((R.gauss(0,1),-1,.2)),.04,.06,R.choice(['leaf','leaf','bloom','hay']),R.uniform(.7,1),None,None,6,.25) for j in range(6)] for x in(-.28,-.1,.09,.27)]; h.done()
# ===== homes that need a part of their own
h=House('trunk')   # the big tree that carries a house, 3 units tall
h.limb([(0,0,-.3),(0,0,.1),(.05,0,.8),(.0,.05,1.7),(.05,0,2.9)],[.78,.58,.44,.40,.36],'timber',11,.72)
for k in range(6): a=TAU*k/6+.3; h.limb([(.35*math.cos(a),.35*math.sin(a),.45),(.72*math.cos(a),.72*math.sin(a),.08),(1.05*math.cos(a),1.05*math.sin(a),-.12)],[.20,.13,.05],'timber',6,.66)
for k in range(5): a=TAU*k/5; h.limb([(.2*math.cos(a),.2*math.sin(a),1.9),(.8*math.cos(a),.8*math.sin(a),2.5),(1.15*math.cos(a),1.15*math.sin(a),2.95)],[.16,.10,.07],'timber',6,.75)
[h.dab(Vector((.50*math.cos(a),.50*math.sin(a),R.uniform(.1,1.5))),Vector((math.cos(a),math.sin(a),.3)),.10,.07,'leaf',R.uniform(.55,.9)) for a in[R.random()*TAU for _ in range(46)]]; h.done()
def crown(h,c,r,n,color='leaf'):
    c=Vector(c); h.solid(c,(r*.84,r*.84,r*.70),color,lambda d:.42+.20*d.z,ICO2,.15)
    for i in range(n): d=Vector((R.gauss(0,1),R.gauss(0,1),R.gauss(.15,.9))).normalized(); p=c+Vector((d.x*r,d.y*r,d.z*r*.82))*R.uniform(.88,1.06); h.dab(p,d+Vector((R.gauss(0,.35),R.gauss(0,.35),R.gauss(0,.3))),R.uniform(.12,.20),R.uniform(.09,.14),color,min(1.1,max(.35,.66+.40*d.z+R.gauss(0,.08))),d+Z*.5,None,7,.25)
h=House('crown'); [crown(h,c,r,n) for c,r,n in(((-1.05,.35,3.5),.80,110),((.95,.55,3.8),.85,120),((.1,.95,4.4),.95,130),((-.35,-.2,5.0),.62,80))]; h.done()   # leaves behind and over the tree house
h=House('wheel')   # a water wheel, its axle along Y, radius .95
for y in(-.20,.20):
    q=[Vector((.86*math.cos(TAU*k/12),y,.86*math.sin(TAU*k/12))) for k in range(12)]; [h.bar(q[k],q[(k+1)%12],.045) for k in range(12)]; [h.bar(Vector((0,y,0)),q[k],.032) for k in range(0,12,2)]
for k in range(12): a=TAU*k/12; c=Vector((.90*math.cos(a),0,.90*math.sin(a))); d=Vector((math.cos(a),0,math.sin(a))); h.quad([c-d*.13-Vector((0,.22,0)),c-d*.13+Vector((0,.22,0)),c+d*.13+Vector((0,.22,0)),c+d*.13-Vector((0,.22,0))],'plank',R.uniform(.82,1.02),d.cross(Vector((0,1,0))))
h.bar((0,-.32,0),(0,.60,0),.07,'timber',1,8); h.done()
h=House('flume'); h.block((0,0,0),(.42,1.5,.06),'plank',0,.95); [h.block((x,0,.05),(.05,1.5,.18),'timber') for x in(-.21,.21)]; h.quad([Vector((-.18,-.75,.12)),Vector((.18,-.75,.12)),Vector((.18,.75,.12)),Vector((-.18,.75,.12))],'glass',2.2,Z); h.done()
h=House('mill_tower')
def mill(h,x,y,r,t):
    n=8; ring=lambda k,q:[Vector((x+q*math.cos(TAU*(i+.5)/n),y+q*math.sin(TAU*(i+.5)/n),k)) for i in range(n)]; levels=[(-.3,r*1.10,'stone'),(.9,r*1.02,'stone'),(t,r*.70,'plaster')]
    for (a,ra,c),(b,rb,_) in zip(levels,levels[1:]):
        p,q=ring(a,ra),ring(b,rb)
        for i in range(n):
            j=(i+1)%n; m=((p[i]+p[j])/2-Vector((x,y,a))).normalized(); color='stone' if a<0 else 'plaster'; h.quad([p[i],p[j],q[j],q[i]],color,[.75,.75,1,1],m,.5)
            if a>0: h.bar(p[i]*1.0,q[i],.045)
            else:
                w=Side((p[i].x,p[i].y),(p[j].x-p[i].x,p[j].y-p[i].y),(p[j]-p[i]).length,0); h.stones(w,.9,'stone',6)
    R0=ring(t*.52,r*.90); [h.bar(R0[i],R0[(i+1)%n],.04) for i in range(n)]
    for k,v in((6,1.35),(6,2.5),(4,1.8),(0,1.8),(2,1.5)): a=TAU*k/n; q=r*(1.02-.32*(v-.9)/(t-.9))*math.cos(math.pi/n); o=Vector((math.cos(a),math.sin(a),0)); d=Vector((-o.y,o.x,0)); w=Side((x+o.x*q-d.x*.3,y+o.y*q-d.y*.3),(d.x,d.y),.6,0); h.window(w,.3,v,.28,.42,False)
    w=Side((x-.4,y-r*1.10*math.cos(math.pi/n)-.03),(1,0),.8,0); h.block((x,y-r*.98,0),(.80,.30,1.28),'timber',0,.9); h.door(w,.4,.60,1.15); h.spire(x,y,r*.74,t,t+r*1.35,8,.16,'roof'); h.bar((x,y-.2,t+.12),(x,y-r*.74-.38,t+.18),.07,'timber',1,7)
mill(h,0,0,1.0,3.0); h.done(); print('mill chimney/hub',TOPS.get('mill_tower'))
h=House('bell'); B=h.sides(-.62,.62,-.62,.62,0)   # the open bell room on a tower of 1.24
for w in B: h.slab(w,-.03,w.L+.03,-.06,.06,0,.09,'stone',1.05); [h.slab(w,u,u+.16,0,.95,-.16,0,'sand',.98) for u in(0,w.L-.16)]; h.slab(w,-.03,w.L+.03,.92,1.06,-.10,.09,'stone',1.05)
h.limb([(0,0,.72),(0,0,.66),(0,0,.42),(0,0,.34)],[.06,.15,.20,.27],'gold',10,1.0); h.bar((-.6,0,.80),(.6,0,.80),.045); h.spire(0,0,.66,1.06,2.75,4,.14,'roof'); h.done()
h=House('spire'); h.spire(0,0,1.0,0,1.9,4,.16,'roof'); h.done()   # a steep hat for a tower house, half 1
# ===== the water side: a landing of one cell over the water, land is at +Y, the water at -Y
W0=-.38   # the water lies this much lower than the land
h=House('q_landing')
for x in(-.62,.62):
    for y in(-.72,.35): h.bar((x+R.uniform(-.04,.04),y,-1.5),(x,y,.44+(.30 if y<0 else 0)),.066,'timber',R.uniform(.75,.95),7)
for i in range(11): a=-.92+i*.185; h.quad([Vector((-.68,a+.012,.36)),Vector((.68,a+.012,.36)),Vector((.68,a+.18,.36)),Vector((-.68,a+.18,.36))],'plank',R.choice([.78,.86,.94]),Z)
h.quad([Vector((-.68,-.92,.345)),Vector((.68,-.92,.345)),Vector((.68,1.12,.345)),Vector((-.68,1.12,.345))],'timber',.35,Z); [h.bar((x,-.92,.30),(x,1.12,.30),.05) for x in(-.66,.66)]; h.bar((-.68,-.92,.30),(.68,-.92,.30),.05)
h.limb([(-.62,-.72,.62),(-.62,-.72,.68)],[.085,.085],'hay',8,.8); basket(h,.38,-.55,.12,'slate'); h.barrel(.42,.55,.13,.31); h.done()
h=House('q_peg'); h.bar((0,0,-.1),(.02,.01,.46),.045,'timber',1.05,6); h.limb([(0,0,.13),(0,0,.19)],[.062,.062],'sand',7,1.05); h.quad([Vector((.02,-.02,.42)),Vector((.24,-.03,.36)),Vector((.22,-.03,.26)),Vector((.02,-.02,.30))],'cloth',1.05,Vector((0,-1,.2)),.5); h.done()
h=House('q_boat'); boat(h,0,0,-.06,0,1.5); h.bar((-.25,-.30,.26),(.45,.34,.30),.018,'plank',1.1); h.bar((-.05,.30,.26),(.58,-.24,.30),.018,'plank',1.1); h.done()
h=House('q_sailboat'); boat(h,0,0,-.08,0,2.1); h.bar((.12,0,.05),(.12,0,1.75),.030); h.bar((.12,0,.52),(-.72,0,.56),.020)
h.quad([Vector((.09,.012,.58)),Vector((-.70,.012,.62)),Vector((-.10,.012,1.25)),Vector((.09,.012,1.66))],'plaster',1.06,Vector((0,-1,.3)),.5); h.quad([Vector((.17,.0,.55)),Vector((.92,0,.36)),Vector((.17,0,1.50)),Vector((.17,0,1.45))],'plaster',1.04,Vector((0,-1,.3)),.5); h.face([Vector((.12,0,1.75)),Vector((-.16,0,1.82)),Vector((.12,0,1.90))],'gold',1.05,Vector((0,-1,.2)),[.1,.9,.1],1); h.done()
# ===== plants in still water, origin on the surface
def pad(h,x,y,r,l=1.0):
    """a round leaf with a notch, its rim turned up a little"""
    n=11; t=R.random()*TAU; c=Vector((x,y,.012)); q=[c+Vector((r*math.cos(t+.28+(TAU-.56)*k/n)*R.uniform(.94,1.05),r*math.sin(t+.28+(TAU-.56)*k/n)*R.uniform(.94,1.05),.012+R.uniform(0,.018))) for k in range(n+1)]; rnd=R.random()
    for a,b in zip(q,q[1:]): h.face([c,a,b],'leaf',[l*.80,l*1.05,l*1.05],Z,rnd)
def lily(h,x,y,r=.12,color='bloom'):
    for ring,(m,lean,s) in enumerate(((8,.95,1.0),(6,.55,.80),(4,.22,.62))):
        for k in range(m):
            a=TAU*(k+ring*.5)/m; d=Vector((math.cos(a),math.sin(a),0)); o=d.cross(Z); b=Vector((x,y,.03+ring*.012)); tip=b+d*r*s*(.55+lean*.75)+Z*r*(1.15-lean*.72); m2=b+d*r*s*(.42+lean*.35)+Z*r*(.40-lean*.18)
            for u in(-1,1): h.face([b,m2+o*u*r*.27,tip],color,[.72,.95,1.12],(d*-.25+Z).normalized(),.4+.1*ring)
    h.solid((x,y,.07),(r*.26,r*.26,r*.22),'gold',lambda d:.95+.15*d.z)
for k in(0,1,2):
    h=House('l_pads_%d'%k); spots=[]
    while len(spots)<[4,6,8][k]:
        r=R.uniform(.13,.26); x,y=R.uniform(-.75,.75),R.uniform(-.75,.75)
        if all(math.hypot(x-a,y-b)>(r+c)*.92 for a,b,c in spots): spots.append((x,y,r)); pad(h,x,y,r,R.uniform(.85,1.08))
    for j in range(k): x,y,r=spots[j]; lily(h,x+r*.4,y+r*.3,R.uniform(.13,.17),['bloom','plaster'][(j+k)%2])
    h.done()
STATE=R.getstate()
for k in(0,1,2):   # a drift of many small dark leaves, thick in the middle
    h=House('l_drift_%d'%k); spots=[]
    for t in range(900):
        if len(spots)>=[20,28,36][k]: break
        r=R.uniform(.045,.100); x,y=R.gauss(0,.40+.08*k),R.gauss(0,.22+.05*k)
        if all(math.hypot(x-a,y-b)>(r+c)*.88 for a,b,c in spots): spots.append((x,y,r))
    for x,y,r in spots:
        n=7; t=R.random()*TAU; l=R.uniform(.62,.95); rnd=R.uniform(.02,.34) if R.random()<.8 else .5; e=R.uniform(.62,.85); f=R.random()*TAU; o=Vector((math.cos(f),math.sin(f),0)); s=o.cross(Z)
        h.face([Vector((x,y,.010+R.uniform(0,.006)))+o*(r*math.cos(t+TAU*i/n))+s*(r*e*math.sin(t+TAU*i/n)) for i in range(n)],'leaf',[l*R.uniform(.92,1.10) for i in range(n)],Z,rnd)
    h.done()
R.setstate(STATE)
h=House('l_reeds')
for i in range(15):
    x,y=R.gauss(0,.24),R.gauss(0,.18); t=R.uniform(.45,.95); a=R.random()*TAU; b=Vector((x+math.cos(a)*.16*t,y+math.sin(a)*.16*t,t)); o=Vector((-math.sin(a),math.cos(a),0))*.022; m=Vector((x,y,0)).lerp(b,.55)+Z*.06
    h.quad([Vector((x,y,-.3))-o,Vector((x,y,-.3))+o,m+o,m-o],'leaf',[.55,.55,.85,.85],(0,-.6,.8),R.random()); h.face([m-o,m+o,b],'leaf',[.85,.85,1.15],(0,-.6,.8),R.random())
for i in range(4): x,y=R.gauss(0,.2),R.gauss(0,.15); t=R.uniform(.75,1.05); h.bar((x,y,-.3),(x+.03,y,t),.011,'leaf',.9); h.limb([(x+.03,y,t-.02),(x+.032,y,t+.16)],[.034,.030],'door',6,1.0)
h.done()
h=House('l_stones'); [h.solid((x,y,-.04),(r,r*.8,r*.62),'stone',lambda d:.62+.36*d.z,ICO1,.35,0,None,R.random()) for x,y,r in((0,0,.30),(.42,.16,.18),(-.34,.24,.15),(.16,-.36,.12))]; h.done()
# ===== the cottage of a mage, and the house at a crossing
h=House('lantern_m'); w=face(); h.bar(w.at(.5,0,0),w.at(.5,0,.26),.018,'iron'); c=w.at(.5,-.17,.25); h.solid(c,(.075,.075,.11),'magic',lambda d:1.05); h.block(c+Z*.10,(.12,.12,.03),'iron',.7); h.bar(c+Z*.11,c+Z*.17,.008,'iron'); h.done()
h=House('moon'); h.bar((0,0,-.2),(0,0,.42),.020,'iron')   # a crescent over the roof
q=lambda r,o,t:Vector((o+r*math.cos(t),0,.62+r*math.sin(t)))
for i in range(10):
    a,b=-2.2+4.4*i/10,-2.2+4.4*(i+1)/10; f=lambda t:q(.24,0,t+math.pi); g=lambda t:q(.24-.115*math.cos(t*.71),0,t+math.pi)
    for s in(-1,1): h.quad([f(a)+Vector((0,.018*s,0)),f(b)+Vector((0,.018*s,0)),g(b)+Vector((0,.018*s,0)),g(a)+Vector((0,.018*s,0))],'gold',1.08,(0,s,.2),.5)
h.done()
h=House('gmoon')   # moonlight flowers
for i in range(16):
    x,y=R.gauss(0,.30),R.gauss(0,.24); t=R.uniform(.16,.34); h.bar((x,y,0),(x+.02,y,t),.009,'leaf',.75); c=Vector((x+.02,y,t))
    for k in range(5): a=TAU*k/5+i; d=Vector((math.cos(a),math.sin(a),0)); o=d.cross(Z); h.face([c,c+d*.050+o*.030+Z*.022,c+d*.085+Z*.012,c+d*.050-o*.030+Z*.022],'magic',[.85,1.0,1.1,1.0],(0,-.3,1),.5)
    h.dab((x+R.gauss(0,.05),y+R.gauss(0,.05),t*.4),(R.gauss(0,.5),-.6,1),.07,.045,'leaf',R.uniform(.6,.9),None,None,6,.25)
h.done()
h=House('gpotions'); h.block((0,0,.40),(.86,.44,.05),'plank',0,1.0); [h.bar((x,y,0),(x,y,.40),.028) for x in(-.37,.37) for y in(-.16,.16)]
for x,y,c in((-.30,.06,'magic'),(-.16,-.05,'bloom'),(-.04,.10,'leaf')): h.limb([(x,y,.425),(x,y,.50),(x,y,.55),(x,y,.61)],[.045,.052,.018,.018],c,7,1.05); h.solid((x,y,.62),.020,'door')
h.block((.20,.0,.445),(.24,.18,.04),'cloth',.2,1.0); h.block((.20,.0,.47),(.22,.16,.012),'plaster',.2,1.05); h.block((.22,.02,.50),(.20,.15,.035),'shutter',-.25,1.0); h.done()
h=House('roadsign')   # a big board on its own post beside the way
h.bar((0,0,-.1),(0,0,2.05),.065,'timber',1,7); h.bar((-.12,0,1.86),(.82,0,1.86),.042); h.bar((0,0,1.45),(.42,0,1.84),.030); [h.bar((x,0,1.60),(x,0,1.85),.010,'iron') for x in(.22,.70)]
h.block((.46,0,1.36),(.66,.05,.48),'timber',0,1.05); h.block((.46,0,1.36),(.56,.075,.38),'shutter',0,1.1)
for s in(-1,1): w=Side((.18,.042*s),(1,0),.56,0); h.block((.44,.045*s,1.33),(.17,.02,.19),'gold',0,1.05); h.block((.44,.047*s,1.45),(.19,.02,.05),'plaster',0,1.1); h.block((.565,.045*s,1.33),(.05,.02,.11),'gold',0,.95)
h.done()
h=House('gtable'); h.block((0,0,.44),(1.25,.44,.06),'plank',0,1.0); [h.block((x,0,.18),(.07,.34,.46),'timber') for x in(-.48,.48)]; [(h.block((0,y,.24),(1.2,.20,.05),'plank',0,.92),[h.block((x,y,.08),(.06,.14,.30),'timber') for x in(-.46,.46)]) for y in(-.46,.46)]
[h.limb([(x,y,.47),(x,y,.57)],[.040,.036],'timber',7,1.15) for x,y in((-.35,.08),(-.05,-.10),(.32,.05))]; h.limb([(.10,.08,.47),(.10,.08,.52)],[.05,.085],'sand',8,1.0); h.done()
h=House('gcart')   # a two wheeled cart, its shafts on the ground
for y in(-.40,.40):
    q=[Vector((.34*math.cos(TAU*k/20),y,.34+.34*math.sin(TAU*k/20))) for k in range(20)]; [h.bar(q[k],q[(k+1)%20],.030) for k in range(20)]; [h.bar((0,y,.34),q[k],.020) for k in range(0,20,4)]
h.bar((0,-.46,.34),(0,.46,.34),.035); h.block((-.05,0,.46),(1.05,.62,.05),'plank',.0,1.0); [h.block((-.05,y,.58),(1.05,.04,.22),'plank',0,.92) for y in(-.32,.32)]; h.block((-.57,0,.58),(.04,.62,.22),'plank',0,.9); [h.bar((.40,y,.44),(1.25,y*.8,.05),.030) for y in(-.27,.27)]
h.solid((-.22,.04,.66),(.30,.25,.17),'hay',lambda d:.75+.3*d.z,ICO2,.1); sack(h,.20,-.02,.15); h.done()
h=House('gchest')   # an old chest, its lid a little open, gold inside
h.soft=True; h.block((0,0,.17),(.52,.34,.30),'plank',0,.86); h.block((0,0,.335),(.44,.26,.03),'gold',0,1.15)
for i in range(9): h.solid((R.gauss(0,.10),R.gauss(0,.05),.355),(.030,.030,.014),'gold',lambda d:1.0+.3*d.z,ICO1)
for i in range(7):
    a,b=math.pi*i/7,math.pi*(i+1)/7; tilt=.55; turn=lambda y,z:Vector((0,.17+(y-.17)*math.cos(tilt)+z*math.sin(tilt)*0-0*z,0))
    p=lambda x,t:Vector((x,.17-math.cos(tilt)*(.17+.17*math.cos(t))+math.sin(-tilt)*-.15*math.sin(t),.34+math.sin(tilt)*(.17+.17*math.cos(t))+math.cos(tilt)*.15*math.sin(t)))
    h.quad([p(-.27,a),p(.27,a),p(.27,b),p(-.27,b)],'plank',.8+.25*math.sin((a+b)/2),p(0,(a+b)/2)-Vector((0,.05,.36)))
    for x in(-.20,.20): h.quad([p(x-.03,a)*1.0+Vector((0,0,.012)),p(x+.03,a)+Vector((0,0,.012)),p(x+.03,b)+Vector((0,0,.012)),p(x-.03,b)+Vector((0,0,.012))],'iron',.9,p(0,(a+b)/2)-Vector((0,.05,.36)))
for s in(-1,1): h.face([Vector((s*.27,p(0,math.pi*k/7).y,p(0,math.pi*k/7).z)) for k in range(8)],'plank',.75,(s,0,0))
for x in(-.20,.20): h.block((x,-.175,.17),(.06,.02,.31),'iron',0,.95)
h.block((0,-.18,.27),(.09,.03,.11),'gold',0,.9); h.done()
# ===== what a shop hangs out: a long cloth with the mark of the trade, and a painted board over the door
def mark(h,put,k,color,dim,light=1.06):
    """the mark of trade k drawn with flat shapes. put(points,color,light) takes points of about -1..1"""
    ring=lambda x,y,r,t,c,a0=0,a1=TAU,n=10:[put([(x+q*math.cos(a),y+q*math.sin(a)) for q,a in((r-t,a0+(a1-a0)*i/n),(r,a0+(a1-a0)*i/n),(r,a0+(a1-a0)*(i+1)/n),(r-t,a0+(a1-a0)*(i+1)/n))],c,light) for i in range(n)]
    oval=lambda x,y,a,b,c,l=light,n=12,t=0:put([(x+a*math.cos(TAU*i/n)*math.cos(t)-b*math.sin(TAU*i/n)*math.sin(t),y+a*math.cos(TAU*i/n)*math.sin(t)+b*math.sin(TAU*i/n)*math.cos(t)) for i in range(n)],c,l)
    if k==0:   # a loaf
        oval(0,-.05,.95,.58,color); [put([(x-.10,-.34),(x+.06,-.34),(x+.22,.30),(x+.06,.30)],dim,.9) for x in(-.50,-.08,.34)]
    elif k==1:   # a key
        ring(0,.52,.46,.20,color); put([(-.10,.10),(.10,.10),(.10,-1.0),(-.10,-1.0)],color,light); [put([(.10,y),(.46,y),(.46,y+.18),(.10,y+.18)],color,light) for y in(-.98,-.62)]
    elif k==2:   # a mug with foam
        put([(-.62,-.85),(.38,-.85),(.44,.38),(-.68,.38)],color,light); ring(.46,-.22,.42,.15,color,-math.pi/2,math.pi/2,6); [oval(x,.46,.27,.24,'plaster',1.12) for x in(-.52,-.12,.28)]; [put([(x-.06,-.66),(x+.06,-.66),(x+.06,.12),(x-.06,.12)],dim,.9) for x in(-.36,.06)]
    elif k==3:   # a hammer
        put([(-.11,-1.0),(.11,-1.0),(.11,.40),(-.11,.40)],color,light); put([(-.72,.34),(.56,.34),(.56,.86),(-.72,.86)],color,light); put([(.56,.34),(.92,.52),(.92,.68),(.56,.86)],color,.98)
    elif k==4:   # a flower
        [oval(.52*math.cos(TAU*i/5+.3),.52*math.sin(TAU*i/5+.3),.42,.30,color,light,10,TAU*i/5+.3) for i in range(5)]; oval(0,0,.28,.28,dim,1.1)
    else:   # a fish
        oval(-.14,0,.72,.42,color); put([(.42,0),(.98,.46),(.84,0),(.98,-.46)],color,light); oval(-.52,.10,.09,.09,dim,.8,8)
TRADES=[('gold','plaster','timber'),('shutter','plaster','gold'),('cloth','plaster','gold'),('slate','plaster','gold'),('bloom','plaster','gold'),('plaster','slate','gold')]
for k,(c,m,d) in enumerate(TRADES):
    h=House('shopflag_%d'%k); h.bar((0,.03,-.02),(0,-.86,.12),.026); h.solid((0,-.88,.123),.045,'gold',lambda d:1.0+.2*d.z,ICO1); h.bar((0,0,-.38),(0,-.40,.03),.014,'iron')
    a,b=Vector((0,-.13,-.005)),Vector((0,-.80,.105)); drop=1.42; h.cloth(a,b,drop,c,.26,1.02,(1,0,.1),7); at=lambda x,y,o:a.lerp(b,x)-Z*drop*y+Vector((o,0,0))
    for o in(-.012,.012):
        n=Vector((1,0,.1)); put=lambda pts,color,light:h.face([at(.5+q[0]*.38,.41-q[1]*.38*.67/drop,o*(1 if color==m else 1.7)) for q in pts],color,light,n,[(.41-q[1]*.38*.67/drop)*.8 for q in pts],1)
        mark(h,put,k,m,d); [h.face([at(x,y,o) for x,y in((0,v),(1,v),(1,v+.035),(0,v+.035))],m,1.0,n,[v*.8,v*.8,(v+.035)*.8,(v+.035)*.8],1) for v in(.05,.76)]
    h.done()
    h=House('shopboard_%d'%k); w=face(); h.bar(w.at(.5,.06,.0),w.at(.5,.06,.74),.020,'iron'); h.bar(w.at(.5,-.20,.0),w.at(.5,.05,.34),.013,'iron'); h.solid(w.at(.5,.06,.76),.030,'iron')
    o=w.at(.5,-.27,.42); [h.bar(o+Vector((0,s*.20,.20)),o+Vector((0,s*.20,.33)),.007,'iron') for s in(-1,1)]; r=lambda e:[(.34*sx+e*sx-(.09 if i%2 else 0)*sx,.21*sz+e*sz-(0 if i%2 else .09)*sz) for i,(sx,sz) in enumerate(((1,-1),(1,-1),(1,1),(1,1),(-1,1),(-1,1),(-1,-1),(-1,-1)))]
    q=r(0); q=[q[0],q[1],q[3],q[2],q[4],q[5],q[7],q[6]]; q=sorted(q,key=lambda t:math.atan2(t[1]/.21,t[0]/.34)); big=[(x*1.13,z*1.18) for x,z in q]
    for i in range(len(big)): x,y=big[i],big[(i+1)%len(big)]; nn=Vector((0,(x[0]+y[0])/2,(x[1]+y[1])/2)); h.quad([o+Vector((-.03,x[0],x[1])),o+Vector((.03,x[0],x[1])),o+Vector((.03,y[0],y[1])),o+Vector((-.03,y[0],y[1]))],'timber',.95,nn,.4)
    for s in(-1,1):
        n=Vector((s,0,0)); h.face([o+Vector((s*.03,x,z)) for x,z in big],'timber',.9,n,.4); h.face([o+Vector((s*.034,x,z)) for x,z in q],c,1.06,n,.5)
        put=lambda pts,color,light:h.face([o+Vector((s*(.040 if color==m else .043),p[0]*.155,p[1]*.155)) for p in pts],color,light,n,.5); mark(h,put,k,m,d)
    h.done()
# ===== what makes a home finer (tiers 1 and 2). they come last so that the parts above keep their shapes
h=House('winbox'); w=face()   # flowers under a window, the sill at height 0
h.slab(w,.22,.78,-.17,-.05,.02,.17,'timber',1.05); h.slab(w,.20,.80,-.065,-.035,.01,.19,'timber',1.15)
for i in range(46): u=R.uniform(.22,.78); v=R.gauss(.0,.05); h.dab(w.at(u,v,R.uniform(.08,.21)),w.n+Z*R.uniform(.2,.9),.050,.045,'leaf' if i%5<2 else ['bloom','gold','plaster','bloom'][int(u*7)%4],R.uniform(.88,1.12),w.n+Z*.6,None,6,.25)
for i in range(12): h.dab(w.at(R.uniform(.24,.76),R.uniform(-.24,-.10),.20),w.n+Z*.2,.045,.04,R.choice(['leaf','leaf','bloom']),R.uniform(.8,1.0),w.n+Z*.3,None,6,.25)
h.done()
h=House('hood')   # a small tiled roof over a door, x 0..1, its foot at height 0
[h.bar((u,0,-.34),(u,-.46,.04),.032) for u in(.08,.92)]; [h.bar((u,.02,.05),(u,-.56,.05),.040) for u in(.08,.92)]; h.bar((.02,-.54,.06),(.98,-.54,.06),.040)
h.gable(.06,.94,-.58,.02,.08,.52,'y',.12,.06,.0,'roof','plaster'); h.solid((.5,-.70,.62),.055,'gold',lambda d:1.0+.2*d.z,ICO1); h.done()
h=House('finial'); h.limb([(0,0,-.12),(0,0,.10),(0,0,.16)],[.05,.035,.06],'slate',8); h.solid((0,0,.24),.085,'gold',lambda d:.95+.22*d.z,ICO1); h.limb([(0,0,.30),(0,0,.52)],[.030,.004],'gold',6,1.05); h.done()
h=House('vane'); h.bar((0,0,-.15),(0,0,.80),.020,'iron'); h.solid((0,0,.20),.075,'gold',lambda d:.95+.22*d.z,ICO1); [h.bar((-.17*c,-.17*k,.36),(.17*c,.17*k,.36),.011,'iron') for c,k in((1,0),(0,1))]   # a golden cock that shows the wind
for s in(-.012,.012):
    n=Vector((0,s,0)); put=lambda q,l=1.05:h.face([Vector((x,s,.60+z)) for x,z in q],'gold',l,n,.5)
    put([(-.34,.00),(.10,.02),(.10,.05),(-.34,.03)]); put([(-.42,.015),(-.30,-.05),(-.30,.08)]); put([(-.12,.06),(.08,.04),(.14,.16),(.02,.17),(-.10,.15)]); put([(.08,.10),(.30,.20),(.26,.36),(.14,.28)],1.12); put([(-.13,.12),(-.06,.15),(-.08,.30),(-.17,.28)]); put([(-.17,.24),(-.25,.21),(-.17,.20)],.9); h.face([Vector((x,s*1.2,.60+z)) for x,z in((-.17,.28),(-.08,.29),(-.07,.37),(-.12,.33),(-.16,.37))],'cloth',1.05,n,.5)
h.done()
h=House('gurn')   # a stone urn with flowers beside a door
h.block((0,0,0),(.32,.32,.10),'sand'); h.limb([(0,0,.09),(0,0,.17),(0,0,.24),(0,0,.42),(0,0,.46)],[.07,.05,.11,.17,.19],'sand',12,1.04)
for i in range(44): a,r=R.random()*TAU,R.random()**.5*.21; h.dab(Vector((r*math.cos(a),r*math.sin(a),.50+.16*(1-r/.21)+R.uniform(-.03,.05))),Vector((math.cos(a)*r*4,math.sin(a)*r*4,.8)),.055,.05,['bloom','leaf','bloom','plaster','leaf'][i%5],R.uniform(.88,1.12),None,None,6,.25)
h.done()
h=House('gball')   # a tree clipped into two balls in a pot
h.block((0,0,0),(.36,.36,.05),'timber'); h.block((0,0,.04),(.32,.32,.24),'timber',0,1.05); h.bar((0,0,.24),(0,0,1.10),.030)
for z,r in((.62,.25),(1.08,.18)):
    h.solid((0,0,z),(r*.92,r*.92,r*.92),'leaf',lambda d:.55+.25*d.z)
    for i in range(int(260*r)): d=Vector((R.gauss(0,1),R.gauss(0,1),R.gauss(.1,1))).normalized(); h.dab(Vector((0,0,z))+d*r,d,.055,.045,'leaf',.66+.36*d.z,d+Z*.2,None,6,.10)
h.done()
h=House('gfount')   # a small fountain in the yard of a mansion
n=12
for i in range(n):
    a=TAU*(i+.5)/n; h.block((.62*math.cos(a),.62*math.sin(a),-.05),(.34,.17,.31),['sand','stone','sand'][i%3],a+math.pi/2,R.uniform(.94,1.06))
h.face([Vector((.60*math.cos(TAU*k/18),.60*math.sin(TAU*k/18),.17)) for k in range(18)],'slate',1.9,Z,.5); h.limb([(0,0,0),(0,0,.30),(0,0,.52),(0,0,.60),(0,0,.66)],[.15,.09,.07,.27,.32],'sand',14,1.04)
h.face([Vector((.29*math.cos(TAU*k/16),.29*math.sin(TAU*k/16),.665)) for k in range(16)],'slate',2.1,Z,.5); h.limb([(0,0,.64),(0,0,.84)],[.06,.035],'sand',10); h.solid((0,0,.90),.075,'gold',lambda d:1.0+.2*d.z,ICO1)
for k in range(6):   # threads of falling water
    a=TAU*k/6+.2; c,s=math.cos(a),math.sin(a); q=[Vector((c*r,s*r,z)) for r,z in((.30,.67),(.38,.62),(.43,.42),(.45,.18))]; [h.limb([x,y],[.020,.024],'plaster',5,1.15) for x,y in zip(q,q[1:])]
h.done()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/home_parts.glb'),export_materials='NONE')
