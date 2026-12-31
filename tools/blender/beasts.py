"""Four-legged animals and monsters: one skeleton with real knees, many bodies grown over it (docs/CREATURES.md explains the rules).
usage (repo root): python tools/blender/beasts.py [cow pig wolf boar bear]
Writes assets/models/beasts/<name>.glb: one skin on 22 bones with the clips idle, walk, run, eat, strike and fall.
Colours: view3d/painted/person.gdshader (UV x picks a slot, UV y is painted light). Animals face -Y here and +Z in the game."""
import bpy, math, os, random, sys
from mathutils import Vector, Matrix, noise
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
FPS=30; TAU=math.tau
COLORS=['skin','cloth','trousers','hair','boots','leather','wood','iron','straw','eye','cheek','accent','white','felt']
# skin main coat, cloth belly or patches, trousers dark parts, hair a fourth colour, felt moss and leaves
COAT=['skin','cloth','trousers','hair']
def tone(c,l): return ((COLORS.index(c)+.5)/16,1-max(.05,min(1,l)))
def ease(k): k=max(0,min(1,k)); return k*k*(3-2*k)
R=random.Random(5)

class Body:
    """the outside of an animal; every corner knows which bones carry it"""
    def __init__(s): s.v,s.w,s.f,s.uv,s.balls=[],[],[],[],[]; s.rules=[]; s.lie,s.coat,s.hair,s.lit={},{},{},{}   # for corners of the skin: normal, weights of the coat colours, how hairy, painted light
    def put(s,pts,faces,color,weight,light):
        b=len(s.v); s.v+=[tuple(p) for p in pts]; s.w+=[weight(Vector(p)) for p in pts]
        for q in faces: s.f.append([b+i for i in q]); s.uv.append([tone(color,light[i]) for i in q])
        if color in COAT: s.coat.update({b+i:[float(color==c) for c in COAT] for i in range(len(pts))})
    def ball(s,c,r,bone): s.balls.append((Vector(c),Vector(r if hasattr(r,'__len__') else (r,r,r)),bone))
    def rod(s,pts,bones,step=.35):
        """balls along a bent line; pts (x,y,z,radius), bones one per stretch"""
        for (p,q,b) in zip(pts,pts[1:],bones):
            a,e=Vector(p[:3]),Vector(q[:3]); n=max(1,int((e-a).length/(min(p[3],q[3])*step)))
            for k in range(n+1): s.ball(a.lerp(e,k/n),p[3]+(q[3]-p[3])*k/n,b)
    def melt(s,color,fine=.02,smooth=6,most=2600,soft=.028,blur=.014,hairy=1.0):
        """melts the balls laid so far, and the locks asked for with fur(), into one soft skin: roots of hair vanish into the body.
        Coat colours run into each other over blur; the nearest balls hand their bones to it"""
        v,f=[],[]; bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3,radius=1); o=bpy.context.object; unit=[x.co.copy() for x in o.data.vertices]; tri=[list(p.vertices) for p in o.data.polygons]; bpy.data.objects.remove(o)
        for c,r,_ in s.balls: b=len(v); v+=[(c.x+d.x*r.x,c.y+d.y*r.y,c.z+d.z*r.z) for d in unit]; f+=[[b+i for i in q] for q in tri]
        def fuse(v,f,voxel,rounds,most=None):
            me=bpy.data.meshes.new('skin'); me.from_pydata(v,[],f); o=bpy.data.objects.new('skin',me); bpy.context.scene.collection.objects.link(o)
            m=o.modifiers.new('a','REMESH'); m.mode='VOXEL'; m.voxel_size=voxel; m=o.modifiers.new('b','SMOOTH'); m.factor=.5; m.iterations=rounds; get=lambda: o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
            bpy.context.view_layer.update()
            if most: m=o.modifiers.new('c','DECIMATE'); m.ratio=1; bpy.context.view_layer.update(); m.ratio=min(1,most/sum(len(p.vertices)-2 for p in get().polygons)); bpy.context.view_layer.update()
            e=get(); out=([x.co.copy() for x in e.vertices],[x.normal.copy() for x in e.vertices],[list(p.vertices) for p in e.polygons]); bpy.data.objects.remove(o); return out
        rules,s.rules=s.rules,[]; pts,nor,faces=fuse(v,f,fine,smooth,None if rules else most); from mathutils.bvhtree import BVHTree
        bare=(pts,nor,faces); tree=BVHTree.FromPolygons(pts,faces)
        if rules:
            v,f=list(pts),[list(q) for q in faces]
            for where,count,long,wide,lift,flow in rules:
                made=tries=0
                while made<count and tries<count*40:
                    tries+=1; q=faces[R.randrange(len(faces))]; c=sum((pts[i] for i in q),Vector())/len(q); n=sum((nor[i] for i in q),Vector()).normalized(); k=where(c,n)
                    if k<=0 or R.random()>k: continue
                    d=Vector(flow(c) if callable(flow) else flow); d=d-n*d.dot(n); d=((d.normalized() if d.length>.05 else Vector((0,0,-1)))+n*lift+Vector((R.uniform(-.16,.16),0,R.uniform(-.10,.10)))).normalized(); l=long*k*R.uniform(.75,1.2); side=d.cross(n).normalized(); up=side.cross(d); b=len(v)
                    # a lock swells out of the skin, bends back towards it and ends in a soft point
                    for t,w,h in((-.10,.55,-.55),(.18,1.0,-.10),(.50,.86,.08),(.80,.48,-.02),(1.0,.10,-.16)):
                        at=c+d*l*t+n*wide*h; v+=[at+(side*math.cos(TAU*j/6)+up*.72*math.sin(TAU*j/6))*wide*w for j in range(6)]
                    f+=[[b+i*6+j,b+i*6+(j+1)%6,b+i*6+6+(j+1)%6,b+i*6+6+j] for i in range(4) for j in range(6)]+[[b+5-j for j in range(6)],[b+24+j for j in range(6)]]; made+=1
            pts,nor,faces=fuse(v,f,.0085,2,most)
        balls=s.balls; s.balls=[]
        def weight(p):
            w={}
            for c,r,b in balls:
                d=p-c; k=Vector((d.x/r.x,d.y/r.y,d.z/r.z)).length; away=(k-1)*min(r); w[b]=max(w.get(b,0),math.exp(-away/soft))
            top=sorted(w.items(),key=lambda q:-q[1])[:3]; t=sum(q for _,q in top); return {b:q/t for b,q in top if q/t>.03}
        spray=[Vector((0,0,0))]+[Vector((math.sin(a*2.4)*math.sqrt(1-z*z),math.cos(a*2.4)*math.sqrt(1-z*z),z)) for a,z in((k,1-2*(k+.5)/12) for k in range(12))]
        low,high=min(p.z for p in pts),max(p.z for p in pts); b=len(s.v)
        for p,n in zip(pts,nor):
            root,under,_,far=tree.find_nearest(p); far=(p-root).dot(under) if rules else 0; w=[0]*5
            for d in spray: c=color(root+d*blur,under); w[COAT.index(c) if c in COAT else 4]+=1/len(spray)
            soft_n=(n*.62+under*.38).normalized() if rules else n; s.v.append(tuple(p)); s.w.append(weight(root)); s.coat[len(s.v)-1]=w[:4]; s.lie[len(s.v)-1]=soft_n; s.hair[len(s.v)-1]=hairy
            # light: from above, deeper between the locks, brighter on their tips
            s.lit[len(s.v)-1]=.79+.22*soft_n.z+.10*((p.z-low)/(high-low)-.5)+(max(-.16,min(.13,(far-.008)*7)) if rules else 0)
        for q in faces: s.f.append([b+i for i in q]); s.uv.append([tone('skin',s.lit[b+i]) for i in q])
        s.last=bare
    def egg(s,c,r,color,bone,turn=None,light=.95,n=10,lat=6):
        c=Vector(c); r=Vector(r if hasattr(r,'__len__') else (r,r,r)); m=turn or Matrix.Identity(3); pts,lit=[],[]
        for i in range(lat+1):
            a=-math.pi/2+math.pi*i/lat
            for k in range(n): t=TAU*k/n; d=Vector((math.cos(a)*math.cos(t),math.cos(a)*math.sin(t),math.sin(a))); d=m@Vector((d.x*r.x,d.y*r.y,d.z*r.z)); pts.append(c+d); lit.append(light-.16+.16*max(-1,min(1,d.z/max(r))))
        s.put(pts,[(i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k) for i in range(lat) for k in range(n)],color,lambda p:{bone:1},lit)
    def tube(s,pts,color,bones,n=8,light=.95,flat=1.0):
        """a tube through (x,y,z,radius); bones: one name, or one for each point; flat below 1 makes a leaf of it"""
        P=[Vector(p[:3]) for p in pts]; ring,lit,who=[],[],[]
        for i,p in enumerate(P):
            d=(P[min(i+1,len(P)-1)]-P[max(i-1,0)]).normalized(); a=d.cross(Vector((0,1,0)) if abs(d.y)<.9 else Vector((1,0,0))).normalized(); b=a.cross(d)
            for k in range(n): t=TAU*k/n; ring.append(p+(a*math.cos(t)+b*math.sin(t)*flat)*pts[i][3]); lit.append(light); who.append(bones if isinstance(bones,str) else bones[i])
        b0=len(s.v); f=[(i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k) for i in range(len(P)-1) for k in range(n)]+[tuple(range(n)),tuple(range((len(P)-1)*n,len(P)*n))]
        s.put(ring,f,color,lambda p:{'root':1},lit); s.w[b0:]=[{w:1} for w in who]
    def tuft(s,at,to,wide,color,bone,light=.95): a,b=Vector(at),Vector(to); m=a.lerp(b,.45); s.tube([(*a,wide*.8),(*m,wide),(*b,wide*.08)],color,bone,6,light,.5)
    def eyes(s,x,y,z,r,wild=False,lean=0):
        """farm animals have dark beads, wild ones a warm ring around it: the eye tells who may bite"""
        for d in(-1,1):
            if wild: continue
            s.egg((d*x,y,z),(r*.86,r*.66,r*1.15),'eye','head',None,1); s.egg((d*x-r*.25,y-r*.56,z+r*.42),(r*.26,r*.2,r*.30),'white','head',None,1.2,6,4)
    def glare(s,x,y,z,r,slant=26,brow='trousers',side=24):
        """the eye of a hunter: a narrow slanted slit with a dark rim, a pinprick pupil and a heavy brow pressed down on it"""
        for d in(-1,1):
            m=Matrix.Rotation(math.radians(d*side),3,'Z')@Matrix.Rotation(math.radians(-d*slant),3,'Y'); at=lambda a,b,c:Vector((d*x,y,z))+m@Vector((d*a*r,b*r,c*r))
            s.egg(at(0,.10,0),(r*1.72,r*.62,r*.86),'eye','head',m,.9,12,6); s.egg(at(.02,-.20,-.06),(r*1.36,r*.56,r*.56),'straw','head',m,1.15,12,6); s.egg(at(-.18,-.66,-.02),(r*.30,r*.18,r*.46),'eye','head',m,.8,8,5); s.egg(at(-.36,-.80,.18),(r*.13,r*.1,r*.13),'white','head',m,1.2,6,4)
            s.tube([(*at(-1.9,-.30,.42),r*.42),(*at(-.5,-.62,.74),r*.62),(*at(1.0,-.36,.86),r*.58),(*at(2.2,.35,1.02),r*.16)],brow,'head',7,.84)
    def mouth(s,back,tip,wide,high,fang):
        """back and tip of the mouth as (y,z): dark inside, a tongue and four fangs; the lower half rides on the jaw"""
        (y0,z0),(y1,z1)=back,tip; mid=((y0+y1)/2,(z0+z1)/2); half=abs(y1-y0)/2; m=Matrix.Rotation(math.atan2(z0-z1,y0-y1),3,'X')
        s.egg((0,mid[0],mid[1]+high*.30),(wide*.86,half*.96,high*.45),'eye','head',m,.75,12,5); s.egg((0,mid[0],mid[1]-high*.30),(wide*.80,half*.92,high*.40),'eye','jaw',m,.8,12,5); s.egg((0,mid[0]-half*.10,mid[1]-high*.05),(wide*.50,half*.78,high*.34),'cheek','jaw',m,.95,10,5)
        for d in(-1,1):
            s.tube([(d*wide*.62,y1+half*.16,z1+high*.45,fang*.30),(d*wide*.66,y1+half*.13,z1-fang*.35,fang*.24),(d*wide*.62,y1+half*.20,z1-fang*.95,fang*.03)],'white','head',7,1.0)
            s.tube([(d*wide*.48,y1+half*.06,z1-high*.50,fang*.26),(d*wide*.52,y1+half*.03,z1+fang*.10,fang*.20),(d*wide*.50,y1+half*.08,z1+fang*.55,fang*.03)],'white','jaw',7,1.0)
            for k in range(3): s.egg((d*wide*(.70+.05*k),y1+half*(.55+.34*k),z1+(z0-z1)*(.28+.17*k)+high*.02),(fang*.15,fang*.20,fang*.24),'white','head',None,1.0,6,4)
    def fur(s,where,count,long,wide,lift=.25,flow=(0,1,-.45)):
        """asks for locks on the next skin, call it before melt; where(point, normal) says how long they are there, 0 for none; flow: the way they lie"""
        s.rules.append((where,count,long,wide,lift,flow))

def joints(spine,legs,tail,ears,jaw,hock=.045):
    """spine: hips, spine, chest, neck, head as (y,z); legs: (x, front y, back y, top, knee, ankle)"""
    J={'root':((0,0,0),None)}; last='root'
    for n,(y,z) in zip(('hips','spine','chest','neck','head'),spine): J[n]=((0,y,z),last); last=n
    J['jaw']=((0,*jaw),'head'); J['tail1']=((0,*tail[0]),'hips'); J['tail2']=((0,*tail[1]),'tail1')
    x,fy,by,top,knee,ankle=legs
    for s,d in(('L',1),('R',-1)):
        J['ear'+s]=((d*ears[0],ears[1],ears[2]),'head')
        # a front leg folds with its knee forward, a back leg with its hock behind: at rest they are bent a little that way
        J['armF'+s]=((d*x,fy,top),'chest'); J['shinF'+s]=((d*x,fy-.012,knee),'armF'+s); J['footF'+s]=((d*x,fy,ankle),'shinF'+s)
        J['armB'+s]=((d*x,by-hock*.45,top),'hips'); J['shinB'+s]=((d*x,by+hock,knee),'armB'+s); J['footB'+s]=((d*x,by+.01,ankle),'shinB'+s)
    return {k:(Vector(p),q) for k,(p,q) in J.items()}
LEGS=('FL','FR','BL','BR')

class Rig:
    def __init__(s,name,J,body,gait):
        s.J,s.g,s.miss,s.name=J,gait,0,name; ad=bpy.data.armatures.new('rig'); s.ob=bpy.data.objects.new(name,ad); bpy.context.scene.collection.objects.link(s.ob); bpy.context.view_layer.objects.active=s.ob; bpy.ops.object.mode_set(mode='EDIT')
        for k,(p,par) in J.items(): e=ad.edit_bones.new(k); e.head=p; e.tail=p+Vector((0,0,.06)); e.parent=ad.edit_bones[par] if par else None
        bpy.ops.object.mode_set(mode='OBJECT'); me=bpy.data.meshes.new(name+'_skin'); me.from_pydata(body.v,[],body.f); l=me.uv_layers.new(name='UVMap'); i=0
        for q in body.uv:
            for u in q: l.data[i].uv=u; i+=1
        rest,more=me.uv_layers.new(name='Rest'),me.uv_layers.new(name='More'); paint=me.color_attributes.new(name='Coat',type='FLOAT_COLOR',domain='CORNER')
        for c in me.loops: i=c.vertex_index; x,y,z=body.v[i]; rest.data[c.index].uv=(x,1-y); more.data[c.index].uv=(z,1-body.hair.get(i,0)); paint.data[c.index].color=body.coat.get(i,(0,0,0,0))
        me.color_attributes.active_color=paint
        import bmesh
        # small parts are closed shells, so outside is found shell by shell
        bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free(); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); me.set_sharp_from_angle(angle=math.radians(62))
        if body.lie: shown=[c.vector.copy() for c in me.corner_normals]; me.normals_split_custom_set([body.lie.get(l.vertex_index,q) for l,q in zip(me.loops,shown)])
        o=bpy.data.objects.new('skin',me); bpy.context.scene.collection.objects.link(o); groups={k:o.vertex_groups.new(name=k) for k in J}
        for i,w in enumerate(body.w):
            for k,q in w.items(): groups[k].add([i],q,'REPLACE')
        o.parent=s.ob; o.modifiers.new('a','ARMATURE').object=s.ob; s.tris=sum(len(f)-2 for f in body.f)
        s.B={k:ad.bones[k].matrix_local.to_3x3() for k in J}
    def clip(s,name,seconds,pose):
        a=bpy.data.actions.new(name); s.ob.animation_data_create(); s.ob.animation_data.action=a; n=round(seconds*FPS); worst=0
        for f in range(n+1):
            p=pose(f/n); rot,at=s.solve(p); worst=max(worst,p.get('_miss',0))
            for k,b in s.ob.pose.bones.items():
                b.rotation_mode='QUATERNION'; q=(s.B[k].inverted()@rot.get(k,Matrix.Identity(3))@s.B[k]).to_quaternion()
                if f and q.dot(b.rotation_quaternion)<0: q.negate()
                b.rotation_quaternion=q; b.keyframe_insert('rotation_quaternion',frame=f)
            h=s.ob.pose.bones['hips']; h.location=s.B['hips'].inverted()@at; h.keyframe_insert('location',frame=f)
        t=s.ob.animation_data.nla_tracks.new(); t.name=name; t.strips.new(name,0,a); s.ob.animation_data.action=None; return worst
    def solve(s,p):
        """p: turns {bone:(x,y,z) degrees}, at (shift of the hips), feet {leg:(y,z,pitch)} from their place at rest, loose {leg:0..1} (1 hangs from the body)"""
        J=s.J; rot={k:(Matrix.Rotation(math.radians(z),3,'Z')@Matrix.Rotation(math.radians(y),3,'Y')@Matrix.Rotation(math.radians(x),3,'X')) for k,(x,y,z) in p.get('turn',{}).items()}
        at=Vector(p.get('at',(0,0,0))); wr,wp={'root':Matrix.Identity(3)},{'root':Vector()}
        for k,(pos,par) in J.items():
            if par is None or k[:3] in('arm','shi','foo'): continue
            wp[k]=wp[par]+wr[par]@(pos-J[par][0])+(at if k=='hips' else Vector()); wr[k]=wr[par]@rot.get(k,Matrix.Identity(3))
        for g in LEGS:
            up,low,foot='arm'+g,'shin'+g,'foot'+g; par=J[up][1]; hip=wp[par]+wr[par]@(J[up][0]-J[par][0]); y,z,pitch,wide=(*p.get('feet',{}).get(g,(0,0,0)),0)[:4]; wide*=1 if g[1]=='L' else -1; free=p.get('loose',{}).get(g,0)
            goal=J[foot][0]+Vector((wide,y,z)); hang=wp[par]+wr[par]@(J[foot][0]+Vector((wide,y,z))-J[par][0]); goal=goal.lerp(hang,free)
            l1,l2=(J[low][0]-J[up][0]).length,(J[foot][0]-J[low][0]).length; d=goal-hip; far=d.length; reach=min(far,(l1+l2)*.9995); p['_miss']=max(p.get('_miss',0),far-reach); d.normalize()
            pole=wr[par]@Vector((0,-1 if g[0]=='F' else 1,0)); pole=(pole-d*pole.dot(d)).normalized(); c=max(-1,min(1,(l1*l1+reach*reach-l2*l2)/(2*l1*reach))); knee=hip+(d*c+pole*math.sqrt(1-c*c))*l1; end=hip+d*reach
            w1=(J[low][0]-J[up][0]).rotation_difference(knee-hip).to_matrix(); w2=(J[foot][0]-J[low][0]).rotation_difference(end-knee).to_matrix(); w3=Matrix.Identity(3).to_quaternion().slerp(wr[par].to_quaternion(),free).to_matrix()@Matrix.Rotation(math.radians(pitch),3,'X')
            rot[up]=wr[par].inverted()@w1; rot[low]=w1.inverted()@w2; rot[foot]=w2.inverted()@w3
        return rot,at

# --- how they move ---------------------------------------------------------------------------------------------------
def wave(t,at): return math.cos(TAU*(t-at))
def step(u,stance,stride,lift,droop=38):
    """one foot; u counts from the moment it leaves the ground. On the ground it slides back at one speed, so it never skates"""
    air=1-stance
    if u<air: k=u/air; return (stride*(.5-ease(k)),lift*math.sin(math.pi*k**.85),droop*math.sin(math.pi*k)*(1-.55*k))
    k=(u-air)/stance; return (stride*(k-.5),0,14*ease((k-.88)/.12))
def walk(g):
    # back right, front right, back left, front left: a quarter of the round apart
    off={'BR':.14,'FR':.39,'BL':.64,'FL':.89}; st,S,L,h=g['stance'],g['stride'],g['lift'],g['heavy']
    def pose(t):
        roll,yaw=-4*h*wave(t,.32),3*h*wave(t,.50); front=2*h*wave(t,.75); nod=4.5*wave(2*t,.30)
        return {'at':(.010*h*wave(t,.82),0,-.008+.007*wave(2*t,.05)),'feet':{k:step((t-o)%1,st,S,L) for k,o in off.items()},
            'turn':{'hips':(0,roll,yaw),'spine':(0,-roll*.55,-yaw*.5),'chest':(0,-roll*.55-2*h*wave(t,.57),front-yaw*.5),'neck':(3+nod,0,-front),'head':(-1-nod*.45,0,3*wave(t,.30)),
                'tail1':(2,0,15*wave(t,.42)),'tail2':(-3,0,13*wave(t,.57)),'earL':(6*wave(2*t,.45),0,0),'earR':(6*wave(2*t,.45),0,0)}}
    return pose
def run(g):
    # both back feet, then both front feet, then all four in the air
    off={'BR':.00,'BL':.09,'FR':.46,'FL':.55}; S,L,h=g['stride']*1.9,g['lift']*1.7,g['heavy']
    def pose(t):
        p=wave(t,.30)
        return {'at':(0,0,.012-.030*wave(2*t,.36)),'feet':{k:step((t-o)%1,.36,S,L,55) for k,o in off.items()},
            'turn':{'hips':(7*p,0,0),'spine':(-6*wave(t,.12),0,0),'chest':(-6*wave(t,.12),0,0),'neck':(6-5*p,0,0),'head':(-4+3*wave(t,.12),0,0),'tail1':(-24+10*wave(t,.45),0,4*wave(t,.2)),'tail2':(-6+12*wave(t,.60),0,0),'earL':(-16+8*p,0,0),'earR':(-16+8*p,0,0)}}
    return pose
def idle(g):
    def pose(t):
        b=wave(2*t,.25); look=20*(ease(t/.10)-ease((t-.30)/.10))-17*(ease((t-.55)/.10)-ease((t-.85)/.12)); flick=lambda a:math.sin(math.pi*max(0,min(1,(t-a)/.07)))
        return {'at':(.006*wave(t,.3),0,-.006-.004*b),'turn':{'hips':(0,1.0*wave(t,.3),0),'chest':(.6*b,0,0),'neck':(1.5*b,0,look*.35),'head':(-1*b,look*.10,look*.65),
            'tail1':(5,0,10*wave(t,.1)+20*flick(.42)),'tail2':(2,0,10*wave(t,.22)+22*flick(.46)),'earL':(0,0,24*flick(.22)+20*flick(.70)),'earR':(0,0,-24*flick(.46))}}
    return pose
def play(table):
    """poses at given moments, melted into each other"""
    names=sorted({k for _,q in table for k in q})
    def at(t):
        for (a,p),(b,q) in zip(table,table[1:]):
            if a<=t<=b: k=ease((t-a)/(b-a)); return {n:p.get(n,0)+(q.get(n,0)-p.get(n,0))*k for n in names}
    def pose(t):
        m=at(t); v=lambda n:m.get(n,0); hang=max(v('up'),v('limp'))
        return {'at':(v('x'),v('y'),v('z')),'turn':{'hips':(v('hips'),v('roll'),0),'spine':(v('spine'),0,0),'chest':(v('chest'),0,0),'neck':(v('neck'),0,v('look')),'head':(v('head'),0,v('look')),'jaw':(v('jaw'),0,0),'tail1':(v('tail'),0,0),'tail2':(v('tail')*.5,0,0),'earL':(v('ear'),0,0),'earR':(v('ear'),0,0)},
            'feet':{'FL':(v('fy'),v('fz'),v('fp'),v('fx')),'FR':(v('fy')+v('py'),v('fz')+v('pz'),v('fp')+v('pz')*300,v('fx')),'BL':(v('by'),v('bz'),0),'BR':(v('by'),v('bz'),0)},'loose':{'FL':hang,'FR':hang,'BL':v('limp'),'BR':v('limp')}}
    return pose
def eat(bow):
    low={**bow}; bite=lambda j,d:{**low,'jaw':j,'head':low['head']+d}
    return play([(0,{}),(.22,low),(.30,bite(16,-7)),(.36,bite(0,3)),(.44,bite(16,-7)),(.50,bite(0,3)),(.58,bite(16,-7)),(.64,bite(0,2)),(.76,low),(1,{})])

# --- the bodies ------------------------------------------------------------------------------------------------------
def legs(b,J,radii,foot,color_of_foot,tag=''):
    """radii: top, knee, ankle; foot: a hoof or a paw under each ankle"""
    for g in LEGS:
        a,k,e=(J[n+g][0] for n in('arm','shin','foot')); r=radii; b.rod([(*a,r[0]),(*k,r[1]),(*e,r[2])],['arm'+g,'shin'+g]); b.ball(e,r[2]*1.02,'foot'+g)
def hooves(b,J,r,color='boots'):
    for g in LEGS:
        e=J['foot'+g][0]
        for d in(-1,1): b.tube([(e.x+d*r*.42,e.y-.004,e.z*.86,r*.62),(e.x+d*r*.46,e.y-.012,e.z*.4,r*.70),(e.x+d*r*.46,e.y-.016,0,r*.72)],color,'foot'+g,8,.92)
def paws(b,J,r,color,claw=0,nail='white'):
    for g in LEGS:
        e=J['foot'+g][0]; b.egg((e.x,e.y-r*.45,r*.62),(r*1.05,r*1.45,r*.62),color,'foot'+g,None,.93)
        for d in(-1,0,1):
            b.egg((e.x+d*r*.62,e.y-r*1.55,r*.46),(r*.40,r*.46,r*.44),color,'foot'+g,None,.97,8,5)
            if claw: b.tube([(e.x+d*r*.62,e.y-r*1.9,r*.42,claw),(e.x+d*r*.62,e.y-r*2.25,r*.10,claw*.2)],nail,'foot'+g,6)
def patchy(p,a,b): return noise.noise(Vector((p.x*a+4.2,p.y*a+1.3,p.z*a)))>b
def cow():
    J=joints([(.28,.60),(.08,.58),(-.16,.58),(-.32,.64),(-.46,.73)],(.15,-.25,.27,.42,.225,.075),[(.47,.69),(.545,.55)],(.12,-.50,.82),(-.60,.68)); b=Body()
    for c,r,n in(((0,.30,.60),(.215,.19,.195),'hips'),((0,.12,.56),(.255,.33,.235),'spine'),((0,-.14,.57),(.235,.27,.225),'chest'),((0,-.30,.64),(.165,.19,.185),'chest')): b.ball(c,r,n)
    b.rod([(0,-.32,.64,.15),(0,-.47,.73,.135)],['neck']); b.ball((0,-.55,.77),.150,'head'); b.ball((0,-.62,.72),(.125,.13,.115),'head'); legs(b,J,(.105,.072,.062),0,0)
    b.melt(lambda p,n:'cloth' if(p.y<-.50 and p.z>.66 and abs(p.x)<.036+.12*max(0,.80-p.z)) or(p.y>-.42 and p.z>.30 and patchy(p,3.2,.10)) else 'skin')
    b.ball((0,-.725,.675),(.118,.088,.080),'head'); b.ball((0,-.69,.675),(.115,.09,.080),'head'); b.melt(lambda p,n:'white',.016,4,260)
    b.egg((0,-.70,.615),(.088,.075,.030),'white','jaw',None,.85); hooves(b,J,.066)
    for d in(-1,1):
        b.egg((d*.045,-.806,.692),(.016,.009,.012),'eye','head'); s='L' if d>0 else 'R'
        b.tube([(d*.10,-.52,.865,.034),(d*.155,-.525,.915,.026),(d*.150,-.535,.985,.007)],'straw','head',10); b.tube([(d*.11,-.50,.82,.030),(d*.20,-.505,.815,.052),(d*.265,-.51,.770,.018)],'skin','ear'+s,10,.92,.5); b.tube([(d*.15,-.527,.815,.016),(d*.205,-.533,.808,.032),(d*.245,-.532,.78,.008)],'cheek','ear'+s,8,.95,.3)
    b.eyes(.118,-.665,.785,.023)
    for k in range(7): a=k*2.4; b.tuft((.03*math.cos(a),-.53+.02*math.sin(a),.90),(.075*math.cos(a),-.62+.03*math.sin(a),.885),.022,'cloth','head')
    b.tube([(0,.465,.68,.030),(0,.535,.60,.020),(0,.55,.47,.016)],'skin',['tail1','tail2','tail2'],8,.85); b.egg((0,.552,.42),(.036,.036,.066),'trousers','tail2')
    b.egg((0,.20,.345),(.085,.095,.060),'cheek','spine',None,.85)
    for k in range(16): a=TAU*k/16; q=TAU*(k+1)/16; b.tube([(.168*math.cos(a),-.375-.045*math.sin(a),.625+.165*math.sin(a),.017),(.168*math.cos(q),-.375-.045*math.sin(q),.625+.165*math.sin(q),.017)],'accent','neck',6,.95)
    b.tube([(0,-.36,.455,.016),(0,-.365,.43,.036),(0,-.37,.385,.046),(0,-.37,.378,.040)],'straw','neck',10,1.0)
    return J,b,dict(stance=.64,stride=.165,lift=.052,seconds=1.2,heavy=1.0),eat(dict(chest=9,neck=52,head=26,z=-.035,hips=4,ear=8)),play([(0,{}),(.25,dict(neck=14,head=8,z=-.02,y=.04)),(.45,dict(neck=26,head=16,z=-.02,y=-.07)),(.6,dict(neck=-4,head=-14,y=-.05)),(1,{})]),.20
def pig():
    J=joints([(.22,.37),(.06,.37),(-.12,.37),(-.24,.39),(-.31,.41)],(.115,-.16,.20,.27,.15,.05),[(.37,.42),(.42,.46)],(.10,-.34,.54),(-.40,.35)); b=Body()
    for c,r,n in(((0,.21,.37),(.195,.18,.185),'hips'),((0,.05,.355),(.225,.28,.205),'spine'),((0,-.14,.365),(.205,.19,.190),'chest'),((0,-.33,.415),(.165,.150,.155),'head'),((0,-.25,.39),(.17,.12,.16),'neck'),((0,-.42,.385),(.10,.10,.085),'head')): b.ball(c,r,n)
    for d in(-1,1): b.ball((d*.085,-.38,.365),(.075,.075,.070),'head')
    legs(b,J,(.082,.056,.046),0,0); b.melt(lambda p,n:'trousers' if p.y>-.22 and p.z>.22 and patchy(p,4.2,.30) else 'cloth' if n.z<-.55 else 'skin',.018,6,2300)
    b.tube([(0,-.47,.385,.066),(0,-.535,.385,.070),(0,-.545,.385,.064)],'cheek','head',14,1.0,.86); hooves(b,J,.048,'leather'); b.egg((0,-.455,.318),(.062,.060,.022),'cloth','jaw',None,.85)
    for d in(-1,1):
        s='L' if d>0 else 'R'; b.egg((d*.024,-.549,.388),(.012,.008,.017),'eye','head',None,.8); b.tube([(d*.075,-.31,.545,.050),(d*.125,-.35,.575,.056),(d*.150,-.42,.525,.012)],'skin','ear'+s,8,.96,.38); b.tube([(d*.085,-.335,.545,.026),(d*.127,-.372,.563,.032),(d*.144,-.415,.530,.006)],'cheek','ear'+s,8,.9,.3); b.egg((d*.128,-.425,.375),(.022,.014,.017),'cheek','head',None,1.0)
    b.eyes(.082,-.468,.448,.019); q=[(.028*math.cos(k*1.05),.375+.012*k,.425+.028*math.sin(k*1.05)+.004*k,.013-.0011*k) for k in range(9)]; b.tube(q,'skin',['tail1']*4+['tail2']*5,7,.95)
    return J,b,dict(stance=.62,stride=.115,lift=.034,seconds=.87,heavy=1.15),eat(dict(chest=8,neck=22,head=24,z=-.02,ear=10)),play([(0,{}),(.3,dict(neck=8,head=6,y=.03)),(.5,dict(neck=14,head=4,y=-.06)),(.65,dict(neck=-10,head=-12,y=-.04)),(1,{})]),.17
def wolf():
    # after photographs of grey wolves: the head hangs level with the shoulders and looks wide because of its cheeks; dark brow, pale muzzle, a dark saddle over tan flanks, a tail that hangs to the hock
    J=joints([(.24,.53),(.05,.54),(-.16,.555),(-.28,.60),(-.38,.655)],(.095,-.19,.26,.42,.235,.060),[(.36,.555),(.44,.43)],(.082,-.385,.775),(-.46,.612),.090); b=Body()
    for c,r,n in(((0,.23,.525),(.125,.155,.140),'hips'),((0,.05,.525),(.118,.20,.130),'spine'),((0,-.15,.53),(.155,.185,.185),'chest'),((0,-.13,.65),(.085,.150,.080),'chest'),((0,-.42,.685),(.128,.115,.105),'head'),((0,-.53,.642),(.064,.085,.052),'head'),((0,-.60,.636),(.049,.055,.041),'head')): b.ball(c,r,n)
    b.rod([(0,-.22,.595,.150),(0,-.37,.665,.122)],['neck']); b.rod([(0,.35,.555,.042),(0,.425,.47,.064),(0,.465,.36,.070),(0,.485,.25,.028)],['tail1','tail2','tail2'])
    for d in(-1,1): b.ball((d*.088,-.41,.645),(.062,.07,.065),'head'); b.ball((d*.044,-.485,.722),(.040,.040,.024),'head')
    for g in('BL','BR'): p=J['arm'+g][0]; b.ball(p+Vector((0,.0,-.02)),(.066,.100,.105),'arm'+g)
    legs(b,J,(.066,.038,.033),0,0); rough=lambda p:.05*noise.noise(p*9)
    def coat(p,n):
        if p.y<-.33 and p.z>.56:
            if any((p-Vector((d*.047,-.510,.738))).length<.021 for d in(-1,1)): return 'cloth'
            if p.y<-.50: return 'hair' if abs(p.x)<.026 and p.z>.668 else 'cloth' if p.z<.700 else 'trousers'
            return 'cloth' if p.z<.655+rough(p) else 'trousers' if p.z>.700+rough(p) else 'skin'
        if p.y>.40: return 'trousers' if p.z<.31+rough(p) or p.y<.42 and p.z>.52 else 'skin'
        if p.z<.27+rough(p): return 'cloth'
        if(p.y<-.22 and p.z<.60 and n.y<-.3) or(n.z<-.45 and p.z>.36): return 'cloth'
        return 'trousers' if n.z>.35+4*rough(p) and p.z>.55 else 'hair' if p.z<.53+rough(p) else 'skin'
    b.melt(coat,.015,4,2500,.020); mix=lambda *c:(lambda p:R.choice(c)); out=lambda k,z:(lambda p:(math.copysign(k,p.x),.75,z))
    b.fur(lambda p,n:1.0 if -.35<p.y<-.17 and p.z>.40 and n.y>-.5 else 0,130,.125,.022,.38,(0,.8,-.55),lambda p:R.choice(['trousers','trousers','skin','cloth']) if p.z>.60 else R.choice(['skin','hair','cloth']))
    b.fur(lambda p,n:1.0 if -.37<p.y<-.20 and p.z<.62 and n.y<-.15 else 0,50,.105,.021,.30,(0,.25,-1),mix('cloth','cloth','skin'))
    b.fur(lambda p,n:1.0 if -.47<p.y<-.34 and abs(p.x)>.075 and p.z<.76 else 0,64,.095,.020,.34,out(.75,-.45),lambda p:'cloth' if p.z<.665 else R.choice(['skin','trousers']))
    b.fur(lambda p,n:.9 if -.42<p.y<-.32 and p.z>.72 else 0,20,.070,.019,.35,(0,1,-.2),mix('trousers','skin'))
    b.fur(lambda p,n:.85 if -.17<=p.y<.37 and n.z>.10 and p.z>.52 else 0,84,.095,.020,.26,(0,1,-.32),mix('trousers','trousers','skin'))
    b.fur(lambda p,n:.8 if -.17<=p.y<.33 and n.z<.25 and p.z>.38 else 0,76,.090,.020,.20,(0,.75,-.65),mix('hair','hair','skin','cloth'))
    b.fur(lambda p,n:1.0 if p.y>.375 and p.z>.24 else 0,84,.115,.021,.26,(0,.35,-1),lambda p:'trousers' if p.z<.36 else R.choice(['skin','hair','trousers']))
    b.fur(lambda p,n:.8 if n.y>.25 and .20<p.z<.44 and abs(p.x)>.05 and p.y<.38 else 0,40,.070,.016,.30,(0,.6,-.8),mix('hair','cloth'))
    paws(b,J,.041,'cloth',.0075,'boots'); b.rod([(0,-.475,.592,.035),(0,-.600,.590,.027)],['jaw']); b.melt(lambda p,n:'cloth',.010,3,200); b.mouth((-.46,.614),(-.632,.608),.047,.022,.042); b.egg((0,-.656,.655),(.026,.020,.020),'eye','head',None,1.0,12,6)
    for d in(-1,1):
        s='L' if d>0 else 'R'; b.tube([(d*.080,-.375,.765,.052),(d*.098,-.372,.820,.044),(d*.106,-.368,.862,.026),(d*.108,-.365,.885,.005)],'trousers','ear'+s,9,.93,.50); b.tube([(d*.082,-.400,.780,.028),(d*.098,-.396,.822,.024),(d*.104,-.386,.858,.004)],'cloth','ear'+s,7,.88,.3)
        for k in range(3): b.tuft((d*(.062+.016*k),-.398,.770),(d*(.080+.014*k),-.404,.815-.008*k),.010,'cloth','ear'+s)
    b.glare(.058,-.507,.700,.0150,26,'trousers',26)
    bite=play([(0,{}),(.36,dict(y=.075,z=-.055,hips=-5,chest=4,neck=6,head=-14,jaw=10,ear=-32,tail=-14)),(.50,dict(y=-.17,z=-.01,hips=4,chest=0,neck=4,head=-22,jaw=36,ear=-32,tail=-24)),(.57,dict(y=-.18,z=-.015,hips=5,chest=2,neck=10,head=-4,jaw=0,ear=-30)),(.72,dict(y=-.10,z=-.015,neck=6,ear=-10)),(1,{})])
    return J,b,dict(stance=.68,stride=.19,lift=.062,seconds=1.13,heavy=.75),eat(dict(chest=10,neck=44,head=22,z=-.05,hips=4)),bite,.13
def boar():
    J=joints([(.25,.40),(.07,.43),(-.13,.45),(-.27,.42),(-.33,.41)],(.110,-.17,.24,.29,.16,.05),[(.41,.46),(.47,.38)],(.105,-.33,.52),(-.46,.335)); b=Body()
    for c,r,n in(((0,.24,.40),(.155,.185,.165),'hips'),((0,.06,.42),(.180,.24,.185),'spine'),((0,-.13,.44),(.200,.21,.215),'chest'),((0,-.10,.555),(.115,.19,.125),'chest'),((0,-.27,.43),(.17,.13,.175),'neck'),((0,-.37,.42),(.148,.135,.145),'head')): b.ball(c,r,n)
    b.rod([(0,-.42,.385,.105),(0,-.56,.335,.066)],['head'])
    for d in(-1,1): b.ball((d*.090,-.40,.365),(.070,.075,.070),'head')
    legs(b,J,(.080,.050,.040),0,0)
    b.melt(lambda p,n:'trousers' if p.z<.16 or(n.z>.50+.3*noise.noise(p*8) and p.y<.20 and p.y>-.36 and p.z>.52) else 'cloth' if(p.y<-.38 and p.z<.36) or n.z<-.5 else 'skin',.017,5,2500)
    b.fur(lambda p,n:.75 if -.36<p.y<.38 and p.z>.32 else 0,130,.085,.014,.16,(0,1,-.45))
    b.tube([(0,-.565,.332,.056),(0,-.615,.325,.060),(0,-.624,.324,.053)],'cheek','head',14,.95,.86); hooves(b,J,.043); b.egg((0,-.50,.285),(.052,.075,.022),'cloth','jaw',None,.82)
    for d in(-1,1):
        s='L' if d>0 else 'R'; b.egg((d*.021,-.627,.328),(.011,.008,.015),'eye','head',None,.8); b.tube([(d*.066,-.52,.305,.020),(d*.108,-.555,.315,.019),(d*.122,-.572,.360,.014),(d*.112,-.565,.408,.003)],'white','head',8,1.0)
        b.tube([(d*.090,-.32,.525,.045),(d*.145,-.325,.590,.046),(d*.175,-.345,.640,.006)],'skin','ear'+s,8,.92,.42); b.tube([(d*.100,-.342,.530,.022),(d*.144,-.345,.583,.026),(d*.166,-.355,.618,.004)],'cloth','ear'+s,6,.9,.3)
    for k in range(17):
        q=k/16; y=-.36+.56*q; z=.555+.125*math.sin(math.pi*min(1,q*1.35+.12))-.10*max(0,q-.6); bone='head' if k<2 else 'neck' if k<4 else 'chest' if k<10 else 'spine'
        for d in(-1,0,1): b.tuft((d*.030,y,z-.030-.014*abs(d)),(d*.066+R.uniform(-.012,.012),y+.075,z+.065-.03*abs(d)-.04*q),.026,'trousers' if d or k%3 else 'hair',bone)
    b.tuft((.05,.02,.60),(.10,-.02,.70),.030,'felt','spine',1.0); b.tuft((.05,.02,.60),(.13,.07,.665),.030,'felt','spine',.9); b.egg((.062,.018,.615),(.018,.018,.020),'accent','spine')
    b.tube([(0,.405,.47,.018),(0,.455,.43,.013),(0,.475,.36,.010)],'skin',['tail1','tail2','tail2'],7,.85); b.egg((0,.478,.335),(.020,.020,.038),'trousers','tail2'); b.glare(.090,-.478,.468,.0150,30,'trousers',34)
    ram=play([(0,{}),(.14,dict(py=-.03,pz=.05,neck=8,head=4,y=.03)),(.26,dict(py=.07,neck=12,head=6,y=.05,z=-.02,ear=-20)),(.42,dict(neck=18,head=8,y=.06,z=-.03,chest=3,ear=-30)),(.54,dict(neck=10,head=4,y=-.13,z=-.02,ear=-30)),(.64,dict(neck=-16,head=-20,y=-.13,z=0,chest=-3,ear=-10)),(1,{})])
    return J,b,dict(stance=.62,stride=.135,lift=.042,seconds=.90,heavy=1.1),eat(dict(chest=7,neck=20,head=18,z=-.02)),ram,.17
def bear():
    # after photographs of brown bears: a hump of muscle over the shoulders, higher than the hips; a neck as thick as the head; small ears far apart, small eyes close to a long muzzle
    J=joints([(.31,.60),(.09,.65),(-.18,.69),(-.36,.73),(-.50,.755)],(.185,-.22,.31,.46,.25,.085),[(.55,.62),(.60,.60)],(.140,-.47,.90),(-.575,.700)); b=Body()
    for c,r,n in(((0,.31,.575),(.265,.25,.255),'hips'),((0,.08,.625),(.285,.31,.275),'spine'),((0,-.17,.66),(.295,.25,.285),'chest'),((0,-.13,.865),(.165,.225,.165),'chest'),((0,-.33,.735),(.235,.20,.235),'neck'),((0,-.50,.775),(.190,.165,.170),'head'),((0,.545,.62),(.06,.06,.06),'tail1')): b.ball(c,r,n)
    b.rod([(0,-.58,.765,.112),(0,-.68,.735,.082),(0,-.785,.722,.064)],['head','head'])
    for d in(-1,1): b.ball((d*.120,-.49,.735),(.095,.12,.105),'head'); b.ball((d*.060,-.63,.825),(.050,.055,.034),'head')
    legs(b,J,(.150,.115,.100),0,0); mossy=lambda p,n:n.z>.50+.42*noise.noise(p*5.5) and p.y>-.26 and p.z>.72
    b.melt(lambda p,n:'felt' if mossy(p,n) else 'cloth' if p.y<-.655 and p.z<.795 else 'trousers' if p.z<.30+.06*noise.noise(p*8) else 'hair' if p.y<-.30+.05*noise.noise(p*7) and p.z>.60 else 'skin',.022,5,3000,.036)
    skin=b.last[0]; top=lambda x,y:max([p.z for p in skin if abs(p.x-x)<.05 and abs(p.y-y)<.05] or [.8]); part=lambda y:'chest' if y<-.04 else 'spine' if y<.20 else 'hips'
    # the coat: long and dense round the neck, cheeks, shoulders and belly, pale tips here and there
    b.fur(lambda p,n:1.0 if -.44<p.y<-.24 and p.z>.45 and not mossy(p,n) else 0,120,.125,.024,.24,(0,.8,-.65),lambda p:'hair' if R.random()<.55 else 'skin')
    b.fur(lambda p,n:.8 if p.y<-.42 and p.y>-.58 and abs(p.x)>.10 and p.z<.84 else 0,44,.085,.020,.22,(0,1,-.55),lambda p:'hair')
    b.fur(lambda p,n:.85 if -.24<=p.y<.50 and p.z>.34 and not mossy(p,n) else 0,190,.120,.023,.17,(0,.7,-.75),lambda p:'hair' if R.random()<.16 else 'skin')
    b.fur(lambda p,n:.7 if .20<p.z<=.36 and abs(p.x)>.12 else 0,46,.085,.020,.16,(0,.55,-.85),lambda p:'trousers')
    paws(b,J,.100,'trousers',.015); b.ball((0,-.60,.662),(.075,.07,.042),'jaw'); b.rod([(0,-.62,.657,.048),(0,-.775,.652,.036)],['jaw']); b.melt(lambda p,n:'cloth',.014,3,320); b.mouth((-.57,.700),(-.800,.690),.062,.030,.060); b.egg((0,-.848,.748),(.042,.028,.030),'eye','head',None,1.0,12,6)
    for d in(-1,1): s='L' if d>0 else 'R'; m=Matrix.Rotation(math.radians(d*22),3,'Y'); b.egg((d*.150,-.445,.905),(.054,.034,.058),'hair','ear'+s,m,.95,12,6); b.egg((d*.152,-.470,.902),(.032,.018,.036),'trousers','ear'+s,m,.9,10,5)
    # what the forest left on its back while it slept
    for k in range(40): x,y=R.uniform(-.17,.17),R.uniform(-.22,.40); z=top(x,y); a=R.uniform(0,TAU); b.tuft((x,y,z-.035),(x+.045*math.cos(a)+x*.2,y+.045*math.sin(a),z+R.uniform(.02,.055)),R.uniform(.022,.034),'felt',part(y),R.uniform(.82,1.08))
    for x,y,h,r in((.08,-.02,.095,.056),(.135,.04,.060,.038),(.035,.07,.055,.032),(-.12,.22,.080,.048),(-.065,.27,.052,.030)):
        z=top(x,y)-.012; w=part(y); b.tube([(x,y,z-.03,r*.42),(x,y,z+h*.8,r*.30)],'white',w,8,.95); b.tube([(x,y,z+h*.70,r*1.02),(x,y,z+h*.80,r),(x,y,z+h*1.02,r*.72),(x,y,z+h*1.14,r*.15)],'accent',w,12,1.0)
        for k in range(4): a=k*1.9+x*9; b.egg((x+r*.60*math.cos(a),y+r*.60*math.sin(a),z+h*1.03),(r*.17,r*.17,r*.10),'white',w,None,1.1,6,4)
    for x,y in((-.06,-.08),(-.13,.06),(.05,.19),(.13,.29)):
        z=top(x,y)+.035; w=part(y); b.egg((x,y,z+.005),(.009,.009,.008),'straw',w,None,1.1,6,4)
        for k in range(5): a=TAU*k/5; b.egg((x+.018*math.cos(a),y+.018*math.sin(a),z),(.013,.013,.007),'white',w,None,1.15,6,4)
    b.glare(.080,-.655,.812,.0160,22,'trousers',24)
    # rises, spreads its paws, roars, then comes down on both front feet
    rear=dict(hips=-58,y=.13,z=.030,chest=-8,neck=24,head=34,up=1,fy=-.05,fz=.10,fx=.05,fp=-30); roar={**rear,'head':24,'neck':22,'jaw':36,'fz':.20,'fy':-.10,'fx':.11}
    slam=play([(0,{}),(.24,rear),(.34,roar),(.56,{**roar,'head':17,'fx':.13}),(.68,dict(y=-.05,z=-.05,neck=10,head=0,jaw=26,chest=4)),(.80,dict(y=-.03,z=-.03,neck=6,jaw=6)),(1,{})])
    return J,b,dict(stance=.68,stride=.20,lift=.062,seconds=1.35,heavy=1.35),eat(dict(chest=10,neck=44,head=24,z=-.05,hips=4)),slam,.27
ALL=dict(cow=cow,pig=pig,wolf=wolf,boar=boar,bear=bear)
if __name__=='__main__':
    os.makedirs('assets/models/beasts',exist_ok=True)
    for name in [a for a in sys.argv[1:] if a in ALL] or ALL:
        bpy.ops.wm.read_factory_settings(use_empty=True); bpy.context.scene.render.fps=FPS; J,body,g,food,strike,half=ALL[name](); rig=Rig(name,J,body,g); miss={}
        miss['idle']=rig.clip('idle',4.0,idle(g)); miss['walk']=rig.clip('walk',g['seconds'],walk(g)); miss['run']=rig.clip('run',g['seconds']*.42,run(g)); miss['eat']=rig.clip('eat',3.6,food); miss['strike']=rig.clip('strike',2.2 if name=='bear' else 1.2,strike)
        if name=='wolf': up=dict(neck=-34,head=-40,jaw=22,ear=-34,chest=-5,hips=-2,tail=6); miss['howl']=rig.clip('howl',4.0,play([(0,{}),(.16,dict(neck=10,head=6,z=-.015)),(.36,up),(.50,{**up,'jaw':27,'neck':-37}),(.62,{**up,'jaw':20}),(.74,{**up,'jaw':26,'neck':-36}),(.84,up),(1,{})]))
        # tips over onto its side: the hips come down to half its width
        low=half*1.02-J['hips'][0].z; miss['fall']=rig.clip('fall',1.5,play([(0,{}),(.18,dict(roll=-6,z=-.02,neck=-8)),(.52,dict(roll=78,z=low*.86,x=.10,limp=1,neck=6,by=-.03)),(.62,dict(roll=93,z=low,x=.12,limp=1,neck=10,fy=.03)),(.72,dict(roll=86,z=low,x=.12,limp=1,neck=4)),(.82,dict(roll=90,z=low,x=.12,limp=1,neck=8)),(1,dict(roll=90,z=low,x=.12,limp=1,neck=8))]))
        for b in rig.ob.pose.bones: b.rotation_quaternion=(1,0,0,0); b.location=(0,0,0)
        bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/beasts/%s.glb'%name),export_materials='NONE',export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_animation_mode='NLA_TRACKS',export_force_sampling=True,export_optimize_animation_size=True)
        print('BEAST',name,rig.tris,'triangles, walks',round(g['stride']/g['stance']/g['seconds'],3),'and runs',round(g['stride']*1.9/.36/(g['seconds']*.42),3),'units a second; feet miss by',{k:round(v,3) for k,v in miss.items()})
