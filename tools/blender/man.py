import sys; sys.path.insert(0,sys.argv[1]); from lib import *
def man(turn,pose):
    reset(); skin=mat('skin','c98a62','dca07a',.6,3,.05); hair=mat('hair','3b2214','5a3520',.9,14,.8); cl=mat('cl','5d6e34','7d8f48',.95,5,.35)
    cl2=mat('cl2','8a9560','a3ad78',.95,5,.3); br=mat('br','3e2d20','54402e',.95,5,.3); boot=mat('boot','3a2416','5c3a24',.7,6,.3); belt=mat('belt','4e2c16','6b4022',.6,6,.2)
    st=mat('st','7d848c','c3c9cf',.3,3,.05,.85); wd=mat('wd','6b4526','8e6038',.7,6,.3); dark=mat('dark','1a120e','241a14',.5,3,0)
    lean,hipz=pose['lean'],pose.get('hip',.92)
    T=lambda p:(p[0],p[1]*math.cos(lean)-(p[2]-hipz)*math.sin(lean),hipz+(p[2]-hipz)*math.cos(lean)+p[1]*math.sin(lean)) # lean forward to -Y
    for s,f in((-1,pose['fl']),(1,pose['fr'])):
        hip=(s*.11,0,hipz); foot=(s*(.13+pose.get('spread',0)),f,.1); kn=((hip[0]+foot[0])/2+s*.02,(hip[1]+foot[1])/2-.07,(hip[2]+foot[2])/2+.02)
        limb(br,hip,kn,.125,.1); limb(br,kn,(foot[0],foot[1],.32),.1,.095); limb(boot,(foot[0],foot[1],.42),(foot[0],foot[1],.1),.105,.085)
        ball(boot,(foot[0],foot[1]-.08,.075),(.085,.17,.08))
    limb(cl,T((0,0,.68)),T((0,0,1.0)),.25,.19); limb(cl,T((0,0,.98)),T((0,0,1.36)),.185,.215); ball(cl,T((0,0,1.4)),(.27,.17,.13))
    limb(belt,T((0,0,.97)),T((0,0,1.03)),.2,.2,20,False); box(st,T((0,-.2,1.0)),(.08,.03,.07),bevel=.01); box(belt,T((.2,-.04,.93)),(.09,.13,.15),bevel=.03)
    limb(skin,T((0,0,1.45)),T((0,0,1.58)),.075,.07); h=lambda x,y,z:T((x,y-.02,1.7+z))
    ball(skin,h(0,0,0),(.125,.135,.155)); ball(hair,h(0,.035,.045),(.138,.135,.145)); ball(hair,h(0,-.055,-.085),(.105,.095,.09))
    for i in range(7): limb(hair,h(-.09+i*.03,-.06,.13),h(-.1+i*.034,-.135,.075),.028,.012,8)
    ball(skin,h(0,-.14,-.005),(.022,.03,.035)); ball(skin,h(-.13,0,0),(.02,.03,.04)); ball(skin,h(.13,0,0),(.02,.03,.04))
    for s in(-1,1):
        ball(dark,h(s*.048,-.128,.02),(.014,.01,.012)); limb(hair,h(s*.075,-.125,.05),h(s*.025,-.137,.043),.011,.01,8)
    ax,ay=Vector(pose['axe'][0]),Vector(pose['axe'][1]); d=(ay-ax).normalized()
    limb(wd,ax,ay,.024,.024)
    side=d.cross(Vector((1,0,0))).normalized()*pose.get('blade',1); c=ay-d*.05; u=d*.5
    prism(st,[c+side*.02-d*.05+Vector((-.02,0,0)),c+side*.2-d*.14+Vector((-.02,0,0)),c+side*.24+Vector((-.02,0,0)),c+side*.2+d*.13+Vector((-.02,0,0)),c+side*.02+d*.05+Vector((-.02,0,0))],(.04,0,0),.008)
    box(st,c,(.07,.09,.09),bevel=.015)
    for s,t in((-1,pose['hl']),(1,pose['hr'])):
        sh=Vector(T((s*.24,0,1.4))); hd=ax.lerp(ay,t) if not isinstance(t,tuple) else Vector(t)
        el=(sh+hd)/2+Vector((s*.13,.05,-.1)); limb(cl2,sh,el,.085,.07); limb(cl2,el,el.lerp(hd,.2),.078,.074); limb(skin,el,hd,.055,.04); ball(skin,hd,(.05,.055,.05))
    root=bpy.data.objects.new('r',None); bpy.context.scene.collection.objects.link(root)
    for o in list(bpy.data.objects):
        if o.type=='MESH': o.parent=root
    root.rotation_euler=(0,0,turn)
carry=dict(lean=0,fl=-.02,fr=.04,axe=((.2,-.3,1.3),(.3,.38,1.62)),hl=(-.33,-.05,.88),hr=.12)
walk=lambda f:dict(carry,fl=f,fr=-f,lean=.05,hl=(-.33,f,.92))
chop=[dict(lean=-.05,spread=.1,fl=-.18,fr=.18,axe=((.05,-.3,1.1),(.3,.1,1.95)),hl=.1,hr=.5,blade=-1),
 dict(lean=-.15,spread=.1,fl=-.18,fr=.18,axe=((.02,-.15,1.75),(.1,.5,2.2)),hl=.05,hr=.4,blade=-1),
 dict(lean=.35,spread=.1,fl=-.18,fr=.18,axe=((0,-.45,1.05),(0,-1.2,1.15)),hl=.1,hr=.4,blade=-1),
 dict(lean=.6,spread=.1,fl=-.18,fr=.18,hip=.86,axe=((0,-.5,.8),(0,-1.1,.4)),hl=.1,hr=.4,blade=-1)]
jobs=[('big',.35,carry,700,900)]+[('dir%d'%i,.0+i*math.pi/2,walk(.24),220,300) for i in range(4)]+[('chop%d'%i,1.1,p,300,300) for i,p in enumerate(chop)]
for n,t,p,w,h in jobs:
    if len(sys.argv)>3 and n[:3] not in sys.argv[3]: continue
    man(t,p); camera((0,0,.95),(2.45*700/900 if n=='big' else 2.45*w/300),w,h); render(sys.argv[2]+'/man_'+n+'.png')
