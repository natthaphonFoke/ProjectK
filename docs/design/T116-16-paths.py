# ทางร่างของ T116 ข้อ 16 ใช้ทำภาพเท่านั้น รันต่อจาก T116-12-models.py (ชื่อ make.py ในสคริปต์)
import sys; sys.argv=['x']; exec(open('make.py').read().replace("__name__=='__main__'","False"))
PAL[3]=(.655,.635,.615); PAL[12]=(.735,.690,.615)
RR=random.Random(7); U=RR.uniform; X0=[-9.3,-3.1,3.1,9.3]
cur=lambda k,y:X0[k]+.95*math.sin(y*.42+k*1.1)
def tang(k,y): return V(cur(k,y+.01)-cur(k,y-.01),.02,0).normalized()
def at(k,y,o): t=tang(k,y); n=V(t.y,-t.x,0); return V(cur(k,y),y,0)+n*o,t,n
def half(h,c,d,L,r,z=.0,tilt=0,col='plank',flat=.55):
    """split log, flat face up: sawn top in uneven strips, bark round the sides, pale ends"""
    d=d.normalized(); s=d.cross(V(0,0,1)).normalized(); base=c+V(0,0,z); a0=base-d*L/2; n=6; m=4
    rad=[r*U(.86,1.1) for _ in range(n+1)]; dz=[U(-.012,.016) for _ in range(n+1)]; bend=[U(-.03,.03)*r*3 for _ in range(n+1)]
    top=r*flat; P=lambda i,u,v:a0+d*(L*i/n)+s*(u*rad[i]+bend[i])+V(0,0,v+dz[i]+tilt*(i/n-.5))
    li=[U(.78,1.08) for _ in range(m)]
    for i in range(n):
        for j in range(m):
            u0,u1=-.86+1.72*j/m,-.86+1.72*(j+1)/m; g=.018 if j else 0
            h.quad([P(i,u0+g,top),P(i,u1,top),P(i+1,u1,top),P(i+1,u0+g,top)],col,li[j]*U(.96,1.04),V(0,0,1))
            if j: h.quad([P(i,u0,top-.002),P(i,u0+g,top-.002),P(i+1,u0+g,top-.002),P(i+1,u0,top-.002)],'timber',.45,V(0,0,1))
        for e in(-1,1):
            q=[(.86,top),(1.0,top*.55),(1.0,-.06)]
            for (u,v),(u2,v2) in zip(q,q[1:]): h.quad([P(i,e*u,v),P(i+1,e*u,v),P(i+1,e*u2,v2),P(i,e*u2,v2)],'door',U(.80,1.0),(s*e+V(0,0,.5)).normalized())
    for i,e in((0,-1),(n,1)): h.face([P(i,-.86,top),P(i,.86,top),P(i,1,top*.55),P(i,1,-.06),P(i,-1,-.06),P(i,-1,top*.55)],col,1.15,d*e)
def stake(h,p,ht,r=.075):
    a=U(-.05,.05); h.limb([p-V(0,0,.05),p+V(a,U(-.04,.04),ht)],[r*1.05,r*.95],'timber',8,U(.86,1.0)); q=p+V(a,0,ht); cap(h,q,V(U(-.25,.25),-.15,1),r,'plank',1.18)
def tuft(h,p,s=.16):
    for _ in range(5):
        a=U(0,6.3); b=V(math.cos(a),math.sin(a),0); q=p+b*U(0,.07); w=V(-b.y,b.x,0)*.022; h.face([q-w,q+w,q+b*s*.45+V(0,0,s*U(.8,1.5))],'leaf',U(.75,1.1),V(0,-.3,1))
def stone(h,p,rx,ry,turn,z=.05,col='stone',l=1,n=9,wob=.13):
    c,s=math.cos(turn),math.sin(turn); R0=[U(1-wob,1+wob) for _ in range(n)]
    q=lambda k,f,zz:p+V(c*rx*math.cos(k*math.tau/n)*R0[k%n]*f-s*ry*math.sin(k*math.tau/n)*R0[k%n]*f,s*rx*math.cos(k*math.tau/n)*R0[k%n]*f+c*ry*math.sin(k*math.tau/n)*R0[k%n]*f,zz)
    h.face([q(k,.84,z) for k in range(n)],col,l,V(0,0,1))
    for k in range(n):
        o=(q(k,1,0)+q(k+1,1,0)-p*2); o.z=0; o=o.normalized()
        h.quad([q(k,1,z*.45),q(k+1,1,z*.45),q(k+1,.84,z),q(k,.84,z)],col,l*.94,(o+V(0,0,.9)).normalized()); h.quad([q(k,1.03,-.03),q(k+1,1.03,-.03),q(k+1,1,z*.45),q(k,1,z*.45)],col,l*.7,o)
def mk(n,f,roof='b59868',sh='5b7b66'):
    house_kit.R=start(19); h=house_kit.House(n); f(h); h.done(); ob=bpy.data.objects[n]; slots(ob,roof,sh)
Y0,Y1=-6.6,6.6
def edging(h):
    k=0
    for e in(-1,1):
        y=Y0
        while y<Y1:
            L=U(.75,1.6); p,t,n=at(k,y+L/2,e*(.98+U(-.05,.07))); d=(t+n*U(-.07,.07)).normalized()
            half(h,p,d,L*1.02,U(.085,.125),U(.02,.05),U(-.05,.05))
            if U(0,1)<.38: q,t2,n2=at(k,y+L*.5,e*(1.17+U(0,.04))); half(h,q,(t2+n2*U(-.16,.16)).normalized(),L*U(.45,.75),.08,.0)
            for yy in((y+.08,) if U(0,1)<.6 else (y+.08,y+L-.15)): q,_,_=at(k,yy,e*1.13); stake(h,q,U(.18,.34),.06)
            if U(0,1)<.7: q,_,_=at(k,y+U(0,L),e*1.32); tuft(h,q)
            y+=L+(U(.02,.08) if U(0,1)<.8 else U(.2,.4))
    for _ in range(26): p,_,_=at(0,U(Y0,Y1),U(-.8,.8)); h.solid((p.x,p.y,.0),(U(.03,.07),U(.03,.06),.03),'sand',lambda d:.85+.2*d.z)
def logs(h):
    y=Y0
    while y<Y1:
        r=U(.13,.20); p,t,n=at(1,y+r,U(-.06,.06)); half(h,p,(n+t*U(-.06,.06)).normalized(),U(1.7,2.08),r,U(.03,.055),U(-.03,.03),flat=.5); y+=r*2.02
    y=Y0; i=0
    while y<Y1:
        for e in(-1,1):
            if i%2==(e>0): q,_,_=at(1,y+U(-.1,.1),e*1.13); stake(h,q,U(.38,.60),.085); tuft(h,q+V(e*.13,-.05,0),.14)
        y+=.82; i+=1
def flags(h):
    # big old stones sunk in the grass, close together, moss between them
    pts=[]
    for _ in range(9000):
        y=U(Y0,Y1); o=U(-.92,.92); r=U(.20,.40); p,t,n=at(2,y,o)
        if all((p-q).length>(r+r2)*.90 for q,r2 in pts): pts.append((p,r))
    for p,r in pts:
        t=tang(2,p.y); stone(h,p,r*1.02,r*U(.86,1.0),math.atan2(t.y,t.x)+U(-.5,.5),U(.045,.075),RR.choice(['stone','sand','sand','stone']),U(.92,1.1),8)
        if U(0,1)<.35: a=U(0,6.3); tuft(h,p+V(math.cos(a),math.sin(a),0)*r*1.08,.10)
def street(h):
    # rows of worn setts bowed towards the middle, a gutter of larger stones on both sides
    y=Y0-.4
    while y<Y1:
        o=-.82
        while o<.80:
            w=U(.21,.34); w=min(w,.84-o); 
            if w<.1: break
            m=o+w/2; p,t,n=at(3,y-.22*(1-(m/.82)**2)+U(-.012,.012),m); stone(h,p,w*.50,.128,math.atan2(n.y,n.x),.05+.05*(1-(m/.82)**2)+U(-.006,.006),RR.choice(['stone','stone','sand']),U(.90,1.12),8,.07); o+=w
        y+=.262
    for e in(-1,1):
        y=Y0
        while y<Y1: L=U(.42,.66); p,t,n=at(3,y+L/2,e*1.0); stone(h,p,L*.52,.15,math.atan2(t.y,t.x),.10,'sand',U(.95,1.1),8,.05); y+=L; (U(0,1)<.3) and tuft(h,at(3,y,e*1.2)[0],.13)
mk('edging',edging); mk('logs',logs); mk('flags',flags); mk('street',street)
# ground
import bmesh; from mathutils import noise
bm=bmesh.new(); N1,N2=560,300; W,H=26,15; lay=bm.loops.layers.color.new('m'); vs=[[bm.verts.new((-W/2+W*i/N1,-H/2+H*j/N2,-.02)) for i in range(N1+1)] for j in range(N2+1)]
def mask(x,y):
    k=min(range(4),key=lambda k:abs(x-cur(k,y))); d=abs(x-cur(k,y)); d+=.22*noise.noise(V(x*1.6,y*1.6,k))+.10*noise.noise(V(x*5,y*5,3)); w=[1.0,.95,.80,1.05][k]; q=max(0,min(1,(w+.22-d)/.34)); return q*[1,.8,.42,1][k]
for j in range(N2):
    for i in range(N1):
        f=bm.faces.new((vs[j][i],vs[j][i+1],vs[j+1][i+1],vs[j+1][i]))
        for l in f.loops: v=mask(l.vert.co.x,l.vert.co.y); l[lay]=(v,v,v,1)
me=bpy.data.meshes.new('ground'); bm.to_mesh(me); g=bpy.data.objects.new('ground',me); bpy.context.scene.collection.objects.link(g)
m=plain('grass',((.46,.60,.34),(.60,.70,.42))); t=m.node_tree; N=t.nodes; dif=[n for n in N if n.type=='BSDF_DIFFUSE'][0]; ramp=[n for n in N if n.type=='VALTORGB'][0]
r2=N.new('ShaderNodeValToRGB'); no=N.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value=1.7; no.inputs['Detail'].default_value=9; geo=[n for n in N if n.type=='NEW_GEOMETRY'][0]; t.links.new(geo.outputs['Position'],no.inputs['Vector']); t.links.new(no.outputs[0],r2.inputs[0])
r2.color_ramp.elements[0].position=.34; r2.color_ramp.elements[1].position=.68; r2.color_ramp.elements[0].color=(*lin((.60,.49,.37)),1); r2.color_ramp.elements[1].color=(*lin((.80,.70,.55)),1)
at_=N.new('ShaderNodeVertexColor'); at_.layer_name='m'; mx=N.new('ShaderNodeMix'); mx.data_type='RGBA'; t.links.new(at_.outputs[0],mx.inputs['Factor']); ic=[i for i in mx.inputs if i.type=='RGBA']; t.links.new(ramp.outputs[0],ic[0]); t.links.new(r2.outputs[0],ic[1]); t.links.new([o for o in mx.outputs if o.type=='RGBA'][0],dif.inputs[0]); me.materials.append(m)
S=bpy.context.scene; S.render.engine='CYCLES'; S.cycles.samples=40; S.cycles.use_denoising=True; S.render.resolution_x,S.render.resolution_y=2600,1100; S.view_settings.view_transform='Standard'
w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; b=w.node_tree.nodes['Background']; b.inputs[0].default_value=(.62,.72,.95,1); b.inputs[1].default_value=.62
s=bpy.data.lights.new('s','SUN'); s.energy=2.5; s.color=(1,.93,.80); s.angle=.05; so=bpy.data.objects.new('s',s); so.rotation_euler=(math.radians(52),0,math.radians(-42)); S.collection.objects.link(so)
c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=24.6; co=bpy.data.objects.new('c',c); S.collection.objects.link(co); S.camera=co; e=math.radians(50); d=V(0,-math.cos(e),math.sin(e)); co.location=V(0,0,0)+d*50; co.rotation_euler=(math.pi/2-e,0,0)
S.render.filepath='/tmp/claude-0/s/758140598279/scratchpad/tiers/paths.png'; bpy.ops.render.render(write_still=True)
