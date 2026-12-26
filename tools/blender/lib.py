import bpy, math, random
from mathutils import Vector, Euler
R=random.Random(4)
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=48; sc.cycles.use_denoising=True
    sc.render.film_transparent=True; sc.view_settings.view_transform='Standard'
    sc.render.threads_mode='FIXED'; sc.render.threads=2
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
    bg=[n for n in w.node_tree.nodes if n.type=='BACKGROUND'][0]
    bg.inputs[0].default_value=(.62,.72,.95,1); bg.inputs[1].default_value=.55
    l=bpy.data.lights.new('s','SUN'); l.energy=4.2; l.angle=.06; l.color=(1,.88,.68)
    o=bpy.data.objects.new('s',l); sc.collection.objects.link(o)
    o.rotation_euler=(Vector((.25,1,-1.15))).to_track_quat('-Z','Y').to_euler()
    MATS.clear()
def camera(target,width,px,py):
    sc=bpy.context.scene; c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=width
    c.sensor_fit='HORIZONTAL'
    o=bpy.data.objects.new('c',c); sc.collection.objects.link(o); sc.camera=o
    d=Vector((1,-1,math.sqrt(2)*math.tan(math.radians(30)))).normalized()
    o.location=Vector(target)+d*60; o.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); c.clip_end=200
    sc.render.resolution_x=px; sc.render.resolution_y=py
def render(p):
    bpy.context.scene.render.filepath=p; bpy.ops.render.render(write_still=True)
MATS={}
def mat(name,a,b,rough=.75,noise=6,bump=.25,metal=0,emit=0):
    """colour varies per object and with noise between a and b"""
    if name in MATS: return MATS[name]
    m=bpy.data.materials.new(name); m.use_nodes=True; n=m.node_tree.nodes; k=m.node_tree.links
    p=[x for x in n if x.type=='BSDF_PRINCIPLED'][0]
    lin=lambda c:tuple(pow(int(c[i:i+2],16)/255,2.2) for i in (0,2,4))+(1,)
    oi=n.new('ShaderNodeObjectInfo'); tc=n.new('ShaderNodeTexCoord'); no=n.new('ShaderNodeTexNoise')
    no.inputs['Scale'].default_value=noise; no.inputs['Detail'].default_value=6
    k.new(tc.outputs['Object'],no.inputs['Vector'])
    ad=n.new('ShaderNodeMath'); ad.operation='ADD'; k.new(oi.outputs['Random'],ad.inputs[0]); k.new(no.outputs[0],ad.inputs[1])
    mu=n.new('ShaderNodeMath'); mu.operation='MULTIPLY'; mu.inputs[1].default_value=.5; k.new(ad.outputs[0],mu.inputs[0])
    cr=n.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].position=.2; cr.color_ramp.elements[1].position=.8
    cr.color_ramp.elements[0].color=lin(a); cr.color_ramp.elements[1].color=lin(b)
    k.new(mu.outputs[0],cr.inputs[0]); k.new(cr.outputs[0],p.inputs['Base Color'])
    p.inputs['Roughness'].default_value=rough; p.inputs['Metallic'].default_value=metal
    if bump:
        bu=n.new('ShaderNodeBump'); bu.inputs['Strength'].default_value=bump; bu.inputs['Distance'].default_value=.05
        k.new(no.outputs[0],bu.inputs['Height']); k.new(bu.outputs[0],p.inputs['Normal'])
    if emit:
        p.inputs['Emission Color'].default_value=lin(b); p.inputs['Emission Strength'].default_value=emit
    MATS[name]=m; return m
def add(mesh,m,loc=(0,0,0),rot=(0,0,0),smooth=False,bevel=0,sub=0):
    o=bpy.data.objects.new('o',mesh); bpy.context.scene.collection.objects.link(o)
    o.location=loc; o.rotation_euler=rot; mesh.materials.append(m)
    if bevel:
        b=o.modifiers.new('b','BEVEL'); b.width=bevel; b.segments=2
    if sub:
        s=o.modifiers.new('s','SUBSURF'); s.levels=s.render_levels=sub
    if smooth or sub: mesh.polygons.foreach_set('use_smooth',[True]*len(mesh.polygons))
    return o
def box(m,c,s,rot=(0,0,0),bevel=.03):
    v=[(x*s[0]/2,y*s[1]/2,z*s[2]/2) for x in(-1,1) for y in(-1,1) for z in(-1,1)]
    f=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
    me=bpy.data.meshes.new('b'); me.from_pydata(v,[],f); return add(me,m,c,rot,bevel=bevel)
def prism(m,pts,vec,bevel=0):
    """polygon pts extruded by vec"""
    n=len(pts); v=[Vector(p) for p in pts]+[Vector(p)+Vector(vec) for p in pts]
    f=[tuple(range(n))[::-1],tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
    me=bpy.data.meshes.new('p'); me.from_pydata([tuple(x) for x in v],[],f); return add(me,m,bevel=bevel)
def limb(m,a,b,r1,r2,seg=14,cap=True):
    a,b=Vector(a),Vector(b); d=b-a; L=d.length; v=[];f=[]
    rings=[(-r1*.7,r1*.45),(-r1*.35,r1*.85),(0,r1)]+[(L*t,r1+(r2-r1)*t) for t in(.33,.66,1)]+[(L+r2*.35,r2*.85),(L+r2*.7,r2*.45)]
    if not cap: rings=rings[2:6]
    for z,r in rings:
        for i in range(seg): v.append((r*math.cos(2*math.pi*i/seg),r*math.sin(2*math.pi*i/seg),z))
    for j in range(len(rings)-1):
        for i in range(seg): f.append((j*seg+i,j*seg+(i+1)%seg,(j+1)*seg+(i+1)%seg,(j+1)*seg+i))
    f.append(tuple(range(seg))[::-1]); f.append(tuple(range((len(rings)-1)*seg,len(rings)*seg)))
    me=bpy.data.meshes.new('l'); me.from_pydata(v,[],f)
    return add(me,m,a,d.to_track_quat('Z','Y').to_euler(),smooth=True)
def ball(m,c,s,rot=(0,0,0)):
    import bmesh
    bm=bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=20,v_segments=12,radius=1); me=bpy.data.meshes.new('s'); bm.to_mesh(me); bm.free()
    o=add(me,m,c,rot,smooth=True); o.scale=s; return o
