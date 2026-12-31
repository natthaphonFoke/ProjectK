"""Plants, animals, boats and marks for the painted look, built from flat dabs of paint. No textures.
usage (repo root): python tools/blender/painted.py
Writes assets/models/painted.glb. UV x picks a colour (COLORS; 0 is the colour of the instance), UV y is painted light, 1 is full.
Second UV map: x = random number of the dab, y = what moves (0 leaf or body, .22 leg, .24 head, .5 wing, 1 cloth)."""
import bpy, bmesh, math, random, os
from mathutils import Vector, Matrix, noise
import sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import dabs; from dabs import *
COLORS=['tint','bark','birch','rose','gold','white','dark','wood','beak','comb','sail','red','stem','snow','face','brown']
R=dabs.start(5); Shape.colors=COLORS
Q=random.Random(8)   # things added later draw their own numbers, so that the older shapes stay as they were
FAR=False
def puff(t,c,r,count,size,mid,tall,squash=.88,color='tint',lift=0):
    """a ball of leaves: a dim inside and big strokes over it that catch the light from above"""
    c=Vector(c); shade=lambda p:max(.05,min(1,.50+.42*((p.z-mid.z)/tall)+.28*((p.z-c.z)/r)+lift)); count,size=(int(count*.50),size*1.40) if FAR else (int(count*3.0),size*.74)
    t.solid(c,(r*.76,r*.76,r*.76*squash),color,lambda d:shade(c+d*r)*.70,ICO1,.16)
    for k in range(count):
        z=1-1.8*(k+.5)/count; a=k*2.39996+R.random()*.8; q=math.sqrt(max(0,1-z*z)); d=Vector((q*math.cos(a),q*math.sin(a),z)); p=c+Vector((d.x,d.y,d.z*squash))*r*R.uniform(.84,1.08)
        w=(d+Vector((R.gauss(0,.35),R.gauss(0,.35),R.gauss(0,.35)))).normalized(); l=max(0,min(1,shade(p)+R.gauss(0,.10))); n=(d*.6+(p-mid).normalized()*.7+Vector((0,0,.45)))
        g=R.uniform(.80,1.25); t.facing_dab(p,size*g*.92,size*g*R.uniform(.62,.86),color,round(l*6)/6,n)
def hang(t,c,r,fruit,mid):
    """round fruit all over a puff, a darker side below and a light spot above. moves .12 is fruit, gone in winter"""
    kept=R.getstate(); n=7 if FAR else 13; big=.150 if FAR else .098; spin=Q.random()*TAU
    for k in range(n):
        z=.72-1.45*(k+.5)/n; a=spin+k*2.39996+Q.uniform(-.3,.3); q=math.sqrt(max(0,1-z*z)); d=Vector((q*math.cos(a),q*math.sin(a),z)); p=Vector(c)+Vector((d.x,d.y,d.z*.88))*r*Q.uniform(1.06,1.16)
        if (p-mid).normalized().dot(d)<-.2: continue
        s=big*Q.uniform(.85,1.15); n2=d*.6+Vector((0,0,.5)); t.facing_dab(p,s,s,fruit,Q.choice([.62,.75,.88]),n2,moves=.12)
        if not FAR: t.facing_dab(p+d*.035+Vector((0,0,s*.30)),s*.42,s*.36,fruit,1.0,n2,moves=.12)
    R.setstate(kept)
def tree(name,puffs,trunk,color='bark',count=44,size=.21,fruit=None):
    t=Shape(name); mid=Vector((0,0,sum(p[0][2] for p in puffs)/len(puffs))); tall=max(p[0][2]+p[1] for p in puffs)-mid.z
    t.limb(*trunk,color,7,.55)
    for c,r in puffs:
        if abs(c[0])+abs(c[1])>.3: t.limb([(0,0,c[2]-r*1.1),(c[0]*.6,c[1]*.6,c[2]-r*.5),(c[0],c[1],c[2])],[.07,.05,.03],color,5,.45)
        puff(t,c,r,int(count*r/.7),size,mid,tall)
        if fruit:
            for i in range(4): d=Vector((R.gauss(0,1),R.gauss(0,1),R.gauss(.2,.7))).normalized(); t.dab(Vector(c)+d*r*1.08,d,.07,.06,fruit,.95)
            hang(t,c,r,fruit,mid)
    t.done()
# every tree twice: 'far_' has few big strokes and also throws the shadows
for SUF,FAR in(('',False),('far_',True)):
    tree(SUF+'p_round',[((0,.05,2.95),.80),((.80,.1,2.35),.68),((-.78,-.12,2.45),.70),((.25,-.72,2.2),.62),((-.2,.75,2.25),.64)],([(0,0,-.1),(0,0,.12),(.03,0,.9),(0,.02,2.0)],[.30,.20,.14,.10]))
    tree(SUF+'p_oval',[((0,0,3.05),.62),((.3,.1,2.45),.66),((-.32,-.08,2.3),.66),((.05,-.30,1.75),.60),((0,.34,1.80),.58)],([(0,0,-.1),(0,0,.1),(-.03,0,1.0),(0,0,1.8)],[.22,.14,.10,.07]))
    tree(SUF+'p_fruit',[((0,0,2.35),.72),((.55,.1,1.85),.55),((-.55,-.1,1.9),.56),((.05,-.55,1.75),.50)],([(0,0,-.1),(0,0,.1),(.05,0,.7),(0,0,1.6)],[.22,.14,.11,.08]),fruit='red')
    tree(SUF+'p_birch',[((.05,0,3.35),.42),((.25,.1,2.8),.48),((-.25,-.06,2.6),.48),((.1,-.22,2.1),.44),((-.06,.24,2.0),.42)],([(0,0,-.1),(0,0,.1),(.03,0,1.4),(0,0,3.0)],[.13,.09,.07,.03]),'birch',40,.17)
    # tall blue-green column
    # a fir: rings of drooping sprays, light at their tips and dark where they meet the trunk
    t=Shape(SUF+'p_spire'); h=4.5; t.limb([(0,0,-.1),(0,0,.15),(0,0,h*.8)],[.20,.13,.04],'bark',6,.5); rows=9 if FAR else 15
    for i in range(rows):
        f=i/(rows-1); z=.62+(h-.72)*f; r=(1.02*(1-f)**.85+.07)*R.uniform(.90,1.08); m=max(4,int((7 if FAR else 18)*r+6)); big=1.5 if FAR else 1
        for ring,(q,drop,l) in enumerate(((.42,.10,.16),(.72,.02,.46),(1.0,-.10,.82))):
            for k in range(max(3,int(m*(.5,.8,1.0)[ring]))):
                a=TAU*(k+R.random()*.7)/max(3,int(m*(.5,.8,1.0)[ring]))+i; d=Vector((math.cos(a),math.sin(a),0)); s=(.13+.10*r)*big*R.uniform(.85,1.2); p=d*r*q*R.uniform(.88,1.12)+Vector((0,0,z+drop*(.5+r)+R.uniform(-.05,.05)))
                t.facing_dab(p,s*(.66 if FAR else .52),s*(1.02 if FAR else .84),'tint',round(max(.04,min(1,l+.18*f+R.gauss(0,.09)))*6)/6,d*.8+Vector((0,0,.6)),True)
    t.round_dab((0,0,h+.02),(0,-1,.2),.05*(1.6 if FAR else 1),.22,'tint',.9,(0,0,1),0); t.done()
    for name,h,w,k in(('p_column',5.0,.72,9),):
        t=Shape(SUF+name); t.limb([(0,0,-.1),(0,0,.15),(0,0,h*.8)],[.20,.13,.05],'bark',6,.5); mid=Vector((0,0,h*.55))
        for i in range(k):
            f=i/(k-1); r=w*(1-f)**.62*(.9+.2*R.random())+.17 if name=='p_spire' else w*math.sqrt(max(.06,1-(f*1.7-.75)**2 if f>.44 else 1-(.75-f*1.7)**2*.5))*R.uniform(.88,1.05); z=.75+(h-.95)*f; a=i*2.4
            puff(t,(.14*math.cos(a)*(1-f),.14*math.sin(a)*(1-f),z),r,int(46*r/.7)+6,.20,mid,h*.55,.95)
        t.done()
FAR=False
t=Shape('p_bush'); m=Vector((0,0,.35))
for c,r in(((0,0,.36),.44),((.36,.08,.26),.30),((-.34,-.05,.28),.32)): puff(t,c,r,30,.13,m,.45)
t.done()
t=Shape('p_blossom_bush')
for c,r in(((0,0,.40),.46),((.38,.1,.28),.32),((-.34,.0,.32),.34),((.05,-.3,.26),.30)):
    puff(t,c,r,26,.13,m,.45)
    for i in range(16): d=Vector((R.gauss(0,1),R.gauss(0,1),R.gauss(.5,.7))).normalized(); t.dab(Vector(c)+d*r*1.08,d,.075,.06,R.choice(['rose','rose','gold','white']),R.uniform(.8,1))
t.done()
# grass that fills one cell (2 x 2 units) and flowers
def blade(t,x,y,h,w,lean,turn,color='tint'):
    d=Vector((math.cos(turn),math.sin(turn),0)); o=Vector((x,y,0)); f=Vector((-d.y,d.x,0))*lean; up=[(0,0,-.04,1),(.5,.25,.52,.86),(1,1,1,.16)]; q=[(o+f*b+Vector((0,0,h*z)),w*k) for _,b,z,k in up]; r=R.random()
    (p,a),(m,b),(e,_)=q; t.face([p-d*a,p+d*a,m+d*b,m-d*b],color,[0,0,.5,.5],(0,0,1),r); t.face([m-d*b,m+d*b,e],color,[.5,.5,1],(0,0,1),r)
for name,count,lo,hi in(('p_grass',182,.24,.52),('p_grass_tall',182,.40,.84),('far_p_grass',62,.26,.50),('far_p_grass_tall',62,.44,.80)):
    t=Shape(name); side=math.ceil(math.sqrt(count))
    for i in range(count): blade(t,(i%side+R.random())/side*2-1,(i//side+R.random())/side*2-1,R.uniform(lo,hi),R.uniform(.020,.036)*(1.9 if name[0]=='f' else 1),R.uniform(-.16,.16),R.gauss(0,.9))
    t.done()
def flowers(name,count,spread,make):
    t=Shape(name)
    for i in range(count):
        a=R.random()*TAU; q=spread*math.sqrt(R.random()); make(t,q*math.cos(a),q*math.sin(a))
    t.done()
def spike(t,x,y):
    h=R.uniform(.48,.80); lean=Vector((R.gauss(0,.06),R.gauss(0,.06),0)); blade(t,x,y,h*.8,.012,.02,R.random()*TAU,'stem')
    for i in range(7): f=i/6; p=Vector((x,y,h*(.58+.42*f)))+lean*f; a=i*2.4; r=.042*(1-.55*f); t.dab(p+Vector((math.cos(a),math.sin(a),0))*r*.4,(math.cos(a),math.sin(a),.25),r,.050,'tint',R.choice([.7,.85,1]),(0,0,1),0,5)
def cup(t,x,y):
    h=R.uniform(.26,.50); blade(t,x,y,h,.011,.02,R.random()*TAU,'stem')
    for i in range(3): a=i*2.1+R.random(); t.dab((x+.02*math.cos(a),y+.02*math.sin(a),h+.01*i),(math.cos(a)*.6,math.sin(a)*.6,1),.060,.048,'tint',R.choice([.8,1,1]),(0,0,1),None,5)
flowers('p_lavender',17,.72,spike); flowers('p_poppies',13,.80,cup)
t=Shape('p_wheat')
for i in range(9):
    x,y=R.uniform(-.24,.24),R.uniform(-.24,.24); q=R.uniform(.46,.62); a=R.random()*TAU; blade(t,x,y,q,.016,R.uniform(-.06,.06),a)
    for k in range(4): b=a+k*2.0; t.dab((x+.02*math.cos(b),y+.02*math.sin(b),q*(.74+.09*k)),(math.cos(b),math.sin(b),.3),.028,.050,'tint',R.uniform(.82,1),(0,0,1),0,5)
t.done()
# animals look towards -Y, and they are round
Shape.soft=True
def legs(t,xs,ys,h,r,color):
    t.hip=h; t.part=dabs.LEG; [t.limb([(x,y,h),(x,y,0)],[r*1.15,r],color,6,.7) for x in xs for y in ys]; t.part=0
belly=lambda d:.62+.38*max(0,min(1,d.z*.8+.6))
t=Shape('p_sheep'); legs(t,(-.12,.12),(-.17,.17),.24,.036,'dark'); t.solid((0,.02,.40),(.23,.31,.21),'snow',belly,ICO2,.12)
for k in range(46): z=1-1.7*(k+.5)/46; a=k*2.4; q=math.sqrt(1-z*z); d=Vector((q*math.cos(a),q*math.sin(a),z)); t.dab(Vector((0,.02,.40))+Vector((d.x*.235,d.y*.32,d.z*.215)),d,.075,.06,'snow',belly(d)*R.uniform(.9,1.04))
t.solid((0,-.36,.50),(.085,.13,.10),'face',belly,ICO2); t.solid((0,-.30,.59),(.10,.10,.07),'snow',belly,ICO1)
for x in(-1,1): t.solid((x*.12,-.31,.52),(.06,.03,.026),'face',belly); t.solid((x*.062,-.44,.53),(.014,.014,.018),'white')
t.done()
t=Shape('p_cow'); [(t.limb([(x,y,.40),(x*1.02,y,.18),(x,y,.05)],[.075,.050,.043],'brown',8,.72),t.limb([(x,y,.06),(x,y,0)],[.046,.052],'dark',8,.9)) for x in(-.15,.15) for y in(-.28,.28)]; t.solid((0,.02,.55),(.25,.46,.24),'brown',belly,ICO2,.08)
for c,r in(((.20,.10,.62),(.09,.17,.13)),((-.19,-.12,.60),(.10,.14,.14)),((0,.32,.66),(.16,.12,.14))): t.solid(c,r,'white',belly,ICO1,.2)
t.solid((0,-.56,.72),(.13,.19,.15),'brown',belly,ICO2); t.solid((0,-.71,.67),(.105,.09,.085),'white',belly,ICO2); t.solid((0,-.60,.80),(.045,.12,.09),'white',belly)
for x in(-1,1): t.solid((x*.18,-.50,.80),(.085,.03,.045),'brown',belly); t.limb([(x*.08,-.52,.85),(x*.13,-.53,.93),(x*.11,-.55,.98)],[.022,.016,.004],'beak',5); t.solid((x*.105,-.68,.77),(.016,.016,.022),'dark')
t.limb([(0,.47,.66),(0,.55,.50),(.02,.55,.34)],[.02,.014,.03],'dark',5); t.done()
# wolf: long legs, pointed ears, a ruff and a bushy tail; its fur is the colour of the instance
t=Shape('p_wolf'); t.hip=.38; t.part=dabs.LEG; [t.limb([(x,y,.36),(x*1.05,y+.03,.18),(x*1.05,y-.01,0)],[.062,.042,.036],'tint',6,.72) for x in(-.10,.10) for y in(-.24,.26)]
[t.solid((x*1.05,y-.035,.022),(.042,.062,.026),'tint',lambda d:.6) for x in(-.10,.10) for y in(-.24,.26)]; t.part=0
t.solid((0,.05,.47),(.155,.34,.165),'tint',belly,ICO2,.08); t.solid((0,-.20,.54),(.175,.19,.20),'tint',belly,ICO2,.08); t.solid((0,-.20,.42),(.115,.17,.12),'snow',belly,ICO1)
for k in range(40): z=1-1.75*(k+.5)/40; a=k*2.4; q=math.sqrt(1-z*z); d=Vector((q*math.cos(a),q*math.sin(a),z)); t.dab(Vector((0,-.19,.555))+Vector((d.x*.185,d.y*.185,d.z*.205)),(d+Vector((0,.8,-.2))).normalized(),.055,.11,'tint',belly(d)*R.uniform(.88,1.05),d)
for k in range(26): a=math.pi*(k/25-.5)*.9; y=R.uniform(-.05,.36); t.dab((.155*math.sin(a),y,.47+.17*math.cos(a)),(0,1,-.15),.05,.12,'tint',.82+.2*math.cos(a)*R.uniform(.7,1),(math.sin(a),0,math.cos(a)))
t.solid((0,-.42,.70),(.125,.135,.115),'tint',belly,ICO2,.04); t.solid((0,-.555,.655),(.062,.115,.052),'tint',belly,ICO2); t.solid((0,-.545,.620),(.050,.10,.036),'snow',belly,ICO1); t.solid((0,-.665,.672),(.026,.022,.022),'dark')
for x in(-1,1):
    t.solid((x*.085,-.45,.655),(.055,.075,.060),'snow',belly,ICO1); t.solid((x*.056,-.535,.725),(.019,.012,.022),'gold',lambda d:1); t.solid((x*.055,-.546,.725),(.008,.007,.017),'dark')
    t.face([(x*.115,-.40,.765),(x*.030,-.40,.795),(x*.092,-.375,.945)],'tint',.95,(0,-1,.2)); t.face([(x*.115,-.40,.765),(x*.092,-.375,.945),(x*.095,-.32,.765)],'tint',.7,(x,0,.2)); t.face([(x*.030,-.40,.795),(x*.092,-.375,.945),(x*.095,-.32,.765)],'tint',.6,(-x,1,.2)); t.face([(x*.100,-.405,.785),(x*.050,-.405,.800),(x*.088,-.384,.895)],'face',.9,(0,-1,.2))
for k in range(9): p=Vector((0,.36+.055*k,.52-.030*k)); r=.055+.055*math.sin(math.pi*min(1,(k+1)/9)); t.solid(p,(r,r*1.1,r),'snow' if k>6 else 'tint',belly,ICO1,.18)
t.done()
t=Shape('p_hen'); legs(t,(-.035,.035),(0,),.09,.010,'beak'); t.solid((0,.015,.155),(.085,.12,.085),'tint',belly,ICO2); t.solid((0,-.085,.255),(.048,.050,.056),'tint',belly); t.limb([(0,-.06,.17),(0,-.085,.25)],[.06,.042],'tint',7); t.solid((0,-.138,.250),(.014,.026,.012),'beak')
for i in range(3): t.solid((0,-.105+.026*i,.312-.004*i),(.010,.018,.022),'comb')
for i in range(5): t.dab((.022*(i-2),.135,.235-.012*abs(i-2)),(.3*(i-2),.6,.3),.040,.075,'tint',.75,None,0)
for x in(-1,1): t.solid((x*.078,.025,.165),(.020,.075,.050),'tint',lambda d:.7); t.solid((x*.040,-.108,.265),(.008,.008,.010),'dark')
t.done()
t=Shape('p_gull'); t.solid((0,0,0),(.075,.20,.07),'white',belly,ICO2); t.solid((0,-.20,.035),(.052,.06,.052),'white',belly); t.solid((0,-.27,.028),(.015,.04,.013),'beak'); t.dab((0,.22,.01),(0,.2,1),.055,.10,'white',.85,None,0)
for x in(-1,1):
    pts=[(.04,-.09,.10),(.32,-.13,.06),(.62,.0,.10)]
    for (a,y0,y1),(b,z0,z1) in(((.04,-.09,.10),(.32,-.13,.07)),((.32,-.13,.07),(.64,-.02,.05))): t.face([(x*a,y0,.03),(x*a,y1,.03),(x*b,z1,.03),(x*b,z0,.03)],'white' if a<.1 else 'snow',.95 if a<.1 else .7,(0,0,1),0,.5)
t.done()
t=Shape('p_duck'); t.solid((0,.02,.06),(.095,.16,.085),'tint',belly,ICO2); t.dab((0,.17,.115),(0,.7,.6),.05,.07,'tint',.8,None,0); t.limb([(0,-.08,.09),(0,-.11,.19)],[.055,.045],'tint',7); t.solid((0,-.125,.22),(.052,.058,.050),'tint',belly); t.solid((0,-.195,.205),(.026,.045,.012),'beak')
for x in(-1,1): t.solid((x*.085,.035,.085),(.022,.10,.05),'tint',lambda d:.72); t.solid((x*.042,-.15,.232),(.008,.008,.010),'dark')
t.done()
# boat with a sail; cloth hangs from its x = 0 edge. p_flag marks the orders of the player: a shield on a post
t=Shape('p_boat'); N=9; hull=[]
for i in range(N):
    y=-1.3+2.6*i/(N-1); w=.50*(1-abs(y/1.32)**2.6)+.02; up=.10*(y/1.3)**2; hull.append([(-w,y,.34+up),(-w*.72,y,.02+up),(0,y,-.12+up),(w*.72,y,.02+up),(w,y,.34+up)])
for a,b in zip(hull,hull[1:]):
    for k in range(4):
        n=(Vector(b[k])-Vector(a[k])).cross(Vector(a[k+1])-Vector(a[k])); n=n if n.dot(Vector((a[k][0]+a[k+1][0],0,-.3)))>0 else -n; t.face([a[k],a[k+1],b[k+1],b[k]],'wood',.62 if k in(1,2) else .9,n); t.face([Vector(p)*.94+Vector((0,0,.03)) for p in(a[k],a[k+1],b[k+1],b[k])],'wood',.45,-n)
for y in(-.55,.45): t.face([(-.40,y-.10,.27),(.40,y-.10,.27),(.40,y+.10,.27),(-.40,y+.10,.27)],'wood',1,(0,0,1))
for c,r in(((-.12,.8,.34),.17),((.14,.72,.32),.15)): t.solid(c,(r,r,r*.8),'gold',belly,ICO1,.15)
t.limb([(0,-.25,0),(0,-.25,2.5)],[.045,.028],'wood',6,.8); t.limb([(0,-.25,.55),(0,1.05,.62)],[.026,.02],'wood',5,.8); G=6
at=lambda i,j:(0,-.22+(1.24*(1-j/G)+.02)*i/G,.62+1.75*j/G)
for i in range(G):
    for j in range(G): t.face([at(i,j),at(i+1,j),at(i+1,j+1),at(i,j+1)],'sail',[.8+.03*j]*4,(1,0,.3),[i/G,(i+1)/G,(i+1)/G,i/G],1)
t.done()
t=Shape('p_flag'); t.limb([(0,0,0),(0,0,.16)],[.20,.16],'snow',12,.8); t.limb([(0,0,.10),(0,0,2.02)],[.065,.055],'wood',10,.9); t.solid((0,0,2.05),.08,'gold')
for s in(-1,1):   # a round shield that looks the same from both sides
    q=lambda r,o,n=24:[(r*math.cos(TAU*k/n),s*o,1.52+r*math.sin(TAU*k/n)) for k in range(n)]
    t.face(q(.50,.09),'gold',1.0,(0,s,0)); t.face(q(.41,.10),'tint',1.0,(0,s,.1)); star=[(r*math.sin(TAU*k/10),s*.115,1.52+r*math.cos(TAU*k/10)) for k in range(10) for r in((.27,.115)[k%2],)]; [t.face([(0,s*.115,1.52),star[k],star[(k+1)%10]],'white',1.05,(0,s,0)) for k in range(10)]
t.limb([(0,-.09,1.52),(0,.09,1.52)],[.50,.50],'gold',24,.85)
t.done()
# donkey of the merchants: long ears, a pale muzzle, a saddle cloth and two sacks
t=Shape('p_donkey'); legs(t,(-.10,.10),(-.23,.23),.36,.042,'tint'); t.part=dabs.LEG; [t.limb([(x,y,.05),(x,y,0)],[.046,.05],'dark',6,.9) for x in(-.10,.10) for y in(-.23,.23)]; t.part=0
t.solid((0,.02,.54),(.185,.37,.19),'tint',belly,ICO2,.05); t.limb([(0,-.26,.60),(0,-.42,.84)],[.12,.085],'tint',8,.88); t.solid((0,-.50,.90),(.085,.15,.095),'tint',belly,ICO2); t.solid((0,-.61,.86),(.068,.07,.065),'snow',belly,ICO2)
for x in(-1,1):
    t.limb([(x*.05,-.43,.97),(x*.10,-.41,1.12),(x*.085,-.42,1.26)],[.026,.036,.006],'tint',6,.95); t.face([(x*.075,-.447,1.02),(x*.125,-.440,1.10),(x*.088,-.445,1.21)],'face',.8,(0,-1,.2)); t.solid((x*.074,-.55,.925),(.014,.016,.02),'dark'); t.solid((x*.028,-.678,.868),(.010,.008,.012),'dark')
for k in range(9): f=k/8; t.dab((0,-.44+.24*f,1.02-.30*f),(0,.5,1),.030,.085,'dark',.9,(0,-.4,1))
t.limb([(0,.38,.62),(0,.46,.44),(0,.46,.32)],[.020,.014,.034],'dark',5)
for i in range(8): a,b=-1.25+2.5*i/8,-1.25+2.5*(i+1)/8; q=lambda t2,y:(.20*math.sin(t2),y,.545+.205*math.cos(t2)); t.face([q(a,-.12),q(b,-.12),q(b,.20),q(a,.20)],'comb' if i in(0,7) else 'gold',.75+.25*math.cos((a+b)/2),(math.sin((a+b)/2),0,math.cos((a+b)/2)))
for x in(-1,1): t.solid((x*.255,.05,.50),(.085,.15,.13),'brown' if x>0 else 'wood',belly,ICO2,.10)
t.done()
# wild ones that keep to the woods: a stag, a doe and a fox; a fish that leaps, a butterfly (wings flap like a bird's)
def deer(name,antlers):
    t=Shape(name); t.soft=True; t.hip=.50; t.neck=((0,-.24,.64),.36); t.part=dabs.LEG
    for x in(-.085,.085):
        for y,b in((-.22,-.02),(.24,.05)): t.limb([(x,y,.50),(x*1.05,y+b,.27),(x*1.02,y,.05)],[.058,.028,.021],'tint',8,.78); t.limb([(x*1.02,y,.05),(x*1.02,y-.012,0)],[.024,.030],'dark',7,.9)
    t.part=0; t.solid((0,.03,.60),(.145,.34,.155),'tint',belly,ICO2,.05); t.solid((0,-.20,.63),(.135,.16,.160),'tint',belly,ICO2,.05); t.solid((0,.04,.50),(.105,.26,.08),'snow',lambda d:.8,ICO2)
    t.part=dabs.HEAD; t.limb([(0,-.26,.66),(0,-.35,.82),(0,-.41,.97)],[.105,.074,.060],'tint',10,.92); t.limb([(0,-.315,.70),(0,-.40,.84),(0,-.452,.95)],[.062,.045,.030],'snow',8,.95)
    t.solid((0,-.455,1.02),(.074,.105,.078),'tint',belly,ICO2); t.solid((0,-.555,.985),(.044,.078,.044),'tint',belly,ICO2); t.solid((0,-.545,.962),(.036,.066,.030),'snow',belly,ICO1); t.solid((0,-.630,.992),(.020,.016,.017),'dark')
    for x in(-1,1):
        t.dab((x*.100,-.418,1.078),(x*.25,-1,.25),.036,.085,'tint',.95,(0,-1,.4),x*-.95,8); t.dab((x*.099,-.427,1.074),(x*.25,-1,.25),.020,.058,'face',.9,(0,-1,.4),x*-.95,8); t.solid((x*.062,-.500,1.035),(.014,.018,.020),'dark')
        if antlers:
            path=[(x*.035,-.42,1.08),(x*.10,-.38,1.22),(x*.19,-.38,1.36),(x*.18,-.43,1.52)]; t.limb(path,[.022,.018,.014,.004],'beak',7,.95); t.limb([path[1],(x*.12,-.48,1.31)],[.015,.004],'beak',6,1); t.limb([path[2],(x*.27,-.34,1.46)],[.012,.004],'beak',6,1)
    t.part=0
    for i in range(9): a=i*2.4; t.dab((.105*math.cos(a)*R.uniform(.8,1.2),.10+.055*(i%5),.60+.115+.02*math.sin(a)),(math.cos(a)*.4,0,1),.020,.017,'snow',1.0,(0,0,1),0,8)
    t.solid((0,.385,.665),(.045,.055,.070),'snow',belly,ICO2); t.solid((0,.375,.695),(.040,.045,.060),'tint',belly,ICO1); t.done()
deer('p_deer',True); deer('p_doe',False)
t=Shape('p_fox'); t.soft=True; t.hip=.21; t.part=dabs.LEG
for x in(-.055,.055):
    for y in(-.15,.15): t.limb([(x,y,.20),(x*1.05,y+.012,.10),(x*1.05,y,0)],[.038,.022,.020],'dark',8,.8)
t.part=0; t.solid((0,.01,.255),(.090,.225,.090),'tint',belly,ICO2,.05); t.solid((0,-.15,.265),(.088,.10,.095),'tint',belly,ICO2); t.solid((0,-.19,.235),(.060,.075,.070),'snow',belly,ICO2)
t.solid((0,-.275,.360),(.082,.085,.074),'tint',belly,ICO2); t.solid((0,-.365,.335),(.032,.070,.028),'tint',belly,ICO2); t.solid((0,-.350,.318),(.034,.066,.022),'snow',belly,ICO1); t.solid((0,-.434,.340),(.015,.013,.013),'dark')
for x in(-1,1):
    t.face([(x*.078,-.262,.400),(x*.018,-.268,.422),(x*.060,-.250,.505)],'tint',.95,(0,-1,.2)); t.face([(x*.078,-.262,.400),(x*.060,-.250,.505),(x*.060,-.215,.405)],'tint',.7,(x,0,.2)); t.face([(x*.018,-.268,.422),(x*.060,-.250,.505),(x*.060,-.215,.405)],'tint',.6,(-x,1,.2)); t.face([(x*.066,-.267,.412),(x*.032,-.271,.424),(x*.058,-.256,.478)],'dark',.9,(0,-1,.2))
    t.solid((x*.050,-.305,.330),(.030,.045,.030),'snow',belly,ICO1); t.solid((x*.036,-.348,.374),(.010,.009,.013),'dark')
for k in range(10): p=Vector((0,.22+.042*k,.265+.012*math.sin(k*.5)-.010*k)); r=.030+.056*math.sin(math.pi*min(1,(k+1.4)/11)); t.solid(p,(r,r*1.15,r),'snow' if k>7 else 'tint',belly,ICO2,.12)
t.done()
t=Shape('p_fish'); t.soft=True; t.solid((0,0,0),(.045,.15,.065),'tint',lambda d:.75+.35*max(-.5,d.z),ICO2); t.solid((0,-.01,-.022),(.036,.125,.045),'white',lambda d:1,ICO2)
t.face([(0,.12,0),(0,.23,.075),(0,.20,0),(0,.23,-.075)],'tint',.9,(1,0,.2)); t.face([(0,-.03,.055),(0,.07,.050),(0,.05,.100)],'tint',.85,(1,0,.2)); [t.solid((x*.036,-.105,.018),.011,'dark') for x in(-1,1)]; t.done()
t=Shape('p_butterfly'); t.limb([(0,-.05,0),(0,.05,0)],[.008,.005],'dark',5)
for x in(-1,1):
    front=[(x*.008,-.030,.004),(x*.050,-.095,.004),(x*.110,-.105,.004),(x*.135,-.060,.004),(x*.090,-.005,.004),(x*.008,.004,.004)]; back=[(x*.008,.000,.004),(x*.075,.006,.004),(x*.100,.050,.004),(x*.065,.085,.004),(x*.020,.050,.004)]
    t.face(front,'tint',1.0,(0,0,1),0,.5); t.face(back,'tint',.82,(0,0,1),0,.5); t.face([(x*.075,-.080,.007),(x*.105,-.088,.007),(x*.115,-.062,.007),(x*.088,-.052,.007)],'white',1,(0,0,1),0,.5); t.face([(x*.055,.035,.007),(x*.078,.040,.007),(x*.062,.064,.007)],'white',1,(0,0,1),0,.5)
t.done()
# the same tree with oranges, and ripe wheat that fills one cell (2 x 2 units): leaning stalks with a full ear
R.seed(41); Shape.soft=False
for SUF,FAR in(('',False),('far_',True)):
    tree(SUF+'p_orange',[((0,0,2.30),.70),((.52,.16,1.86),.56),((-.50,-.16,1.84),.58),((-.05,.50,1.72),.50)],([(0,0,-.1),(0,0,.1),(-.05,0,.7),(0,0,1.6)],[.22,.14,.11,.08]),fruit='beak')
FAR=False
for name,count in(('p_wheat_land',190),('far_p_wheat_land',64)):
    t=Shape(name); far=name[0]=='f'; side=math.ceil(math.sqrt(count)); wide=2.0 if far else 1.0
    for i in range(count):
        x,y=(i%side+R.random())/side*2-1,(i//side+R.random())/side*2-1; h=R.uniform(.50,.66); a=R.gauss(0,.9); lean=R.uniform(.02,.12); blade(t,x,y,h,.026*wide,lean,a)
        f=Vector((-math.sin(a),math.cos(a),0)); top=Vector((x,y,h*.94))+f*lean; r=R.random(); l=R.uniform(.86,1.0); w=.043*wide; d=Vector((math.cos(a),math.sin(a),0)); tip=top+f*.07+Vector((0,0,.17)); m=top+f*.03+Vector((0,0,.08))
        t.face([top,m+d*w,tip,m-d*w],'tint',[l*.84,l,l,l*.92],(0,0,1),r)
        if not far: t.face([top,m+f*w,tip,m-f*w],'tint',[l*.80,l*.94,l,l*.88],(0,0,1),r)
    t.done()
bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/painted.glb'),export_materials='NONE')
