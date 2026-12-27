"""What stands in the courtyards between homes, around meadows and over lanes (sim/courts.gd).
usage (repo root): python tools/blender/courts.py
Writes assets/models/courts.glb. One cell is 2 units, the front looks towards -Y (+Z in Godot)."""
import bpy, math, os, sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import dabs, house_kit; R=dabs.start(65); house_kit.R=R; from house_kit import *; R=house_kit.R
def box(h,x0,x1,y0,y1,z0,z1,color,light=1): h.block(((x0+x1)/2,(y0+y1)/2,z0),(x1-x0,y1-y0,z1-z0),color,0,light)
def leaves(h,c,r,n,colors=('leaf',),flat=1.0,size=.09,dark=.62):
    """a rounded bunch of painted leaves"""
    c=Vector(c); h.solid(c-Z*r*.1,(r*.72,r*.72,r*.62*flat),'leaf',lambda d:dark-.12+.16*d.z)
    for i in range(n): d=Vector((R.gauss(0,1),R.gauss(0,1),R.gauss(.25,.8))).normalized(); h.dab(c+Vector((d.x*r,d.y*r,d.z*r*.85*flat)),d+Vector((R.gauss(0,.3),R.gauss(0,.3),.2)),size*R.uniform(.8,1.25),size*R.uniform(.55,.8),R.choice(colors),dark+.05+.36*d.z,d+Z*.2,None,6,.25)
def stones_line(h,x0,x1,y,t=.34):
    """a low dry wall along X"""
    for row,(z,k) in enumerate(((0,.56),(t*.54,.50))):
        x=x0+(0 if row==0 else -.0)
        while x<x1-.04:
            w=min(R.uniform(.20,.40),x1-x); w=w if x1-x-w>.12 else x1-x; h.block((x+w/2,y+R.uniform(-.015,.015),z-.05*(row==0)),(w*.97,R.uniform(.19,.25)-.03*row,t*k+.05*(row==0)),R.choice(['stone','stone','slate','sand']),R.uniform(-.04,.04),R.uniform(.82,1.06)); x+=w
# --- long table with a runner, bread, bowls, mugs and candles; a bench on each long side
h=House('c_table')
for x in(-.62,.62): [h.bar((x-.20*s,-.24*s,0),(x+.0,.20*s,.50),.040,'timber',.95,5) for s in(-1,1)]
h.bar((-.62,0,.22),(.62,0,.22),.03,'timber',.8,4)
for i,y in enumerate((-.235,-.08,.08,.235)): box(h,-.92+R.uniform(0,.03),.92-R.uniform(0,.03),y-.076,y+.076,.50,.555,'plank',R.uniform(.92,1.08))
box(h,-.96,.96,-.10,.10,.556,.566,'cloth',1.05); [h.quad([Vector((x,-.10,.56)),Vector((x,.10,.56)),Vector((x,.09,.36)),Vector((x,-.09,.36))],'cloth',.95,Vector((x,0,.1)),.5) for x in(-.965,.965)]
for x,k in((-.62,0),(-.05,1),(.46,0)):
    if k: leaves(h,(x,0,.66),.10,26,('leaf','bloom','gold','plaster'),1,.05,.72); h.limb([(x,0,.56),(x,0,.63)],[.07,.09],'roof',8,1)
    else: h.solid((x,0,.61),(.13,.075,.055),'hay',lambda d:.80+.28*d.z,ICO2); [h.block((x+q,0,.655),(.012,.08,.012),'sand',.3,1.05) for q in(-.05,.0,.05)]
for x,y in((-.70,-.21),(-.22,-.20),(.26,-.22),(.74,-.19),(-.50,.21),(-.02,.20),(.44,.21),(.78,.19)): h.limb([(x,y,.555),(x,y,.60)],[.045,.068],R.choice(['roof','sand','shutter']),8,1.0); disc(h,x,y,.598,.052,R.choice(['gold','bloom','leaf']),.95,7)
for x,y in((-.36,.19),(.14,-.18),(.62,.2)): h.limb([(x,y,.555),(x,y,.665)],[.035,.038],'timber',7,1.1); disc(h,x,y,.668,.032,'plaster',1.1,6)
for x in(-.32,.22): h.limb([(x,0,.56),(x,0,.70)],[.018,.014],'plaster',6,1.1); h.solid((x,0,.725),(.013,.013,.026),'glass',lambda d:1.3)
for s in(-1,1):
    box(h,-.84,.84,s*.60-.10,s*.60+.10,.27,.32,'plank',.98); [box(h,x-.035,x+.035,s*.60-.085,s*.60+.085,0,.27,'timber',.85) for x in(-.66,.66)]
h.done()
# --- notice board under a small roof
h=House('c_board')
for x in(-.56,.56): h.bar((x,0,-.02),(x,0,1.34),.050,'timber',1.0,6); h.solid((x,0,.02),(.13,.12,.07),'stone',lambda d:.78+.26*d.z,ICO1,.12)
[box(h,-.54,.54,-.03,.03,.52+i*.17,.52+i*.17+.16,'plank',R.uniform(.80,.95)) for i in range(4)]
for x,z,w,t,c in((-.36,.98,.20,.24,'plaster'),(-.10,1.02,.17,.18,'sand'),(.17,.94,.22,.27,'plaster'),(.40,1.03,.15,.17,'gold'),(-.27,.66,.18,.18,'sand'),(.02,.66,.20,.22,'plaster'),(.33,.63,.17,.20,'cloth')):
    a=R.uniform(-.10,.10); p=lambda u,v:Vector((x+u*math.cos(a)-v*math.sin(a),-.045,z+u*math.sin(a)+v*math.cos(a))); h.quad([p(-w/2,-t/2),p(w/2,-t/2),p(w/2,t/2),p(-w/2,t/2)],c,1.06,Vector((0,-1,.1)),.4)
    for k in range(3): h.quad([p(-w*.34,t*(.22-.2*k)-.008)-Vector((0,.004,0)),p(w*(.32-.1*k),t*(.22-.2*k)-.008)-Vector((0,.004,0)),p(w*(.32-.1*k),t*(.22-.2*k)+.008)-Vector((0,.004,0)),p(-w*.34,t*(.22-.2*k)+.008)-Vector((0,.004,0))],'timber',.8,Vector((0,-1,.1)),.4)
    h.solid(p(0,t*.42)-Vector((0,.012,0)),.016,'iron')
h.gable(-.66,.66,-.05,.05,1.32,1.64,'x',.20,.06,.02,'roof','timber',(1,1),'timber')
h.bar((.56,0,1.08),(.56,-.26,1.12),.018,'iron'); h.block((.56,-.26,.86),(.13,.13,.17),'glass',0,1.2); h.block((.56,-.26,1.03),(.17,.17,.035),'iron'); h.block((.56,-.26,.835),(.15,.15,.03),'iron')
pot(h,-.80,-.10,.13,.20,'roof','bloom'); leaves(h,(.86,-.02,.16),.18,34,('leaf','bloom','plaster'),.8,.07); h.done()
# --- herb garden: a spiral of stones that climbs to the middle
h=House('c_herbs'); disc(h,0,0,.03,.98,'sand',.80,22); T=2.35
for i in range(40):
    t=i/39; a=TAU*T*t; r=.86*(1-t)**.75+.06; z=.06+.40*t; h.block((r*math.cos(a),r*math.sin(a),-.02),(.10+.06*(1-t),.16+.06*(1-t),z+.10),R.choice(['stone','stone','sand','slate']),a,R.uniform(.86,1.06))
for i in range(34):
    t=i/34; a=TAU*T*t+.2; r=max(.0,.86*(1-t)**.75-.13); z=.08+.38*t; x,y=r*math.cos(a),r*math.sin(a); h.solid((x,y,z-.02),(.17,.17,.07),'door',lambda d:.70,ICO1); k=i//5%4
    if k==0: [h.limb([(x+q*.05,y+w*.05,z),(x+q*.08,y+w*.08,z+.22)],[.010,.007],'leaf',4,.9) or [h.dab((x+q*.08,y+w*.08,z+.15+.05*n),(q,w,.6),.030,.028,'bloom' if n else 'magic' if False else 'shutter',1.0,None,None,5,.3) for n in range(3)] for q,w in((-1,0),(1,.4),(.1,-1),(.1,1))]
    elif k==1: leaves(h,(x,y,z+.06),.11,18,('leaf','plaster','gold'),.9,.05,.66)
    elif k==2: [h.dab((x+R.uniform(-.09,.09),y+R.uniform(-.09,.09),z+.05+R.uniform(0,.10)),(R.uniform(-.5,.5),R.uniform(-.5,.5),1),.07,.05,'leaf',R.uniform(.75,1.1),None,None,6,.25) for _ in range(9)]
    else: leaves(h,(x,y,z+.05),.10,14,('leaf','bloom','bloom'),.9,.05,.66)
leaves(h,(0,0,.62),.18,46,('leaf','leaf','plaster'),1.1,.06,.70)
for a in(.5,2.3,4.4): x,y=.60*math.cos(a),.60*math.sin(a); h.bar((x,y,.1),(x,y,.40),.012,'timber'); h.block((x,y,.38),(.14,.02,.09),'plank',R.uniform(-.4,.4),1.05)
[h.solid((1.02*math.cos(a),1.02*math.sin(a),.01),(.13,.12,.05),'stone',lambda d:.80+.24*d.z,ICO1,.12) for a in(.9,1.6,2.6,3.6,5.6)]; h.done()
# --- round bench under a big tree, roots and a lantern
h=House('c_treering'); n=12
for k in range(n):
    a,b=TAU*k/n,TAU*(k+1)/n; p=lambda r,t,z:Vector((r*math.cos(t),r*math.sin(t),z)); g=.012
    for r0,r1 in((.56,.70),(.715,.86)): l=R.uniform(.90,1.10); h.quad([p(r0,a+g,.35),p(r1,a+g,.35),p(r1,b-g,.35),p(r0,b-g,.35)],'plank',l,Z); h.quad([p(r1,a+g,.35),p(r1,b-g,.35),p(r1,b-g,.30),p(r1,a+g,.30)],'plank',l*.75,p(1,(a+b)/2,0)); h.quad([p(r0,a+g,.30),p(r1,a+g,.30),p(r1,b-g,.30),p(r0,b-g,.30)],'plank',.45,-Z)
    if k%2==0: h.bar(p(.80,a,0),p(.78,a,.31),.036,'timber',.95,5); h.bar(p(.60,a,0),p(.60,a,.31),.030,'timber',.8,5)
for k in range(7): a=TAU*k/7+.3; q=Vector((math.cos(a),math.sin(a),0)); h.limb([q*.16+Z*.42,q*.34+Z*.14,q*.52-Z*.02],[.13,.09,.03],'timber',6,.95)
[leaves(h,(.44*math.cos(a),.44*math.sin(a),.05),.10,12,('leaf','bloom','plaster'),.7,.05) for a in(.8,2.0,3.3,4.6,5.7)]; h.done()
# a lantern that hangs in the tree, its hook at the origin
h=House('c_lantern'); h.bar((0,0,0),(0,0,-.34),.008,'iron'); h.block((0,0,-.38),(.16,.16,.035),'iron'); h.block((0,0,-.57),(.12,.12,.19),'glass',0,1.2); h.block((0,0,-.60),(.15,.15,.03),'iron'); h.done()
# --- low wall of a meadow along X, a hurdle gate and a trough
for k in range(2): h=House('c_wall_%d'%k); stones_line(h,-1,1,0); [leaves(h,(x,-.16,.05),.12,14,('leaf','leaf','bloom','plaster'),.8,.055) for x in((-.6,.45),(.1,))[k]]; h.done()
h=House('c_corner'); h.block((0,0,-.05),(.34,.34,.52),'stone',.1,.98); h.block((0,0,.46),(.40,.40,.09),'sand',.1,1.06); h.done()
h=House('c_gate')
for x in(-.94,.94): h.block((x,0,-.05),(.26,.28,.62),'stone',0,.98); h.block((x,0,.56),(.32,.34,.08),'sand',0,1.06)
q=lambda u,z:Vector((-.80+1.50*u*math.cos(.95),-1.50*u*math.sin(.95),z))   # it stands ajar
for z in(.16,.32,.48): h.bar(q(0,z),q(1,z+.01),.026,'plank',1.05,5)
for u in(.02,.5,.98): h.bar(q(u,.04),q(u,.60),.030,'timber',.95,5)
h.bar(q(.05,.12),q(.95,.52),.022,'plank',.9,5); h.done()
h=House('c_trough'); [box(h,-.52,.52,s*.17-.03,s*.17+.03,.10,.34,'plank',.95) for s in(-1,1)]; [box(h,x-.03,x+.03,-.17,.17,.06,.36,'timber',.9) for x in(-.50,.50)]; box(h,-.49,.49,-.15,.15,.10,.12,'plank',.6); h.quad([Vector((-.48,-.15,.29)),Vector((.48,-.15,.29)),Vector((.48,.15,.29)),Vector((-.48,.15,.29))],'shutter',1.1,Z); [box(h,x-.05,x+.05,-.20,.20,0,.10,'timber',.8) for x in(-.36,.36)]; h.done()
# --- beside fields: a scarecrow and a wagon of hay
h=House('c_scarecrow'); h.bar((0,0,0),(0,0,1.30),.035,'timber'); h.bar((-.52,0,.98),(.52,0,1.02),.026,'timber'); h.block((0,0,.62),(.34,.20,.40),'cloth',.05,1.0)
for s in(-1,1):
    h.cloth((s*.14,-.02,1.06),(s*.46,-.02,1.05),.20,'cloth',.05,.96,(0,-1,.2),3); [h.limb([(s*.50,0,1.01),(s*(.58+.03*i),(i-1)*.05,.93-.03*i)],[.012,.006],'hay',4,1.0) for i in range(3)]; [h.limb([(s*.08,0,.63),(s*(.09+.03*i),(i-1)*.05,.42)],[.014,.008],'hay',4,.95) for i in range(3)]
h.solid((0,0,1.22),(.135,.13,.145),'sand',lambda d:.82+.22*d.z,ICO2); [h.solid((x,-.125,1.25),.016,'iron') for x in(-.05,.05)]; h.bar((-.05,-.128,1.165),(.05,-.128,1.17),.008,'iron')
h.limb([(0,0,1.29),(0,0,1.31)],[.26,.25],'hay',10,.95); h.limb([(0,0,1.31),(.02,.02,1.50)],[.15,.07],'hay',9,1.05); h.limb([(0,0,1.315),(0,0,1.345)],[.158,.15],'cloth',9,1.0); h.solid((.40,-.02,1.09),(.06,.10,.055),'iron',lambda d:.9,ICO1); h.solid((.40,-.12,1.14),(.045,.045,.045),'iron',lambda d:1.0,ICO1); h.limb([(.40,-.155,1.14),(.40,-.20,1.13)],[.014,.004],'gold',4); h.done()
h=House('c_haycart'); box(h,-.42,.42,-.70,.62,.42,.48,'plank',.95)
for s in(-1,1):
    for y in(-.42,.36):
        c=Vector((s*.52,y,.30)); m=12; [h.bar(c+Vector((0,.28*math.cos(TAU*k/m),.28*math.sin(TAU*k/m))),c+Vector((0,.28*math.cos(TAU*(k+1)/m),.28*math.sin(TAU*(k+1)/m))),.030,'timber',1.0,4) for k in range(m)]; [h.bar(c,c+Vector((0,.27*math.cos(TAU*k/6),.27*math.sin(TAU*k/6))),.016,'plank',1.0,4) for k in range(6)]; h.solid(c,(.05,.055,.055),'iron')
    for i in range(5): h.bar((s*.42,-.62+i*.29,.46),(s*.54,-.62+i*.29,.86),.020,'timber',1.0,4)
    h.bar((s*.54,-.72,.84),(s*.54,.64,.84),.024,'plank',1.0,4)
[h.bar((x,-.70,.46),(x*.5,-1.32,.10),.028,'timber',.95,5) for x in(-.22,.22)]
h.solid((0,-.02,.82),(.50,.62,.40),'hay',lambda d:.66+.30*d.z,ICO2,.08)
for i in range(120): d=Vector((R.gauss(0,1),R.gauss(0,1),R.gauss(.4,.7))).normalized(); h.dab(Vector((d.x*.52,-.02+d.y*.64,.82+d.z*.42)),d+Vector((0,0,-.3)),.030,.13,R.choice(['hay','hay','gold']),.78+.28*d.z,d,None,5,.1)
h.bar((.18,.1,1.0),(.34,.25,1.62),.016,'timber',1.1,5); [h.bar((.34+x,.25,1.62),(.36+x*1.1,.27,1.80),.008,'iron') for x in(-.05,0,.05)]; h.done()
# --- beside rock: an open air hearth with an anvil
h=House('c_hearth'); h.stone_box(-.46,.46,-.06,.52,0,.46,'stone',5); box(h,-.50,.50,-.10,.56,.46,.54,'sand',1.0); h.solid((0,.20,.54),(.30,.20,.07),'iron',lambda d:.7,ICO2,.2)
for i in range(16): a=R.random()*TAU; r=.22*math.sqrt(R.random()); h.solid((r*math.cos(a),.20+.7*r*math.sin(a),.60+R.uniform(-.01,.02)),R.uniform(.030,.050),R.choice(['glass','glass','gold','iron']),lambda d:1.15,ICO1,.2)
[h.bar((x,y,.54),(x*.9,y*.98+.02,1.42),.035,'timber',.95,5) for x,y in((-.44,.48),(.44,.48),(-.44,-.04),(.44,-.04))]
h.gable(-.52,.52,-.14,.58,1.40,1.78,'x',.12,.08,.02,'slate','timber',(1,1),'timber'); h.stone_box(-.13,.13,.42,.66,.5,2.0,'stone',3); box(h,-.17,.17,.38,.70,2.0,2.07,'sand')
h.limb([(-.12,-.62,0),(-.12,-.62,.30)],[.17,.15],'timber',9,.95); box(h,-.20,-.04,-.70,-.54,.30,.36,'iron',.9); box(h,-.30,.08,-.69,-.55,.42,.50,'iron',1.15); box(h,-.17,-.07,-.67,-.57,.36,.42,'iron',.8); h.limb([(-.30,-.62,.46),(-.44,-.62,.475)],[.055,.010],'iron',6,1.15); h.bar((.0,-.64,.53),(.20,-.72,.55),.016,'timber'); h.block((-.03,-.63,.50),(.06,.11,.06),'iron',.3,1.2)
h.barrel(.62,-.42,.17,.38); disc(h,.62,-.42,.36,.14,'shutter',1.1,10); [h.bar((-.62+i*.04,.10+i*.05,0),(-.52+i*.03,.12+i*.04,.92),.014,'iron',1.1) for i in range(4)]; h.done()
# --- beside water: fish that dry on a rack, a net and baskets
h=House('c_nets')
for x in(-.78,.78): [h.bar((x,-.26*s,0),(x,0.04*s,1.12),.030,'timber',.98,5) for s in(-1,1)]
for z,y in((1.06,0),(.72,-.10),(.72,.10)): h.bar((-.90,y,z),(.90,y,z),.020,'plank',1.0,5)
for i in range(9):
    x=-.66+i*.165; z,y=((.72,-.10),(1.06,0))[i%2]; h.solid((x,y,z-.15),(.022,.045,.115),R.choice(['slate','stone','shutter']),lambda d:.95+.2*d.z,ICO2); h.face([(x,y,z-.24),(x,y-.045,z-.32),(x,y+.045,z-.32)],'slate',.9,Vector((1,0,0)))
for i in range(9):   # a net over the end
    u=i/8; a=Vector((.80,-.30+.6*u,.98-.16*math.sin(math.pi*u))); b=Vector((1.02+.06*math.sin(i),-.36+.72*u,.04)); h.bar(a,b,.007,'sand',1.1); c=Vector((.80+.03*i,-.33,.95-.11*i)); d=Vector((.80+.03*i,.33,.95-.11*i)); h.bar(c,d,.007,'sand',1.1)
[h.solid((1.0,-.30+.2*i,.05),.045,'cloth',lambda d:1.0,ICO1) for i in range(4)]
for x,y,r in((-.35,-.50,.17),(.10,-.56,.14)): h.limb([(x,y,0),(x,y,r*1.2)],[r*.78,r],'hay',9,.85); [h.solid((x+R.uniform(-.7,.7)*r,y+R.uniform(-.7,.7)*r,r*1.2),(.030,.075,.028),R.choice(['slate','stone','shutter']),lambda d:1.0,ICO1,0) for _ in range(6)]
h.done()
# --- over a lane, from wall to wall along X with thin poles at the sides
def poles(h,t): [h.bar((x,0,0),(x*1.02,0,t),.032,'timber',.98,6) for x in(-1.0,1.0)]; [h.solid((x*1.02,0,t+.02),.045,'gold') for x in(-1.0,1.0)]
h=House('c_wash'); poles(h,2.16); h.bar((-1.0,0,2.10),(1.0,0,2.10),.008,'iron'); u=-.88
while u<.72: w=R.uniform(.22,.36); h.cloth((u,0,2.10),(min(u+w,.92),0,2.10),R.uniform(.36,.58),R.choice(['plaster','plaster','sand','shutter','bloom']),.0,1.03,(0,-1,.1),3); u+=w+.07
h.done()
h=House('c_flags'); poles(h,2.30); n=10; f=lambda t:Vector((-1+2*t,0,2.26-.24*math.sin(math.pi*t))); [h.bar(f(i/n),f((i+1)/n),.008,'iron') for i in range(n)]
for i in range(n): m=f((i+.5)/n); h.face([m+Vector((-.085,0,0)),m+Vector((.085,0,0)),m-Z*.21],['cloth','gold','shutter','plaster','leaf'][i%5],1.04,Vector((0,-1,.1)),[.1,.1,.9],1)
h.done()
h=House('c_vines')   # an arch of roses
for y in(-.16,.16):
    p=[Vector((-1.0,y,0)),Vector((-1.0,y,1.35))]+[Vector((-math.cos(math.pi*k/8),y,1.35+.72*math.sin(math.pi*k/8))) for k in range(1,8)]+[Vector((1.0,y,1.35)),Vector((1.0,y,0))]; [h.bar(a,b,.026,'timber',.95,5) for a,b in zip(p,p[1:])]
for k in range(26):
    t=k/25; L=1.35+.86*math.pi+1.35; u=t*L
    if u<1.35: c=Vector((-1.0,0,u))
    elif u<L-1.35: a=(u-1.35)/.86; c=Vector((-math.cos(a),0,1.35+.72*math.sin(a)))
    else: c=Vector((1.0,0,L-u))
    if c.z<.12: c.z=.12
    leaves(h,c,R.uniform(.15,.21),19,('leaf','leaf','leaf','bloom','plaster') if k%3 else ('leaf','leaf','bloom'),.9,.075,.60)
h.done()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/courts.glb'),export_materials='NONE')
