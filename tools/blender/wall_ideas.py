"""ภาพร่างกำแพงด้านหน้าให้เจ้าของเลือก (T119) ไม่ใช่ของในเกม ห้ามใส่เกมก่อนเจ้าของเลือก
รัน: python tools/blender/wall_ideas.py <ไฟล์ออก.glb>  ด้านนอกเมืองหันไปทาง -Y ประตูอยู่กลาง ปลายสองข้างเป็นหอธนูกับหอคอย"""
import math, random, sys
import bpy
import levels as L
from levels import V, bush, cone, hip, roof, gab, pole, puff, sheet, hem, dabs, long, four
L.M.clear(); model=L.model; Q=random.Random(11); TAU=math.tau
def shield(h,c,r,col='shutter',n=(0,-1,0)):
    c=V(*c); n=V(*n).normalized(); h.limb([c-n*.02,c+n*.03],[r,r],'timber',14,.95); u=n.cross(V(0,0,1)).normalized(); w=u.cross(n)
    h.face([c+n*.04+(u*math.cos(k*TAU/14)+w*math.sin(k*TAU/14))*r*.86 for k in range(14)],col,1.06,n); h.solid(tuple(c+n*.05),(r*.24,)*3,'gold',lambda d:1.0+.25*d.z)
def lamp(h,x,y,z): h.bar((x,y,z),(x,y,z-.14),.012,'iron'); h.block((x,y,z-.34),(.14,.14,.19),'gold',.2,1.4); h.block((x,y,z-.15),(.19,.19,.04),'iron',.2,.8)
def pennant(h,x,y,z,col='cloth',l=.62): h.bar((x,y,z),(x,y,z+.85),.025); h.face([V(x+.02,y,z+.82),V(x+l,y+.05,z+.68),V(x+.02,y,z+.48)],col,1.05,V(0,-1,0))
def banner(h,x,y,z,w=.36,l=.85,col='shutter'):
    h.face([V(x-w/2,y,z),V(x+w/2,y,z),V(x+w/2,y-.02,z-l*.78),V(x,y-.02,z-l),V(x-w/2,y-.02,z-l*.78)],col,1.05,V(0,-1,0)); h.bar((x-w/2-.06,y,z+.01),(x+w/2+.06,y,z+.01),.024); h.solid((x,y-.03,z-l*.42),(.085,.02,.085),'gold',lambda d:1.1)
def archway(h,x0,x1,y0,y1,zs,top,color='sand',rim='stone',flat=.85,n=10):
    """a wall with a round opening from the ground up to zs + rise"""
    c,r=(x0+x1)/2,(x1-x0)/2; p=lambda i,k=1.0:V(c+r*k*math.cos(math.pi*i/n),0,zs+r*k*flat*math.sin(math.pi*i/n)); v=lambda q,y,z=None:V(q.x,y,q.z if z is None else z)
    for i in range(n):
        a,b=p(i),p(i+1); A,B=p(i,1.17),p(i+1,1.17); l=Q.uniform(.96,1.1)
        for y,q in((y0,-1),(y1,1)):
            h.quad([v(a,y),v(b,y),v(b,y,top),v(a,y,top)],color,.93,V(0,q,0)); h.quad([v(a,y+q*.05),v(b,y+q*.05),v(B,y+q*.05),v(A,y+q*.05)],rim,l,V(0,q,0)); h.quad([v(A,y+q*.05),v(B,y+q*.05),v(B,y),v(A,y)],rim,l*.9,V(0,0,1))
        h.quad([v(a,y0-.05),v(b,y0-.05),v(b,y1+.05),v(a,y1+.05)],rim,.52,(V(c,0,zs)-(a+b)/2).normalized())
    for q in(zs*.25,zs*.75): 
        for x in(x0,x1): h.block((x,(y0+y1)/2,q-zs*.22),(.20,y1-y0+.10,zs*.44),rim,0,Q.uniform(.94,1.06))
def leaves(h,x,y,w=.62,z=1.5,turn=1.15):
    """two doors standing open on the town side"""
    for e in(-1,1):
        d=V(-e*math.cos(turn),math.sin(turn),0); a=V(e*x,y,.05); k=4
        for i in range(k): c=a+d*(w*(i+.5)/k); h.block(c,(w/k-.015,.07,z),'door',math.atan2(d.y,d.x),Q.uniform(.9,1.1))
        for t in(.35,z-.25): h.bar(a+V(0,0,t)-V(0,.05,0),a+d*w+V(0,0,t)-V(0,.05,0),.03,'iron')
def moss(h,x0,x1,y,z,n=6,r=.13):
    for i in range(n): puff(h,(Q.uniform(x0,x1),y+Q.uniform(-.14,.14),z),r*Q.uniform(.7,1.2),'leaf',12,.08,.5)
def meadow(h,x0,x1,y=-.55,n=8):
    for i in range(n): x=x0+(x1-x0)*(i+Q.random())/n; bush(h,x,y-Q.uniform(0,.35),Q.uniform(.13,.25),Q.choice((0,8,10)),Q.choice(('bloom','gold','plaster','cloth')))
def walk(h,x0,x1,z,y0,y1):
    n=round((x1-x0)/.28); [h.block((x0+(x1-x0)*(i+.5)/n,(y0+y1)/2,z-.06),((x1-x0)/n-.02,y1-y0,.06),'plank',0,Q.uniform(.92,1.08)) for i in range(n)]
    m=max(1,round((x1-x0)/1.3)); [h.bar((x0+(x1-x0)*i/m,y1-.06,0),(x0+(x1-x0)*i/m,y1-.06,z+.42),.045) for i in range(m+1)]; h.bar((x0,y1-.06,z+.40),(x1,y1-.06,z+.40),.032)
# ================= A: an old fieldstone wall, crooked, half taken by ivy
@model('A_wall','8a5a48','5b7b66')
def _(h,s):
    for e in(-1,1):
        xs=[1.9,3.3,4.6,6.1,7.4,8.6]; tops=[1.75,1.5,1.95,1.45,1.7]
        for (a,b),t in zip(zip(xs,xs[1:]),tops):
            x0,x1=sorted((e*a,e*b)); h.stone_box(x0,x1,-.36,.36,0,t+.1*(e>0),'stone',7,None,.05); t+=.1*(e>0)
            n=round((x1-x0)/.30); [h.block((x0+(x1-x0)*(i+.5)/n,Q.uniform(-.05,.05),t-.06),(.30*Q.uniform(.85,1.0),Q.uniform(.58,.76),Q.uniform(.14,.30)),'sand' if Q.random()<.12 else 'stone',Q.uniform(-.09,.09),Q.uniform(.92,1.08)) for i in range(n)]
            moss(h,x0,x1,0,t+.12,4); W=h.sides(x0,x1,-.39,.36,0); h.ivy(W[0],Q.uniform(.3,x1-x0-.3),t*1.05,.55,9,.07)
        # a buttress leans on the wall
        h.stone_box(e*5.0-.25,e*5.0+.25,-.72,-.2,0,1.05,'stone',4,None,.10)
    for i in range(9): s['rough'](h,Q.uniform(2.4,8.4)*Q.choice((-1,1)),-.72-Q.random()*.4,Q.uniform(.12,.22),0,'stone')
    meadow(h,-8.6,-1.9); meadow(h,1.9,8.6)
@model('A_gate','8a5a48','5b7b66')
def _(h,s):
    archway(h,-1.15,1.15,-.42,.42,.85,2.45,'stone','sand'); n=8; [h.block((-1.1+2.2*(i+.5)/n,0,2.42),(.26,Q.uniform(.8,.94),Q.uniform(.14,.26)),'stone',Q.uniform(-.08,.08),Q.uniform(.94,1.08)) for i in range(n)]; moss(h,-1.1,1.1,0,2.55,6,.17)
    for x,r,t,z in((-1.75,.72,2.55,4.55),(1.72,.62,2.1,3.65)): W=s['tower'](h,x,0,r,0,t,12,'stone',5); cone(h,x,0,r,t-.02,z,'shingle',12,.22); h.ivy(W[8],.2,t*.95,.3,8,.07); h.slit(W[9],W[9].L/2,t*.55,.11,.4)
    leaves(h,1.12,.40,.95,1.35); lamp(h,-.98,-.62,1.75); lamp(h,.98,-.62,1.75); puff(h,(0,-.42,2.25),.22,'leaf',26); [L.berry(h,(Q.uniform(-.3,.3),-.62,2.25+Q.uniform(-.15,.15)),.045,'bloom') for _ in range(7)]
@model('A_tower','8a5a48','5b7b66')
def _(h,s):
    for x,t in((9.35,2.6),):
        W=s['tower'](h,x,.1,.92,0,t,14,'stone',5); [h.slit(W[k],W[k].L/2,t*.55,.11,.46) for k in(9,10,11)]; h.limb([(x,.1,t),(x,.1,t+.12)],[1.12,1.12],'timber',14,1.0)
        for k in range(26): a=TAU*(k+.5)/26; h.block((x+1.05*math.cos(a),.1+1.05*math.sin(a),t+.1),(.07,.23,.42+.06*(k%2)),'plank' if k%2 else 'timber',a,1.0)
        for k in range(6): a=TAU*(k+.5)/6; h.bar((x+.98*math.cos(a),.1+.98*math.sin(a),t+.1),(x+.98*math.cos(a),.1+.98*math.sin(a),t+1.2),.05)
        cone(h,x,.1,1.05,t+1.16,t+2.9,'shingle',14,.24); h.ivy(W[8],.2,t*.85,.35,9,.07); h.ivy(W[12],.2,t*.6,.35,6,.07); bush(h,x-.7,-1.0,.26,10); bush(h,x+.8,-.9,.22,6,'gold')
# ================= B: the front row of houses is the wall
def rowhouse(h,s,x0,x1,z1,z2,top,axis='x',lamps=False):
    B=h.stone_box(x0,x1,-.85,.95,0,z1,'sand',6,'stone',.02); [h.slit(B[0],u*(x1-x0),z1*.42,.12,.40,'stone') for u in(.25,.75)]
    W=h.timber_box(x0,x1,-1.02,.95,z1,z2,.72,.5,(0,1,2,3),.09); n=max(1,round((x1-x0)/.95))
    for i in range(n): h.window(W[0],(x1-x0)*(i+.5)/n,.24,.36,.48,True,i%2==0)
    for i in range(round((x1-x0)/.6)+1): x=x0+.05+(x1-x0-.1)*i/round((x1-x0)/.6); h.block((x,-.94,z1-.12),(.10,.26,.12),'timber',0,.95)
    long(h,gab(z2,top),axis,'shingle',over=.24)((x0,x1,-1.02,.95,z2)); return W,B
def _row(name,col,sh,args): model(name,col,sh)(lambda h,s:(rowhouse(h,s,*args),bush(h,(args[0]+args[1])/2-.4,-1.15,.22,10,'bloom'),h.ivy(h.sides(args[0],args[1],-.88,.95,0)[0],.35,1.4,.3,4))[0] and None)
_row('B_h1','a65a44','4e7a6d',(-3.9,-1.55,1.10,2.05,3.35,'x')); _row('B_h2','6f8596','a6513f',(-5.55,-3.9,1.05,2.35,3.95,'y')); _row('B_h3','c08a4e','5b7b66',(-8.2,-5.55,1.0,1.85,3.05,'x'))
_row('B_h4','7f6a86','5b7b66',(1.55,3.2,1.10,2.40,4.05,'y')); _row('B_h5','b0704a','3f6f9a',(3.2,5.9,1.0,1.95,3.2,'x')); _row('B_h6','5f8070','a6513f',(5.9,8.2,1.05,2.10,3.55,'x'))
@model('B_gate','8d4a44','c79a4a')
def _(h,s):
    archway(h,-1.2,1.2,-.95,.95,.80,2.15,'sand','stone'); h.stone_box(-1.55,-1.2,-.95,.95,0,2.15,'sand',5); h.stone_box(1.2,1.55,-.95,.95,0,2.15,'sand',5)
    W=h.timber_box(-1.62,1.62,-1.10,1.0,2.15,3.10,.65,.5,(0,1,2,3),.09); [h.window(W[0],u,.26,.36,.48,True,True) for u in(.62,1.62,2.62)]; long(h,gab(3.10,4.95),'y','shingle',over=.26)((-1.62,1.62,-1.10,1.0,3.10)); shield(h,(0,-1.22,3.72),.32,'gold')
    leaves(h,1.17,.75,.95,1.4); lamp(h,-1.36,-1.12,1.8); lamp(h,1.36,-1.12,1.8)
@model('B_tower','8d4a44','c79a4a')
def _(h,s):
    for x,t in((9.2,2.6),):
        W=h.stone_box(x-.95,x+.95,-.95,.95,0,1.6,'sand',6,'stone',.02); U=h.timber_box(x-.95,x+.95,-.95,.95,1.6,t,.63,.5,(0,1,2,3),.09); [h.slit(U[k],.95,.45,.14,.5) for k in(0,1,3)]
        h.block((x,0,t),(2.35,2.35,.10),'plank'); 
        for w in h.sides(x-1.16,x+1.16,-1.16,1.16,t+.1): [h.slab(w,.02+i*.255,.24+i*.255,0,.46,-.03,.04,'plank' if i%2 else 'timber',1.0) for i in range(9)]
        for a in(-1,1):
            for b in(-1,1): h.bar((x+a*1.08,b*1.08,t),(x+a*1.08,b*1.08,t+1.15),.06); h.bar((x+a*.92,b*.92,t-.45),(x+a*1.1,b*1.1,t),.05)
        hip(h,x-1.1,x+1.1,-1.1,1.1,t+1.12,t+2.75,0,'shingle',.24); pennant(h,x,0,t+2.7); banner(h,x,-1.24,t+.05,.4,.95)
# ================= C: a flower bank with leaning stakes, the lowest and most open
@model('C_wall','c69a52','4e8a6a')
def _(h,s):
    for e in(-1,1):
        top=lambda t:1.02+.12*math.sin(t*2.1+e); N=16; X=[1.75+(8.5-1.75)*i/N for i in range(N+1)]
        for a,b in zip(X,X[1:]):
            P=lambda t:[V(e*t,-1.35,0),V(e*t,-.72,top(t)*.72),V(e*t,-.25,top(t)),V(e*t,.35,top(t)),V(e*t,.5,0)]
            for (p,q),(p2,q2) in zip(zip(P(a),P(a)[1:]),zip(P(b),P(b)[1:])): m=(q-p).cross(p2-p); m=(m if m.z>=-1e-4 else -m).normalized() if abs(m.z)>1e-4 else V(0,1,0); h.quad([p,p2,q2,q],'leaf' if m.y<.9 else 'timber',.62,m)
        for x in(1.75,8.5): p=[V(e*x,-1.35,0),V(e*x,-.72,top(x)*.72),V(e*x,-.25,top(x)),V(e*x,.35,top(x)),V(e*x,.5,0)]; h.face(p,'leaf',.55,V(e*(1 if x>5 else -1),0,0))
        for i in range(620):
            t=Q.uniform(1.8,8.45); v=Q.random(); q=V(e*t,-1.35+1.65*v,0); z=top(t); q.z=(z*.72*(q.y+1.35)/.63 if q.y<-.72 else z*.72+z*.28*(q.y+.72)/.47 if q.y<-.25 else z)+.03; h.facing_dab(q,Q.uniform(.08,.14),Q.uniform(.06,.10),'leaf',Q.uniform(.62,1.02),V(0,-.45,.9))
            if i%9==0: L.berry(h,q+V(0,-.03,.07),Q.uniform(.04,.06),Q.choice(('bloom','gold','plaster','cloth')))
        for i in range(17): t=1.95+i*.395; r=.075; a=V(e*t,-.95,.10); b=V(e*t+Q.uniform(-.05,.05),-1.42,1.18+Q.uniform(-.1,.1)); r=.085; h.limb([a,b],[r,r*.95],'plank',7,1.12); h.limb([b,b+(b-a).normalized()*.34],[r*.95,.01],'plaster',7,1.0)
        h.limb([(e*1.8,-.30,1.42),(e*8.45,-.30,1.42)],[.045,.045],'timber',6,1.0); [h.bar((e*(1.9+i*1.3),-.30,.95),(e*(1.9+i*1.3),-.30,1.48),.05) for i in range(6)]
        n=27; [h.limb([(e*(1.8+i*.25),.50,-.02),(e*(1.8+i*.25),.46,.92+.07*(i%2))],[.12,.11],'plank' if i%3 else 'timber',7,Q.uniform(.9,1.05)) for i in range(n)]
@model('C_gate','c69a52','4e8a6a')
def _(h,s):
    # two bent trees tied together at the top
    for e in(-1,1):
        P=[(e*1.55,-.1,-.05),(e*1.62,-.1,.9),(e*1.45,-.1,1.75),(e*.95,-.1,2.45),(e*.25,-.1,2.86),(e*-.18,-.1,2.93)]; h.limb(P,[.24,.19,.17,.15,.12,.08],'timber',9,1.0)
        h.limb([(e*1.62,-.1,1.05),(e*2.1,-.15,1.75),(e*2.35,-.1,2.1)],[.10,.07,.03],'timber',6,.95); puff(h,(e*2.35,-.1,2.25),.36,'leaf',60,.12); puff(h,(e*1.25,-.1,2.45),.32,'leaf',50,.12); lamp(h,e*.95,-.12,2.40)
        s['rough'](h,e*1.95,-.55,.34,0); s['rough'](h,e*1.6,-.75,.22,0,'sand')
    puff(h,(0,-.1,3.0),.40,'leaf',80,.12); [L.berry(h,(Q.uniform(-1.5,1.5),-.48,2.45+Q.uniform(0,.55)),.055,Q.choice(('bloom','gold'))) for _ in range(16)]; shield(h,(0,-.30,2.66),.27)
    for e in(-1,1):   # a wicker gate, folded back
        for i in range(5): h.bar((e*1.42,.15+i*.25,.05),(e*1.42,.15+i*.25,1.25+.08*math.sin(i)),.035)
        for z in(.2,.45,.7,.95): h.bar((e*1.42,.1,z),(e*1.42,1.2,z),.04,'plank')
@model('C_tower','d0a45a','4e8a6a')
def _(h,s):
    for x,t in((9.4,1.9),):
        for k in range(5): a=TAU*(k+.3)/5; h.limb([(x+1.08*math.cos(a),1.08*math.sin(a)-.2,-.05),(x+.80*math.cos(a),.80*math.sin(a)-.2,t),(x+.86*math.cos(a),.86*math.sin(a)-.2,t+1.35)],[.13,.10,.08],'timber',8,1.0); b=TAU*(k+1.3)/5; h.bar((x+1.02*math.cos(a),1.02*math.sin(a)-.2,.45),(x+.86*math.cos(b),.86*math.sin(b)-.2,t-.25),.045)
        h.limb([(x,-.2,t),(x,-.2,t+.09)],[1.18,1.18],'plank',14,1.0); h.face([V(x+1.17*math.cos(k*TAU/14),-.2+1.17*math.sin(k*TAU/14),t+.092) for k in range(14)],'plank',1.0,V(0,0,1))
        for z in(.2,.36,.52): [h.bar((x+1.1*math.cos(TAU*k/16),-.2+1.1*math.sin(TAU*k/16),t+z+.03*(k%2)),(x+1.1*math.cos(TAU*(k+1)/16),-.2+1.1*math.sin(TAU*(k+1)/16),t+z+.03*((k+1)%2)),.045,'plank') for k in range(16)]
        cone(h,x,-.2,1.05,t+1.25,t+2.6,'thatch',10,.36); shield(h,(x,-1.38,t+.36),.27,'cloth'); bush(h,x-1.0,-1.1,.28,10); bush(h,x+.9,-1.2,.24,8,'gold')
        for e in(-.17,.17): h.bar((x+e,1.6,0),(x+e,.8,t+.1),.035)
        for i in range(7): v=(i+.6)/7.5; h.bar((x-.18,1.6-.8*v,t*v),(x+.18,1.6-.8*v,t*v),.024)
# ================= D: a roofed walk on a stone foot
@model('D_wall','a65a44','4e7a6d')
def _(h,s):
    for e in(-1,1):
        x0,x1=sorted((e*1.75,e*8.45)); W=h.stone_box(x0,x1,-.45,.45,0,1.15,'sand',6,None,.04); h.block(((x0+x1)/2,0,1.15),(x1-x0,1.25,.10),'timber',0,.95); n=5; w=(x1-x0)/n
        for i in range(n*2): x=x0+(x1-x0)*(i+.5)/(n*2); h.bar((x,-.42,.80),(x,-.60,1.16),.05)
        for i in range(n):
            a=x0+i*w; [h.block((a+w*(j+.5)/5,-.56,1.25),(w/5-.012,.07,.50),'plank' if j%2 else 'timber',0,Q.uniform(.9,1.08)) for j in range(5)]; h.bar((a,-.56,1.77),(a+w,-.56,1.77),.045)
            [h.bar((a+u,-.56,1.7),(a+u+(.22 if u<w/2 else -.22),-.56,2.18),.032) for u in(.05,w-.05)]
            if i%2: h.block((a+w/2,-.68,1.50),(.6,.16,.14),'timber'); [L.berry(h,(a+w/2+Q.uniform(-.26,.26),-.70,1.70+Q.uniform(-.03,.08)),.05,Q.choice(('bloom','gold','plaster'))) for _ in range(9)]; [h.facing_dab(V(a+w/2+Q.uniform(-.3,.3),-.74,1.64+Q.uniform(-.06,.05)),.07,.05,'leaf',Q.uniform(.7,1),V(0,-1,.4)) for _ in range(12)]
            else: shield(h,(a+w/2,-.62,1.50),.21,'shutter' if i%4 else 'cloth')
        for i in range(n+1): [h.bar((x0+i*w,y,1.2),(x0+i*w,y,2.22),.06) for y in(-.55,.55)]
        long(h,gab(2.20,2.92),'x','shingle',over=.26)((x0,x1,-.58,.58,2.20)); h.ivy(W[0],Q.uniform(1,5),1.0,.6,7,.07); meadow(h,x0,x1,-.65,6)
@model('D_gate','7a4640','c79a4a')
def _(h,s):
    archway(h,-1.15,1.15,-.80,.80,.85,2.3,'sand','stone'); [h.stone_box(min(e*1.15,e*1.75),max(e*1.15,e*1.75),-.80,.80,0,2.3,'sand',5) for e in(-1,1)]
    W=h.timber_box(-1.85,1.85,-.95,.95,2.3,3.35,.74,.5,(0,1,2,3),.09); [h.window(W[0],u,.30,.38,.50,True,True) for u in(.7,1.85,3.0)]; hip(h,-1.85,1.85,-.95,.95,3.35,4.85,1.6,'shingle',.32)
    # a little bell turret on the ridge
    [h.bar((a*.24,b*.24,4.8),(a*.24,b*.24,5.45),.045) for a in(-1,1) for b in(-1,1)]; h.limb([(0,0,5.12),(0,0,5.20),(0,0,5.36)],[.15,.12,.05],'gold',10,1.1); hip(h,-.28,.28,-.28,.28,5.42,6.05,0,'shingle',.14)
    leaves(h,1.12,.65,.95,1.45); banner(h,-1.45,-.86,2.2,.36,1.0); banner(h,1.45,-.86,2.2,.36,1.0); lamp(h,-.95,-.98,1.95); lamp(h,.95,-.98,1.95)
@model('D_tower','7a4640','c79a4a')
def _(h,s):
    for x,t in((9.35,2.35),):
        W=h.stone_box(x-.9,x+.9,-.9,.9,0,t,'sand',6,'stone',.05); [h.slit(W[k],.9,t*.5,.13,.48,'stone') for k in(0,1,3)]; h.block((x,0,t),(2.2,2.2,.12),'timber',0,.95)
        for w in h.sides(x-1.06,x+1.06,-1.06,1.06,t+.12): [h.slab(w,.01+i*.235,.22+i*.235,0,.5,-.03,.04,'plank' if i%2 else 'timber',1.0) for i in range(9)]; h.beam(w,(0,.5),(w.L,.5),.07,.07)
        for a in(-1,1):
            for b in(-1,1): h.bar((x+a*1.0,b*1.0,t),(x+a*1.0,b*1.0,t+1.3),.065)
        hip(h,x-1.0,x+1.0,-1.0,1.0,t+1.26,t+2.6,0,'shingle',.32); pennant(h,x,0,t+2.55); shield(h,(x,-1.14,t+.38),.23); h.ivy(W[0],.4,t*.7,.3,6,.07); bush(h,x+.7,-1.1,.24,8,'gold')
# ================= E: slim towers joined by an open row of arches
@model('E_wall','5f7f96','a6513f')
def _(h,s):
    for e in(-1,1):
        X=[2.35,4.15,5.95,7.75]
        for a,b in zip(X,X[1:]):
            x0,x1=sorted((e*a,e*b)); archway(h,x0+.22,x1-.22,-.30,.30,.62,1.72,'plaster','stone',.85,8)
            h.stone_box(x0,x0+.24,-.34,.34,0,1.72,'stone',4); h.stone_box(x1-.24,x1,-.34,.34,0,1.72,'stone',4); h.block(((x0+x1)/2,0,1.72),(x1-x0,.86,.10),'stone',0,1.02)
            # a lattice closes the arch: air and light pass, monsters do not
            for i in range(5): x=x0+.36+(x1-x0-.72)*i/4; h.bar((x,0,0),(x,0,1.05+.13*(2-abs(i-2))),.032,'timber')
            for z in(.35,.75): h.bar((x0+.26,0,z),(x1-.26,0,z),.03,'timber')
            for i in range(4): h.block((x0+(x1-x0)*(i+.5)/4,-.34,1.82),(.26,.14,.26),'sand',0,Q.uniform(.94,1.06)); h.block((x0+(x1-x0)*(i+.5)/4,-.34,2.08),(.32,.20,.05),'stone')
            h.ivy(h.sides(x0,x1,-.36,.3,0)[0],.15,1.6,.18,4,.06)
        meadow(h,*sorted((e*2.5,e*7.6)),-.55,7)
@model('E_gate','5f7f96','a6513f')
def _(h,s):
    archway(h,-1.05,1.05,-.45,.45,1.0,2.55,'plaster','stone'); h.block((0,0,2.55),(2.4,1.15,.12),'stone'); [h.block((-1.0+i*.4,-.46,2.67),(.24,.16,.28),'sand',0,1.0) for i in range(6)]
    for x,r,t,z in((-1.75,.62,3.1,5.3),(1.75,.62,2.6,4.6)): 
        W=s['tower'](h,x,0,r,0,t,12,'plaster',3); s['band'](h,x,0,r,.02,.34,.09,12,'stone'); s['band'](h,x,0,r,t-.1,.14,.12,12,'stone'); cone(h,x,0,r+.04,t+.02,z,'shingle',12,.20); [h.slit(W[k],W[k].L/2,t*.62,.12,.42,'stone') for k in(8,10)]; h.window(W[9],W[9].L/2,t*.60,.20,.36,False)
    leaves(h,1.02,.42,.88,1.55); banner(h,0,-.54,2.5,.46,.62,'gold'); lamp(h,-.92,-.62,1.95); lamp(h,.92,-.62,1.95)
@model('E_tower','5f7f96','a6513f')
def _(h,s):
    for x,r,t,z in((8.6,.95,2.5,4.7),):
        W=s['tower'](h,x,0,r,0,t,14,'plaster',3); s['band'](h,x,0,r,.02,.40,.10,14,'stone'); s['band'](h,x,0,r,t*.5,.10,.05,14,'stone'); [h.slit(W[k],W[k].L/2,t*.62,.12,.46,'stone') for k in(9,10,11)]
        s['band'](h,x,0,r,t-.06,.18,.26,14,'stone'); 
        for k in range(14): a=TAU*(k+.5)/14; h.block((x+1.0*math.cos(a),1.0*math.sin(a),t+.10),(.15,.28,.40),'sand',a,Q.uniform(.95,1.05))
        for k in range(7): a=TAU*k/7; h.bar((x+.74*math.cos(a),.74*math.sin(a),t),(x+.74*math.cos(a),.74*math.sin(a),t+1.2),.05)
        cone(h,x,0,.90,t+1.15,z,'shingle',14,.26); pennant(h,x,0,z+.1,'shutter',.7); h.ivy(W[8],.2,t*.6,.3,7,.06); bush(h,x-.75,-.85,.25,10); bush(h,x+.7,-.85,.2,6,'gold')
# ================= the lookouts: tall and thin, a light or a bell on top, nobody shoots from here
def bell(h,x,y,z,r=.17): h.limb([(x,y,z),(x,y,z+.10),(x,y,z+.30),(x,y,z+.36)],[r,r*.82,r*.45,.03],'gold',10,1.12); h.bar((x,y,z+.34),(x,y,z+.52),.02,'iron')
def beacon(h,x,y,z): h.limb([(x,y,z),(x,y,z+.18)],[.13,.24],'iron',9,.8); h.solid((x,y,z+.26),(.19,.19,.22),'gold',lambda d:1.45); h.solid((x,y,z+.42),(.10,.10,.18),'cloth',lambda d:1.4)
@model('A_look','8a5a48','5b7b66')
def _(h,s):
    x=-9.3; s['tower'](h,x,0,.78,0,2.4,12,'stone',5); W=s['tower'](h,x+.06,0,.64,2.4,4.7,12,'stone',5); s['band'](h,x,0,.70,2.36,.14,.12,12,'stone'); s['band'](h,x+.06,0,.64,4.6,.16,.16,12,'stone'); [h.slit(W[k],W[k].L/2,.9,.11,.42) for k in(8,10)]
    for k in range(6): a=TAU*(k+.5)/6; h.bar((x+.06+.58*math.cos(a),.58*math.sin(a),4.7),(x+.06+.58*math.cos(a),.58*math.sin(a),5.55),.055)
    beacon(h,x+.06,0,4.78); cone(h,x+.06,0,.68,5.5,7.4,'shingle',12,.24); F=s['tower'](h,x,0,.785,0,.02,12,'stone',1); h.ivy(F[8],.2,3.4,.35,14,.075); h.ivy(F[11],.2,2.2,.3,8,.07); bush(h,x-.6,-.9,.28,10); s['rough'](h,x+.7,-.85,.24,0)
@model('B_look','6f8596','a6513f')
def _(h,s):
    x=-9.2; W=h.stone_box(x-.72,x+.72,-.72,.72,0,1.5,'sand',6,'stone',.02); a=1.5
    for k,(r,z) in enumerate(((.74,2.75),(.82,4.0),(.90,5.15))): U=h.timber_box(x-r,x+r,-r,r,a,z,.62,.5,(0,1,2,3),.09); h.window(U[0],r,.36,.36,.48,True,k!=1); a=z
    [h.bar((x+i*.72,j*.72,5.15),(x+i*.72,j*.72,5.95),.055) for i in(-1,1) for j in(-1,1)]; h.block((x,0,5.13),(1.9,1.9,.09),'plank'); [h.bar((x-.85,j,5.5),(x+.85,j,5.5),.03) for j in(-.85,.85)]; bell(h,x,0,5.38,.24); hip(h,x-.78,x+.78,-.78,.78,5.95,8.0,0,'shingle',.24); pennant(h,x,0,7.95)
@model('C_look','c69a52','4e8a6a')
def _(h,s):
    # a crow's nest in a living tree
    x=-9.4; h.limb([(x,0,-.05),(x+.05,0,.5),(x-.06,0,2.2),(x+.04,0,4.2)],[.62,.38,.32,.27],'timber',10,.95)
    for k in range(5): a=TAU*k/5; h.limb([(x,0,.35),(x+.62*math.cos(a),.62*math.sin(a),.02)],[.22,.08],'timber',7,.9)
    for k in range(6): a=TAU*(k+.5)/6; h.bar((x+.25*math.cos(a),.25*math.sin(a),2.9),(x+.88*math.cos(a),.88*math.sin(a),3.62),.05)
    h.limb([(x,0,3.62),(x,0,3.71)],[1.0,1.0],'plank',14,1.0)
    for z in(.18,.34,.50): [h.bar((x+.95*math.cos(TAU*k/14),.95*math.sin(TAU*k/14),3.7+z),(x+.95*math.cos(TAU*(k+1)/14),.95*math.sin(TAU*(k+1)/14),3.7+z),.045,'plank') for k in range(14)]
    for k in range(5): a=TAU*(k+.3)/5; h.bar((x+.9*math.cos(a),.9*math.sin(a),3.7),(x+.9*math.cos(a),.9*math.sin(a),4.95),.05)
    cone(h,x,0,.95,4.88,6.0,'thatch',10,.34); lamp(h,x+.5,-.85,4.75)
    for dx,dy,z,r in((-1.25,.3,3.3,.50),(1.2,.35,2.9,.44),(-.9,.8,4.4,.5)): h.limb([(x,0,z-.8),(x+dx*.8,dy*.8,z-.1)],[.12,.05],'timber',6,.95); puff(h,(x+dx,dy,z),r,'leaf',90,.13)
    for e in(-.17,.17): h.bar((x+.55+e*.2,-.55+e,0),(x+.40+e*.2,-.36+e,3.65),.032)
    for i in range(12): v=(i+.6)/12.5; h.bar((x+.55-.15*v-.034,-.72+.19*v,3.65*v),(x+.55-.15*v+.034,-.38+.19*v,3.65*v),.024)
    bush(h,x-.7,-.9,.26,10); bush(h,x+1.0,-.9,.22,8,'gold')
@model('D_look','7a4640','c79a4a')
def _(h,s):
    x=-9.35; W=h.stone_box(x-.72,x+.72,-.72,.72,0,3.6,'sand',6,'stone',.05); h.window(W[0],.72,1.1,.32,.46,True); h.slit(W[0],.72,2.4,.12,.46,'stone')
    U=h.timber_box(x-.86,x+.86,-.86,.86,3.6,4.75,.57,.5,(0,1,2,3),.09); [h.window(U[k],u,.36,.32,.50,False,k==0) for k in range(4) for u in(.5,1.22)]; [h.bar((x+i*.66,-.70,3.2),(x+i*.66,-.86,3.62),.05) for i in(-1,0,1)]
    hip(h,x-.86,x+.86,-.86,.86,4.75,5.65,.0,'shingle',.30); h.block((x,0,5.25),(.8,.8,.36),'timber'); [h.bar((x+i*.3,j*.3,5.6),(x+i*.3,j*.3,6.25),.045) for i in(-1,1) for j in(-1,1)]; beacon(h,x,0,5.68); hip(h,x-.34,x+.34,-.34,.34,6.2,7.3,0,'shingle',.18); h.ivy(W[0],.3,2.6,.3,7,.07); bush(h,x-.6,-.95,.24,8,'gold')
@model('E_look','5f7f96','a6513f')
def _(h,s):
    x=-8.45; W=s['tower'](h,x,0,.60,0,5.0,14,'plaster',3); s['band'](h,x,0,.60,.02,.40,.12,14,'stone'); [s['band'](h,x,0,.60,z,.10,.05,14,'stone') for z in(1.7,3.3)]; [h.slit(W[k],W[k].L/2,z,.12,.44,'stone') for k,z in((9,1.0),(10,2.3),(11,3.8),(9,3.9))]
    s['band'](h,x,0,.60,4.94,.16,.26,14,'stone'); [h.bar((x+.80*math.cos(TAU*k/12),.80*math.sin(TAU*k/12),5.1),(x+.80*math.cos(TAU*k/12),.80*math.sin(TAU*k/12),5.42),.03,'iron') for k in range(12)]; [h.bar((x+.80*math.cos(TAU*k/12),.80*math.sin(TAU*k/12),5.42),(x+.80*math.cos(TAU*(k+1)/12),.80*math.sin(TAU*(k+1)/12),5.42),.03,'iron') for k in range(12)]
    [h.bar((x+.45*math.cos(TAU*(k+.5)/6),.45*math.sin(TAU*(k+.5)/6),5.1),(x+.45*math.cos(TAU*(k+.5)/6),.45*math.sin(TAU*(k+.5)/6),5.95),.05) for k in range(6)]; beacon(h,x,0,5.15); cone(h,x,0,.55,5.9,7.9,'shingle',14,.22); pennant(h,x,0,8.0,'shutter',.7); h.ivy(W[8],.2,2.4,.3,8,.06); bush(h,x-.6,-.8,.25,10)
if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name in L.M:
        P=[v.co for v in L.build(name).data.vertices]; print('%-8s %.1f..%.1f สูง %.2f'%(name,min(p.x for p in P),max(p.x for p in P),max(p.z for p in P))); L.mark('paint_%s_%s_%s'%(name,L.M[name][1],L.M[name][2]))
    bpy.ops.export_scene.gltf(filepath=sys.argv[1],export_materials='NONE')
