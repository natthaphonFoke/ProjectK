"""Vegetable beds: rows that fill one cell (2 x 2 units) and run on into the next cell. Shown around farms on dark soil in place of wheat.
usage (repo root): python tools/blender/garden.py
Writes assets/models/garden.glb. Same UV maps as painted.py."""
import bpy, math, random, os, sys
from mathutils import Vector
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import dabs; from dabs import Shape
COLORS=['tint','bark','birch','rose','gold','white','dark','wood','beak','comb','sail','red','stem','snow','face','brown']
R=dabs.start(21); Shape.colors=COLORS; Shape.soft=True; TAU=math.tau; ROWS=(-.667,0,.667); FAR=False
def ridge(t,y):
    # a low mound of dug soil with a crumbly edge, along x from one side of the cell to the other
    n=2 if FAR else 10; prof=[(-.27,-.03),(-.17,.055),(0,.085),(.17,.055),(.27,-.03)]; wob=[[R.uniform(-.018,.018) if 0<i<n else 0 for _ in prof] for i in range(n+1)]
    at=lambda i,j: (-1+2*i/n,y+prof[j][0]+wob[i][j],prof[j][1]+wob[i][j]*.5)
    for i in range(n):
        for j in range(4): l=[.62,.80,.80,.62]; t.face([at(i,j),at(i+1,j),at(i+1,j+1),at(i,j+1)],'brown',[l[j],l[j],l[(j+1)%4],l[(j+1)%4]],(0,(prof[j][0]+prof[j+1][0])*1.6,1),R.random())
def leafy(t,p,r,count,color,low,high,tall=.35):
    for k in range(count):
        a=k*2.39996+R.random()*.4; q=(k+.5)/count; d=Vector((math.cos(a),math.sin(a),0)); s=r*R.uniform(.85,1.1)
        t.dab(Vector(p)+d*r*q+Vector((0,0,tall*r*(1-q*q)+.02)),d*q*1.1+Vector((0,0,1-.5*q)),s*.52,s*.62,color,low+(high-low)*(1-q),(d*q*.6+Vector((0,0,1))),R.random()*TAU,9)
def beds(name,fill):
    t=Shape(name)
    for k,y in enumerate(ROWS): ridge(t,y); fill(t,y,k)
    t.done()
def lump(t,xs,y,r,z,color,light):
    for x in xs:
        t.dab((x,y,z),(0,0,1),r,r*.9,color,light,None,0,7); t.dab((x,y-r*.4,z*.7),(0,-1,.4),r*.9,r*.6,color,light*.8,(0,-.3,1),0,7)
def cabbage(t,y,k):
    if FAR: return lump(t,(-.75,-.25,.25,.75),y,.17,.19,'stem',.9)
    for i in range(4): x=-.75+.5*i+R.uniform(-.03,.03); r=R.uniform(.165,.195); leafy(t,(x,y,.07),r,13,'stem',.62,.98,.7); t.solid((x,y,.15),(r*.52,r*.52,r*.46),'stem',lambda d:.80+.2*d.z,dabs.ICO2)
def carrot(t,y,k):
    if FAR: return lump(t,[-.835+.334*i for i in range(6)],y,.10,.24,'stem',.85)
    for i in range(6):
        x=-.835+.334*i+R.uniform(-.03,.03); t.solid((x,y,.085),(.040,.040,.034),'beak',lambda d:.8+.2*d.z)
        for q in range(7): a=q*2.4+i; d=Vector((math.cos(a)*.55,math.sin(a)*.55,1)).normalized(); h=R.uniform(.20,.30); t.dab(Vector((x,y,.10))+d*h*.55,(d.x,d.y-.6,.35),.030,h*.5,'stem',R.uniform(.70,1),(d.x*.4,d.y*.4,1),math.atan2(-d.x,d.z),8)
def pumpkin(t,y,k):
    if FAR: lump(t,[-.77+(.22 if k%2 else -.18)+i for i in range(2)],y,.18,.13,'stem',.75); return lump(t,[-.5+i+(.22 if k%2 else -.18) for i in range(2)],y,.18,.22,'beak',.9)
    for i in range(2):
        x=-.5+i+(.22 if k%2 else -.18)+R.uniform(-.05,.05); r=R.uniform(.135,.175)
        leafy(t,(x-.27,y+.02,.06),.20,7,'stem',.55,.85,.5); leafy(t,(x+.26,y-.05,.06),.16,6,'stem',.55,.85,.5)
        t.soft=False; [t.solid((x+math.cos(TAU*q/6)*r*.46,y+math.sin(TAU*q/6)*r*.46,.07+r*.62),(r*.62,r*.62,r*.68),'beak',lambda d:.66+.34*max(0,d.z),dabs.ICO1) for q in range(6)]; t.soft=True
        t.limb([(x,y,.07+r*1.15),(x+.02,y,.07+r*1.5)],[.022,.016],'stem',6,.7)
for SUF,FAR in(('',False),('far_',True)): beds(SUF+'p_greens_0',cabbage); beds(SUF+'p_greens_1',carrot); beds(SUF+'p_greens_2',pumpkin)
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/garden.glb'),export_materials='NONE')
