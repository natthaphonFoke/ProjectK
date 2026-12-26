"""Builds a rigged, animated villager from a character turnaround sheet and exports a GLB.
usage (repo root): python tools/blender/person.py
Body parts are lofted from the painted silhouettes; the front, back and side paintings are projected on them."""
import bpy, math, cv2, numpy as np, os, tempfile
from mathutils import Vector, Matrix
NAME='farmer'; IMG=cv2.imread('assets/incoming/G011-farmer.jpg'); IH,IW=IMG.shape[:2]
CF,GROUND,S=290,1037,0.95/890           # front view centre, ground row, units per pixel (0.95 tall)
SIDE=712                                 # body axis in the second view; fourth view = 2300-x, back view = 1444-x
# figure mask: everything the plain background cannot reach from the border
bg=np.median(IMG[:60].reshape(-1,3),0); near=(np.abs(IMG.astype(int)-bg).max(2)<16).astype(np.uint8)
ff=np.pad(near,1)[1:-1,1:-1].copy(); m=np.zeros((IH+2,IW+2),np.uint8); cv2.floodFill(ff,m,(5,5),2); MASK=(ff!=2)
MASK=cv2.morphologyEx(MASK.astype(np.uint8),cv2.MORPH_OPEN,np.ones((3,3)))>0
# spread figure colours over the background so no grey shows at the edges
core=cv2.erode(MASK.astype(np.uint8),np.ones((5,5)))>0
_,lab=cv2.distanceTransformWithLabels((~core).astype(np.uint8),cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
pal=np.zeros((lab.max()+1,3),np.uint8); pal[lab[core]]=IMG[core]; TEX=pal[lab]
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.fps=24
V,F,UV,W=[],[],[],[]
def world(x,y,row): return ((x-CF)*S,-(y-SIDE)*S,(GROUND-row)*S)   # y = pixel in the second view, larger = further forward
def interp(tab,row,k): return float(np.interp(row,[t[0] for t in tab],[t[k] for t in tab]))
def loft(rows,xs,ys,weight,side,n=20,power=2.0,uvshift=0,caps=(.55,.55),flank=0):
    """xs(row), ys(row) -> extents in pixels; side: which painting covers the flanks ('R','L' or None), below row flank"""
    base=len(V); R=[]
    for i,row in enumerate(rows):
        x0,x1=xs(row); y0,y1=ys(row); k=caps[0] if i==0 else caps[1] if i==len(rows)-1 else 1
        cx,cy,a,b=(x0+x1)/2,(y0+y1)/2,(x1-x0)/2*k,(y1-y0)/2*k; R.append((cx,cy,a,b,row))
        for j in range(n):
            t=2*math.pi*j/n; c,s=math.cos(t),math.sin(t); e=2/power
            V.append(world(cx+a*abs(c)**e*(1 if c>=0 else -1),cy+b*abs(s)**e*(1 if s>=0 else -1),row)); W.append(weight(row,cx+a*c))
    def uv(i,j,view):
        cx,cy,a,b,row=R[i]; p=V[base+i*n+j%n]; x=p[0]/S+CF; y=-p[1]/S+SIDE; q=.9
        if view=='F': return(cx+(x-cx)*q,row)
        if view=='B': return(1444-(cx+(x-cx)*q),row)
        y=cy+(y-cy)*q-uvshift; return(y,row) if view=='R' else (2300-y,row)
    for i in range(len(rows)-1):
        for j in range(n):
            t=2*math.pi*(j+.5)/n; c,s=math.cos(t),math.sin(t)
            v='F' if s>0 else 'B'
            if side and rows[i]>=flank and abs(c)>.72 and (side=='both' or (c<0)==(side=='R')): v='R' if c<0 else 'L'
            F.append((base+i*n+j,base+i*n+(j+1)%n,base+(i+1)*n+(j+1)%n,base+(i+1)*n+j)); UV.append([uv(i,j,v),uv(i,j+1,v),uv(i+1,j+1,v),uv(i+1,j,v)])
    for i in(0,len(rows)-1):
        F.append(tuple(base+i*n+j for j in range(n))); UV.append([uv(i,j,'F') for j in range(n)])
def span(row,lo,hi):
    r=np.where(MASK[int(min(max(row,0),IH-1)),lo:hi])[0]; return (lo+r.min(),lo+r.max()) if len(r) else ((lo+hi)/2-2,(lo+hi)/2+2)
def smooth(rows,f,k=2):
    a=np.array([f(r) for r in rows],float); b=np.array([a[max(0,i-k):i+k+1].mean(0) for i in range(len(a))]); return lambda r:tuple(np.interp(r,rows,b[:,j]) for j in(0,1))
def mix(v,a,b): return min(1,max(0,(v-a)/(b-a)))
rng=lambda a,b,s:list(range(a,b,s))+[b]
# legs and boots
LEG=[(600,648,768),(700,650,768),(760,646,762),(820,637,745),(862,632,736),(880,630,720),(905,638,716),(950,641,713),(985,640,732),(1008,640,764),(1025,640,775),(1036,640,775)]
for side,lo,hi in(('R',140,291),('L',291,440)):
    rows=rng(600,1036,12); top=(190,287) if side=='R' else (293,390)
    f=lambda r:top if r<668 else span(r,lo,hi); xs=smooth(rows,f,1)
    def wl(row,x,side=side):
        k=mix(row,775,825); return {'thigh'+side:1-k,'shin'+side:k}
    loft(rows,xs,lambda r:(interp(LEG,r,1)+14,interp(LEG,r,2)+14),wl,side,20,2.3,14,(.6,.97),705)   # above row 705 a hand is painted over the leg
# torso with shirt hem
TOR=[(283,668,742),(300,652,758),(330,634,768),(360,628,777),(420,628,786),(480,638,789),(530,642,784),(575,632,788),(632,622,791)]
rows=rng(283,632,10)
def tx(r):
    a,b=span(r,60,520); lo=np.interp(r,[283,300,318,560,632],[238,212,194,200,184]); hi=np.interp(r,[283,300,318,560,632],[346,368,387,384,397]); return(max(a,lo),min(b,hi))
def wt(row,x):
    k=mix(row,545,632)*.55; h=mix(row,480,560); s=1 if x<CF else 0; c=mix(abs(x-CF),0,50)*.5+.5
    return {'spine':(1-h),'hips':h*(1-k),'thighR':h*k*(c if s else 1-c),'thighL':h*k*(1-c if s else c)}
loft(rows,smooth(rows,tx,1),lambda r:(interp(TOR,r,1),interp(TOR,r,2)),wt,None,28,2.4,0,(.8,.9))
# arms: rolled sleeve, forearm, hand
ARM=[(300,630,698),(350,620,695),(420,616,692),(480,614,694),(512,622,695),(530,638,690),(580,664,712),(620,676,738),(655,682,736),(668,690,730)]
for side in 'RL':
    rows=rng(306,666,9)
    def ax(r,side=side):
        a,b=span(r,40,540); inner=np.interp(r,[306,330,400,470,500],[232,222,206,192,175])
        if r<505: e=(a,max(inner,a+30))
        else: e=span(r,40,int(np.interp(r,[505,535,560,600],[178,160,146,130])))
        if side=='L':
            inner=580-inner; e=(min(inner,b-30),b) if r<505 else span(r,420,540)
        return e
    def wa(row,x,side=side):
        k=mix(row,478,520); s=1-mix(row,306,350); return {'spine':s*.4*(1-k),'arm'+side:(1-s*.4)*(1-k),'fore'+side:k}
    loft(rows,smooth(rows,ax,1),lambda r:(interp(ARM,r,1),interp(ARM,r,2)),wa,side,16,2.1,0,(.7,.5))
# neck and head
rows=rng(262,312,10); loft(rows,lambda r:(257,322),lambda r:(676,744),lambda r,x:{'head':1-mix(r,275,300),'spine':mix(r,275,300)},'both',16,2,0,(1,1))
rows=rng(146,290,8)
hx=smooth(rows,lambda r:span(r,215,365) if r<272 else (290-np.interp(r,[272,290],[38,20]),290+np.interp(r,[272,290],[38,20])),1)
def hy(r):
    a,b=span(r,640,800); a=max(a,np.interp(r,[146,262,275,290],[640,662,690,712])); return(a,min(b,np.interp(r,[146,200,290],[790,768,764])))
loft(rows,hx,smooth(rows,hy,1),lambda r,x:{'head':1},'both',28,2.15,0,(.45,.6))
loft(rng(218,248,6),lambda r:(290-np.interp(r,[218,240,248],[4,10,7]),290+np.interp(r,[218,240,248],[4,10,7])),lambda r:(750,np.interp(r,[218,240,248],[767,778,770])),lambda r,x:{'head':1},None,8,2,0,(.5,.6))
# ears, pouch
for s in(-1,1): loft(rng(212,246,6),lambda r,s=s:(290+s*47-6,290+s*47+6),lambda r:(702,720),lambda r,x:{'head':1},'both',8,2,0,(.5,.5))
loft(rng(553,644,9),lambda r:(166,226),lambda r:(664,742),lambda r,x:{'hips':1},'R',14,3.2,0,(.85,.8))
# the rake, modelled around its lower grip: pole along +Z, teeth pointing to -Y
def box(c,s,uv):
    b=len(V)
    for x in(-1,1):
        for y in(-1,1):
            for z in(-1,1): V.append((c[0]+x*s[0]/2,c[1]+y*s[1]/2,c[2]+z*s[2]/2)); W.append({'tool':1})
    for f in((0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)): F.append(tuple(b+i for i in f)); UV.append([(uv[0],uv[3]),(uv[2],uv[3]),(uv[2],uv[1]),(uv[0],uv[1])])
pole=(1828,320,1838,1000); iron=(1770,222,1820,232); L=.86
box((0,0,L/2),(.018,.018,L),pole); box((0,0,.045),(.026,.026,.09),(1829,250,1841,300)); box((0,0,0),(.2,.022,.022),iron)
for i in range(8): box((-.0875+i*.025,-.03,-.008),(.007,.055,.009),iron)

def mesh():
    me=bpy.data.meshes.new(NAME); me.from_pydata(V,[],F); l=me.uv_layers.new(name='UVMap'); i=0
    for u in UV:
        for x,y in u: l.data[i].uv=(x/IW,1-y/IH); i+=1
    import bmesh
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(me); bm.free()
    me.polygons.foreach_set('use_smooth',[len(p.vertices)==4 and max(p.vertices)<TOOL for p in me.polygons]); return me
TOOL=len(V)-8*(3+8); me=mesh(); ob=bpy.data.objects.new(NAME,me); sc.collection.objects.link(ob)
p=os.path.join(tempfile.mkdtemp(),NAME+'.png'); cv2.imwrite(p,TEX)
mt=bpy.data.materials.new(NAME); mt.use_nodes=True; n=mt.node_tree.nodes; t=n.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(p)
b=[k for k in n if k.type=='BSDF_PRINCIPLED'][0]; mt.node_tree.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.95; me.materials.append(mt)
# skeleton
ad=bpy.data.armatures.new('rig'); rig=bpy.data.objects.new('rig',ad); sc.collection.objects.link(rig); bpy.context.view_layer.objects.active=rig; bpy.ops.object.mode_set(mode='EDIT')
J=dict(hips=((290,712,610),(290,712,540),None),spine=((290,712,540),(290,708,300),'hips'),head=((290,712,285),(290,712,150),'spine'))
for s,d in(('R',-1),('L',1)):
    J['arm'+s]=((290+d*106,668,330),(290+d*150,656,500),'spine'); J['fore'+s]=((290+d*150,656,500),(290+d*213,708,630),'arm'+s)
    J['thigh'+s]=((290+d*52,720,630),(290+d*68,712,800),'hips'); J['shin'+s]=((290+d*68,712,800),(290+d*88,692,1000),'thigh'+s)
for k,(a,c,par) in J.items():
    e=ad.edit_bones.new(k); e.head=world(*a); e.tail=world(*c); e.parent=ad.edit_bones[par] if par else None
e=ad.edit_bones.new('tool'); e.head=(0,0,0); e.tail=(0,0,.2)
bpy.ops.object.mode_set(mode='OBJECT')
for k in ad.bones.keys(): ob.vertex_groups.new(name=k)
for i,w in enumerate(W):
    for k,v in w.items():
        if v>0.001: ob.vertex_groups[k].add([i],v,'REPLACE')
ob.parent=rig; md=ob.modifiers.new('a','ARMATURE'); md.object=rig
# animation: rotations are given around world axes in the rest pose
X,Y,Zx=Vector((1,0,0)),Vector((0,1,0)),Vector((0,0,1)); PB=rig.pose.bones
def turn(name,*rots):
    q=Matrix.Identity(3)
    for ax,deg in rots: q=Matrix.Rotation(math.radians(deg),3,ax)@q
    r=ad.bones[name].matrix_local.to_3x3(); PB[name].rotation_mode='QUATERNION'; PB[name].rotation_quaternion=(r.inverted()@q@r).to_quaternion()
def put_tool(m): bpy.context.view_layer.update(); PB['tool'].matrix=m@ad.bones['tool'].matrix_local
def hand(s): bpy.context.view_layer.update(); b=PB['fore'+s]; return b.head.lerp(b.tail,1.0)
def key(f):
    for b in PB:
        b.keyframe_insert('rotation_quaternion',frame=f); b.keyframe_insert('location',frame=f)
def action(name,frames,pose,step=2):
    a=bpy.data.actions.new(name); rig.animation_data_create(); rig.animation_data.action=a
    for f in range(0,frames+1,step):
        for b in PB: b.rotation_mode='QUATERNION'; b.rotation_quaternion=(1,0,0,0); b.location=(0,0,0)
        pose(f/frames); bpy.context.view_layer.update(); key(f)
    tr=rig.animation_data.nla_tracks.new(); tr.name=name; tr.strips.new(name,0,a); rig.animation_data.action=None
DOWN=33   # brings the arms from the drawn A-pose to the sides
def hip_drop(z): PB['hips'].location=ad.bones['hips'].matrix_local.to_3x3().inverted()@Vector((0,0,z))
def upright_tool():   # carried in the right hand like a staff
    h=hand('R'); put_tool(Matrix.Translation(Vector((h.x-.012,h.y-.02,1.0)))@Matrix.Rotation(math.pi,4,'Y')@Matrix.Rotation(0,4,'Z'))
def idle(t):
    s=math.sin(2*math.pi*t); turn('spine',(X,.8*s)); turn('head',(X,-.8*s),(Zx,5*math.sin(2*math.pi*t)))
    turn('armR',(Y,-DOWN+10),(X,-14)); turn('foreR',(X,-48)); turn('armL',(Y,DOWN+s)); turn('foreL',(X,-8)); upright_tool()
def walk(t):
    a=2*math.pi*t; s=math.sin(a)
    for k,d in(('R',1),('L',-1)):
        turn('thigh'+k,(X,-27*s*d)); turn('shin'+k,(X,8+44*max(0,math.cos(a)*d)))
    hip_drop(-.012+.012*math.cos(2*a)); turn('spine',(X,4),(Zx,5*s)); turn('head',(X,-3),(Zx,-5*s))
    turn('armL',(Y,DOWN),(X,-24*s)); turn('foreL',(X,-16-8*s)); turn('armR',(Y,-DOWN+10),(X,-14+4*s)); turn('foreR',(X,-48)); upright_tool()
def work(t):
    s=.5-.5*math.cos(2*math.pi*t)      # 0 = reaching out, 1 = pulled in
    turn('spine',(X,22-12*s)); turn('head',(X,2)); turn('thighL',(X,-16)); turn('shinL',(X,10)); turn('thighR',(X,12)); turn('shinR',(X,6)); hip_drop(-.025)
    g=Vector((.27,-.45+.09*s,.03)); up=(Vector((-.05,-.12+.03*s,.7))-g).normalized()
    x=X-up*up.x; x.normalize(); y=up.cross(x); put_tool(Matrix.Translation(g)@Matrix((x,y,up)).transposed().to_4x4())
    reach('R',g+up*.66,(-DOWN+14,-30,-70,35)); reach('L',g+up*.52,(DOWN-14,-50,-40,-35))
LAST={}
def reach(k,goal,start):
    """bend one arm until its hand is on the goal"""
    rest=start; a=list(LAST.get(k,start))
    def cost(v):
        turn('arm'+k,(X,v[1]),(Y,v[0])); turn('fore'+k,(X,v[2]),(Zx,v[3])); d=1 if k=='L' else -1; return (hand(k)-goal).length+.0002*sum(abs(p-q) for p,q in zip(v,rest))+(1 if v[2]>-3 or v[2]<-125 or v[0]*d>24 or v[0]*d<-25 or abs(v[3])>75 else 0)
    best=cost(a); d=16
    while d>.5:
        better=False
        for i in range(4):
            for e in(d,-d):
                b=a[:]; b[i]+=e; c=cost(b)
                if c<best-1e-6: a,best,better=b,c,True
        if not better: d/=2
    cost(a); LAST[k]=a; m=(hand(k)-goal).length; WORST[0]=max(WORST[0],m); print('  hand',k,[round(v) for v in a],[round(v,2) for v in goal],[round(v,2) for v in PB['arm'+k].head],round(m,3)) if os.environ.get('DEBUG') else None
WORST=[0]
action('idle',48,idle,4); action('walk',24,walk); action('work',36,work)
for b in PB: b.rotation_quaternion=(1,0,0,0); b.location=(0,0,0)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/%s.glb'%NAME),export_image_format='JPEG',export_animation_mode='NLA_TRACKS',export_force_sampling=True)
print(NAME,'faces',len(F),'worst hand miss',round(WORST[0],3))
