"""Walls, beams, roofs, ivy and small goods for every building of the painted look. Used by houses.py and homes.py.
One cell is 2 units, the front looks towards -Y. dabs.start(seed) must run before the first shape."""
import bpy, math, os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import dabs; from dabs import *
# roof and shutter take the colour of each house in the game
Shape.colors=['roof','plaster','timber','stone','slate','glass','shutter','door','plank','leaf','bloom','gold','sand','iron','cloth','hay','magic']   # magic glows by itself, few things may use it
Z=Vector((0,0,1)); TOPS={}
class Side:
    """one wall seen from outside: u runs to the right, v up, o out of the wall"""
    def __init__(s,o,d,length,z0): s.o,s.d,s.L,s.z=Vector((*o,0)),Vector((*d,0)).normalized(),length,z0; s.n=Vector((s.d.y,-s.d.x,0))
    def at(s,u,v,o=0): return s.o+s.d*u+s.n*o+Z*(s.z+v)
class House(Shape):
    def quad(s,p,color,light=1,norm=None,rnd=None,moves=0.0):
        n=norm or (p[1]-p[0]).cross(p[2]-p[0]); s.face(p,color,light,n,R.random() if rnd is None else rnd,moves)
    def slab(s,w,u0,u1,v0,v1,o0,o1,color,light=1):
        """a box standing out of a wall"""
        a=w.at; l=light*R.uniform(.93,1.03); r=R.random(); e=min(o1-o0,v1-v0,u1-u0)*.42
        if e>.02:
            # thick enough to see its edges: they are worn round
            f=lambda p,li,n:s.face([a(*q) for q in p],color,li,n,r); n,d=w.n,w.d; U=(u0+e,u1-e); V=(v0+e,v1-e); O=o1-e
            f([(U[0],V[0],o1),(U[1],V[0],o1),(U[1],V[1],o1),(U[0],V[1],o1)],l,n); f([(U[0],v1,o0),(U[1],v1,o0),(U[1],v1,O),(U[0],v1,O)],l*1.03,Z); f([(U[0],v0,o0),(U[1],v0,o0),(U[1],v0,O),(U[0],v0,O)],l*.55,-Z)
            f([(U[0],v1,O),(U[1],v1,O),(U[1],V[1],o1),(U[0],V[1],o1)],l*1.08,[Z,Z,n,n]); f([(U[0],v0,O),(U[1],v0,O),(U[1],V[0],o1),(U[0],V[0],o1)],[l*.6,l*.6,l,l],[-Z,-Z,n,n])
            for x,X,m in((u0,U[0],-1),(u1,U[1],1)):
                f([(x,V[0],o0),(x,V[0],O),(x,V[1],O),(x,V[1],o0)],l*.9,d*m); f([(x,V[0],O),(X,V[0],o1),(X,V[1],o1),(x,V[1],O)],l*.98,[d*m,n,n,d*m]); f([(x,V[1],o0),(x,V[1],O),(X,v1,O),(X,v1,o0)],l*.98,[d*m,d*m,Z,Z])
                f([(x,V[1],O),(X,V[1],o1),(X,v1,O)],l*1.04,[d*m,n,Z]); f([(x,V[0],O),(X,V[0],o1),(X,v0,O)],l*.8,[d*m,n,-Z]); f([(x,V[0],o0),(x,V[0],O),(X,v0,O),(X,v0,o0)],l*.7,[d*m,d*m,-Z,-Z])
            return
        s.quad([a(u0,v0,o1),a(u1,v0,o1),a(u1,v1,o1),a(u0,v1,o1)],color,l,w.n,r); s.quad([a(u0,v1,o0),a(u1,v1,o0),a(u1,v1,o1),a(u0,v1,o1)],color,l,Z,r); s.quad([a(u0,v0,o0),a(u1,v0,o0),a(u1,v0,o1),a(u0,v0,o1)],color,l*.55,-Z,r)
        s.quad([a(u0,v0,o0),a(u0,v0,o1),a(u0,v1,o1),a(u0,v1,o0)],color,l*.9,-w.d,r); s.quad([a(u1,v0,o0),a(u1,v0,o1),a(u1,v1,o1),a(u1,v1,o0)],color,l*.9,w.d,r)
    def beam(s,w,a,b,t=.10,o=.045,color='timber',light=1):
        """a hand-cut timber from a to b on a wall"""
        a,b=Vector(a),Vector(b); d=(b-a).normalized(); k=Vector((-d.y,d.x))*t/2; j=lambda:R.uniform(.85,1.12); r=R.random(); l=light*R.uniform(.88,1.04)
        q=[a-k*j(),b-k*j(),b+k*j(),a+k*j()]; f=[w.at(p.x,p.y,o) for p in q]; g=[w.at(p.x,p.y,-.02) for p in q]
        s.quad(f,color,l,w.n,r)
        for i,m in((0,-1),(2,1)): n=(w.d*k.x+Z*k.y)*m; s.quad([f[i],f[i+1],g[i+1],g[i]],color,l*(.75 if n.z<0 else 1),n,r)
    def bar(s,a,b,t=.05,color='timber',light=1,n=4):
        """a free standing pole"""
        s.limb([a,b],[t,t*.92],color,n,light*R.uniform(.9,1.05))
    def block(s,c,size,color,turn=0,light=1):
        """a box resting on c"""
        if s.soft: return s.soft_block(c,size,color,turn,light)
        x,y,h=size[0]/2,size[1]/2,size[2]; m=Matrix.Rotation(turn,3,'Z'); c=Vector(c); p=lambda i,j,k:c+m@Vector((i*x,j*y,k*h)); r=R.random()
        for n,q,l in(((0,-1,0),[(-1,-1,0),(1,-1,0),(1,-1,1),(-1,-1,1)],.95),((1,0,0),[(1,-1,0),(1,1,0),(1,1,1),(1,-1,1)],.9),((0,1,0),[(1,1,0),(-1,1,0),(-1,1,1),(1,1,1)],.9),((-1,0,0),[(-1,1,0),(-1,-1,0),(-1,-1,1),(-1,1,1)],.9),((0,0,1),[(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)],1.0)): s.quad([p(*v) for v in q],color,l*light,m@Vector(n),r)
    def soft_block(s,c,size,color,turn=0,light=1):
        """a box with worn, round edges: every edge is a strip that takes its light from both sides"""
        x,y,h=size[0]/2,size[1]/2,size[2]; e=min(.045,min(size)*.24); m=Matrix.Rotation(turn,3,'Z'); c=Vector(c); r=R.random(); p=lambda i,j,k:c+m@Vector((i,j,k)); a,b,t=x-e,y-e,h-e; q=lambda pts,l,n:s.face([p(*v) for v in pts],color,l,[m@Vector(v) for v in n],r); up=(0,0,1); lo,hi=.86*light,1.0*light
        S=[((0,-1,0),(-a,-y),(a,-y)),((1,0,0),(x,-b),(x,b)),((0,1,0),(a,y),(-a,y)),((-1,0,0),(-x,b),(-x,-b))]; T=[(-a,-b),(a,-b),(a,b),(-a,b)]
        q([(*v,h) for v in T],hi*1.02,[up]*4)
        for k,(n,u,v) in enumerate(S):
            n2,u2,_=S[(k+1)%4]; q([(*u,0),(*v,0),(*v,t),(*u,t)],[lo,lo,hi*.95,hi*.95],[n]*4); q([(*u,t),(*v,t),(*T[(k+1)%4],h),(*T[k],h)],[hi*.98,hi*.98,hi*1.12,hi*1.12],[n,n,up,up])
            q([(*v,0),(*u2,0),(*u2,t),(*v,t)],[lo,lo,hi*1.04,hi*1.04],[n,n2,n2,n]); q([(*v,t),(*u2,t),(*T[(k+1)%4],h)],hi*1.06,[n,n2,up])
    # ---- walls
    def sides(s,x0,x1,y0,y1,z): return [Side((x0,y0),(1,0),x1-x0,z),Side((x1,y0),(0,1),y1-y0,z),Side((x1,y1),(-1,0),x1-x0,z),Side((x0,y1),(0,-1),y1-y0,z)]
    def sheet(s,w,h,color,light=(.80,1.0),n=4):
        """a plain wall, a little darker towards the ground"""
        for i in range(n):
            a,b=h*i/n,h*(i+1)/n; l=lambda v:light[0]+(light[1]-light[0])*min(1,v/h*1.5); s.quad([w.at(0,a),w.at(w.L,a),w.at(w.L,b),w.at(0,b)],color,[l(a),l(a),l(b),l(b)],w.n,.5)
    def stones(s,w,h,color='stone',count=5,v0=0,size=1.0):
        """single stones that stand out of a wall"""
        for i in range(int(count*w.L*h)):
            a,b=R.uniform(.20,.38)*size,R.uniform(.12,.19)*size; u,v=R.uniform(.02,max(.03,w.L-a-.02)),v0+round(R.uniform(0,max(0,h-b))/.17)*.17
            if v+b<=v0+h: j=lambda:R.uniform(-.015,.015); q=[(u+j(),v+j()),(u+a+j(),v+j()),(u+a+j(),v+b+j()),(u+j(),v+b+j())]; s.quad([w.at(x,y,.022) for x,y in q],color,R.choice([.74,.84,.95,1.06]),w.n)
    def corners(s,w,h,color='sand'):
        for i in range(int(h/.24)):
            for e in(0,1): a=.34 if (i+e)%2 else .22; s.slab(w,0-.03 if e==0 else w.L-a,a if e==0 else w.L+.03,i*.24+.01,i*.24+.225,0,.035,color,R.uniform(.86,1.05))
    def stone_box(s,x0,x1,y0,y1,z0,z1,color='stone',count=5,quoins=None,taper=0):
        W=s.sides(x0,x1,y0,y1,z0)
        for w in W:
            s.sheet(w,z1-z0,color,(.70,.92)); s.stones(w,z1-z0,color,count)
            if quoins: s.corners(w,z1-z0,quoins)
        return W
    def timber_box(s,x0,x1,y0,y1,z0,z1,bay=.85,rail=.5,brace=(0,1,2,3),t=.10,fill='plaster'):
        """white plaster in a wooden frame"""
        W=s.sides(x0,x1,y0,y1,z0); h=z1-z0
        for k,w in enumerate(W):
            s.sheet(w,h,fill,(.84,1.0)); n=max(2,round(w.L/bay)); st=w.L/n
            for i in range(n+1): u=min(max(i*st,t*.45),w.L-t*.45); s.beam(w,(u,0),(u+R.uniform(-.015,.015),h),t if i in(0,n) else t*.8)
            for v in(t*.5,h-t*.5): s.beam(w,(0,v),(w.L,v),t,.055)
            if rail: s.beam(w,(0,h*rail),(w.L,h*rail+R.uniform(-.02,.02)),t*.75,.038)
            if k in brace:
                s.beam(w,(.06,h*rail),(st-.04,.08),t*.7,.034); s.beam(w,(w.L-.06,h*rail),(w.L-st+.04,.08),t*.7,.034)
        return W
    def plank_box(s,x0,x1,y0,y1,z0,z1,color='plank',step=.19):
        W=s.sides(x0,x1,y0,y1,z0); h=z1-z0
        for w in W:
            n=max(3,round(w.L/step))
            for i in range(n):
                a,b=w.L*i/n,w.L*(i+1)/n; l=R.choice([.72,.80,.88,.96]); s.quad([w.at(a,0),w.at(b-.012,0),w.at(b-.012,h),w.at(a,h)],color,[l*.8,l*.8,l,l],w.n)
                s.quad([w.at(b-.012,0,-.01),w.at(b,0,-.01),w.at(b,h,-.01),w.at(b-.012,h,-.01)],color,.35,w.n)
            for u in(.05,w.L-.05): s.beam(w,(u,0),(u,h),.12,.04)
            s.beam(w,(0,h-.05),(w.L,h-.05),.11,.045); s.beam(w,(0,h*.45),(w.L,h*.45),.07,.03)
        return W
    def log_box(s,x0,x1,y0,y1,z0,z1,color='plank'):
        W=s.sides(x0,x1,y0,y1,z0); h=z1-z0; n=round(h/.2)
        for w in W:
            s.sheet(w,h,color,(.4,.4),1)
            for i in range(n): v=h*(i+.5)/n; e=.10; s.beam(w,(-e,v),(w.L+e,v+R.uniform(-.01,.01)),h/n*.88,.07,color,R.uniform(.78,1.05))
        return W
    # ---- roofs
    def tiles(s,point,length,run,color='roof',row=.24,wide=.30,dark=.035,lift=.05):
        """rows of tiles on point(u 0..1 along the ridge, v 0..1 from eave to ridge) -> position, with point(u,v,lift)"""
        n=max(2,round(run/row)); m=max(2,round(length/wide)); wave=R.random()*9
        for k in range(n):
            off=.5*(k%2)/m; band=R.uniform(-.05,.05)
            for j in range(-1,m+1):
                a,b=max(0,j/m+off),min(1,(j+1)/m+off)
                if b-a<.004: continue
                gone=R.random()<dark; l=(.86+band+.07*math.sin(j*.9+k*.5+wave)+R.uniform(-.07,.07))*(.55 if gone else 1)*(.80 if color=='hay' else 1); d=R.uniform(-.10,.10)/n; v0,v1=max(-.02,(k+d*.6)/n),min(1,(k+1.06)/n); h=lift*(.2 if gone else R.uniform(.8,1.15)); g=min(.012,(b-a)*.1)
                p=[point(a+g,v0,h),point(b-g,v0,h),point(b,v1,.006),point(a,v1,.006)]; nn=(p[1]-p[0]).cross(p[3]-p[0]); nn=nn if nn.z>0 else -nn; r=R.random(); s.face(p,color,l,nn,r)
                q=[point(a+g,v0,h),point(b-g,v0,h),point(b-g,v0,-.02),point(a+g,v0,-.02)]; s.face(q,color,l*.56,nn-Z*.6,r)
    def gable(s,x0,x1,y0,y1,z,top,axis='x',over=.22,ends=.20,sag=.05,color='roof',fill='timber',close=(1,1),board='timber'):
        """a ridge roof on a box; axis is the way the ridge runs"""
        if axis=='x': A,B,mid,half=x0-ends,x1+ends,(y0+y1)/2,(y1-y0)/2; pos=lambda u,c,h:Vector((A+(B-A)*u,mid+c,h))
        else: A,B,mid,half=y0-ends,y1+ends,(x0+x1)/2,(x1-x0)/2; pos=lambda u,c,h:Vector((mid+c,A+(B-A)*u,h))
        rise=(top-z)/half; reach=half+over; drop=lambda u,v:-sag*(1-(2*u-1)**2)*v
        for sd in(-1,1):
            def point(u,v,l=0,sd=sd): return pos(u,sd*reach*(1-v),z-over*rise+(reach*rise)*v+drop(u,v)+.05)+Vector(pos(0,sd,0)-pos(0,0,0)).normalized()*l*rise/math.hypot(1,rise)+Z*l/math.hypot(1,rise)
            s.tiles(point,B-A,math.hypot(reach,reach*rise),color)
            for q in range(6): a,b=q/6,(q+1)/6; s.quad([point(a,.01,-.004),point(b,.01,-.004),point(b,1,-.004),point(a,1,-.004)],color,.66,Z,.5); s.quad([point(a,0,-.05),point(b,0,-.05),point(b,1,-.05),point(a,1,-.05)],'timber',.35,-Z)
            for u in(0,1):   # boards along the gable edge
                a,b=point(u,-.01,.035),point(u,1,.045); o=(pos(1,0,0)-pos(0,0,0)).normalized()*(1 if u else -1); w=Z*.13; r=R.random()
                s.quad([a+o*.03,b+o*.03,b+o*.03-w,a+o*.03-w],board,.95,o,r); s.quad([a-o*.05,b-o*.05,b+o*.03,a+o*.03],board,1.02,Z,r); s.quad([a-o*.02,b-o*.02,b-o*.02-w,a-o*.02-w],board,.5,-o,r)
        for i in range(max(2,round((B-A)/.32))):   # ridge tiles
            n=max(2,round((B-A)/.32)); u0,u1=i/n,(i+1)/n; a,b=pos(u0,0,top+.085+drop(u0,1)),pos(u1,0,top+.085+drop(u1,1)); c=(pos(0,1,0)-pos(0,0,0)).normalized()*.10; l=R.uniform(.80,1.0)
            for sd in(-1,1): s.quad([a,b,b+c*sd-Z*.085,a+c*sd-Z*.085],color,l*(1 if i%2 else .9),c*sd+Z*.1)
        for u,on in zip((0,1),close):
            if not on: continue
            e=A+ends if u==0 else B-ends
            if axis=='x': w=Side((x0,y1),(0,-1),y1-y0,z) if u==0 else Side((x1,y0),(0,1),y1-y0,z)
            else: w=Side((x0,y0),(1,0),x1-x0,z) if u==0 else Side((x1,y1),(-1,0),x1-x0,z)
            H=top-z; L=w.L; r=lambda x:H*(1-abs(2*x/L-1))
            if fill=='timber':
                s.face([w.at(0,0),w.at(L,0),w.at(L/2,H)],'plaster',[.92,.92,1],w.n,.5); s.beam(w,(0,.04),(L,.04),.11,.055); s.beam(w,(L/2,0),(L/2,H-.04),.09,.045)
                for d in(-1,1): s.beam(w,(L/2+d*L*.30,.05),(L/2+d*.03,H*.62),.075,.04); s.beam(w,(L/2+d*L*.27,.04),(L/2+d*L*.27,r(L/2+L*.27)),.07,.04)
                if H>1.0: s.beam(w,(L*.24,H*.46),(L*.76,H*.46),.07,.042)
            elif fill=='plank':
                n=max(4,round(L/.19))
                for i in range(n): a,b=L*i/n,L*(i+1)/n-.012; l=R.choice([.72,.82,.92]); s.quad([w.at(a,0),w.at(b,0),w.at(b,max(.01,r(b))),w.at(a,max(.01,r(a)))],'plank',l,w.n)
                s.beam(w,(0,.04),(L,.04),.10,.05)
            else:
                s.face([w.at(0,0),w.at(L,0),w.at(L/2,H)],fill,[.88,.88,.95],w.n,.5)
                for i in range(int(L*H*2.2)): a,b=R.uniform(.18,.32),.14; u2=R.uniform(L*.1,L*.9-a); v=R.uniform(0,H*.8); 0 if v+b>min(r(u2),r(u2+a)) else s.quad([w.at(u2,v,.02),w.at(u2+a,v,.02),w.at(u2+a,v+b,.02),w.at(u2,v+b,.02)],fill,R.choice([.78,.88,1.04]),w.n)
            s.gables.append(w)
    def shed(s,w,u0,u1,v0,v1,out,color='roof',posts=True,base=0,row=.22):
        """a roof that leans on a wall from height v1 down to v0"""
        n=(w.n*(v1-v0)+Z*out).normalized()
        point=lambda u,v,l=0:w.at(u0+(u1-u0)*u,v0+(v1-v0)*v,out*(1-v))+n*l
        s.tiles(point,u1-u0,math.hypot(out,v1-v0),color,row); s.quad([point(0,0,-.04),point(1,0,-.04),point(1,1,-.04),point(0,1,-.04)],'timber',.4,-Z); s.quad([point(0,.01,-.004),point(1,.01,-.004),point(1,1,-.004),point(0,1,-.004)],color,.66,Z,.5)
        for u in(0,1): a,b=point(u,0,.03),point(u,1,.03); o=w.d*(1 if u else -1)*.03; s.quad([a+o,b+o,b+o-Z*.1,a+o-Z*.1],'timber',.95,w.d*(1 if u else -1))
        s.bar(w.at(u0,v0-.05,out-.08),w.at(u1,v0-.05,out-.08),.045)
        if posts:
            for u in(u0+.08,u1-.08): s.bar(w.at(u,base-w.z,out-.08),w.at(u,v0,out-.08),.05); s.bar(w.at(u,v0-.32,out-.08),w.at(u+(.22 if u<(u0+u1)/2 else -.22),v0-.04,out-.08),.03)
    def spire(s,cx,cy,r,z0,z1,n=4,over=.14,color='roof',turn=None,flare=.0):
        """a pointed roof with n sides"""
        turn=math.pi/n if turn is None else turn; c=Vector((cx,cy,0)); R0=(r+over)/math.cos(math.pi/n)
        for k in range(n):
            a,b=turn+TAU*k/n,turn+TAU*(k+1)/n; A,B=Vector((math.cos(a),math.sin(a),0)),Vector((math.cos(b),math.sin(b),0)); out=(A+B).normalized()
            def point(u,v,l=0): q=(1-v)+flare*(1-v)**4; return c+(A.lerp(B,.5+(u-.5)*min(1,1)))*R0*q+Z*(z0+(z1-z0)*v)+out*l
            s.tiles(point,(B-A).length*R0*.72,z1-z0,color,.24,.30 if n==4 else .2,.03,.04)
            s.quad([point(0,.01,-.004),point(1,.01,-.004),point(1,1,-.004),point(0,1,-.004)],color,.66,out+Z*.4,.5)
            if n==4: s.bar(c+A*R0*1.0+Z*z0,c+Z*z1,.035,color,.8)
        s.face([c+Vector((math.cos(turn+TAU*k/n),math.sin(turn+TAU*k/n),0))*R0*.99+Z*(z0-.01) for k in range(n)],'timber',.4,-Z)
        s.bar(c+Z*(z1-.05),c+Z*(z1+.34),.022,'iron'); s.solid(c+Z*(z1+.36),.05,'gold')
    # ---- details
    def window(s,w,u,v,a=.42,h=.58,shutters=True,flowers=False,arch=False,frame='timber'):
        """u is the middle, v the sill"""
        s.slab(w,u-a/2-.05,u+a/2+.05,v-.05,v+h+.05,0,.045,frame,.92); r=R.random()
        s.quad([w.at(u-a/2,v,.05),w.at(u+a/2,v,.05),w.at(u+a/2,v+h,.05),w.at(u-a/2,v+h,.05)],'glass',.9,w.n,r)
        s.slab(w,u-.016,u+.016,v,v+h,.05,.065,'plaster',.9); s.slab(w,u-a/2,u+a/2,v+h*.55-.014,v+h*.55+.014,.05,.065,'plaster',.9); s.slab(w,u-a/2-.10,u+a/2+.10,v-.10,v-.045,0,.10,frame,1.0)
        if shutters:
            for d in(-1,1):
                b=u+d*(a/2+.05); e=b+d*a*.50; o=.05+R.uniform(.02,.12); q=[w.at(b,v-.02,.05),w.at(e,v-.02,o),w.at(e,v+h+.02,o),w.at(b,v+h+.02,.05)]; s.quad(q,'shutter',R.uniform(.85,1.05),w.n)
                for k in(.25,.5,.75): m=lambda x,y,z=.008:w.at(b+(e-b)*x,v+h*y,.05+(o-.05)*x+z); s.quad([m(.12,k-.02),m(.88,k-.02),m(.88,k+.02),m(.12,k+.02)],'shutter',.62,w.n)
        if flowers:
            s.slab(w,u-a/2-.06,u+a/2+.06,v-.16,v-.03,.03,.17,'timber',.85)
            for i in range(13): p=w.at(u+R.uniform(-a/2-.04,a/2+.04),v+R.uniform(-.06,.10),R.uniform(.09,.19)); s.dab(p,w.n+Z*.6,R.uniform(.04,.065),.045,R.choice(['leaf','leaf','bloom','bloom','gold']),R.uniform(.8,1.05),w.n+Z*.5)
    def slit(s,w,u,v,a=.13,h=.34,color='sand'): s.slab(w,u-a/2-.05,u+a/2+.05,v-.05,v+h+.05,0,.03,color,1.0); s.quad([w.at(u-a/2,v,.035),w.at(u+a/2,v,.035),w.at(u+a/2,v+h,.035),w.at(u-a/2,v+h,.035)],'glass',.8,w.n,R.random())
    def door(s,w,u,a=.72,h=1.38,frame='timber',step=True,arch=False,color='door'):
        if arch:
            n=7; ring=[(math.cos(math.pi*i/n),math.sin(math.pi*i/n)) for i in range(n+1)]; b=h-a/2
            s.face([w.at(u-a/2,0,.03),w.at(u+a/2,0,.03)]+[w.at(u+c*a/2,b+k*a/2,.03) for c,k in ring],color,.9,w.n,R.random())
            for (c,k),(c2,k2) in zip(ring,ring[1:]): q=[(a/2,c,k),(a/2,c2,k2),(a/2+.13,c2,k2),(a/2+.13,c,k)]; s.quad([w.at(u+x*m,b+y*m,.06) for m,x,y in q],frame,R.uniform(.85,1.05),w.n)
            for d in(-1,1): s.slab(w,min(u+d*a/2,u+d*(a/2+.13)),max(u+d*a/2,u+d*(a/2+.13)),0,b,0,.06,frame)
        else:
            s.slab(w,u-a/2-.10,u+a/2+.10,0,h+.10,0,.05,frame,.95)
            for i in range(4): l=u-a/2+a*i/4; s.quad([w.at(l+.006,.02,.058),w.at(l+a/4-.006,.02,.058),w.at(l+a/4-.006,h,.058),w.at(l+.006,h,.058)],color,R.uniform(.82,1.0),w.n)
        for k in(.28,.72): s.slab(w,u-a/2+.05,u+a/2-.10,h*k-.03,h*k+.03,.06,.075,'iron',.8)
        s.solid(w.at(u+a*.32,h*.46,.09),.03,'gold')
        if step: s.slab(w,u-a/2-.16,u+a/2+.16,-.02,.07,0,.34,'stone',1.04)
    def chimney(s,x,y,z0,z1,a=.36,color='slate',name=None):
        for w in s.sides(x-a/2,x+a/2,y-a/2,y+a/2,z0): s.sheet(w,z1-z0,color,(.9,1.0),2); s.stones(w,z1-z0,color,7,0,.8)
        s.block((x,y,z1),(a+.12,a+.12,.09),color,0,1.1); s.block((x,y,z1+.09),(a*.62,a*.62,.12),'iron',0,.7); TOPS.setdefault(s.name,[]).append((round(x,2),round(z1+.25,2),round(-y,2)))
    def dormer(s,x,y0,y1,z,a=.62,h=.52,shutters=False):
        """a small window house on a roof, looking to the front (y0 < y1) or the back"""
        lo,hi=min(y0,y1),max(y0,y1); W=s.sides(x-a/2,x+a/2,lo,hi,z); k=0 if y0<y1 else 2
        for w in W: s.sheet(w,h,'plaster',(.9,1.0),1)
        f=W[k]
        for u in(.04,a-.04): s.beam(f,(u,0),(u,h),.07,.03)
        s.window(f,a/2,.10,.26,h-.16,shutters); s.gable(x-a/2,x+a/2,lo,hi,z+h,z+h+a*.52,'y',.10,.09,0,'roof','plaster',(k==0,k==2))
    def ivy(s,w,u,height,spread=.5,vines=4,size=.062):
        """vines that climb from the ground and spread their leaves"""
        for i in range(vines):
            x=u+R.uniform(-spread,spread); v=0.0; top=height*R.uniform(.45,1.0); lean=R.uniform(-.25,.25); ph=R.random()*9
            while v<top:
                v+=R.uniform(.045,.085); x+=lean*.05+.03*math.sin(v*4+ph)
                for k in range(R.choice([1,2,2,3])):
                    a=x+R.gauss(0,.075+.05*(1-v/top)); b=v+R.gauss(0,.05)
                    if .02<a<w.L-.02 and b>.02: z=size*R.uniform(.75,1.35); s.dab(w.at(a,b,R.uniform(.03,.075)),w.n+Z*R.uniform(-.1,.5)+w.d*R.uniform(-.4,.4),z,z*.70,'leaf',R.choice([.55,.70,.85,1.0,1.1]),w.n*.7+Z*.5,R.uniform(.6,2.5),6,.25)
    def shrub(s,x,y,r=.3,blooms=0,color='bloom'):
        for i in range(int(70*r/.3)):
            d=Vector((R.gauss(0,1),R.gauss(0,1),abs(R.gauss(0,.8)))).normalized(); p=Vector((x,y,r*.25))+Vector((d.x*r,d.y*r,d.z*r*1.05)); s.dab(p,d+Vector((R.gauss(0,.3),R.gauss(0,.3),.2)),R.uniform(.05,.09),.055,color if i<blooms else 'leaf',.55+.5*d.z,d+Z*.4,None,6,.25)
        s.solid((x,y,r*.3),(r*.85,r*.85,r*.9),'leaf',lambda d:.45+.15*d.z)
    def barrel(s,x,y,r=.19,h=.44,color='timber'):
        k=16 if s.soft else 9; bulge=lambda v:r*(.80+.20*math.sin(math.pi*(.12+.76*v))**.8)
        if s.soft:   # staves, each its own tone, a rim that stands above the lid
            for i in range(k):
                a,b=TAU*i/k,TAU*(i+1)/k; l=R.uniform(.84,1.08); t=R.random(); d=lambda q,v,o=0:Vector((x+(bulge(v)+o)*math.cos(q),y+(bulge(v)+o)*math.sin(q),h*v)); f=lambda q:Vector((math.cos(q),math.sin(q),0))
                for v,w in((0,.25),(.25,.5),(.5,.75),(.75,1)): s.face([d(a,v),d(b,v),d(b,w),d(a,w)],color,[l*(.74+.26*min(1,v*3))]*2+[l*(.74+.26*min(1,w*3))]*2,[f(a),f(b),f(b),f(a)],t)
                s.face([d(a,1),d(b,1),d(b,1,-.022),d(a,1,-.022)],color,1.12,Z,t); s.face([d(a,1,-.022),d(b,1,-.022),d(b,1,-.022)-Z*.03,d(a,1,-.022)-Z*.03],color,.6,-f((a+b)/2),t)
            s.face([Vector((x+(bulge(1)-.02)*math.cos(TAU*i/k),y+(bulge(1)-.02)*math.sin(TAU*i/k),h-.026)) for i in range(k)],color,.86,Z)
        else: s.limb([(x,y,0),(x,y,h*.5),(x,y,h)],[r*.86,r,r*.86],color,9,1); s.face([Vector((x+r*.84*math.cos(TAU*i/9),y+r*.84*math.sin(TAU*i/9),h-.01)) for i in range(9)],color,.72,Z)
        for v in((.16,.36,.80) if s.soft else (.14,.86)): z=.018 if s.soft else .02; q=bulge(v)+.007 if s.soft else r*.95; s.limb([(x,y,h*v-z),(x,y,h*v+z)],[q,q],'iron',k,.95)
    def logs(s,x,y,z,length,rows,r=.11,axis='x',color='plank'):
        for k in range(rows):
            for i in range(rows-k):
                o=(i-(rows-k-1)/2)*r*2.05; h=z+r+k*r*1.75; j=R.uniform(-.06,.06); m=14 if s.soft else 7; a,b=(Vector((x-length/2+j,y+o,h)),Vector((x+length/2+j,y+o,h))) if axis=='x' else (Vector((x+o,y-length/2+j,h)),Vector((x+o,y+length/2+j,h))); s.limb([a,b],[r,r],color,m,R.uniform(.75,1))
                for e in(a,b): d=(e-(a+b)/2).normalized(); p=d.cross(Z).normalized(); g=R.uniform(.75,.9); [s.face([e+d*o+p*r*u*math.cos(TAU*q/m)+Z*r*u*math.sin(TAU*q/m) for q in range(m)],c2,g*l2,d) for o,u,c2,l2 in(((.003,1,color,.9),(.006,.86,'gold',1.0),(.009,.40,'gold',.84)) if s.soft else ((.003,1,'gold',1),))]
    def fence(s,pts,h=.52):
        for a,b in zip(pts,pts[1:]):
            a,b=Vector((*a,0)),Vector((*b,0)); n=max(1,round((b-a).length/.6)); q=[a.lerp(b,i/n) for i in range(n+1)]
            for p in q: s.bar(p-Z*.05,p+Z*(h+R.uniform(-.04,.05))+Vector((R.uniform(-.03,.03),R.uniform(-.03,.03),0)),.036)
            for p,p2 in zip(q,q[1:]):
                for v in(.42,.80): s.bar(p+Z*h*v+Z*R.uniform(-.03,.03),p2+Z*h*v+Z*R.uniform(-.03,.03),.024)
    def cloth(s,a,b,drop,color='cloth',cut=0.0,light=1.0,norm=(0,-1,.2),n=5):
        """cloth that hangs from the line a-b"""
        a,b=Vector(a),Vector(b)
        for i in range(n):
            for j in range(2):
                p=lambda x,y:a.lerp(b,x)-Z*(drop*y-(cut*(1-abs(2*x-1)) if y==1 else 0)); y0,y1,x0,x1=i/n,(i+1)/n,j/2,(j+1)/2; s.face([p(x0,y0),p(x1,y0),p(x1,y1),p(x0,y1)],color,light,Vector(norm),[y0*.8,y0*.8,y1*.8,y1*.8],1)
    @unseen
    def banner(s,w,u,v,a=.42,drop=1.0,color='cloth'):
        s.bar(w.at(u-a/2-.08,v,.14),w.at(u+a/2+.08,v,.14),.024,'iron'); s.cloth(w.at(u-a/2,v,.14),w.at(u+a/2,v,.14),drop,color,.18,1,w.n+Z*.2); s.cloth(w.at(u-a*.18,v-.26,.150),w.at(u+a*.18,v-.26,.150),.24,'gold',0,1,w.n+Z*.2,2)
    def lamp(s,w,u,v): s.bar(w.at(u,v,0),w.at(u,v,.24),.018,'iron'); c=w.at(u,v-.14,.24); s.block(c-Z*.07,(.11,.11,.15),'glass',0,1.2); s.block(c+Z*.08,(.15,.15,.035),'iron')
    def __init__(s,name): super().__init__(name); s.gables=[]; s.soft=name[:2] in('q_','c_','s_','l_') or name[0]=='g' and name[:5]!='gable'
def front_gable_window(h,w,v=.18,a=.26,b=.36): h.window(w,w.L/2,v,a,b,False)

def disc(h,x,y,z,r,color,light,n=9): n=max(n,14) if h.soft else n; h.face([Vector((x+r*math.cos(TAU*k/n),y+r*math.sin(TAU*k/n),z)) for k in range(n)],color,light,Z)
def cobble(h,c,r,color='stone',light=1.0,turn=0.0):
    """a stone worn round"""
    h.solid(c,r,color,lambda d:light*(.72+.30*max(0,d.z)),ICO2,.16,0,Matrix.Rotation(turn,3,'Z'),R.random())
def crate(h,x,y,z,a,turn=0,color='plank'):
    h.block((x,y,z),(a,a,a),color,turn,R.uniform(.82,.95)); m=Matrix.Rotation(turn,3,'Z')
    for sx in(-1,1):
        for sy in(-1,1): p=Vector((x,y,z))+m@Vector((sx*a*.46,sy*a*.46,0)); h.block(p,(a*.16,a*.16,a*1.03),'timber',turn,1.05)
    for v in(.06,.86): h.block((x,y,z+a*v),(a*1.05,a*1.05,a*.12),'timber',turn,1.0)
def sack(h,x,y,r,color='sand'): h.solid((x,y,r*.85),(r,r*.92,r*1.05),color,lambda d:.74+.25*d.z,ICO2,.12); h.limb([(x,y,r*1.7),(x+.01,y,r*2.05)],[r*.24,r*.42],color,7,.95); h.limb([(x,y,r*1.72),(x,y,r*1.78)],[r*.29,r*.29],'timber',7,.8)
def pot(h,x,y,r,t,color='roof',plant=None):
    if h.soft: h.limb([(x,y,t*v) for v in(0,.12,.32,.55,.78,.94,1.0)],[r*v for v in(.58,.72,.92,1.0,.93,.78,.80)],color,16,.95); h.limb([(x,y,t),(x,y,t+.012),(x,y,t+.030),(x,y,t+.036)],[r*.86,r*.96,r*.96,r*.84],color,16,1.08); disc(h,x,y,t+.034,r*.85,'door',.6,16)
    else: h.limb([(x,y,0),(x,y,t*.55),(x,y,t)],[r*.62,r,r*.82],color,10,.95); h.limb([(x,y,t),(x,y,t+.03)],[r*.95,r*.95],color,10,1.05); disc(h,x,y,t+.01,r*.75,'door',.6)
    if plant:
        for i in range(22): d=Vector((R.gauss(0,1),R.gauss(0,1),abs(R.gauss(0,1)))).normalized(); h.dab(Vector((x,y,t+.05))+Vector((d.x*r*1.1,d.y*r*1.1,d.z*r*1.5)),d+Z*.3,.055,.042,plant if i%3==0 else 'leaf',R.uniform(.7,1.05),d+Z*.4,None,6,.25)
