"""Writes and plays every tune in assets/music. The tunes were composed for this game, nothing is borrowed.
usage (repo root): python tools/audio/make_music.py   (needs numpy and soundfile)
A tune is a list of bars: the chord, then the melody as note:beats, a dot means silence."""
import numpy as np, soundfile as sf
R=np.random.default_rng(11); SR=32000; TAU=2*np.pi
STEP=dict(C=0,D=2,E=4,F=5,G=7,A=9,B=11)
def hz(n):
    """C4, F#5, Bb3"""
    k=STEP[n[0]]+(1 if '#' in n else -1 if 'b' in n[1:] else 0); return 440*2**((k+12*(int(n[-1])+1)-69)/12)
CHORDS={'G':'G B D','D':'D F# A','Em':'E G B','C':'C E G','Am':'A C E','Bm':'B D F#','A':'A C# E','F#m':'F# A C#','F':'F A C','Dm':'D F A','Gm':'G Bb D','Bb':'Bb D F','Cmaj7':'C E G B','Fmaj7':'F A C E','Am7':'A C E G','Em7':'E G B D'}
def voices(chord,low,count):
    """the notes of a chord from a note upwards"""
    names=CHORDS[chord].split(); found=[]
    for o in range(1,8):
        for n in names: f=hz(n+str(o)); found.append(f) if f>=low*.999 else None
    return sorted(found)[:count]
def root(chord,low): f=hz(CHORDS[chord].split()[0]+'1'); return f*2**np.ceil(np.log2(low/f)-1e-6)
t_=lambda s:np.arange(int(s*SR))/SR
def band(x,lo,hi): f=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(np.fft.rfft(x)/(1+(lo/np.maximum(f,1))**4)/(1+(f/hi)**4),len(x))
# instruments: each gives a mono sound for a pitch, a length in seconds and a strength
def harp(f,s,a):
    s=min(max(s*1.8,1.2),3.2); t=t_(s); x=np.zeros(len(t))
    for n in range(1,14):
        g=f*n*np.sqrt(1+.00012*n*n)
        if g<SR*.42: x+=np.sin(np.pi*n*.21)/n**1.25*np.sin(TAU*g*t+R.uniform(0,.3))*np.exp(-t*(1+.55*(n-1))/(1.35*(220/f)**.35))
    x+=band(R.standard_normal(len(t)),700,3500)*np.exp(-t/.006)*.10; k=int(.003*SR); x[:k]*=np.linspace(0,1,k); x[-k*20:]*=np.linspace(1,0,k*20); return x*a
def flute(f,s,a):
    s=s*.96+.10; t=t_(s); v=.0045*np.sin(TAU*4.9*t)*np.clip((t-.22)/.35,0,1); p=TAU*np.cumsum(f*(1+v-.012*np.exp(-t/.03)))/SR
    e=np.clip(t/.07,0,1)**1.3*np.clip((s-t)/.13,0,1)*(1-.12*t/s); air=band(R.standard_normal(len(t)),f*1.5,6000)
    return (np.sin(p)+.20*np.sin(2*p+.4)+.07*np.sin(3*p)+.035*air/np.abs(air).max()*3)*e*a
def strings(f,s,a):
    s=s+.7; t=t_(s); x=np.zeros(len(t))
    for d in(-.0032,-.0012,.0009,.0030):
        p=TAU*f*(1+d)*t+R.uniform(0,TAU)+.8*np.sin(TAU*(.21+.1*d)*t+R.uniform(0,6))*.3
        for n in range(1,9):
            if f*n<5200: x+=np.sin(n*p)/n*np.exp(-n*f/1500)
    return x*np.clip(t/.55,0,1)**1.5*np.clip((s-t)/.75,0,1)**1.3*a*.42
def celesta(f,s,a):
    t=t_(2.4); return (np.sin(TAU*f*t)*np.exp(-t/.75)+.30*np.sin(TAU*f*4.0*t)*np.exp(-t/.16)+.16*np.sin(TAU*f*2*t)*np.exp(-t/.4)+.05*np.sin(TAU*f*9.1*t)*np.exp(-t/.03))*np.clip(t/.002,0,1)*np.clip((2.4-t)/.3,0,1)*a
def bass(f,s,a):
    s=max(s,.9); t=t_(s); return sum(np.sin(TAU*f*n*t)/n**1.7*np.exp(-t*(1+.4*n)/1.1) for n in range(1,7))*np.clip(t/.008,0,1)*np.clip((s-t)/.15,0,1)*a
def low_strings(f,s,a):
    t=t_(s*.9); x=sum(np.sin(TAU*f*(1+d)*n*t+n)/n*np.exp(-n*f/900) for d in(-.002,.002) for n in range(1,12)); return x*np.clip(t/.02,0,1)*np.exp(-t/.30)*np.clip((s*.9-t)/.04,0,1)*a*.7
def horn(f,s,a):
    s=s*.95; t=t_(s); p=TAU*np.cumsum(f*(1+.003*np.sin(TAU*4.6*t)*np.clip(t-.3,0,1)))/SR; b=np.clip(t/.12,0,1)
    return sum(np.sin(n*p)/n**1.15*np.exp(-n*(1.0-.55*b)*f/1300) for n in range(1,10))*np.clip(t/.09,0,1)*np.clip((s-t)/.2,0,1)*a*.6
def drum(f,a,s=.5): t=t_(s); return (np.sin(TAU*f*t+2.2*(1-np.exp(-t/.03)))*np.exp(-t/.13)+.4*np.sin(TAU*f*1.6*t)*np.exp(-t/.06)+band(R.standard_normal(len(t)),200,1800)*np.exp(-t/.012)*.35)*a
def shaker(a): t=t_(.12); return band(R.standard_normal(len(t)),3500,9000)*np.exp(-((t-.02)/.022)**2)*a
class Tune:
    def __init__(s,seconds,loop): s.x=np.zeros((int(seconds*SR),2)); s.loop=loop
    def put(s,sound,at,pan=0.0):
        """a loop wraps past its end, so it has no seam"""
        i=int(max(at,0)*SR)+np.arange(len(sound)); keep=np.ones(len(i),bool) if s.loop else i<len(s.x); i=(i%len(s.x))[keep]; g=np.array([np.cos((pan+1)*np.pi/4),np.sin((pan+1)*np.pi/4)]); np.add.at(s.x,i,sound[keep,None]*g)
    def write(s,name,loud=.085,wet=.24,room=.75):
        n=len(s.x); t=t_(3.2); y=np.zeros_like(s.x); size=n if s.loop else n+len(t)
        for c in(0,1):
            ir=band(R.standard_normal(len(t)),180,4200)*np.exp(-t/room)*np.clip(t/.02,0,1); ir/=np.sqrt((ir**2).sum()); source=s.x[:,c]*.75+s.x[:,1-c]*.25
            y[:,c]=s.x[:,c]+wet*np.fft.irfft(np.fft.rfft(source,size)*np.fft.rfft(ir,size),size)[:n]
            f=np.fft.rfftfreq(n,1/SR); y[:,c]=np.fft.irfft(np.fft.rfft(y[:,c])/(1+(38/np.maximum(f,1))**6),n)
        y*=loud/np.sqrt((y**2).mean()); y=np.tanh(y*1.15)/1.15
        if not s.loop: k=int(3.0*SR); y[-k:]*=np.linspace(1,0,k)[:,None]**1.5
        with sf.SoundFile('assets/music/%s.ogg'%name,'w',SR,2,format='OGG',subtype='VORBIS') as out: [out.write(y[i:i+4096].astype(np.float32)) for i in range(0,n,4096)]      # one long block makes the encoder crash
        print(name,round(n/SR,1),'s peak',round(float(np.abs(y).max()),2),'rms',round(float(np.sqrt((y**2).mean())),3))
def bars(text):
    """'G B4:1 D5:1 | D F#5:2' -> [(chord,[(note,beats)])]"""
    return [(b.split()[0],[(n.split(':')[0],float(n.split(':')[1])) for n in b.split()[1:]]) for b in text.split('|')]
def sing(tune,part,start,beat,play,a,pan=0.0,up=1.0,count=4):
    for i,(_,notes) in enumerate(part):
        at=i*count
        for n,d in notes:
            if n!='.': tune.put(play(hz(n)*up,d*beat,a*(1.0 if at%count==0 else .86)*R.uniform(.92,1.05)),start+at*beat+R.uniform(-.008,.010),pan)
            at+=d
        assert abs(at-(i+1)*count)<1e-6,(i,notes)
def chords(tune,part,start,beat,count,low,a,play=strings,many=3):
    """a held chord to each bar; a chord that stays is held on"""
    i=0
    while i<len(part):
        j=i
        while j+1<len(part) and part[j+1][0]==part[i][0]: j+=1
        for k,f in enumerate(voices(part[i][0],low,many)): tune.put(play(f,(j+1-i)*count*beat,a),start+i*count*beat,(-.5,.0,.5,.2)[k%4])
        i=j+1
def plucks(tune,part,start,beat,order,low,a,play=harp,length=.5,pan=-.25,count=4):
    """broken chords; order holds which chord note sounds on each step, -1 rests"""
    for i,(c,_) in enumerate(part):
        v=voices(c,low,6)
        for k,o in enumerate(order):
            if o>=0: tune.put(play(v[o],count*beat/len(order)*2.2,a*(1.1 if k==0 else .8)*R.uniform(.85,1.05)),start+(i*count+k*count/len(order))*beat+R.uniform(-.006,.010),pan)
def lows(tune,part,start,beat,on,low,a,play=bass,count=4):
    for i,(c,_) in enumerate(part):
        for k,at in enumerate(on): tune.put(play(root(c,low)*(1.5 if k%2 and len(on)>1 else 1),beat*1.8,a*(1 if k==0 else .75)),start+(i*count+at)*beat)

# 1. meadow: a slow waltz in G for the day
b=.66; A=bars('G B4:1 D5:1 G5:1 | D F#5:2 D5:1 | Em E5:1.5 D5:.5 B4:1 | C C5:2 E5:1 | G D5:1 B4:1 G4:1 | Am A4:1 B4:1 C5:1 | D A4:3 | D .:3')
A2=bars('G B4:1 D5:1 G5:1 | D F#5:2 A5:1 | Em G5:1.5 F#5:.5 E5:1 | C E5:2 C5:1 | Am C5:1 B4:1 A4:1 | D F#4:1 A4:1 C5:1 | G B4:1 A4:1 G4:1 | G G4:2 .:1')
B=bars('C E5:1 G5:1 E5:1 | G D5:2 B4:1 | Am C5:1 E5:1 C5:1 | Em B4:3 | C E5:1 G5:1 C6:1 | G B5:2 G5:1 | Am A5:1 G5:1 E5:1 | D F#5:2 D5:1'); I=bars('G .:3 | C .:3 | G .:3 | D .:3'); E=bars('C .:3 | D .:3 | G .:3 | G .:3 | G .:3')
T=Tune((len(I)+32+len(E))*3*b+2.5,False); at=0
for part,lead,pad in((I,0,0),(A,1,0),(A2,1,1),(B,2,1),(A2,3,1),(E,0,1)):
    plucks(T,part,at,b,(0,2,3,4,3,2),hz('G3'),.30,count=3); lows(T,part,at,b,(0,),hz('G2')*.95,.34,count=3)
    if lead in(1,3): sing(T,part,at,b,flute,.30,.18,count=3)
    if lead==2: sing(T,part,at,b,strings,.30,.25,count=3); sing(T,part,at,b,harp,.26,.1,count=3)
    if lead==3: sing(T,part,at,b,celesta,.13,-.3,2.0,3)
    if pad: chords(T,part,at,b,3,hz('B3')*.99,.10)
    at+=len(part)*3*b
T.write('meadow')

# 2. market: a light walk in D for busy streets
b=.57; A=bars('D F#5:1 E5:.5 D5:.5 A4:1 D5:1 | G B4:1 D5:1 G5:1.5 F#5:.5 | D F#5:1 E5:.5 D5:.5 A4:2 | A C#5:1 B4:.5 C#5:.5 E5:2 | Bm F#5:1 E5:.5 D5:.5 B4:1 D5:1 | G G5:1 F#5:.5 E5:.5 D5:1 B4:1 | Em G4:1 B4:1 E5:1 D5:1 | A C#5:2 A4:2')
A2=A[:6]+bars('A C#5:1 E5:1 C#5:1 A4:1 | D D5:3 .:1'); B=bars('G B5:1.5 A5:.5 G5:1 D5:1 | A A5:1.5 G5:.5 E5:1 C#5:1 | F#m A5:1 F#5:1 C#5:1 F#5:1 | Bm D5:3 .:1 | G B4:1 D5:1 G5:1 B5:1 | A A5:1 E5:1 C#5:1 E5:1 | D F#5:1.5 E5:.5 D5:2 | A E5:2 C#5:2')
I=bars('D .:4 | G .:4 | D .:4 | A .:4'); E=bars('G .:4 | A .:4 | D .:4 | D .:4'); T=Tune((len(I)+32+len(E))*4*b+2.5,False); at=0
for part,lead,beat_on in((I,0,0),(A,1,0),(A2,1,1),(B,2,1),(A2,3,1),(E,0,0)):
    plucks(T,part,at,b,(0,3,2,4,1,3,2,4),hz('A3'),.24); lows(T,part,at,b,(0,2),hz('D2')*1.2,.34)
    if lead in(1,3): sing(T,part,at,b,harp,.42,.12)
    if lead in(2,3): sing(T,part,at,b,flute,.25,.25)
    if lead: chords(T,part,at,b,4,hz('A3')*.99,.075)
    if beat_on:
        for i in range(len(part)*4):
            if i%4 in(0,2): T.put(drum(88 if i%4==0 else 118,.20),at+i*b,-.1)
            for h in(0,.5): T.put(shaker(.055 if h else .035),at+(i+h)*b,.4)
    at+=len(part)*4*b
T.write('market')

# 3. snow: bells over a quiet land, in E minor
b=.88; A=bars('Em B5:2 G5:1 F#5:1 | Cmaj7 E5:3 G5:1 | G D5:2 B4:1 D5:1 | D F#5:4 | Em G5:2 F#5:1 E5:1 | Cmaj7 G5:2 B5:2 | Am7 A5:2 E5:1 C5:1 | Bm D5:2 F#5:2')
B=bars('Em B5:2 D6:1 B5:1 | Cmaj7 G5:3 E5:1 | G B5:2 A5:1 G5:1 | D A5:3 F#5:1 | C G5:1 E5:1 C5:2 | D F#5:1 D5:1 A4:2 | Em G4:1 B4:1 E5:2 | Em .:4'); I=bars('Em .:4 | Cmaj7 .:4')
T=Tune((len(I)+16+1)*4*b+3,False); at=0
for part,lead in((I,0),(A,1),(B,1),(I[:1],0)):
    plucks(T,part,at,b,(0,-1,2,-1,3,-1,4,2),hz('E3'),.20,pan=-.35); chords(T,part,at,b,4,hz('G3')*.99,.115); lows(T,part,at,b,(0,),hz('E2')*.95,.24)
    if lead: sing(T,part,at,b,celesta,.26,.2); sing(T,part,at,b,flute,.05,-.2,.5)
    at+=len(part)*4*b
T.write('snow',.075,.34,1.0)

# 4. dusk: a lute alone by the fire, in A minor
b=.95; A=bars('Fmaj7 A4:1 C5:1 E5:2 | C G5:2 E5:2 | G D5:3 B4:1 | Am C5:4 | Fmaj7 A4:1 C5:1 F5:2 | C E5:3 D5:.5 C5:.5 | G B4:2 D5:2 | Am A4:4'); B=bars('Dm F5:1.5 E5:.5 D5:2 | Am C5:1 E5:1 A5:2 | F G5:1 F5:1 C5:2 | G D5:4 | Dm D5:1 F5:1 A5:2 | Am G5:1 E5:1 C5:2 | G B4:1 D5:1 B4:2 | Am A4:4')
I=bars('Am .:4 | Fmaj7 .:4'); T=Tune((len(I)+16+1)*4*b+3,False); at=0
for part,lead in((I,0),(A,1),(B,2),(bars('Am .:4'),0)):
    plucks(T,part,at,b,(0,2,3,1,4,3,2,1),hz('A2'),.22,pan=-.2); chords(T,part,at,b,4,hz('E3')*.99,.10,many=3)
    if lead: sing(T,part,at,b,harp,.40,.15)
    if lead==2: sing(T,part,at,b,flute,.10,.3)
    at+=len(part)*4*b
T.write('dusk',.07,.30,.95)

# 5. danger: drums and low strings in D minor, goes round without a seam
b=.44; A=bars('Dm D4:3 F4:1 | C E4:2 C4:2 | Dm D4:4 | Am A3:3 .:1 | Dm D4:3 F4:1 | Gm G4:2 F4:1 E4:1 | A E4:3 .:1 | A .:4 | Bb F4:3 D4:1 | C E4:2 G4:2 | Dm F4:2 D4:2 | Dm A3:4 | Gm Bb3:2 D4:2 | A C#4:2 E4:2 | Dm D4:4 | Dm .:4')
T=Tune(16*4*b,True)
for i,(c,_) in enumerate(A):
    r=root(c,hz('D2')*.98); f=voices(c,r*1.01,3)
    for k,g in enumerate((r,r,f[0],r,f[1],r,f[0],r)): T.put(low_strings(g,b*.5,.40 if k%4==0 else .28),(i*4+k*.5)*b,-.15)
    for at,h,a in((0,62,.55),(1.5,62,.34),(2,84,.42),(3,62,.36),(3.5,84,.30)): T.put(drum(h,a),(i*4+at)*b)
chords(T,A,0,b,4,hz('D3')*.99,.10); sing(T,A,0,b,horn,.26,.2); T.write('danger',.095,.20,.6)
