# โมเดลร่างของ T116 ข้อ 12 ใช้ทำภาพเท่านั้น ยังไม่ใช่ของในเกม ต้องมี Python 3.13 กับ bpy 5.3.1 เส้นทางไฟล์เป็นของเครื่องที่ใช้ร่าง ให้แก้ก่อนรัน
# t1.glb มาจาก assets/models/homes/t1_wood_thatch.glb บน antigravity/models
import sys,math,bpy,random
P='/home/user/ProjectK/'; K=P+'tools/blender'; sys.path.insert(0,K); sys.dont_write_bytecode=True
import dabs,house_kit
from mathutils import Vector,Matrix
SH=open(K+'/trial/shared.py',encoding='utf8').read()
bpy.ops.wm.read_factory_settings(use_empty=True)
V=lambda *a:Vector(a); M={}
def start(seed):
    R=random.Random(seed); dabs.R=R; return R
def model(n,roof,sh='5b7b66'):
    def d(f): M[n]=(f,roof,sh); return f
    return d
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
@model('hall1','a9713f','6f8f7c')
def _(h,s):
    roundtent(h,.15,.35,1.62,1.25,2.95)
    s['flagpole'](h,.15,.35,3.2,.75,'cloth',.62)
    fire(h,s,-1.0,-2.0,.32); logseat(h,-1.75,-1.65,1.1); logseat(h,-.55,-2.55,.1)
    # notice board and stores
    for x in(1.25,2.05): pole(h,x,-1.75,1.15,.045)
    h.block((1.65,-1.75,.55),(.82,.07,.52),'plank',0,1); h.block((1.5,-1.80,.66),(.22,.03,.28),'plaster',0,1.05); h.block((1.82,-1.80,.72),(.2,.03,.24),'sand',0,1.05)
    s['crate'](h,2.25,-.75,0,.42,.2); s['sack'](h,2.3,-.15,.2); h.barrel(-2.05,-.35)
@model('wood1','a9835a','6f8f7c')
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
@model('store1','8f6b4a','6f8f7c')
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
@model('quarry1','a9835a','6f8f7c')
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
@model('tavern1','a9713f','a5553f')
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
# ---------- LEVEL 2: logs, planks and thatch
def thatch(h,*a,**k): h.gable(*a,color='roof',fill='plank',**k)
@model('hall2','b59868','5b7b66')
def _(h,s):
    B=h.stone_box(-2.0,2.0,-.95,1.45,0,.30,'stone',5); W=h.log_box(-1.95,1.95,-.9,1.4,.30,1.55) or h.sides(-1.95,1.95,-.9,1.4,.30)
    thatch(h,-1.95,1.95,-.9,1.4,1.55,3.05,'x',.34,.32,.07)
    # porch on log posts
    for x in(-.75,.75): h.bar((x,-1.75,0),(x,-1.75,1.5),.085,'timber',1,8)
    h.gable(-.75,.75,-1.75,-.2,1.5,2.35,'y',.22,.12,.04,'roof','plank'); h.block((0,-1.35,0),(1.7,.95,.16),'plank',0,.95)
    h.door(W[0],1.95,.78,1.2,'timber',False)
    for u in(.65,3.25): h.window(W[0],u,.42,.42,.46,True,True)
    h.window(W[1],1.15,.42,.42,.46,True); h.window(W[3],1.15,.42,.42,.46,True); h.chimney(1.35,.55,1.6,3.35,.36,'stone')
    s['flagpole'](h,-2.15,-1.55,0,2.3,'cloth',.55); h.barrel(2.25,-.6); s['crate'](h,2.3,-1.15,0,.4,.2); logseat(h,-1.35,-1.9,.1,.9)
@model('wood2','b59868','5b7b66')
def _(h,s):
    W=h.log_box(-1.55,.35,-.55,1.25,.0,1.35) or h.sides(-1.55,.35,-.55,1.25,0)
    thatch(h,-1.55,.35,-.55,1.25,1.35,2.5,'x',.28,.22,.05); h.door(W[0],.62,.6,1.05,'timber',False); h.window(W[0],1.4,.45,.36,.4,True); h.window(W[3],.9,.45,.36,.4,True)
    # open saw shed
    for y in(-.5,1.2): h.bar((1.65,y,0),(1.65,y,1.15),.065,'timber',1,7)
    h.quad([V(.3,-.75,1.62),V(1.9,-.75,1.08),V(1.9,1.42,1.08),V(.3,1.42,1.62)],'plank',.98,V(.3,0,.95))
    for i in range(7): y=-.7+i*.33; h.bar((.3,y,1.65),(1.9,y,1.11),.03,'timber',1.05)
    h.logs(1.05,.55,0,1.3,3,.13,'y')
    for x in(.55,1.25): h.bar((x,-1.5,0),(x,-1.0,.62),.035); h.bar((x,-1.0,0),(x,-1.5,.62),.035)
    h.limb([(.2,-1.25,.52),(1.65,-1.25,.52)],[.12,.11],'plank',8,.95); cap(h,V(.2,-1.25,.52),V(-1,0,0),.12); cap(h,V(1.65,-1.25,.52),V(1,0,0),.11); h.limb([(-.75,-1.35,0),(-.75,-1.35,.34)],[.22,.2],'timber',9,1); cap(h,V(-.75,-1.35,.34),V(0,0,1),.21); h.bar((-.75,-1.35,.34),(-.45,-1.45,.82),.022,'plank'); h.block((-.77,-1.35,.33),(.16,.05,.2),'iron',.2,1.1)
@model('store2','b59868','5b7b66')
def _(h,s):
    for x in(-1.7,0,1.7):
        for y in(-.85,1.25): h.block((x,y,0),(.34,.34,.34),'stone',.1,1)
    h.block((0,.2,.32),(3.7,2.5,.12),'timber',0,.95); W=h.plank_box(-1.75,1.75,-.95,1.35,.44,1.75)
    h.gable(-1.75,1.75,-.95,1.35,1.75,3.0,'x',.32,.26,.05,'roof','plank')
    h.door(W[0],1.3,1.0,1.15,'timber',False); h.block((-.45,-1.25,0),(1.2,.5,.22),'plank',0,.95); h.block((-.45,-1.1,.2),(1.2,.3,.2),'plank',0,1)
    h.window(W[0],2.75,.55,.4,.4,False); h.window(W[1],1.15,.5,.42,.42,True)
    s['crate'](h,1.0,-1.45,0,.46,.15); s['crate'](h,1.5,-1.35,0,.42,-.2); s['sack'](h,-1.45,-1.35,.23); s['sack'](h,-1.8,-1.2,.2); h.barrel(1.95,-1.0,.21,.55)
@model('quarry2','b59868','5b7b66')
def _(h,s):
    W=h.stone_box(-1.6,.25,-.25,1.35,0,.55,'stone',6); W=h.plank_box(-1.55,.2,-.2,1.3,.55,1.4)
    h.gable(-1.55,.2,-.2,1.3,1.4,2.35,'x',.26,.22,.05,'roof','plank'); h.door(h.sides(-1.6,.25,-.25,1.35,0)[0],.6,.58,1.05,'timber',False); h.window(W[0],1.3,.18,.34,.36,True)
    # a crane made of beams
    h.bar((1.05,.55,0),(1.05,.55,2.3),.075,'timber',1,7); h.bar((.75,.55,2.2),(1.95,-.55,2.2),.06,'timber',1,6); h.bar((1.05,.55,1.4),(1.55,-.05,2.15),.045); h.bar((1.9,-.5,2.18),(1.9,-.5,1.05),.018,'sand'); h.block((1.9,-.5,.68),(.46,.38,.36),'stone',.3,1.05)
    for x,y,z,t in((.6,-1.35,0,.1),(1.1,-1.25,0,-.1),(.85,-1.3,.32,.3),(1.6,-1.4,0,.2)): h.block((x,y,z),(.46,.36,.31),'stone',t,1.0)
    for x,y,r in((1.55,1.1,.4),(1.1,1.35,.3),(-1.5,-1.05,.26),(-1.15,-1.35,.18)): s['rough'](h,x,y,r)
@model('tavern2','b59868','a5553f')
def _(h,s):
    h.stone_box(-1.8,1.35,-.65,1.5,0,.28,'stone',5); W=h.log_box(-1.75,1.3,-.6,1.45,.28,1.55) or h.sides(-1.75,1.3,-.6,1.45,.28)
    thatch(h,-1.75,1.3,-.6,1.45,1.55,2.95,'x',.32,.28,.06); h.door(W[0],1.0,.72,1.18,'timber',False); h.window(W[0],2.2,.4,.5,.48,True,True); h.window(W[1],1.0,.4,.42,.46,True); h.window(W[3],1.0,.4,.42,.46,True)
    h.chimney(-1.25,.7,1.6,3.3,.36,'stone')
    for x in(.15,1.75): pole(h,x,-1.65,1.25,.055)
    a,b,c,d=V(0,-.55,1.55),V(1.9,-.55,1.55),V(1.9,-1.8,1.22),V(0,-1.8,1.22); sheet(h,a,b,c,d,'shutter',1.02,.08); hem(h,c,d,.14,'plaster',8)
    s['sign'](h,W[0],.35,1.12,[]); s['table'](.95,-1.2,0) if 0 else h.block((.95,-1.2,.44),(1.1,.46,.07),'plank',0,1.05)
    for x in(.55,1.35): h.bar((x,-1.2,0),(x,-1.2,.45),.05)
    for y in(-1.62,-.8): logseat(h,.95,y,0,1.0)
    h.barrel(-1.45,-1.0,.23,.6); h.barrel(-1.0,-1.1,.23,.6); fire(h,s,-1.0,-1.95,.28)
OBJ={}
def slots(ob,roof,sh):
    ob.data.materials.clear(); ob.data.materials.append(mat(roof,sh))
lin=lambda c:tuple(((x+.055)/1.055)**2.4 if x>.04 else x/12.92 for x in c)
hexc=lambda s:tuple(int(s[i:i+2],16)/255 for i in(0,2,4))
PAL=[(0.62,0.42,0.36),(0.985,0.975,0.960),(0.690,0.555,0.475),(0.610,0.610,0.655),(0.50,0.53,0.60),(0.23,0.26,0.32),(0.31,0.52,0.47),(0.50,0.38,0.29),(0.69,0.57,0.44),(0.47,0.62,0.34),(0.92,0.60,0.66),(0.93,0.74,0.38),(0.800,0.755,0.690),(0.30,0.30,0.34),(0.78,0.33,0.29),(0.88,0.75,0.44),(0.56,0.80,0.98),(0.725,0.630,0.625),(0.560,0.505,0.490)]
def mat(roof,sh):
    n='m_'+roof+sh
    if n in bpy.data.materials: return bpy.data.materials[n]
    m=bpy.data.materials.new(n); m.use_nodes=True; m.use_backface_culling=False; t=m.node_tree; N=t.nodes; L=t.links; N.clear()
    p=list(PAL); g=hexc(roof); lum=sum(a*b for a,b in zip(g,(.3,.59,.11))); p[0]=tuple((lum+(x-lum)*.8)*k for x,k in zip(g,(.97,.90,1.01))); p[6]=hexc(sh)
    im=bpy.data.images.new(n,16,1,float_buffer=True); im.colorspace_settings.name='Non-Color'; im.pixels=[c for i in range(16) for c in(*p[i],1)]
    uv=N.new('ShaderNodeUVMap'); uv.uv_map='UVMap'; tx=N.new('ShaderNodeTexImage'); tx.image=im; tx.interpolation='Closest'
    sep=N.new('ShaderNodeSeparateXYZ'); L.new(uv.outputs[0],sep.inputs[0]); com=N.new('ShaderNodeCombineXYZ'); L.new(sep.outputs[0],com.inputs[0]); com.inputs[1].default_value=.5; L.new(com.outputs[0],tx.inputs[0])
    noi=N.new('ShaderNodeTexNoise'); noi.inputs['Scale'].default_value=1.3; noi.inputs['Detail'].default_value=5; geo=N.new('ShaderNodeNewGeometry'); L.new(geo.outputs['Position'],noi.inputs['Vector'])
    f=lambda op,a,b:(lambda x:([L.new(q,x.inputs[i]) if hasattr(q,'links') else setattr(x.inputs[i],'default_value',q) for i,q in enumerate((a,b))],setattr(x,'operation',op),x.outputs[0])[-1])(N.new('ShaderNodeMath'))
    li=f('ADD',f('SUBTRACT',1.0,sep.outputs[1]),f('MULTIPLY',f('SUBTRACT',noi.outputs[0],.5),.75))
    mx=N.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.clamp_factor=False; L.new(li,mx.inputs['Factor']); 
    d=N.new('ShaderNodeVectorMath'); d.operation='MULTIPLY'; L.new(tx.outputs[0],d.inputs[0]); d.inputs[1].default_value=(.74,.78,.86); b=N.new('ShaderNodeVectorMath'); b.operation='MULTIPLY'; L.new(tx.outputs[0],b.inputs[0]); b.inputs[1].default_value=(1.06,1.03,.96)
    ic=[i for i in mx.inputs if i.type=='RGBA']; L.new(d.outputs[0],ic[0]); L.new(b.outputs[0],ic[1]); gm=N.new('ShaderNodeGamma'); gm.inputs[1].default_value=2.2; L.new([o for o in mx.outputs if o.type=='RGBA'][0],gm.inputs[0])
    bs=N.new('ShaderNodeBsdfDiffuse'); L.new(gm.outputs[0],bs.inputs[0]); o=N.new('ShaderNodeOutputMaterial'); L.new(bs.outputs[0],o.inputs[0]); return m
def build(n):
    f,r,sh=M[n]; house_kit.R=start(19); sp={k:v for k,v in vars(house_kit).items() if not k.startswith('__')}; h=house_kit.House(n); sp['h']=h; exec(compile(SH,'sh','exec'),sp); f(h,sp); h.done(); ob=bpy.data.objects[n]; slots(ob,r,sh); return ob
def load(path,name):
    old=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=path); new=[o for o in bpy.data.objects if o not in old]
    col=lambda k,d:next((o.name[len(k):len(k)+6] for o in new if o.name.startswith(k)),d); r,sh=col('roof_','945c46'),col('shutter_','4e7a72')
    ob=max((o for o in new if o.type=='MESH' and (name is None or o.name.split('.')[0]==name)),key=lambda o:len(o.data.vertices))
    mw=ob.matrix_world.copy(); ob.parent=None; ob.data.transform(mw); ob.matrix_world=Matrix()
    for o in new:
        if o is not ob: bpy.data.objects.remove(o)
    slots(ob,r,sh); return ob
A=P+'assets/models/'
def plain(n,c,rough=1):
    m=bpy.data.materials.new(n); m.use_nodes=True; t=m.node_tree; t.nodes.clear(); d=t.nodes.new('ShaderNodeBsdfDiffuse'); o=t.nodes.new('ShaderNodeOutputMaterial'); t.links.new(d.outputs[0],o.inputs[0])
    no=t.nodes.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=.55; no.inputs['Detail'].default_value=8; g=t.nodes.new('ShaderNodeNewGeometry'); t.links.new(g.outputs['Position'],no.inputs['Vector'])
    r=t.nodes.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.36; r.color_ramp.elements[1].position=.64; r.color_ramp.elements[0].color=(*lin(c[0]),1); r.color_ramp.elements[1].color=(*lin(c[1]),1); t.links.new(no.outputs[0],r.inputs[0]); t.links.new(r.outputs[0],d.inputs[0]); return m
def scene(level,row,out,res=(2400,900),samples=48):
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    x=0
    for k,(kind,ref,w) in enumerate(row):
        ob=build(ref) if kind=='m' else load(ref[0],ref[1]); x+=w/2; ob.rotation_mode='XYZ'; ob.rotation_euler=(0,0,ob.rotation_euler.z+math.radians(-24)); ob.location=(x,0,0); x+=w/2+1.3
    W=x-1.3
    bpy.ops.mesh.primitive_plane_add(size=1,location=(W/2,2,-.02)); g=bpy.context.object; g.scale=(W+60,60,1); g.data.materials.append(plain('grass',((.46,.60,.34),(.60,.70,.42))))
    S=bpy.context.scene; S.render.engine='CYCLES'; S.cycles.samples=samples; S.cycles.use_denoising=True; S.render.resolution_x,S.render.resolution_y=res; S.view_settings.view_transform='Standard'; S.view_settings.exposure=0
    w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.62,.72,.95,1); w.node_tree.nodes['Background'].inputs[1].default_value=.62
    s=bpy.data.lights.new('s','SUN'); s.energy=2.5; s.color=(1,.93,.80); s.angle=.05; so=bpy.data.objects.new('s',s); so.rotation_euler=(math.radians(48),0,math.radians(-38)); S.collection.objects.link(so)
    c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=W+1.6; co=bpy.data.objects.new('c',c); S.collection.objects.link(co); S.camera=co
    e=math.radians(33); d=V(0,-math.cos(e),math.sin(e)); co.location=V(W/2,0,[0,1.05,1.3,2.3][level])+d*50; co.rotation_euler=(math.pi/2-e,0,0)
    S.render.filepath=out; bpy.ops.render.render(write_still=True)
T=A+'trial/'
ROWS={1:[('g',(A+'h_tent.glb','h_tent'),4),('m','hall1',5.6),('m','wood1',4),('m','store1',4.6),('m','quarry1',4),('m','tavern1',4.6)],
2:[('g',('t1.glb','t1_wood_thatch'),4),('m','hall2',5.6),('m','wood2',4),('m','store2',4.6),('m','quarry2',4),('m','tavern2',4.6)],
3:[('g',(A+'houses.glb','h_stone_cottage'),4),('g',(T+'h_town_hall.glb','h_town_hall'),5.6),('g',(T+'h_woodcutter.glb','h_woodcutter'),4),('g',(T+'h_storehouse.glb','h_storehouse'),4.6),('g',(T+'h_quarry.glb','h_quarry'),4),('g',(T+'h_tavern.glb','h_tavern'),4.6)]}
if __name__=='__main__':
    for k in(map(int,sys.argv[1:]) if len(sys.argv)>1 else (1,2,3)): scene(k,ROWS[k],f'/tmp/claude-0/s/758140598279/scratchpad/tiers/r{k}.png')
