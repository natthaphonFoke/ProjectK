"""Synthesises every sound in assets/sounds, so nothing is borrowed from anywhere.
usage (repo root): python tools/audio/make_sounds.py   (needs numpy and soundfile)"""
import numpy as np, soundfile as sf
R=np.random.default_rng(7); SR=32000
t_=lambda s:np.arange(int(s*SR))/SR
def band(x,lo,hi):
    """keep only the frequencies between lo and hi, with soft edges"""
    f=np.fft.rfftfreq(len(x),1/SR); g=1/(1+(lo/np.maximum(f,1))**6)/(1+(f/hi)**6); return np.fft.irfft(np.fft.rfft(x)*g,len(x))
noise=lambda s:R.standard_normal(int(s*SR))
def add(a,b,at):
    """mix b into a at a time in seconds; past the end it wraps round, so loops have no seam"""
    i=(int(at*SR)+np.arange(len(b)))%len(a); np.add.at(a,i,b)
def write(name,x,peak=.8):
    x=x-x.mean(); x=x/np.abs(x).max()*peak; k=int(.002*SR)
    if not name.startswith('loop_'): x[:k]*=np.linspace(0,1,k); x[-k*8:]*=np.linspace(1,0,k*8)
    sf.write('assets/sounds/%s.ogg'%name,x.astype(np.float32),SR,format='OGG',subtype='VORBIS'); print(name,round(len(x)/SR,2),'s rms',round(float(np.sqrt((x**2).mean())),3))
def modes(s,fs,ds,am): t=t_(s); return sum(a*np.sin(2*np.pi*f*t)*np.exp(-t/d) for f,d,a in zip(fs,ds,am))
def swell(x): n=len(x); return x*np.sin(np.pi*np.arange(n)/n)**2
def loopnoise(s,lo,hi): return band(noise(s),lo,hi)      # filtering by fft is circular, so this loops cleanly
# tools
for i,k in enumerate((1,.9,1.12)):
    c=band(noise(.3),300*k,3200)*np.exp(-t_(.3)/.012); write('axe_%d'%i,c/np.abs(c).max()*.8+modes(.3,(170*k,310*k,520*k),(.05,.035,.02),(.8,.5,.35)),.8)
    c=band(noise(.35),2500,9000)*np.exp(-t_(.35)/.006); write('pick_%d'%i,c/np.abs(c).max()*.5+modes(.35,(1870*k,2960*k,4410*k,240*k),(.05,.035,.02,.03),(.35,.25,.15,.6)),.7)
write('rake',swell(band(noise(.38),900,4200))*(1+.5*np.sin(2*np.pi*31*t_(.38))),.4)
write('bow',modes(.35,(196,392,590),(.07,.05,.03),(.7,.4,.2))+.5*swell(band(noise(.35),1500,6000)),.5)
# building
x=np.zeros(int(1.1*SR))
for at,k in((0,1),(.27,1.06),(.54,.97)): c=band(noise(.25),500,4500)*np.exp(-t_(.25)/.008); add(x,(c/np.abs(c).max()*.7+modes(.25,(235*k,480*k,890*k),(.05,.03,.02),(.8,.4,.25))),at)
write('build',x)
x=band(noise(.5),350,3000)*np.exp(-t_(.5)/.09)
for i in range(14): add(x,band(noise(.05),1200,6000)*np.exp(-t_(.05)/.006)*R.uniform(.3,1),R.uniform(.02,.33))
write('road',x[:int(.5*SR)],.6)
x=band(noise(1.2),60,900)*np.exp(-t_(1.2)/.25)*2.2
for i in range(26): k=R.uniform(.7,1.5); add(x,modes(.15,(210*k,420*k,900*k),(.03,.02,.01),(1,.5,.4))*R.uniform(.3,1),R.uniform(0,.75)**1.3)
write('demolish',x)
bell=lambda f,s:modes(s,[f*r for r in(.5,1,1.19,1.5,2,2.66,3.01)],[s*.35,s*.3,s*.2,s*.18,s*.14,s*.08,s*.06],(.35,1,.45,.25,.4,.18,.12))
x=np.zeros(int(2.6*SR)); [add(x,bell(f,1.8)[:int(1.6*SR)]*a,at) for at,f,a in((0,587.3,.7),(.28,740,.7),(.56,880,.8))]; write('welcome',x,.5)
write('farewell',bell(196,4.0),.6)
# surroundings
def bird(kind):
    if kind==0: x=np.concatenate([np.concatenate([(lambda t:np.sin(2*np.pi*(3600+900*np.sin(t*np.pi/.09))*t)*np.sin(np.pi*t/.09)**2)(t_(.09)),np.zeros(int(.05*SR))]) for _ in range(R.integers(2,6))])
    elif kind==1: t=t_(.55); f=4200-1700*t/.55+160*np.sin(2*np.pi*26*t); x=np.sin(2*np.pi*np.cumsum(f)/SR)*np.sin(np.pi*t/.55)**1.5
    else: x=np.concatenate([(lambda t,f:np.sin(2*np.pi*f*t)*np.sin(np.pi*t/.16)**2)(t_(.16),f) for f in R.choice([2400,2700,3000,3200],R.integers(2,5))])
    return x
x=np.zeros(24*SR)
for i in range(34): b=bird(int(R.integers(0,3))); at=R.uniform(0,24); a=R.uniform(.1,.7)**1.4; add(x,b*a,at); add(x,b*a*.25,at+.13); add(x,b*a*.12,at+.29)
write('loop_birds',x+.004*loopnoise(24,500,3000),.5)
t=t_(16); x=np.zeros(16*SR)
for f,rate,a,ph in((4300,2.0,1,0),(4720,1.75,.6,.3),(3900,2.5,.4,.55)):      # whole numbers of chirps, so it loops
    c=(t*rate+ph)%1; x+=a*np.sin(2*np.pi*f*t)*np.where(c<.36,np.abs(np.sin(np.pi*c/.36))**.5*(.5-.5*np.cos(2*np.pi*c/.12)),0)
write('loop_crickets',x+.03*loopnoise(16,300,1500),.35)
t=t_(20); write('loop_wind',loopnoise(20,90,520)*(1+.45*np.sin(2*np.pi*t/20*2)+.3*np.sin(2*np.pi*t/20*5+1)),.5)
x=.05*loopnoise(10,120,900)/.3
for i in range(150): s=R.uniform(.004,.02); add(x,band(noise(.06),900,7000)*np.exp(-t_(.06)/s*2.5)*R.uniform(.25,1)**2*1.2,R.uniform(0,10))
write('loop_fire',x,.6)
# a slow dance for the lute, written for this game: plucked strings (Karplus-Strong)
def pluck(f,s,soft=.5):
    n=int(SR/f); b=band(R.uniform(-1,1,n*8),40,3800)[:n]; b-=b.mean(); m=int(s*SR); y=np.zeros(m+n); y[:n]=b
    for i in range(n,m+n,n): a=y[i-n:i]; y[i:i+n]=((a*(1-soft)+np.roll(a,1)*soft)*.996)[:len(y)-i]
    return y[:m]*np.exp(-t_(s)*1.1)[:m]
N={k:146.83*2**(i/12) for k,i in dict(D=0,E=2,F=3,G=5,A=7,B=9,C=10,d=12,e=14,f=15,g=17,a=19,b=21,c=22,dd=24).items()}
tune='a - g f | e - d - | f g a c | a - - - | b - a g | f - e - | d e f e | d - - - | dd - c b | a - g - | f g a g | e - - - | f - e d | g f e d | e - C e | d - - -'.replace('|','').split()
bass=[('D','A'),('C','G'),('F','A'),('D','A'),('G','d'),('F','A'),('C','G'),('D','A'),('D','A'),('F','A'),('F','A'),('C','E'),('D','A'),('G','B'),('A','E'),('D','A')]
beat=.34; x=np.zeros(int(len(tune)*beat*SR)); [add(x,pluck(N[k],1.7)*.9,i*beat+R.uniform(0,.012)) for i,k in enumerate(tune) if k!='-']
for i,(a,b) in enumerate(bass): add(x,pluck(N[a]/1,1.9,.45)*.55,i*4*beat); add(x,pluck(N[b],1.5,.45)*.38,(i*4+2)*beat)
write('loop_lute',x,.7)
# danger: a wolf's howl, a hit with a weapon, a bite and the alarm horn
def howl(f,s,peak):
    t=t_(s); g=f*(.72+.28*np.minimum(1,t/(s*.22)))*np.where(t>s*.62,1-.22*((t-s*.62)/(s*.38)),1)*(1+.010*np.sin(2*np.pi*5.2*t)*np.minimum(1,t)); p=2*np.pi*np.cumsum(g)/SR
    return (np.sin(p)+.38*np.sin(2*p)+.16*np.sin(3*p)+.05*band(noise(s),300,1400))*np.minimum(1,t/.18)*np.minimum(1,(s-t)/.55)*peak
x=np.zeros(int(4.6*SR)); [add(x,howl(f,s,a),at) for at,f,s,a in((0,430,2.6,1),(1.1,365,2.4,.55),(1.9,505,2.3,.35))]; e=np.exp(-t_(1.2)/.35)*noise(1.2)*.04; write('howl',np.convolve(x,e)[:len(x)]*.5+x,.6)
for i,k in enumerate((1,1.13,.9)):
    c=band(noise(.4),1200,7000)*np.exp(-t_(.4)/.007); write('hit_%d'%i,c/np.abs(c).max()*.6+modes(.4,(145*k,262*k,1240*k,2310*k),(.07,.045,.05,.03),(.9,.4,.18,.10)),.75)
x=band(noise(.45),120,900)*np.exp(-((t_(.45)-.14)/.09)**2)*(1+.8*np.sin(2*np.pi*38*t_(.45))); c=band(noise(.45),1800,5200)*np.exp(-np.abs(t_(.45)-.2)/.008); write('bite',x/np.abs(x).max()+c/np.abs(c).max()*.35,.55)
def horn(f,s): t=t_(s); return sum(np.sin(2*np.pi*f*n*t+.4*np.sin(2*np.pi*4.6*t))/n**1.25 for n in range(1,9))*np.minimum(1,t/.07)*np.minimum(1,(s-t)/.22)
x=np.zeros(int(2.0*SR)); add(x,horn(220,.55),0); add(x,horn(293.7,1.15),.6); write('horn',x,.5)
# heroes: a sweeping blade, a spell, a healing chime, a short call and the fanfare of a new hero
t=t_(.5); x=band(noise(.5),700,6500)*np.exp(-((t-.13)/.07)**2); x*=1+.4*np.sin(2*np.pi*(9+30*t)*t); write('slash',x/np.abs(x).max()+.25*modes(.5,(1870,2930,4210),(.16,.10,.06),(.5,.3,.2)),.55)
t=t_(1.1); f=240+620*np.minimum(1,t/.25)**2; x=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-((t-.18)/.13)**2)*.7; b=band(noise(1.1),70,1500)*np.where(t>.26,np.exp(-(t-.26)/.22),0); write('magic',x+b/np.abs(b).max()*.9,.6)
x=np.zeros(int(1.8*SR)); [add(x,bell(f,1.2)[:int(1.1*SR)]*a,at) for at,f,a in((0,659.3,.5),(.11,830.6,.5),(.22,987.8,.55),(.36,1318.5,.6))]; write('heal',x,.4)
x=np.zeros(int(.8*SR)); add(x,horn(246.9,.62),0); write('horn_short',x,.4)
# trade: a small hand bell and coins that drop on a table
x=np.zeros(int(1.6*SR)); [add(x,bell(f,1.2)[:int(1.1*SR)]*a,at) for at,f,a in((0,1174.7,.6),(.16,1174.7,.45),(.34,1568,.6))]; write('bell',x,.35)
x=np.zeros(int(.8*SR)); [add(x,modes(.4,(3150*k,4720*k,6890*k),(.10,.07,.04),(.7,.5,.3))*a,at) for at,k,a in((0,1,.9),(.07,1.09,.7),(.13,.94,.6),(.21,1.15,.45))]; write('coins',x,.3)
# crafts: the clack of a loom and mugs that meet
x=np.zeros(int(.6*SR)); [add(x,(modes(.3,(310*k,690*k,1450*k),(.035,.025,.012),(.8,.5,.3))+band(noise(.3),900,3800)*np.exp(-t_(.3)/.012)*.5)*a,at) for at,k,a in((0,1,.8),(.17,.82,1))]; write('loom',x,.4)
x=np.zeros(int(.7*SR)); [add(x,modes(.5,(520*k,1130*k,2040*k),(.06,.045,.03),(.9,.5,.25))*a,at) for at,k,a in((0,1,1),(.055,1.13,.45))]; write('mug',x,.35)
x=np.zeros(int(3.2*SR)); [add(x,horn(f,s)*a,at) for at,f,s,a in((0,293.7,.24,.8),(.24,293.7,.24,.8),(.48,392,.36,.9),(.86,493.9,.36,.95),(1.24,587.3,1.5,1),(1.24,392,1.5,.55),(1.24,493.9,1.5,.5))]; [add(x,bell(f,1.8)[:int(1.6*SR)]*.35,at) for at,f in((1.24,1174.7),(1.5,1568),(1.76,1975.5))]; write('glory',x,.55)
# festival: a quick round dance for lute, whistle and hand drum, written for this game; the beat is .4 s
whistle=lambda f,s:(lambda t:(np.sin(2*np.pi*f*t+.25*np.sin(2*np.pi*5.5*t))+.22*np.sin(4*np.pi*f*t)+.10*band(noise(s),1500,5000))*np.minimum(1,t/.03)*np.minimum(1,(s-t)/.06))(t_(s))
drum=lambda k:modes(.3,(92*k,151*k,238*k),(.09,.05,.03),(1,.5,.25))+band(noise(.3),300,2500)*np.exp(-t_(.3)/.012)*.35
M={k:293.66*2**(i/12) for k,i in dict(D=0,E=2,G=5,A=7,B=9,C=10,d=12,e=14,g=17,a=19).items()}; M['F']=293.66*2**(4/12); M['f']=293.66*2**(16/12)
dance='D F A F G B d B | A F D F E - - - | D F A F G B d e | f d A F E F D - | f - d f e - A - | B d B G A - F - | G B d B A F D F | E G F E D - - -'.replace('|','').split()
# four turns of the tune, so the band builds up: lute and drum, then the whistle, then the fiddle leads, then everybody together
half=.2; TURNS=4; x=np.zeros(int(len(dance)*TURNS*half*SR)); wrap=lambda s,at,a: add(x,s*a,at)
def fiddle(f,s):
    t=t_(s); p=2*np.pi*np.cumsum(f*(1+.006*np.sin(2*np.pi*5.8*t)*np.clip((t-.10)/.15,0,1)))/SR
    return sum(np.sin(n*p+.3*n)/n**1.05*np.exp(-n*f/3800)*(1.5 if n in(2,3,5) else 1) for n in range(1,12) if f*n<SR*.45)*np.minimum(1,t/.035)*np.minimum(1,(s-t)/.05)*.5+band(noise(s),2500,7000)*np.exp(-t/.03)*.05
def jingle(s=.16): t=t_(s); return band(noise(s),5200,12000)*np.exp(-t/.030)+.5*sum(np.sin(2*np.pi*f*t) for f in(6100,7350,8900))*np.exp(-t/.05)*.25
def clap(): t=t_(.10); return band(noise(.10),900,3800)*(np.exp(-t/.012)+.7*np.exp(-np.abs(t-.014)/.006))
scale=['D','E','F','G','A','B','C','d','e','f','g','a']
under=lambda k:M[scale[max(scale.index(k)-2,0)]]        # the second voice walks a third below the tune
long_=lambda i:half*(1.9 if i+1<len(dance) and dance[i+1]=='-' else .95)
bass=[('D','A'),('G','B'),('D','A'),('E','A'),('D','A'),('G','B'),('D','F'),('E','A'),('D','A'),('A','E'),('G','B'),('D','A'),('G','B'),('D','A'),('A','E'),('D','A')]
for turn in range(TURNS):
    for i,k in enumerate(dance):
        at=(turn*len(dance)+i)*half
        if k!='-':
            wrap(pluck(M[k],.9,.4),at,.75 if turn<2 else .40)
            if turn in(1,3): wrap(whistle(M[k]*2,long_(i)),at,.17)
            if turn>=2: wrap(fiddle(M[k] if turn==2 else under(k),long_(i)),at,.34 if turn==2 else .22)
            if turn==2 and i%2==0: wrap(whistle(under(k)*2,long_(i)),at,.08)
        if i%8 in(0,3,4,6): wrap(drum(1 if i%8 in(0,4) else 1.5),at,.8 if i%8 in(0,4) else .42)
        if turn and i%2: wrap(jingle(),at,.10 if i%4==1 else .16)
        if turn==3 and i%4==2: [wrap(clap(),at+d,.16) for d in(0,.012,.021)]
    for b in range(len(dance)//4):
        p,q=bass[b%len(bass)]; at=(turn*len(dance)+b*4)*half; wrap(pluck(M[p]/2,1.1,.45),at,.6); wrap(pluck(M[q]/2,.9,.45),at+2*half,.4)
write('loop_dance',x,.6)
# a bucket dipped into water: a soft splash, then bubbles whose pitch rises as they reach the surface
def bubble(f,s): t=t_(s); return np.sin(2*np.pi*np.cumsum(f*(1+1.1*t/s))/SR)*np.exp(-t/(s*.32))*np.minimum(1,t/.004)
x=np.zeros(int(1.1*SR)); c=band(noise(.5),350,3600)*np.exp(-((t_(.5)-.07)/.06)**2); add(x,c/np.abs(c).max()*.55,0)
for i in range(11): k=R.uniform(0,1); add(x,bubble(R.uniform(330,900),R.uniform(.07,.16))*R.uniform(.25,.8)*(1-.6*k),.08+.55*k)
write('water',x,.4)
