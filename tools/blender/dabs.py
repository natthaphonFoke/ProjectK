"""Shapes made of flat dabs of colour, shared by painted.py (plants, animals) and houses.py.
UV x picks a colour (slot/16, slots after 15 lie past 1), UV y is painted light (1 is full). Second UV map: x = random number of the piece or how loose cloth is, y = what moves."""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix, noise
TAU=math.tau
def start(seed):
    bpy.ops.wm.read_factory_settings(use_empty=True); global R; R=random.Random(seed); return R
R=random.Random(1)
def ball_of(level):
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=level,radius=1); r=([v.co.copy() for v in bm.verts],[[v.index for v in f.verts] for f in bm.faces]); bm.free(); return r
ICO1,ICO2=ball_of(1),ball_of(2)
LEG,HEAD=.22,.24   # what moves: leaf.gdshader swings the legs and lowers the head, by the weight kept in the random number
def unseen(draw):
    """draws a thing and takes it away again: the owner wants no flags anywhere, and the dice of the things after it stay the same"""
    def run(h,*a,**k):
        lists=[(l,len(l)) for l in(h.v,h.f,h.uv,h.w,h.n)]; draw(h,*a,**k)
        for l,n in lists: del l[n:]
    return run
class Shape:
    colors=[]; soft=False   # soft: small things seen close, with round edges and more sides
    def __init__(s,name): s.name=name; s.v,s.f,s.uv,s.w,s.n=[],[],[],[],[]; s.q={}; s.z={}; s.part=0; s.hip=.4; s.neck=((0,0,0),1)   # q: corners of round dabs, z: sizes of dabs that face the camera
    def face(s,pts,color,lights,norms,rnd=0.0,moves=0.0):
        # the winding follows the normal, so either side can be culled
        moves=moves or s.part
        if moves==LEG: rnd=[max(0,min(1,1-Vector(p).z/s.hip)) for p in pts]
        if moves==HEAD: rnd=[max(0,min(1,(Vector(p)-Vector(s.neck[0])).length/s.neck[1])) for p in pts]
        k=len(pts); listed=lambda q:list(q) if isinstance(q,(list,tuple)) else [q]*k
        pts,lights,rnd=list(pts),listed(lights),listed(rnd); norms=list(norms) if isinstance(norms,list) else [norms]*k
        turn=sum((Vector(pts[i]).cross(Vector(pts[(i+1)%k])) for i in range(k)),Vector()); side=sum((Vector(n) for n in norms),Vector())
        if turn.dot(side)<0:
            for q in(pts,lights,rnd,norms): q.reverse()
        b=len(s.v); s.v+=[tuple(p) for p in pts]; s.f.append(tuple(range(b,b+len(pts)))); c=(s.colors.index(color)+.5)/16
        s.uv+=[(c,l) for l in(lights if isinstance(lights,(list,tuple)) else [lights]*len(pts))]; s.w+=[(r,moves) for r in(rnd if isinstance(rnd,(list,tuple)) else [rnd]*len(pts))]; s.n+=[tuple(Vector(n).normalized()) for n in(norms if isinstance(norms,list) else [norms]*len(pts))]
    def dab(s,c,out,a,b,color,light,norm=None,roll=None,sides=6,moves=0.0):
        """one flat stroke of paint facing out"""
        out=Vector(out).normalized(); u=out.cross(Vector((0,0,1))); u=u.normalized() if u.length>.05 else Vector((1,0,0)); v=u.cross(out); t=R.random()*TAU if roll is None else roll
        u,v=u*math.cos(t)+v*math.sin(t),v*math.cos(t)-u*math.sin(t); c=Vector(c)
        lo,hi,sides=(.92,1.05,max(sides,8)) if s.soft else (.82,1.1,sides)
        s.face([c+u*a*math.cos(TAU*k/sides)*R.uniform(lo,hi)+v*b*math.sin(TAU*k/sides)*R.uniform(lo,hi) for k in range(sides)],color,light,norm or out,R.random(),moves)
    def round_dab(s,c,out,a,b,color,light,norm=None,roll=None,moves=0.0):
        """a dab with a soft round outline: a square whose corners the shader cuts away (third UV map: 1 to 2 and 0 to 1 across it, 0 elsewhere)"""
        out=Vector(out).normalized(); u=out.cross(Vector((0,0,1))); u=u.normalized() if u.length>.05 else Vector((1,0,0)); v=u.cross(out); t=R.random()*TAU if roll is None else roll
        u,v=u*math.cos(t)+v*math.sin(t),v*math.cos(t)-u*math.sin(t); c=Vector(c); b0=len(s.v)
        s.face([c-u*a-v*b,c+u*a-v*b,c+u*a+v*b,c-u*a+v*b],color,light,norm or out,R.random(),moves); s.q[len(s.f)-1]=[(1,0),(2,0),(2,1),(1,1)]
    def facing_dab(s,c,a,b,color,light,norm,upright=False,moves=0.0):
        """a round dab the shader turns to the camera: a speck here, its size in the fourth UV map, below 0 when it stays upright"""
        s.round_dab(c,norm,a*.001,b*.001,color,light,norm,0,moves); s.z[len(s.f)-1]=(-a if upright else a,b)
    def solid(s,c,r,color,light=lambda d:1,ico=ICO1,rough=0,moves=0.0,turn=None,rnd=0.0):
        c=Vector(c); r=Vector(r if hasattr(r,'__len__') else(r,r,r)); ico=ICO2 if s.soft and ico is ICO1 and max(r)>.07 else ico; vs,fs=ico; m=turn or Matrix.Identity(3); o=Vector((R.random()*9,R.random()*9,0))
        pos=[c+m@Vector((d.x*r.x,d.y*r.y,d.z*r.z))*(1+rough*noise.noise(d*1.6+o)) for d in vs]
        for f in fs: s.face([pos[i] for i in f],color,[light(vs[i]) for i in f],[m@vs[i] for i in f],rnd,moves)
    def limb(s,pts,radii,color,n=6,light=1.0,moves=0.0):
        pts=[Vector(p) for p in pts]; ring=[]; n=max(n,14 if max(radii)>.12 else 10 if max(radii)>.05 else 6) if s.soft else n
        for i,p in enumerate(pts):
            d=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized(); a=d.cross(Vector((0,1,0)) if abs(d.y)<.9 else Vector((1,0,0))).normalized(); b=a.cross(d); ring.append((p,[a*math.cos(TAU*k/n)+b*math.sin(TAU*k/n) for k in range(n)],radii[i]))
        for (p,q,r),(p2,q2,r2) in zip(ring,ring[1:]):
            for k in range(n): j=(k+1)%n; s.face([p+q[k]*r,p+q[j]*r,p2+q2[j]*r2,p2+q2[k]*r2],color,light,[q[k],q[j],q2[j],q2[k]],0,moves)
    def done(s):
        me=bpy.data.meshes.new(s.name); me.from_pydata(s.v,[],s.f); a=me.uv_layers.new(name='UVMap'); b=me.uv_layers.new(name='Move')
        for i,((x,y),(p,q)) in enumerate(zip(s.uv,s.w)): a.data[i].uv=(x,1-y); b.data[i].uv=(p,1-q)
        if s.q:
            d=me.uv_layers.new(name='Dab')
            for i,face in enumerate(me.polygons):
                for k,j in enumerate(face.loop_indices): d.data[j].uv=(s.q[i][k][0],1-s.q[i][k][1]) if i in s.q else (0,1)
        if s.z:
            d=me.uv_layers.new(name='Size')
            for i,face in enumerate(me.polygons):
                for j in face.loop_indices: x,y=s.z.get(i,(0,0)); d.data[j].uv=(x,1-y)
        me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.normals_split_custom_set(s.n)
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(s.name,me)); print(s.name,sum(len(f)-2 for f in s.f),'triangles')
