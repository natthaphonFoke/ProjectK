"""Homes of a painted quarter: one mesh for every lot size and every look the neighbours give it (sim/home_rules.gd).
usage (repo root): python tools/blender/homes.py
Writes assets/models/homes.glb. Names are <look>_<cells wide>x<cells deep>_<number>, seen from the front (-Y). A home stays inside its lot.
Prints the chimney tops for HomeModels.CHIMNEYS."""
import bpy, math, os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import dabs, house_kit; R=dabs.start(21); house_kit.R=R; from house_kit import *; R=house_kit.R
M=.07   # free edge of a lot
def panes(h,w,v=.46,a=.40,b=.54,every=.94,skip=None,shut=True,bloom=.4,frame='timber',edge=.1):
    """as many windows as a wall has room for, on both sides of a door at skip"""
    for lo,hi in([(edge,w.L-edge)] if skip is None else[(edge,skip-.40),(skip+.40,w.L-edge)]):
        if hi-lo<a+.10: continue
        n=max(1,int((hi-lo)/every)); one=(hi-lo)/n
        for i in range(n): h.window(w,lo+one*(i+.5),v,a,b,shut and one>a+.42,R.random()<bloom,False,frame)
def wing(h,x0,x1,y0,y1,ground='stone',g=1.45,ups=(1.25,),jet=.10,axis='y',rise=1.25,roof='roof',over=.20,ends=.16,fill='timber',door=None,see=(0,1,2,3),z=0,bloom=.4,shut=True,dormers=(),arch=False,attic=True,close=(1,1)):
    """one body: a ground floor, upper floors that lean out to the front, and a ridge roof. Returns ground walls, top walls, gables and the eave height"""
    if z<=0: h.stone_box(x0-.03,x1+.03,y0-.03,y1+.03,-.30,.02,'stone',0)
    if ground in('stone','sand','slate'): W=h.stone_box(x0,x1,y0,y1,z,z+g,ground,4.5,'sand' if ground!='sand' else 'stone')
    elif ground=='plaster':
        W=h.sides(x0,x1,y0,y1,z)
        for w in W: h.sheet(w,g,'plaster',(.72,1.0)); h.stones(w,.45,'stone',8)
    else:
        if z<=0: h.stone_box(x0-.02,x1+.02,y0-.02,y1+.02,0,.24,'stone',7)
        b=z+(.22 if z<=0 else 0); W0={'log':h.log_box,'plank':h.plank_box,'timber':h.timber_box}[ground](x0,x1,y0,y1,b,z+g); o=.065 if ground=='log' else 0; W=h.sides(x0-o,x1+o,y0-o,y1+o,z)
    top=W; t=z+g; X0,X1,Y0,Y1=x0,x1,y0,y1; edge=.05 if ground in('log','plank','timber') else 0
    wood=ground in('log','plank'); v=.62 if not wood else .56
    for k in see: panes(h,W[k],v,.38,.50 if g>1.3 else .42,.98,door if k==0 else None,shut and k in(0,1,3),bloom if k==0 else bloom*.4,'timber')
    if door is not None: h.door(W[0],door,.64,min(1.26,g-.12),'stone' if arch else 'timber',True,arch)
    for u in ups:
        X0-=jet*.45; X1+=jet*.45; Y0-=jet; Y1+=jet*.3
        h.quad([Vector((X0,Y0,t-.01)),Vector((X1,Y0,t-.01)),Vector((X1,Y1,t-.01)),Vector((X0,Y1,t-.01))],'timber',.45,-Z)
        n=max(2,round((X1-X0)/.62)); [h.block((X0+.1+(X1-X0-.2)*i/(n-1),Y0+.10,t-.13),(.09,.20,.13),'timber') for i in range(n)]
        top=h.timber_box(X0,X1,Y0,Y1,t,t+u,.80); [panes(h,top[k],.42,.36,.52 if u>1.1 else .44,.86,None,shut,bloom if k==0 else bloom*.4) for k in see]; t+=u
    c=len(h.gables); h.gable(X0,X1,Y0,Y1,t,t+rise,axis,over,ends,.05,roof,fill,close); G=h.gables[c:]
    if attic and rise>.95:
        for w in G: h.window(w,w.L/2,.26,.28,.38,False)
    for x in dormers: s=(Y1-Y0)/2+over; y=Y0+.12; h.dormer(x,y,y+.75,t+rise*.20,.56,.46)
    return W,top,G,t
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
def begin(look,w,d,k):
    h=House('%s_%dx%d_%d'%(look,w,d,k)); return h,w-M,d-M

# ===== town: rows of narrow houses, gables and ridges by turns, never more than three floors
def terrace(h,xs,y0,y1,floors,axes,roofs,shops,ground=None,see=(0,2),first=0):
    """houses wall to wall; xs are the walls between them"""
    out=[]; n=len(xs)-1
    for i in range(n):
        a,b=xs[i],xs[i+1]; f=floors[i]; walls=list(see)+([3] if i==0 else [])+([1] if i==n-1 else []); L=b-a; dy=R.uniform(0,.10)
        g=ground[i] if ground else R.choice(['stone','sand','plaster']); ups=[(1.18,1.08)[k] for k in range(f-1)]; shop=shops[i]; d=L*(.27 if shop else R.choice([.28,.5,.72])) if L>1.35 else L*.5
        W,T,G,t=wing(h,a+.02,b-.02,y0+dy,y1,g,1.42,ups,.09,axes[i],(1.0 if axes[i]=='y' else .95)*min(1.25,max(.9,L*.62)),roofs[i],.14 if i in(0,n-1) else .07,.12,'timber',d,walls,0,.55,L>1.5,((a+b)/2,) if axes[i]=='x' and L>1.1 else (),g=='sand')
        if shop: u=L*.68; awning(h,W[0],u-L*.24,u+L*.27,1.36,.50,R.choice(['cloth','shutter'])); stall(h,W[0],u-L*.20,u+L*.24)
        out.append((W,T,G,t))
    return out
h,X,Y=begin('town',1,1,0); (W,T,G,t),=terrace(h,[-X+.10,X-.10],-.66,.84,[3],['y'],['roof'],[0],['sand']); h.chimney(.45,.45,t+.2,t+1.35,.30); sign(h,W[0],.18,1.30); h.ivy(W[3],.9,2.6,.4,6); lotus(h,-.66,-.78,.17); h.barrel(.74,-.80,.13,.32); h.lamp(W[0],1.42,1.24); h.done()
h,X,Y=begin('town',1,1,1); (W,T,G,t),=terrace(h,[-X+.05,X-.05],-.62,.86,[2],['x'],['slate'],[1],['plaster']); h.chimney(-.55,.50,t+.1,t+1.25,.32,'stone'); h.ivy(W[1],.8,2.2,.4,6); basket(h,-.60,-.80,.13,'gold'); h.done()
h,X,Y=begin('town',2,1,0); A,B=terrace(h,[-X,-.18,X],-.64,.86,[3,2],['y','x'],['roof','slate'],[0,1],['sand','plaster']); h.chimney(-.85,.45,A[3]+.2,A[3]+1.5,.32); h.chimney(1.55,.5,B[3]+.1,B[3]+1.25,.32,'stone'); sign(h,A[0][0],.20,1.32); h.ivy(A[0][3],.9,2.8,.4,7); lotus(h,-1.72,-.80,.16); h.barrel(-.32,-.82,.13,.32); h.banner(A[1][0],.86,.30,.34,.8) if False else None; h.done()
h,X,Y=begin('town',2,1,1); A,B=terrace(h,[-X,.35,X],-.64,.86,[2,3],['x','y'],['roof','roof'],[1,0],['stone','sand']); h.chimney(-1.55,.5,A[3]+.1,A[3]+1.3,.34); h.lamp(B[0][0],.18,1.26); sign(h,B[0][0],1.40,1.32,'cloth',1); h.ivy(B[0][1],.8,3.0,.4,7); basket(h,-1.70,-.80,.13,'cloth'); lotus(h,.42,-.80,.14); h.done()
h,X,Y=begin('town',1,2,0); (W,T,G,t),=terrace(h,[-X+.06,X-.06],-1.62,1.80,[3],['y'],['roof'],[0],['stone'],(0,2)); [panes(h,T[k],.42,.34,.46,.9) for k in(1,3)]; h.chimney(.42,.9,t+.2,t+1.45,.32); h.dormer; sign(h,W[0],.20,1.30); h.ivy(W[1],2.4,2.6,.5,8); h.ivy(W[3],.9,2.2,.5,7); lotus(h,.62,-1.76,.16); h.barrel(-.72,-1.78,.13,.32); h.done()
h,X,Y=begin('town',1,2,1); (W,T,G,t),=terrace(h,[-X+.06,X-.06],-1.55,.35,[2],['x'],['slate'],[1],['plaster'],(0,2)); w2=wing(h,-.55,.80,.40,1.82,'stone',1.35,(),.0,'y',.85,'roof',.14,.12,'timber',None,(1,2)); h.chimney(-.55,-.4,t+.2,t+1.2,.32); low_wall(h,[(-.86,.45),(-.86,1.86),(-.6,1.88)]); h.ivy(w2[0][1],.7,1.4,.4,5); lotus(h,-.72,1.55,.13); h.done()
h,X,Y=begin('town',2,2,0); A,B=terrace(h,[-X,.05,X],-1.60,1.30,[3,2],['y','y'],['roof','slate'],[1,0],['sand','stone']); w3=wing(h,.35,1.80,1.25,1.88,'plank',1.2,(),0,'x',.5,'roof',.08,.08,'plank',None,(2,)); h.chimney(-1.5,.3,A[3]+.2,A[3]+1.5,.34); h.chimney(1.52,.2,B[3]+.2,B[3]+1.35,.34,'stone'); sign(h,B[0][0],.20,1.32); h.lamp(B[0][0],1.62,1.24); h.ivy(B[0][1],1.8,2.7,.6,10); h.ivy(A[0][3],1.0,2.4,.5,8); lotus(h,1.60,-1.74,.17); h.barrel(.22,-1.76,.14,.34); h.barrel(-.05,-1.80,.11,.27); h.done()
h,X,Y=begin('town',2,2,1); A,B,C=terrace(h,[-X,-.75,.62,X],-1.55,.70,[2,3,2],['y','x','y'],['slate','roof','roof'],[0,1,0],['stone','plaster','sand']); w3=wing(h,-1.85,-.35,.70,1.82,'stone',1.30,(),0,'x',.7,'roof',.10,.08,'timber',None,(2,3)); low_wall(h,[(-.2,1.86),(1.88,1.86),(1.88,.8)]); tree(h,1.05,1.35,1.25,.42); beds(h,-.15,.55,1.05,1.65,2); h.chimney(-.1,.2,B[3]+.3,B[3]+1.3,.34); sign(h,A[0][0],.95,1.32,'gold'); h.ivy(A[0][3],1.0,2.2,.5,8); lotus(h,-1.70,-1.72,.17); h.barrel(1.74,-1.72,.13,.33); pennants(h,(-1.2,-1.75,2.55),(1.2,-1.75,2.65)) ; h.done()
h,X,Y=begin('town',2,2,2); W,T,G,t=wing(h,-X+.05,X-.05,-1.30,1.40,'sand',1.55,(1.2,),.11,'x',1.35,'roof',.18,.12,'timber',1.86,(0,1,2,3),0,.6,True,(-1.05,0,1.05),True); q=wing(h,-.68,.68,-1.62,.2,'sand',1.55,(1.2,1.0),.10,'y',1.05,'slate',.14,.12,'timber',.68,(0,),0,.6,False,(),True); awning(h,W[0],.18,1.02,1.40,.50); stall(h,W[0],.22,.98); awning(h,W[0],2.72,3.56,1.40,.50,'shutter'); stall(h,W[0],2.76,3.5); h.chimney(-1.5,.5,t+.4,t+1.75,.36); h.chimney(1.5,.5,t+.4,t+1.7,.36); h.lamp(q[0][0],.10,1.3); h.lamp(q[0][0],1.26,1.3); h.ivy(W[1],1.6,2.8,.6,10); h.ivy(W[2],1.2,2.6,.9,10); [lotus(h,x,-1.70,.16) for x in(-1.7,1.7)]; h.done()
h,X,Y=begin('town',3,2,0); V=terrace(h,[-X,-1.55,-.10,1.55,X],-1.58,.85,[2,3,2,3],['y','y','x','y'],['roof','slate','roof','roof'],[0,1,1,0],['stone','sand','plaster','stone']); wing(h,-2.75,-1.1,.85,1.84,'stone',1.3,(),0,'x',.7,'slate',.10,.08,'timber',None,(2,3)); wing(h,1.2,2.75,.85,1.80,'plank',1.2,(),0,'x',.65,'roof',.10,.08,'plank',None,(2,1)); low_wall(h,[(-1.0,1.86),(1.1,1.86)]); tree(h,-.35,1.35,1.3,.42,'bloom'); line_of_wash(h,(.15,1.25),(1.05,1.5),1.1); h.chimney(-2.5,.1,V[0][3]+.2,V[0][3]+1.4,.34); h.chimney(-.4,.2,V[1][3]+.2,V[1][3]+1.45,.34,'stone'); h.chimney(2.6,.1,V[3][3]+.2,V[3][3]+1.4,.34); sign(h,V[0][0][0],.18,1.32); sign(h,V[3][0][0],1.12,1.32,'cloth',1); h.ivy(V[0][0][3],1.2,2.4,.6,10); h.ivy(V[3][0][1],1.2,3.2,.6,10); [lotus(h,x,-1.76,.16) for x in(-2.72,-.25,2.75)]; h.barrel(1.72,-1.78,.14,.34); pennants(h,(-1.45,-1.80,2.75),(1.45,-1.78,2.7),9); h.done()
h,X,Y=begin('town',2,3,0); A,B=terrace(h,[-X,-.05,X],-2.62,-.20,[3,2],['y','x'],['roof','slate'],[1,0],['sand','plaster']); w3=wing(h,-1.88,-.35,-.20,2.60,'stone',1.45,(1.1,),.05,'y',1.0,'roof',.12,.10,'timber',None,(1,2,3)); wing(h,.45,1.86,1.55,2.75,'plank',1.25,(),0,'y',.75,'slate',.10,.10,'plank',None,(0,1,2)); path(h,[(.25,.1),(.3,1.4),(.9,1.45)]); beds(h,.75,1.7,.2,1.2,3); low_wall(h,[(1.88,-.1),(1.88,1.5)]); tree(h,.05,2.35,1.2,.38); h.chimney(-1.5,-1.0,A[3]+.2,A[3]+1.5,.34); h.chimney(1.5,-1.0,B[3]+.1,B[3]+1.25,.34,'stone'); h.chimney(-1.5,1.9,w3[3]+.3,w3[3]+1.3,.32); sign(h,B[0][0],.95,1.32); h.ivy(w3[0][3],1.6,2.4,.9,12); h.ivy(A[0][3],1.0,2.8,.5,8); lotus(h,1.72,-2.78,.16); h.barrel(.15,-2.8,.14,.34); h.done()
h,X,Y=begin('town',3,3,0); V=terrace(h,[-X,-1.35,.25,1.55,X],-2.60,-.35,[3,2,3,2],['y','x','y','y'],['roof','roof','slate','roof'],[0,1,0,1],['sand','plaster','stone','sand']); L=wing(h,-2.88,-1.25,-.35,2.80,'stone',1.45,(1.12,),.05,'y',1.05,'slate',.12,.10,'timber',None,(1,2,3)); K=wing(h,-1.2,1.35,1.45,2.82,'sand',1.40,(1.05,),.05,'x',.95,'roof',.12,.05,'timber',1.6,(0,2),0,.5,True,(.1,)); P=wing(h,1.45,2.86,.55,2.78,'plank',1.3,(),0,'y',.85,'roof',.10,.10,'plank',.7,(0,1,2)); tree(h,.15,.55,1.55,.55,'bloom'); path(h,[(-.9,.9),(1.2,.95)]); [h.block((x,y,0),(.20,.42,.24),'timber',.1) for x,y in((-.62,.35),(.92,.35))]; basket(h,1.15,1.15,.14); h.chimney(-2.45,-.9,V[0][3]+.2,V[0][3]+1.5,.34); h.chimney(1.3,-.9,V[2][3]+.2,V[2][3]+1.45,.34,'stone'); h.chimney(-2.4,2.2,L[3]+.3,L[3]+1.3,.34); h.chimney(.9,2.4,K[3]+.2,K[3]+1.2,.32); sign(h,V[0][0][0],.22,1.32); sign(h,V[2][0][0],1.05,1.32,'cloth',1); h.ivy(L[0][3],1.8,2.5,1.0,14); h.ivy(V[3][0][1],1.2,2.4,.6,10); h.ivy(K[0][2],1.2,2.0,.9,10); [lotus(h,x,-2.78,.16) for x in(-2.74,.35,2.74)]; h.barrel(-1.2,-2.8,.14,.34); pennants(h,(-2.1,-2.85,2.72),(.9,-2.85,2.72),10); h.done()
h,X,Y=begin('town',3,3,1); W,T,G,t=wing(h,-2.75,2.75,-1.05,1.05,'sand',1.6,(1.22,),.12,'x',1.45,'roof',.20,.14,'timber',2.75,(0,1,2,3),0,.6,True,(-2.0,2.0),True); A=wing(h,-2.35,-.75,-2.45,1.2,'stone',1.5,(1.2,1.0),.10,'y',1.05,'slate',.14,.12,'timber',.8,(0,1,3),0,.6,False); B=wing(h,.85,2.45,-2.45,1.2,'plaster',1.5,(1.2,),.10,'y',1.05,'roof',.14,.12,'timber',.8,(0,1,3),0,.6,False); C=wing(h,-2.6,2.6,1.05,2.75,'stone',1.35,(),0,'x',.95,'slate',.12,.10,'timber',None,(1,2,3)); T2=h.stone_box(-.52,.62,-1.5,-.35,0,4.1,'sand',4,'stone'); h.spire(.05,-.92,.56,4.1,6.0,4,.14,'roof'); h.window(T2[0],.57,2.1,.30,.5,False); h.window(T2[0],.57,3.25,.30,.5,False); h.door(T2[0],.57,.66,1.35,'stone',True,True); path(h,[(.05,-2.85),(.05,-1.7)],.18); h.lamp(T2[0],.10,1.45); awning(h,A[0][0],.95,1.55,1.44,.45) if False else None; sign(h,B[0][0],.18,1.34); h.chimney(-2.4,.4,t+.4,t+1.8,.38); h.chimney(2.4,.4,t+.4,t+1.8,.38); h.ivy(W[1],1.4,3.0,.6,12); h.ivy(A[0][3],1.4,3.2,.8,12); h.ivy(C[0][2],2.5,1.5,1.6,12); [lotus(h,x,-2.70,.20) for x in(-2.6,-.45,.60,2.65)]; tree(h,-.38,-2.25,1.0,.30); h.done()
h,X,Y=begin('town',4,4,0); V=terrace(h,[-X,-2.40,-.75,.75,2.35,X],-3.62,-1.35,[3,2,3,2,3],['y','x','y','x','y'],['roof','slate','roof','roof','slate'],[0,1,0,1,0],['sand','plaster','stone','sand','stone'])
L=wing(h,-3.88,-2.2,-1.35,3.60,'stone',1.45,(1.15,),.05,'y',1.1,'roof',.12,.10,'timber',None,(1,2,3)); Q=wing(h,2.2,3.88,-1.35,3.60,'sand',1.45,(1.15,),.05,'y',1.1,'slate',.12,.10,'timber',None,(1,2,3)); K=wing(h,-2.15,2.15,1.95,3.72,'plaster',1.5,(1.2,),.08,'x',1.25,'roof',.16,.05,'timber',2.15,(0,2),0,.6,True,(-1.2,1.2))
T2=h.stone_box(-.62,.62,1.5,2.6,0,4.5,'sand',4,'stone'); h.spire(0,2.05,.62,4.5,6.7,4,.16,'slate'); h.window(T2[0],.62,2.3,.32,.52,False); h.window(T2[0],.62,3.5,.32,.52,False); h.door(T2[0],.62,.70,1.4,'stone',True,True)
tree(h,-1.15,-.35,1.75,.62,'bloom'); tree(h,1.35,.75,1.35,.45); path(h,[(0,1.4),(0,-1.1)],.18); path(h,[(-1.9,.2),(1.9,.2)],.17); beds(h,-1.95,-.6,.65,1.25,2,'flower')
for k in range(12): a=TAU*k/12; h.block((1.05+.34*math.cos(a),-.55+.34*math.sin(a),0),(.17,.19,.36),'stone',a,R.uniform(.85,1.05))
[h.bar((1.05+d*.42,-.55,0),(1.05+d*.42,-.55,1.15),.038) for d in(-1,1)]; h.gable(.60,1.50,-.85,-.25,1.15,1.50,'x',.08,.08,0,'roof','plank')
[h.chimney(x,y,z-1.1,z,.36,c) for x,y,z,c in((-3.3,-2.0,V[0][3]+1.5,'slate'),(.4,-1.9,V[2][3]+1.5,'stone'),(3.3,-2.0,V[4][3]+1.5,'slate'),(-3.4,2.6,L[3]+1.45,'stone'),(3.4,2.6,Q[3]+1.45,'slate'),(-1.7,3.3,K[3]+1.35,'stone'))]
sign(h,V[0][0][0],.22,1.32); sign(h,V[2][0][0],1.30,1.32,'cloth',1); sign(h,V[4][0][0],1.35,1.32); h.ivy(L[0][3],2.4,2.6,1.6,18); h.ivy(Q[0][1],2.6,2.6,1.6,18); h.ivy(K[0][2],2.0,2.6,1.4,14); h.ivy(T2[0],.12,3.0,.12,4); [lotus(h,x,-3.80,.16) for x in(-3.7,-.85,.85,3.7)]; [h.barrel(x,-3.80,.14,.34) for x in(-2.45,2.42)]; pennants(h,(-3.1,-3.86,2.75),(0,-3.86,2.75),10); pennants(h,(0,-3.86,2.75),(3.1,-3.86,2.75),10); h.done()

# ===== home: half-timbered houses with a garden
h,X,Y=begin('home',1,1,0); W,T,G,t=wing(h,-.74,.70,-.50,.82,'stone',1.32,(1.05,),.10,'y',1.0,'roof',.16,.14,'timber',.72,(0,1,2,3),0,.6); h.chimney(-.42,.40,t+.2,t+1.25,.30); h.ivy(W[1],.8,1.9,.4,6); lotus(h,.74,-.72,.17); lotus(h,-.74,-.70,.15); path(h,[(-.02,-.9),(-.02,-.7)],.12); h.done()
h,X,Y=begin('home',1,1,1); W,T,G,t=wing(h,-.80,.42,-.46,.84,'plaster',1.45,(),.0,'x',1.15,'roof',.18,.12,'timber',.42,(0,1,2,3),0,.8,True,(-.2,)); h.chimney(-.52,.50,t+.2,t+1.35,.32,'stone'); low_wall(h,[(.55,-.86),(.88,-.86),(.88,.86),(.55,.88)]); tree(h,.68,.45,1.0,.26,'bloom'); lotus(h,.70,-.52,.15); h.ivy(W[3],.6,1.5,.4,5); h.barrel(-.72,-.66,.13,.32); h.done()
h,X,Y=begin('home',2,1,0); W,T,G,t=wing(h,-1.72,.78,-.52,.84,'stone',1.36,(1.08,),.10,'x',1.05,'roof',.18,.14,'timber',1.10,(0,1,2,3),0,.6,True,(-1.0,.1)); h.chimney(.45,.5,t+.2,t+1.3,.34); low_wall(h,[(1.0,-.90),(1.88,-.90),(1.88,.90),(1.0,.92)]); beds(h,1.08,1.76,-.30,.60,3); h.shed(W[1],.55,1.30,.95,1.30,.42,'roof',False); h.ivy(W[3],.7,2.0,.4,7); lotus(h,-1.72,-.74,.17); lotus(h,.62,-.74,.15); path(h,[(-.62,-.92),(-.62,-.72)],.12); h.done()
h,X,Y=begin('home',2,1,1); A=wing(h,-1.80,-.20,-.60,.86,'sand',1.36,(1.10,),.10,'y',1.05,'roof',.16,.14,'timber',.55,(0,2,3),0,.6,True,(),True); B=wing(h,-.20,1.42,-.30,.84,'stone',1.36,(),0,'x',.95,'slate',.16,.12,'timber',None,(0,1,2),0,.7,True,(.65,)); h.chimney(1.1,.4,B[3]+.2,B[3]+1.2,.32,'stone'); low_wall(h,[(-.10,-.90),(1.88,-.90),(1.88,.86)]); [lotus(h,x,-.62,.14) for x in(.1,.5,.95)]; line_of_wash(h,(1.62,-.55),(1.62,.62),1.05); h.ivy(A[0][3],.8,2.2,.4,7); h.done()
h,X,Y=begin('home',1,2,0); W,T,G,t=wing(h,-.80,.76,-.72,1.72,'stone',1.38,(1.10,),.10,'y',1.10,'roof',.16,.14,'timber',.78,(0,1,2,3),0,.6); h.chimney(.38,.9,t+.2,t+1.4,.32); low_wall(h,[(-.90,-.95),(-.90,-1.86),(-.32,-1.88)]); low_wall(h,[(.32,-1.88),(.90,-1.86),(.90,-.95)]); path(h,[(-.02,-1.85),(-.02,-.95)],.14); beds(h,-.78,-.28,-1.70,-1.05,2); lotus(h,.62,-1.20,.20); lotus(h,.62,-1.62,.15); h.ivy(W[1],1.7,2.0,.5,8); h.ivy(W[3],.8,1.8,.5,7); h.done()
h,X,Y=begin('home',1,2,1); W,T,G,t=wing(h,-.78,.78,-1.62,.30,'plaster',1.40,(1.05,),.10,'y',1.05,'slate',.16,.14,'timber',.5,(0,1,2,3),0,.7); B=wing(h,-.62,.60,.30,1.30,'plank',1.15,(),0,'y',.75,'roof',.12,.12,'plank',None,(1,2,3)); h.chimney(-.42,-.3,t+.2,t+1.3,.32,'stone'); low_wall(h,[(-.90,.6),(-.90,1.88),(.90,1.88),(.90,.6)]); tree(h,.55,1.58,.95,.24); beds(h,-.72,.15,1.42,1.74,1); h.ivy(W[3],1.0,2.1,.5,8); lotus(h,.68,-1.78,.14); h.done()
h,X,Y=begin('home',3,2,0); A=wing(h,-2.55,.85,.05,1.70,'stone',1.40,(1.12,),.10,'x',1.20,'roof',.20,.16,'timber',2.25,(0,1,2,3),0,.6,True,(-1.9,-.5)); B=wing(h,.80,2.45,-1.30,1.74,'sand',1.45,(1.18,),.10,'y',1.15,'roof',.16,.14,'timber',.82,(0,1,2,3),0,.6,True,(),True); h.chimney(-2.1,1.2,A[3]+.3,A[3]+1.6,.36); h.chimney(2.1,1.0,B[3]+.2,B[3]+1.4,.34); low_wall(h,[(.55,-1.80),(-1.0,-1.84)]); low_wall(h,[(-1.7,-1.84),(-2.85,-1.82),(-2.88,1.7)]); path(h,[(-1.35,-1.85),(-.65,-1.0),(-.35,-.22)],.16); beds(h,-2.65,-1.75,-1.55,-.55,3); tree(h,.12,-1.05,1.35,.45,'bloom'); [lotus(h,x,-.25,.15) for x in(-2.2,-1.5,.3)]; h.ivy(B[0][3],.6,2.4,.5,8); h.ivy(A[0][3],.8,2.4,.5,9); h.ivy(B[0][1],1.8,2.4,.7,10); h.lamp(B[0][0],1.36,1.3); lotus(h,2.62,-1.50,.18); h.done()
h,X,Y=begin('home',3,2,1); A=wing(h,-1.15,1.15,-1.25,1.60,'sand',1.50,(1.2,),.12,'y',1.35,'roof',.18,.16,'timber',1.15,(0,1,2,3),0,.6,True,(),True); B=wing(h,-2.70,-1.15,-.55,1.45,'stone',1.38,(),0,'x',1.0,'slate',.16,.14,'timber',None,(0,2,3),0,.6,True,(-1.95,)); C=wing(h,1.15,2.70,-.55,1.45,'plaster',1.38,(),0,'x',1.0,'slate',.16,.14,'timber',None,(0,1,2),0,.6,True,(1.95,)); h.chimney(-2.35,.9,B[3]+.2,B[3]+1.35,.34); h.chimney(2.35,.9,C[3]+.2,C[3]+1.35,.34); low_wall(h,[(-.55,-1.86),(-2.88,-1.86),(-2.88,-.4)]); low_wall(h,[(.55,-1.86),(2.88,-1.86),(2.88,-.4)]); path(h,[(0,-1.9),(0,-1.5)],.17); beds(h,-2.6,-1.35,-1.55,-.9,2,'flower'); beds(h,1.35,2.6,-1.55,-.9,2); h.ivy(A[0][1],.5,2.5,.4,7); h.ivy(B[0][3],1.0,1.7,.6,8); h.ivy(A[0][2],1.0,2.6,.8,10); h.lamp(A[0][0],.55,1.35); [lotus(h,x,-1.45,.16) for x in(-.95,.95)]; h.done()
h,X,Y=begin('home',2,3,0); A=wing(h,-1.70,1.70,.55,2.45,'stone',1.42,(1.12,),.10,'x',1.25,'roof',.20,.16,'timber',2.45,(0,1,2,3),0,.6,True,(.75,)); B=wing(h,-1.72,-.15,-1.55,.65,'sand',1.42,(1.12,),.10,'y',1.05,'roof',.16,.14,'timber',.78,(0,1,3),0,.6,True,(),True); h.chimney(1.3,1.9,A[3]+.3,A[3]+1.65,.36); h.chimney(-1.35,-.2,B[3]+.2,B[3]+1.3,.32,'stone'); low_wall(h,[(.15,-2.84),(-1.88,-2.86),(-1.88,-1.6)]); low_wall(h,[(.85,-2.84),(1.88,-2.86),(1.88,.5)]); path(h,[(.5,-2.85),(.55,-1.0),(.78,.30)],.16); beds(h,-1.7,-.25,-2.55,-1.95,2); beds(h,1.05,1.72,-2.4,-1.2,3); tree(h,1.35,-.45,1.4,.46,'bloom'); h.ivy(A[0][1],1.2,2.4,.6,10); h.ivy(B[0][3],1.0,2.2,.6,9); h.ivy(A[0][2],1.4,2.4,1.2,12); lotus(h,.2,.32,.16); lotus(h,1.45,.32,.16); h.done()
h,X,Y=begin('home',3,3,0); A=wing(h,-2.60,2.60,.75,2.65,'stone',1.45,(1.18,),.10,'x',1.35,'roof',.22,.18,'timber',2.6,(0,1,2,3),0,.6,True,(-1.7,0,1.7)); B=wing(h,-2.65,-1.0,-1.75,.85,'sand',1.45,(1.18,),.10,'y',1.10,'roof',.16,.14,'timber',.82,(0,1,3),0,.6,True,(),True); C=wing(h,1.20,2.62,-.95,.85,'plank',1.30,(),0,'y',.95,'slate',.16,.14,'plank',.7,(0,1,3),0,.5); h.chimney(-2.1,2.0,A[3]+.4,A[3]+1.8,.38); h.chimney(2.1,2.0,A[3]+.4,A[3]+1.75,.38); h.chimney(-2.3,-.3,B[3]+.2,B[3]+1.35,.32,'stone'); low_wall(h,[(-.35,-2.86),(-2.88,-2.86),(-2.88,-1.7)]); low_wall(h,[(.45,-2.86),(2.88,-2.86),(2.88,-.9)]); path(h,[(.05,-2.9),(.05,.45)],.18); beds(h,-2.6,-1.2,-2.55,-2.0,2); beds(h,1.2,2.65,-2.55,-1.35,4); tree(h,.95,-.15,1.55,.52,'bloom'); h.ivy(A[0][3],1.0,2.6,.6,10); h.ivy(A[0][2],2.6,2.6,2.0,18); h.ivy(B[0][3],1.4,2.4,.8,11); h.ivy(A[0][1],1.2,2.6,.6,10); [lotus(h,x,.45,.17) for x in(-.65,.75)]; line_of_wash(h,(-.75,-1.9),(-.75,-.4),1.15); h.barrel(1.0,-1.1,.15,.36); h.done()
h,X,Y=begin('home',3,3,1); A=wing(h,-2.55,.60,.65,2.60,'sand',1.50,(1.18,),.10,'x',1.30,'roof',.20,.16,'timber',1.55,(0,1,2,3),0,.6,True,(-1.75,-.2),True); T2=h.stone_box(.55,2.05,.95,2.45,0,3.6,'sand',4,'stone'); T3=h.timber_box(.47,2.13,.87,2.53,3.6,4.7,.75); h.spire(1.3,1.7,.86,4.7,6.9,4,.18,'slate'); [h.window(T2[k],.75,v,.34,.52,False) for k in(0,1) for v in(.7,2.2)]; [h.window(T3[k],.83,.36,.36,.5,True) for k in range(4)]; C=wing(h,-2.60,-1.10,-1.35,.70,'stone',1.40,(),0,'y',1.0,'slate',.16,.14,'timber',.75,(0,1,3),0,.6); h.shed(T2[1],.2,1.4,1.2,1.65,.66,'roof',True); h.logs(2.45,1.55,0,.9,3,.10,'y'); h.chimney(-2.1,2.1,A[3]+.3,A[3]+1.65,.36); low_wall(h,[(.05,-2.86),(-2.88,-2.86),(-2.88,-1.3)]); low_wall(h,[(.85,-2.86),(2.88,-2.86),(2.88,.8)]); path(h,[(.45,-2.9),(.1,-1.0),(-.95,.35)],.17); beds(h,-2.6,-.6,-2.5,-1.75,2,'flower'); tree(h,1.75,-1.3,1.75,.62); beds(h,.9,2.6,.05,.55,1); h.ivy(T2[0],.25,3.2,.25,8); h.ivy(A[0][2],1.6,2.6,1.3,14); h.ivy(C[0][3],1.0,1.7,.6,9); [h.block((x,-1.35,0),(.18,.40,.22),'timber') for x in(1.0,2.5)]; lotus(h,-.75,.35,.17); lotus(h,2.55,-2.4,.2); h.done()

# ===== hut: low houses alone in the grass, under straw or boards
def hut(h,x0,x1,y0,y1,wall='plank',g=1.35,axis='x',rise=1.15,roof='hay',door=.7,see=(0,1,3),**k): return wing(h,x0,x1,y0,y1,wall,g,(),0,axis,rise,roof,.26,.20,'plank' if wall in('plank','log') else 'timber',door,see,0,.3,wall not in('log',),(),False,**k)
h,X,Y=begin('hut',1,1,0); W,T,G,t=hut(h,-.66,.66,-.42,.74,'plank',1.22,'y',1.05,'hay',.66,(1,3)); h.chimney(.36,.40,t+.1,t+1.15,.28,'stone'); lotus(h,-.74,-.60,.16); h.barrel(.70,-.62,.13,.32); h.logs(-.80,.3,0,.6,2,.07,'y'); h.done()
h,X,Y=begin('hut',1,1,1); W,T,G,t=hut(h,-.70,.66,-.40,.76,'stone',1.18,'x',1.0,'roof',.95,(0,1,3)); h.chimney(-.42,.42,t+.1,t+1.15,.30,'stone'); h.ivy(W[3],.6,1.4,.4,5); h.fence([(-.90,-.88),(.05,-.90)],.36); lotus(h,-.66,-.66,.14); basket(h,.72,-.66,.12,'gold'); h.done()
h,X,Y=begin('hut',2,1,0); W,T,G,t=hut(h,-1.55,.55,-.45,.80,'log',1.25,'x',1.10,'hay',1.25); h.shed(W[1],.05,1.2,.82,1.20,.74,'hay',True); h.logs(.98,.22,0,.85,3,.09,'y'); h.chimney(-1.10,.42,t+.1,t+1.2,.32,'stone'); h.limb([(1.45,-.55,0),(1.45,-.55,.28)],[.17,.15],'plank',8); h.bar((1.45,-.55,.28),(1.62,-.62,.62),.018); lotus(h,-1.65,-.66,.17); h.fence([(-1.88,-.90),(-.65,-.90)],.36); h.done()
h,X,Y=begin('hut',1,2,0); W,T,G,t=hut(h,-.72,.70,-.05,1.55,'plank',1.28,'y',1.10,'hay',.70,(1,2,3)); h.chimney(.36,1.0,t+.1,t+1.2,.30,'stone'); h.fence([(-.28,-1.86),(-.90,-1.86),(-.90,1.5)],.36); h.fence([(.28,-1.86),(.90,-1.86),(.90,-.2)],.36); path(h,[(0,-1.85),(0,-.2)],.12); beds(h,-.78,-.25,-1.65,-.50,3); beds(h,.28,.78,-1.65,-.80,2,'cabbage'); lotus(h,.66,-.30,.14); h.done()
h,X,Y=begin('hut',2,2,0); W,T,G,t=hut(h,-1.45,1.05,-.15,1.45,'plaster',1.35,'x',1.35,'hay',1.35,(0,1,2,3)); h.chimney(-1.0,.95,t+.2,t+1.5,.36,'stone'); h.fence([(-.45,-1.86),(-1.88,-1.86),(-1.88,1.6)],.40); h.fence([(.35,-1.86),(1.88,-1.86),(1.88,1.6)],.40); path(h,[(-.05,-1.88),(-.1,-.35)],.15); beds(h,-1.65,-.55,-1.6,-.65,3); tree(h,1.35,-.95,1.25,.42,'bloom'); h.ivy(W[3],.8,1.5,.5,7); lotus(h,.55,-.40,.16); h.logs(1.50,.7,0,.9,3,.09,'y'); h.done()
h,X,Y=begin('hut',3,2,0); W,T,G,t=hut(h,-2.50,.55,-.05,1.60,'stone',1.30,'x',1.35,'hay',1.65,(0,1,2,3)); B=hut(h,1.05,2.45,.35,1.65,'plank',1.15,'y',.95,'hay',.7,(1,2)); h.chimney(-2.05,1.05,t+.2,t+1.5,.36,'stone'); h.fence([(-1.25,-1.86),(-2.86,-1.86),(-2.86,1.6)],.40); h.fence([(-.45,-1.86),(2.86,-1.86),(2.86,1.6)],.40); path(h,[(-.85,-1.88),(-.85,-.25)],.15); beds(h,-2.6,-1.35,-1.6,-.6,3); h.fence([(.55,-1.8),(.55,-.15)],.36); [h.solid((x,y,.30),(.36,.36,.42),'hay',lambda d:.65+.4*d.z,ICO2,.12) for x,y in((2.35,-.35),(1.85,-.05))]; h.barrel(.85,-.25,.15,.36); h.ivy(W[3],.8,1.5,.5,7); lotus(h,-2.35,-.32,.16); h.done()
h,X,Y=begin('hut',2,3,0); W,T,G,t=hut(h,-1.55,1.25,.75,2.40,'log',1.32,'x',1.35,'hay',1.70,(0,1,2,3)); B=hut(h,-1.65,-.35,-1.15,.35,'plank',1.12,'y',.90,'hay',.65,(1,3)); h.chimney(.85,1.85,t+.2,t+1.5,.36,'stone'); h.fence([(.05,-2.86),(-1.88,-2.86),(-1.88,2.4)],.40); h.fence([(.80,-2.86),(1.88,-2.86),(1.88,2.4)],.40); path(h,[(.42,-2.88),(.45,-.6),(.15,.55)],.15); beds(h,-1.65,-.25,-2.6,-1.5,3); beds(h,.95,1.70,-2.5,-.9,4,'cabbage'); tree(h,1.35,.05,1.2,.38); h.logs(1.60,1.6,0,1.0,3,.09,'y'); h.ivy(W[3],.8,1.4,.5,6); h.done()
h,X,Y=begin('hut',3,3,0); W,T,G,t=hut(h,-2.45,1.05,.85,2.55,'plaster',1.38,'x',1.45,'hay',1.95,(0,1,2,3)); B=hut(h,-2.55,-1.15,-1.35,.45,'plank',1.18,'y',.95,'hay',.7,(1,3)); C=hut(h,1.45,2.65,.55,2.45,'log',1.18,'y',.95,'hay',.6,(1,)); h.chimney(-1.95,2.0,t+.3,t+1.6,.38,'stone'); h.fence([(-.35,-2.86),(-2.86,-2.86),(-2.86,2.6)],.40); h.fence([(.45,-2.86),(2.86,-2.86),(2.86,2.6)],.40); path(h,[(.05,-2.88),(.0,-.8),(-.4,.65)],.17); beds(h,-2.6,-.7,-2.6,-1.75,3); h.fence([(1.05,-2.8),(1.05,-.7),(2.8,-.7)],.40); [h.solid((x,y,.32),(.40,.40,.46),'hay',lambda d:.65+.4*d.z,ICO2,.12) for x,y in((2.25,-1.25),(1.65,-1.05))]
for k in range(10): a=TAU*k/10; h.block((-.75+.30*math.cos(a),-.55+.30*math.sin(a),0),(.17,.18,.32),'stone',a,R.uniform(.85,1.05))
tree(h,.75,.05,1.5,.50,'bloom'); h.ivy(W[3],.9,1.6,.6,8); h.barrel(1.15,.85,.15,.36); lotus(h,-.95,.62,.17); h.done()

# ===== shore: houses on posts at the edge of the water
D=.58
def on_deck(h,x0,x1,y0,y1,ground='plank',g=1.30,ups=(),axis='y',rise=1.0,roof='roof',door=None,see=(0,1,2,3),dorm=()): return wing(h,x0,x1,y0,y1,ground,g,ups,.09,axis,rise,roof,.18,.16,'plank' if ground=='plank' and not ups else 'timber',door,see,D,.5,True,dorm)
def net(h,x0,x1,y,z): [h.bar((x,y,z),(x,y,z+.95),.024) for x in(x0,x1)]; h.bar((x0,y,z+.92),(x1,y,z+.92),.02); h.cloth((x0+.04,y-.01,z+.92),(x1-.04,y-.01,z+.92),.62,'sand',.18,.8,(0,-1,.2),4); [h.solid((x0+.1+(x1-x0-.2)*i/3,y-.03,z+.92),.035,'cloth') for i in range(4)]
h,X,Y=begin('shore',1,1,0); stilts(h,-.90,.90,-.50,.90,D); W,T,G,t=on_deck(h,-.66,.62,-.10,.80,'plank',1.28,(),'y',1.0,'roof',.64,(1,3)); steps(h,.0,-.92,D,.6,3,.44); rail(h,[(-.86,-.46),(-.34,-.46)],D); rail(h,[(.34,-.46),(.86,-.46),(.86,.2)],D); h.chimney(.34,.45,t+.1,t+1.1,.27,'stone'); basket(h,-.66,-.74,.12,'slate'); h.done()
h,X,Y=begin('shore',2,1,0); stilts(h,-1.88,1.88,-.50,.90,D); W,T,G,t=on_deck(h,-1.55,.35,-.15,.80,'plank',1.28,(1.0,),'x',.95,'roof',1.35,(0,1,2,3)); steps(h,-.15,-.92,D,.62,3,.44); rail(h,[(-1.84,-.46),(-.52,-.46)],D); rail(h,[(.22,-.46),(1.84,-.46),(1.84,.86)],D); net(h,.75,1.65,.35,D); h.chimney(-1.15,.45,t+.1,t+1.15,.30,'stone'); h.done()
h,X,Y=begin('shore',1,2,0); stilts(h,-.90,.90,-1.30,1.88,D); W,T,G,t=on_deck(h,-.68,.62,-.45,1.60,'stone' if False else 'plank',1.30,(1.02,),'y',1.0,'roof',.64,(0,1,2,3)); steps(h,0,-1.86,D,.64,4,.60); rail(h,[(-.86,-.5),(-.86,-1.26),(-.36,-1.26)],D); rail(h,[(.36,-1.26),(.86,-1.26),(.86,-.5)],D); h.chimney(.32,.9,t+.1,t+1.2,.30,'stone'); h.barrel(-.66,-1.58,.14,.34); h.ivy(W[3],.8,1.5,.5,5); h.done()
h,X,Y=begin('shore',2,2,0); stilts(h,-1.88,1.88,-1.15,1.88,D); W,T,G,t=on_deck(h,-1.60,.35,-.30,1.65,'plank',1.32,(1.10,),'y',1.20,'roof',.95,(0,1,2,3)); B=on_deck(h,.35,1.55,.35,1.65,'plank',1.15,(),'x',.85,'slate',None,(0,1,2)); steps(h,-.65,-1.74,D,.7,4,.62); rail(h,[(-1.84,-.3),(-1.84,-1.10),(-1.06,-1.10)],D); rail(h,[(-.24,-1.10),(1.84,-1.10),(1.84,.9)],D); net(h,.72,1.62,-.35,D); h.chimney(-1.2,1.0,t+.2,t+1.35,.34,'stone'); h.ivy(W[3],1.2,1.9,.6,7); h.barrel(-1.55,-1.45,.15,.36); h.barrel(-1.75,-1.70,.11,.28); h.done()
h,X,Y=begin('shore',3,2,0); stilts(h,-2.88,2.88,-1.10,1.88,D); A=on_deck(h,-2.55,-.60,-.35,1.65,'plank',1.32,(1.10,),'y',1.15,'roof',.95,(0,1,2,3)); B=on_deck(h,.55,2.50,-.05,1.65,'timber',1.32,(),'x',1.05,'slate',.7,(0,1,2,3),(1.5,)); h.shed(A[0][1],.7,1.9,.95,1.30,1.1,'plank',False); steps(h,-.02,-1.70,D,.85,4,.62); rail(h,[(-2.84,-.3),(-2.84,-1.06),(-.50,-1.06)],D); rail(h,[(.46,-1.06),(2.84,-1.06),(2.84,.9)],D); net(h,-.38,.36,.95,D); h.chimney(-2.1,1.0,A[3]+.2,A[3]+1.3,.34,'stone'); h.chimney(2.1,1.1,B[3]+.2,B[3]+1.25,.32,'stone'); h.barrel(-.85,-1.55,.15,.36); lotus(h,2.5,-1.5,.2); h.done()
h,X,Y=begin('shore',2,3,0); stilts(h,-1.88,1.88,-1.75,2.88,D); A=on_deck(h,-1.60,1.45,.75,2.60,'plank',1.35,(1.12,),'x',1.20,'roof',2.1,(0,1,2,3),(.0,)); B=on_deck(h,-1.62,-.30,-1.00,.80,'timber',1.30,(),'y',.95,'slate',.66,(0,1,3)); steps(h,.65,-2.35,D,.8,4,.64); rail(h,[(-1.84,-.9),(-1.84,-1.70),(.18,-1.70)],D); rail(h,[(1.12,-1.70),(1.84,-1.70),(1.84,.8)],D); net(h,.55,1.55,-.35,D); h.chimney(1.0,2.0,A[3]+.3,A[3]+1.5,.34,'stone'); h.barrel(1.55,-2.15,.15,.36); h.ivy(A[0][3],1.0,2.0,.6,8); h.done()
h,X,Y=begin('shore',3,3,0); stilts(h,-2.88,2.88,-1.75,2.88,D); A=on_deck(h,-2.60,.55,.85,2.60,'plank',1.35,(1.15,),'x',1.25,'roof',2.2,(0,1,2,3),(-1.7,-.3)); B=on_deck(h,-2.62,-1.10,-1.00,.90,'timber',1.32,(1.05,),'y',1.05,'slate',.75,(0,1,3)); C=on_deck(h,1.15,2.55,.15,2.55,'plank',1.25,(),'y',.95,'slate',.7,(0,1,2,3)); steps(h,.25,-2.35,D,.95,4,.64); rail(h,[(-2.84,-.9),(-2.84,-1.70),(-.30,-1.70)],D); rail(h,[(.80,-1.70),(2.84,-1.70),(2.84,.9)],D); net(h,1.35,2.5,-.75,D); net(h,-.55,.45,-.05,D); h.chimney(-2.1,2.0,A[3]+.3,A[3]+1.55,.36,'stone'); h.chimney(2.2,1.8,C[3]+.2,C[3]+1.2,.30,'stone'); lotus(h,2.4,-2.3,.22); h.barrel(-.55,-2.05,.15,.36); h.barrel(-.80,-2.25,.12,.30); h.ivy(A[0][3],1.0,2.2,.6,9); h.done()

# ===== belfry: roads on every side turn a house into the bell house of its street
def belfry(h,x,y,r,t,top,spire):
    T=h.stone_box(x-r,x+r,y-r,y+r,0,t,'sand',4,'stone'); B=h.sides(x-r-.05,x+r+.05,y-r-.05,y+r+.05,t)
    for w in B: h.sheet(w,top,'plaster',(.9,1.0),2); h.slab(w,-.03,w.L+.03,-.06,.06,0,.09,'stone',1.05); h.slab(w,-.03,w.L+.03,top-.10,top,0,.09,'stone',1.05); u=w.L/2; h.slab(w,u-.23,u+.23,.16,top-.20,0,.04,'stone',.95); h.quad([w.at(u-.16,.20,.05),w.at(u+.16,.20,.05),w.at(u+.16,top-.26,.05),w.at(u-.16,top-.26,.05)],'glass',.7,w.n,.5); h.solid(w.at(u,top*.5,.02),(.12,.12,.13),'gold',lambda d:.7+.35*d.z)
    h.spire(x,y,r+.05,t+top,t+top+spire,4,.12,'roof',None,.0); [h.window(T[k],r,v,.26,.52,False,False,False,'stone') for k in(0,1,3) for v in((1.75,) if t<3.6 else(1.75,2.9))]; return T
h,X,Y=begin('belfry',2,2,0); W,T,G,t=wing(h,-.95,1.65,-.85,1.55,'stone',1.75,(),0,'y',1.75,'slate',.18,.16,'plaster',1.30,(1,3),0,.3,False,(),True,False); B=belfry(h,-1.18,-.75,.52,3.5,.95,2.2); h.window(G[0],1.3,.35,.42,.62,False,False,False,'stone'); path(h,[(.35,-1.9),(.35,-1.1)],.18); h.ivy(B[3],.5,3.2,.4,9); h.ivy(W[1],1.4,2.0,.7,9); h.ivy(B[0],.15,2.4,.12,4); [lotus(h,x,-1.25,.18) for x in(-.35,1.35)]; low_wall(h,[(1.88,-1.0),(1.88,1.86),(-1.0,1.88)]); tree(h,-1.42,1.25,1.15,.36); h.done()
h,X,Y=begin('belfry',3,3,0); W,T,G,t=wing(h,-1.30,1.75,-1.35,2.45,'stone',2.0,(),0,'y',2.1,'slate',.20,.18,'plaster',1.52,(1,3),0,.3,False,(),True,False); B=belfry(h,-1.62,-1.30,.62,4.2,1.1,2.7); A=wing(h,1.70,2.72,.2,2.1,'plaster',1.35,(),0,'x',.8,'roof',.14,.12,'timber',None,(0,1,2)); h.window(G[0],1.52,.45,.50,.75,False,False,False,'stone'); path(h,[(.22,-2.9),(.22,-1.6)],.2); h.ivy(B[3],.6,3.8,.5,12); h.ivy(W[1],1.0,2.4,.7,9); h.ivy(W[3],2.4,2.2,.9,12); [lotus(h,x,-1.75,.22) for x in(-.55,1.0,1.7)]; low_wall(h,[(.75,-2.86),(2.88,-2.86),(2.88,2.86),(-2.88,2.86),(-2.88,-2.86),(-.35,-2.86)]); tree(h,-2.3,1.6,1.7,.58,'bloom'); tree(h,2.2,-1.6,1.45,.46); beds(h,-2.6,-.9,-2.55,-2.2,1,'flower'); h.done()

# ===== mill: a tower mill for a home between the fields; the sails are a mesh of their own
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
h,X,Y=begin('mill',2,2,0); mill(h,-.35,.35,1.10,3.1); h.fence([(-.4,-1.86),(-1.88,-1.86),(-1.88,1.5)],.40); h.fence([(.4,-1.86),(1.88,-1.86)],.40); path(h,[(0,-1.88),(-.3,-.9)],.16); sack(h,.62,-1.05,.16); sack(h,.85,-.88,.15,'hay'); sack(h,.72,-.98,.12); A=wing(h,.75,1.80,.45,1.75,'plank',1.15,(),0,'y',.75,'hay',.14,.12,'plank',None,(0,1,2)); lotus(h,-1.45,-1.35,.2); beds(h,-1.7,-1.35,-.9,.9,1,'cabbage'); h.done()
h,X,Y=begin('mill',3,3,0); mill(h,-.95,.65,1.40,3.7); A=wing(h,.65,2.60,.85,2.55,'plaster',1.38,(),0,'x',1.15,'hay',.20,.18,'timber',1.0,(0,1,2)); h.chimney(2.2,2.0,A[3]+.2,A[3]+1.3,.34,'stone'); h.fence([(-.5,-2.86),(-2.86,-2.86),(-2.86,2.4)],.40); h.fence([(.4,-2.86),(2.86,-2.86),(2.86,2.4)],.40); path(h,[(0,-2.88),(-.8,-1.0)],.17); path(h,[(-.2,-1.9),(1.6,.55)],.15); beds(h,1.2,2.6,-2.55,-1.0,4,'cabbage'); [h.solid((x,y,.32),(.40,.40,.46),'hay',lambda d:.65+.4*d.z,ICO2,.12) for x,y in((-2.3,-1.2),(-2.35,-.55))]; [sack(h,x,y,.17,c) for x,y,c in((.35,-.75,'sand'),(.62,-.60,'hay'),(.50,-.42,'sand'))]; tree(h,2.2,-.25,1.25,.38,'bloom'); h.done()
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
h.quad([Vector((.09,.012,.58)),Vector((-.70,.012,.62)),Vector((-.10,.012,1.25)),Vector((.09,.012,1.66))],'plaster',1.06,Vector((0,-1,.3)),.5); h.quad([Vector((.17,.0,.55)),Vector((.92,0,.36)),Vector((.17,0,1.50)),Vector((.17,0,1.45))],'cloth',1.04,Vector((0,-1,.3)),.5); h.face([Vector((.12,0,1.75)),Vector((-.16,0,1.82)),Vector((.12,0,1.90))],'gold',1.05,Vector((0,-1,.2)),[.1,.9,.1],1); h.done()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/homes.glb'),export_materials='NONE')
for k,v in TOPS.items(): print('	"%s": [%s],'%(k,', '.join('Vector3(%s, %s, %s)'%t for t in v)))
