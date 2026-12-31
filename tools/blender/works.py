# ---------- workplaces of the player's village in the same storybook style as the homes (the owner's order, 31 Dec). levels.py runs this file after its own helpers.
# The roof tells what a building is for: blue heals, green gives food, red fights, yellow is everything else. Homes keep their brick orange. Nothing may lean.
# Each one has its own outline and the things of its trade before the door. The first wooden versions stay in FORMER and go to themes.glb as old_*
YELLOW=dict(town_hall='e2be38',storehouse='d6b13c',woodcutter='e0bf4a',quarry='d2ad40',tavern='e4b82e',weaver='e4c656',carver='d8b23a',tailor='e8c244',bell_hall='dcb634')
GREEN_=dict(farm='4f9a3c',hunter='3b8440',fishery='38966a',orchard='68a83c',bakery='5aa044',pasture='4a9444',kitchen='3f8f4c')
BLUE_=dict(infirmary='3f76b8',herbalist='3f88b4',potion_shop='3f5cb0'); RED_=dict(training_yard='a03436',arena='b03a34')
ROOFS={**YELLOW,**GREEN_,**BLUE_,**RED_}
def work(n,sh): return model('l2_'+n,ROOFS[n],sh)
ICONS=dict(
    mug=[('gold',[(-.42,-.5),(.22,-.5),(.22,.28),(-.42,.28)]),('sand',[(-.50,.24),(.30,.24),(.22,.52),(-.42,.52)]),('gold',[(.22,-.28),(.50,-.28),(.50,.12),(.22,.12)]),('plaster',[(.27,-.16),(.40,-.16),(.40,.0),(.27,.0)])],
    fish=[('shutter',[(-.62,0),(-.25,.27),(.15,.24),(.36,0),(.15,-.24),(-.25,-.27)]),('shutter',[(.26,0),(.62,.30),(.62,-.30)]),('plaster',[(-.42,.03),(-.32,.03),(-.32,.13),(-.42,.13)])],
    bread=[('gold',[(.62*math.cos(k*math.tau/14),.36*math.sin(k*math.tau/14)) for k in range(14)])]+[('door',[(x-.04,-.16),(x+.04,-.16),(x+.12,.18),(x+.04,.18)]) for x in(-.26,0,.26)],
    axe=[('plank',[(-.06,-.62),(.06,-.62),(.06,.62),(-.06,.62)]),('iron',[(.06,.16),(.48,.02),(.48,.62),(.06,.46)])],
    pick=[('plank',[(-.06,-.62),(.06,-.62),(.06,.40),(-.06,.40)]),('iron',[(-.60,.22),(0,.36),(0,.56),(-.30,.48)]),('iron',[(0,.36),(.60,.22),(.30,.48),(0,.56)])],
    spool=[('timber',[(-.40,.38),(.40,.38),(.40,.54),(-.40,.54)]),('timber',[(-.40,-.54),(.40,-.54),(.40,-.38),(-.40,-.38)]),('cloth',[(-.28,-.38),(.28,-.38),(.28,.38),(-.28,.38)])],
    flask=[('magic',[(-.44,-.50),(.44,-.50),(.12,.12),(-.12,.12)]),('shutter',[(-.10,.12),(.10,.12),(.10,.48),(-.10,.48)]),('plank',[(-.15,.48),(.15,.48),(.15,.62),(-.15,.62)])],
    leaf=[('leaf',[(0,-.55),(.34,-.10),(.26,.32),(0,.62),(-.26,.32),(-.34,-.10)]),('plaster',[(-.02,-.60),(.02,-.60),(.02,.40),(-.02,.40)])],
    pot=[('iron',[(-.46,.16),(-.36,-.40),(.36,-.40),(.46,.16)]),('iron',[(-.56,.16),(.56,.16),(.56,.28),(-.56,.28)]),('gold',[(-.08,.34),(.08,.34),(0,.62)])],
    shield=[('cloth',[(-.42,.48),(.42,.48),(.42,-.05),(0,-.58),(-.42,-.05)]),('gold',[(-.07,.46),(.07,.46),(.07,-.46),(-.07,-.46)]),('gold',[(-.40,.10),(.40,.10),(.40,.24),(-.40,.24)])],
    chisel=[('plank',[(-.09,-.60),(.09,-.60),(.09,.02),(-.09,.02)]),('iron',[(-.12,.02),(.12,.02),(.16,.44),(0,.62),(-.16,.44)])],
    box=[('plank',[(-.46,-.42),(.46,-.42),(.46,.36),(-.46,.36)]),('timber',[(-.46,-.06),(.46,-.06),(.46,.06),(-.46,.06)]),('timber',[(-.07,-.42),(.07,-.42),(.07,.36),(-.07,.36)])],
    wheat=[('gold',[(x-.05,-.55),(x+.05,-.55),(x*1.7+.10,.2),(x*1.7,.6),(x*1.7-.10,.2)]) for x in(-.24,0,.24)])
def plaque(h,p,icon,r=.26,wall=None):
    """a round hanging sign that shows the trade; wall is the y of the wall its iron arm grows from"""
    p=V(*p); q=lambda a,b,o:p+V(a*r,-o,b*r); h.limb([p+V(0,.03,0),p-V(0,.02,0)],[r*1.1,r*1.1],'timber',18,.95); h.face([q(.94*math.cos(k*math.tau/18),.94*math.sin(k*math.tau/18),.028) for k in range(18)],'plaster',1.05,V(0,-1,0))
    for i,(c,pts) in enumerate(ICONS[icon]): h.face([q(a*.95,b*.95,.036+.004*i) for a,b in pts],c,1.05,V(0,-1,0))
    if wall is not None:
        z=p.z+r*1.1+.12; h.bar((p.x,wall,z),(p.x,p.y-.06,z),.022,'iron'); h.bar((p.x,wall,z-.22),(p.x,wall-(wall-p.y)*.6,z),.014,'iron'); h.bar((p.x,p.y,z),(p.x,p.y,p.z+r),.010,'iron')
def post(h,x,y,z,t=.065): h.block((x,y,0),(.22,.22,.12),'stone',0,1.0); h.bar((x,y,.05),(x,y,z),t)
def braced(h,x,y,z,d=1,l=.28): post(h,x,y,z); h.bar((x,y,z-l),(x+d*l,y,z-.03),.03)
def shelter(h,x0,x1,y0,y1,z,top,axis='x',close=(0,1),mid=False,**o):
    """a tiled roof on posts, open to all sides"""
    for x in(x0+.10,x1-.10):
        for y in(y0+.10,y1-.10): braced(h,x,y,z,1 if x<(x0+x1)/2 else -1)
    for y in(y0+.10,y1-.10): h.bar((x0,y,z),(x1,y,z),.055)
    for x in(x0+.10,x1-.10): h.bar((x,y0,z),(x,y1,z),.055)
    return swoop(h,x0,x1,y0,y1,z,top,axis,close=close,**{**dict(over=.20,ends=.14,lift=.05,flat=.55,k=1.4),**o})
def brow(h,x0,x1,y0,y1,z,top,r=.13):
    """a small gable that stands on the wall below and cuts into the roof behind"""
    g=swoop(h,x0,x1,y0,y1,z,top,'y',over=.15,ends=.12,lift=.03,k=1.4,flat=.6,close=(1,0)); moon(h,g[0],g[0].L/2,(top-z)*.36,r); return g[0]
def knob(h,p,l=.0,flag=None):
    p=V(*p); h.solid(p+V(0,0,.07),.075,'gold')
    if l: _mast(h,p,l,flag)
@dabs.unseen
def _mast(h,p,l,flag):
    if l: h.bar(p,p+V(0,0,l),.018,'iron'); t=p+V(0,0,l); [h.face([t+V(.01,o,-.03),t+V(.40,.02+o,-.14),t+V(.01,o,-.27)],flag or 'cloth',1.0,V(0,s,.2),[0,.8,0],1) for o,s in((0,-1),(.004,1))]
def clock(h,w,u,v,r):
    n=18; q=lambda R0,k,o:w.at(u+R0*math.cos(math.tau*k/n),v+R0*math.sin(math.tau*k/n),o); h.face([q(r,k,.07) for k in range(n)],'plaster',1.12,w.n)
    for k in range(n): h.quad([q(r,k,.10),q(r,k+1,.10),q(r+.07,k+1,.08),q(r+.07,k,.08)],'gold',1.0,w.n)
    for k in range(12): a=math.tau*k/12; h.bar(w.at(u+r*.76*math.cos(a),v+r*.76*math.sin(a),.08),w.at(u+r*.92*math.cos(a),v+r*.92*math.sin(a),.08),.012,'timber')
    h.bar(w.at(u,v,.09),w.at(u+r*.50,v+r*.22,.09),.018,'iron'); h.bar(w.at(u,v,.09),w.at(u-r*.10,v+r*.72,.09),.014,'iron')
def beacon(h,x,y,s=1.0): h.block((x,y,0),(.34*s,.34*s,.12),'stone',0,1.0); h.block((x,y,.12),(.24*s,.24*s,.42*s),'sand',0,.85); h.block((x,y,.12+.42*s),(.32*s,.32*s,.07),'stone',0,1.1); [h.limb([V(x+a,y+b,.18+.42*s),V(x+a*1.8,y+b*1.8,.18+.42*s+l*.7),V(x+a*2.2,y+b*2.2,.18+.42*s+l)],[.05*s,.055*s,.004],'magic',5,1.0) for a,b,l in((0,0,.34*s),(.05,.02,.22*s),(-.05,-.02,.20*s))]
def eaves(h,x,y,r,z,n=12,out=.20): [h.bar((x+(r-.05)*math.cos(math.tau*k/n),y+(r-.05)*math.sin(math.tau*k/n),z-.22),(x+(r+out)*math.cos(math.tau*k/n),y+(r+out)*math.sin(math.tau*k/n),z+.02),.04) for k in range(n)]
def turret(h,x,y,r,low,mid,z,top,n=10,flag=None,wide=.08):
    """a round tower: stones below, white plaster above, a hat; returns the stone sides and the plaster sides"""
    A=drum(h,x,y,r,0,low,'s',n); eaves(h,x,y,r,low,n,wide+.02); B=drum(h,x,y,r+wide,low,z,'t',n); c=hat(h,x,y,r+wide,z,top,.22,(0,0),n,1.7,.24); knob(h,c,.45 if flag else 0,flag); return A,B
def at(w,k): w=w[k%len(w)]; return w,w.L/2
def cask(h,x,y,r=.34,l=.75):
    """a big barrel on its side"""
    h.limb([(x,y-l/2,r+.10),(x,y-l/4,r+.10),(x,y+l/4,r+.10),(x,y+l/2,r+.10)],[r*.84,r,r,r*.84],'plank',16,.95); cap(h,V(x,y-l/2,r+.10),V(0,-1,0),r*.82,'door',1.1)
    for t in(-.40,-.18,.18,.40): q=r*(.90 if abs(t)>.3 else 1.0)+.012; h.limb([(x,y+l*t-.025,r+.10),(x,y+l*t+.025,r+.10)],[q,q],'iron',16,.95)
    h.solid((x,y-l/2-.05,r-.05),.045,'gold'); [h.block((x,y+t,0),(r*1.5,.12,.16),'timber',0,.9) for t in(-l*.3,l*.3)]
def table(h,x,y,w=1.0):
    bench(h,x,y,w,.46,.50)
    for m in(-.46,.46): h.block((x,y+m,.24),(w*.94,.18,.05),'plank',0,1.0); [h.bar((x+a*w*.38,y+m,0),(x+a*w*.38,y+m,.25),.03) for a in(-1,1)]
def bucket(h,x,y,z=0,col='stone'): h.limb([(x,y,z),(x,y,z+.24)],[.11,.145],'plank',10,1.08); h.limb([(x,y,z+.12),(x,y,z+.16)],[.133,.138],'iron',10,1.0); cap(h,V(x,y,z+.20),V(0,0,1),.13,col,1.2)
def bed(h,x0,x1,y0,y1,n,m=2,colors=('bloom','gold','plaster','bloom')):
    """a herb bed in a frame of stones"""
    h.block(((x0+x1)/2,(y0+y1)/2,0),(x1-x0,y1-y0,.12),'door',0,.75)
    for x in(x0,x1): k=max(2,round((y1-y0)/.24)); [h.block((x,y0+(y1-y0)*i/k,0),(.17,.20,.17),'sand',0,dabs.R.uniform(.70,.95)) for i in range(k+1)]
    for y in(y0,y1): k=max(2,round((x1-x0)/.24)); [h.block((x0+(x1-x0)*i/k,y,0),(.20,.17,.17),'sand',0,dabs.R.uniform(.70,.95)) for i in range(k+1)]
    for i in range(n):
        for j in range(m): bush(h,x0+(x1-x0)*(i+.6)/(n+.2),y0+(y1-y0)*(j+.6)/(m+.2),.17,9,colors[(i+j)%len(colors)])
def oven(h,x,y,s=1.0):
    """a clay oven with its fire"""
    h.block((x,y,0),(1.0*s,1.0*s,.42),'sand',0,.80); h.solid((x,y,.55),(.46*s,.46*s,.44*s),'sand',lambda d:.86+.22*d.z,dabs.ICO2,.03); h.block((x,y-.45*s,.42),(.38*s,.08,.30*s),'timber',0,.35); h.solid((x,y-.47*s,.50),(.15*s,.05,.12*s),'gold',lambda d:1.4); h.solid((x,y-.49*s,.48),(.08*s,.05,.08*s),'cloth',lambda d:1.35)
def loaves(h,x,y,z,n=5): [h.solid((x+i*.17,y+.06*(i%2),z),(.085,.06,.05),'sand' if i%2 else 'gold',lambda d:.85+.2*d.z) for i in range(n)]
@work('town_hall','3f8076')
def _(h,s):
    # the heart of the village: a hall of two floors with a clock tower before it
    W=shell(h,-2.15,2.15,-.50,1.50,.22,1.32,'s'); T=floor2(h,-2.15,2.15,-.50,1.50,1.32,2.24,'t',.10); G=swoop(h,-2.25,2.25,-.60,1.50,2.24,3.80,'x',over=.30,ends=.24,lift=.08)
    [h.window(W[0],u,.34,.42,.56,False,True,True) for u in(.62,3.68)]; [h.window(T[0],u,.24,.36,.48,True,True) for u in(.72,3.78)]; [moon(h,g,1.05,.52,.20) for g in G]; [h.window(W[k],1.0,.34,.42,.52,True,True) for k in(1,3)]; [h.window(T[k],u,.24,.34,.44,True) for k in(1,3) for u in(.6,1.5)]
    for x in(-1.55,1.55): brow(h,x-.42,x+.42,-.62,.45,2.24,3.18,.15)
    A=drum(h,0,-.85,.88,0,1.45,'s',10); eaves(h,0,-.85,.88,1.45,10,.08); B=drum(h,0,-.85,.93,1.45,2.55,'t',10); C=drum(h,0,-.85,.88,2.55,3.62,'t',10); eaves(h,0,-.85,.88,3.62,10,.12); c=hat(h,0,-.85,.90,3.62,5.75,.28,(0,0),10,1.7,.22); knob(h,c,.55)
    rounddoor(h,A[0],A[0].L/2,.44); [h.window(*at(A,k),.55,.24,.42,False,False,True) for k in(2,-2)]; [h.window(*at(B,k),.30,.28,.50,False,k==0) for k in(0,2,-2)]; clock(h,C[0],C[0].L/2,.56,.27); [clock(h,*at(C,k),.56,.25) for k in(2,-2)]
    # a small roof over the door
    for x in(-.62,.62): post(h,x,-2.22,1.28)
    h.bar((-.72,-2.22,1.28),(.72,-2.22,1.28),.05); e=swoop(h,-.70,.70,-2.24,-1.50,1.28,1.98,'y',over=.16,ends=.10,lift=.03,k=1.4,flat=.6,close=(1,0)); cap(h,e[0].at(.70,.30,.05),V(0,-1,0),.15,'gold',1.1)
    h.block((0,-2.0,0),(1.5,.85,.10),'stone',0,1.0); h.block((0,-2.52,0),(1.2,.26,.06),'stone',0,1.05); lantern(h,(-.62,-2.36,1.30),.08); lantern(h,(.62,-2.36,1.30),.08)
    [h.banner(T[0],u,.84,.34,1.15,'cloth') for u in(1.28,3.22)]; beacon(h,-1.45,-1.70); beacon(h,1.45,-1.70); tall(h,1.62,.95,2.6,4.35,.40,2)
    climb(h,[(-2.25,-.66,0),(-2.18,-.70,.6),(-2.28,-.72,1.2),(-2.10,-.80,1.8),(-2.22,-.80,2.3)],.05,.045,.10,.2); climb(h,[(2.28,-.62,0),(2.20,-.70,.7),(2.28,-.74,1.3),(2.16,-.80,1.9)],.05,.05,.10,.2); house_kit.pot(h,-.98,-1.98,.13,.2,'roof','bloom'); house_kit.pot(h,.98,-1.98,.13,.2,'roof','bloom')
@work('storehouse','4f7f92')
def _(h,s):
    # a great barn of stone with a hoist, a round grain tower and a low wing
    W=shell(h,-1.50,1.50,-1.05,1.60,.18,1.28,'s'); G=swoop(h,-1.50,1.50,-1.05,1.60,1.28,3.65,'y',over=.32,ends=.30,lift=.08,k=1.35,flat=.62)
    h.door(W[0],1.5,1.15,1.05,'timber',False,color='shutter'); [h.window(W[0],u,.42,.28,.36,False,False,True) for u in(.42,2.58)]; h.door(G[0],1.5,.66,.80,'timber',False); moon(h,G[0],1.5,1.42,.17); [h.window(W[k],u,.45,.34,.40,True) for k in(1,3) for u in(.55,2.1)]
    h.bar((0,-.8,3.05),(0,-2.05,3.05),.065); h.bar((0,-1.35,2.70),(0,-1.75,3.02),.035); h.bar((0,-1.92,3.02),(0,-1.92,1.95),.014,'sand'); s['crate'](h,0,-1.92,1.50,.44,.0); h.solid((0,-1.92,3.02),.07,'iron')
    A,B=turret(h,2.12,.55,.52,1.55,0,2.10,3.55,9,None,.05); h.window(*at(A,0),.75,.20,.34,False,False,True); h.window(*at(A,2),.75,.20,.34,False,False,True)
    w=shell(h,-2.55,-1.50,-.25,1.35,.16,.98,'t'); g=swoop(h,-2.55,-1.35,-.25,1.35,.98,1.90,'x',over=.20,ends=.16,lift=.05,close=(1,0)); h.window(w[0],.52,.28,.36,.38,True,True); moon(h,g[0],.80,.32,.13)
    plaque(h,(.98,-1.55,1.48),'box',.25,-1.10); lantern(h,(-.98,-1.42,1.52),.08); h.bar((-.98,-1.05,1.52),(-.98,-1.46,1.52),.022,'iron'); h.block((0,-1.32,0),(1.5,.46,.12),'stone',0,1.0)
    s['crate'](h,1.35,-1.75,0,.48,.0); s['crate'](h,1.88,-1.55,0,.42,.0); s['crate'](h,1.40,-1.72,.48,.36,.2); s['sack'](h,-1.50,-1.55,.23); s['sack'](h,-1.92,-1.35,.21); s['sack'](h,-1.72,-1.80,.2); h.barrel(-2.35,-.75,.21,.55); h.barrel(2.40,-.55,.20,.5)
@work('woodcutter','4f7f6a')
def _(h,s):
    # a white cottage with a pointed gable and an open saw shed at its side
    W=shell(h,-1.62,.08,-.40,1.30,.18,1.18,'t'); G=swoop(h,-1.62,.08,-.40,1.30,1.18,3.00,'y',over=.26,ends=.26,lift=.07,k=1.5,flat=.52); h.door(W[0],.55,.52,.98,'sand',False,True); h.window(W[0],1.28,.32,.36,.42,False,True); h.window(G[0],.85,.14,.30,.42,True,True); moon(h,G[0],.85,.92,.11); [h.window(W[3],u,.30,.32,.40,True) for u in(.5,1.2)]
    shelter(h,.16,1.78,-.40,1.30,1.12,1.98,'x',(0,1)); h.logs(.98,.55,0,1.25,3,.15,'y'); tall(h,-1.10,.95,1.6,3.05,.34,4)
    # a log on the saw horse and an axe in its stump
    for x in(.50,1.25): h.bar((x,-1.55,0),(x,-1.05,.62),.035); h.bar((x,-1.05,0),(x,-1.55,.62),.035)
    h.limb([(.15,-1.30,.52),(1.62,-1.30,.52)],[.12,.11],'plank',10,.95); cap(h,V(.15,-1.30,.52),V(-1,0,0),.12); cap(h,V(1.62,-1.30,.52),V(1,0,0),.11)
    h.limb([(-.55,-1.40,0),(-.55,-1.40,.34)],[.22,.2],'timber',10,1); cap(h,V(-.55,-1.40,.34),V(0,0,1),.21); h.bar((-.55,-1.40,.34),(-.25,-1.50,.82),.022,'plank'); h.block((-.57,-1.40,.33),(.16,.05,.2),'iron',.2,1.1)
    plaque(h,(.02,-.86,1.52),'axe',.23,-.44); lantern(h,(-1.45,-.80,1.42),.08,.9); h.bar((-1.45,-.44,1.42),(-1.45,-.84,1.42),.020,'iron'); h.logs(-1.45,-.95,0,.7,2,.10,'x'); climb(h,[(-1.66,-.50,0),(-1.62,-.54,.5),(-1.68,-.52,1.0),(-1.52,-.60,1.4)],.045,.05,.09,.1); step(h,-1.07,-.60,.62)
@work('quarry','5f7f98')
def _(h,s):
    # the stone masters live in a tower of their own stones, beside a crane and glowing crystals from the deep
    A,B=turret(h,-.72,.55,.86,1.35,0,2.20,4.00,10); h.door(*at(A,0),.44,.98,'sand',False,True); [moon(h,*at(A,k),.62,.14) for k in(2,-2)]; [h.window(*at(B,k),.22,.28,.42,False,k in(0,1,-1)) for k in(0,2,-2,4)]
    w=shell(h,-.05,1.30,.35,1.55,.14,1.02,'s'); g=swoop(h,-.30,1.30,.35,1.55,1.02,1.95,'x',over=.20,ends=.16,lift=.05,close=(0,1)); h.window(w[0],.85,.28,.34,.40,True,True); moon(h,w[1],.60,.48,.14); tall(h,.92,1.20,1.3,2.45,.32,6)
    # the crane
    h.block((1.42,-.32,0),(.50,.50,.14),'stone',0,1.0); h.bar((1.42,-.32,0),(1.42,-.32,2.35),.08,'timber',1,8); h.bar((1.72,-.05,2.25),(.45,-1.18,2.25),.065,'timber',1,6); h.bar((1.42,-.32,1.45),(.92,-.76,2.20),.045); h.bar((.52,-1.10,2.22),(.52,-1.10,1.18),.018,'sand'); h.block((.52,-1.10,.80),(.48,.40,.36),'stone',.0,1.08); h.bar((.28,-1.10,.98),(.52,-1.10,1.20),.012,'sand'); h.bar((.76,-1.10,.98),(.52,-1.10,1.20),.012,'sand')
    for x,y,z,t in((1.05,-1.42,0,0),(1.55,-1.38,0,0),(1.30,-1.40,.32,0),(1.62,-1.0,0,0)): h.block((x,y,z),(.44,.34,.31),'stone',t,dabs.R.uniform(.92,1.06))
    for x,y,r in((-1.52,-.85,.30),(-1.18,-1.12,.20),(-1.62,-1.25,.18)): s['rough'](h,x,y,r)
    crystal(h,-1.36,-1.02,1.25); crystal(h,-1.62,-.62,.8,3); plaque(h,(-.12,-.92,1.60),'pick',.23,-.24); step(h,-.72,-.50,.66); lantern(h,(-1.20,-.62,1.55),.08,.9); h.bar((-1.12,-.22,1.55),(-1.20,-.66,1.55),.020,'iron')
@work('tavern','a5453a')
def _(h,s):
    # the inn: a long hall, a tall guest house with a pointed gable, tables under a string of lanterns
    W=shell(h,-2.25,.85,-.35,1.60,.20,1.25,'s'); G=swoop(h,-2.25,1.00,-.35,1.60,1.25,2.95,'x',over=.32,ends=.24,lift=.08,close=(1,0)); [brow(h,x-.40,x+.40,-.40,.65,1.32,2.20,.15) for x in(-1.65,-.25)]
    P=shell(h,.85,2.35,-.85,1.50,.20,1.25,'s'); T=floor2(h,.85,2.35,-.85,1.50,1.25,2.18,'t',.11); g=swoop(h,.74,2.46,-.96,1.50,2.18,4.05,'y',over=.26,ends=.26,lift=.07,k=1.5,flat=.52)
    rounddoor(h,W[0],1.30,.46); [h.window(W[0],u,.34,.48,.46,False,True) for u in(.48,2.35)]; h.window(P[0],.75,.34,.56,.48,True,True); [h.window(T[0],u,.24,.34,.48,True,True) for u in(.52,1.20)]; h.window(g[0],.86,.18,.32,.44,False,True); moon(h,g[0],.86,.98,.12); h.window(T[1],.7,.24,.36,.46,True); h.window(T[1],1.7,.24,.36,.46,True); h.window(P[1],1.2,.34,.42,.44,True); moon(h,G[0],.97,.56,.18); h.window(W[3],1.0,.34,.42,.46,True,True)
    tall(h,-1.0,1.15,2.2,3.75,.42,7); plaque(h,(.62,-1.12,1.72),'mug',.30,-.42); cask(h,-1.95,-.95,.36,.78);
    # tables and lanterns
    for x in(-.42,2.30): pole(h,x,-2.28,1.72,.045)
    p=[V(-.42+2.72*t,-2.28,1.68-.34*math.sin(math.pi*t)) for t in[i/12 for i in range(13)]]; [h.bar(a,b,.010,'iron') for a,b in zip(p,p[1:])]; [lantern(h,p[i],.05,.85) for i in(2,5,7,10)]
    table(h,.35,-1.62,1.05); table(h,1.65,-1.62,1.05); [h.limb([(x,y,.57),(x,y,.71)],[.05,.055],'gold',9,1.1) for x,y in((.12,-1.55),(.55,-1.70),(1.45,-1.62),(1.85,-1.52))]
    fire(h,s,-1.0,-1.95,.28); h.barrel(2.58,-1.05,.20,.5); climb(h,[(2.44,-.92,0),(2.38,-.98,.6),(2.46,-1.02,1.2),(2.34,-1.08,1.8),(2.44,-1.10,2.4)],.05,.045,.10,.2)
@work('hunter','8a4a3c')
def _(h,s):
    # a lodge that is nearly all roof, antlers over the door, hides and game on racks
    W=shell(h,-1.40,.40,-.35,1.45,.16,1.08,'s'); G=swoop(h,-1.40,.40,-.35,1.45,1.08,3.20,'y',over=.50,ends=.36,lift=.09,k=1.35,flat=.62); h.door(W[0],.90,.52,.88,'sand',False,True); moon(h,G[0],.90,1.02,.17); [h.window(W[0],u,.28,.28,.40,False) for u in(.34,1.46)]
    c=G[0].at(.90,.24,.08); h.solid(tuple(c),(.10,.05,.13),'plank',lambda d:.95+.2*d.z)
    for m in(-1,1): h.limb([c,c+V(m*.22,-.05,.14),c+V(m*.32,-.06,.44)],[.040,.032,.014],'sand',6,1.15); h.limb([c+V(m*.22,-.05,.14),c+V(m*.46,-.06,.28)],[.028,.012],'sand',5,1.15)
    tall(h,-1.05,1.05,1.3,2.95,.34,4)
    # a hide on a frame
    for x in(1.0,1.82): h.bar((x,.85,0),(x,.85,1.55),.05)
    h.bar((.92,.85,.2),(1.90,.85,.2),.035); h.bar((.92,.85,1.48),(1.90,.85,1.48),.035)
    p=[(1.14,.30),(1.08,.66),(1.14,1.0),(1.10,1.32),(1.41,1.2),(1.72,1.32),(1.68,1.0),(1.74,.66),(1.68,.30),(1.41,.42)]; h.face([V(x,.82,z) for x,z in p],'plank',1.1,V(0,-1,.1)); h.face([V(x,.88,z) for x,z in reversed(p)],'sand',.9,V(0,1,.1))
    # smoked meat on a rack, with a small roof
    for x in(.62,1.72): h.bar((x,-1.30,0),(x,-1.30,1.22),.045)
    h.bar((.52,-1.30,1.12),(1.82,-1.30,1.12),.035); [h.quad([V(.46,y,.0+1.16),V(1.88,y,1.16),V(1.88,-1.30,1.42),V(.46,-1.30,1.42)] if y<-1.3 else [V(1.88,y,1.16),V(.46,y,1.16),V(.46,-1.30,1.42),V(1.88,-1.30,1.42)],'plank',1.0,V(0,-1 if y<-1.3 else 1,1)) for y in(-1.62,-.98)]
    for i in range(5): x=.76+i*.21; h.bar((x,-1.30,1.10),(x,-1.30,.98),.01,'sand'); h.solid((x,-1.30,.84),(.07,.05,.17),'door' if i%2 else 'cloth',lambda d:.84+.2*d.z,dabs.ICO1,.1)
    lantern(h,(-.08,-.98,1.40),.10,.9); h.bar((-.08,-.60,1.40),(-.08,-1.02,1.40),.020,'iron'); h.barrel(-1.52,-.85,.19,.48); h.logs(-1.05,-1.25,0,.8,2,.10,'x'); step(h,-.50,-.62,.66); bush(h,.88,-.42,.2,4)
@work('fishery','a85848')
def _(h,s):
    # a white house on stilts over a plank deck, a lamp for the boats, a boat and a rack of fish
    for x in(-1.6,-.6,.4):
        for y in(-1.35,-.45,.45,1.35): h.bar((x,y,-.1),(x,y,.42),.075,'timber',.9,7)
    h.block((-.6,.05,.36),(2.35,3.1,.09),'plank',0,.98); [h.bar((-1.78,-1.4+i*.4,.455),(.58,-1.4+i*.4,.455),.012,'timber',.7) for i in range(8)]
    W=shell(h,-1.55,.32,-.15,1.42,.45,1.38,'t',False); G=swoop(h,-1.55,.32,-.15,1.42,1.38,3.05,'y',over=.26,ends=.28,lift=.08,k=1.5,flat=.52); h.door(W[0],.55,.50,.92,'timber',False,color='shutter'); moon(h,W[0],1.38,.52,.20,True); h.window(G[0],.93,.14,.30,.40,True,True); moon(h,G[0],.93,.84,.10); h.window(W[1],.75,.30,.34,.40,True); h.window(W[3],.75,.30,.34,.40,True); tall(h,-1.02,1.02,1.7,3.05,.32,5)
    [h.block((-.6,y,z),(.8,.24,.08),'plank',0,1.0) for y,z in((-1.60,.22),(-1.78,.06))]; plaque(h,(.15,-.62,1.62),'fish',.24,-.20)
    # the lamp of the pier
    h.bar((.45,-1.38,.40),(.45,-1.38,2.05),.05); h.bar((.45,-1.38,1.98),(.45,-1.72,1.98),.028); lantern(h,(.45,-1.66,1.98),.06,1.25)
    for x in(.95,1.82): h.bar((x,1.45,0),(x,1.45,1.42),.045); h.bar((x,.40,0),(x,.40,1.42),.045); h.bar((x,.32,1.40),(x,1.53,1.40),.032)
    for y in(.5,.95,1.40):
        h.bar((.90,y,1.38),(1.87,y,1.38),.012,'sand')
        for i in range(4): x=1.04+i*.23; h.solid((x,y,1.16),(.042,.032,.16),'stone',lambda d:.95+.2*d.z,dabs.ICO1,.05); h.face([V(x-.06,y,.97),V(x+.06,y,.97),V(x,y,1.06)],'stone',1.05,V(0,-1,0)); h.face([V(x+.06,y,.97),V(x-.06,y,.97),V(x,y,1.06)],'stone',.95,V(0,1,0))
    boat(h,1.35,-1.65); s['crate'](h,.28,-.75,.45,.36,.0); h.barrel(-1.42,-.72,.18,.92)
def boat(h,x,y):
    C=lambda t:V(x,y+1.6*t,0); w=lambda t:.36*math.sin(math.pi*min(1,.12+t*.82))**.6; n=8
    for i in range(n):
        a,b=i/n,(i+1)/n
        for m in(-1,1):
            q=lambda t,k:C(t)+V(m*w(t)*(.55+.45*k),0,.06+.34*k+.10*abs(2*t-1)**3*k)
            h.quad([q(a,0),q(b,0),q(b,1),q(a,1)],'shutter',[.8,.8,1.05,1.05],V(m,0,.2)); h.quad([q(a,1)-V(m*.04,0,0),q(b,1)-V(m*.04,0,0),q(b,0),q(a,0)],'plank',.8,V(-m,0,.4)); h.bar(q(a,1),q(b,1),.024,'timber')
        h.quad([C(a)+V(-w(a)*.55,0,.08),C(a)+V(w(a)*.55,0,.08),C(b)+V(w(b)*.55,0,.08),C(b)+V(-w(b)*.55,0,.08)],'plank',.85,V(0,0,1))
    for t in(.35,.65): h.block(tuple(C(t)+V(0,0,.26)),(w(t)*1.7,.14,.035),'plank',0,1.1)
@work('farm','a5503c')
def _(h,s):
    # a white barn with a wide gable and hay in its loft, a round grain tower beside it
    W=shell(h,-1.75,1.05,-.60,1.35,.18,1.28,'t'); G=swoop(h,-1.75,1.05,-.60,1.35,1.28,3.10,'x',over=.32,ends=.26,lift=.09,k=1.45,flat=.52); [moon(h,g,.97,.62,.19) for g in G]; [h.window(W[k],.95,.34,.40,.44,True,True) for k in(1,3)]
    # the gable over the wide door
    P=shell(h,-1.05,.35,-1.00,-.50,.18,1.34,'t'); g=swoop(h,-1.05,.35,-1.00,.60,1.34,2.72,'y',over=.20,ends=.20,lift=.05,k=1.45,flat=.55,close=(1,0)); h.door(P[0],.70,1.0,1.06,'timber',False,color='shutter'); [h.bar(P[0].at(.70+m*.02,.08,.075),P[0].at(.70+m*.46,1.0,.075),.022,'plaster') for m in(-1,1)]; [h.bar(P[0].at(.70+m*.46,.08,.075),P[0].at(.70+m*.02,1.0,.075),.022,'plaster') for m in(-1,1)]
    h.quad([g[0].at(.46,.10,.06),g[0].at(.94,.10,.06),g[0].at(.94,.56,.06),g[0].at(.46,.56,.06)],'timber',.45,g[0].n); q=g[0].at(.70,.16,.05); puff(h,tuple(q),.20,'hay',60,.07,.8,long=2.0); plaque(h,tuple(g[0].at(.70,.88,.06)),'wheat',.17)
    h.window(W[0],.36,.34,.34,.42,False,True); h.window(W[0],2.46,.34,.34,.42,False,True)
    A,B=turret(h,1.92,.72,.60,1.45,0,2.15,3.75,10); h.door(*at(A,0),.36,.80,'sand',False,True); [h.window(*at(B,k),.18,.24,.36,False) for k in(0,2,-2)]
    hay(h,-2.15,-.75,.42,.85); s['sack'](h,.72,-1.20,.22); s['sack'](h,1.10,-1.05,.2); h.barrel(-1.38,-.98,.19,.46)
    x,y=2.3,-1.2; h.bar((x,y,0),(x,y,1.75),.045); h.bar((x-.6,y,1.23),(x+.6,y,1.23),.035); h.limb([(x,y,.62),(x,y,.95),(x,y,1.30)],[.26,.2,.16],'cloth',9,1.0); h.limb([(x-.55,y,1.23),(x-.15,y,1.23)],[.085,.11],'cloth',8,1.03); h.limb([(x+.15,y,1.23),(x+.55,y,1.23)],[.11,.085],'cloth',8,1.03)
    h.solid((x,y,1.50),(.17,.16,.18),'sand',lambda d:.85+.2*d.z,dabs.ICO2,.04); h.limb([(x,y,1.60),(x,y,1.63)],[.32,.3],'hay',12,1.0); h.limb([(x,y,1.62),(x,y,1.90)],[.17,.03],'hay',10,1.05); [bush(h,-2.2+i*.42,-1.75,.16,0) for i in range(5)]; [h.solid((-2.05+i*.55,-1.72,.12),(.17,.17,.14),'gold',lambda d:.95+.25*d.z) for i in range(4)]
@work('kitchen','b06a34')
def _(h,s):
    # the cook's round house with a tall chimney, an oven under a side roof, a long table before the door
    A=drum(h,-.65,.55,1.02,0,.75,'s',12); B=drum(h,-.65,.55,1.02,.75,1.45,'t',12); eaves(h,-.65,.55,1.02,1.45,12); c=hat(h,-.65,.55,1.02,1.45,3.25,.28,(0,0),12,1.6,.28); knob(h,c)
    rounddoor(h,A[0],A[0].L/2,.42); [moon(h,*at(B,k),.32,.16,abs(k)<3) for k in(2,-2,4)]; tall(h,.12,1.28,1.2,3.05,.42,5)
    shelter(h,.48,1.82,-.10,1.50,1.18,2.0,'x',(0,1)); oven(h,1.18,.75,.95); h.logs(1.55,.05,0,.4,2,.09,'y')
    plaque(h,(.30,-.88,1.50),'pot',.24,-.30); lantern(h,(-1.52,-.62,1.42),.08,.9); h.bar((-1.32,-.16,1.42),(-1.52,-.66,1.42),.020,'iron')
    table(h,-.15,-1.28,1.55); h.limb([(-.65,-1.28,.57),(-.65,-1.28,.72)],[.09,.14],'iron',10,1.1); h.solid((-.65,-1.28,.72),(.12,.12,.03),'gold'); h.solid((-.25,-1.26,.63),(.13,.08,.07),'sand'); h.solid((.10,-1.30,.64),.08,'cloth'); h.solid((.22,-1.20,.63),.07,'gold'); h.solid((.42,-1.32,.63),.07,'leaf')
    s['sack'](h,1.62,-.62,.2); s['sack'](h,1.32,-.52,.17); bush(h,-1.58,-1.0,.18,4)
@work('herbalist','3f8a6c')
def _(h,s):
    # a healer's cottage with a glass house for tender herbs
    W=shell(h,-.72,1.55,-.15,1.42,.18,1.18,'t'); G=swoop(h,-.72,1.55,-.15,1.42,1.18,2.85,'x',over=.32,ends=.24,lift=.08,k=1.5,flat=.50); rounddoor(h,W[0],1.52,.43); h.window(W[0],.60,.30,.46,.46,True,True); moon(h,W[1],.78,.52,.19,True); [moon(h,g,.78,.52,.16) for g in G]; brow(h,-.40,.40,-.20,.62,1.24,2.10,.14); tall(h,1.02,1.0,1.8,3.15,.34,3)
    # the glass house
    x0,x1,y0,y1=-1.78,-.78,.10,1.32; h.stone_box(x0,x1,y0,y1,0,.32,'stone',6); m=(y0+y1)/2
    for w in h.sides(x0,x1,y0,y1,.32):
        h.quad([w.at(0,0),w.at(w.L,0),w.at(w.L,.70),w.at(0,.70)],'magic',.72,w.n,.6); [h.dab(w.at(dabs.R.uniform(.08,w.L-.08),abs(dabs.R.gauss(0,.20))+.04,.006),w.n,.07,.05,dabs.R.choice(['leaf','leaf','leaf','bloom']),dabs.R.uniform(.75,1.0),w.n) for _ in range(34)]
        for i in range(4): h.bar(w.at(w.L*i/3,0,.01),w.at(w.L*i/3,.70,.01),.026)
        [h.bar(w.at(0,v,.01),w.at(w.L,v,.01),.026) for v in(.02,.36,.70)]
    for a,b in((y0,m),(y1,m)):
        q=[V(x0,a,1.02),V(x1,a,1.02),V(x1,b,1.62),V(x0,b,1.62)]; h.quad(q if a<b else [q[1],q[0],q[3],q[2]],'magic',.80,V(0,-1 if a<b else 1,1),.6); [h.bar(q[0].lerp(q[1],i/3),q[3].lerp(q[2],i/3),.024) for i in range(4)]; h.bar(q[0].lerp(q[3],.5),q[1].lerp(q[2],.5),.018)
    h.face([V(x0,y1,1.02),V(x0,y0,1.02),V(x0,m,1.62)],'magic',.72,V(-1,0,0)); h.bar((x0-.05,m,1.63),(x1,m,1.63),.045,'shutter')
    bed(h,-1.72,-.10,-1.55,-.72,4); plaque(h,(1.42,-.58,1.48),'leaf',.22,-.18)
    for u in(.95,1.12,2.02,2.18): p=W[0].at(u,.98,.12); h.solid(tuple(p-V(0,0,.13)),(.055,.05,.12),('leaf','bloom','leaf','gold')[int(u*10)%4],lambda d:.8+.25*d.z,dabs.ICO1,.25)
    bench(h,1.12,-1.15,.95,.42,.52); h.limb([(.88,-1.15,.59),(.88,-1.15,.72)],[.07,.13],'stone',10,1.1); bottles(h,1.10,-1.12,.59,3); climb(h,[(1.62,-.22,0),(1.58,-.26,.5),(1.64,-.28,1.0),(1.45,-.42,1.35),(1.10,-.30,1.62)],.045,.05,.10,.35); shroom(h,.38,-1.35,.9); crystal(h,1.66,-.72,.7,3)
@work('bakery','b8683f')
def _(h,s):
    # the baker's house with a great round oven that has a hat of its own
    W=shell(h,-1.62,.42,-.25,1.42,.18,1.20,'t'); G=swoop(h,-1.62,.42,-.25,1.42,1.20,3.05,'y',over=.26,ends=.26,lift=.07,k=1.5,flat=.52); h.door(W[0],.50,.50,.98,'sand',False,True); h.window(W[0],1.42,.34,.62,.46,False); h.window(G[0],1.02,.14,.32,.44,True,True); moon(h,G[0],1.02,.94,.12); [h.window(W[3],u,.32,.34,.42,True) for u in(.5,1.2)]
    A=drum(h,1.12,.62,.68,0,1.05,'s',10); eaves(h,1.12,.62,.68,1.05,10,.14); hat(h,1.12,.62,.68,1.05,1.95,.20,(0,0),10,1.15,.6); tall(h,1.12,.62,1.55,2.75,.36,5)
    w,u=at(A,0); h.quad([w.at(u-.17,.30,.06),w.at(u+.17,.30,.06),w.at(u+.17,.66,.06),w.at(u-.17,.66,.06)],'timber',.35,w.n); h.solid(tuple(w.at(u,.40,.08)),(.13,.05,.10),'gold',lambda d:1.45); h.solid(tuple(w.at(u,.37,.10)),(.07,.05,.07),'cloth',lambda d:1.4); [h.block(tuple(w.at(u,v,.06)),(.50,.12,.09),'sand',0,1.0) for v in(.20,.67)]
    awning(h,-.65,.42,-1.05,-.30,1.12,1.36,6); bench(h,-.12,-.80,1.0,.42,.58); loaves(h,-.45,-.80,.70); plaque(h,(-1.52,-.68,1.52),'bread',.25,-.29)
    for x,y in((-1.42,-.72),(-1.68,-1.02),(-1.30,-1.12)): s['sack'](h,x,y,.2,'plaster')
    h.logs(1.35,-.95,0,.8,2,.10,'x'); h.bar((1.72,-.35,0),(1.72,-.30,1.30),.022,'plank'); h.block((1.72,-.30,1.28),(.24,.03,.3),'plank',0,1.1); step(h,-1.12,-.46,.62); lantern(h,(.62,-.34,1.45),.08,.9)
@work('pasture','a5603c')
def _(h,s):
    # a paddock; the middle stays open for the animals. A small white barn and a dove tower stand at the back
    E=2.72
    def rail(a,b):
        a,b=V(*a,0),V(*b,0); n=max(1,round((b-a).length/1.1))
        for i in range(n+1): p=a.lerp(b,i/n); h.limb([p-V(0,0,.05),p+V(0,0,.78)],[.075,.065],'timber',7,1.0); cap(h,p+V(0,0,.78),V(0,0,1),.065)
        for z in(.30,.58):
            for i in range(n): h.bar(a.lerp(b,i/n)+V(0,0,z),a.lerp(b,(i+1)/n)+V(0,0,z),.045,'plank',1.0,6)
    for a,b in(((-.65,-E),(-E,-E)),((-E,-E),(-E,E)),((-E,E),(E,E)),((E,E),(E,-E)),((E,-E),(.65,-E))): rail(a,b)
    for z in(.24,.46,.68): h.bar((.65,-E,z),(1.05,-E+1.05,z),.035,'plank',1.05)
    h.bar((.65,-E,.2),(1.05,-E+1.05,.70),.03); h.bar((1.05,-E+1.05,.15),(1.05,-E+1.05,.75),.04)
    for x in(-.65,.65): h.bar((x,-E,0),(x,-E,1.55),.06)
    h.bar((-.80,-E,1.50),(.80,-E,1.50),.05); plaque(h,(0,-E,1.18),'wheat',.22); lantern(h,(-.52,-E,1.50),.05,.8); lantern(h,(.52,-E,1.50),.05,.8)
    W=shell(h,-2.42,-.70,1.15,2.45,.14,1.08,'t'); G=swoop(h,-2.42,-.55,1.15,2.45,1.08,2.35,'x',over=.28,ends=.20,lift=.06,k=1.45,flat=.52,close=(1,0)); h.door(W[0],1.15,.72,.86,'timber',False,color='shutter'); moon(h,W[0],.40,.50,.16,True); moon(h,G[0],.65,.42,.14); brow(h,-1.60,-.94,1.10,1.75,1.12,1.86,.12)
    A,B=turret(h,-.32,1.95,.40,1.35,0,1.95,3.10,9,None,.06); [h.quad([w.at(u-.07,.22,.06),w.at(u+.07,.22,.06),w.at(u+.07,.40,.06),w.at(u-.07,.40,.06)],'timber',.35,w.n) for w,u in(at(B,k) for k in(0,1,-1,2))]
    h.block((1.5,2.2,.18),(1.3,.44,.24),'plank',0,.95); h.block((1.5,2.2,.34),(1.14,.30,.09),'stone',0,1.25); hay(h,2.15,1.3,.36,.83)
@work('weaver','5f6fae')
def _(h,s):
    # a tall narrow house with dyed cloth over its front, a low loom hall beside it
    W=shell(h,-1.55,.12,-.15,1.42,.18,1.12,'s'); T=floor2(h,-1.55,.12,-.15,1.42,1.12,1.98,'t',.11); G=swoop(h,-1.66,.23,-.26,1.42,1.98,3.70,'y',over=.24,ends=.24,lift=.07,k=1.5,flat=.52); h.door(W[0],.45,.48,.92,'sand',False,True); h.window(G[0],.95,.12,.30,.42,False,True); moon(h,G[0],.95,.88,.11); h.window(T[3],.8,.24,.34,.42,True); h.window(W[0],1.18,.30,.36,.40,False,True)
    w=shell(h,.12,1.78,.10,1.42,.16,1.02,'t'); g=swoop(h,.0,1.78,.10,1.42,1.02,2.05,'x',over=.24,ends=.18,lift=.06,close=(0,1)); h.window(w[0],.85,.28,.62,.44,True,True); moon(h,g[0],.66,.36,.13); moon(h,w[1],.66,.50,.16); tall(h,-1.10,1.05,2.2,3.75,.32,4)
    # cloth hangs from a beam under the gable
    for x in(-1.50,.05): h.bar((x,-.30,1.94),(x,-.72,1.94),.030)
    h.bar((-1.68,-.68,1.94),(.24,-.68,1.94),.030)
    for x,c,l in((-1.42,'cloth',.62),(-.98,'gold',.74),(-.54,'shutter',.66),(-.14,'bloom',.56)): [h.cloth((x,-.69+o,1.93),(x+.34,-.69+o,1.93),l,c,0,1.0 if o<.01 else .85,(0,-1 if o<.01 else 1,.2)) for o in(0,.02)]
    # a loom and two vats of dye
    for x in(.55,1.62): h.bar((x,-1.15,0),(x,-1.15,1.35),.045); h.block((x,-1.15,0),(.10,.46,.08),'timber')
    h.bar((.46,-1.15,1.30),(1.71,-1.15,1.30),.04); h.bar((.46,-1.15,.30),(1.71,-1.15,.30),.04); [h.bar((.69+i*.066,-1.15,.32),(.69+i*.066,-1.15,1.28),.007,'plaster',1.0) for i in range(13)]
    for o,l,m in((-.02,1.05,-1),(.02,.9,1)): q=[V(.67,-1.15+o,.34),V(1.51,-1.15+o,.34),V(1.51,-1.15+o,.80),V(.67,-1.15+o,.80)]; h.quad(q if m<0 else q[::-1],'shutter',l,V(0,m,.1))
    for z in(.46,.62): h.quad([V(.67,-1.18,z),V(1.51,-1.18,z),V(1.51,-1.18,z+.05),V(.67,-1.18,z+.05)],'gold',1.0,V(0,-1,.1))
    for x,y,c in((-1.40,-1.25,'cloth'),(-.95,-1.42,'shutter')): h.barrel(x,y,.23,.40); cap(h,V(x,y,.402),V(0,0,1),.18,c,1.2)
    fleece(h,-.32,-1.30,.16,.2); fleece(h,-.10,-1.05,.14,.17); plaque(h,(.42,-.72,1.60),'spool',.21,-.05)
@work('orchard','a65644')
def _(h,s):
    # a round fruit house in a garden of young trees
    A,B=turret(h,-1.72,1.68,.74,.92,0,1.42,3.05,10); h.door(*at(A,1),.42,.84,'sand',False,True); [moon(h,*at(A,k),.50,.13) for k in(-1,3)]; [h.window(*at(B,k),.10,.24,.30,False,False) for k in(0,2,-2)]; tall(h,-2.18,2.12,1.3,2.45,.30,3)
    for x,y,r,c in((-1.75,-.75,.62,'cloth'),(.35,-.35,.70,'cloth'),(1.95,.55,.66,'gold'),(.75,1.75,.62,'gold'),(1.85,-1.55,.58,'cloth')):
        h.limb([(x,y,0),(x,y,.6),(x,y,1.05)],[.11,.09,.07],'timber',8,.95); h.bar((x+.26,y,0),(x+.26,y,1.05),.028); h.bar((x,y,.72),(x+.26,y,.72),.012,'sand'); crown(h,x,y,1.42,r,c)
    lantern(h,(.10,-.72,1.22),.10,.8); lantern(h,(1.70,.20,1.20),.10,.8)
    for m in(-1,1): h.bar((.22+m*.17,-1.0,0),(.26+m*.12,-.60,1.35),.028,'plank')
    for i in range(5): t=(i+.7)/5.4; h.bar((.05+.07*t,-1.0+.4*t,1.35*t),(.39-.01*t,-1.0+.4*t,1.35*t),.022,'plank')
    for x,y,c in((-.75,-1.95,'cloth'),(-.2,-2.1,'gold'),(-1.25,-2.1,'cloth')): s['crate'](h,x,y,0,.42,.0); [berry(h,(x-.12+.12*(k%3),y-.08+.16*(k//3),.45),.08,c) for k in range(6)]
    E=2.75; h.fence([(-.4,-E),(-E,-E),(-E,.6)],.5); h.fence([(.6,-E),(E,-E),(E,E),(-.4,E)],.5)
@work('training_yard','b5433a')
def _(h,s):
    # a stone hall with a red tower, a ring of sand, straw men and targets
    W=shell(h,-2.50,-.55,1.10,2.45,.14,1.18,'s'); G=swoop(h,-2.50,-.40,1.10,2.45,1.18,2.55,'x',over=.28,ends=.20,lift=.06,k=1.45,flat=.52,close=(1,0)); h.door(W[0],1.35,.56,.92,'timber',False,color='shutter'); h.window(W[0],.50,.36,.38,.40,True); moon(h,G[0],.67,.45,.14)
    A,B=turret(h,-.18,1.80,.62,2.10,0,2.85,4.55,10,'cloth'); [h.slit(*at(A,k),v) for k in(0,1,-1,2) for v in(.55,1.35)]; [h.window(*at(B,k),.20,.24,.42,False) for k in(0,2,-2,4)]; plaque(h,tuple(A[0].at(A[0].L/2,1.30,.10)),'shield',.27)
    def dummy(x,y):
        h.bar((x,y,0),(x,y,1.15),.055,'timber',.95,6); h.limb([(x-.5,y,.97),(x+.5,y,.97)],[.045,.045],'timber',6,1.0); puff(h,(x,y,.80),.25,'hay',110,.075,1.3,long=2.2); h.solid((x,y,1.30),(.17,.16,.18),'sand',lambda d:.85+.2*d.z,dabs.ICO2,.06); h.limb([(x,y,.70),(x,y,.76)],[.26,.255],'timber',10,.85); h.limb([(x,y,1.38),(x,y,1.50)],[.18,.05],'iron',10,1.05)
    dummy(-1.7,-.5); dummy(-.45,.05)
    def target(x,y):
        for e in(-.36,.36): h.bar((x+e,y+.05,0),(x+e*.55,y,1.45),.036)
        h.bar((x,y+.5,0),(x,y+.02,1.35),.036); c=V(x,y-.05,.92); n=V(0,-1,0); h.limb([c-n*.05,c+n*.05],[.44,.44],'hay',16,1.0)
        for r,col in((.42,'plaster'),(.28,'cloth'),(.13,'gold')): h.face([c+n*(.056+.004*(1-r))+V(r*math.cos(k*math.tau/16),0,r*math.sin(k*math.tau/16)) for k in range(16)],col,1.05,n)
    target(1.20,2.10); target(2.20,2.10)
    for k in range(9): a,b=math.tau*k/9,math.tau*(k+.90)/9; h.limb([(1.15+1.30*math.cos(a),-1.0+1.30*math.sin(a),.10),(1.15+1.30*math.cos(b),-1.0+1.30*math.sin(b),.10)],[.10,.10],'timber' if k%2 else 'plank',8,1.0)
    h.face([V(1.15+1.18*math.cos(k*math.tau/18),-1.0+1.18*math.sin(k*math.tau/18),.07) for k in range(18)],'sand',.90,V(0,0,1)); q=random.Random(3); [h.facing_dab(V(1.15+t*math.cos(a),-1.0+t*math.sin(a),.09),.07,.03,'hay',.9,V(0,0,1)) for a,t in((q.uniform(0,6.28),q.uniform(.75,1.05)) for _ in range(40))]
    for k in(1,3,5,7): a=math.tau*k/8; x,y=1.15+1.42*math.cos(a),-1.0+1.42*math.sin(a); h.bar((x,y,0),(x,y,1.05),.05); lantern(h,(x,y,1.10),.0,.8)
    for x in(-2.45,-1.35): h.bar((x,-1.9,0),(x,-1.9,.85),.045)
    h.bar((-2.55,-1.9,.78),(-1.25,-1.9,.78),.035)
    for i in range(5): x=-2.3+i*.2; h.bar((x,-1.97,.02),(x,-1.95,.98),.024,'iron' if i%2 else 'plank',1.1); h.bar((x-.08,-1.98,.64),(x+.08,-1.98,.64),.018,'gold')
    h.fence([(-.5,-2.75),(-2.75,-2.75),(-2.75,.8)],.5); h.fence([(.6,-2.75),(2.75,-2.75),(2.75,2.75),(.7,2.75)],.5)
@work('carver','4f7f6a')
def _(h,s):
    # a high gable, an open workshop beside it and a carved pole of animals
    W=shell(h,-1.62,.10,-.10,1.45,.18,1.15,'t'); G=swoop(h,-1.62,.10,-.10,1.45,1.15,3.20,'y',over=.26,ends=.28,lift=.07,k=1.55,flat=.50); h.door(W[0],.52,.50,.96,'timber',False,color='shutter'); h.window(W[0],1.28,.32,.40,.42,False,True); h.window(G[0],.86,.14,.30,.44,True,True); moon(h,G[0],.86,.98,.11); h.window(W[3],.8,.30,.36,.42,True)
    g=shelter(h,.18,1.80,-.30,1.45,1.18,2.15,'y',(1,1)); moon(h,g[0],.81,.34,.13); bench(h,1.0,.35,1.1,.5,.56); [(h.solid((x,.33,.70),(.10,.06,.07),'plank',lambda d:1.0+.2*d.z),h.solid((x+.08,.33,.78),.045,'plank',lambda d:1.05+.2*d.z)) for x in(.65,.95,1.25)]; h.logs(1.0,1.10,0,1.2,2,.12,'x'); tall(h,-1.10,1.10,1.7,3.15,.32,3)
    # the pole: an owl on a bear on a stone
    x,y=1.52,-1.10; h.block((x,y,0),(.52,.52,.14),'stone',0,1.0); h.limb([(x,y,.12),(x,y,.46),(x,y,.80)],[.21,.24,.19],'plank',12,.95); h.solid((x,y,.98),(.21,.20,.20),'plank',lambda d:.92+.2*d.z,dabs.ICO2,.02); [h.solid((x+m*.15,y,1.15),.06,'plank') for m in(-1,1)]; h.solid((x,y-.19,.93),(.09,.07,.065),'sand'); h.solid((x,y-.25,.95),.026,'timber'); [h.solid((x+m*.08,y-.17,1.05),.024,'timber') for m in(-1,1)]
    h.solid((x,y,1.34),(.17,.15,.21),'sand',lambda d:.85+.2*d.z,dabs.ICO2,.02); [(h.solid((x+m*.07,y-.13,1.42),.045,'gold'),h.solid((x+m*.07,y-.17,1.42),.02,'iron'),h.limb([(x+m*.10,y,1.50),(x+m*.12,y,1.60)],[.035,.004],'plank',5)) for m in(-1,1)]
    # a bear, half finished
    h.limb([(-.35,-1.15,0),(-.35,-1.15,.30)],[.27,.25],'timber',10,.95); cap(h,V(-.35,-1.15,.30),V(0,0,1),.25); h.solid((-.35,-1.15,.58),(.22,.19,.30),'plank',lambda d:.85+.25*d.z,dabs.ICO2,.03); h.solid((-.35,-1.19,.96),(.16,.15,.15),'plank',lambda d:.9+.2*d.z,dabs.ICO2,.03)
    for m in(-1,1): h.solid((-.35+m*.12,-1.17,1.09),.05,'plank'); h.solid((-.35+m*.19,-1.24,.62),(.07,.09,.15),'plank',lambda d:.9+.2*d.z)
    h.solid((-.35,-1.33,.93),(.07,.06,.05),'timber'); hay(h,-1.05,-1.25,.28,.32); plaque(h,(.02,-.60,1.55),'chisel',.22,-.14); lantern(h,(-1.50,-.52,1.42),.08,.9); h.bar((-1.50,-.14,1.42),(-1.50,-.56,1.42),.020,'iron'); step(h,-1.10,-.32,.62)
@work('tailor','98525c')
def _(h,s):
    # a town house under two gables, one higher than the other
    W=shell(h,-1.55,1.10,-.05,1.45,.18,1.12,'s'); T=floor2(h,-1.55,1.10,-.05,1.45,1.12,1.95,'t',.11); a=swoop(h,-1.66,-.18,-.16,1.45,1.95,3.65,'y',over=.20,ends=.24,lift=.07,k=1.5,flat=.52); b=swoop(h,-.18,1.21,-.16,1.45,1.95,3.05,'y',over=.20,ends=.24,lift=.07,k=1.5,flat=.52)
    h.window(a[0],.74,.12,.30,.44,False,True); moon(h,a[0],.74,.92,.11); moon(h,b[0],.70,.40,.16); [h.window(T[0],u,.22,.34,.44,True,True) for u in(.72,2.10)]; h.window(T[1],.8,.22,.36,.42,True,True); h.window(T[3],.8,.22,.36,.42,True); h.window(W[1],.8,.30,.36,.42,True)
    h.door(W[0],.55,.50,.92,'sand',False,True); h.window(W[0],1.75,.28,.95,.52,False); awning(h,-.42,1.15,-.85,-.15,.98,1.10,8); tall(h,1.02,1.08,1.9,3.35,.34,4)
    for x,y,c in((-.62,-1.05,'shutter'),(1.52,-.55,'gold')): h.bar((x,y,0),(x,y,.55),.035); h.block((x,y,0),(.36,.36,.05),'timber',0,1); h.limb([(x,y,.42),(x,y,.72),(x,y,.95),(x,y,1.12),(x,y,1.22)],[.27,.18,.15,.18,.07],c,12,1.05); h.limb([(x,y,.80),(x,y,.85)],[.165,.16],'sand',12,1.0); h.solid((x,y,1.30),.055,'timber')
    bench(h,.42,-1.15,1.15,.44,.52)
    for i,c in enumerate(('cloth','shutter','gold','leaf')): x=.02+i*.24; h.limb([(x,-1.36,.67),(x,-.94,.67)],[.085,.085],c,10,1.05); cap(h,V(x,-1.36,.67),V(0,-1,0),.083,c,1.2)
    plaque(h,(-1.52,-.60,1.52),'spool',.24,-.12); lantern(h,(-.62,-.58,1.55),.08,.9); h.bar((-.62,-.12,1.55),(-.62,-.62,1.55),.020,'iron'); house_kit.pot(h,-1.52,-.55,.12,.2,'roof','bloom'); step(h,-1.0,-.28,.62); climb(h,[(1.24,-.10,0),(1.20,-.14,.6),(1.26,-.20,1.2),(1.18,-.24,1.8)],.045,.05,.09,.2)
@work('bell_hall','a5453a')
def _(h,s):
    # an open bell tower on a round stone house, buckets for the fire below
    x,y=0,.42; A=drum(h,x,y,.98,0,1.35,'s',10); eaves(h,x,y,.98,1.38,10,.12); r=lambda q,k,z:V(x+q*math.cos(math.tau*k/10-math.pi/2),y+q*math.sin(math.tau*k/10-math.pi/2),z)
    h.face([r(1.14,k-.5,1.44) for k in range(10)],'plank',1.0,V(0,0,1)); [h.quad([r(1.14,k-.5,1.36),r(1.14,k+.5,1.36),r(1.14,k+.5,1.44),r(1.14,k-.5,1.44)],'timber',.95,r(1,k,0)-V(x,y,0)) for k in range(10)]
    for k in range(0,10,2): h.bar(r(.94,k+.5,1.42),r(.94,k+.5,2.95),.065); h.bar(r(.94,k+.5,2.62),r(.94,k+1.0,2.93),.032); h.bar(r(.94,k+.5,2.62),r(.94,k,2.93),.032)
    for k in range(10): h.bar(r(1.02,k-.5,1.80),r(1.02,k+.5,1.80),.028); h.bar(r(1.02,k-.5,1.44),r(1.02,k-.5,1.82),.026); h.bar(r(.94,k-.5,2.95),r(.94,k+.5,2.95),.055)
    c=hat(h,x,y,.95,2.95,4.75,.30,(0,0),10,1.65,.26); knob(h,c,.40)
    h.bar(r(.94,2.5,2.90),r(.94,7.5,2.90),.055); h.limb([(x,y,2.86),(x,y,2.76),(x,y,2.52),(x,y,2.30),(x,y,2.20)],[.07,.20,.25,.34,.39],'gold',16,1.12); h.solid((x,y,2.16),.075,'iron'); h.bar((x,y,2.14),(x,y,1.46),.012,'sand')
    h.door(*at(A,0),.50,1.02,'sand',False,True); [moon(h,*at(A,k),.66,.15) for k in(2,-2)]; step(h,0,-.70,.72)
    for m in(-1,1): h.bar((-1.55,.42+m*.17,0),(-1.10,.42+m*.15,1.50),.03,'plank')
    for i in range(6): t=(i+.6)/6; h.bar((-1.55+.45*t,.25,1.5*t),(-1.55+.45*t,.59,1.5*t),.024,'plank')
    bench(h,1.30,-.85,.9,.4,.42); [bucket(h,*p) for p in((1.10,-.85,.49),(1.45,-.85,.49),(.62,-1.25,0),(1.05,-1.42,0),(1.48,-1.38,0))]; h.barrel(-1.35,-.70,.26,.7); h.barrel(1.55,1.2,.24,.65); lantern(h,(.62,-.92,1.36),.08,.95); lantern(h,(-.62,-.92,1.36),.08,.95); climb(h,[(-.86,-.32,0),(-.80,-.38,.5),(-.88,-.32,1.0),(-.76,-.52,1.45)],.045,.05,.09,.2)
@work('infirmary','4e9a8a')
def _(h,s):
    # the house of healing: a white ward, a porch gable with the cross, a tower with a hat, beds in the fresh air
    W=shell(h,-1.95,1.05,.20,2.15,.18,1.32,'t'); G=swoop(h,-1.95,1.05,.20,2.15,1.32,3.20,'x',over=.32,ends=.24,lift=.08,k=1.45,flat=.52); h.window(W[0],2.62,.32,.42,.54,True,True); [h.window(W[1],u,.32,.36,.50,True) for u in(.5,1.4)]; h.window(W[3],1.3,.32,.40,.50,True); [moon(h,g,.97,.62,.18) for g in G]; brow(h,.35,1.05,.14,1.0,1.36,2.22,.14)
    P=shell(h,-1.10,.15,-.55,.30,.18,1.38,'t'); g=swoop(h,-1.10,.15,-.55,1.1,1.38,2.85,'y',over=.22,ends=.22,lift=.06,k=1.5,flat=.52,close=(1,0)); rounddoor(h,P[0],.625,.47); cross(h,tuple(g[0].at(.625,.46,.07)),.27,(0,-1,0)); step(h,-.47,-.82,1.0); h.window(P[1],.42,.34,.28,.44,False)
    A,B=turret(h,-2.10,.35,.56,1.35,0,2.30,4.05,10,None,.07); [moon(h,*at(A,k),.72,.14,k==0) for k in(0,-2)]; [h.window(*at(B,k),.24,.26,.44,False,k==0) for k in(0,1,-2)]
    shelter(h,1.10,2.72,-.25,2.05,1.22,2.20,'x',(0,1)); cot(h,1.52,.85); cot(h,2.25,.85,0,'cloth'); tall(h,-.90,1.75,2.2,3.75,.36,5)
    bed(h,-2.45,-1.05,-1.75,-.95,4); bench(h,1.15,-1.15,1.2,.44,.52); bottles(h,.72,-1.12,.59,4); h.limb([(1.55,-1.15,.59),(1.55,-1.15,.72)],[.12,.17],'stone',10,1.1); crystal(h,.42,-.92,.8,3); lantern(h,(-1.12,-.98,1.42),.08); lantern(h,(.17,-.98,1.42),.08); [h.bar((x,-.55,1.42),(x,-1.02,1.42),.020,'iron') for x in(-1.12,.17)]
    for k,l in enumerate((.62,.46)): h.block((2.3,-1.7,k*.09),(.95-k*.12,l,.09),'plaster',0,1.0)
    h.barrel(2.62,-.72,.19,.48); climb(h,[(1.10,.12,0),(1.05,.08,.5),(1.12,.04,1.0),(.95,-.02,1.35)],.045,.05,.09,.3)
@work('potion_shop','8a5a9a')
def _(h,s):
    # the potion maker's round house under a great hat, a giant glowing flask, a cauldron and shelves of bottles
    x,y=-.55,.75; A=drum(h,x,y,1.20,0,1.20,'s',12); eaves(h,x,y,1.20,1.20,12,.14); B=drum(h,x,y,1.30,1.20,2.15,'t',12); eaves(h,x,y,1.30,2.15,12,.16); c=hat(h,x,y,1.30,2.15,4.70,.32,(0,0),12,1.75,.22); knob(h,c); h.solid(c+V(0,0,.26),.07,'magic')
    rounddoor(h,A[0],A[0].L/2,.46); step(h,x,y-1.38,.9); [h.window(*at(B,k),.22,.32,.46,False,True) for k in(0,1,-1)]; [moon(h,*at(B,k),.46,.18) for k in(3,-3,5)]; [moon(h,*at(A,k),.60,.15) for k in(-2,-4)]
    W=shell(h,.55,2.25,.10,1.75,.18,1.18,'t'); G=swoop(h,.40,2.25,.10,1.75,1.18,2.60,'x',over=.28,ends=.22,lift=.07,k=1.5,flat=.52,close=(0,1)); h.window(W[0],1.0,.30,.62,.50,True,True); moon(h,G[0],.82,.46,.16); h.window(W[1],.85,.30,.36,.44,True,True); brow(h,1.20,1.90,.04,.80,1.22,2.02,.14); tall(h,1.95,1.30,1.7,3.05,.34,5)
    # a turret on a bracket at the back
    tx,ty=-1.72,1.45; h.limb([(tx+.35,ty-.25,1.0),(tx+.10,ty-.08,1.5),(tx,ty,1.9)],[.05,.22,.38],'stone',12,.8); t=drum(h,tx,ty,.40,1.90,3.00,'t',9); m=hat(h,tx,ty,.40,3.00,4.15,.18,(0,0),9); knob(h,m); [h.window(*at(t,k),.50,.18,.32,False) for k in(0,-2)]
    # the flask hangs from an iron arm
    fx,fy=.62,-1.18; h.bar((fx-.25,-.35,2.32),(fx,fy-.04,2.32),.045); h.bar((fx-.22,-.36,1.92),(fx-.10,-.80,2.30),.028); h.bar((fx,fy,2.30),(fx,fy,2.16),.012,'iron'); h.solid((fx,fy,1.76),(.27,.27,.26),'magic',lambda d:.95+.25*d.z,dabs.ICO2,0); h.limb([(fx,fy,1.98),(fx,fy,2.08)],[.10,.08],'plaster',10,1.1); h.limb([(fx,fy,2.07),(fx,fy,2.16)],[.085,.095],'plank',10,1.0)
    # the counter
    awning(h,-2.55,-1.15,-1.30,-.45,1.22,1.52,7); bench(h,-1.85,-1.0,1.35,.46,.58); bottles(h,-2.38,-.95,.65,7,.175); h.solid((-1.32,-1.02,.78),.12,'magic',lambda d:1.0+.2*d.z)
    # a cauldron on a fire of crystals
    h.solid((1.55,-1.05,.42),(.34,.34,.28),'iron',lambda d:.85+.35*d.z,dabs.ICO2,0); h.limb([(1.55,-1.05,.60),(1.55,-1.05,.66)],[.31,.33],'iron',14,1.1); cap(h,V(1.55,-1.05,.665),V(0,0,1),.28,'magic',1.1); [h.solid((1.55+a,-1.05+b,.70),q,'magic') for a,b,q in((.08,.05,.06),(-.10,-.04,.05),(0,-.12,.04))]; [h.bar((1.55+.24*math.cos(a),-1.05+.24*math.sin(a),0),(1.55+.20*math.cos(a),-1.05+.20*math.sin(a),.25),.03,'iron') for a in(.5,2.6,4.7)]
    crystal(h,2.25,-.75,1.2); crystal(h,2.05,-.52,.8,3); shroom(h,2.28,-1.35,1.2); shroom(h,2.05,-1.52,.8); shroom(h,.95,-1.55,.9,'shutter'); climb(h,[(-1.78,.05,0),(-1.70,-.05,.6),(-1.80,-.02,1.2),(-1.72,-.22,1.8),(-1.60,-.40,2.3)],.05,.045,.10,.25); lantern(h,(-1.10,-.62,2.12),.12); lantern(h,(-.02,-.62,2.12),.12)
def arena(h,s,stone):
    """a ring of sand inside a low fence, seats on three sides, a red roof over the back row and a table for bets by the gate"""
    q=random.Random(7); F=3.42; T=4.86
    h.face([V(3.36*math.cos(k*math.tau/40),3.36*math.sin(k*math.tau/40),.05) for k in range(40)],'sand',1.0,V(0,0,1))
    for i in range(150): a,r=q.uniform(0,math.tau),3.2*math.sqrt(q.random()); h.facing_dab(V(r*math.cos(a),r*math.sin(a),.055+.0001*i),q.uniform(.07,.22),q.uniform(.03,.07),'sand',q.uniform(.86,1.10),V(0,0,1))
    h.face([V(x*w,y,.045) for y,w in((-3.1,1.1),(-4.95,1.25)) for x in((-1,1) if y>-4 else (1,-1))],'sand',.94,V(0,0,1))
    # the fence, open towards the front
    n=28; ring=[(F*math.cos(math.tau*k/n-math.pi/2),F*math.sin(math.tau*k/n-math.pi/2)) for k in range(n)]; gap=2
    for k in range(gap,n-gap+1):
        x,y=ring[k%n]
        if stone: h.block((x,y,0),(.40,.40,.86),'stone',math.tau*k/n,1.0); h.block((x,y,.86),(.50,.50,.12),'sand',math.tau*k/n,1.05)
        else: h.bar((x,y,0),(x,y,.98),.075,'timber',1.0,8); cap(h,V(x,y,.98),V(0,0,1),.08)
        if k<n-gap:
            a,b=ring[k%n],ring[(k+1)%n]
            if stone: h.limb([(a[0],a[1],.36),(b[0],b[1],.36)],[.30,.30],'stone',8,.95); h.limb([(a[0],a[1],.70),(b[0],b[1],.70)],[.16,.16],'sand',8,1.0)
            else: [h.limb([(a[0],a[1],z),(b[0],b[1],z)],[.055,.055],'plank',7,1.0+.05*(z>.6)) for z in(.42,.80)]
    # seats: planks on logs, or two steps of cut stone
    def seat(a,b,z,wide):
        a,b=V(*a),V(*b); d=(b-a).normalized(); o=V(-d.y,d.x,0)*wide/2
        if stone: h.block(((a.x+b.x)/2,(a.y+b.y)/2,0),(abs(b.x-a.x) or wide,abs(b.y-a.y) or wide,z),'stone',0,.98); h.block(((a.x+b.x)/2,(a.y+b.y)/2,z),((abs(b.x-a.x) or wide)+.06,(abs(b.y-a.y) or wide)+.06,.09),'plank',0,1.05)
        else:
            h.block(((a.x+b.x)/2,(a.y+b.y)/2,z-.10),(abs(b.x-a.x) or wide,abs(b.y-a.y) or wide,.10),'plank',0,1.05)
            m=max(2,int((b-a).length/1.3)+1); [h.block((a.x+(b.x-a.x)*(i+.15)/(m-.7),a.y+(b.y-a.y)*(i+.15)/(m-.7),0),(.26,.26,z-.10),'timber',0,.95) for i in range(m)]
    for m in(-1,1): seat((m*3.98,-1.9,0),(m*3.98,1.9,0),.42,.42); seat((m*4.52,-2.2,0),(m*4.52,2.2,0),.80,.46)
    seat((-2.5,3.92,0),(2.5,3.92,0),.42,.42); seat((-2.9,4.46,0),(2.9,4.46,0),.80,.46)
    # the red roof over the back row
    for x in(-3.1,0,3.1):
        for y in(3.66,4.78): h.block((x,y,0),(.24,.24,.16),'stone',0,1.0); h.bar((x,y,.1),(x,y,2.34),.07,'timber',1.0,8)
    for y in(3.66,4.78): h.bar((-3.3,y,2.30),(3.3,y,2.30),.065,'timber')
    swoop(h,-3.2,3.2,3.62,4.82,2.34,3.30,'x',over=.24,ends=.22,lift=.05,k=1.4,flat=.55,close=(1,1))
    # the gate, its shield and two lanterns
    for m in(-1,1):
        x=m*1.30; h.block((x,-3.36,0),(.46,.46,.34),'stone',0,1.0); h.bar((x,-3.36,.2),(x,-3.36,2.62),.105,'timber',1.0,8); lantern(h,(m*.98,-3.40,1.92),.10,.9)
    h.block((0,-3.36,2.48),(3.30,.26,.24),'timber',0,1.0); h.block((0,-3.36,2.72),(3.50,.34,.08),'plank',0,1.05); plaque(h,(0,-3.62,2.42),'shield',.40)
    for x,y in((-4.55,-3.0),(4.55,-3.0)): post(h,x,y,2.05,.06); h.bar((x,y,1.98),(x*.90,y,1.98),.035,'timber'); lantern(h,(x*.90,y,1.96),.10,1.0)
    # bets by the gate: a table, two purses and a pile of coins
    h.block((3.10,-4.25,.62),(1.50,.70,.09),'plank',0,1.05); [h.block((3.10+m*.62,-4.25+k*.24,0),(.11,.11,.62),'timber',0,.95) for m in(-1,1) for k in(-1,1)]; h.cloth((2.40,-4.62,.68),(3.80,-4.62,.68),.38,'shutter',.0)
    for i in range(4): h.limb([(2.78+.18*(i%2),-4.30+.16*(i//2),.71),(2.78+.18*(i%2),-4.30+.16*(i//2),.79+.06*((i*3)%4))],[.075,.075],'gold',12,1.05)
    sack2=lambda x,y,c:(h.solid((x,y,.86),(.15,.14,.16),c,lambda d:.80+.2*d.z,dabs.ICO2,.05),h.limb([(x,y,.98),(x,y,1.10)],[.05,.09],c,8,1.0)); sack2(3.36,-4.22,'cloth'); sack2(3.66,-4.28,'shutter')
    # training things on the other side: a rack of swords and a straw man
    for x in(-3.80,-2.40): h.bar((x,-4.30,0),(x,-4.30,1.0),.055,'timber',1.0,8)
    h.bar((-3.92,-4.30,.88),(-2.28,-4.30,.88),.045); h.bar((-3.92,-4.30,.34),(-2.28,-4.30,.34),.04)
    for i in range(5): x=-3.56+i*.23; h.bar((x,-4.38,.10),(x,-4.38,1.12),.030,'iron',1.1); h.bar((x-.10,-4.39,.84),(x+.10,-4.39,.84),.024,'gold'); h.bar((x,-4.39,.86),(x,-4.39,1.14),.026,'door')
    x,y=-4.45,-4.20; h.bar((x,y,0),(x,y,1.2),.055,'timber',.95,8); h.limb([(x-.42,y,.98),(x+.42,y,.98)],[.045,.045],'timber',8,1.0); puff(h,(x,y,.82),.25,'hay',110,.075,1.3,long=2.2); h.solid((x,y,1.32),(.17,.16,.18),'sand',lambda d:.85+.2*d.z,dabs.ICO2,.03)
    if stone:
        for m in(-1,1): h.block((m*3.55,-3.05,0),(.62,.62,1.12),'stone',0,1.0); h.block((m*3.55,-3.05,1.12),(.74,.74,.12),'sand',0,1.05); h.limb([(m*3.55,-3.05,1.24),(m*3.55,-3.05,1.36),(m*3.55,-3.05,1.56)],[.14,.20,.34],'iron',12,1.0); h.solid((m*3.55,-3.05,1.58),(.24,.24,.07),'gold')
@work('arena','4a78a8')
def _(h,s): arena(h,s,False)
def _(h,s): arena(h,s,True)
M['h_arena']=(_,ROOFS['arena'],'4a78a8')
