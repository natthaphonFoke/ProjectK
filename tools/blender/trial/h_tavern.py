# ===== tavern, 3 x 3: two floors of timber, a round corner tower, tables outside
# จุดเริ่ม: เหมือนหลังที่ใช้ในเกมตอนนี้ทุกอย่าง แก้ให้เข้ากับภาพอ้างอิงตามใบงานใน docs/ANTIGRAVITY.md
ROOF = '9c5a48'
SHUTTER = '4a7a5a'
h=House('h_tavern'); B=h.stone_box(-2.45,1.75,-.75,2.30,0,1.60,'sand',4,'stone'); W=h.timber_box(-2.58,1.88,-.90,2.40,1.60,3.10,.82); h.gable(-2.58,1.88,-.90,2.40,3.10,5.05,'x',.32,.28,.12,'roof','timber')
h.door(B[0],2.10,1.02,1.50,'stone',True,True); h.block((-.35,-1.12,0),(1.5,.52,.09),'stone')
for u in(.62,3.42): h.window(B[0],u,.52,.72,.66,True,True)
for u in(.62,1.50,2.40,3.30): h.window(W[0],u,.48,.42,.62,True,u in(.62,2.40))
for w in(W[1],W[3]): [h.window(w,u,.48,.42,.60,True,u>1) for u in(.8,2.4)]
for u in(.8,2.2,3.6): h.window(W[2],u,.48,.42,.60)
for u in(1.0,2.4): h.window(B[3],u,.55,.44,.58,False)
h.window(B[2],1.2,.55,.44,.58,False); h.window(B[2],3.0,.55,.44,.58,False); h.window(h.gables[0],1.65,.45,.36,.50,False)
h.dormer(-1.45,-.70,.5,3.55,.70,.55,True); h.dormer(.70,-.70,.5,3.55,.70,.55,True); h.dormer(-.40,2.2,1.0,3.55,.66,.52)
# the tower on the corner
c=Vector((1.95,-.55,0))
def ring(z0,z1,r0,r1,color,n=10,l=1.0): [h.quad([c+Vector((r0*math.cos(a),r0*math.sin(a),z0)),c+Vector((r0*math.cos(b),r0*math.sin(b),z0)),c+Vector((r1*math.cos(b),r1*math.sin(b),z1)),c+Vector((r1*math.cos(a),r1*math.sin(a),z1))],color,[.82*l,.82*l,l,l],Vector((math.cos((a+b)/2),math.sin((a+b)/2),0))) for a,b in((TAU*k/n,TAU*(k+1)/n) for k in range(n))]
ring(0,1.70,.72,.72,'sand'); ring(1.70,1.84,.86,.86,'timber'); ring(1.84,3.55,.80,.80,'plaster'); ring(3.55,3.68,.88,.88,'timber')
for k in range(10): a=TAU*k/10; h.bar(c+Vector((.80*math.cos(a),.80*math.sin(a),1.84)),c+Vector((.80*math.cos(a),.80*math.sin(a),3.55)),.05)
for k in range(40): a=R.uniform(0,TAU); z=R.uniform(.05,1.5); h.block(c+Vector((.70*math.cos(a),.70*math.sin(a),z)),(.10,R.uniform(.18,.30),.14),'stone',a,R.uniform(.82,1.08))
for k in(-3,-2,-1,0):
    a=TAU*(k+.5)/10+0; d=Vector((math.cos(a),math.sin(a),0)); s0=Vector((-d.y,d.x,0)); p=c+d*.78; w=Side((p.x-s0.x*.24,p.y-s0.y*.24),(s0.x,s0.y),.48,2.35); h.window(w,.24,.0,.26,.62,False)
h.spire(1.95,-.55,.86,3.68,5.95,8,.10,'roof',0)
h.chimney(-1.9,1.5,3.7,5.55,.42); h.chimney(1.0,1.6,3.7,5.50,.40)
sign(h,B[0],1.28,1.62,[(((-.075,-.11),(.075,-.11),(.075,.06),(-.075,.06)),'gold',.95),(((-.09,.05),(.09,.05),(.09,.12),(-.09,.12)),'plaster',1.15),(((.08,-.07),(.13,-.07),(.13,.03),(.08,.03)),'gold',.75)])
h.banner(W[0],2.85,1.40,.40,.95); h.lamp(B[0],1.42,1.18); h.lamp(B[0],2.78,1.18)
# tables, benches, mugs and barrels
def table(x,y,turn):
    m=Matrix.Rotation(turn,3,'Z'); at=lambda a,b,c2:Vector((x,y,0))+m@Vector((a,b,c2)); h.block(at(0,0,.46),(1.05,.46,.06),'plank',turn)
    for e in(-1,1): h.bar(at(e*.42,-.16,0),at(e*.42,.16,.47),.03); h.bar(at(e*.42,.16,0),at(e*.42,-.16,.47),.03); h.block(at(0,e*.42,.25),(.98,.20,.05),'plank',turn,.95); [h.bar(at(k*.38,e*.42,0),at(k*.38,e*.42,.26),.028) for k in(-1,1)]
    for a,b in((-.30,.08),(.10,-.10),(.34,.10)): p=at(a,b,.52); h.limb([p,p+Z*.12],[.045,.045],'gold',7,.85); h.limb([p+Z*.115,p+Z*.145],[.048,.044],'plaster',7,1.15)
table(-1.75,-2.05,.08); table(.35,-2.20,-.10)
h.barrel(-2.62,-1.15,.24,.56); h.barrel(-2.30,-1.40,.20,.46); h.barrel(2.55,-1.85,.24,.56); h.barrel(2.15,-2.15,.21,.48); h.limb([(2.05,.95,.40),(2.05,1.75,.40)],[.36,.36],'timber',12,1); [h.limb([(2.05,y-.03,.40),(2.05,y+.03,.40)],[.375,.375],'iron',12,.8) for y in(1.08,1.62)]
h.face([Vector((2.05+.34*math.cos(TAU*k/12),.945,.40+.34*math.sin(TAU*k/12))) for k in range(12)],'plank',.95,Vector((0,-1,0))); h.block((2.05,1.35,0),(.60,.70,.10),'timber')
h.ivy(B[0],.15,3.0,.16,6); h.ivy(B[3],1.6,2.6,.6,9); h.ivy(B[2],2.2,2.8,1.1,11); h.ivy(B[1],2.3,2.2,.5,6); h.shrub(-.95,-1.35,.20,18); h.shrub(1.05,-1.45,.20,16,'gold'); h.done()
