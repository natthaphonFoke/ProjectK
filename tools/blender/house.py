import sys; sys.path.insert(0,sys.argv[1]); from lib import *
reset()
stone=mat('stone','6d6c6a','a5a29a',.9,3,.5); mort=mat('mort','55504a','6b655c',1); wood=mat('wood','4a2f1d','6f4a2d',.8,5,.5)
plas=mat('plas','d6c5a0','efe2c4',.95,2,.2); tile=mat('tile','8a3a24','c4623c',.7,4,.3); door=mat('door','5d3a20','80532f',.8,8,.4)
glow=mat('glow','ff9a30','ffc860',.5,2,0,0,2.2); iron=mat('iron','2b2b2e','45464a',.4,5,.1,.8)
W=2.3; H1=2.3; O=.32; W2=W+O; H2=4.4; pitch=2.9
box(mort,(0,0,H1/2),(2*W-.1,2*W-.1,H1))
def stones(axis):
    z=0
    while z<H1-.05:
        h=min(R.uniform(.24,.36),H1-z); x=-W
        while x<W-.02:
            w=R.uniform(.35,.75); w=W-x if W-x-w<.25 else w
            c=x+w/2; t=.16+R.uniform(-.02,.04)
            s=(w-.03,t,h-.03) if axis=='y' else (t,w-.03,h-.03)
            p=(c,-W,z+h/2) if axis=='y' else (W,c,z+h/2)
            box(stone,p,s,bevel=.04); x+=w
        z+=h
stones('y'); stones('x')
box(plas,(0,0,(H1+H2)/2),(2*W2-.1,2*W2-.1,H2-H1))
prism(plas,[(-W2+.05,-W2+.05,H2),(W2-.05,-W2+.05,H2),(0,-W2+.05,H2+pitch)],(0,2*W2-.1,0))
def beamY(a,b,w=.2):  # beam on the front (-Y) face from (x,z) to (x,z)
    (x1,z1),(x2,z2)=a,b; L=math.hypot(x2-x1,z2-z1)
    box(wood,((x1+x2)/2,-W2,(z1+z2)/2),(L,.16+R.uniform(0,.05),w),(0,-math.atan2(z2-z1,x2-x1),0))
def beamX(a,b,w=.2):
    (y1,z1),(y2,z2)=a,b; L=math.hypot(y2-y1,z2-z1)
    box(wood,(W2,(y1+y2)/2,(z1+z2)/2),(.16+R.uniform(0,.05),L,w),(math.atan2(z2-z1,y2-y1),0,0))
for b in (beamY,beamX):
    b((-W2-.08,H1+.08),(W2+.08,H1+.08),.26); b((-W2-.08,H2),(W2+.08,H2),.24)
    for x in(-W2,-.9,.9,W2): b((x,H1),(x,H2),.24)
    b((-2.5,H1+.2),(-1.75,H2-.1),.16); b((2.5,H1+.2),(1.75,H2-.1),.16)
beamY((0,H2),(0,H2+pitch-.2)); beamY((-1.5,H2+.1),(-.1,H2+1.4),.16); beamY((1.5,H2+.1),(.1,H2+1.4),.16)
beamY((-1.35,H2+1.2),(1.35,H2+1.2),.18)
for i in range(7): box(wood,(-W2+.4+i*.74,-W-.18,H1-.1),(.2,.5,.2))
for i in range(7): box(wood,(W+.18,-W2+.4+i*.74,H1-.1),(.5,.2,.2))
def window(face,u,z,w=.7,h=.85):
    if face=='y': f=lambda a,b,d:((u+a,-W2-d,z+b)); S=lambda a,b,t:(a,t,b)
    else: f=lambda a,b,d:((W2+d,u+a,z+b)); S=lambda a,b,t:(t,a,b)
    box(glow,f(0,0,.0),S(w,h,.12),bevel=0)
    for a in(-w/2,w/2): box(wood,f(a,0,.05),S(.12,h+.2,.18))
    for b in(-h/2,h/2): box(wood,f(0,b,.05),S(w+.25,.12,.2))
    box(iron,f(0,0,.07),S(.035,h,.04),bevel=0)
    for b in(-.14,.14): box(iron,f(0,b,.07),S(w,.035,.04),bevel=0)
window('y',0,3.35); window('x',-0,3.35); window('x',1.35 if 0 else 0,3.35)
# door with stone arch
box(door,(-.55,-W-.08,.95),(1.05,.14,1.9))
for i in range(5): box(door,(-.97+i*.21,-W-.16,.95),(.19,.08,1.85),bevel=.02)
for z in(.5,1.4): box(iron,(-.62,-W-.22,z),(.8,.04,.09),bevel=.01)
ball(iron,(-.2,-W-.25,.95),(.07,.05,.07))
for i in range(9):
    t=math.pi*i/8; box(stone,(-.55+.72*math.cos(t),-W-.14,1.75+.55*math.sin(t)),(.28,.3,.3),(0,-t,0),.05)
for s in(-1,1):
    for z in(.2,.62,1.05,1.45): box(stone,(-.55+s*.72,-W-.14,z),(.28,.3,.38),bevel=.05)
box(stone,(-.55,-W-.5,.1),(1.6,.7,.2),bevel=.05)
# ground window on right
box(glow,(W+.05,.2,1.2),(.12,.55,.7),bevel=0)
for a in(-.32,.32): box(wood,(W+.1,.2+a,1.2),(.2,.12,.9))
for b in(-.4,.4): box(wood,(W+.1,.2,1.2+b),(.22,.8,.12))
# roof
rise=pitch+.15; run=W2+.55; ang=math.atan2(rise+.55,run); L=math.hypot(run,rise+.55); top=H2+pitch+.28
for s in(-1,1):
    box(wood,(s*run/2,0,top-(rise+.55)/2-.12),(L,2*W2+1.0,.12),(0,s*ang,0))
rows=15; cols=19
for r in range(rows):
    d=(r+.5)/rows*L
    for c in range(cols):
        y=-W2-.5+(c+.5+(r%2)*.5-.25)*(2*W2+1.0)/cols
        for s in(1,-1):
            if s==-1 and r>5: continue
            x=s*d*math.cos(ang); z=top-d*math.sin(ang)
            box(tile,(x+R.uniform(-.01,.01),y,z+R.uniform(0,.03)),(L/rows*1.35,(2*W2+1)/cols*.94,.09),(R.uniform(-.03,.03),s*(ang-.1),R.uniform(-.02,.02)),.03)
for c in range(12): limb(tile,(0,-W2-.55+c*.53,top+.03),(0,-W2-.55+c*.53+.55,top+.05),.17,.15)
for s in(-1,1): box(wood,(s*run/2,-W2-.5,top-(rise+.55)/2-.1),(L+.05,.14,.26),(0,s*ang,0))
# chimney
for z in range(9):
    for (dx,dy,sx,sy) in((-.2,-.22,.42,.36),(.24,-.22,.36,.36),(-.24,.22,.36,.36),(.2,.22,.42,.36)):
        box(stone,(-1.5+dx,1.2+dy,5.0+z*.31),(sx+.06,sy+.08,.3),bevel=.05)
box(stone,(-1.5,1.2,7.85),(1.15,1.15,.2),bevel=.05); box(iron,(-1.5,1.2,7.96),(.6,.6,.04),bevel=0)
camera((0,0,3.6),10.4,900,1000); render(sys.argv[2]+'/house.png')
