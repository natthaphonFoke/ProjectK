"""ชิ้นส่วนที่ใช้ร่วมกัน คัดลอกจาก houses.py เรียกได้เลยในไฟล์โมเดล ชิ้นที่ไม่รับ h ใช้ h ของไฟล์โมเดล
sign ป้ายร้าน  table โต๊ะกับม้านั่ง  rough ก้อนหิน  tower ผนังหอกลม  band คิ้วหินรอบหอ  teeth rampart ใบเสมา  flagpole เสาธง  cone หลังคาหอกลม"""
def sign(h,w,u,v,shape):
    """a painted board on an iron arm"""
    h.bar(w.at(u,v,0),w.at(u,v,.62),.02,'iron'); h.bar(w.at(u,v-.22,0),w.at(u,v,.30),.014,'iron'); c=w.at(u,v-.30,.40); a,b=w.n,Z
    for e in(-.12,.12): h.bar(c+a*e+Z*.20,c+a*e+Z*.30,.008,'iron')
    for s2 in(-1,1):
        n=w.d*s2; k=lambda x,y,o=.03:c+a*x*s2+b*y+n*o; h.quad([k(-.22,-.19),k(.22,-.19),k(.22,.20),k(-.22,.20)],'timber',.95,n); h.quad([k(-.18,-.15,.036),k(.18,-.15,.036),k(.18,.16,.036),k(-.18,.16,.036)],'plaster',1.0,n)
        for p,col,l in shape: h.face([k(x,y,.044) for x,y in p],col,l,n)
def table(x,y,turn):
    m=Matrix.Rotation(turn,3,'Z'); at=lambda a,b,c2:Vector((x,y,0))+m@Vector((a,b,c2)); h.block(at(0,0,.46),(1.05,.46,.06),'plank',turn)
    for e in(-1,1): h.bar(at(e*.42,-.16,0),at(e*.42,.16,.47),.03); h.bar(at(e*.42,.16,0),at(e*.42,-.16,.47),.03); h.block(at(0,e*.42,.25),(.98,.20,.05),'plank',turn,.95); [h.bar(at(k*.38,e*.42,0),at(k*.38,e*.42,.26),.028) for k in(-1,1)]
    for a,b in((-.30,.08),(.10,-.10),(.34,.10)): p=at(a,b,.52); h.limb([p,p+Z*.12],[.045,.045],'gold',7,.85); h.limb([p+Z*.115,p+Z*.145],[.048,.044],'plaster',7,1.15)
def rough(h,x,y,r,z=.0,color='stone',flat=1.0,light=1.0): h.solid((x,y,z+r*.55*flat),(r,r*R.uniform(.82,1.0),r*R.uniform(.80,.98)*flat),color,lambda d:(.62+.38*d.z)*light,ICO2,.16)
def tower(h,cx,cy,r,z0,z1,n=12,color='stone',count=4,light=1.0,turn=0.0):
    """a round tower; returns its flat sides"""
    p=lambda k:(cx+r*math.cos(turn+TAU*k/n),cy+r*math.sin(turn+TAU*k/n)); W=[]
    for k in range(n):
        a,b=Vector(p(k)),Vector(p(k+1)); w=Side(a,b-a,(b-a).length,z0); h.sheet(w,z1-z0,color,(.70*light,.94*light),3); h.stones(w,z1-z0,color,count,0,.85); W.append(w)
    return W
def band(h,cx,cy,r,z,t=.12,out=.07,n=12,color='sand',turn=0.0):
    for k in range(n):
        a,b=turn+TAU*k/n,turn+TAU*(k+1)/n; A,B=Vector((math.cos(a),math.sin(a),0)),Vector((math.cos(b),math.sin(b),0)); c=Vector((cx,cy,z)); o=(A+B).normalized()
        h.quad([c+A*(r+out),c+B*(r+out),c+B*(r+out)+Z*t,c+A*(r+out)+Z*t],color,1.0,o); h.quad([c+A*(r+out)+Z*t,c+B*(r+out)+Z*t,c+B*(r-.1)+Z*t,c+A*(r-.1)+Z*t],color,1.08,Z); h.quad([c+A*r,c+B*r,c+B*(r+out),c+A*(r+out)],color,.55,-Z)
def teeth(h,cx,cy,r,z,n=10,a=.26,b=.18,c=.30,color='stone'):
    for k in range(n): t=TAU*(k+.5)/n; h.block((cx+r*math.cos(t),cy+r*math.sin(t),z),(b,a,c),color,t,R.uniform(.92,1.08))
def rampart(h,w,z,color='stone',step=.52,depth=.34):
    """a walk on top of a wall with teeth towards the outside"""
    h.quad([w.at(0,z,0),w.at(w.L,z,0),w.at(w.L,z,-depth),w.at(0,z,-depth)],'sand',.92,Z); h.slab(w,0,w.L,z-.10,z,0,.07,'sand',1.02)
    n=max(1,int(w.L/step)); [h.slab(w,w.L*(i+.5)/n-.14,w.L*(i+.5)/n+.14,z,z+.32,-.13,.05,color,R.uniform(.95,1.1)) for i in range(n)]
@unseen
def hidden_bar(h,*a): h.bar(*a)
def flagpole(h,x,y,z,*a):
    """the flag is gone, a small gold spike ends the roof"""
    _flag(h,x,y,z,*a)
    if z>0: h.limb([(x,y,z-.06),(x,y,z+.30)],[.05,.010],'gold',8,1.0)
@unseen
def _flag(h,x,y,z,height=.9,color='cloth',size=.62):
    h.bar((x,y,z),(x,y,z+height),.022,'iron'); h.solid((x,y,z+height+.03),.045,'gold')
    for i in range(4):
        u,v=i/4,(i+1)/4; f=lambda t,e:Vector((x+.02+size*t,y+.05*math.sin(t*5),z+height-.04-e*(.34*(1-.45*t))-.05*t)); h.face([f(u,0),f(v,0),f(v,1),f(u,1)],color,1.05-.1*u,Vector((0,-1,.2)),[u,v,v,u],1.0)
def cone(x,y,r,z0,z1,n=12): h.spire(x,y,r,z0,z1,n,.14,'roof',0)
ell=lambda cx,cy,a,b,n=10:[(cx+a*math.cos(TAU*k/n),cy+b*math.sin(TAU*k/n)) for k in range(n)]
def ring(z0,z1,r0,r1,color,n=10,l=1.0): [h.quad([c+Vector((r0*math.cos(a),r0*math.sin(a),z0)),c+Vector((r0*math.cos(b),r0*math.sin(b),z0)),c+Vector((r1*math.cos(b),r1*math.sin(b),z1)),c+Vector((r1*math.cos(a),r1*math.sin(a),z1))],color,[.82*l,.82*l,l,l],Vector((math.cos((a+b)/2),math.sin((a+b)/2),0))) for a,b in((TAU*k/n,TAU*(k+1)/n) for k in range(n))]
