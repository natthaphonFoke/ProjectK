import sys; sys.path.insert(0,sys.argv[1]); from lib import *
import lib
evening=sys.argv[3]=='evening'
real_reset=lib.reset; real_reset(); sc=bpy.context.scene
def build(name,src):
    col=bpy.data.collections.new(name); before=set(bpy.data.objects); exec(src,globals())
    for o in set(bpy.data.objects)-before:
        sc.collection.objects.unlink(o); col.objects.link(o)
    return col
def body(f,start,end): t=open(sys.argv[1]+'/'+f).read(); return t[t.index(start):t.index(end)]
house=build('house',body('house.py','stone=','camera('))
tree=build('tree',body('tree.py','bark=','camera('))
src=body('man.py','def man','jobs=').replace('reset(); ','')
src=src.replace("for o in list(bpy.data.objects):","for o in [x for x in bpy.data.objects if x not in OLD]:")
def person(name,pose,turn):
    globals()['OLD']=set(bpy.data.objects); return build(name,src+f'\nman({turn},{pose})')
men=[person('m1','walk(.24)',.4),person('m2','chop[1]',1.1),person('m3','walk(-.24)',2.6)]
def put(col,x,y,s=1,rot=0):
    e=bpy.data.objects.new('i',None); e.instance_type='COLLECTION'; e.instance_collection=col; e.location=(x,y,0); e.scale=(s,s,s); e.rotation_euler=(0,0,rot); sc.collection.objects.link(e)
for x,y in((-4.4,3),(5.2,8),(-4.4,-8.5)): put(house,x,y)
for x,y in((-10,5),(-11,0),(-13,7),(-9.5,10),(-13,-4),(6,-2),(8,-5),(9.5,-1),(11,3),(7.5,-9),(12,-4),(-6,13),(-1.8,14),(11,9),(-11,-11),(5,-13),(14,1),(-15,2)): put(tree,x+R.uniform(-.4,.4),y+R.uniform(-.4,.4),R.uniform(.55,.8),R.uniform(0,6))
put(men[0],0,-3,1.3); put(men[1],4.6,-3.4,1.3); put(men[2],-.4,4,1.3); put(men[0],.3,-12,1.3)
grass=mat('grass','55733a','7f9c4c',1,.35,.9); road=mat('road','8d7450','b59a6e',1,1.2,.8)
def plane(m,x1,y1,x2,y2,z):
    me=bpy.data.meshes.new('g'); me.from_pydata([(x1,y1,z),(x2,y1,z),(x2,y2,z),(x1,y2,z)],[],[(0,1,2,3)]); add(me,m)
plane(grass,-60,-60,60,60,0); plane(road,-1.2,-60,1,60,.02)
tuft=mat('tuft','5b7f36','93b356',1,2,0)
for i in range(700):
    x,y=R.uniform(-17,17),R.uniform(-17,17)
    if -1.6<x<1.4: continue
    for j in range(3): limb(tuft,(x,y,0),(x+R.uniform(-.12,.12),y+R.uniform(-.12,.12),R.uniform(.15,.3)),.03,.005,4)
sun=bpy.data.objects['s']; bg=[n for n in sc.world.node_tree.nodes if n.type=='BACKGROUND'][0]
if evening:
    sun.data.color=(1,.42,.16); sun.data.energy=2.4; sun.rotation_euler=Vector((.55,1,-.62)).to_track_quat('-Z','Y').to_euler()
    bg.inputs[0].default_value=(.2,.27,.6,1); bg.inputs[1].default_value=.42
    pr=[n for n in MATS['glow'].node_tree.nodes if n.type=='BSDF_PRINCIPLED'][0]; pr.inputs['Emission Strength'].default_value=9
    for x,y in((-4.9,-.2),(4.7,4.8),(-4.9,-11.7)):
        l=bpy.data.lights.new('p','POINT'); l.energy=130; l.color=(1,.6,.22); l.shadow_soft_size=.3; o=bpy.data.objects.new('p',l); o.location=(x+1.3,y-.5,1.9); sc.collection.objects.link(o)
sc.cycles.samples=32
camera((0,-1.5,2),31,1280,720); render(sys.argv[2]+'/town_'+sys.argv[3]+'.png')
