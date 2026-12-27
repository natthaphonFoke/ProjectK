"""Little scenes for the pictures on the build cards (tools/ui/render_pictures.gd takes the photographs).
usage (repo root): python tools/blender/signs.py
Writes tools/ui/signs.glb. The round piece of land has radius 1, its top is z=0, the front looks towards -Y."""
import bpy, math, os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import dabs, house_kit; R=dabs.start(77); house_kit.R=R; from house_kit import *; R=house_kit.R
def box(h,x0,x1,y0,y1,z0,z1,color,light=1): h.block(((x0+x1)/2,(y0+y1)/2,z0),(x1-x0,y1-y0,z1-z0),color,0,light)
def blades(h,n,inside=lambda x,y:True,r=1.0,z=lambda x,y:0.0,colors=('leaf',)):
    for i in range(n):
        a,q=R.uniform(0,TAU),math.sqrt(R.uniform(0,1))*r; x,y=q*math.cos(a),q*math.sin(a)
        if inside(x,y): h.dab((x,y,z(x,y)+.02),(R.uniform(-.35,.35),R.uniform(-.75,-.1),1),.075,.045,R.choice(colors),R.uniform(.98,1.35),None,None,6,.25)
def land(h,hole=None):
    """a slice of meadow with earth under it"""
    n=30; rim=[1+.035*math.sin(k*2.1)+.025*math.sin(k*3.7) for k in range(n)]; p=lambda k,r,z:Vector((r*rim[k%n]*math.cos(TAU*k/n),r*rim[k%n]*math.sin(TAU*k/n),z))
    for k in range(n):
        o=Vector((math.cos(TAU*(k+.5)/n),math.sin(TAU*(k+.5)/n),0)); h.quad([p(k,1,0),p(k+1,1,0),p(k+1,.96,-.10),p(k,.96,-.10)],'leaf',.80,o); h.quad([p(k,.96,-.10),p(k+1,.96,-.10),p(k+1,.80,-.30),p(k,.80,-.30)],'plank',R.uniform(.52,.66),o)
        if hole: h.quad([p(k,1,0),p(k+1,1,0),hole(k+1),hole(k)],'leaf',1.0,Z)
        else: h.quad([p(k,1,0),p(k+1,1,0),Vector((0,0,0)),Vector((0,0,0))],'leaf',1.0,Z)
        if k%2==0: h.dab(p(k,1.0,-.05),o+Z*.2,.10,.07,'leaf',R.uniform(.8,1.0),-Z,None,6,.25)
def shovel(h,foot,lean):
    f=Vector(foot); d=Vector(lean).normalized(); s=d.cross(Vector((0,1,0))).normalized(); h.bar(f+d*.26,f+d*.98,.030,'plank',1.1,6); h.bar(f+d*.98-s*.13,f+d*.98+s*.13,.032,'timber',1,6); o=s.cross(d)
    if o.y>0:o=-o
    h.quad([f+d*.32-s*.13,f+d*.32+s*.13,f+s*.12,f-s*.12],'iron',1.7,o,.8); h.quad([f+s*.12,f-s*.12,f-d*.14,f-d*.14],'iron',1.5,o,.8); h.quad([f+d*.32+s*.13-o*.02,f+d*.32-s*.13-o*.02,f-s*.12-o*.02,f+s*.12-o*.02],'iron',1.1,-o,.8)
def tool(h,foot,lean,kind):
    f=Vector(foot); d=Vector(lean).normalized(); s=d.cross(Vector((0,1,0))).normalized(); t=f+d*.92; h.bar(f,t+d*.05,.036,'plank',1.12,6)
    if kind=='hammer': h.bar(t-s*.26,t+s*.26,.135,'stone',.95,8); h.bar(t-s*.29,t-s*.24,.145,'iron',1.5,8); h.bar(t+s*.24,t+s*.29,.145,'iron',1.5,8)
    elif kind=='axe':
        o=s.cross(d); [h.quad([t+s*.02+d*.09+o*e,t+s*.02-d*.09+o*e,t+s*.30-d*.20+o*e*.2,t+s*.30+d*.17+o*e*.2],'iron',1.75,o*e,.8) for e in(.035,-.035)]; h.bar(t-s*.09,t+s*.05,.075,'iron',1.2,6)
    else: pts=[t+s*x-d*(.9*x*x) for x in(-.42,-.22,0,.22,.42)]; h.limb(pts,[.012,.045,.060,.045,.012],'iron',7,1.55)
# --- bare meadow for the houses
h=House('d_land'); land(h); blades(h,190); h.done()
# --- a road through the grass
h=House('d_road'); land(h); mid=lambda t:Vector((-.95+1.9*t,-.42+.62*t+.26*math.sin(t*5.2),0)); path=lambda x,y:min((Vector((x,y,0))-mid(t/24)).length for t in range(25))
for t in range(24): a,b=mid(t/24),mid((t+1)/24); d=(b-a).normalized(); s=Vector((-d.y,d.x,0))*.30; h.quad([a-s+Z*.008,a+s+Z*.008,b+s+Z*.008,b-s+Z*.008],'sand',.80,Z)
for t in range(17):
    c=mid((t+.5)/17); d=(mid((t+1)/17)-mid(t/17)).normalized(); s=Vector((-d.y,d.x,0))
    for k in(-1,0,1): h.solid(c+s*(k*.185+R.uniform(-.02,.02))+d*(.05*(k%2))+Z*.018,(R.uniform(.062,.078),R.uniform(.058,.072),.034),R.choice(['stone','stone','slate','sand']),lambda q:.94+.24*q.z,ICO1,.12)
blades(h,230,lambda x,y:path(x,y)>.36); h.done()
# --- pull down: a broken wall and a hammer
h=House('d_demolish'); land(h); blades(h,150,lambda x,y:abs(y-.15)>.2 or abs(x)>.8)
for row in range(4):
    x=-.80+.02*(row%2)
    while x<(.42,.26,-.08,-.36)[row]: w=R.uniform(.20,.30); h.block((x+w/2,.18+R.uniform(-.02,.02),row*.17-.02),(w*.96,.24,.165),R.choice(['stone','sand','slate','stone']),R.uniform(-.05,.05),R.uniform(.88,1.12)); x+=w
for x,y,q in((.55,.10,.13),(.74,-.12,.10),(.40,-.20,.11),(.62,-.34,.08),(.16,-.24,.09),(-.10,-.34,.07)): h.block((x,y,-.01),(q*1.7,q*1.5,q*1.25),R.choice(['stone','sand','slate']),R.uniform(0,3),R.uniform(.9,1.1))
tool(h,(.72,-.42,.06),(-.52,.10,.95),'hammer'); h.done()
# --- raise and lower the land
def terrace(h,cx,cy,r,z0,z1,n=22):
    e=[1+.07*math.sin(k*1.9+cx)+.05*math.sin(k*3.1) for k in range(n)]; p=lambda k,q,z:Vector((cx+q*r*e[k%n]*math.cos(TAU*k/n),cy+q*r*e[k%n]*math.sin(TAU*k/n),z))
    for k in range(n):
        o=Vector((math.cos(TAU*(k+.5)/n),math.sin(TAU*(k+.5)/n),0)); h.quad([p(k,1.06,z0),p(k+1,1.06,z0),p(k+1,.98,z1),p(k,.98,z1)],'stone',R.uniform(.66,.86),o); h.quad([p(k,1.02,z1),p(k+1,1.02,z1),Vector((cx,cy,z1)),Vector((cx,cy,z1))],'leaf',1.05,Z)
        if k%2: h.block(p(k,1.05,z0),(.17,.15,(z1-z0)*R.uniform(.45,.85)),R.choice(['stone','slate','sand']),TAU*k/n,R.uniform(.85,1.05))
        h.dab(p(k,1.02,z1-.02),o+Z*.4,.12,.08,'leaf',R.uniform(.9,1.15),-Z,None,6,.25)
h=House('d_raise'); land(h); blades(h,110,lambda x,y:(x-.02)**2+(y-.12)**2>.55); terrace(h,.02,.12,.70,0,.30); terrace(h,.10,.22,.44,.30,.60); blades(h,90,lambda x,y:.2<(x-.1)**2+(y-.22)**2 and (x-.02)**2+(y-.12)**2<.42,1.0,lambda x,y:.30); blades(h,60,lambda x,y:(x-.1)**2+(y-.22)**2<.16,1.0,lambda x,y:.60); h.done()
h=House('d_lower'); land(h); blades(h,110,lambda x,y:x*x+y*y>.62); disc(h,0,0,.012,.80,'plank',.74,22); terrace(h,-.42,.34,.40,0,.30); blades(h,50,lambda x,y:(x+.42)**2+(y-.34)**2<.14,1.0,lambda x,y:.30)
for i in range(26): a,q=R.uniform(0,TAU),R.uniform(.1,.74); h.dab((q*math.cos(a),q*math.sin(a),.025),(0,-.2,1),.10,.07,R.choice(['plank','sand','timber']),R.uniform(.8,1.1),None,None,6,.25)
for x,y,q in((.34,.22,.10),(.12,-.36,.08),(-.30,-.28,.07)): h.block((x,y,0),(q*1.6,q*1.4,q),'stone',R.uniform(0,3))
shovel(h,(.36,-.18,.12),(.30,.18,.95)); h.done()
# --- dig and fill water
def pool(h,r,cy=0):
    disc(h,0,cy,.012,r*1.13,'sand',.92,24); disc(h,0,cy,.022,r,'shutter',1.05,24); [h.dab((R.uniform(-.6,.6)*r,cy+R.uniform(-.7,.7)*r,.030),Z,.16,.025,'glass' if False else 'plaster',1.1,Vector((1,0,0)),None,6,.2) for _ in range(7)]
h=House('d_dig'); land(h); blades(h,150,lambda x,y:x*x+y*y>.52); pool(h,.60); [h.block((.66*math.cos(a),.66*math.sin(a),-.02),(.16,.13,.10),R.choice(['stone','slate','sand']),a,1.0) for a in(.4,1.1,1.8,2.6,3.5,4.1,5.0,5.8)]; shovel(h,(.52,-.44,.10),(.34,.16,.95)); h.solid((-.62,-.44,.03),(.27,.20,.17),'plank',lambda d:.72+.24*d.z,ICO2,.1); h.done()
h=House('d_fill'); land(h); blades(h,130,lambda x,y:x*x+y*y>.56); pool(h,.62); h.solid((.20,.12,.0),(.50,.42,.24),'plank',lambda d:.72+.26*d.z,ICO2,.1); [h.dab((.20+R.uniform(-.34,.34),.12+R.uniform(-.28,.28),.17+R.uniform(0,.06)),(R.uniform(-.3,.3),R.uniform(-.6,.1),1),.10,.07,R.choice(['plank','sand']),R.uniform(.85,1.1),None,None,6,.25) for _ in range(16)]; shovel(h,(.26,.02,.30),(.32,.14,.95)); h.done()
# --- an axe in a stump and a pickaxe on a rock, for the work areas
h=House('d_axe'); h.limb([(0,0,0),(0,0,.30)],[.24,.20],'timber',9,1.0); disc(h,0,0,.302,.195,'sand',1.0,10); disc(h,0,0,.306,.10,'plank',1.0,8); tool(h,(.52,-.10,.86),(-.62,.10,-.60),'axe'); h.done()
h=House('d_pick'); tool(h,(.30,-.16,.02),(-.40,.12,.95),'pick'); h.done()
# --- the paint brush that calls homes, a stroke of colour under it
h=House('d_brush'); f=Vector((.62,-.46,.10)); d=Vector((.42,.10,.95)).normalized(); h.limb([f+d*.34,f+d*.62,f+d*1.15],[.075,.050,.030],'plank',8,1.15); h.limb([f+d*.20,f+d*.36],[.105,.085],'iron',9,1.6); h.limb([f-d*.10,f+d*.04,f+d*.21],[.012,.10,.105],'cloth',9,1.1)
for i in range(15): t=i/14; h.solid((-.72+1.36*t,-.50+.05*math.sin(t*9),.015),(.13,.11+.03*math.sin(t*7),.022),'cloth',lambda q:1.02,ICO1)
h.done()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('tools/ui/signs.glb'),export_materials='NONE')
