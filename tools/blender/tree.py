import sys; sys.path.insert(0,sys.argv[1]); from lib import *
reset(); bark=mat('bark','4a3524','6e5138',.95,8,.8); g=mat('g','2c4a26','5f8040',.85,3,.6)
limb(bark,(0,0,-.1),(0,0,7.6),.33,.06)
for i in range(6):
    a=i*1.05; limb(bark,(0,0,.35),(.55*math.cos(a),.55*math.sin(a),-.05),.2,.07)
n=17
for j in range(n):
    t=j/(n-1); z=2.6+5.4*t; rad=2.0*(1-t)**.9+.1; k=int(26-15*t)
    for i in range(k):
        a=2*math.pi*(i+R.random()*.7)/k+j; r=rad*R.uniform(.8,1.08); drop=.38*r+.1
        e=Vector((r*math.cos(a),r*math.sin(a),z-drop)); s=Vector((.05*math.cos(a),.05*math.sin(a),z+.15))
        for q in range(4):
            u=(q+1)/4; p=s.lerp(e,u); w=(.2*(1.15-u)+.05)*(.55+.45*r/2)
            limb(g,p,p+(e-s).normalized()*.38+Vector((0,0,-.12)),w,.02,6)
limb(g,(0,0,7.6),(0,0,8.3),.13,.01,6)
camera((0,0,3.9),5.6,560,980); render(sys.argv[2]+'/tree.png')
