"""Every building of the painted look, put together from walls, beams, roofs and ivy. No textures.
usage (repo root): python tools/blender/houses.py
Writes assets/models/houses.glb, one mesh per building at true size (one cell is 2 units, the front looks towards -Y).
Prints the chimney tops for BuildingModels.PAINTED_CHIMNEYS."""
import bpy, math, os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import dabs; from dabs import *
R=dabs.start(9)
# roof and shutter take the colour of each house in the game
Shape.colors=['roof','plaster','timber','stone','slate','glass','shutter','door','plank','leaf','bloom','gold','sand','iron','cloth','hay']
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
        a=w.at; l=light*R.uniform(.93,1.03); r=R.random()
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
        x,y,h=size[0]/2,size[1]/2,size[2]; m=Matrix.Rotation(turn,3,'Z'); c=Vector(c); p=lambda i,j,k:c+m@Vector((i*x,j*y,k*h)); r=R.random()
        for n,q,l in(((0,-1,0),[(-1,-1,0),(1,-1,0),(1,-1,1),(-1,-1,1)],.95),((1,0,0),[(1,-1,0),(1,1,0),(1,1,1),(1,-1,1)],.9),((0,1,0),[(1,1,0),(-1,1,0),(-1,1,1),(1,1,1)],.9),((-1,0,0),[(-1,1,0),(-1,-1,0),(-1,-1,1),(-1,1,1)],.9),((0,0,1),[(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)],1.0)): s.quad([p(*v) for v in q],color,l*light,m@Vector(n),r)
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
    def timber_box(s,x0,x1,y0,y1,z0,z1,bay=.85,rail=.5,brace=(0,1,2,3),t=.10):
        """white plaster in a wooden frame"""
        W=s.sides(x0,x1,y0,y1,z0); h=z1-z0
        for k,w in enumerate(W):
            s.sheet(w,h,'plaster',(.84,1.0)); n=max(2,round(w.L/bay)); st=w.L/n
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
                gone=R.random()<dark; l=(.86+band+.07*math.sin(j*.9+k*.5+wave)+R.uniform(-.07,.07))*(.55 if gone else 1); d=R.uniform(-.10,.10)/n; v0,v1=max(-.02,(k+d*.6)/n),min(1,(k+1.06)/n); h=lift*(.2 if gone else R.uniform(.8,1.15)); g=min(.012,(b-a)*.1)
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
        s.limb([(x,y,0),(x,y,h*.5),(x,y,h)],[r*.86,r,r*.86],color,9,1); s.face([Vector((x+r*.84*math.cos(TAU*k/9),y+r*.84*math.sin(TAU*k/9),h-.01)) for k in range(9)],color,.72,Z)
        for v in(.14,.86): s.limb([(x,y,h*v-.02),(x,y,h*v+.02)],[r*.95,r*.95],'iron',9,.8)
    def logs(s,x,y,z,length,rows,r=.11,axis='x',color='plank'):
        for k in range(rows):
            for i in range(rows-k):
                o=(i-(rows-k-1)/2)*r*2.05; h=z+r+k*r*1.75; j=R.uniform(-.06,.06); a,b=(Vector((x-length/2+j,y+o,h)),Vector((x+length/2+j,y+o,h))) if axis=='x' else (Vector((x+o,y-length/2+j,h)),Vector((x+o,y+length/2+j,h))); s.limb([a,b],[r,r],color,7,R.uniform(.75,1))
                for e in(a,b): d=(e-(a+b)/2).normalized(); p=d.cross(Z).normalized(); s.face([e+d*.003+p*r*math.cos(TAU*q/7)+Z*r*math.sin(TAU*q/7) for q in range(7)],'gold',R.uniform(.75,.9),d)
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
    def banner(s,w,u,v,a=.42,drop=1.0,color='cloth'):
        s.bar(w.at(u-a/2-.08,v,.14),w.at(u+a/2+.08,v,.14),.024,'iron'); s.cloth(w.at(u-a/2,v,.14),w.at(u+a/2,v,.14),drop,color,.18,1,w.n+Z*.2); s.cloth(w.at(u-a*.18,v-.26,.150),w.at(u+a*.18,v-.26,.150),.24,'gold',0,1,w.n+Z*.2,2)
    def lamp(s,w,u,v): s.bar(w.at(u,v,0),w.at(u,v,.24),.018,'iron'); c=w.at(u,v-.14,.24); s.block(c-Z*.07,(.11,.11,.15),'glass',0,1.2); s.block(c+Z*.08,(.15,.15,.035),'iron')
    def __init__(s,name): super().__init__(name); s.gables=[]
def front_gable_window(h,w,v=.18,a=.26,b=.36): h.window(w,w.L/2,v,a,b,False)

# ===== homes, 2 x 2 cells: keep inside -1.95 .. 1.95
# บ้านหิน: low stone cottage with a porch
h=House('h_stone_cottage'); W=h.stone_box(-1.55,1.45,-.95,1.25,0,1.62,'stone',6,'sand'); h.gable(-1.55,1.45,-.95,1.25,1.62,2.95,'x',.26,.22,.07,'roof','timber')
h.door(W[0],1.72); h.window(W[0],.72,.62,.44,.56,True,True); h.window(W[0],2.55,.62,.36,.5,False); h.shed(W[0],1.12,2.36,1.52,1.86,.72,'roof',True,0); h.window(W[1],1.1,.62,.42,.54); h.window(W[3],1.1,.62,.42,.54,True,True); h.window(W[2],1.0,.62,.42,.54); h.window(h.gables[1],1.1,.32,.26,.38,False)
h.chimney(-1.05,.55,1.2,3.35); h.ivy(W[1],1.5,1.7,.5,5); h.ivy(W[0],.12,1.5,.18,2); h.ivy(W[2],2.3,1.6,.5,5); h.barrel(1.68,-.9); h.shrub(-1.45,-1.25,.26,26); h.fence([(-1.9,-1.75),(-.6,-1.8)]); h.shrub(-.55,-1.3,.17,12,'gold'); h.done()
# บ้านป่า: plank house with a lean-to for firewood
h=House('h_forest_cottage'); h.stone_box(-1.35,1.25,-.85,1.15,0,.32,'stone',7); W=h.log_box(-1.32,1.22,-.82,1.12,.30,1.80); h.gable(-1.32,1.22,-.82,1.12,1.80,3.10,'x',.30,.26,.08,'roof','plank')
h.door(W[0],1.45,.68,1.30,'timber',False); h.block((.13,-1.02,0),(1.0,.36,.16),'stone'); h.block((.13,-.92,.16),(.9,.22,.14),'stone'); h.window(W[0],.55,.52,.40,.48,True,True); h.window(W[0],2.15,.52,.32,.44,False); h.window(W[3],1.0,.5,.4,.48); h.window(h.gables[1],.97,.30,.26,.34,False)
h.shed(W[1],.15,1.75,1.02,1.42,.62,'roof',True,0); h.logs(1.52,.12,0,1.05,3,.10,'y'); h.chimney(.70,.65,1.5,3.45,.40,'stone'); h.ivy(W[0],.25,1.6,.3,3); h.ivy(W[2],1.4,1.5,.8,6); h.shrub(-1.60,-.9,.24); h.shrub(-1.62,.2,.2,14); h.block((-.95,-1.35,0),(.26,.26,.24),'timber'); h.bar((-.95,-1.35,.24),(-.72,-1.42,.62),.02); h.done()
# บ้านริมท่า: on a stone base with stairs and a balcony
h=House('h_harbour_house'); B=h.stone_box(-1.30,1.30,-.80,1.30,0,.95,'stone',6,'sand'); W=h.timber_box(-1.36,1.36,-.86,1.36,.95,2.45,.9); h.gable(-1.36,1.36,-.86,1.36,2.45,3.75,'y',.24,.24,.06,'roof','timber')
h.door(W[0],.70,.62,1.20,'timber',False); h.window(W[0],1.95,.55,.44,.56,True,True); h.window(h.gables[0],1.36,.30,.34,.46,False); h.window(W[1],.6,.55,.42,.54); h.window(W[1],1.62,.55,.42,.54); h.window(W[3],.6,.55,.42,.54); h.window(W[3],1.62,.55,.42,.54,True,True); h.window(W[2],1.36,.55,.42,.54); h.slit(B[1],1.0,.38); h.slit(B[3],1.0,.38)
for i in range(6): h.block((-.02+.20*i-.62,-1.12,0),(.21,.50,.95-.155*(i+.0)),'stone',0,1.0-.02*i)
h.block((-.80,-1.12,0),(.62,.52,.95),'stone'); h.bar((-1.08,-1.36,.95),(-1.08,-1.36,1.55),.03); h.bar((-.50,-1.36,.95),(-.50,-1.36,1.55),.03); h.bar((.46,-1.36,.18),(.46,-1.36,.78),.03); h.bar((-1.08,-1.36,1.5),(-.50,-1.36,1.5),.026); h.bar((-.50,-1.36,1.5),(.46,-1.36,.74),.026)
h.chimney(.85,.65,2.6,4.05); h.ivy(B[0],2.25,.95,.3,4); h.ivy(B[1],1.5,.95,.8,6); h.barrel(1.20,-1.22,.20,.46); h.barrel(1.62,-1.02,.16,.38); h.cloth((-1.55,-.6,2.0),(-1.55,.5,2.0),.55,'cloth',0,1,(-1,0,.2)); h.bar((-1.36,-.65,2.02),(-1.75,-.65,2.02),.02); h.bar((-1.36,.55,2.02),(-1.75,.55,2.02),.02); h.bar((-1.55,-.68,2.02),(-1.55,.58,2.02),.012,'iron'); h.done()
# บ้านกรอบไม้: tall and narrow, the upper floor leans out
h=House('h_townhouse'); B=h.stone_box(-1.10,1.10,-.90,1.15,0,1.55,'sand',4,'stone'); W=h.timber_box(-1.24,1.24,-1.06,1.25,1.60,3.05,.8); h.gable(-1.24,1.24,-1.06,1.25,3.05,4.70,'y',.22,.24,.05,'roof','timber')
for u in(-1.0,-.35,.35,1.0): h.block((u,-1.0,1.42),(.12,.26,.18),'timber')
h.door(B[0],.72,.74,1.30,'stone',True,True); h.window(B[0],1.70,.58,.42,.5,True,True); h.window(W[0],.62,.52,.38,.56,True,True); h.window(W[0],1.86,.52,.38,.56,True,True); h.window(h.gables[0],1.24,.34,.40,.52,True); h.window(W[1],.6,.5,.4,.54); h.window(W[1],1.7,.5,.4,.54,True,True); h.window(W[3],.6,.5,.4,.54); h.window(W[3],1.7,.5,.4,.54); h.window(W[2],1.24,.5,.4,.54); h.window(B[1],1.0,.55,.38,.5,False); h.window(B[3],1.0,.55,.38,.5,False)
h.chimney(-.78,.55,3.4,5.05,.34); h.ivy(B[1],1.6,1.9,.45,6); h.ivy(B[0],2.05,2.2,.14,4); h.ivy(B[2],1.0,1.7,.8,6); h.lamp(B[0],1.22,1.28); h.shrub(1.45,-1.05,.25,24); h.shrub(-1.42,-.7,.22,16,'gold'); h.barrel(1.42,.4,.17,.4); h.done()
# บ้านใต้ถุน: open ground floor on posts, rooms above
h=House('h_house_arcade'); B=h.stone_box(-1.40,1.40,.15,1.35,0,1.60,'stone',5); W=h.timber_box(-1.45,1.45,-1.05,1.40,1.68,3.00,.82); h.quad([Vector((-1.45,-1.05,1.66)),Vector((1.45,-1.05,1.66)),Vector((1.45,1.4,1.66)),Vector((-1.45,1.4,1.66))],'timber',.5,-Z); h.gable(-1.45,1.45,-1.05,1.40,3.00,4.25,'x',.26,.22,.07,'roof','timber')
for x in(-1.32,-.44,.44,1.32):
    h.block((x,-.92,0),(.26,.26,.22),'stone'); h.bar((x,-.92,.2),(x,-.92,1.68),.075)
    for d in(-1,1):
        if abs(x+d*.3)<1.5: h.bar((x,-.92,1.25),(x+d*.32,-.92,1.66),.035)
for y in(-.35,): [h.bar((x,y,0),(x,y,1.68),.07) for x in(-1.32,1.32)]
h.door(B[0],1.42,.72,1.32); h.window(B[0],.55,.55,.40,.5,True); h.window(B[0],2.25,.55,.40,.5,True); [h.window(W[0],u,.44,.38,.54,True,f) for u,f in((.45,1),(1.45,0),(2.45,1))]; h.window(W[1],1.2,.44,.38,.54); h.window(W[3],1.2,.44,.38,.54,True,True); h.window(W[2],.8,.44,.38,.54); h.window(W[2],2.1,.44,.38,.54); h.dormer(0,-.82,.2,3.42)
h.chimney(1.0,.75,3.2,4.75); h.ivy(B[1],.6,1.7,.5,6); h.ivy(B[2],1.4,1.7,1.0,7); h.barrel(-1.0,-.2,.19,.44); h.block((-.55,-.15,0),(.42,.36,.34),'plank',.2); h.block((-.52,-.13,.34),(.30,.28,.24),'plank',-.2); h.shrub(1.65,-1.1,.22,20); h.done()
# บ้านปูนเก่า: L shape under ivy
h=House('h_house_old'); A=h.sides(-1.60,.40,-.35,1.35,0)
for w in A: h.sheet(w,1.75,'plaster',(.72,.98)); h.stones(w,.5,'stone',9)
C=h.sides(.10,1.50,-1.05,1.10,0)
for w in C: h.sheet(w,2.10,'plaster',(.72,1.0)); h.stones(w,.5,'stone',9); h.corners(w,2.05,'sand')
h.gable(-1.60,.40,-.35,1.35,1.75,2.85,'x',.24,.20,.08,'roof','timber'); h.gable(.10,1.50,-1.05,1.10,2.10,3.35,'y',.22,.22,.05,'roof','timber')
h.door(A[0],1.15,.68,1.30); h.window(A[0],.45,.60,.38,.5,True,True); h.window(C[0],.70,.62,.42,.56,True,True); h.window(h.gables[2] if len(h.gables)>2 else C[0],.70,.30,.30,.40,False); h.window(C[1],.6,.65,.38,.54); h.window(C[1],1.55,.65,.38,.54,True,True); h.window(A[3],.85,.60,.38,.5); h.window(A[2],1.2,.6,.38,.5); h.dormer(-.75,-.12,.6,2.10,.56,.46)
h.chimney(-1.15,.85,1.9,3.30); h.ivy(C[0],.15,2.2,.2,5); h.ivy(C[0],1.30,1.7,.15,3); h.ivy(A[3],1.2,1.8,.5,6); h.ivy(C[1],2.0,2.0,.25,4); h.ivy(A[2],.9,1.8,.7,7); h.shrub(-1.55,-.75,.28,28); h.fence([(-1.85,-1.45),(-.35,-1.5)]); h.shrub(-.2,-1.3,.2,14,'gold'); h.block((-.42,-.72,0),(.62,.24,.05),'stone'); h.done()
# ===== four homes grown together, 4 x 4 cells: a courtyard with a stair tower
h=House('h_house_merged')
B1=h.stone_box(-3.45,3.35,.85,3.30,0,1.15,'stone',5,'sand'); W1=h.timber_box(-3.50,3.40,.80,3.35,1.15,3.85,.88,.5); h.gable(-3.50,3.40,.80,3.35,3.85,5.65,'x',.30,.26,.12,'roof','timber')
B2=h.stone_box(-3.40,-1.10,-2.70,1.0,0,1.05,'stone',5,'sand'); W2=h.timber_box(-3.46,-1.04,-2.78,1.0,1.05,3.05,.85); h.gable(-3.46,-1.04,-2.78,1.4,3.05,4.65,'y',.28,.26,.08,'roof','timber',(1,0))
B3=h.stone_box(1.45,3.40,-1.75,1.0,0,1.70,'sand',4,'stone'); h.gable(1.45,3.40,-1.75,1.4,1.70,3.05,'y',.26,.24,.07,'roof','timber',(1,0))
T=h.stone_box(-1.20,.40,.20,1.70,0,3.2,'sand',3,'stone'); T2=h.timber_box(-1.28,.48,.12,1.78,3.2,4.85,.8); h.spire(-.40,.95,.86,4.85,7.25,4,.18)
h.door(T[0],.80,.80,1.45,'stone',True,True); h.window(T[0],.80,1.95,.36,.6,False); h.window(T2[0],.88,.55,.40,.60,True,True); h.window(T2[1],.83,.55,.36,.58); h.window(T2[3],.83,.55,.36,.58)
for u in(2.1,3.1,4.1,5.1,6.2): h.window(W1[2],u-1.2,.35,.40,.6); h.window(W1[2],u-1.2,1.60,.40,.6,True,u in(3.1,5.1))
for u in(4.55,5.5,6.35): h.window(W1[0],u,1.62,.38,.58,True,True)
h.window(W1[0],4.55,.40,.38,.58); [h.window(W1[1],u,v,.4,.58) for u in(.7,1.85) for v in(.38,1.60)]; [h.window(W1[3],u,v,.4,.58) for u in(.7,1.85) for v in(.38,1.60)]
h.window(W2[0],.65,.62,.40,.62,True,True); h.window(W2[0],1.77,.62,.40,.62,True,True); h.window(h.gables[2],1.21,.35,.38,.52,True); [h.window(W2[1],u,.62,.4,.62,True,f) for u,f in((.7,1),(1.75,0),(2.7,1))]; [h.window(W2[3],u,.62,.4,.62) for u in(.9,2.0,3.0)]; h.slit(B2[0],.7,.42); h.slit(B2[0],1.6,.42)
h.door(B3[0],1.0,.76,1.38,'stone',True,True); h.window(B3[1],.8,.65,.4,.55); h.window(B3[1],1.9,.65,.4,.55,True,True); h.window(B3[3],.9,.65,.4,.55); h.window(h.gables[3],.97,.35,.30,.42,False)
h.dormer(1.35,1.02,2.0,4.25,.66,.55); h.dormer(2.55,1.02,2.0,4.25,.66,.55); h.dormer(-2.3,3.1,2.2,4.25,.66,.55); h.dormer(.4,3.1,2.2,4.25,.66,.55)
h.chimney(2.75,2.5,4.6,6.30,.42); h.chimney(-2.95,2.6,4.6,6.25,.42); h.chimney(-2.75,-1.0,3.6,5.05,.38)
h.ivy(B2[0],2.05,3.0,.25,6); h.ivy(B2[1],.6,2.3,.6,8); h.ivy(T[0],.15,3.4,.12,5); h.ivy(B1[1],1.6,3.2,.7,9); h.ivy(B1[2],1.4,3.2,1.0,10); h.ivy(B1[2],5.4,2.6,.9,8); h.ivy(B3[1],2.2,1.7,.4,5); h.ivy(B2[3],1.0,2.0,.8,7)
h.shrub(-.75,-1.2,.36,34); h.shrub(.95,-1.35,.30,26,'gold'); h.shrub(-.70,-2.45,.26,22); h.shrub(3.1,-2.2,.3,26); h.fence([(-.75,-3.25),(.0,-3.3)]); h.fence([(1.1,-3.3),(3.3,-3.2),(3.45,-2.1)]); h.banner(T[0],.80,3.02,.46,.55) if False else None
# a round well in the yard
for k in range(12): a=TAU*k/12; h.block((.95+.36*math.cos(a),-2.35+.36*math.sin(a),0),(.17,.20,.40),'stone',a,R.uniform(.85,1.05))
for d in(-1,1): h.bar((.95+d*.42,-2.35,0),(.95+d*.42,-2.35,1.25),.04)
h.bar((.5,-2.35,1.0),(1.4,-2.35,1.0),.03); h.gable(.55,1.35,-2.65,-2.05,1.25,1.60,'x',.08,.08,0,'roof','plank'); h.block((.95,-2.35,.62),(.18,.18,.18),'timber'); h.bar((.95,-2.35,.8),(.95,-2.35,1.0),.008,'iron')
h.cloth((1.2,-.55,1.62),(-.95,-.55,1.62),.0,'cloth') if False else None
h.done()
# ===== town hall, 3 x 3 cells: arches below, timber above, a bell tower
h=House('h_town_hall'); B=h.stone_box(-2.35,2.35,-1.45,2.10,0,1.95,'sand',3,'stone'); W=h.timber_box(-2.48,2.48,-1.60,2.18,2.02,3.75,.82); h.gable(-2.48,2.48,-1.60,2.18,3.75,5.75,'x',.30,.26,.10,'roof','timber')
for u in(.62,2.35,4.08): h.door(B[0],u,.98,1.62,'stone',u==2.35,True,'door' if u==2.35 else 'glass')
h.block((0,-1.82,0),(1.7,.66,.10),'stone'); h.block((0,-1.70,.10),(1.4,.44,.08),'stone')
for u in(.55,1.38,2.48,3.58,4.41): h.window(W[0],u,.62,.42,.68,True,u in(.55,2.48,4.41))
for w,L in((W[1],3.78),(W[3],3.78)): [h.window(w,u,.62,.42,.66,True,f) for u,f in((.8,1),(1.89,0),(2.98,1))]
for w in(B[1],B[3]): [h.window(w,u,.70,.42,.64,False,False,False,'stone') for u in(.8,1.78,2.75)]
[h.window(W[2],u,.62,.42,.66) for u in(.8,1.9,3.0,4.1)]; [h.window(B[2],u,.70,.42,.64,False,False,False,'stone') for u in(.9,2.35,3.8)]
T=h.stone_box(-.72,.72,-1.72,-.35,3.7,5.55,'sand',4,'stone'); 
for w in T: h.slab(w,-.05,w.L+.05,1.78,1.90,0,.10,'stone',1.05); h.slab(w,-.03,w.L+.03,.06,.16,0,.06,'stone')
f=T[0]; c=f.at(.72,1.02,.05); n=20
h.face([c+f.d*.40*math.cos(TAU*k/n)+Z*.40*math.sin(TAU*k/n) for k in range(n)],'timber',.95,f.n); h.face([c+f.n*.015+f.d*.335*math.cos(TAU*k/n)+Z*.335*math.sin(TAU*k/n) for k in range(n)],'plaster',1.05,f.n)
for k in range(12): a=TAU*k/12; p=c+f.n*.025+f.d*.27*math.cos(a)+Z*.27*math.sin(a); h.dab(p,f.n,.022,.022,'iron',.7,f.n,0,4)
for a,l in((.9,.24),(2.3,.17)): p=c+f.n*.03; q=p+(f.d*math.cos(a)+Z*math.sin(a))*l; m=(f.d*-math.sin(a)+Z*math.cos(a))*.018; h.quad([p-m,p+m,q+m*.4,q-m*.4],'iron',.8,f.n)
for x in(-.60,.60):
    for y in(-1.62,-.46): h.bar((x,y,5.55),(x,y,6.55),.07)
h.solid((0,-1.03,6.05),(.24,.24,.28),'gold',lambda d:.65+.35*d.z); h.limb([(0,-1.03,5.75),(0,-1.03,5.90)],[.30,.22],'gold',9,.8); h.bar((-.6,-1.03,6.42),(.6,-1.03,6.42),.04); h.block((0,-1.03,6.5),(1.42,1.40,.10),'timber'); h.spire(0,-1.03,.70,6.60,8.35,4,.16)
h.dormer(-1.55,-1.30,-.2,4.22,.64,.52); h.dormer(1.55,-1.30,-.2,4.22,.64,.52); h.dormer(-1.2,1.9,.9,4.22,.64,.52); h.dormer(1.2,1.9,.9,4.22,.64,.52)
h.chimney(1.85,1.2,4.6,6.30,.40); h.chimney(-1.85,1.2,4.6,6.25,.40)
h.banner(B[0],1.48,1.98,.44,1.15); h.banner(B[0],3.22,1.98,.44,1.15); h.lamp(B[0],1.72,1.25) ; h.lamp(B[0],2.98,1.25)
h.ivy(B[1],2.9,3.4,.5,9); h.ivy(B[0],.06,2.9,.10,5); h.ivy(B[3],.7,2.4,.5,6); h.ivy(B[2],1.5,2.8,1.1,10)
for x in(-1.55,1.55): h.shrub(x-.75*(1 if x>0 else -1)*-1,-1.95,.26,24,'bloom' if x>0 else 'gold')
h.done()
# ===== storehouse, 3 x 3 cells: tall doors, a hoist and goods outside
h=House('h_storehouse'); B=h.stone_box(-2.05,2.05,-1.55,2.15,0,2.05,'stone',5,'sand'); W=h.plank_box(-2.12,2.12,-1.62,2.22,2.05,3.10); h.gable(-2.12,2.12,-1.62,2.22,3.10,5.15,'y',.32,.30,.12,'roof','plank')
h.door(B[0],2.05,1.55,1.80,'timber',False); h.slab(B[0],2.02,2.08,.02,1.8,.06,.08,'timber',.6); g=h.gables[0]; h.slab(g,1.72,2.52,.05,1.05,0,.06,'timber',.9); [h.quad([g.at(1.78+.17*i,.09,.07),g.at(1.94+.17*i,.09,.07),g.at(1.94+.17*i,1.0,.07),g.at(1.78+.17*i,1.0,.07)],'door',R.uniform(.8,1),g.n) for i in range(4)]
h.bar((0,-1.6,4.62),(0,-2.55,4.62),.07); h.bar((0,-1.62,4.15),(0,-2.25,4.60),.04); h.bar((0,-2.42,4.60),(0,-2.42,2.55),.012,'iron'); h.block((0,-2.42,2.12),(.44,.44,.42),'plank',.3); h.block((0,-2.42,2.30),(.47,.47,.05),'iron',.3)
[h.slit(B[0],u,1.0,.16,.42) for u in(.55,3.55)]; [h.window(B[k],u,.95,.40,.50,False,False,False,'sand') for k in(1,3) for u in(.75,1.85,2.95)]; [h.window(B[2],u,.95,.40,.5,False,False,False,'sand') for u in(1.0,3.0)]; h.window(h.gables[1],2.12,.4,.4,.5,False); h.lamp(B[0],1.0,1.55)
h.barrel(1.72,-2.05,.24,.54); h.barrel(2.25,-1.85,.24,.54); h.barrel(1.98,-2.40,.20,.46); h.block((-1.62,-2.0,0),(.62,.56,.50),'plank',.1); h.block((-1.58,-2.0,.50),(.44,.42,.36),'plank',-.25); h.block((-2.25,-1.95,0),(.46,.46,.40),'plank',.4)
for x,y,r in((-1.05,-2.15,.22),(-.82,-1.95,.20),(2.45,-.9,.23),(2.42,-.4,.21)): h.solid((x,y,r*.85),(r,r*.9,r*1.0),'sand',lambda d:.72+.25*d.z,ICO1,.12); h.limb([(x,y,r*1.6),(x,y,r*2.1)],[r*.25,r*.4],'sand',6,.9)
h.ivy(B[1],3.0,2.3,.5,8); h.ivy(B[3],1.0,2.2,.6,7); h.ivy(B[2],1.2,2.2,1.0,9); h.ivy(B[0],.10,1.8,.12,3); h.done()
# ===== woodcutter, 2 x 2: open saw shed next to a small house
h=House('h_woodcutter'); h.stone_box(-1.62,.20,-.55,1.35,0,.28,'stone',7); W=h.plank_box(-1.58,.16,-.50,1.30,.28,1.85); h.gable(-1.58,.16,-.50,1.30,1.85,3.05,'y',.26,.24,.05,'roof','plank')
h.door(W[0],.62,.62,1.22,'timber',False); h.block((-.96,-.72,0),(.8,.34,.15),'stone'); h.window(W[0],1.34,.55,.32,.44,False); h.window(W[3],.9,.55,.38,.46); h.window(h.gables[0],.87,.26,.26,.34,False); h.chimney(-1.10,.75,2.0,3.40,.34)
h.shed(W[1],.0,1.80,1.18,1.62,1.62,'roof',True,0,.24); h.logs(1.0,.80,0,1.35,4,.115,'x'); h.bar((.55,-.15,0),(.85,-.15,.62),.035); h.bar((.85,-.15,0),(.55,-.15,.62),.035); h.bar((1.35,-.15,0),(1.65,-.15,.62),.035); h.bar((1.65,-.15,0),(1.35,-.15,.62),.035); h.limb([(.35,-.15,.60),(1.80,-.15,.60)],[.12,.12],'plank',7)
h.limb([(-.35,-1.30,0),(-.35,-1.30,.34)],[.24,.21],'plank',9); h.face([Vector((-.35+.21*math.cos(TAU*k/9),-1.30+.21*math.sin(TAU*k/9),.342)) for k in range(9)],'gold',.9,Z); h.bar((-.35,-1.30,.36),(-.02,-1.42,.86),.022); h.quad([Vector((-.44,-1.30,.32)),Vector((-.26,-1.26,.34)),Vector((-.28,-1.28,.52)),Vector((-.42,-1.31,.50))],'iron',1.1,Vector((0,-1,0)))
h.logs(1.15,-1.45,0,1.2,2,.13,'x'); [h.dab((R.uniform(-.9,.6),R.uniform(-1.75,-1.0),.02),Z,.06,.035,'gold',R.uniform(.7,1)) for _ in range(26)]; h.ivy(W[3],1.3,1.6,.4,5); h.ivy(W[2],1.0,1.6,.6,6); h.shrub(-1.75,-.7,.2); h.done()
# ===== stonecutter, 2 x 2: stone hut with a wooden crane
h=House('h_quarry'); B=h.stone_box(-1.60,.35,-.35,1.40,0,1.60,'slate',6,'stone'); h.gable(-1.60,.35,-.35,1.40,1.60,2.80,'x',.24,.22,.06,'roof','timber'); h.door(B[0],1.35,.68,1.28); h.window(B[0],.55,.62,.36,.46); h.window(B[3],.85,.62,.36,.46); h.window(B[1],.85,.62,.36,.46,False); h.chimney(-1.18,.95,1.8,3.20,.36,'stone')
c=Vector((1.18,.55,0))
for x,y in((-.42,-.42),(.42,-.42),(.42,.42),(-.42,.42)): h.bar(c+Vector((x*1.2,y*1.2,0)),c+Vector((x*.35,y*.35,2.55)),.06)
for v in(.75,1.6):
    k=1.2-.85*v/2.55; q=[c+Vector((x*k,y*k,v)) for x,y in((-.42,-.42),(.42,-.42),(.42,.42),(-.42,.42))]; [h.bar(q[i],q[(i+1)%4],.035) for i in range(4)]
h.bar(c+Vector((0,.55,2.60)),c+Vector((0,-1.55,2.95)),.065); h.block(c+Vector((0,0,2.52)),(.42,.42,.09),'timber'); h.bar(c+Vector((0,-1.42,2.90)),c+Vector((0,-1.42,1.12)),.013,'iron'); h.block(c+Vector((0,-1.42,.72)),(.46,.38,.38),'stone',.3,1.1); h.block(c+Vector((0,.62,2.35)),(.30,.30,.30),'slate')
for x,y,s2,t in((-.95,-1.25,.50,.2),(-.30,-1.35,.42,-.3),(-.62,-1.60,.34,.5),(.25,-1.55,.30,.1)): h.block((x,y,0),(s2,s2*.8,s2*.72),'stone',t,R.uniform(.9,1.1))
h.block((-.88,-1.22,.36),(.36,.30,.28),'stone',-.4,1.05); h.ivy(B[3],.5,1.6,.4,5); h.ivy(B[2],.9,1.6,.7,6); h.ivy(B[0],.12,1.3,.1,2); [h.dab((R.uniform(-1.2,1.6),R.uniform(-1.8,-.7),.02),Z,R.uniform(.05,.10),.05,'stone',R.uniform(.7,1.05)) for _ in range(24)]; h.done()
# ===== barn of the farm: 3.3 wide, stands in a corner of the field
h=House('h_farm_barn'); h.stone_box(-1.35,1.35,-1.05,1.25,0,.40,'stone',7); W=h.plank_box(-1.32,1.32,-1.02,1.22,.40,1.95,'door'); h.gable(-1.32,1.32,-1.02,1.22,1.95,3.35,'y',.28,.26,.08,'roof','plank')
h.slab(W[0],.72,1.92,-.38,1.22,0,.05,'timber',.95)
for i in range(6): a=.78+.18*i; h.quad([W[0].at(a+.006,-.36,.06),W[0].at(a+.174,-.36,.06),W[0].at(a+.174,1.17,.06),W[0].at(a+.006,1.17,.06)],'door',R.uniform(.82,1),W[0].n)
for a,b in(((.80,-.30),(1.30,1.12)),((1.30,-.30),(.80,1.12)),((1.34,-.30),(1.84,1.12)),((1.84,-.30),(1.34,1.12))): h.beam(W[0],a,b,.06,.085,'plaster')
g=h.gables[0]; h.slab(g,1.02,1.62,.12,.66,0,.05,'timber'); h.quad([g.at(1.07,.16,.06),g.at(1.57,.16,.06),g.at(1.57,.62,.06),g.at(1.07,.62,.06)],'glass',.6,g.n); [h.dab(g.at(R.uniform(1.05,1.6),R.uniform(.10,.30),R.uniform(.06,.12)),g.n+Z*.5,.10,.03,'hay',R.uniform(.8,1.1)) for _ in range(18)]
h.window(W[1],.7,.55,.36,.42,False); h.window(W[1],1.55,.55,.36,.42,False); h.window(W[3],1.1,.55,.36,.42,False)
for x,y,r in((1.42,-1.32,.34),(-1.42,-1.30,.30)):
    for k in range(70): d=Vector((R.gauss(0,1),R.gauss(0,1),abs(R.gauss(0,.9)))).normalized(); h.dab(Vector((x,y,0))+Vector((d.x*r*(1.05-.5*d.z),d.y*r*(1.05-.5*d.z),d.z*r*1.7)),d+Z*.2,.13,.035,'hay',.62+.42*d.z+R.uniform(-.06,.08),d+Z*.4)
    h.solid((x,y,.0),(r*.92,r*.92,r*1.55),'hay',lambda d:.55+.2*d.z)
h.ivy(W[3],.5,1.5,.4,5); h.ivy(W[2],1.4,1.6,.8,6); h.bar((0,.1,3.4),(0,.1,3.95),.02,'iron'); h.bar((-.20,.1,3.86),(.20,.1,3.86),.012,'iron'); h.quad([Vector((.20,.1,3.79)),Vector((.32,.1,3.86)),Vector((.20,.1,3.93))],'gold',1,Vector((0,-1,0))); h.quad([Vector((-.12,.1,3.87)),Vector((.06,.1,3.87)),Vector((.12,.1,4.06)),Vector((-.02,.1,3.97)),Vector((-.18,.1,4.05))],'gold',.95,Vector((0,-1,0))); h.done()
# ===== hunter, 2 x 2: steep hut with hides on a frame
h=House('h_hunter'); h.stone_box(-1.45,.75,-.60,1.35,0,.36,'stone',7); W=h.log_box(-1.42,.72,-.56,1.32,.36,1.45); h.gable(-1.42,.72,-.56,1.32,1.45,3.35,'y',.42,.34,.05,'roof','plank')
h.door(W[0],1.07,.66,1.22,'timber',False); h.block((-.35,-.80,0),(.95,.42,.18),'stone'); h.block((-.35,-.70,.18),(.80,.26,.14),'stone'); h.window(W[0],.42,.42,.30,.40,False); h.window(W[0],1.74,.42,.30,.40,False); g=h.gables[0]; h.window(g,1.07,.36,.34,.42,True); h.window(W[1],.95,.40,.36,.42); h.window(W[3],.95,.40,.36,.42)
p=g.at(1.07,1.16,.06); h.solid(p,(.07,.05,.09),'plaster')
for d in(-1,1): h.bar(p+Vector((d*.03,-.02,.05)),p+Vector((d*.20,-.05,.22)),.016,'plaster'); h.bar(p+Vector((d*.20,-.05,.22)),p+Vector((d*.18,-.06,.40)),.012,'plaster'); h.bar(p+Vector((d*.12,-.04,.15)),p+Vector((d*.08,-.06,.30)),.011,'plaster')
h.chimney(.30,.75,2.0,3.75,.36,'stone')
for x in(1.05,1.85): h.bar((x,-.75,0),(x,-.75,1.30),.042)
h.bar((.95,-.75,1.25),(1.95,-.75,1.25),.035); h.cloth((1.12,-.77,1.22),(1.45,-.77,1.22),.66,'sand',.10); h.cloth((1.50,-.77,1.22),(1.80,-.77,1.22),.54,'timber',.12)
c=Vector((1.45,.75,.62)); h.solid(c,(.36,.10,.36),'hay',lambda d:.8); [h.face([c+Vector((0,-.11-.006*i,0))+Vector((r*math.cos(TAU*k/12),0,r*math.sin(TAU*k/12))) for k in range(12)],col,1,Vector((0,-1,.2))) for i,(r,col) in enumerate(((.32,'plaster'),(.22,'bloom'),(.12,'plaster'),(.06,'gold')))]; [h.bar((1.45+d*.25,.85,0),(1.45+d*.08,.80,1.0),.032) for d in(-1,1)]
h.logs(-1.72,.4,0,.8,2,.09,'y'); h.ivy(W[3],1.3,1.2,.4,5); h.ivy(W[2],1.2,1.3,.7,6); h.shrub(-1.65,-.85,.24); h.shrub(.95,-1.3,.18,12); h.done()
# ===== small things around the town; names start with q_, same sizes as the older props
def disc(h,x,y,z,r,color,light,n=9): h.face([Vector((x+r*math.cos(TAU*k/n),y+r*math.sin(TAU*k/n),z)) for k in range(n)],color,light,Z)
def crate(h,x,y,z,a,turn=0,color='plank'):
    h.block((x,y,z),(a,a,a),color,turn,R.uniform(.82,.95)); m=Matrix.Rotation(turn,3,'Z')
    for sx in(-1,1):
        for sy in(-1,1): p=Vector((x,y,z))+m@Vector((sx*a*.46,sy*a*.46,0)); h.block(p,(a*.16,a*.16,a*1.03),'timber',turn,1.05)
    for v in(.06,.86): h.block((x,y,z+a*v),(a*1.05,a*1.05,a*.12),'timber',turn,1.0)
def sack(h,x,y,r,color='sand'): h.solid((x,y,r*.85),(r,r*.92,r*1.05),color,lambda d:.74+.25*d.z,ICO2,.12); h.limb([(x,y,r*1.7),(x+.01,y,r*2.05)],[r*.24,r*.42],color,7,.95); h.limb([(x,y,r*1.72),(x,y,r*1.78)],[r*.29,r*.29],'timber',7,.8)
def pot(h,x,y,r,t,color='roof',plant=None):
    h.limb([(x,y,0),(x,y,t*.55),(x,y,t)],[r*.62,r,r*.82],color,10,.95); h.limb([(x,y,t),(x,y,t+.03)],[r*.95,r*.95],color,10,1.05); disc(h,x,y,t+.01,r*.75,'door',.6)
    if plant:
        for i in range(22): d=Vector((R.gauss(0,1),R.gauss(0,1),abs(R.gauss(0,1)))).normalized(); h.dab(Vector((x,y,t+.05))+Vector((d.x*r*1.1,d.y*r*1.1,d.z*r*1.5)),d+Z*.3,.055,.042,plant if i%3==0 else 'leaf',R.uniform(.7,1.05),d+Z*.4,None,6,.25)
h=House('q_barrel'); h.barrel(0,0,.17,.42); h.barrel(.27,.02,.12,.28); h.done()
h=House('q_barrels'); h.barrel(-.18,-.02,.17,.42); h.barrel(.16,.0,.15,.37); h.done()
h=House('q_crate'); crate(h,-.08,0,0,.34,.15); crate(h,.25,.02,0,.22,-.4); h.done()
h=House('q_crates'); crate(h,-.20,0,0,.36,.08); crate(h,.21,.02,0,.33,-.12); crate(h,.0,.02,.35,.28,.35); h.done()
h=House('q_sacks'); sack(h,-.13,.02,.15); sack(h,.12,-.02,.14); sack(h,-.02,-.20,.13,'hay'); h.done()
h=House('q_logs'); h.logs(0,0,0,.78,3,.12,'x'); h.bar((-.36,-.42,0),(-.36,-.42,.42),.03); h.bar((.36,.42,0),(.36,.42,.42),.03); h.done()
h=House('q_firewood')
for x in(-.36,.36): h.bar((x,.12,0),(x,.12,.52),.026); h.bar((x,-.12,0),(x,-.12,.52),.026)
for k in range(5):
    for i in range(7): r=R.uniform(.040,.054); x=-.29+.097*i+(.04 if k%2 else 0)*(-1 if i>5 else 1); z=.055+k*.092; h.limb([(x,-.15,z),(x,.15,z)],[r,r],'plank',6,R.uniform(.72,.98)); h.face([Vector((x+r*math.cos(TAU*q/6),-.152,z+r*math.sin(TAU*q/6))) for q in range(6)],'gold',R.uniform(.75,.95),Vector((0,-1,0)))
h.done()
h=House('q_blocks'); h.block((-.22,-.05,0),(.42,.34,.26),'stone',.1); h.block((.20,-.02,0),(.36,.32,.22),'stone',-.15,.95); h.block((-.05,-.04,.26),(.34,.28,.19),'stone',.35,1.08); h.block((.05,-.42,0),(.30,.24,.18),'stone',.6,1.0); h.done()
def wheel(h,x,y,r):
    n=12
    for k in range(n):
        a,b=TAU*k/n,TAU*(k+1)/n; q=lambda t,m:Vector((x+r*m*math.cos(t),y,r+r*m*math.sin(t)))
        for o,nn in((-.022,-1),(.022,1)): h.face([q(a,1)+Vector((0,o,0)),q(b,1)+Vector((0,o,0)),q(b,.80)+Vector((0,o,0)),q(a,.80)+Vector((0,o,0))],'timber',.95,Vector((0,nn,0)))
        h.face([q(a,1)-Vector((0,.022,0)),q(b,1)-Vector((0,.022,0)),q(b,1)+Vector((0,.022,0)),q(a,1)+Vector((0,.022,0))],'iron',1,q(a,1)-q(a,0))
        if k%2==0: h.bar(q(a,0),q(a,.85),.016)
    h.solid((x,y,r),.045,'iron')
h=House('q_cart'); h.block((-.05,0,.30),(.90,.46,.05),'plank')
for y in(-.23,.23): h.block((-.05,y,.35),(.90,.03,.17),'plank',0,1.05); wheel(h,-.10,y*1.32,.23); h.bar((-.45,y*.8,.34),(-.95,y*.6,.26),.024)
for x in(-.5,.4): h.block((x,0,.35),(.03,.46,.17),'plank',0,.95)
for i in range(3): sack(h,-.32+.28*i,R.uniform(-.05,.05),.14); 
for q in range(len(h.v)-1,-1,-1): pass
h.done()
h=House('q_pots'); pot(h,-.18,0,.15,.26,'roof','bloom'); pot(h,.12,.05,.11,.20,'sand','gold'); pot(h,.0,-.22,.10,.16,'slate','bloom'); h.done()
h=House('q_planter'); h.block((0,0,0),(.46,.46,.24),'timber'); h.block((0,0,.23),(.40,.40,.02),'door',0,.6)
for i in range(46): x,y=R.uniform(-.22,.22),R.uniform(-.22,.22); z=R.uniform(.27,.50); h.dab((x,y,z),(x*2,y*2,.8),.055,.045,R.choice(['leaf','leaf','bloom','gold','plaster']),R.uniform(.7,1.05),Vector((x*2,y*2,1)),None,6,.25)
h.done()
h=House('q_urn'); h.block((0,0,0),(.34,.34,.10),'stone'); h.limb([(0,0,.10),(0,0,.20),(0,0,.36),(0,0,.52)],[.09,.08,.20,.17],'sand',11,1); h.limb([(0,0,.52),(0,0,.56)],[.21,.21],'sand',11,1.06)
for i in range(60): d=Vector((R.gauss(0,1),R.gauss(0,1),abs(R.gauss(0,1)))).normalized(); h.dab(Vector((0,0,.58))+Vector((d.x*.25,d.y*.25,d.z*.30)),d+Z*.2,.058,.045,'bloom' if i%3==0 else 'leaf',.62+.4*d.z,d+Z*.4,None,6,.25)
h.done()
h=House('q_well')
for v in(0,.20):
    for k in range(12): a=TAU*(k+(.5 if v else 0))/12; h.block((.40*math.cos(a),.40*math.sin(a),v),(.20,.22,.20),'stone',a,R.uniform(.84,1.08))
disc(h,0,0,.34,.32,'glass',.9)
for x in(-.44,.44): h.bar((x,0,0),(x,0,1.22),.04)
h.bar((-.52,0,.98),(.66,0,.98),.03); h.bar((.66,0,.98),(.66,0,.80),.02); h.gable(-.42,.42,-.30,.30,1.20,1.52,'x',.08,.08,0,'roof','plank'); h.block((0,0,.62),(.17,.17,.17),'timber'); h.bar((0,0,.78),(0,0,.98),.008,'iron'); h.done()
h=House('q_lamp'); h.block((0,0,0),(.17,.17,.12),'stone'); h.bar((0,0,.1),(0,0,1.62),.034,'timber',1,6); h.bar((0,0,1.55),(.26,0,1.55),.02); h.bar((0,0,1.36),(.15,0,1.54),.014); h.bar((.23,0,1.55),(.23,0,1.49),.008,'iron')
h.block((.23,0,1.45),(.17,.17,.035),'iron'); h.block((.23,0,1.235),(.16,.16,.03),'iron')
for x in(-.06,.06):
    for y in(-.06,.06): h.bar((.23+x,y,1.26),(.23+x,y,1.46),.009,'iron')
h.done(); h=House('q_lamp_glass'); h.block((.23,0,1.27),(.12,.12,.18),'gold'); h.done()
h=House('q_bench'); h.limb([(-.34,0,.13),(.34,0,.13)],[.13,.125],'plank',9,.9); h.block((0,0,.215),(.62,.17,.035),'gold',0,.9)
for e in(-1,1): h.face([Vector((e*.342,.128*math.cos(TAU*k/9),.13+.128*math.sin(TAU*k/9))) for k in range(9)],'gold',.85,Vector((e,0,0)))
h.done()
h=House('q_campfire')
for k in range(11): a=TAU*k/11; h.block((.36*math.cos(a),.36*math.sin(a),-.03),(R.uniform(.13,.18),R.uniform(.14,.19),R.uniform(.12,.17)),'stone',a+R.uniform(-.3,.3),R.uniform(.8,1.1))
disc(h,0,0,.012,.33,'iron',.6,12)
for k in range(6): a=TAU*k/6+.3; h.limb([(.24*math.cos(a),.24*math.sin(a),.03),(-.02*math.cos(a),-.02*math.sin(a),.22)],[.045,.035],'timber',6,R.uniform(.5,.85))
h.done()
h=House('q_tripod')
for k in range(3): a=TAU*k/3+math.pi/2+math.pi; h.bar((.40*math.cos(a),.40*math.sin(a),0),(-.03*math.cos(a),-.03*math.sin(a),1.0),.02)
h.bar((0,0,.95),(0,0,.66),.007,'iron'); h.done()
def rock(name,parts):
    h=House(name)
    for c,r,sd in parts:
        c=Vector(c); o=Vector((sd*3.1,sd*1.7,0)); vs,fs=ICO2; q=[]
        for d in vs: f=1+.34*noise.noise(d*1.15+o)+.10*noise.noise(d*3.1+o); p=Vector((d.x*r[0]*f,d.y*r[1]*f,d.z*r[2]*f)); p.z=max(p.z,-.05-c.z); q.append(c+p)
        # flat broken faces: neighbours that point the same way share one shade
        for f in fs:
            n=(q[f[1]]-q[f[0]]).cross(q[f[2]]-q[f[0]])
            if n.length<1e-6: continue
            n.normalize(); m=Vector([round(x*1.6)/1.6 for x in n]); m=m.normalized() if m.length>0 else n; mid=sum((q[i] for i in f),Vector())/3
            h.quad([q[i] for i in f],'stone',.64+.38*max(0,m.z)+.06*noise.noise(m*4+o),m,.5+.45*noise.noise(m*2.3+o))
        for _ in range(int(26*r[0]*r[1]/.3)):
            d=Vector((R.gauss(0,.6),R.gauss(0,.6),1)).normalized(); p=c+Vector((d.x*r[0],d.y*r[1],d.z*r[2]))*(1+.34*noise.noise(d*1.15+o)); h.dab(p+d*.02,d,R.uniform(.06,.11),.055,'leaf',R.uniform(.62,.95),d+Z*.3)
    h.done()
rock('q_rock_big',[((-.12,.05,.30),(.56,.46,.56),1.3),((.42,-.18,.16),(.34,.30,.32),4.2),((-.45,-.30,.10),(.24,.22,.22),7.7)])
rock('q_rock_small',[((-.05,.03,.10),(.30,.24,.24),2.4),((.24,-.12,.05),(.15,.14,.13),5.1)])
# things for the surroundings of homes and work places
h=House('q_fence'); h.fence([(-1.0,0),(1.0,0)],.50); h.done()
h=House('q_seat')
for y in(-.10,.02,.14): h.block((0,y,.30),(.92,.10,.035),'plank',0,R.uniform(.9,1.05))
for x in(-.36,.36): h.block((x,.02,0),(.07,.34,.30),'timber'); h.bar((x,.17,.28),(x,.22,.68),.026)
for v in(.46,.60): h.block((0,.205,v),(.92,.03,.09),'plank',0,1)
h.done()
h=House('q_laundry')
for x in(-.85,.85): h.bar((x,0,0),(x,0,1.15),.032); h.bar((x,-.16,1.08),(x,.16,1.08),.02)
h.bar((-.85,0,1.10),(.85,0,1.10),.007,'plaster')
for x,w2,d2,col in((-.55,.42,.50,'plaster'),(-.08,.34,.42,'shutter'),(.34,.26,.58,'bloom'),(.65,.22,.36,'gold')): h.cloth((x-w2/2,0,1.09),(x+w2/2,0,1.09),d2,col,0,1.0)
h.done()
h=House('q_vegetables')
for i in range(3):
    x=-.56+.56*i; h.limb([(x,-.78,.0),(x,.78,.0)],[.17,.17],'door',7,.9)
    for j in range(5):
        y=-.62+.31*j; k=[('leaf',.13),('gold',.09),('bloom',.08)][i]
        for q in range(9): a=q*2.4; r=.03+.012*q; h.dab((x+r*math.cos(a),y+r*math.sin(a),.20+.07*(1-q/9)),(math.cos(a)*q*.12,math.sin(a)*q*.12,1),.075,.055,'leaf',.70+.04*q,Z,a,6,.25)
        if i: h.solid((x,y,.22),(k[1],k[1],k[1]*.85),k[0],lambda d:.75+.25*d.z)
h.done()
h=House('q_beehive'); h.block((0,0,0),(.42,.42,.22),'timber')
for k in range(5): r=.21*math.cos(k*.27); h.limb([(0,0,.22+.085*k),(0,0,.22+.085*k+.09)],[r,r*.94],'hay',10,.8+.05*k)
h.solid((0,0,.645),(.085,.085,.05),'hay'); h.dab((0,-.205,.29),(0,-1,0),.045,.035,'glass',.6,Vector((0,-1,0))); h.done()
h=House('q_haystack')
for k in range(150): d=Vector((R.gauss(0,1),R.gauss(0,1),abs(R.gauss(0,.9)))).normalized(); w2=.62*(1.08-.5*d.z); h.dab(Vector((d.x*w2,d.y*w2,d.z*1.05)),d+Z*.2,.17,.04,'hay',.60+.42*d.z+R.uniform(-.06,.10),d+Z*.4)
h.solid((0,0,0),(.56,.56,.98),'hay',lambda d:.52+.25*d.z,ICO2); h.bar((0,0,.8),(.03,0,1.32),.025); h.done()
h=House('q_sawbuck')
for x in(-.32,.32): h.bar((x,-.24,0),(x,.20,.62),.03); h.bar((x,.24,0),(x,-.20,.62),.03)
h.bar((-.32,0,.30),(.32,0,.30),.024); h.limb([(-.62,0,.52),(.62,0,.52)],[.11,.105],'plank',8,.9); disc(h,.45,-.42,.012,.16,'gold',.8); [h.dab((R.uniform(-.6,.6),R.uniform(-.5,.4),.015),Z,.05,.03,'gold',R.uniform(.7,1)) for _ in range(22)]
for e in(-1,1): h.face([Vector((e*.622,.107*math.cos(TAU*k/8),.52+.107*math.sin(TAU*k/8))) for k in range(8)],'gold',.9,Vector((e,0,0)))
h.done()
h=House('q_stump'); h.limb([(0,0,0),(0,0,.30)],[.24,.20],'plank',9,.85); disc(h,0,0,.302,.20,'gold',.9); h.bar((.02,0,.30),(.30,-.10,.74),.02); h.quad([Vector((-.08,.02,.28)),Vector((.09,.0,.30)),Vector((.07,.0,.45)),Vector((-.06,.02,.43))],'iron',1.1,Vector((0,-1,0))); h.done()
h=House('q_rubble')
for i in range(15): a=i*2.4; r=.11*math.sqrt(i); s2=R.uniform(.12,.22); h.block((r*math.cos(a)*1.4,r*math.sin(a)*1.1,max(0,.16-.05*i)),(s2,s2*.8,s2*.7),'stone',R.random()*3,R.uniform(.82,1.08))
h.done()
h=House('q_rack')
for x in(-.55,.55): h.bar((x,0,0),(x,0,1.20),.036)
h.bar((-.66,0,1.14),(.66,0,1.14),.03); h.cloth((-.46,-.02,1.12),(-.06,-.02,1.12),.66,'sand',.10); h.cloth((.04,-.02,1.12),(.44,-.02,1.12),.56,'timber',.12); h.done()
# ===== training yard, 3 x 3: sand ring with straw dummies, targets and an open shed for weapons
h=House('h_training_yard')
disc(h,0,0,.03,2.62,'sand',.98,26); disc(h,0,0,.036,1.75,'gold',.62,22); disc(h,0,0,.042,1.62,'sand',.92,22)
for k in range(46):
    a=TAU*k/46
    if abs(math.sin(a/1)+1)>.05: s2=R.uniform(.20,.32); h.block((2.66*math.cos(a),2.66*math.sin(a),0),(s2,s2*.75,R.uniform(.10,.20)),'stone',a+R.uniform(-.3,.3),R.uniform(.82,1.08))
def dummy(x,y,turn,hat):
    q=Matrix.Rotation(turn,3,'Z'); at=lambda a,b,c:Vector((x,y,0))+q@Vector((a,b,c))
    h.bar(at(0,0,0),at(0,0,1.0),.055); h.limb([at(-.44,0,.92),at(.44,0,.92)],[.05,.05],'timber',6,.95)
    h.solid(at(0,0,.78),(.25,.21,.34),'hay',lambda d:.74+.26*d.z,ICO2,.10); h.solid(at(0,0,1.26),(.19,.18,.20),'sand',lambda d:.80+.2*d.z,ICO2,.06)
    for z in(.62,.92): h.limb([at(0,0,z),at(0,0,z+.06)],[.262,.255],'timber',10,.8)
    for e in(-1,1): h.solid(at(e*.42,0,.92),(.09,.09,.09),'hay',lambda d:.8+.2*d.z); h.dab(at(e*.07,-.185,1.30),q@Vector((0,-1,0)),.035,.035,'iron',.4,Z)
    if hat==1: h.limb([at(0,0,1.36),at(0,0,1.46),at(0,0,1.54)],[.215,.18,.05],'iron',10,1.0)
    if hat==2: h.limb([at(0,0,1.36),at(0,0,1.40),at(0,0,1.56)],[.33,.20,.10],'hay',12,1.0)
    for _ in range(10): a=R.uniform(0,TAU); r=R.uniform(.15,.42); h.dab((x+r*math.cos(a),y+r*math.sin(a),.05),Z,.09,.03,'hay',R.uniform(.7,1))
dummy(-1.75,-2.0,0,1); dummy(1.75,-2.0,0,2); dummy(-2.15,.15,-math.pi/2,2); dummy(2.15,.15,math.pi/2,1)
def target(x,y,turn):
    q=Matrix.Rotation(turn,3,'Z'); at=lambda a,b,c:Vector((x,y,0))+q@Vector((a,b,c)); h.limb([at(0,.09,.86),at(0,-.07,.86)],[.44,.44],'hay',14,.9)
    for i,(r,c) in enumerate(((.42,'plaster'),(.31,'cloth'),(.20,'plaster'),(.10,'gold'))): h.face([at(r*math.cos(TAU*k/14),-.075-.007*i,.86+r*math.sin(TAU*k/14)) for k in range(14)],c,1,q@Vector((0,-1,.15)))
    for e in(-1,1): h.bar(at(e*.36,.24,0),at(e*.10,.10,1.42),.038)
    h.bar(at(.06,-.42,.98),at(.02,-.08,.88),.012,'plank'); h.dab(at(.065,-.43,.985),Vector((0,0,1)),.06,.05,'bloom',1)
target(0,-2.05,0)
# the shed: four posts, a tiled roof, a rack with swords, spears and shields
for x in(-1.35,1.35):
    for y in(1.15,2.45): h.bar((x,y,0),(x,y,1.62),.075); h.block((x,y,0),(.26,.26,.16),'stone')
for y in(1.15,2.45): h.bar((-1.55,y,1.60),(1.55,y,1.60),.065)
h.gable(-1.42,1.42,1.08,2.52,1.62,2.72,'x',.30,.24,.05,'roof','plank')
h.bar((-1.2,2.30,.55),(1.2,2.30,.55),.04); h.bar((-1.2,2.30,1.15),(1.2,2.30,1.15),.04)
for i,x in enumerate((-1.0,-.72,-.44)): h.bar((x,2.10,.05),(x+.02,2.26,1.50),.022,'plank'); h.limb([(x+.02,2.26,1.48),(x+.023,2.27,1.60),(x+.025,2.28,1.74)],[.02,.055,.004],'iron',4,1.05)
for x in(-.12,.12): h.limb([(x,2.16,.12),(x,2.22,.95)],[.012,.045],'iron',4,1.05); h.block((x,2.22,.94),(.22,.05,.05),'gold'); h.bar((x,2.22,.98),(x,2.23,1.18),.026,'timber')
for x,c in((.58,'cloth'),(1.02,'shutter')):
    for i,(r,k) in enumerate(((.25,'iron'),(.215,c),(.07,'gold'))): h.face([Vector((x+r*math.cos(TAU*j/12),2.20-.02*i,.72+r*1.15*math.sin(TAU*j/12))) for j in range(12)],k,1,Vector((0,-1,.2)))
h.barrel(-1.75,1.55,.21,.48); crate(h,1.86,1.62,0,.44,.3)
for x in(-2.35,2.35): h.bar((x,1.05,0),(x,1.05,2.75),.055); h.bar((x-.30,1.02,2.60),(x+.30,1.02,2.60),.03); h.cloth((x-.26,1.0,2.58),(x+.26,1.0,2.58),1.15,'shutter',.22); h.solid((x,1.05,2.80),(.09,.09,.09),'gold')
h.shrub(-2.55,-2.55,.26,10); h.shrub(2.55,2.6,.28,8,'gold'); h.shrub(2.5,-2.55,.22); h.done()
h=House('q_scaffold')   # stands around a 4 x 4 building site
for x in(-1.95,0,1.95):
    for y in(-1.95,1.95): h.bar((x,y,0),(x+R.uniform(-.03,.03),y,2.75+R.uniform(-.2,.15)),.045,'plank')
for y in(-1.95,1.95):
    for z in(1.0,2.05): h.bar((-2.1,y,z),(2.1,y,z+R.uniform(-.03,.03)),.036,'timber')
    h.bar((-1.9,y,.15),(-.05,y,1.95),.03,'timber')
for x in(-1.95,1.95):
    for z in(1.0,2.05): h.bar((x,-2.05,z),(x,2.05,z),.036,'timber')
for z in(1.05,2.10):
    for k in range(4): h.block((-.98+R.uniform(-.02,.02),-2.02+.13*k,z),(1.9,.115,.03),'plank',R.uniform(-.015,.015),R.uniform(.85,1.08))
for x in(1.05,1.40): h.bar((x,-2.55,0),(x,-2.0,2.35),.032,'plank')
for k in range(8): h.bar((1.05,-2.50+.066*k,.22+.28*k),(1.40,-2.50+.066*k,.22+.28*k),.02,'timber')
h.cloth((.2,-1.99,2.03),(.9,-1.99,2.03),.62,'cloth',0,1.0)
h.done()
# ===== bakery, 2 x 2: a stone house with a domed oven at its side and bread on a table
def loaf(h,x,y,z,r=.085,long=1.5,turn=0.0): m=Matrix.Rotation(turn,3,'Z'); d=m@Vector((1,0,0)); h.limb([Vector((x,y,z+r*.7))-d*r*long,Vector((x,y,z+r*.8)),Vector((x,y,z+r*.7))+d*r*long],[r*.45,r,r*.45],'gold',8,R.uniform(.78,.95)); [h.dab(Vector((x,y,z+r*1.72))+d*k*r*.7,Z,r*.10,r*.5,'sand',1.1) for k in(-1,0,1)]
def sign(h,w,u,v,shape):
    """a painted board on an iron arm"""
    h.bar(w.at(u,v,0),w.at(u,v,.62),.02,'iron'); h.bar(w.at(u,v-.22,0),w.at(u,v,.30),.014,'iron'); c=w.at(u,v-.30,.40); a,b=w.n,Z
    for e in(-.12,.12): h.bar(c+a*e+Z*.20,c+a*e+Z*.30,.008,'iron')
    for s2 in(-1,1):
        n=w.d*s2; k=lambda x,y,o=.03:c+a*x*s2+b*y+n*o; h.quad([k(-.22,-.19),k(.22,-.19),k(.22,.20),k(-.22,.20)],'timber',.95,n); h.quad([k(-.18,-.15,.036),k(.18,-.15,.036),k(.18,.16,.036),k(-.18,.16,.036)],'plaster',1.0,n)
        for p,col,l in shape: h.face([k(x,y,.044) for x,y in p],col,l,n)
ell=lambda cx,cy,a,b,n=10:[(cx+a*math.cos(TAU*k/n),cy+b*math.sin(TAU*k/n)) for k in range(n)]
h=House('h_bakery'); B=h.stone_box(-1.70,.65,-.55,1.40,0,1.55,'sand',5,'stone'); W=h.timber_box(-1.76,.71,-.62,1.46,1.55,2.35,.8,.0); h.gable(-1.76,.71,-.62,1.46,2.35,3.75,'x',.28,.24,.08,'roof','timber')
h.door(B[0],.62,.72,1.30,'stone',True,True); h.window(B[0],1.62,.50,.86,.62,False); h.shed(B[0],1.02,2.24,1.30,1.62,.62,'cloth',False,0); h.window(h.gables[1],1.0,.38,.30,.38,False); h.window(B[3],1.0,.55,.40,.52,True,True); h.window(B[2],.7,.55,.40,.52); h.window(B[2],1.6,.55,.40,.52); h.dormer(-.55,-.58,.4,2.72,.60,.48)
sign(h,B[0],.10,1.95,[(ell(0,.0,.13,.075),'gold',.85),(ell(-.05,.02,.02,.05,6),'sand',1.1),(ell(.03,.02,.02,.05,6),'sand',1.1)])
# the oven
c=Vector((1.22,.35,0))
for k in range(16): a=TAU*k/16; h.block(c+Vector((.62*math.cos(a),.62*math.sin(a),0)),(.26,.22,.48),'stone',a+math.pi/2,R.uniform(.82,1.04))
disc(h,c.x,c.y,.48,.70,'slate',.95,16)
for j in range(5):
    r0,r1=.60*math.cos(j/5*1.45),.60*math.cos((j+1)/5*1.45); z0,z1=.48+.58*math.sin(j/5*1.45),.48+.58*math.sin((j+1)/5*1.45); n=14-j*2
    for k in range(n):
        a,b=TAU*(k+.5*(j%2))/n,TAU*(k+.96+.5*(j%2))/n; p=lambda r,t,z:c+Vector((r*math.cos(t),r*math.sin(t),z)); m=(a+b)/2; h.quad([p(r0,a,z0),p(r0,b,z0),p(r1,b,z1),p(r1,a,z1)],'plaster' if (k+j)%5 else 'sand',R.uniform(.80,1.0),Vector((math.cos(m),math.sin(m),.4+j*.3)))
f=c+Vector((0,-.60,.50)); n=8; h.face([f+Vector((.27*math.cos(math.pi*k/n),0,.36*math.sin(math.pi*k/n))) for k in range(n+1)],'glass',1.25,Vector((0,-1,.1)))
for k in range(n): a,b=math.pi*k/n,math.pi*(k+1)/n; q=lambda r,t,o=-.03:f+Vector((r*math.cos(t),o,r*1.25*math.sin(t))); h.quad([q(.27,a),q(.27,b),q(.39,b),q(.39,a)],'stone',R.uniform(.86,1.1),Vector((0,-1,.1)))
h.block(f+Vector((0,-.12,-.08)),(.70,.30,.09),'stone',0,1.05); h.chimney(1.22,.72,.8,2.55,.30,'stone')
# table with bread, peel and flour sacks
h.block((1.05,-1.25,.50),(1.05,.50,.06),'plank'); [h.bar((1.05+x*.46,-1.25+y*.19,0),(1.05+x*.46,-1.25+y*.19,.52),.035) for x in(-1,1) for y in(-1,1)]
for x,y,t in((.68,-1.32,.2),(.92,-1.18,1.4),(1.14,-1.33,.1),(1.38,-1.20,1.2),(1.40,-1.38,.3)): loaf(h,x,y,.56,.085,1.5,t)
loaf(h,1.02,-1.28,.70,.085,1.5,.7); h.bar((1.86,-.62,0),(1.72,-.35,1.25),.02,'plank'); h.block((1.70,-.32,1.22),(.24,.03,.30),'plank',.3,1.05)
sack(h,-1.72,-1.02,.18,'plaster'); sack(h,-1.40,-1.15,.17,'plaster'); sack(h,-1.62,-1.32,.14,'sand'); h.logs(1.55,1.30,0,.62,2,.08,'x'); h.ivy(B[3],.5,1.6,.35,5); h.ivy(B[2],1.8,1.7,.5,6); h.shrub(-.35,-1.35,.18,14); h.lamp(B[0],1.06,1.12); h.done()
# ===== pasture, 3 x 3: a fenced meadow with a shelter for the sheep; the animals are drawn by the game
h=House('h_pasture'); e=2.78
h.fence([(-.55,-e),(-e,-e),(-e,e),(e,e),(e,-e),(.55,-e)],.62)
for x in(-.55,.55): h.bar((x,-e,0),(x,-e,1.45),.07)
h.bar((-.72,-e,1.42),(.72,-e,1.42),.055); h.block((0,-e-.02,1.02),(.56,.05,.30),'plank'); h.bar((-.18,-e,1.30),(-.18,-e,1.42),.01,'iron'); h.bar((.18,-e,1.30),(.18,-e,1.42),.01,'iron')
c=Vector((0,-e-.055,1.17)); h.face([c+Vector((x,0,y)) for x,y in ell(.0,.0,.12,.075)],'plaster',1.05,Vector((0,-1,0))); h.face([c+Vector((x,-.006,y)) for x,y in ell(-.13,.03,.05,.045,8)],'iron',.7,Vector((0,-1,0)))
a=Vector((.55,-e,0)); b=Vector((1.25,-e-.62,0))   # the gate stands open
for v in(.14,.34,.54): h.bar(a+Z*v,b+Z*v,.025)
h.bar(b,b+Z*.60,.034); h.bar(a+Z*.14,b+Z*.54,.02)
h.stone_box(-2.45,-.35,.95,2.45,0,.32,'stone',7); W=h.plank_box(-2.42,-.38,.98,2.42,.32,1.30); h.gable(-2.42,-.38,.98,2.42,1.30,2.35,'x',.34,.24,.10,'roof','plank')
h.slab(W[0],.45,1.60,-.30,.80,.0,.05,'timber',.9); w=W[0]; h.quad([w.at(.53,-.28,.055),w.at(1.52,-.28,.055),w.at(1.52,.72,.055),w.at(.53,.72,.055)],'glass',.35,w.n)
[h.dab(w.at(R.uniform(.55,1.5),R.uniform(-.28,-.12),R.uniform(.06,.18)),w.n+Z*.6,.11,.03,'hay',R.uniform(.75,1.05)) for _ in range(34)]; h.window(W[1],.72,.30,.30,.34,False); h.ivy(W[3],.7,1.3,.4,5); h.ivy(W[2],1.2,1.3,.6,6)
# trough, hay rack, wool sacks and shears on a bench
h.block((1.55,1.75,0),(1.25,.48,.30),'timber'); h.block((1.55,1.75,.26),(1.10,.34,.05),'glass',0,1.05)
for x in(1.0,2.3): h.bar((x,.35,0),(x,.35,.92),.04)
for z in(.42,.88): h.bar((1.0,.35,z),(2.3,.35,z),.03)
for i in range(70): h.dab((R.uniform(1.05,2.25),.35+R.uniform(-.17,.17),R.uniform(.42,.96)),(R.gauss(0,.6),-1,.8),.13,.03,'hay',R.uniform(.70,1.08),(0,-.3,1))
for x,y,r in((-1.95,.45,.22),(-1.55,.35,.24),(-1.72,.02,.20)): sack(h,x,y,r,'plaster'); [h.dab((x+R.uniform(-r,r)*.6,y+R.uniform(-r,r)*.6,r*1.75),Z,.07,.06,'plaster',1.05) for _ in range(7)]
for i in range(120): x,y=R.uniform(-2.6,2.6),R.uniform(-2.6,2.6); 0 if -2.7<x<-.1 and y>.6 else h.dab((x,y,.05),(R.gauss(0,.3),R.gauss(0,.3),1),.06,.02,'leaf' if i%4 else R.choice(['gold','bloom','plaster']),R.uniform(.7,1.0),(R.gauss(0,.3),R.gauss(0,.3),1))
h.shrub(-2.45,-2.35,.22,14,'gold'); h.shrub(2.40,-2.30,.24,18); h.done()
# ===== weaver, 2 x 2: a loom under a roof, dyed cloth on lines and vats of colour
h=House('h_weaver'); B=h.stone_box(-1.75,.35,-.30,1.40,0,.45,'stone',7); W=h.timber_box(-1.75,.35,-.30,1.40,.45,2.05,.7); h.gable(-1.75,.35,-.30,1.40,2.05,3.45,'y',.28,.26,.07,'roof','timber')
h.door(W[0],.58,.66,1.28,'timber',False); h.block((-1.17,-.52,0),(.86,.42,.22),'stone'); h.block((-1.17,-.45,.22),(.74,.24,.18),'stone'); h.window(W[0],1.52,.48,.40,.54,True,True); h.window(h.gables[0],1.05,.34,.34,.44,True); h.window(W[3],.55,.48,.38,.52); h.window(W[3],1.2,.48,.38,.52); h.window(W[2],1.05,.48,.38,.52); h.chimney(-1.25,.95,2.2,3.85,.34)
sign(h,W[0],1.98,1.36,[(ell(0,.0,.12,.11),'bloom',.95),(ell(-.03,.03,.06,.03,8),'plaster',1.0),(ell(.03,-.04,.05,.02,8),'plaster',.9)])
h.shed(W[1],.10,1.62,1.12,1.62,1.38,'roof',True,0)
# the loom
for y in(.02,.98): h.bar((.62,y,0),(.62,y,1.18),.045); h.bar((1.36,y,0),(1.36,y,.72),.04); h.bar((.62,y,.50),(1.36,y,.50),.03)
h.bar((.62,0,1.12),(.62,1.0,1.12),.05); h.bar((1.36,0,.70),(1.36,1.0,.70),.05); q=[Vector((.62,.10,1.14)),Vector((1.36,.10,.74)),Vector((1.36,.90,.74)),Vector((.62,.90,1.14))]; h.quad(q,'plaster',1.0,Vector((.5,0,1)))
for i in range(5): a,b=.35+.13*i,.35+.13*i+.085; p=lambda t,y:Vector((.62+.74*t,y,1.147-.40*t)); h.quad([p(a,.10),p(b,.10),p(b,.90),p(a,.90)],('cloth','gold','shutter','cloth','bloom')[i],1,Vector((.5,0,1)))
# lines with cloth
for x in(-.55,1.75): h.bar((x,-1.35,0),(x,-1.35,1.50),.04)
h.bar((-.55,-1.35,1.45),(1.75,-1.35,1.45),.012,'iron')
for i,(x,l,col) in enumerate(((-.45,.92,'cloth'),(.12,.78,'gold'),(.66,.98,'shutter'),(1.20,.80,'bloom'))): h.cloth((x,-1.36,1.44),(x+.46,-1.36,1.44),l,col,.04)
for i,(x,y,col) in enumerate(((-1.62,-1.15,'cloth'),(-1.18,-1.45,'shutter'),(1.72,-.75,'gold'))): h.limb([(x,y,0),(x,y,.20),(x,y,.40)],[.24,.26,.24],'timber',10,1); disc(h,x,y,.38,.22,col,1.0); [h.limb([(x,y,v-.02),(x,y,v+.02)],[.262,.262],'iron',10,.8) for v in(.09,.32)]
for x,y,col in((1.05,1.28,'plaster'),(1.35,1.30,'cloth'),(1.62,1.24,'bloom')): h.solid((x,y,.14),(.15,.15,.14),col,lambda d:.82+.2*d.z,ICO2,.05)
h.ivy(W[3],1.4,1.7,.4,5); h.ivy(W[2],.6,1.8,.6,6); h.shrub(-1.75,-.72,.18,12); h.done()
# ===== tavern, 3 x 3: two floors of timber, a round corner tower, tables outside
h=House('h_tavern'); B=h.stone_box(-2.45,1.75,-.75,2.30,0,1.60,'sand',4,'stone'); W=h.timber_box(-2.58,1.88,-.90,2.40,1.60,3.10,.82); h.gable(-2.58,1.88,-.90,2.40,3.10,5.05,'x',.32,.28,.12,'roof','timber')
h.door(B[0],2.10,1.02,1.50,'stone',True,True); h.block((-.35,-1.12,0),(1.5,.52,.09),'stone')
for u in(.62,3.42): h.window(B[0],u,.52,.72,.66,True,True)
for u in(.62,1.50,2.40,3.30): h.window(W[0],u,.48,.42,.62,True,u in(.62,2.40))
for w in(W[1],W[3]): [h.window(w,u,.48,.42,.60,True,u>1) for u in(.8,2.4)]
for u in(.8,2.2,3.6): h.window(W[2],u,.48,.42,.60)
for u in(1.0,2.4): h.window(B[3],u,.55,.44,.58,False)
h.window(B[2],1.2,.55,.44,.58,False); h.window(B[2],3.0,.55,.44,.58,False); h.window(h.gables[0],1.65,.45,.36,.50,False)
h.dormer(-1.45,-.70,.5,3.55,.70,.55,True); h.dormer(.70,-.70,.5,3.55,.70,.55,True); h.dormer(-.40,2.2,1.0,3.55,.66,.52)
# the tower on the corner
c=Vector((1.95,-.55,0))
def ring(z0,z1,r0,r1,color,n=10,l=1.0): [h.quad([c+Vector((r0*math.cos(a),r0*math.sin(a),z0)),c+Vector((r0*math.cos(b),r0*math.sin(b),z0)),c+Vector((r1*math.cos(b),r1*math.sin(b),z1)),c+Vector((r1*math.cos(a),r1*math.sin(a),z1))],color,[.82*l,.82*l,l,l],Vector((math.cos((a+b)/2),math.sin((a+b)/2),0))) for a,b in((TAU*k/n,TAU*(k+1)/n) for k in range(n))]
ring(0,1.70,.72,.72,'sand'); ring(1.70,1.84,.86,.86,'timber'); ring(1.84,3.55,.80,.80,'plaster'); ring(3.55,3.68,.88,.88,'timber')
for k in range(10): a=TAU*k/10; h.bar(c+Vector((.80*math.cos(a),.80*math.sin(a),1.84)),c+Vector((.80*math.cos(a),.80*math.sin(a),3.55)),.05)
for k in range(40): a=R.uniform(0,TAU); z=R.uniform(.05,1.5); h.block(c+Vector((.70*math.cos(a),.70*math.sin(a),z)),(.10,R.uniform(.18,.30),.14),'stone',a,R.uniform(.82,1.08))
for k in(-3,-2,-1,0):
    a=TAU*(k+.5)/10+0; d=Vector((math.cos(a),math.sin(a),0)); s0=Vector((-d.y,d.x,0)); p=c+d*.78; w=Side((p.x-s0.x*.24,p.y-s0.y*.24),(s0.x,s0.y),.48,2.35); h.window(w,.24,.0,.26,.62,False)
h.spire(1.95,-.55,.86,3.68,5.95,8,.10,'roof',0)
h.chimney(-1.9,1.5,3.7,5.55,.42); h.chimney(1.0,1.6,3.7,5.50,.40)
sign(h,B[0],1.28,1.62,[(((-.075,-.11),(.075,-.11),(.075,.06),(-.075,.06)),'gold',.95),(((-.09,.05),(.09,.05),(.09,.12),(-.09,.12)),'plaster',1.15),(((.08,-.07),(.13,-.07),(.13,.03),(.08,.03)),'gold',.75)])
h.banner(W[0],2.85,1.40,.40,.95); h.lamp(B[0],1.42,1.18); h.lamp(B[0],2.78,1.18)
# tables, benches, mugs and barrels
def table(x,y,turn):
    m=Matrix.Rotation(turn,3,'Z'); at=lambda a,b,c2:Vector((x,y,0))+m@Vector((a,b,c2)); h.block(at(0,0,.46),(1.05,.46,.06),'plank',turn)
    for e in(-1,1): h.bar(at(e*.42,-.16,0),at(e*.42,.16,.47),.03); h.bar(at(e*.42,.16,0),at(e*.42,-.16,.47),.03); h.block(at(0,e*.42,.25),(.98,.20,.05),'plank',turn,.95); [h.bar(at(k*.38,e*.42,0),at(k*.38,e*.42,.26),.028) for k in(-1,1)]
    for a,b in((-.30,.08),(.10,-.10),(.34,.10)): p=at(a,b,.52); h.limb([p,p+Z*.12],[.045,.045],'gold',7,.85); h.limb([p+Z*.115,p+Z*.145],[.048,.044],'plaster',7,1.15)
table(-1.75,-2.05,.08); table(.35,-2.20,-.10)
h.barrel(-2.62,-1.15,.24,.56); h.barrel(-2.30,-1.40,.20,.46); h.barrel(2.55,-1.85,.24,.56); h.barrel(2.15,-2.15,.21,.48); h.limb([(2.05,.95,.40),(2.05,1.75,.40)],[.36,.36],'timber',12,1); [h.limb([(2.05,y-.03,.40),(2.05,y+.03,.40)],[.375,.375],'iron',12,.8) for y in(1.08,1.62)]
h.face([Vector((2.05+.34*math.cos(TAU*k/12),.945,.40+.34*math.sin(TAU*k/12))) for k in range(12)],'plank',.95,Vector((0,-1,0))); h.block((2.05,1.35,0),(.60,.70,.10),'timber')
h.ivy(B[0],.15,3.0,.16,6); h.ivy(B[3],1.6,2.6,.6,9); h.ivy(B[2],2.2,2.8,1.1,11); h.ivy(B[1],2.3,2.2,.5,6); h.shrub(-.95,-1.35,.20,18); h.shrub(1.05,-1.45,.20,16,'gold'); h.done()
# ===== the merchant's cart: goods under a striped cloth, the shafts reach forward (-Y)
h=House('q_wagon'); h.block((0,.10,.36),(.86,1.30,.06),'plank'); [h.block((x,.10,.42),(.04,1.30,.26),'plank',0,1.05) for x in(-.42,.42)]; [h.block((0,y,.42),(.86,.04,.26),'plank',0,.95) for y in(-.54,.74)]
def side_wheel(h,x,y,r):
    n=12
    for k in range(n):
        a,b=TAU*k/n,TAU*(k+1)/n; q=lambda t,m,o:Vector((x+o,y+r*m*math.cos(t),r+r*m*math.sin(t)))
        for o in(-.03,.03): h.face([q(a,1,o),q(b,1,o),q(b,.78,o),q(a,.78,o)],'timber',.95,Vector((o,0,0)))
        h.face([q(a,1,-.03),q(b,1,-.03),q(b,1,.03),q(a,1,.03)],'iron',1,q(a,1,0)-q(a,0,0))
        if k%2==0: h.bar(q(a,0,0),q(a,.85,0),.018)
    h.solid((x,y,r),.055,'iron')
[side_wheel(h,x,.16,.34) for x in(-.52,.52)]
for x in(-.24,.24): h.bar((x,-.50,.40),(x,-1.55,.46),.026)
for y in(-.50,.10,.70):
    p=[Vector((.44*math.cos(math.pi*k/8),y,.66+.62*math.sin(math.pi*k/8))) for k in range(9)]; [h.bar(a,b,.016) for a,b in zip(p,p[1:])]
for i in range(8):
    a,b=math.pi*i/8,math.pi*(i+1)/8; m=(a+b)/2
    for j in range(6): y0,y1=-.54+1.28*j/6,-.54+1.28*(j+1)/6; q=lambda t,y:Vector((.46*math.cos(t),y,.67+.64*math.sin(t))); h.quad([q(a,y0),q(b,y0),q(b,y1),q(a,y1)],'cloth' if j%2 else 'plaster',.72+.30*math.sin(m),Vector((math.cos(m),0,math.sin(m))))
crate(h,-.20,.50,.56,.34,.1); crate(h,.20,.05,.54,.30,-.2); crate(h,-.16,-.25,.56,.36,.2); h.solid((.19,.52,.53),(.17,.16,.18),'sand',lambda d:.74+.25*d.z,ICO2,.12); h.solid((.0,.20,.54),(.17,.16,.19),'cloth',lambda d:.74+.25*d.z,ICO2,.12)
h.bar((.40,-.60,.62),(.40,-.72,.62),.014,'iron'); h.block((.40,-.72,.44),(.10,.10,.14),'glass',0,1.2); h.block((.40,-.72,.58),(.13,.13,.03),'iron'); h.done()
# ===== festival: a tall pole with ribbons and a wreath, strings of little flags, posts and tables
h=House('q_maypole'); h.block((0,0,0),(.86,.86,.16),'stone',.2); h.block((0,0,.16),(.60,.60,.14),'stone',.5,1.05); h.bar((0,0,.2),(0,0,5.0),.075,'plaster',1,8)
for k in range(26):
    a=TAU*k/9; z=.45+k*.165; d=lambda t:Vector((math.cos(t),math.sin(t),0)); q=[d(a)*.085+Z*z,d(a+.72)*.085+Z*(z+.13),d(a+.72)*.085+Z*(z+.23),d(a)*.085+Z*(z+.10)]; h.quad(q,'cloth',1.05,d(a+.35))
for k in range(16): a=TAU*k/16; h.solid((.40*math.cos(a),.40*math.sin(a),4.55),(.13,.13,.12),'leaf',lambda d:.72+.3*d.z,ICO1,.15)
for k in range(12): a=TAU*k/12+.2; h.solid((.45*math.cos(a),.45*math.sin(a),4.62),(.075,.075,.07),('bloom','gold','plaster')[k%3],lambda d:.9+.2*d.z,ICO1)
for k in range(4): a=TAU*k/4; h.bar((0,0,4.75),(.38*math.cos(a),.38*math.sin(a),4.57),.018)
for k in range(8):
    a=TAU*k/8+.15; c=Vector((.42*math.cos(a),.42*math.sin(a),4.48)); n=Vector((math.cos(a),math.sin(a),0)); s0=Vector((-n.y,n.x,0))*.055; col=('cloth','bloom','gold','shutter')[k%4]
    for i in range(6): u,v=i/6,(i+1)/6; f=lambda t:c+n*.55*t*t-Z*2.3*t; h.face([f(u)-s0,f(u)+s0,f(v)+s0,f(v)-s0],col,1.05-.15*u,n,[u,u,v,v],1.0)
h.solid((0,0,5.06),(.12,.12,.14),'gold'); h.cloth((.06,0,5.42),(.72,0,5.38),.34,'cloth',.25); h.bar((0,0,5.0),(0,0,5.46),.022,'iron'); h.done()
h=House('q_festpost'); h.block((0,0,0),(.24,.24,.10),'stone',.3); h.bar((0,0,0),(0,0,2.75),.045); h.solid((0,0,2.80),(.07,.07,.08),'gold'); h.bar((0,0,2.35),(0,-.30,2.42),.018,'iron'); h.block((0,-.30,2.12),(.15,.15,.20),'glass',0,1.2); h.block((0,-.30,2.32),(.19,.19,.04),'iron')
for k in range(7): a=TAU*k/7; h.solid((.07*math.cos(a),.07*math.sin(a),2.60+.05*(k%2)),(.055,.055,.05),('bloom','leaf','gold')[k%3],lambda d:.85+.2*d.z,ICO1)
h.done()
# from the top of the pole (0,0,4.3) to a post five units away along X
h=House('q_bunting'); L=5.0; line=lambda t:Vector((L*t,0,4.30+(2.62-4.30)*t-.85*4*t*(1-t)*.5)); [h.bar(line(i/14),line((i+1)/14),.012,'plaster') for i in range(14)]
for i in range(15):
    t=(i+.7)/15.6; c=line(t); d=(line(t+.01)-line(t-.01)).normalized()*.13
    if i%5==4: h.bar(c,c-Z*.10,.010,'iron'); h.solid(c-Z*.22,(.12,.12,.13),'glass',lambda d:1.15,ICO1)
    else: h.face([c-d,c+d,c+d*.05-Z*.30,c-d*.05-Z*.30],('cloth','gold','shutter','bloom','plaster')[i%5 if i%5<4 else 4],1.05,Vector((0,-1,.2)),[0,0,.8,.8],1.0)
h.done()
h=House('q_feast'); table(0,0,0); h.solid((-.05,.06,.58),(.17,.12,.09),'gold',lambda d:.75+.3*d.z,ICO2); h.limb([(.18,.0,.52),(.18,.0,.55)],[.13,.15],'plaster',9,1.0)
for k in range(5): a=TAU*k/5; h.solid((.18+.06*math.cos(a),.06*math.sin(a),.60),(.045,.045,.045),('cloth','gold','leaf')[k%3],lambda d:.85+.2*d.z,ICO1)
h.solid((-.42,-.05,.56),(.10,.08,.06),'timber',lambda d:.9+.2*d.z,ICO1); h.barrel(.78,.05,.18,.44); h.done()
# ===== the buildings of the town and city ages
def rough(h,x,y,r,z=.0,color='stone',flat=1.0,light=1.0): h.solid((x,y,z+r*.55*flat),(r,r*R.uniform(.82,1.0),r*R.uniform(.80,.98)*flat),color,lambda d:(.62+.38*d.z)*light,ICO2,.16)
def tower(h,cx,cy,r,z0,z1,n=12,color='stone',count=4,light=1.0,turn=0.0):
    """a round tower; returns its flat sides"""
    p=lambda k:(cx+r*math.cos(turn+TAU*k/n),cy+r*math.sin(turn+TAU*k/n)); W=[]
    for k in range(n):
        a,b=Vector(p(k)),Vector(p(k+1)); w=Side(a,b-a,(b-a).length,z0); h.sheet(w,z1-z0,color,(.70*light,.94*light),3); h.stones(w,z1-z0,color,count,0,.85); W.append(w)
    return W
def band(h,cx,cy,r,z,t=.12,out=.07,n=12,color='sand',turn=0.0):
    for k in range(n):
        a,b=turn+TAU*k/n,turn+TAU*(k+1)/n; A,B=Vector((math.cos(a),math.sin(a),0)),Vector((math.cos(b),math.sin(b),0)); c=Vector((cx,cy,z)); o=(A+B).normalized()
        h.quad([c+A*(r+out),c+B*(r+out),c+B*(r+out)+Z*t,c+A*(r+out)+Z*t],color,1.0,o); h.quad([c+A*(r+out)+Z*t,c+B*(r+out)+Z*t,c+B*(r-.1)+Z*t,c+A*(r-.1)+Z*t],color,1.08,Z); h.quad([c+A*r,c+B*r,c+B*(r+out),c+A*(r+out)],color,.55,-Z)
def teeth(h,cx,cy,r,z,n=10,a=.26,b=.18,c=.30,color='stone'):
    for k in range(n): t=TAU*(k+.5)/n; h.block((cx+r*math.cos(t),cy+r*math.sin(t),z),(b,a,c),color,t,R.uniform(.92,1.08))
def rampart(h,w,z,color='stone',step=.52,depth=.34):
    """a walk on top of a wall with teeth towards the outside"""
    h.quad([w.at(0,z,0),w.at(w.L,z,0),w.at(w.L,z,-depth),w.at(0,z,-depth)],'sand',.92,Z); h.slab(w,0,w.L,z-.10,z,0,.07,'sand',1.02)
    n=max(1,int(w.L/step)); [h.slab(w,w.L*(i+.5)/n-.14,w.L*(i+.5)/n+.14,z,z+.32,-.13,.05,color,R.uniform(.95,1.1)) for i in range(n)]
def flagpole(h,x,y,z,height=.9,color='cloth',size=.62):
    h.bar((x,y,z),(x,y,z+height),.022,'iron'); h.solid((x,y,z+height+.03),.045,'gold')
    for i in range(4):
        u,v=i/4,(i+1)/4; f=lambda t,e:Vector((x+.02+size*t,y+.05*math.sin(t*5),z+height-.04-e*(.34*(1-.45*t))-.05*t)); h.face([f(u,0),f(v,0),f(v,1),f(u,1)],color,1.05-.1*u,Vector((0,-1,.2)),[u,v,v,u],1.0)
# --- mine, 3 x 3: a rocky hill with a timbered mouth, rails, an ore cart and a winding frame
h=House('h_mine')
for x,y,r,f in((-.9,1.35,1.55,1.1),(.95,1.55,1.40,1.2),(0,1.2,1.50,1.35),(-1.95,.75,.95,.9),(1.95,.80,.98,.95),(-1.6,2.0,.85,1.0),(1.75,2.05,.80,.9),(0,2.15,1.05,1.2)): rough(h,x,y,r,-.12,'stone',f)
for x,y,z,r in((-1.0,.35,1.55,.42),(.95,.45,1.65,.40),(-.1,.75,2.35,.55),(-1.7,.1,.7,.45),(1.65,.05,.75,.42)): rough(h,x,y,r,z-.2,'slate' if x>0 else 'stone',.9,1.05)
m=Side((-.62,-.42),(1,0),1.24,0); h.quad([m.at(0,0,.0),m.at(1.24,0,.0),m.at(1.24,1.55,.0),m.at(0,1.55,.0)],'iron',.22,m.n)
for x in(-.70,.70): h.bar((x,-.50,0),(x*.93,-.50,1.62),.095); h.bar((x*1.02,-.05,0),(x*.95,-.05,1.60),.08)
h.bar((-.92,-.50,1.66),(.92,-.50,1.66),.11); h.bar((-.85,-.05,1.64),(.85,-.05,1.64),.09); [h.bar((x,-.62,1.78),(x+.02,.25,1.86),.07,'plank') for x in(-.62,-.31,0,.31,.62)]
for e in(-1,1): h.bar((e*.66,-.50,1.12),(e*.34,-.50,1.62),.05)
h.block((0,-.60,1.30),(.16,.16,.20),'glass',0,1.2); h.block((0,-.60,1.50),(.20,.20,.04),'iron')
for k in range(9): y=-.75-.24*k; h.block((R.uniform(-.02,.02),y,0),(.86,.10,.05),'timber',R.uniform(-.05,.05),R.uniform(.8,1))
for x in(-.24,.24): h.bar((x,-.30,.075),(x,-2.75,.075),.022,'iron',1.1)
def ore_cart(h,x,y,fill=True):
    for e in(-1,1):
        for f in(-1,1): h.limb([(x+e*.25,y+f*.22,.14),(x+e*.30,y+f*.22,.14)],[.11,.11],'iron',9,.8)
    W=h.sides(x-.29,x+.29,y-.38,y+.38,.18); [h.sheet(w,.40,'plank',(.8,1.0),1) for w in W]; [h.slab(w,0,w.L,v,v+.05,0,.02,'iron') for w in W for v in(.02,.35)]
    if fill: [rough(h,x+R.uniform(-.18,.18),y+R.uniform(-.26,.26),R.uniform(.10,.15),.52,'roof' if k%3 else 'gold',.9,1.05) for k in range(11)]
ore_cart(h,0,-1.55)
for k in range(16): a=R.uniform(0,TAU); r0=R.uniform(0,.55); rough(h,-1.75+r0*math.cos(a),-1.55+r0*math.sin(a)*.8,R.uniform(.13,.26),.30*(1-r0/.6),'roof' if k%3 else 'stone',.9)
for k in range(10): a=R.uniform(0,TAU); r0=R.uniform(0,.34); rough(h,-2.35+r0*math.cos(a),-.75+r0*math.sin(a),R.uniform(.10,.18),.12*(1-r0/.4),'stone',.9)
# the frame with a wheel over a shaft
for e in(-1,1): h.bar((1.75+e*.45,-1.95,0),(1.75+e*.10,-1.52,2.35),.065); h.bar((1.75+e*.45,-1.05,0),(1.75+e*.10,-1.48,2.35),.065); h.bar((1.75+e*.36,-1.84,.60),(1.75+e*.36,-1.16,.60),.04)
h.bar((1.40,-1.5,2.30),(2.10,-1.5,2.30),.06); h.limb([(1.70,-1.5,2.30),(1.80,-1.5,2.30)],[.34,.34],'timber',12,.9); h.limb([(1.69,-1.5,2.30),(1.81,-1.5,2.30)],[.12,.12],'iron',8); h.bar((1.75,-1.82,2.30),(1.75,-1.82,.55),.013,'sand'); h.block((1.75,-1.82,.30),(.30,.30,.28),'plank',.2); h.block((1.75,-1.5,0),(1.05,.85,.08),'plank',0,.8); h.block((1.75,-1.5,.085),(.62,.50,.01),'iron',0,.3)
crate(h,2.35,-.45,0,.42,.3); h.barrel(1.05,-.95,.18,.42); h.shrub(-2.5,.2,.26,8,'gold'); h.shrub(2.55,.35,.24,6); h.bar((-1.05,-.95,0),(-.90,-.72,.95),.024,'plank'); h.limb([(-1.12,-.62,.93),(-.90,-.73,.99),(-.70,-.86,.90)],[.012,.035,.012],'iron',5)
h.done()
# --- smithy, 2 x 2: a stone house with a wide chimney and an open forge
h=House('h_smithy'); B=h.stone_box(-1.70,.25,-.45,1.45,0,1.85,'stone',6,'sand'); h.gable(-1.70,.25,-.45,1.45,1.85,3.25,'y',.26,.22,.06,'roof','timber')
h.door(B[0],.72,.72,1.32,'timber',True); h.window(B[0],1.50,.62,.36,.50,True); h.window(h.gables[0],.97,.30,.30,.38,False); h.window(B[3],1.0,.62,.40,.50,True,True); h.window(B[2],1.0,.62,.40,.50)
h.shed(B[1],.05,1.85,1.42,1.92,1.42,'roof',True,0,.24)
h.block((1.02,1.02,0),(1.10,.72,.72),'slate'); h.block((1.02,.98,.72),(.86,.52,.05),'iron',0,.6); h.block((1.02,.98,.75),(.70,.38,.05),'glass',0,1.5)
for k in range(9): h.solid((1.02+R.uniform(-.28,.28),.98+R.uniform(-.13,.13),.82),(.06,.06,.05),'glass' if k%2 else 'iron',lambda d:1.3 if k%2 else .6,ICO1,.1)
h.chimney(1.05,1.30,.7,3.65,.56); h.quad([(.62,.72,1.62),(1.44,.72,1.62),(1.30,1.05,2.05),(.80,1.05,2.05)],'slate',.75,Vector((0,-1,.5)))
h.limb([(.78,-.28,0),(.78,-.28,.42)],[.23,.20],'timber',9,.95); h.block((.78,-.28,.42),(.26,.18,.10),'iron',.2,.9); h.block((.78,-.28,.52),(.50,.20,.12),'iron',.2,1.15); h.limb([(1.02,-.24,.585),(1.20,-.20,.60)],[.075,.02],'iron',6,1.1); h.block((.70,-.30,.64),(.30,.05,.03),'glass',.35,1.3)
h.bar((.58,-.22,.66),(.95,-.42,.74),.022,'plank'); h.block((.56,-.21,.62),(.10,.17,.10),'iron',.2,1.05)
h.barrel(1.55,-.12,.21,.44); h.face([Vector((1.55+.16*math.cos(TAU*k/9),-.12+.16*math.sin(TAU*k/9),.445)) for k in range(9)],'shutter',1.0,Z)
for i,x in enumerate((.42,.56,.70)): h.bar((x,1.70,.95),(x,1.70,1.45),.018,'iron')
h.bar((.30,.55,1.50),(.30,1.25,1.50),.02,'iron'); [h.bar((.30,y,1.48),(.30,y,1.12),.016,'iron') or h.limb([(.30,y-.07,1.10),(.30,y+.07,1.10)],[.03,.03],'iron',5,1.1) for y in(.62,.82,1.02,1.20)]
h.logs(-1.05,-.85,0,.75,3,.075,'x'); crate(h,-1.72,-.95,0,.34,.25); [rough(h,-1.72+R.uniform(-.1,.1),-.95+R.uniform(-.1,.1),.09,.30,'roof',.9) for _ in range(6)]
sign(h,B[0],.22,1.52,[(((-.12,-.12),(-.07,-.12),(-.07,.05),(-.03,.09),(.03,.09),(.07,.05),(.07,-.12),(.12,-.12),(.12,.07),(.05,.14),(-.05,.14),(-.12,.07)),'iron',.9)])
h.lamp(B[0],1.14,1.25); h.ivy(B[3],1.5,2.2,.3,5); h.shrub(-1.95,.25,.22,8,'gold'); h.done()
# --- school, 3 x 3: tall windows, a bell on the roof, a yard with a board and benches
h=House('h_school'); B=h.stone_box(-2.40,2.40,.05,2.35,0,.55,'sand',5,'stone'); W=h.timber_box(-2.40,2.40,.05,2.35,.55,2.45,.80,.42,(0,3)); h.gable(-2.40,2.40,.05,2.35,2.45,4.10,'x',.30,.26,.08,'roof','timber')
P=h.stone_box(-.80,.80,-.75,.10,0,1.75,'sand',5,'stone'); h.gable(-.80,.80,-.75,.10,1.75,2.85,'y',.20,.18,.04,'roof','plaster',(1,0)); h.door(P[0],.80,.86,1.42,'stone',True,True); h.window(h.gables[-1],.80,.28,.34,.40,False)
for u in(.55,1.20,3.60,4.25): h.window(W[0],u,.30,.44,1.12,True,u in(.55,4.25))
for u in(.6,1.45,2.40,3.35,4.2): h.window(W[2],u,.30,.42,1.05,True)
for k in(1,3): [h.window(W[k],u,.30,.42,1.05,True,u<1) for u in(.65,1.65)]; h.window(h.gables[0 if k==3 else 1],1.15,.35,.36,.50,False)
h.block((0,1.20,3.92),(.92,.92,.30),'plank'); [h.bar((x,1.20+y,4.2),(x,1.20+y,5.05),.05) for x in(-.36,.36) for y in(-.36,.36)]; h.solid((0,1.20,4.66),(.19,.19,.22),'gold',lambda d:.65+.4*d.z); h.limb([(0,1.20,4.42),(0,1.20,4.52)],[.25,.18],'gold',9,.85); h.bar((-.4,1.2,4.96),(.4,1.2,4.96),.035); h.spire(0,1.20,.46,5.05,6.15,4,.14)
h.dormer(-1.45,.30,1.0,2.95,.60,.50); h.dormer(1.45,.30,1.0,2.95,.60,.50); h.chimney(2.05,1.75,3.0,4.70,.38)
# yard: board, benches, a globe and an abacus
for e in(-1,1): h.bar((-1.70+e*.52,-1.15,0),(-1.70+e*.46,-1.02,1.42),.036)
w=Side((-2.15,-1.12),(1,0),.90,.52); h.slab(w,-.05,.95,-.05,.75,0,.04,'timber',1.0); h.quad([w.at(0,0,.045),w.at(.9,0,.045),w.at(.9,.70,.045),w.at(0,.70,.045)],'leaf',.42,w.n)
for v,u0,u1 in((.55,.08,.60),(.42,.08,.75),(.29,.08,.48)): h.beam(w,(u0,v),(u1,v),.025,.055,'plaster',1.1)
h.face([w.at(.70+.09*math.cos(TAU*k/9),.20+.09*math.sin(TAU*k/9),.055) for k in range(9)],'gold',1.0,w.n)
for y in(-1.75,-2.25):
    for x in(-2.0,-1.35): h.block((x,y,.24),(.52,.20,.05),'plank',R.uniform(-.06,.06)); [h.block((x+e*.19,y,0),(.05,.16,.24),'timber') for e in(-1,1)]
h.limb([(1.55,-1.45,0),(1.55,-1.45,.06),(1.55,-1.45,.42)],[.20,.07,.05],'timber',9); h.solid((1.55,-1.45,.68),(.24,.24,.24),'shutter',lambda d:.75+.3*d.z,ICO2); [h.dab((1.55+.24*d[0],-1.45+.24*d[1],.68+.24*d[2]),Vector(d),.10,.08,'leaf',1.0) for d in((.5,-.8,.33),(-.6,-.7,.38),(.1,-.75,-.64),(-.1,-.3,.95),(.9,-.2,.38))]
h.bar((1.33,-1.45,.52),(1.77,-1.45,.86),.014,'gold')
for x in(2.15,2.55): h.bar((x,-1.7,0),(x,-1.7,.78),.03)
for i,v in enumerate((.32,.48,.64)): h.bar((2.15,-1.7,v),(2.55,-1.7,v),.010,'iron'); [h.solid((2.21+.075*k+.02*i,-1.7,v),(.034,.034,.045),('cloth','gold','shutter')[i],lambda d:.85+.2*d.z,ICO1) for k in range(3)]
h.bar((2.10,-1.7,.78),(2.60,-1.7,.78),.03); h.fence([(-2.75,-.35),(-2.75,-2.7),(-.55,-2.7)]); h.fence([(.55,-2.7),(2.80,-2.7),(2.80,-.35)])
h.ivy(B[1],1.3,2.6,.6,7); h.ivy(W[0],.05,1.6,.10,3); h.shrub(-1.35,-.28,.26,18,'bloom'); h.shrub(1.35,-.28,.26,18,'gold'); h.shrub(2.35,-.25,.24,10); h.lamp(P[0],.18,1.15); h.done()
# --- chapel, 3 x 3: a stone nave, a tower with a great bell and a tall pointed roof
h=House('h_chapel'); B=h.stone_box(-1.25,1.25,-.80,2.45,0,2.35,'sand',4,'stone'); h.gable(-1.25,1.25,-.80,2.45,2.35,4.35,'y',.26,.20,.06,'roof','sand',(0,1))
for k in(1,3):
    for i,u in enumerate((.62,1.62,2.62)):
        h.window(B[k],u,.75,.40,1.05,False,False,False,'stone')
        for e in((-.5,) if i else (-.5,)): h.slab(B[k],u+e-.12,u+e+.12,0,1.55,0,.26,'stone',.95); h.slab(B[k],u+e-.14,u+e+.14,1.55,1.68,0,.20,'sand',1.05)
    h.slab(B[k],3.10,3.26,0,1.55,0,.26,'stone',.95)
h.window(B[2],1.25,.75,.50,1.10,False,False,False,'stone'); h.window(h.gables[-1],1.25,.35,.34,.60,False,False,False,'stone')
T=h.stone_box(-.86,.86,-2.10,-.55,0,4.55,'sand',4,'stone')
for w in T: h.slab(w,-.07,w.L+.07,2.35,2.50,0,.09,'stone',1.05); h.slab(w,-.10,w.L+.10,4.40,4.58,0,.13,'stone',1.05)
h.door(T[0],.86,.92,1.55,'stone',True,True); f=T[0]; c=f.at(.86,3.05,.03); n=18
h.face([c+f.d*.44*math.cos(TAU*k/n)+Z*.44*math.sin(TAU*k/n) for k in range(n)],'stone',1.05,f.n); h.face([c+f.n*.015+f.d*.36*math.cos(TAU*k/n)+Z*.36*math.sin(TAU*k/n) for k in range(n)],'glass',1.0,f.n)
for k in range(8): a=TAU*k/8; h.bar(c+f.n*.03+(f.d*math.cos(a)+Z*math.sin(a))*.08,c+f.n*.03+(f.d*math.cos(a)+Z*math.sin(a))*.36,.016,'stone')
h.face([c+f.n*.045+f.d*.09*math.cos(TAU*k/8)+Z*.09*math.sin(TAU*k/8) for k in range(8)],'gold',1.05,f.n); [h.slit(T[k],.78,3.0,.16,.60,'stone') for k in(1,3)]
for x in(-.74,.74):
    for y in(-1.98,-.67): h.block((x,y,4.58),(.24,.24,1.05),'sand')
h.bar((-.7,-1.32,5.52),(.7,-1.32,5.52),.055); h.solid((0,-1.32,5.18),(.32,.32,.34),'gold',lambda d:.62+.42*d.z); h.limb([(0,-1.32,4.80),(0,-1.32,4.98)],[.42,.30],'gold',12,.85); h.solid((0,-1.32,4.78),.07,'iron')
h.block((0,-1.32,5.62),(1.78,1.62,.12),'stone',0,1.05); h.spire(0,-1.32,.84,5.74,8.35,8,.12,'roof',0)
h.lamp(T[0],.18,1.30); h.lamp(T[0],1.54,1.30)
h.ivy(B[1],2.7,2.6,.45,8); h.ivy(T[3],.3,3.4,.25,6); h.ivy(B[2],.4,2.6,.35,6); [h.shrub(x,y,.25,18,c2) for x,y,c2 in((-1.45,-1.55,'plaster'),(1.45,-1.55,'plaster'),(-1.85,.35,'bloom'),(1.85,.35,'gold'))]
for x in(-2.15,2.15): h.block((x,-1.95,0),(.34,.34,.12),'stone',.2); h.limb([(x,-1.95,.1),(x,-1.95,.72)],[.10,.075],'stone',7); h.block((x,-1.95,.72),(.26,.26,.06),'sand'); h.solid((x,-1.95,.86),(.10,.10,.11),'glass',lambda d:1.2,ICO1)
h.done()
# --- fountain, 2 x 2: a round pool with two bowls, paving, benches and flowers
h=House('h_fountain'); disc(h,0,0,.03,1.92,'sand',.92,28); disc(h,0,0,.036,1.50,'stone',1.0,26)
for ring_r,cnt in((1.72,22),(1.34,18)):
    for k in range(cnt): a=TAU*k/cnt+R.uniform(-.03,.03); h.block((ring_r*math.cos(a),ring_r*math.sin(a),.028),(.24,.36,.03),'stone' if (k+cnt)%3 else 'sand',a,R.uniform(.85,1.08))
tower(h,0,0,1.10,0,.42,14,'sand',7); band(h,0,0,1.10,.42,.09,.09,14,'stone'); 
for k in range(14): a,b=TAU*k/14,TAU*(k+1)/14; A,B2=Vector((math.cos(a),math.sin(a),0)),Vector((math.cos(b),math.sin(b),0)); h.quad([A*.98+Z*.51,B2*.98+Z*.51,B2*.98+Z*.30,A*.98+Z*.30],'sand',.7,-(A+B2))
disc(h,0,0,.40,1.00,'shutter',1.0,14)
for r0,l in((.82,1.18),(.58,1.10)):
    for k in range(10): a=TAU*k/10+r0; h.dab((r0*math.cos(a),r0*math.sin(a),.408),Z,.13,.030,'plaster',1.05,Vector((-math.sin(a),math.cos(a),0)))
h.limb([(0,0,.3),(0,0,.55),(0,0,.70),(0,0,1.02)],[.24,.17,.12,.16],'sand',10,1.0); h.limb([(0,0,1.02),(0,0,1.10),(0,0,1.20)],[.18,.46,.56],'stone',14,1.05); disc(h,0,0,1.185,.50,'shutter',1.08,14)
h.limb([(0,0,1.16),(0,0,1.55)],[.10,.08],'sand',9); h.limb([(0,0,1.55),(0,0,1.61),(0,0,1.68)],[.10,.24,.29],'stone',12,1.08); disc(h,0,0,1.67,.25,'shutter',1.12,12); h.solid((0,0,1.86),(.12,.12,.16),'gold',lambda d:.75+.3*d.z,ICO2); h.solid((0,0,2.04),(.06,.06,.08),'gold')
for k in range(8):   # falling water
    a=TAU*k/8+.2; d=Vector((math.cos(a),math.sin(a),0)); t0=Vector((-d.y,d.x,0))
    for r0,z0,z1,out in((.55,1.19,.42,.22),(.28,1.67,1.19,.12)):
        for i in range(3): u,v=i/3,(i+1)/3; f=lambda t:d*(r0+out*t**.6)+Z*(z0+(z1-z0)*t*t); s0=t0*(.05 if r0>.4 else .035); h.face([f(u)-s0,f(u)+s0,f(v)+s0,f(v)-s0],'plaster' if k%2 else 'shutter',1.12,d+Z*.2)
for k in range(4):
    a=TAU*k/4+math.pi/4; x,y=1.62*math.cos(a),1.62*math.sin(a); h.block((x,y,0),(.46,.46,.30),'stone',a); h.solid((x,y,.36),(.24,.24,.18),'leaf',lambda d:.6+.3*d.z,ICO2,.14)
    for j in range(12): t,u=R.uniform(0,TAU),R.uniform(0,.22); h.solid((x+u*math.cos(t),y+u*math.sin(t),.50+R.uniform(-.05,.05)-u*.3),(.045,.045,.04),('bloom','gold','plaster','cloth')[(k+j)%4],lambda d:.9+.2*d.z,ICO1)
for a in(-math.pi/2,0,math.pi/2,math.pi): x,y=1.66*math.cos(a),1.66*math.sin(a); h.block((x,y,.25),(.24,.78,.06),'plank',a); [h.block((x+e*.28*-math.sin(a),y+e*.28*math.cos(a),0),(.20,.09,.25),'stone',a) for e in(-1,1)]
h.done()
# --- watchtower, 2 x 2: a stone foot, a jutting wooden room and a fire basket
h=House('h_watchtower'); T=h.stone_box(-.92,.92,-.92,.92,0,3.10,'stone',6,'sand')
for w in T: h.slab(w,-.08,w.L+.08,0,.34,0,.12,'stone',.95); h.slab(w,-.04,w.L+.04,1.62,1.74,0,.06,'sand')
h.door(T[0],.92,.72,1.30,'sand',True,True); [h.slit(T[k],.92,2.05,.15,.50) for k in range(4)]; [h.slit(T[k],.92,.75,.13,.42) for k in(1,2,3)]
W=h.plank_box(-1.22,1.22,-1.22,1.22,3.22,4.05); 
for w in W:
    h.beam(w,(0,.05),(w.L,.05),.12,.05); h.beam(w,(0,.80),(w.L,.80),.11,.06); [h.bar(w.at(u,-.62,-.26),w.at(u,.02,.02),.05) for u in(.18,1.22,2.26)]
h.quad([(-1.22,-1.22,3.21),(1.22,-1.22,3.21),(1.22,1.22,3.21),(-1.22,1.22,3.21)],'timber',.4,-Z); h.quad([(-1.2,-1.2,4.0),(1.2,-1.2,4.0),(1.2,1.2,4.0),(-1.2,1.2,4.0)],'plank',.85,Z)
for x in(-1.10,1.10):
    for y in(-1.10,1.10): h.bar((x,y,4.0),(x,y,5.05),.075); h.bar((x,y,4.72),(x*.62,y,5.04),.04); h.bar((x,y,4.72),(x,y*.62,5.04),.04)
for a,b in(((-1.18,-1.10),(1.18,-1.10)),((-1.18,1.10),(1.18,1.10)),((-1.10,-1.18),(-1.10,1.18)),((1.10,-1.18),(1.10,1.18))): h.bar((*a,5.05),(*b,5.05),.07)
h.spire(0,0,1.18,5.10,6.85,4,.24,'roof'); flagpole(h,0,0,6.85,.95,'cloth',.70)
h.limb([(.0,.0,4.0),(.0,.0,4.30)],[.05,.05],'iron',6); h.limb([(0,0,4.28),(0,0,4.52)],[.15,.26],'iron',9,.8); h.solid((0,0,4.58),(.20,.20,.20),'glass',lambda d:1.4,ICO1,.2)
for e in(-1,1): h.limb([(e*.55,-1.28,3.62),(e*.55,-1.33,3.62)],[.27,.27],'shutter',12,1.0); h.limb([(e*.55,-1.33,3.62),(e*.55,-1.36,3.62)],[.09,.06],'gold',8)
h.banner(T[0],.92,2.98,.46,.92); h.barrel(1.42,-.62,.19,.44); crate(h,1.45,-.05,0,.40,.2); h.bar((-1.38,-.55,0),(-1.05,-.55,1.55),.024,'plank'); h.bar((-1.45,-.25,0),(-1.05,-.25,1.60),.024,'plank'); [h.limb([(x,y,z),(x+.03,y,z+.18)],[.05,.004],'iron',4,1.05) for x,y,z in((-1.05,-.55,1.52),(-1.05,-.25,1.57))]
h.ivy(T[1],1.3,2.4,.4,6); h.ivy(T[3],.5,2.8,.35,6); h.shrub(-1.45,-1.25,.24,10,'gold'); h.shrub(1.40,1.35,.24,8); h.done()
# --- castle, 5 x 5: a ring wall with round towers, a gatehouse, a court and a tall keep with many roofs
h=House('h_castle'); X=3.95
def cone(x,y,r,z0,z1,n=12): h.spire(x,y,r,z0,z1,n,.14,'roof',0)
def ring_tower(x,y,r,top,roof,n=12,flag=False,color='sand'):
    W=tower(h,x,y,r,0,top,n,color,4); band(h,x,y,r,.0,.30,.12,n,'stone'); band(h,x,y,r,top*.52,.11,.06,n,'stone')
    band(h,x,y,r,top-.02,.16,.15,n,'stone'); teeth(h,x,y,r+.10,top+.14,n,.24,.16,.24,'stone')
    U=tower(h,x,y,r*.74,top,top+.62,n,color,3); [h.window(U[k],U[k].L/2,.16,.17,.32,False,False,False,'stone') for k in range(0,n,2)] if r>.7 else None
    cone(x,y,r*.80,top+.60,roof,n)
    for k in(n*3//4-2,n*3//4,n*3//4+2,1): h.slit(W[k%n],W[k%n].L/2,top*.62,.12,.40,'stone')
    if flag: flagpole(h,x,y,roof,.8,'cloth',.62)
# ring wall
wall=[Side((-X,-X),(1,0),2*X,0),Side((X,-X),(0,1),2*X,0),Side((X,X),(-1,0),2*X,0),Side((-X,X),(0,-1),2*X,0)]
for i,w in enumerate(wall):
    h.sheet(w,2.05,'sand',(.70,.95)); h.stones(w,2.05,'sand',4); h.slab(w,0,w.L,0,.28,0,.12,'stone',.95); rampart(h,w,2.05,'sand')
    inner=Side(w.at(w.L,0,-.34).xy,-w.d.xy,w.L,0); h.sheet(inner,2.05,'sand',(.62,.85),2)
    if i: [h.slit(w,w.L*k/6,.95,.13,.42,'stone') for k in(1,2,4,5)]
for x in(-X,X): ring_tower(x,-X,.86,3.05,5.15,12,True)
for x in(-X,X): ring_tower(x,X,.92,3.55,5.90,12,True)
# gatehouse
for x in(-1.05,1.05): ring_tower(x,-X-.12,.58,2.95,4.70,10)
G=h.stone_box(-.80,.80,-X-.38,-X+.62,0,2.85,'sand',4,None); [rampart(h,w,2.85,'stone',.40,.30) for w in G]; g=G[0]
h.door(g,.80,1.08,1.72,'stone',False,True,'timber'); [h.bar(g.at(u,.0,.075),g.at(u,1.60,.075),.018,'iron') for u in(.42,.61,.80,.99,1.18)]; [h.bar(g.at(.30,v,.08),g.at(1.30,v,.08),.016,'iron') for v in(.35,.75,1.15)]
h.banner(g,.80,2.70,.50,.78); [h.lamp(g,u,1.62) for u in(.16,1.44)]
h.block((0,-X-.62,0),(1.45,.60,.07),'sand'); 
# court: well, stacks and trees along the walls
disc(h,0,-1.35,.035,1.65,'sand',.95,24)
W=tower(h,-2.35,-1.9,.34,0,.46,10,'stone',6); band(h,-2.35,-1.9,.34,.46,.07,.05,10,'sand'); [h.bar((-2.35+e*.30,-1.9,.4),(-2.35+e*.30,-1.9,1.25),.035) for e in(-1,1)]; h.gable(-2.72,-1.98,-2.15,-1.65,1.25,1.60,'x',.10,.06,.02,'roof','plank')
h.barrel(2.55,-2.55,.20,.46); h.barrel(2.95,-2.35,.20,.46); crate(h,2.30,-2.05,0,.42,.3); crate(h,2.85,-1.75,0,.46,-.2)
for x,y in((-2.9,-2.9),(2.95,-3.0),(-3.05,-.4),(3.05,-.2)): h.shrub(x,y,.34,14,R.choice(['bloom','gold']))
# great hall on the left, chapel wing on the right
H1=h.stone_box(-3.25,-1.35,.10,3.20,0,2.55,'sand',4,'stone'); h.gable(-3.25,-1.35,.10,3.20,2.55,4.25,'y',.24,.20,.06,'roof','sand'); [h.window(H1[0],u,.95,.36,.95,False,False,False,'stone') for u in(.55,1.35)]; h.window(h.gables[-2],.95,.35,.36,.60,False,False,False,'stone'); [h.window(H1[3],u,1.35,.34,.80,False,False,False,'stone') for u in(.7,1.6,2.5)]
H2=h.stone_box(1.35,3.25,.35,3.20,0,2.25,'sand',4,'stone'); W2=h.timber_box(1.28,3.32,.28,3.27,2.25,3.15,.70); h.gable(1.28,3.32,.28,3.27,3.15,4.75,'y',.24,.20,.06,'roof','timber'); h.door(H2[0],.60,.66,1.32,'stone',True,True); h.window(H2[0],1.40,.75,.36,.70,False,False,False,'stone'); [h.window(W2[0],u,.18,.32,.50,True,True) for u in(.55,1.49)]; h.window(h.gables[-2],1.02,.35,.32,.48,False); [h.window(W2[1],u,.18,.32,.50) for u in(.6,1.5,2.4)]; h.chimney(2.95,2.55,3.6,5.35,.40); h.chimney(-3.0,2.70,3.2,4.95,.38)
# keep
K=h.stone_box(-1.55,1.55,.55,3.35,0,5.35,'sand',4,'stone')
for w in K: h.slab(w,-.10,w.L+.10,0,.36,0,.14,'stone',.95); h.slab(w,-.06,w.L+.06,2.55,2.70,0,.09,'stone',1.03); h.slab(w,-.08,w.L+.08,5.20,5.38,0,.16,'stone',1.05); rampart(h,w,5.36,'sand',.46,.40)
f=K[0]; h.door(f,1.55,1.02,1.75,'stone',False,True); h.block((0,.28,0),(1.9,.75,.10),'stone'); h.block((0,.40,.10),(1.6,.50,.10),'stone'); [h.window(f,u,1.05,.34,.90,False,False,False,'stone') for u in(.45,2.65)]; [h.window(f,u,3.20,.42,1.10,False,False,False,'stone') for u in(.55,1.55,2.55)]
c=f.at(1.55,2.25,.03); [h.window(K[k],u,3.20,.38,.95,False,False,False,'stone') for k in(1,2,3) for u in(.75,2.05)]
[h.banner(f,u,3.02,.40,1.25) for u in(1.05,2.05)]
U=h.stone_box(-1.02,1.02,.98,2.92,5.36,6.65,'sand',4,'stone'); [h.window(U[0],u,.35,.34,.70,False,False,False,'stone') for u in(.50,1.02,1.54)]; [h.window(U[k],.97,.35,.34,.70,False,False,False,'stone') for k in(1,2,3)]; h.gable(-1.02,1.02,.98,2.92,6.65,8.25,'x',.24,.18,.05,'roof','sand'); h.dormer(0,1.10,1.9,6.85,.56,.50)
for x,y,t,rf,r in((-1.58,.55,5.95,8.05,.44),(1.58,.55,5.95,8.05,.44),(-1.58,3.35,5.75,7.70,.42)):
    W=tower(h,x,y,r,2.75,t,10,'sand',4); band(h,x,y,r,t-.06,.13,.10,10,'stone'); h.limb([(x,y,2.05),(x,y,2.78)],[.08,r],'stone',10,.8); [h.slit(W[k],W[k].L/2,t-3.35,.10,.34,'stone') for k in(5,7,8,9)]; cone(x,y,r,t+.07,rf,10)
W=tower(h,1.45,3.15,.66,0,7.95,12,'sand',4); band(h,1.45,3.15,.66,7.80,.18,.18,12,'stone'); teeth(h,1.45,3.15,.76,7.98,12,.22,.15,.26,'stone'); [h.window(W[k],W[k].L/2,6.75,.16,.60,False,False,False,'stone') for k in range(0,12,2)]; tower(h,1.45,3.15,.50,7.95,8.60,12,'sand',3); cone(1.45,3.15,.52,8.58,10.9,12); flagpole(h,1.45,3.15,10.9,1.05,'cloth',.85)
flagpole(h,-1.02,1.95,8.2,.7,'cloth',.55)
h.ivy(wall[0],1.6,1.8,.7,9); h.ivy(wall[0],6.6,1.9,.5,7); h.ivy(wall[1],2.4,2.0,1.2,12); h.ivy(wall[3],5.0,2.0,1.4,12); h.ivy(wall[2],3.8,2.0,1.6,12); h.ivy(K[3],1.0,4.4,.6,10); h.ivy(H1[0],.12,2.2,.12,4)
[h.shrub(x,y,.30,16,c2) for x,y,c2 in((-2.05,-4.45,'bloom'),(2.05,-4.45,'gold'),(-2.75,-4.40,'plaster'),(2.75,-4.40,'bloom'))]; h.done()
# ===== things the player puts down one by one, one cell each (sim/decor.gd)
h=House('q_flowerbed')
for k in range(14): a=TAU*k/14; r=.66+R.uniform(-.03,.03); h.block((r*math.cos(a),r*math.sin(a)*.86,0),(.25,.17,R.uniform(.12,.17)),'stone',a+math.pi/2+R.uniform(-.1,.1),R.uniform(.85,1.08))
disc(h,0,0,.09,.62,'door',.75,14)
for ring_r,count,col,z in((.50,13,'gold',.30),(.33,9,'bloom',.38),(.15,5,'plaster',.46)):
    for k in range(count):
        a=TAU*(k+R.uniform(-.2,.2))/count; x,y=ring_r*math.cos(a),ring_r*math.sin(a)*.86; t=z+R.uniform(-.03,.05); h.bar((x,y,.08),(x,y,t),.012,'leaf',.9,3)
        for q in range(3): b=R.random()*TAU; h.dab((x+.05*math.cos(b),y+.05*math.sin(b),.12+.06*q),(math.cos(b),math.sin(b),.9),.085,.045,'leaf',R.uniform(.62,.92),Vector((x,y,1)),None,6,.25)
        for q in range(5): b=TAU*q/5+k; h.dab((x+.045*math.cos(b),y+.045*math.sin(b),t),(math.cos(b)*.5,math.sin(b)*.5,1),.042,.036,col,R.uniform(.88,1.1),Vector((x*.4,y*.4,1)),b,6,.25)
        h.solid((x,y,t+.015),(.028,.028,.022),'hay' if col!='gold' else 'timber',lambda d:.95,ICO1)
h.done()
h=House('q_topiary'); h.block((0,0,0),(.62,.62,.26),'sand',0,.95); h.block((0,0,.26),(.68,.68,.05),'stone',0,1.05); h.bar((0,0,.28),(0,0,1.1),.045)
for z,r in((.62,.34),(1.10,.26),(1.47,.18)):
    h.solid((0,0,z),(r*.90,r*.90,r*.84),'leaf',lambda d:.42+.18*d.z,ICO2)
    for i in range(int(330*r)): d=Vector((R.gauss(0,1),R.gauss(0,1),R.gauss(0,1))).normalized(); h.dab(Vector((0,0,z))+Vector((d.x*r,d.y*r,d.z*r*.94)),d+Z*.15,.062,.045,'bloom' if i%17==0 else 'leaf',.60+.40*d.z,d+Z*.3,None,6,.25)
h.done()
h=House('q_banner'); h.block((0,0,0),(.46,.46,.12),'stone',.2); h.block((0,0,.12),(.30,.30,.10),'stone',.6,1.05); h.bar((0,0,.2),(0,0,2.72),.042,'timber',1,7); h.solid((0,0,2.80),(.085,.085,.11),'gold',lambda d:.85+.25*d.z,ICO2)
h.bar((-.40,-.03,2.52),(.40,-.03,2.52),.026); [h.solid((x,-.03,2.52),(.045,.045,.045),'gold',lambda d:1,ICO1) for x in(-.42,.42)]
h.cloth((-.34,-.06,2.50),(.34,-.06,2.50),1.45,'cloth',.30); h.cloth((-.13,-.075,2.18),(.13,-.075,2.18),.52,'gold',.16,1.05,(0,-1,.2),2); h.cloth((-.34,-.07,2.50),(.34,-.07,2.50),.09,'gold',0,1.05,(0,-1,.2),1); h.done()
# a stone keeper with a lantern and a staff, watching over the town
h=House('q_statue')
for z,a,b in((0,1.06,.16),(.16,.86,.14)): h.block((0,0,z),(a,a,b),'stone',0,.95)
W=h.stone_box(-.34,.34,-.34,.34,.30,.98,'sand',5,None); h.block((0,0,.98),(.80,.80,.10),'stone',0,1.05); h.slab(W[0],.16,.52,.20,.46,0,.03,'gold',1.0)
base=1.08; grey=lambda d:.70+.34*d.z-.10*d.y
h.limb([(0,0,base),(0,0,base+.28),(0,0,base+.62),(0,.01,base+.86)],[.30,.25,.19,.15],'stone',12,.86); h.solid((0,.02,base+.84),(.22,.17,.15),'stone',grey,ICO2)
for i in range(7): a=TAU*i/7+.2; h.bar((.285*math.cos(a),.285*math.sin(a),base+.02),(.17*math.cos(a),.17*math.sin(a),base+.70),.020,'stone',.72)
h.solid((0,-.01,base+1.12),(.155,.155,.17),'stone',grey,ICO2); h.limb([(0,.03,base+1.02),(0,.05,base+1.20),(0,.07,base+1.42)],[.205,.19,.02],'stone',11,.82)
h.limb([(.20,.0,base+.84),(.34,-.12,base+.66),(.36,-.26,base+.78)],[.075,.065,.05],'stone',7,.9); h.bar((.36,-.29,base),(.36,-.29,base+1.52),.026,'stone',.85,6); h.solid((.36,-.29,base+1.58),(.075,.075,.09),'gold',lambda d:.85+.25*d.z,ICO1)
h.limb([(-.20,.0,base+.84),(-.33,-.14,base+.70),(-.30,-.34,base+.80)],[.075,.065,.05],'stone',7,.9); h.bar((-.30,-.36,base+.80),(-.30,-.36,base+.70),.012,'iron'); h.block((-.30,-.36,base+.46),(.17,.17,.20),'glass',0,1.2); h.block((-.30,-.36,base+.66),(.21,.21,.045),'iron'); h.block((-.30,-.36,base+.43),(.20,.20,.03),'iron')
h.ivy(W[3],.34,.7,.22,4); h.shrub(.42,.40,.15,8,'bloom'); h.shrub(-.44,-.36,.13,7,'gold'); h.done()
# ===== gifts of the four neighbouring towns, one cell each (sim/decor.gd)
# a little lighthouse from the salt bay
h=House('q_lighthouse')
for k in range(11): a=TAU*k/11+.2; rough(h,.60*math.cos(a),.60*math.sin(a),R.uniform(.17,.25),-.03,'stone',.9,R.uniform(.85,1.05))
disc(h,0,0,.16,.58,'sand',.9,14); z0=.12
for k,(a,b,c) in enumerate(((.46,.42,'plaster'),(.42,.38,'cloth'),(.38,.34,'plaster'),(.34,.305,'cloth'),(.305,.275,'plaster'))): h.limb([(0,0,z0+k*.42),(0,0,z0+(k+1)*.42)],[a,b],c,14,.93)
top=z0+5*.42; band(h,0,0,.28,top-.02,.09,.14,14,'timber')
for k in range(9): a=TAU*k/9; h.bar((.39*math.cos(a),.39*math.sin(a),top+.06),(.39*math.cos(a),.39*math.sin(a),top+.29),.014,'iron')
for z in(.18,.29):
    for k in range(9): a,b=TAU*k/9,TAU*(k+1)/9; h.bar((.39*math.cos(a),.39*math.sin(a),top+z),(.39*math.cos(b),.39*math.sin(b),top+z),.012,'iron')
[h.quad([Vector((.19*math.cos(a),.19*math.sin(a),top+z)) for a,z in((TAU*k/10,.06),(TAU*(k+1)/10,.06),(TAU*(k+1)/10,.46),(TAU*k/10,.46))],'glass',1.2,Vector((math.cos(TAU*(k+.5)/10),math.sin(TAU*(k+.5)/10),0)),.5) for k in range(10)]
for k in range(5): a=TAU*k/5; h.bar((.20*math.cos(a),.20*math.sin(a),top+.05),(.20*math.cos(a),.20*math.sin(a),top+.47),.018,'iron')
h.spire(0,0,.21,top+.45,top+.86,10,.09,'roof',0); h.solid((0,0,top+.90),(.05,.05,.06),'gold',lambda d:.9+.2*d.z,ICO1)
w=Side((-.20,-.455),(1,0),.40,.12); h.slab(w,.05,.35,.0,.56,0,.04,'timber',.9); h.slab(w,.09,.31,.03,.50,.03,.055,'door',1.0); h.block((0,-.62,.0),(.44,.30,.13),'stone')
w=Side((-.1,-.375),(1,0),.2,1.15); h.slit(w,.1,.0,.09,.20,'timber')
h.barrel(.58,-.42,.11,.27); h.limb([(-.62,-.44,.05),(-.50,-.52,.07),(-.44,-.42,.09),(-.55,-.35,.11),(-.62,-.44,.13)],[.026]*5,'hay',6,1.0); h.shrub(-.50,.42,.17,8,'gold'); h.done()
# an arch hung with silk from the hill of the weavers
h=House('q_silkarch')
for x in(-.78,.78):
    h.block((x,0,0),(.34,.40,.16),'stone',.05,.98); h.block((x,0,.16),(.24,.28,.08),'sand',0,1.05); h.bar((x,0,.2),(x,0,2.12),.062,'timber',1,8)
    for z in(.62,1.5): h.limb([(x,0,z),(x,0,z+.07)],[.082,.082],'gold',8,1.0)
A=[(.78*math.cos(math.pi*(1-t/10)),0,2.10+.46*math.sin(math.pi*t/10)) for t in range(11)]; h.limb(A,[.062]*11,'timber',8,1.0)
h.bar((-.92,0,2.10),(.92,0,2.10),.045,'timber',1,7); [h.solid((x,0,2.10),(.06,.06,.06),'gold',lambda d:.9+.2*d.z,ICO1) for x in(-.95,.95)]
h.solid((0,0,2.64),(.085,.085,.10),'gold',lambda d:.85+.25*d.z,ICO2)
silks=['bloom','gold','shutter','plaster','bloom']
for i,c in enumerate(silks): x=-.62+i*.31; h.cloth((x-.145,-.055,2.09),(x+.145,-.055,2.09),(.42,.60,.40,.60,.42)[i],c,.12,1.05,(0,-1,.2),4)
for x,c in((-.70,'shutter'),(.70,'cloth')): h.cloth((x-.02,-.10,2.06),(x+.02+(.16 if x<0 else -.16),-.13,2.06),1.55,c,.10,1.0,(0,-1,.2),6); h.cloth((x-.02,.10,2.06),(x+.02+(.16 if x<0 else -.16),.13,2.06),1.40,'plaster',.10,1.0,(0,1,.2),6)
for x in(-.40,0,.40): z=2.10+.46*math.sin(math.acos(max(-1,min(1,x/.78)))); h.bar((x,0,z),(x,0,z-.20),.008,'iron'); h.block((x,0,z-.34),(.10,.10,.14),'glass',.3,1.2); h.block((x,0,z-.21),(.13,.13,.03),'iron',.3)
for x in(-.80,.80): h.shrub(x*.98,.26,.16,9,'bloom'); h.shrub(x*1.0,-.26,.13,8,'gold')
h.done()
# crystals of the grey mine on a mossy rock
h=House('q_crystal')
for k in range(12): a=TAU*k/12; rough(h,.56*math.cos(a),.50*math.sin(a),R.uniform(.18,.28),-.04,'stone' if k%3 else 'slate',.85,R.uniform(.85,1.0))
rough(h,0,.02,.52,-.10,'stone',.85,.95)
def shard(x,y,lean,turn,r,tall,color,z=.18):
    d=Vector((math.sin(lean)*math.cos(turn),math.sin(lean)*math.sin(turn),math.cos(lean))); o=Vector((x,y,z)); a=d.cross(Vector((0,1,0))).normalized(); b=a.cross(d); R0=[o+(a*math.cos(TAU*k/6)+b*math.sin(TAU*k/6))*r*.86 for k in range(6)]; R1=[o+d*tall*.74+(a*math.cos(TAU*k/6)+b*math.sin(TAU*k/6))*r for k in range(6)]; tip=o+d*tall
    for k in range(6):
        j=(k+1)%6; n=((R0[k]+R0[j])/2-o); n=(n-d*n.dot(d)).normalized(); l=.70+.30*n.dot(Vector((-.4,-.6,.5)))+.12*(k%2); h.quad([R0[k],R0[j],R1[j],R1[k]],color,[l*.72,l*.72,l*1.08,l*1.08],n,.5); h.quad([R1[k],R1[j],tip],color,[l*1.15,l*1.15,1.12],(n+d*.8).normalized(),.5)
SHARDS=((0,.02,.06,1.2,.20,1.62,'shutter'),(.24,-.10,.42,-.4,.14,1.02,'bloom'),(-.25,-.06,.46,3.4,.15,1.14,'shutter'),(.05,-.28,.50,-1.6,.11,.72,'bloom'),(-.08,.28,.42,1.8,.13,.92,'bloom'),(.36,.20,.62,.5,.09,.62,'shutter'),(-.38,.20,.66,2.6,.09,.60,'plaster'),(-.20,-.34,.70,-2.1,.075,.46,'plaster'),(.34,-.32,.74,-.8,.07,.42,'shutter')); [shard(*q) for q in SHARDS]
h.block((-.46,-.52,.0),(.30,.20,.13),'timber',.5,.95); [h.solid((-.46+x,-.52+y,.16),(.06,.05,.05),c,lambda d:.8+.3*d.z,ICO1) for x,y,c in((-.07,.0,'bloom'),(.05,.03,'shutter'),(.0,-.04,'plaster'))]
h.shrub(.55,-.42,.14,8,'gold'); h.shrub(-.56,.36,.15,7,'bloom'); h.done()
# what shines around the crystals at night
h=House('q_crystalglow'); [shard(x,y,lean,turn,r*1.07,tall*1.02,c) for x,y,lean,turn,r,tall,c in SHARDS]; h.done()
# a small windmill of the grain plain; its sails turn on their own (view3d/props_view.gd)
h=House('q_windmill')
tower(h,0,0,.60,0,.42,8,'stone',5,1.0,math.pi/8); band(h,0,0,.58,.40,.07,.07,8,'timber',math.pi/8)
for k in range(8):
    a,b=math.pi/8+TAU*k/8,math.pi/8+TAU*(k+1)/8; lo,hi=.54,.36
    for i in range(6):
        t,u=i/6,(i+1)/6; r,q=lo+(hi-lo)*t,lo+(hi-lo)*u; l=.86+.10*((i+k)%2)+R.uniform(-.03,.03); z=lambda f:.46+1.22*f; o=Vector((math.cos((a+b)/2),math.sin((a+b)/2),.1)); h.quad([(Vector((r*math.cos(a),r*math.sin(a),z(t)))),(Vector((r*math.cos(b),r*math.sin(b),z(t)))),(Vector((q*math.cos(b)*.985,q*math.sin(b)*.985,z(u)))),(Vector((q*math.cos(a)*.985,q*math.sin(a)*.985,z(u))))],'plaster' if i<5 else 'timber',l,o)
    h.bar((lo*math.cos(a),lo*math.sin(a),.46),(hi*math.cos(a),hi*math.sin(a),1.70),.028)
band(h,0,0,.36,1.66,.07,.06,8,'timber',math.pi/8); h.spire(0,0,.38,1.72,2.36,8,.10,'roof',math.pi/8); h.solid((0,0,2.40),(.05,.05,.06),'gold',lambda d:.9+.2*d.z,ICO1)
w=Side((-.17,-.545),(1,0),.34,.0); h.slab(w,.0,.34,.0,.66,-.04,.05,'timber',.95); h.slab(w,.05,.29,.02,.60,.04,.065,'door',1.0); h.block((0,-.70,0),(.44,.24,.08),'stone')
w=Side((.505,-.12),(0,1),.24,.86); h.slab(w,.02,.22,.0,.26,-.08,.03,'timber',.95); h.quad([w.at(.05,.03,.035),w.at(.19,.03,.035),w.at(.19,.23,.035),w.at(.05,.23,.035)],'glass',1,w.n)
h.bar((0,-.30,1.62),(0,-.60,1.62),.045,'timber',1,7); sack(h,.46,-.46,.15,'sand'); sack(h,.64,-.30,.13,'hay'); h.shrub(-.52,-.40,.15,8,'gold'); h.shrub(-.40,.52,.14,8,'bloom'); h.done()
# the sails around their own middle, facing -Y
h=House('q_sails'); h.solid((0,-.03,0),(.085,.07,.085),'gold',lambda d:.85+.25*d.z,ICO2)
for k in range(4):
    a=TAU*k/4+.35; d=Vector((math.cos(a),0,math.sin(a))); e=Vector((-math.sin(a),0,math.cos(a))); f=Vector((0,-1,0)); h.limb([d*.05,d*.98],[.030,.018],'timber',5,1.0)
    p=lambda u,v,o:d*u+e*v+f*o
    h.quad([p(.24,.02,.015),p(.94,.02,.015),p(.94,.27,.05),p(.24,.23,.05)],'plaster' if k%2 else 'cloth',1.04,f); [h.limb([p(u,.0,.02),p(u,.26,.055)],[.011,.011],'timber',4,1.0) for u in(.24,.47,.70,.94)]; h.limb([p(.24,.235,.055),p(.94,.27,.055)],[.011,.011],'timber',4,1.0)
h.done()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/houses.glb'),export_materials='NONE')
for k,v in TOPS.items(): k[0]=='h' and print('	"%s": [%s],'%(k,', '.join('Vector3(%s, %s, %s)'%t for t in v)))
