# --- chapel, 3 x 3: a stone nave, a tower with a great bell and a tall pointed roof
# จุดเริ่ม: เหมือนหลังที่ใช้ในเกมตอนนี้ทุกอย่าง แก้ให้เข้ากับภาพอ้างอิงตามใบงานใน docs/ANTIGRAVITY.md
ROOF = '4d6f9c'
SHUTTER = '8a6fae'
h=House('h_chapel'); B=h.stone_box(-1.25,1.25,-.80,2.45,0,2.35,'sand',4,'stone'); h.gable(-1.25,1.25,-.80,2.45,2.35,4.35,'y',.26,.20,.06,'roof','sand',(0,1))
for k in(1,3):
    for i,u in enumerate((.62,1.62,2.62)):
        h.window(B[k],u,.75,.40,1.05,False,False,False,'stone')
        for e in((-.5,) if i else (-.5,)): h.slab(B[k],u+e-.12,u+e+.12,0,1.55,0,.26,'stone',.95); h.slab(B[k],u+e-.14,u+e+.14,1.55,1.68,0,.20,'sand',1.05)
    h.slab(B[k],3.10,3.26,0,1.55,0,.26,'stone',.95)
h.window(B[2],1.25,.75,.50,1.10,False,False,False,'stone'); h.window(h.gables[-1],1.25,.35,.34,.60,False,False,False,'stone')
T=h.stone_box(-.86,.86,-2.10,-.55,0,4.55,'sand',4,'stone')
for w in T: h.slab(w,-.07,w.L+.07,2.35,2.50,0,.09,'stone',1.05); h.slab(w,-.10,w.L+.10,4.40,4.58,0,.13,'stone',1.05)
h.door(T[0],.86,.92,1.55,'stone',True,True); f=T[0]; c=f.at(.86,3.05,.03); n=18
h.face([c+f.d*.44*math.cos(TAU*k/n)+Z*.44*math.sin(TAU*k/n) for k in range(n)],'stone',1.05,f.n); h.face([c+f.n*.015+f.d*.36*math.cos(TAU*k/n)+Z*.36*math.sin(TAU*k/n) for k in range(n)],'glass',1.0,f.n)
for k in range(8): a=TAU*k/8; h.bar(c+f.n*.03+(f.d*math.cos(a)+Z*math.sin(a))*.08,c+f.n*.03+(f.d*math.cos(a)+Z*math.sin(a))*.36,.016,'stone')
h.face([c+f.n*.045+f.d*.09*math.cos(TAU*k/8)+Z*.09*math.sin(TAU*k/8) for k in range(8)],'gold',1.05,f.n); [h.slit(T[k],.78,3.0,.16,.60,'stone') for k in(1,3)]
for x in(-.74,.74):
    for y in(-1.98,-.67): h.block((x,y,4.58),(.24,.24,1.05),'sand')
h.bar((-.7,-1.32,5.52),(.7,-1.32,5.52),.055); h.solid((0,-1.32,5.18),(.32,.32,.34),'gold',lambda d:.62+.42*d.z); h.limb([(0,-1.32,4.80),(0,-1.32,4.98)],[.42,.30],'gold',12,.85); h.solid((0,-1.32,4.78),.07,'iron')
h.block((0,-1.32,5.62),(1.78,1.62,.12),'stone',0,1.05); h.spire(0,-1.32,.84,5.74,8.35,8,.12,'roof',0)
h.lamp(T[0],.18,1.30); h.lamp(T[0],1.54,1.30)
h.ivy(B[1],2.7,2.6,.45,8); h.ivy(T[3],.3,3.4,.25,6); h.ivy(B[2],.4,2.6,.35,6); [h.shrub(x,y,.25,18,c2) for x,y,c2 in((-1.45,-1.55,'plaster'),(1.45,-1.55,'plaster'),(-1.85,.35,'bloom'),(1.85,.35,'gold'))]
for x in(-2.15,2.15): h.block((x,-1.95,0),(.34,.34,.12),'stone',.2); h.limb([(x,-1.95,.1),(x,-1.95,.72)],[.10,.075],'stone',7); h.block((x,-1.95,.72),(.26,.26,.06),'sand'); h.solid((x,-1.95,.86),(.10,.10,.11),'glass',lambda d:1.2,ICO1)
h.done()
