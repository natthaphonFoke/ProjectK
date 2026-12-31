"""Smooth rocks: crags for stony ground, rock faces for high ground, boulders and pebbles (view3d/rocks.gd, view3d/cliffs_view.gd).
usage (repo root): python tools/blender/rocks.py [preview folder]
Writes assets/models/rocks.glb. Every rock is a soft-edged solid cut by planes (signed distance field), meshed, thinned, and lit by its own hollows.
UV x slot 3 is rock, slot 9 leaves, slot 11 raw ore, slot 12 rock with seams of ore (the shader draws them) and slot 13 the dark of a cave, UV y is painted light, UV2 x is the tone of the stone. One cell is 2 units.
Wall pieces stand on the low ground at z 0, back at y=0 under the high ground, face towards -Y (Godot +Z)."""
import bpy, math, os, sys
import numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import dabs, house_kit; R=dabs.start(83); house_kit.R=R; from house_kit import *; R=house_kit.R
G=np.random.default_rng(83); RISE=2.3   # same as Relief.RISE
LAT=G.random((32,32,32))
def noise3(p,s,o=0.0):
    q=p*s+o+50; i=np.floor(q).astype(int); f=q-i; f=f*f*(3-2*f); i&=31; j=(i+1)&31; g=lambda a,b,c:LAT[a,b,c]; x,y,z=f.T
    a=g(i[:,0],i[:,1],i[:,2])*(1-x)+g(j[:,0],i[:,1],i[:,2])*x; b=g(i[:,0],j[:,1],i[:,2])*(1-x)+g(j[:,0],j[:,1],i[:,2])*x; c=g(i[:,0],i[:,1],j[:,2])*(1-x)+g(j[:,0],i[:,1],j[:,2])*x; d=g(i[:,0],j[:,1],j[:,2])*(1-x)+g(j[:,0],j[:,1],j[:,2])*x
    return ((a*(1-y)+b*y)*(1-z)+(c*(1-y)+d*y)*z)-.5
class Stone:
    """a block with softly rounded edges: sides lean a little, the top is cut by two or three slanting planes"""
    def __init__(s,c,size,soft=.10,lean=.22,sides=7,yaw=None,top=.45):
        s.c=np.array(c,float); s.size=np.array(size,float); s.k=soft*min(size); s.tone=G.random(); s.off=G.random()*20; n=[]; a0=G.random()*TAU if yaw is None else yaw
        for i in range(sides): a=a0+TAU*(i+G.uniform(-.28,.28))/sides; t=G.uniform(-.05,lean); n.append((math.cos(a)*math.cos(t),math.sin(a)*math.cos(t),math.sin(t),G.uniform(.84,1.0)))
        for i in range(3): a=a0+TAU*(i+G.uniform(-.3,.3))/3; t=G.uniform(top,top+.75); n.append((math.cos(a)*math.cos(t),math.sin(a)*math.cos(t),math.sin(t),G.uniform(.80,.96)))
        for i in range(2): a=G.random()*TAU; t=G.uniform(.2,.6); n.append((math.cos(a)*math.cos(t),math.sin(a)*math.cos(t),math.sin(t),G.uniform(.86,.98)))
        n+=[(0,0,1,1.0),(0,0,-1,1.0)]; s.n=np.array([q[:3] for q in n]); s.n/=np.linalg.norm(s.n,axis=1)[:,None]; s.d=np.array([q[3] for q in n])*np.linalg.norm(s.n*s.size,axis=1)
    def __call__(s,p):
        q=p-s.c; q=q+np.stack([noise3(p,1.7,s.off),noise3(p,1.7,s.off+5),noise3(p,1.7,s.off+9)],-1)*.22*s.size.min()
        v=(q@s.n.T-s.d)/s.k; m=v.max(1); return (m+np.log(np.exp(v-m[:,None]).sum(1)))*s.k
def field(stones,p,seam=.035,rough=.05):
    """all stones together: a tight seam between them, fine unevenness on every face"""
    d=np.stack([s(p) for s in stones],1); m=d.min(1); e=np.exp(-(d-m[:,None])/seam).sum(1); return m-np.log(e)*seam*.35+(noise3(p,2.6)*.6+noise3(p,6.0,3)*.4)*rough
def mesh(f,lo,hi,step):
    """surface nets"""
    lo,hi=np.array(lo,float),np.array(hi,float); n=np.ceil((hi-lo)/step).astype(int)+1; g=np.stack(np.meshgrid(*[lo[i]+np.arange(n[i])*step for i in range(3)],indexing='ij'),-1); v=f(g.reshape(-1,3)).reshape(n)
    total=np.zeros(tuple(n-1)+(3,)); count=np.zeros(tuple(n-1)); cut=lambda s:tuple(slice(o,o+m) for o,m in zip(s,n-1))
    for ax in range(3):
        for a in(0,1):
            for b in(0,1):
                s=[0,0,0]; s[(ax+1)%3]=a; s[(ax+2)%3]=b; e=list(s); e[ax]=1; p,q=v[cut(s)],v[cut(e)]; on=(p<0)!=(q<0); t=np.where(on,p/np.where(on,p-q,1),0); at=np.zeros(total.shape); at[...,:]=s; at[...,ax]=t; total+=at*on[...,None]; count+=on
    live=count>0; index=-np.ones(live.shape,int); index[live]=np.arange(live.sum()); points=lo+(np.argwhere(live)+total[live]/count[live][:,None])*step; faces=[]
    for ax in range(3):
        b,c=(ax+1)%3,(ax+2)%3; p=np.take(v,range(n[ax]-1),ax); q=np.take(v,range(1,n[ax]),ax); at=np.argwhere((p<0)!=(q<0)); at=at[(at[:,b]>0)&(at[:,c]>0)&(at[:,b]<n[b]-1)&(at[:,c]<n[c]-1)]; quad=[]
        for x,y in((-1,-1),(0,-1),(0,0),(-1,0)): i=at.copy(); i[:,b]+=x; i[:,c]+=y; quad.append(index[tuple(i.T)])
        quad=np.stack(quad,1); flip=p[tuple(at.T)]>0; quad[flip]=quad[flip][:,::-1]; faces.append(quad)
    return points,np.concatenate(faces)
def slope(f,p,e=.02): g=np.stack([f(p+np.eye(3)[i]*e)-f(p-np.eye(3)[i]*e) for i in range(3)],-1); return g/np.maximum(np.linalg.norm(g,axis=1),1e-9)[:,None]
def rocks(h,stones,triangles,step=.07,floor=-.12,back=None,rough=.05,seam=.035,slot='stone'):
    """adds the stones to h as one skin with about this many triangles. back: nothing behind this y"""
    f=lambda p:field(stones,p,seam,rough); lo=np.min([s.c-s.size*1.25 for s in stones],0); hi=np.max([s.c+s.size*1.25 for s in stones],0); lo[2]=max(lo[2],floor-.1)
    P,F=mesh(f,lo-.1,hi+.1,step); g=slope(f,P); P=P-g*f(P)[:,None]*.8
    keep=(P[F][:,:,2].max(1)>floor)&((P[F][:,:,1].min(1)<back) if back is not None else True); F=F[keep]; me=bpy.data.meshes.new('raw'); me.from_pydata(P.tolist(),[],F.tolist()); me.update(); o=bpy.data.objects.new('raw',me); bpy.context.scene.collection.objects.link(o)
    mod=o.modifiers.new('thin','DECIMATE'); mod.ratio=min(1,triangles/(len(F)*2)); mod.use_collapse_triangulate=True; got=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); P=np.array([v.co[:] for v in got.vertices]); T=[tuple(q.vertices) for q in got.polygons]; bpy.data.objects.remove(o)
    n=slope(f,P,.045); d=np.stack([s(P) for s in stones],1); w=np.exp(-d/.05); tone=(w*np.array([s.tone for s in stones])).sum(1)/w.sum(1); shade=np.ones(len(P))
    for r in(.10,.22,.45): shade*=np.clip(.35+.65*(f(P+n*r)/r),.35,1)**.55   # hollows are dark
    z=np.clip(P[:,2]/max(.6,hi[2]),0,1); light=np.clip(.30+.52*shade+.16*n[:,2]+.10*z,.08,1.08)
    for t in T: h.face([P[i] for i in t],slot,[float(light[i]) for i in t],[n[i] for i in t],[float(tone[i]) for i in t])
def fringe(h,x0,x1,z,y,n,drop=.16):
    """grass that hangs over the edge"""
    for i in range(int(n*2.2)):   # blades that lean out and hang
        x=R.uniform(x0,x1); b=Vector((x,y+R.uniform(-.02,.24),z-.03)); o=Vector((R.gauss(0,.35),-1,0)).normalized(); side=Vector((-o.y,o.x,0))*R.uniform(.022,.036); l=R.uniform(.7,1.35); r=R.random(); up=Vector((0,-.35,1)); light=R.uniform(.74,1.02)
        q=[b,b+o*.13*l+Z*.13*l,b+o*.27*l+Z*.08*l,b+o*.36*l-Z*(drop*.8+.10)*l]
        h.face([q[0]-side,q[0]+side,q[1]+side,q[1]-side],'leaf',[light*.62]*2+[light*.9]*2,up,r,.25); h.face([q[1]-side,q[1]+side,q[2]+side*.75,q[2]-side*.75],'leaf',light,up,r,.25); h.face([q[2]-side*.75,q[2]+side*.75,q[3]],'leaf',[light,light,light*.92],up,r,.25)
def tufts(h,spots,n=9):
    """little cushions of moss and grass in the cracks"""
    for x,y,z in spots:
        for i in range(n): h.dab((x+R.gauss(0,.10),y+R.gauss(0,.08),z+R.uniform(0,.09)),(R.gauss(0,.4),R.gauss(0,.4),1),R.uniform(.05,.10),R.uniform(.035,.06),'leaf',R.uniform(.70,1.05),(0,0,1),None,6,.25)
def pebbles(h,n,x0,x1,y0,y1,lo=.07,hi=.17):
    s=[]
    for i in range(n): r=R.uniform(lo,hi); s.append(Stone((R.uniform(x0,x1),R.uniform(y0,y1),r*.25),(r*R.uniform(1,1.4),r,r*.72),.35,.4))
    rocks(h,s,44*n,.045,-.05,None,.02)
def twice(name,make,far=.30):
    """near and far copies of the same rock; the far one also throws the shadow"""
    global G
    state,mood=G.bit_generator.state,R.getstate()
    for pre,k in(('',1),('far_',far)):
        G.bit_generator.state=state; R.setstate(mood); h=House(pre+name); h.soft=k==1; make(h,k); h.done()
# --- crags stand where four stony cells meet, reach 1.15 to every side, one or two high blocks and lower ones leaning on them
def crag(kind):
    def make(h,k):
        tall=(1.75,1.35,2.15,1.05)[kind]; s=[Stone((.05,.05,tall*.36),(.80,.70,tall*.66),.26,.34,8,None,.62)]; count=(5,6,5,6)[kind]
        for i in range(count): a=TAU*(i+G.uniform(-.25,.25))/count+kind; d=G.uniform(.55,.80); t=tall*G.uniform(.34,.76); s.append(Stone((d*math.cos(a),d*math.sin(a),t*.34),(G.uniform(.40,.60),G.uniform(.38,.54),t*.64),.30,.36,8,None,.6))
        for i in range(3): a=G.random()*TAU; r=G.uniform(.14,.24); s.append(Stone((1.12*math.cos(a),1.12*math.sin(a),r*.3),(r*1.3,r,r*.8),.3,.4))
        rocks(h,s,int(820*k),.075)
        if k==1: tufts(h,[(.9*math.cos(a),.9*math.sin(a),.02) for a in(1.0,2.9,4.7)],10)
    return make
for i in range(4): twice('r_crag_%d'%i,crag(i))
# --- boulders for the rim of stony ground and for meadows
def boulder(kind):
    def make(h,k):
        b=(.52,.44,.60,.36)[kind]; s=[Stone((0,0,b*.42),(b*1.10,b*.92,b*(.86,1.0,.66,.8)[kind]),.34,.40,8,None,.6)]
        for i in range((2,1,3,2)[kind]): a=G.random()*TAU; r=b*G.uniform(.36,.62); s.append(Stone((b*1.12*math.cos(a),b*1.12*math.sin(a),r*.3),(r*1.2,r,r*.8),.26,.4))
        rocks(h,s,int(330*k),.055,-.08)
        if k==1: tufts(h,[(b*.9,-b*.5,0),(-b*.8,b*.6,0)],7)
    return make
for i in range(4): twice('r_boulder_%d'%i,boulder(i),.36)
for i in range(3): h=House('r_pebbles_%d'%i); pebbles(h,(6,8,5)[i],-.5,.5,-.45,.45,.05,(.13,.10,.18)[i]); h.done()
# --- rock faces: buttresses side by side, a lower rank before them, fallen stones at the foot
def face(kind):   # one piece of a cliff, 1.5 wide, laid every 1.0 along the brink so that they grow into each other
    def make(h,k):
        s=[Stone((0,.02,RISE*.47),(.86,.36,RISE*.50),.12,.16,6,None,.95)]   # what shows in the gaps
        for x in((-.44,.36),(-.30,.50),(-.48,.34),(-.36,.44),(-.50,.40),(-.38,.52))[kind]: b=G.uniform(.38,.66); t=RISE*G.uniform(.86,1.05); hz=RISE*G.uniform(.26,.48); s.append(Stone((x,-.22+G.uniform(-.10,.05),t-hz),(b,.44,hz),.24,.24,6,None,.80))
        for x in((-.10,.62),(-.62,.16),(.02,),(-.58,.30),(.0,.66),(-.20,))[kind]: b=G.uniform(.42,.78); t=RISE*G.uniform(.32,.70); s.append(Stone((x,-.46+G.uniform(-.08,.05),t*.40),(b,.44,t*.60),.28,.34,7,None,.65))
        for i in range((2,1,2,3,1,2)[kind]): r=G.uniform(.12,.25); s.append(Stone((G.uniform(-.6,.6),G.uniform(-1.02,-.82),r*.3),(r*1.3,r,r*.8),.32,.4))
        rocks(h,s,int(560*k),.075,-.1,.10)
        fringe(h,-.78,.78,RISE+.03,-.34,int(30*k),.22)
        if k==1: tufts(h,[(G.uniform(-.6,.6),-.70,RISE*G.uniform(.34,.52)),(G.uniform(-.6,.6),-.60,RISE*.62)],7)
        if kind in(1,4): h.ivy(Side((-.7,-.74),(1,0),1.4,0),R.uniform(.4,1.0),R.uniform(1.3,1.8),.30,3)
    return make
for i in range(6): twice('r_face_%d'%i,face(i))
for i in range(3):   # shards that break the line of a mountain
    h=House('r_peak_%d'%i); s=[]
    for j in range((3,4,3)[i]): a=TAU*j/3+i; d=.44*(j>0); t=G.uniform(1.5,2.3)*(1.25 if j==0 else .72); s.append(Stone((d*math.cos(a),d*math.sin(a),t*.40),(G.uniform(.36,.52),G.uniform(.34,.48),t*.62),.11,.34,6,None,.7))
    rocks(h,s,520,.075,-.3); h.done()
# --- stairs: one cell long, climb towards +Y (Godot -Z), low end at y -1. Worn slabs between boulders
def slab(x,y,z,a,b,t):
    k=Stone((x,y,z),(a,b,t),.30,.02,4,G.uniform(-.03,.03),1.2); f=np.array([[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1],[.62,0,.78],[-.62,0,.78],[0,-.62,.78]]); k.n=f/np.linalg.norm(f,axis=1)[:,None]; k.d=np.array([a,a,b,b,t,t,.62*a+.70*t,.62*a+.70*t,.62*b+.70*t]); k.k=.035; return k
h=House('r_stairs'); STEPS=7; deep=2.0/STEPS
for i in range(STEPS):
    z=RISE*(i+1)/STEPS; y=-1+deep*(i+.5); cut=G.uniform(-.25,.25); bend=.05*math.sin(i*1.7)
    for x0,x1 in((-.74,cut),(cut,.74)): rocks(h,[slab((x0+x1)/2+bend,y+G.uniform(-.02,.02),z-.21,(x1-x0)/2+.015,deep*.74,.23)],120,.05,-.3,None,.018)
for e in(-1,1):
    s=[]
    for i in range(6): y=-1.05+.42*i; z=RISE*(i+.3)/6; r=G.uniform(.24,.32); s.append(Stone((e*(.92+G.uniform(-.03,.05)),y,z*.55),(r,r*1.05,z*.55+r*G.uniform(.75,1.15)),.30,.22,7,None,.7))
    rocks(h,s,620,.075,-.15,None,.04); tufts(h,[(e*1.12,-1.1,0),(e*.84,-.45,RISE*.30),(e*.88,.35,RISE*.66)],9)
h.done()
# --- ruins in the woods: carved blocks gone round with age
def carved(c,size,turn=(0,0,0),soft=.05,round_=0):
    """a dressed stone; round_: a drum with that many sides"""
    k=Stone(c,size,.3,.1,4); m=np.array(Matrix.Rotation(turn[2],3,'Z')@Matrix.Rotation(turn[1],3,'Y')@Matrix.Rotation(turn[0],3,'X')); a,b,t=size
    if round_: f=[(math.cos(TAU*i/round_),math.sin(TAU*i/round_),0) for i in range(round_)]+[(0,0,1),(0,0,-1)]; d=[a]*round_+[t,t]
    else: f=[(1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(0,0,-1)]; d=[a,a,b,b,t,t]
    k.n=np.array(f,float)@m.T; k.d=np.array(d,float)*G.uniform(.97,1.02); k.k=soft; k.size=np.array([max(size)]*3,float)*.8; return k
def column(x,y,high,r=.24,tilt=0):
    s=[carved((x,y,.10),(r*1.55,r*1.55,.14),(0,0,G.uniform(-.1,.1)))]; z=.24
    while z<high: t=G.uniform(.20,.28); s.append(carved((x+tilt*z+G.uniform(-.02,.02),y+G.uniform(-.02,.02),z+t),(r*G.uniform(.95,1.03),r,t),(0,tilt,G.random()),.045,10)); z+=t*2
    return s,z
def vines(h,x,y,high,n=5):
    for w in(Side((x-.30,y-.225),(1,0),.6,0),Side((x+.225,y-.30),(0,1),.6,0)): h.ivy(w,.30,high,.20,n,.075)
def ruin(kind):
    def make(h,k):
        s=[]
        if kind==0:   # an arch, half of it still up
            a,top=column(-.95,0,1.55); b,low=column(.95,0,1.30); s+=a+b
            for i in range(7):
                t=math.pi-(i+.5)*math.pi/9; s.append(carved((.95*math.cos(t),0,top+.02+.95*math.sin(t)),(.148,.25,.215),(0,math.pi/2-t+math.pi/2,0),.022))
            s+=[carved((.55,-.75,.12),(.24,.20,.17),(.2,.5,.7)),carved((1.35,-.62,.10),(.20,.17,.24),(.1,1.4,.3)),carved((.15,.70,.08),(.24,.18,.15),(.1,-.2,1.1))]
        elif kind==1:   # a colonnade: two carry their beam, one is broken, one lies in the grass
            ends=[]
            for x in(-1.25,-.30): a,z=column(x,0,1.70); s+=a; ends.append(z)
            s.append(carved((-.78,0,sum(ends)/2+.13),(.86,.27,.16),(0,math.atan2(ends[0]-ends[1],.95),.02))); a,_=column(.68,.05,.70); s+=a
            for i in range(3): s.append(carved((.55+.46*i,-.72-.10*i,.20),(.22,.22,.22),(math.pi/2,0,1.35+.06*i),.045,10))
        else:   # standing stones around a flat altar
            for i in range(6):
                t=TAU*i/6+.25; tall=(.95,1.25,.55,1.10,.80,1.30)[i]; s.append(Stone((1.20*math.cos(t),1.20*math.sin(t),tall*.40),(.26,.22,tall*.62),.26,.12,7,None,.95))
            s+=[carved((0,0,.10),(.62,.62,.12),(0,0,.4),.05,8),carved((0,0,.30),(.42,.42,.14),(0,0,.2),.05,8)]
        rocks(h,s,int((2300,2300,1900)[kind]*k),.072,-.1,None,.045,.03)
        if k==1:
            tufts(h,[(-.95,-.42,0),(.95,.38,0),(.4,-.8,0),(-.3,.5,0)],12)
            for x,y,t in((((-.95,0,1.9),(.95,0,1.2)),((-1.25,0,1.6),(.68,.05,.8)),())[kind]): vines(h,x,y,t)
            for i in range(9): t=R.random()*TAU; d=R.uniform(.7,1.5); h.dab((d*math.cos(t),d*math.sin(t),R.uniform(.05,.12)),(0,-.2,1),.12,.09,'leaf',R.uniform(.7,1),None,None,8,.25)
    return make
for i in range(3): twice('r_ruin_%d'%i,ruin(i),.32)
# --- ore country: crags split by a vein of raw ore, and a low cave mouth (view3d/painted_nature.gd). UV x slot 11 ore, slot 13 the dark inside
def lumps(h,spots,slot='gold'):
    """raw ore: small sharp nuggets half sunk in the rock"""
    for x,y,z,r,out in spots:
        o=Vector(out).normalized(); a=o.orthogonal().normalized(); b=o.cross(a); n=R.choice((5,6)); turn=R.random()*TAU; tone=R.random(); c=Vector((x,y,z))
        ring=[c+(a*math.cos(turn+TAU*i/n)+b*math.sin(turn+TAU*i/n))*r*R.uniform(.8,1.15) for i in range(n)]; tip=c+o*r*R.uniform(.75,1.15)+a*R.uniform(-.2,.2)*r; base=[q-o*r*.6 for q in ring]
        for i in range(n):
            j=(i+1)%n; m=(ring[i]-c+ring[j]-c).normalized(); f=(m+o*.9).normalized(); light=.55+.35*f.z+R.uniform(-.08,.12)
            h.face([ring[i],ring[j],tip],slot,[light,light,light+.18],[f]*3,tone); h.face([base[i],base[j],ring[j],ring[i]],slot,[light*.6]*2+[light*.9]*2,[m]*4,tone)
def ore(kind):
    def make(h,k):
        tall=(1.55,1.15,1.85)[kind]; s=[Stone((.05,.05,tall*.36),(.78,.68,tall*.66),.24,.30,8,None,.62)]; count=(4,5,5)[kind]
        for i in range(count): a=TAU*(i+G.uniform(-.25,.25))/count+kind; d=G.uniform(.50,.76); t=tall*G.uniform(.30,.70); s.append(Stone((d*math.cos(a),d*math.sin(a),t*.34),(G.uniform(.34,.52),G.uniform(.32,.48),t*.62),.26,.34))
        rocks(h,s,int(700*k),.075,slot='sand')
        f=lambda p:field(s,p); spots=[]
        for v in range(2):   # nuggets stand out in two clusters where a seam comes to the surface
            a=-math.pi/2+(v-.5)*1.7+kind*.5; high=tall*(.30,.52)[v]
            for i in range(5 if k==1 else 3):
                z=high+R.gauss(0,.10); w=a+R.gauss(0,.13); p=np.array([[1.7*math.cos(w),1.7*math.sin(w),z]]); d=np.array([[-math.cos(w),-math.sin(w),0]])
                for step in range(40):
                    gap=float(f(p)[0])
                    if gap<.01 or np.hypot(*p[0,:2])<.08: break
                    p=p+d*max(gap*.8,.01)
                if np.hypot(*p[0,:2])>=.08: g=slope(f,p)[0]; spots.append((*p[0],R.uniform(.07,.15),tuple(g)))
        lumps(h,spots)
        for i in range(3 if k==1 else 1): a=TAU*R.random(); d=R.uniform(.95,1.2); lumps(h,[(d*math.cos(a),d*math.sin(a),.03,R.uniform(.07,.12),(0,0,1))])
    return make
for i in range(3): twice('r_ore_%d'%i,ore(i))
def cave(h,k):   # opens towards -Y
    s=[Stone((-1.10,.05,.62),(.46,.78,1.02),.22,.22,7,None,.7),Stone((1.12,.10,.58),(.46,.74,.98),.22,.22,7,None,.7),Stone((0,.30,1.86),(1.32,.74,.46),.24,.16,8,None,.8),Stone((.10,1.00,.95),(1.25,.50,1.25),.22,.3,8,None,.6),
       Stone((-1.35,-.55,.16),(.34,.28,.26),.3,.4),Stone((1.30,-.62,.12),(.26,.24,.20),.3,.4),Stone((-.50,.50,2.34),(.46,.40,.34),.26,.3)]
    rocks(h,s,int(1000*k),.08,slot='sand')
    n=9; arch=[(.84*math.cos(math.pi*i/n),1.52*math.sin(math.pi*i/n)**.8+.02) for i in range(n+1)]   # black hollow, lighter where the day gets in
    for i in range(n):
        (x0,z0),(x1,z1)=arch[i],arch[i+1]; h.face([(x0,.02,z0),(x1,.02,z1),(0,.10,.45)],'iron',[.30,.30,0],[(0,-1,0)]*3,.5)
        h.face([(x0*1.10,-.42,z0*1.08),(x1*1.10,-.42,z1*1.08),(x1,.02,z1),(x0,.02,z0)],'iron',[.95,.95,.35,.35],[(0,-1,0)]*4,.5)
    lumps(h,[(-.55,-.85,.04,.12,(0,0,1)),(-.38,-.98,.03,.09,(0,0,1)),(.62,-1.0,.04,.13,(0,0,1)),(.80,-.84,.03,.09,(0,0,1))])
    if k==1: tufts(h,[(-.9,-.95,0),(1.05,-.95,0),(.3,.1,2.3)],9)
twice('r_cave',cave,.32)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/rocks.glb'),export_materials='NONE')
