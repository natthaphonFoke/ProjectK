"""Small round villagers for the painted look: one model with many hair styles and hats, coloured in the game.
usage (repo root): python tools/blender/little.py
Uses the skeleton, tools and poses of person.py, so every pose works the same. Writes assets/models/little.glb (since T098 the game uses the newer trial/chibi_modular.py instead; running this brings the old look back).
UV x picks a colour of the palette (see COLORS), UV y is painted light, 1 is full."""
import math, re, sys
SRC=open('tools/blender/person.py').read(); sys.argv=['person.py','farmer']
exec(SRC[:SRC.index('# legs and boots')])
COLORS=['skin','cloth','trousers','hair','boots','leather','wood','iron','straw','eye','cheek','accent','white','felt']
def tone(name,light=1.0): return ((COLORS.index(name)+.5)/16,light)
V.clear(); F.clear(); UV.clear(); W.clear()
def mixw(a,b,k): return {g:a.get(g,0)*(1-k)+b.get(g,0)*k for g in set(a)|set(b)}
def rings(rows,color,weight,n=14,close=(True,True),light=None):
    """rows: (centre, x radius, y radius) from bottom to top or along a limb; the ring lies across z unless axes are given"""
    b=len(V)
    for i,row in enumerate(rows):
        c,rx,ry=row[:3]; u,v=row[3:] if len(row)>3 else (Vector((1,0,0)),Vector((0,1,0)))
        for k in range(n):
            t=2*math.pi*k/n; p=Vector(c)+u*rx*math.cos(t)+v*ry*math.sin(t); V.append(tuple(p)); W.append(weight(p,i/(len(rows)-1)))
    lit=light or (lambda f:1)
    for i in range(len(rows)-1):
        for k in range(n):
            j=(k+1)%n; F.append((b+i*n+k,b+i*n+j,b+i*n+n+j,b+i*n+n+k)); a,z=lit(i/(len(rows)-1)),lit((i+1)/(len(rows)-1)); UV.append([tone(color,a),tone(color,a),tone(color,z),tone(color,z)])
    for i,on in((0,close[0]),(len(rows)-1,close[1])):
        if on: F.append(tuple(b+i*n+k for k in range(n))); UV.append([tone(color,lit(i/(len(rows)-1)))]*n)
def ball(c,r,color,weight,lat=8,n=14,z0=-1,z1=1,light=None,tilt=None):
    rows=[]
    for i in range(lat+1):
        a=math.asin(z0)+(math.asin(z1)-math.asin(z0))*i/lat; q=max(.02,math.cos(a)); o=Vector((0,0,r[2]*math.sin(a))); m=Matrix.Rotation(math.radians(tilt or 0),3,'X')
        rows.append((Vector(c)+m@o,r[0]*q,r[1]*q,m@Vector((1,0,0)),m@Vector((0,1,0))))
    rings(rows,color,weight,n,light=light)
def limb(points,color,weight,n=10,light=None):
    rows=[]
    for i,(p,r) in enumerate(points):
        a,b=Vector(points[max(0,i-1)][0]),Vector(points[min(len(points)-1,i+1)][0]); d=(b-a).normalized(); u=d.cross(Vector((0,1,0))).normalized(); rows.append((Vector(p),r,r,u,u.cross(d)))
    rings(rows,color,weight,n,light=light)
HEAD=lambda p,f:{'head':1}
SPINE=lambda p,f:{'spine':1}
def cloth(p,f=0):
    up=mix(p.z,.44,.60); low=(1-mix(p.z,.24,.44))*.75; c=mix(p.x,-.10,.10)
    return {'spine':up,'hips':(1-up)*(1-low),'thighL':(1-up)*low*c,'thighR':(1-up)*low*(1-c)}
def rows_of(t): return [((0,y,z),x,d) for z,x,d,y in t]
# legs and boots
for s,d in(('R',-1),('L',1)):
    hip,knee,foot=Vector(world(290+d*52,720,630)),Vector(world(290+d*68,712,800)),Vector(world(290+d*80,700,985))
    def wl(p,f,s=s): k=mix(-p.z,-.29,-.21); return {'thigh'+s:1-k,'shin'+s:k}
    limb([(hip,.075),(hip.lerp(knee,.5),.07),(knee,.062),(knee.lerp(foot,.5),.056),(foot,.054)],'trousers',wl,12,lambda f:1-.25*f)
    limb([(foot+Vector((0,0,.10)),.064),(foot+Vector((0,0,.05)),.062),(foot,.06),(foot-Vector((0,0,.03)),.055)],'boots',lambda p,f,s=s:{'shin'+s:1},12)
    ball(foot+Vector((0,-.035,-.012)),(.062,.10,.052),'boots',lambda p,f,s=s:{'shin'+s:1},6,12,light=lambda f:.75+.25*f)
# round tunic with a hem and a belt
rings(rows_of([(.265,.165,.140,0),(.27,.188,.160,0),(.33,.182,.156,0),(.42,.168,.146,0),(.50,.160,.140,-.003),(.58,.155,.134,-.004),(.66,.144,.122,-.002),(.72,.124,.104,0),(.765,.092,.08,0),(.80,.06,.056,0)]),'cloth',cloth,20,light=lambda f:.80+.2*min(1,f*2))
rings(rows_of([(.455,.170,.150,0),(.46,.175,.155,0),(.495,.173,.153,0),(.50,.166,.146,0)]),'leather',cloth,20)
# arms, sleeves and mittens
for s,d in(('R',-1),('L',1)):
    a,b,c=Vector(world(290+d*100,690,338)),Vector(world(290+d*150,662,500)),Vector(world(290+d*205,704,614))
    def wa(p,f,s=s): k=mix(-p.z,-.62,-.55); t=1-mix(-p.z,-.76,-.70); return {'spine':t*.35*(1-k),'arm'+s:(1-t*.35)*(1-k),'fore'+s:k}
    limb([(a+Vector((-d*.03,0,.015)),.035),(a,.055),(a.lerp(b,.5),.058),(b,.056),(b.lerp(c,.5),.056),(c,.060)],'cloth',wa,12,lambda f:1-.12*f)
    e=c+(c-b).normalized()*.03; ball(e,(.045,.045,.045),'skin',lambda p,f,s=s:{'fore'+s:1},6,10)
# head: wide cheeks, a button nose, two eyes
HC=Vector((0,-.006,.895)); ball(HC,(.148,.138,.138),'skin',HEAD,12,22,light=lambda f:.86+.14*min(1,f*2.5))
ball(HC+Vector((0,-.140,-.022)),(.021,.021,.019),'cheek',HEAD,5,8)
for d in(-1,1):
    ball(HC+Vector((d*.052,-.1275,.004)),(.0135,.009,.021),'eye',HEAD,6,8); ball(HC+Vector((d*.084,-.1045,-.035)),(.026,.012,.017),'cheek',HEAD,4,8)
    ball(HC+Vector((d*.146,.004,-.005)),(.018,.026,.032),'skin',HEAD,5,8)
exec("PARTS={'body':(0,len(V))}\n"+SRC[SRC.index('def part(name)'):].split('\n')[0])
rows=[]
def cap(r,z0,color,push=(0,.012,.012),tilt=-14,lat=7,light=None): ball(HC+Vector(push),r,color,HEAD,lat,22,z0,1,light,tilt)
def fringe(k,n=6,z=.075,spread=1.0):
    for i in range(n):
        t=(i-(n-1)/2)/(n/2)*spread; ball(HC+Vector((.115*math.sin(t*1.2),-.118*math.cos(t*1.1),z-.018*abs(t)-k*(i%2)*.01)),(.034,.026,.034),'hair',HEAD,5,8)
# hair styles
cap((.160,.152,.150),-.05,'hair'); ball(HC+Vector((0,.05,-.03)),(.142,.108,.10),'hair',HEAD,7,16); fringe(1); part('hair_short')
cap((.160,.152,.150),-.02,'hair'); fringe(0,5,.082); ball(HC+Vector((0,.05,-.03)),(.142,.108,.105),'hair',HEAD,7,16); ball(HC+Vector((0,.12,.115)),(.066,.062,.060),'hair',HEAD,7,12); part('hair_bun')
cap((.161,.153,.151),-.05,'hair'); fringe(1,5,.080)
rings([((0,.062,.60),.075,.040),((0,.068,.64),.112,.058),((0,.068,.72),.142,.075),((0,.058,.82),.158,.095),((0,.045,.92),.158,.112)],'hair',lambda p,f:mixw({'spine':1},{'head':1},.45+.55*f),18,light=lambda f:.82+.18*f); part('hair_long')
cap((.160,.152,.150),-.02,'hair'); fringe(0,5,.082)
for d in(-1,1):
    for i in range(5): ball(HC+Vector((d*(.150-.004*i),-.015-.012*i,-.055-.052*i)),(.036-.002*i,.036-.002*i,.034),'hair',lambda p,f,i=i:mixw({'head':1},{'spine':1},.12*i),5,8)
    ball(HC+Vector((d*.133,-.068,-.300)),(.020,.020,.020),'accent',lambda p,f:{'spine':.5,'head':.5},4,8)
part('hair_braids')
ball(HC+Vector((0,-.070,-.095)),(.112,.082,.100),'hair',HEAD,8,16,light=lambda f:.85+.15*f); ball(HC+Vector((-.032,-.142,-.048)),(.036,.018,.016),'hair',HEAD,4,8); ball(HC+Vector((.032,-.142,-.048)),(.036,.018,.016),'hair',HEAD,4,8); part('beard')
# hats
def brim(z,r0,r1,h,color,sag=.02): rings([(HC+Vector((0,0,z)),r0,r0),(HC+Vector((0,0,z-sag)),r1,r1),(HC+Vector((0,0,z-sag+h)),r1,r1),(HC+Vector((0,0,z+h*1.6)),r0,r0)],color,HEAD,22,(False,False))
brim(.062,.150,.262,.012,'straw',.028); ball(HC+Vector((0,.004,.055)),(.158,.152,.128),'straw',HEAD,6,20,0,1); rings([(HC+Vector((0,.004,.066)),.163,.157),(HC+Vector((0,.004,.092)),.160,.154)],'accent',HEAD,20); part('hat_straw')
cap((.170,.162,.166),-.02,'accent',(0,.016,.020),-10); rings([(HC+Vector((0,.012,.030)),.168,.160),(HC+Vector((0,.012,.038)),.180,.172),(HC+Vector((0,.012,.070)),.180,.172),(HC+Vector((0,.012,.078)),.168,.160)],'white',HEAD,20); ball(HC+Vector((0,.03,.205)),(.042,.042,.040),'white',HEAD,6,10); part('hat_knit')
rings([(HC+Vector((0,.01,.045)),.166,.160),(HC+Vector((0,-.004,.052)),.182,.206),(HC+Vector((0,.002,.075)),.170,.176),(HC+Vector((0,.02,.140)),.130,.128),(HC+Vector((0,.035,.200)),.060,.090),(HC+Vector((0,.045,.225)),.012,.040)],'felt',HEAD,20)
for i in range(6): ball(HC+Vector((.150+.012*i,.045+.022*i,.10+.030*i)),(.007,.020-.002*i,.026),'white',HEAD,4,6)
part('hat_hunter')
cap((.176,.168,.166),-.02,'leather',(0,.016,.014),-8); rings([(HC+Vector((0,.01,.018)),.176,.168),(HC+Vector((0,.01,.024)),.188,.180),(HC+Vector((0,.01,.05)),.186,.178),(HC+Vector((0,.01,.056)),.174,.166)],'iron',HEAD,20); part('hat_miner')
# apron and scarf
def front(z,x,y,w,o=.006): return [Vector((x*math.sin(t),-(y+o)*math.cos(t),z)) for t in [w*(k/6-.5)*2 for k in range(7)]]
b=len(V); ap=[(.275,.190,.162,.85),(.36,.180,.154,.85),(.45,.176,.156,.80),(.52,.172,.152,.62),(.62,.153,.131,.55),(.69,.136,.115,.42)]
for z,x,y,w in ap:
    for p in front(z,x,y,w,.008): V.append(tuple(p)); W.append(cloth(p))
for i in range(len(ap)-1):
    for k in range(6): F.append((b+i*7+k,b+i*7+k+1,b+i*7+8+k,b+i*7+7+k)); UV.append([tone('white',.9+.02*i)]*4)
part('apron')
rings(rows_of([(.735,.112,.098,-.004),(.745,.132,.118,-.006),(.780,.128,.114,-.006),(.795,.10,.092,-.004)]),'accent',SPINE,18); ball((.05,-.125,.70),(.030,.018,.070),'accent',SPINE,6,8); part('scarf')
# outlaws, and a bandage for the wounded
def hood(r,color,tip,trim=None,lit=lambda f:.66+.34*f):
    """a hood around the head, open in front of the face"""
    X,Y=Vector((1,0,0)),Vector((0,0,1)); c=HC+Vector((0,.012,.004)); rows=[]
    for i in range(10):
        t=math.radians(6+13.4*i); q=math.sin(t); y=math.cos(t); rows.append((c+Vector((0,r*y,tip*max(0,y)**2+.006)),r*q*1.02,r*q*1.03,X,Y))
    y=rows[-1][0]; rows+=[(y+Vector((0,-.010,0)),r*.80,r*.81,X,Y),(y+Vector((0,.004,0)),r*.66,r*.66,X,Y)]
    rings(rows,color,HEAD,22,(True,False),lit)
    if trim: rings([(y+Vector((0,.012,0)),r*.905,r*.915,X,Y),(y+Vector((0,-.008,0)),r*.90,r*.91,X,Y),(y+Vector((0,-.014,0)),r*.80,r*.81,X,Y)],trim,HEAD,22,(False,False))
hood(.182,'felt',.03)
rings(rows_of([(.690,.150,.128,.004),(.735,.176,.152,.006),(.775,.168,.148,.008),(.815,.140,.128,.014)]),'felt',SPINE,18,(False,True),lambda f:.7+.3*f); part('hood')
b=len(V); mk=[(.735,.086,.112),(.790,.124,.128),(.835,.150,.142),(.872,.1535,.1455)]
for z,x,y in mk:
    for p in front(z,x,y,1.05,.006): V.append(tuple(p)); W.append({'head':1})
for i in range(3):
    for k in range(6): F.append((b+i*7+k,b+i*7+k+1,b+i*7+8+k,b+i*7+7+k)); UV.append([tone('accent',.78+.09*i)]*4)
part('mask')
rings([(HC+Vector((0,.004,.046)),.1555,.1475),(HC+Vector((0,.004,.052)),.166,.158),(HC+Vector((0,.006,.088)),.160,.153),(HC+Vector((0,.006,.094)),.148,.142)],'white',HEAD,22); ball(HC+Vector((.145,-.02,.07)),(.022,.03,.026),'white',HEAD,5,8,light=lambda f:.85); part('bandage')
# heroes: cape, robe, armour and headwear; 'felt' takes the colour of the hero
def sheet(rows,color,weight,n=12,light=lambda f,k:1):
    """a cloth seen from both sides; rows: (z, half width angle, x radius, y radius, y shift)"""
    for flip in(0,1):
        b=len(V)
        for z,w,x,y,o in rows:
            for k in range(n+1):
                t=w*(k/n-.5)*2; q=1-.018*flip; fold=.010*math.sin(k*2.1)*min(1,(.80-z)*2.5); p=Vector((x*q*math.sin(t),o+(y+fold)*q*math.cos(t),z)); V.append(tuple(p)); W.append(weight(p,0))
        for i in range(len(rows)-1):
            for k in range(n):
                f=(b+i*(n+1)+k,b+i*(n+1)+k+1,b+(i+1)*(n+1)+k+1,b+(i+1)*(n+1)+k); F.append(f if flip else f[::-1]); l=light(i/(len(rows)-1),k)*(.72 if flip else 1); UV.append([tone(color,l)]*4)
sheet([(.775,1.55,.128,.105,.0),(.72,1.45,.165,.135,.01),(.60,1.30,.190,.170,.025),(.46,1.22,.215,.205,.04),(.32,1.16,.240,.235,.055),(.20,1.10,.262,.262,.068)],'felt',lambda p,f:mixw({'hips':1},{'spine':1},mix(p.z,.30,.62)),12,lambda f,k:1.0-.24*f+.05*(k%2))
rings(rows_of([(.735,.128,.112,.0),(.750,.150,.132,.0),(.790,.142,.126,.002),(.812,.108,.100,.004)]),'felt',SPINE,18,light=lambda f:.88+.12*f); ball((0,-.128,.765),(.022,.012,.022),'straw',SPINE,5,8); part('cape')
rings(rows_of([(.10,.232,.205,0),(.105,.240,.212,0),(.20,.222,.192,0),(.33,.192,.166,0),(.47,.176,.154,0)]),'felt',cloth,20,(False,False),lambda f:.74+.26*f); rings(rows_of([(.098,.238,.210,0),(.104,.246,.218,0),(.135,.240,.211,0),(.140,.232,.204,0)]),'straw',cloth,20,(False,False)); part('robe')
for s,d in(('R',-1),('L',1)):
    a=Vector(world(290+d*100,690,338)); g=lambda p,f,s=s:{'spine':.6,'arm'+s:.4}
    for i,(r,z,c) in enumerate(((.088,.012,'iron'),(.080,-.030,'iron'))): ball(a+Vector((d*(.012+.018*i),0,z)),(r,r*.98,r*.74),c,g,5,14,-.15,1,lambda f:.80+.2*f)
    rings([(a+Vector((d*.012,0,.000)),.092,.090),(a+Vector((d*.012,0,.016)),.092,.090)],'straw',g,14,(False,False))
part('pauldrons')
rings(rows_of([(.50,.172,.152,0),(.505,.180,.160,0),(.60,.176,.154,-.004),(.68,.160,.138,-.004),(.735,.130,.112,0),(.74,.120,.104,0)]),'iron',cloth,20,light=lambda f:.80+.2*f); ball((0,-.166,.625),(.034,.012,.040),'straw',SPINE,5,8); part('breastplate')
cap((.172,.164,.164),-.04,'iron',(0,.014,.014),-6,8,lambda f:.82+.18*f); rings([(HC+Vector((0,.01,.012)),.172,.164),(HC+Vector((0,.01,.018)),.182,.174),(HC+Vector((0,.01,.044)),.180,.172),(HC+Vector((0,.01,.050)),.170,.162)],'straw',HEAD,20)
for i in range(7): t=i/6; ball(HC+Vector((0,-.07+.24*t,.185+.055*math.sin(t*3.0)-.05*t)),(.020,.040,.046),'accent',HEAD,5,8)
part('helm')
rings([(HC+Vector((0,.004,.066)),.1575,.1495),(HC+Vector((0,.004,.070)),.166,.158),(HC+Vector((0,.004,.088)),.165,.157),(HC+Vector((0,.004,.092)),.156,.148)],'straw',HEAD,22); ball(HC+Vector((0,-.160,.082)),(.019,.012,.024),'accent',HEAD,5,8); part('circlet')
brim(.074,.150,.268,.014,'felt',.030); rings([(HC+Vector((0,.006,.070)),.160,.152),(HC+Vector((0,.010,.150)),.122,.116),(HC+Vector((0,.022,.235)),.080,.076),(HC+Vector((.012,.050,.310)),.046,.044),(HC+Vector((.034,.092,.360)),.022,.022),(HC+Vector((.050,.125,.372)),.006,.006)],'felt',HEAD,18,light=lambda f:.86+.14*f); rings([(HC+Vector((0,.006,.080)),.166,.158),(HC+Vector((0,.007,.108)),.153,.146)],'straw',HEAD,18,(False,False)); ball(HC+Vector((.05,-.146,.094)),(.024,.012,.024),'accent',HEAD,5,8); part('hat_wizard')
hood(.186,'felt',.05,'straw',lambda f:.80+.20*f); part('cowl')
c=Vector(world(290+205,704,614)); k=Vector(world(290+150,662,500)).lerp(c,.72)+Vector((.052,0,0)); g=lambda p,f:{'foreL':1}
for r,x,col in((.178,.0,'iron'),(.158,.012,'felt'),(.052,.026,'straw')): rings([(k+Vector((x,0,0)),r,r,Vector((0,1,0)),Vector((0,0,1))),(k+Vector((x+.016,0,0)),r*.98,r*.98,Vector((0,1,0)),Vector((0,0,1)))],col,g,20)
for q in(0,1): rings([(k+Vector((.027,0,0)),*((.150,.014) if q else (.014,.150)),Vector((0,1,0)),Vector((0,0,1))),(k+Vector((.032,0,0)),*((.150,.014) if q else (.014,.150)),Vector((0,1,0)),Vector((0,0,1)))],'straw',g,12)
part('shield')
limb([(Vector((-.02,.150,.46)),.040),(Vector((-.05,.158,.60)),.046),(Vector((-.085,.158,.74)),.050)],'leather',SPINE,10)
for i in range(5): p=Vector((-.090+.026*math.cos(i*1.3),.158+.024*math.sin(i*1.3),.74)); limb([(p,.006),(p+Vector((-.026,0,.10)),.006)],'wood',SPINE,5); ball(p+Vector((-.030,0,.115)),(.012,.016,.030),'accent' if i%2 else 'white',SPINE,4,6)
part('quiver')
# goblins: long ears, a long nose, a fang; ogres: horns, tusks, a brow and a fur over the shoulders
for d in(-1,1):
    rings([(HC+Vector((d*.135,.010,.020)),.030,.046,Vector((0,1,0)),Vector((0,0,1))),(HC+Vector((d*.200,.020,.050)),.020,.050,Vector((0,1,0)),Vector((0,0,1))),(HC+Vector((d*.275,.040,.090)),.012,.032,Vector((0,1,0)),Vector((0,0,1))),(HC+Vector((d*.350,.062,.128)),.003,.006,Vector((0,1,0)),Vector((0,0,1)))],'skin',HEAD,8,light=lambda f:.96-.12*f)
    rings([(HC+Vector((d*.165,-.018,.032)),.006,.026,Vector((0,1,0)),Vector((0,0,1))),(HC+Vector((d*.270,.022,.084)),.004,.012,Vector((0,1,0)),Vector((0,0,1)))],'cheek',HEAD,6,light=lambda f:.8)
limb([(HC+Vector((0,-.138,-.004)),.030),(HC+Vector((0,-.190,-.022)),.026),(HC+Vector((0,-.232,-.052)),.012)],'skin',HEAD,8,lambda f:.98)
limb([(HC+Vector((.040,-.138,-.070)),.010),(HC+Vector((.042,-.152,-.044)),.003)],'white',HEAD,5)
for d in(-1,1): ball(HC+Vector((d*.056,-.140,.030)),(.027,.014,.027),'straw',HEAD,5,8); ball(HC+Vector((d*.056,-.152,.028)),(.010,.008,.015),'eye',HEAD,4,6)
rings([(HC+Vector((0,.010,.118)),.110,.108),(HC+Vector((0,.012,.150)),.066,.064),(HC+Vector((0,.012,.166)),.012,.012)],'accent',HEAD,14); part('goblin')
for d in(-1,1):
    limb([(HC+Vector((d*.100,-.010,.110)),.034),(HC+Vector((d*.150,-.018,.170)),.026),(HC+Vector((d*.165,-.040,.225)),.006)],'white',HEAD,8,lambda f:.95)
    limb([(HC+Vector((d*.058,-.130,-.085)),.017),(HC+Vector((d*.064,-.158,-.050)),.013),(HC+Vector((d*.058,-.166,-.012)),.003)],'white',HEAD,6)
    limb([(HC+Vector((d*.020,-.146,.060)),.016),(HC+Vector((d*.090,-.126,.072)),.017)],'hair',HEAD,6)
    rings([(HC+Vector((d*.140,.008,.010)),.024,.030,Vector((0,1,0)),Vector((0,0,1))),(HC+Vector((d*.188,.018,.020)),.010,.022,Vector((0,1,0)),Vector((0,0,1)))],'skin',HEAD,8,light=lambda f:.9)
ball(HC+Vector((0,-.156,-.012)),(.040,.030,.030),'skin',HEAD,5,8,light=lambda f:.92)
for i in range(15):
    a=2*math.pi*i/15; p=Vector((.165*math.sin(a),.142*math.cos(a),.752)); limb([(p,.040),(p*1.0+Vector((.055*math.sin(a),.050*math.cos(a),-.055)),.030),(p+Vector((.078*math.sin(a),.070*math.cos(a),-.115)),.004)],'hair',SPINE,6,lambda f,q=.80+.2*(i%2):q)
part('ogre')
STYLES=[k for k in PARTS if k!='body']
# tools keep their shapes from person.py and take flat colours from this palette
first=len(F); tools=SRC[SRC.index('pole=(1828'):SRC.index('def mesh(')]
exec(SRC[SRC.index('def pipe('):SRC.index("if NAME=='hunter':\n    # cloak")]); exec(SRC[SRC.index('def box('):SRC.index('pole=(1828')]); exec(tools)
pipe((0,0,-.10),(0,0,.12),.062,.052,pole,{'tool':1},8); pipe((0,0,.12),(0,0,.52),.050,.020,pole,{'tool':1},8); [pipe((d*.052,0,z),(d*.092,0,z),.012,.003,iron,{'tool':1},5) for d in(-1,1) for z in(-.05,.05)]; part('club')
wedge([(-.034,-.30,.30,.002),(0,-.36,.32,.020),(.034,-.30,.30,.002)],plain); box((0,0,.33),(.03,.19,.032),(1930,470,2000,520)); box((0,0,.42),(.026,.032,.15),pole); part('sword')
box((0,0,.30),(.026,.034,.86),pole); box((0,0,.005),(.042,.075,.075),iron)
for d in(-1,1): wedge([(d*y,-h,h,t) for y,h,t in((.03,.034,.030),(.08,.052,.022),(.14,.105,.012),(.175,.120,.003))],plain)
part('great_axe')
for i in range(first,len(F)):
    x=UV[i][0][0]; UV[i]=[tone('wood' if x>1822 and x<1850 else 'iron' if x<1822 else 'straw')]*len(F[i])
T=lambda p,f:{'tool':1}
limb([(Vector((0,0,-.30)),.018),(Vector((0,0,.20)),.020),(Vector((0,0,.66)),.024)],'wood',T,8)
for i in range(5): a=2.2+i*1.1; limb([(Vector((.030*math.cos(a),.030*math.sin(a),-.29)),.012),(Vector((.075*math.cos(a),.075*math.sin(a),-.37)),.011),(Vector((.060*math.cos(a),.060*math.sin(a),-.45)),.006)],'wood',T,5)
ball(Vector((0,0,-.38)),(.056,.056,.062),'accent',T,7,12); part('staff')
# a war scythe: a long handle with one grip, and a blade that curves away from the top
limb([(Vector((0,-.02,.70)),.020),(Vector((0,.012,.30)),.021),(Vector((0,0,-.10)),.021),(Vector((0,-.012,-.44)),.024)],'wood',T,8); limb([(Vector((0,.01,.16)),.013),(Vector((0,.115,.13)),.015)],'wood',T,6)
rings([(Vector((0,-.012,z)),.034,.034) for z in(-.36,-.45)],'accent',T,10)
rings([(Vector((0,.02+.60*math.sin(1.25*q),-.41-.10*math.sin(3.0*q)+.30*q*q)),.013*(1-.75*q),.078*(1-q)**.55+.003,Vector((1,0,0)),Vector((0,-math.sin(.95*q-.25),math.cos(.95*q-.25)))) for q in [i/9 for i in range(10)]],'iron',T,8,light=lambda f:.92+.08*f); part('scythe')
# a war hammer: a heavy head bound with bands
limb([(Vector((0,0,.72)),.026),(Vector((0,0,.30)),.022),(Vector((0,0,-.02)),.024)],'wood',T,8); rings([(Vector((0,0,z)),.032,.032) for z in(.70,.76)],'accent',T,10)
Y=(Vector((1,0,0)),Vector((0,0,1)))
rings([(Vector((0,y,-.02)),r,r,*Y) for y,r in((-.205,.070),(-.190,.094),(-.110,.094),(-.090,.072),(.090,.072),(.110,.094),(.190,.094),(.205,.070))],'iron',T,8)
for y in(-.150,.150): rings([(Vector((0,y+d,-.02)),.101,.101,*Y) for d in(-.018,.018)],'straw',T,8)
rings([(Vector((0,0,z)),.050,.050) for z in(-.105,.065)],'leather',T,8); part('hammer')
limb([(Vector((0,0,-.055)),.050),(Vector((0,0,.0)),.054),(Vector((0,0,.055)),.050)],'wood',T,9); ball(Vector((0,0,.062)),(.050,.050,.026),'white',T,5,9)
for a,b in(((0,.050,.035),(0,.092,.022)),((0,.092,.022),(0,.092,-.022)),((0,.092,-.022),(0,.050,-.035))): limb([(Vector(a),.011),(Vector(b),.011)],'wood',T,5)
part('mug')
IW=IH=1; TEX=np.full((8,8,3),200,np.uint8); NAME='little'
rest=SRC[SRC.index('def mesh('):].replace("if name=='body'","if name=='body' or name in STYLES")
exec(rest)
