# ===== town hall, 3 x 3 cells: arches below, timber above, a bell tower
# จุดเริ่ม: เหมือนหลังที่ใช้ในเกมตอนนี้ทุกอย่าง แก้ให้เข้ากับภาพอ้างอิงตามใบงานใน docs/ANTIGRAVITY.md
ROOF = 'a8685a'
SHUTTER = '3f8076'
h=House('h_town_hall'); B=h.stone_box(-2.35,2.35,-1.45,2.10,0,1.95,'sand',3,'stone'); W=h.timber_box(-2.48,2.48,-1.60,2.18,2.02,3.75,.82); h.gable(-2.48,2.48,-1.60,2.18,3.75,5.75,'x',.30,.26,.10,'roof','timber')
for u in(.62,2.35,4.08): h.door(B[0],u,.98,1.62,'stone',u==2.35,True,'door' if u==2.35 else 'glass')
h.block((0,-1.82,0),(1.7,.66,.10),'stone'); h.block((0,-1.70,.10),(1.4,.44,.08),'stone')
for u in(.55,1.38,2.48,3.58,4.41): h.window(W[0],u,.62,.42,.68,True,u in(.55,2.48,4.41))
for w,L in((W[1],3.78),(W[3],3.78)): [h.window(w,u,.62,.42,.66,True,f) for u,f in((.8,1),(1.89,0),(2.98,1))]
for w in(B[1],B[3]): [h.window(w,u,.70,.42,.64,False,False,False,'stone') for u in(.8,1.78,2.75)]
[h.window(W[2],u,.62,.42,.66) for u in(.8,1.9,3.0,4.1)]; [h.window(B[2],u,.70,.42,.64,False,False,False,'stone') for u in(.9,2.35,3.8)]
T=h.stone_box(-.72,.72,-1.72,-.35,3.7,5.55,'sand',4,'stone'); 
for w in T: h.slab(w,-.05,w.L+.05,1.78,1.90,0,.10,'stone',1.05); h.slab(w,-.03,w.L+.03,.06,.16,0,.06,'stone')
f=T[0]; c=f.at(.72,1.02,.05); n=20
h.face([c+f.d*.40*math.cos(TAU*k/n)+Z*.40*math.sin(TAU*k/n) for k in range(n)],'timber',.95,f.n); h.face([c+f.n*.015+f.d*.335*math.cos(TAU*k/n)+Z*.335*math.sin(TAU*k/n) for k in range(n)],'plaster',1.05,f.n)
for k in range(12): a=TAU*k/12; p=c+f.n*.025+f.d*.27*math.cos(a)+Z*.27*math.sin(a); h.dab(p,f.n,.022,.022,'iron',.7,f.n,0,4)
for a,l in((.9,.24),(2.3,.17)): p=c+f.n*.03; q=p+(f.d*math.cos(a)+Z*math.sin(a))*l; m=(f.d*-math.sin(a)+Z*math.cos(a))*.018; h.quad([p-m,p+m,q+m*.4,q-m*.4],'iron',.8,f.n)
for x in(-.60,.60):
    for y in(-1.62,-.46): h.bar((x,y,5.55),(x,y,6.55),.07)
h.solid((0,-1.03,6.05),(.24,.24,.28),'gold',lambda d:.65+.35*d.z); h.limb([(0,-1.03,5.75),(0,-1.03,5.90)],[.30,.22],'gold',9,.8); h.bar((-.6,-1.03,6.42),(.6,-1.03,6.42),.04); h.block((0,-1.03,6.5),(1.42,1.40,.10),'timber'); h.spire(0,-1.03,.70,6.60,8.35,4,.16)
h.dormer(-1.55,-1.30,-.2,4.22,.64,.52); h.dormer(1.55,-1.30,-.2,4.22,.64,.52); h.dormer(-1.2,1.9,.9,4.22,.64,.52); h.dormer(1.2,1.9,.9,4.22,.64,.52)
h.chimney(1.85,1.2,4.6,6.30,.40); h.chimney(-1.85,1.2,4.6,6.25,.40)
h.banner(B[0],1.48,1.98,.44,1.15); h.banner(B[0],3.22,1.98,.44,1.15); h.lamp(B[0],1.72,1.25) ; h.lamp(B[0],2.98,1.25)
h.ivy(B[1],2.9,3.4,.5,9); h.ivy(B[0],.06,2.9,.10,5); h.ivy(B[3],.7,2.4,.5,6); h.ivy(B[2],1.5,2.8,1.1,10)
for x in(-1.55,1.55): h.shrub(x-.75*(1 if x>0 else -1)*-1,-1.95,.26,24,'bloom' if x>0 else 'gold')
h.done()
