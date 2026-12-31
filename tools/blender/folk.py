"""Two-legged monsters on the villagers' own skeleton: a lost skeleton guard, a mushroom fellow and a wood imp (docs/CREATURES.md).
usage (repo root): python tools/blender/folk.py bones|shroom|imp
Writes assets/models/beasts/<name>.glb with the clips idle, walk, strike and fall. Tools, bones and poses come from trial/chibi_modular.py, so every villager pose fits them too."""
import bpy, math, os, random, sys
from mathutils import Vector, Matrix
SRC=open('tools/blender/trial/chibi_modular.py').read(); NAME=sys.argv[1]
exec(SRC[:SRC.index('# Legs & rolled-cuff chunky')])   # helpers, palette and the place of the head
R=random.Random(3)
W1=lambda bone: (lambda p,f=0.0:{bone:1.0})
def egg(c,r,color,bone,light=.95,n=10,lat=6,tilt=0.0,turn=0.0,power=2.0): ellipsoid(c,r if hasattr(r,'__len__') else (r,r,r),color,W1(bone),lat=lat,n=n,light=lambda f:light-.20+.20*min(1,f*1.6),tilt=tilt,rot_z=turn,power=power)
def bone(a,b,r,where,color='skin',knob=1.55):
    """a cartoon bone: a thin shaft with two round ends"""
    a,b=Vector(a),Vector(b); limb([(a,r),(a.lerp(b,.5),r*.78),(b,r)],color,W1(where),n=8,light=lambda f:.93); egg(a,r*knob,color,where,.97,8,5); egg(b,r*knob,color,where,.93,8,5)
def leaf(a,b,wide,color,where,light=.95): a,b=Vector(a),Vector(b); limb([(a,wide*.5,wide*.25),(a.lerp(b,.45),wide,wide*.35),(b,wide*.06,wide*.05)],color,W1(where),n=6,light=lambda f:light)
SIDES=(('R',-1),('L',1))
def arm(d): return Vector((d*.142,0,.542)),Vector((d*.212,-.006,.440)),Vector((d*.268,-.014,.354)),Vector((d*.295,-.018,.305))
def eye(d,x,y,z,r,glow=True):
    # wild things have a warm light in the eye
    egg(HC+Vector((d*x,y,z)),(r,r*.6,r*1.1),'straw' if glow else 'eye','head',1.1,8,5)

if NAME=='bones':
    # an old guard who forgot that his watch is over. Big round skull, small body: funny first, spooky second
    for s,d in SIDES:
        bone((d*.070,0,.285),(d*.088,-.005,.182),.021,'thigh'+s); bone((d*.088,-.005,.165),(d*.088,-.010,.055),.019,'shin'+s); egg((d*.088,-.038,.024),(.044,.082,.026),'skin','shin'+s,.95,10,5)
        for k in(-1,0,1): egg((d*.088+k*.026,-.108,.020),(.015,.024,.018),'skin','shin'+s,.98,6,4)
        a,e,w,h=arm(d); bone(a,e,.020,'arm'+s); bone(e+(w-e)*.08,w,.018,'fore'+s); egg(h,(.034,.028,.036),'skin','fore'+s,.95,8,5)
        for k in(-1,0,1): v=(h-w).normalized(); limb([(h+Vector((0,k*.018,0))+v*.012,.0115),(h+Vector((0,k*.022,0))+v*.052,.009)],'skin',W1('fore'+s),n=6,light=lambda f:.95)
        egg((d*.118,.002,.548),(.040,.030,.022),'skin','spine',.97,8,5)
    egg((0,.004,.300),(.098,.062,.040),'skin','hips',.92,12,6,power=2.4); egg((0,-.030,.292),(.030,.040,.026),'eye','hips',.6,8,5)
    for k in range(5): egg((0,.030,.340+.052*k),(.026,.026,.022),'skin','hips' if k<1 else 'spine',.92,8,5)
    # three ribs: hoops round the chest, wider at the top
    for z,x,y in((.395,.092,.070),(.445,.112,.082),(.497,.120,.086)):
        ring=[(Vector((x*math.sin(a),-y*math.cos(a),z-.018*math.cos(a))),.0135) for a in (math.radians(28+304*k/14) for k in range(15))]
        limb(ring,'skin',W1('spine'),n=6,light=lambda f:.96)
    egg((0,-.080,.455),(.018,.014,.062),'skin','spine',.98,8,5)
    # skull: a bun with a small jaw, big dark sockets and a spark in each
    egg(HC+Vector((0,.012,.034)),(.176,.168,.166),'skin','head',1.0,20,9,power=2.2); egg(HC+Vector((0,-.052,-.098)),(.112,.098,.062),'skin','head',.94,16,6,power=2.5)
    for s,d in SIDES:
        egg(HC+Vector((d*.068,-.136,.004)),(.049,.030,.056),'eye','head',.9,14,7,turn=d*22); eye(d,.062,-.166,-.004,.016); egg(HC+Vector((d*.130,-.080,-.058)),(.034,.050,.026),'skin','head',1.0,10,5,turn=d*30)
    egg(HC+Vector((0,-.158,-.050)),(.014,.010,.019),'eye','head',.8,8,5)
    for k in range(5): egg(HC+Vector(((k-2)*.026,-.148+.004*abs(k-2)**1.5,-.092)),(.0115,.010,.016),'white','head',1.05,6,4)
    limb([(HC+Vector((k*.030,-.150+.0045*abs(k)**1.6,-.110)),.0042) for k in(-2.2,-1,0,1,2.2)],'eye',W1('head'),n=5,light=lambda f:.8)
    limb([(HC+Vector(q),.0045) for q in((.040,-.112,.140),(.058,-.112,.118),(.052,-.128,.096),(.072,-.126,.074))],'eye',W1('head'),n=5,light=lambda f:.7)
    # what the wood gave him: a dented pot helmet, a sprout, moss and a torn scarf
    t=Vector((-.008,.018,.112)); rings([(HC+t+Vector((-.004*k,.003*k,z)),r,r*.97) for k,(z,r) in enumerate(((-.012,.190),(.016,.192),(.050,.182),(.086,.152),(.112,.100),(.126,.020)))],'iron',W1('head'),n=11,light=lambda f:.80+.20*f)
    rings([(HC+t+Vector((0,0,z)),r,r*.96) for z,r in((-.016,.192),(-.014,.216),(.004,.214),(.008,.190))],'leather',W1('head'),n=11,light=lambda f:.9)
    top=HC+t+Vector((-.045,.015,.112)); limb([(top,.007),(top+Vector((.006,-.004,.05)),.006),(top+Vector((-.002,-.008,.085)),.005)],'felt',W1('head'),n=6); q=top+Vector((-.002,-.008,.082)); leaf(q,q+Vector((.075,-.025,.035)),.028,'felt','head',1.0); leaf(q,q+Vector((-.066,-.020,.050)),.025,'felt','head',.9)
    rings(rows_of([(.548,.112,.094,-.002),(.556,.130,.112,-.004),(.588,.128,.110,-.006),(.602,.098,.086,-.004)]),'accent',SPINE,n=11,light=lambda f:.82+.18*f)
    leaf((.055,-.104,.572),(.082,-.128,.420),.036,'accent','spine',.92); leaf((.030,-.108,.572),(.022,-.132,.455),.030,'accent','spine',.82)
    for k in range(7): x,y=R.uniform(-.10,.10),R.uniform(-.02,.06); leaf((x,y,.556),(x*1.35,y+R.uniform(-.03,.03),.60+R.uniform(.0,.03)),.020,'felt','spine',R.uniform(.8,1.05))
    # a rusty sword
    limb([((0,0,-.05),.014),((0,0,.055),.014)],'leather',TOOL,n=7); box((0,0,.070),(.030,.120,.022),'straw',TOOL,light=.9,bevel=.2); egg((0,0,-.062),.022,'straw','tool')
    limb([((0,0,.078),.010,.034),((0,0,.28),.009,.032),((0,0,.36),.008,.027),((0,0,.415),.002,.004)],'iron',TOOL,n=6,light=lambda f:.96)
if NAME=='shroom':
    # the cap is the whole silhouette; the face sits low on the stem
    rings(rows_of([(.105,.120,.112,0),(.150,.158,.146,0),(.230,.170,.156,0),(.330,.150,.138,0),(.450,.128,.118,0),(.560,.118,.110,0),(.640,.120,.112,0)]),'skin',lambda p,f=0:torso_w(p) if p.z<.52 else mixw({'spine':1.0},{'head':1.0},mix(p.z,.52,.60)),n=12,light=lambda f:.80+.18*f)
    for s,d in SIDES:
        limb([((d*.078,0,.22),.062),((d*.084,-.004,.12),.056),((d*.086,-.012,.05),.058)],'skin',lambda p,f=0,s=s:{'thigh'+s:1-mix(-p.z,-.19,-.14),'shin'+s:mix(-p.z,-.19,-.14)},n=9,light=lambda f:.88-.1*f); egg((d*.088,-.034,.034),(.066,.092,.038),'cloth','shin'+s,.92,12,5)
        a,e,w,h=arm(d); limb([(a+Vector((-d*.045,0,-.02)),.040),(a.lerp(e,.5),.036),(e,.034),(w,.036),(h,.040),(h+(h-w)*.45,.018)],'skin',lambda p,f=0,s=s:{'arm'+s:1-mix(-p.z,-.46,-.41),'fore'+s:mix(-p.z,-.46,-.41)},n=9,light=lambda f:.94)
        egg(HC+Vector((d*.056,-.118,-.112)),(.016,.010,.024),'eye','head',.95,8,5); egg(HC+Vector((d*.056-.005,-.128,-.103)),(.006,.004,.007),'white','head',1.1,6,4); egg(HC+Vector((d*.088,-.096,-.140)),(.020,.010,.013),'cheek','head',1.0,8,4)
    egg(HC+Vector((0,.0,-.12)),(.128,.120,.11),'skin','head',.95,16,7); limb([(HC+Vector((k*.013,-.1215,-.146-.005*(1-abs(k)))),.0045) for k in(-1,0,1)],'eye',W1('head'),n=5)
    for k in range(18): a=2*math.pi*k/18; leaf((.115*math.sin(a),.106*math.cos(a),.520),(.182*math.sin(a),.168*math.cos(a),.425-.02*(k%2)),.034,'cloth','spine',.92+.08*(k%2))
    C=HC+Vector((0,.012,0)); rings([(C+Vector((0,.004*k,z)),r,r*.97) for k,(z,r) in enumerate(((-.030,.10),(-.044,.24),(-.040,.315),(-.012,.338),(.040,.322),(.105,.270),(.160,.190),(.192,.100),(.202,.020)))],'accent',W1('head'),n=13,light=lambda f:.55+.47*min(1,f*2.1))
    for k in range(22): a=2*math.pi*k/22; limb([(C+Vector((.125*math.sin(a),.120*math.cos(a),-.036)),.006),(C+Vector((.295*math.sin(a),.285*math.cos(a),-.047)),.008)],'white',W1('head'),n=4,light=lambda f:.82)
    for a,h,r in((.2,.05,.050),(1.5,.02,.040),(2.5,.09,.046),(3.6,.03,.052),(4.6,.10,.040),(5.5,.02,.044),(.9,.135,.036),(3.0,.155,.038),(5.0,.165,.030),(-.45,.115,.034)):
        q=.335*math.sqrt(max(.03,1-(h/.205)**1.7)); p=C+Vector((q*math.sin(a),-q*math.cos(a),h)); egg(p,(r,r,r*.40),'white','head',1.05,10,5,tilt=math.degrees(math.atan2(q/.32,.35+h/.2))*.75,turn=math.degrees(a))
    for x,y,h in((.115,.070,.085),(.145,.045,.055)): limb([((x,y,.545),.012),((x,y,.545+h),.010)],'white',SPINE,n=6); egg((x,y,.548+h),(.032,.032,.020),'accent','spine',1.0,10,5)
if NAME=='imp':
    # small dark body, a carved bone mask with branch horns, a cloak of leaves and an ember lantern
    rings(rows_of([(.255,.110,.096,0),(.300,.136,.120,0),(.380,.132,.116,0),(.480,.118,.100,0),(.560,.092,.080,0),(.610,.066,.062,0)]),'skin',torso_w,n=11,light=lambda f:.82+.18*f)
    for s,d in SIDES:
        limb([((d*.080,.004,.30),.066),((d*.088,-.018,.205),.054),((d*.088,.020,.105),.032),((d*.088,.000,.045),.032)],'skin',lambda p,f=0,s=s:{'thigh'+s:1-mix(-p.z,-.20,-.15),'shin'+s:mix(-p.z,-.20,-.15)},n=9,light=lambda f:.92)
        for k in(-1,1): limb([((d*.088+k*.018,-.012,.052),.024),((d*.088+k*.021,-.040,.004),.027)],'boots',W1('shin'+s),n=7,light=lambda f:.95)
        a,e,w,h=arm(d); limb([(a+Vector((-d*.03,0,0)),.046),(e,.034),(w,.032),(h,.036),(h+(h-w)*.3,.022)],'skin',lambda p,f=0,s=s:{'arm'+s:1-mix(-p.z,-.46,-.41),'fore'+s:mix(-p.z,-.46,-.41)},n=9,light=lambda f:.95)
        v=(h-w).normalized()
        for k in(-1,0,1): limb([(h+Vector((0,k*.020,0))+v*.01,.012),(h+Vector((0,k*.026,0))+v*.058,.004)],'boots',W1('fore'+s),n=5)
        # branch horns: two forks each, so the outline is a small stag
        b=HC+Vector((d*.085,-.010,.130)); p1,p2,p3=b+Vector((d*.055,.012,.075)),b+Vector((d*.115,.020,.130)),b+Vector((d*.120,.010,.215)); limb([(b,.024),(p1,.020),(p2,.016),(p3,.005)],'wood',HEAD,n=7,light=lambda f:.85+.15*f); limb([(p1,.014),(p1+Vector((-d*.012,-.022,.085)),.004)],'wood',HEAD,n=6); limb([(p2,.012),(p2+Vector((d*.070,.0,.050)),.004)],'wood',HEAD,n=6); leaf(p2,p2+Vector((d*.050,-.020,-.030)),.020,'felt','head',1.0)
        limb([(HC+Vector((d*.150,.010,.000)),.036,.050),(HC+Vector((d*.225,.030,.020)),.026,.042),(HC+Vector((d*.300,.050,.010)),.005,.008)],'skin',HEAD,n=7,light=lambda f:.95)
    egg(HC+Vector((0,.012,.0)),(.165,.152,.168),'skin','head',.95,18,8,power=2.2)
    # the mask: a pale shield with a long nose
    rows=[]
    for z,x in((-.150,.030),(-.120,.056),(-.070,.086),(-.010,.128),(.050,.140),(.100,.118),(.128,.060)): rows.append((HC+Vector((0,-.098-.030*(1-abs(z)/.16),z)),x,.052 if abs(z)<.1 else .036))
    rings(rows,'white',HEAD,n=11,light=lambda f:.88+.14*f)
    for s,d in SIDES: egg(HC+Vector((d*.060,-.165,.012)),(.036,.016,.030),'eye','head',.9,12,6,turn=d*14); eye(d,.057,-.180,.010,.0145); limb([(HC+Vector((d*.030,-.182,.050)),.006),(HC+Vector((d*.095,-.160,.074)),.006)],'accent',HEAD,n=5); egg(HC+Vector((d*.014,-.166,-.110)),(.006,.006,.012),'eye','head',.8,6,4)
    limb([(HC+Vector((0,-.186,.050)),.007),(HC+Vector((0,-.180,.098)),.007)],'accent',HEAD,n=5)
    # cloak of leaves, three rows
    for row,(z,x,y,l,n) in enumerate(((.440,.170,.150,.150,13),(.515,.150,.130,.135,12),(.585,.110,.098,.115,11))):
        for k in range(n):
            a=2*math.pi*(k+.5*(row%2))/n
            if abs(math.atan2(math.sin(a-math.pi),math.cos(a-math.pi)))<.42 and row<2: continue
            leaf((x*.72*math.sin(a),y*.72*math.cos(a),z),(x*1.16*math.sin(a),y*1.16*math.cos(a),z-l),.050,'felt' if (k+row)%4 else 'accent','spine' if row else 'hips',.80+.10*row+.08*(k%2))
    limb([((0,.090,.31),.022),((0,.175,.26),.018),((0,.245,.31),.014),((.02,.270,.39),.010)],'skin',HIPS,n=7); leaf((.02,.268,.38),(.03,.285,.47),.030,'accent','hips',1.0)
    # a crooked stick with an ember in a cage
    limb([((0,0,-.36),.014),((.006,0,.0),.016),((-.004,0,.30),.016),((.02,-.04,.40),.013),((.02,-.10,.42),.010)],'wood',TOOL,n=7); limb([((.02,-.10,.415),.004),((.02,-.10,.375),.004)],'iron',TOOL,n=5)
    egg((.02,-.10,.325),(.030,.030,.036),'straw','tool',1.2,10,6)
    for k in range(5): a=2*math.pi*k/5; limb([((.02+.012*math.cos(a),-.10+.012*math.sin(a),.374),.005),((.02+.042*math.cos(a),-.10+.042*math.sin(a),.328),.005),((.02+.016*math.cos(a),-.10+.016*math.sin(a),.280),.005)],'iron',TOOL,n=4)
part('skin')
TAIL=SRC[SRC.index('# 5. CREATE BLENDER MESHES'):]; exec(TAIL[TAIL.index('def build_mesh'):TAIL.index("action('idle', 48")])

# --- how a two-legged one walks: the weight moves over the foot on the ground, hips and shoulders turn against each other
def held(lean=0,side=0): h=hand('R'); put_tool(Matrix.Translation(h)@Matrix.Rotation(math.radians(lean),4,'X')@Matrix.Rotation(math.radians(side),4,'Y'))
def shift(x,y,z): PB['hips'].location=ad.bones['hips'].matrix_local.to_3x3().inverted()@Vector((x,y,z))
STYLE=dict(bones=dict(sway=.020,bob=.016,roll=7,arm=30,nod=6,lean=2),shroom=dict(sway=.034,bob=.020,roll=11,arm=22,nod=3,lean=0),imp=dict(sway=.014,bob=.024,roll=5,arm=26,nod=5,lean=12))[NAME]
def stride(t):
    a=2*math.pi*t; s=math.sin(a); g=STYLE
    # s=1: the right foot is in front and has just come down; the body is lowest there and highest when the legs pass
    for k,d in(('R',1),('L',-1)): turn('thigh'+k,(X,-27*s*d-2),(Y,-g['roll']*.6*math.cos(a))); turn('shin'+k,(X,6+46*max(0,math.cos(a)*d)))
    shift(g['sway']*math.cos(a),0,-.012+g['bob']*.5*math.cos(2*a)); turn('hips',(Y,g['roll']*.6*math.cos(a)),(Zx,5*s)); turn('spine',(X,g['lean']),(Y,-g['roll']*.9*math.cos(a)),(Zx,-11*s)); turn('head',(X,-g['lean']*.8+g['nod']*math.cos(2*a-.6)),(Y,g['roll']*.5*math.cos(a-.5)),(Zx,5*s))
    turn('armL',(Y,DOWN),(X,-g['arm']*s)); turn('foreL',(X,-16-10*max(0,s))); turn('armR',(Y,-DOWN+8),(X,-14+g['arm']*.35*s)); turn('foreR',(X,-34)); held(18+4*s,-8)
def rest(t):
    a=2*math.pi*t; s=math.sin(a); shift(.010*s,0,-.004-.004*math.cos(2*a)); turn('spine',(X,1.5*math.cos(2*a)),(Y,-1.5*s)); look=22*math.sin(a)**3; tilt=9*math.sin(a) if NAME!='shroom' else 5*s
    turn('head',(X,-1.5*math.cos(2*a)),(Y,tilt),(Zx,look)); turn('armL',(Y,DOWN+2*s),(X,-4)); turn('foreL',(X,-12)); turn('armR',(Y,-DOWN+8),(X,-10)); turn('foreR',(X,-32)); held(14,-8)
def soft(k): k=max(0,min(1,k)); return k*k*(3-2*k)
def strike(t):
    # slow gather, very quick blow, slow return: the eye reads the danger before it lands
    up=soft(t/.36)-soft((t-.42)/.12); hit=soft((t-.42)/.12)-soft((t-.64)/.36)
    shift(0,.030*up-.070*hit,-.014*up-.024*hit); turn('spine',(X,-16*up+26*hit),(Zx,-24*up+20*hit)); turn('head',(X,8*up-14*hit),(Zx,20*up-14*hit)); turn('thighR',(X,10*up-26*hit)); turn('shinR',(X,8*up+18*hit)); turn('thighL',(X,-10*up+20*hit)); turn('shinL',(X,12*up+8*hit))
    turn('armR',(Y,-DOWN+8+10*up),(X,-10-140*up-52*hit)); turn('foreR',(X,-32-40*up+18*hit)); turn('armL',(Y,DOWN-26*up),(X,-14*up+34*hit)); turn('foreL',(X,-12-18*up)); held(14-60*up+92*hit,-8)
def tumble(t):
    if NAME!='bones':
        k=soft((t-.12)/.42); b=.035*math.sin(math.pi*max(0,min(1,(t-.54)/.14))); q=soft(t/.12)-k
        shift(0,.10*k,-.10*q-.215*k+b); turn('hips',(X,6*q-84*k)); turn('spine',(X,8*q-6*k)); turn('head',(X,10*q+6*k)); turn('armL',(Y,DOWN-50*k)); turn('armR',(Y,-DOWN+50*k)); turn('thighL',(X,-14*k),(Y,-8*k)); turn('thighR',(X,-4*k),(Y,8*k)); turn('shinL',(X,18*k)); turn('shinR',(X,8*k)); held(14+60*k,-8-40*k); return
    # bones come apart into a neat heap, the skull lands last and looks up. Played backwards he gets up again
    heap=dict(thighL=((.10,-.05,.03),86,30),thighR=((-.11,.02,.03),84,-40),shinL=((.17,.06,.03),88,70),shinR=((-.16,-.08,.03),86,-75),hips=((0,.03,.045),12,8),spine=((0,.01,.115),64,12),armL=((.20,-.06,.03),80,120),armR=((-.20,.05,.03),82,-130),foreL=((.13,-.15,.03),84,150),foreR=((-.10,-.16,.03),86,-160),head=((.02,-.05,.205),-8,14),tool=((-.27,-.10,.02),88,60))
    late=dict(shinL=0,shinR=.02,thighL=.04,thighR=.06,hips=.08,foreL=.10,foreR=.06,armL=.14,armR=.12,spine=.12,head=.22,tool=.10)
    rest(0); bpy.context.view_layer.update(); start={b.name:b.matrix.copy() for b in PB}
    for n in('hips','spine','thighL','thighR','shinL','shinR','armL','armR','foreL','foreR','head','tool'):
        (x,y,z),tip,turn_=heap[n]; k=max(0,min(1,(t-.10-late[n])/.30)); fall=k*k; m=start[n]; at=m.translation.lerp(Vector((x,y,z)),fall)
        if n=='head': at.z=m.translation.z+(z-m.translation.z)*fall+(.05*math.sin(math.pi*max(0,min(1,(t-.62)/.13))) if k>=1 else 0)
        goal=Matrix.Rotation(math.radians(turn_),3,'Z')@Matrix.Rotation(math.radians(tip),3,'X')@ad.bones[n].matrix_local.to_3x3(); q=m.to_quaternion().slerp(goal.to_quaternion(),soft(k)); bpy.context.view_layer.update(); PB[n].matrix=Matrix.Translation(at)@q.to_matrix().to_4x4()
action('idle',96,rest,4); action('walk',24,stride,2); action('strike',28,strike,1); action('fall',36,tumble,1)
for b in PB: b.rotation_quaternion=(1,0,0,0); b.location=(0,0,0)
os.makedirs('assets/models/beasts',exist_ok=True); bpy.ops.export_scene.gltf(filepath=os.path.abspath('assets/models/beasts/%s.glb'%NAME),export_materials='NONE',export_animation_mode='NLA_TRACKS',export_force_sampling=True)
print('BEAST',NAME,sum(len(f)-2 for f in F),'triangles')
