"""Synthesises every sound in the game: struck stone, bronze and glass.
Nothing is sampled. Usage: python3 synth.py <assets/audio dir>"""
import numpy as np, sys, subprocess, os, wave
SR=44100; OUT=sys.argv[1]; rng=np.random.default_rng(3)
def t(d): return np.arange(int(SR*d))/SR
def env(x,a=.002,k=8): n=len(x); e=np.exp(-k*np.arange(n)/SR); m=int(a*SR); e[:m]*=np.linspace(0,1,m); return x*e
def lp(x,f):                                  # one-pole low-pass, applied twice
    a=1-np.exp(-2*np.pi*f/SR); 
    for _ in range(2):
        y=np.empty_like(x); s=0.
        for i,v in enumerate(x): s+=a*(v-s); y[i]=s
        x=y
    return x
def noise(d): return rng.uniform(-1,1,int(SR*d))
def modal(d,f,parts,k):                       # struck resonant body
    T=t(d); o=np.zeros(len(T))
    for r,a,kk in parts: o+=a*np.sin(2*np.pi*f*r*T+rng.uniform(0,.4))*np.exp(-k*kk*T)
    o[:44]*=np.linspace(0,1,44); return o
STONE=[(1,1,1),(2.32,.5,1.6),(3.85,.28,2.4),(5.1,.14,3.2)]
BRONZE=[(1,1,1),(2.0,.45,1.3),(2.76,.5,1.5),(5.4,.28,2.3),(8.9,.14,3.5)]
GLASS=[(1,1,1),(2.71,.42,1.5),(5.15,.2,2.4)]
def mix(*xs):
    n=max(o+len(x) for o,x in xs); y=np.zeros(n)
    for o,x in xs: y[o:o+len(x)]+=x
    return y
def at(s): return int(s*SR)
def room(x,wet=.18,d=.5):                     # short diffuse stone-hall tail
    y=np.concatenate([x,np.zeros(int(SR*d))]); o=y.copy()
    for ms,g in((23,.6),(37,.5),(53,.42),(71,.34),(97,.27),(131,.2),(173,.14),(227,.1)): k=int(SR*ms/1000); o[k:]+=wet*g*y[:-k]*2
    return o
def save(x,name,peak=.8,sub='sfx',q=4):
    x=x if x.ndim==2 else x[:,None]; x=x-x.mean(0); x=x/np.abs(x).max()*peak
    if sub=='sfx': x[-400:]*=np.linspace(1,0,400)[:,None]
    p=f'{OUT}/{sub}/{name}.wav'; w=wave.open(p,'wb'); w.setnchannels(x.shape[1]); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
    if sub=='music': subprocess.run(['ffmpeg','-y','-loglevel','error','-i',p,'-c:a','libvorbis','-q:a',str(q),p[:-3]+'ogg'],check=True); os.remove(p)
def thud(f,w=1.,d=.28): return modal(d,f,STONE,26)*w+env(lp(noise(d),1800),.001,55)*1.3*w
def slide(d,f0=900): n=noise(d); e=np.sin(np.pi*np.linspace(0,1,len(n))**.7)**1.5; return lp(n,f0)*e*1.6
# selection: fingertip on stone with a hint of glass
save(mix((0,env(lp(noise(.03),4000),.001,160)*.6),(0,modal(.16,1180,GLASS,34)*.5)),'select',.34)
for i,f in enumerate((168,181,155)): save(room(thud(f),.10,.18),f'move_{i+1}',.62)       # lands on contact: no lead-in
save(room(mix((0,thud(140,1.15)),(at(.035),thud(210,.3,.12))),.12,.2),'move_knight',.68)
# travel sounds play while the piece is moving
save(slide(.20),'slide',.20)
save(slide(.26,1600),'leap',.20)
for i,f in enumerate((120,108)):
    sh=sum((np.pad(modal(.16,rng.uniform(1900,4200),GLASS,40)*.16,(at(.02+j*.022),0))[:at(.4)] if False else np.concatenate([np.zeros(at(.02+j*.022)),modal(.16,rng.uniform(1900,4200),GLASS,40)*.16,np.zeros(at(.4)-at(.02+j*.022)-at(.16))]) for j in range(6)))
    save(room(mix((0,env(noise(.05),.0005,90)*.9),(0,thud(f,1.5,.35)),(0,modal(.4,52,[(1,1,1)],14)*1.1),(0,sh)),.14,.3),f'capture_{i+1}',.82)
save(room(mix((0,env(noise(.07),.0005,70)),(0,thud(86,1.8,.45)),(0,modal(.7,41,[(1,1,1)],8)*1.5),(at(.01),modal(.9,330,BRONZE,6)*.5)),.2,.5),'capture_heavy',.9)
save(mix((0,thud(104,.8,.12)),(at(.09),thud(92,.7,.14))),'invalid',.42)
save(room(mix((0,modal(1.2,466,BRONZE,4.5)),(at(.12),modal(1.3,493.9,BRONZE,4.2)*.95),(0,modal(.8,58,[(1,1,1)],5)*.9)),.2,.4),'check',.6)
m=[(0,modal(3.4,73.4,BRONZE,1.3)*1.7),(0,modal(1.4,44,[(1,1,1)],3)*1.5),(0,env(noise(.1),.0005,45)*.8)]
for i,f in enumerate((587.3,440,349.2,293.7,220,146.8)): m.append((at(.28+i*.14),modal(1.9,f,BRONZE,2.6)*.42))
save(room(mix(*m),.26,.9),'checkmate',.9)
save(room(mix((0,modal(1.8,220,BRONZE,2.2)*.6),(at(.22),modal(1.8,261.6,BRONZE,2.2)*.5),(at(.44),modal(2,329.6,BRONZE,2)*.5)),.22,.6),'draw',.6)
save(slide(.34,700),'turn',.20)
save(mix((0,thud(330,.6,.07)),(0,modal(.1,760,GLASS,50)*.35)),'button',.36)
save(room(mix(*[(at(i*.045),modal(.7,f,GLASS,9)*(.35+.1*i)) for i,f in enumerate((659.3,880,1174.7,1568))]),.2,.35),'borrow',.5)
save(room(mix((0,modal(.8,440,GLASS,7)*.5),(at(.05),modal(.7,659.3,GLASS,8)*.35)),.2,.3),'ignite',.26)
save(room(mix(*[(at(i*.07),modal(1.2,f,BRONZE,4)*.5) for i,f in enumerate((293.7,440,587.3,880))]),.22,.5),'promote',.6)
# --- music: sparse plucked strings and a bowed-bronze pad in D dorian/phrygian
def pluck(f,d,b=.5):                          # Karplus-Strong
    n=int(SR/f); buf=lp(rng.uniform(-1,1,n),5200*b+900); N=int(SR*d); o=np.empty(N); p=0
    for i in range(N): o[i]=buf[p]; q=(p+1)%n; buf[p]=(buf[p]*.5+buf[q]*.5)*.9972; p=q
    o[:60]*=np.linspace(0,1,60); o[-2000:]*=np.linspace(1,0,2000); return o
def pad(fs,d):
    T=t(d); e=np.sin(np.pi*np.clip(T/d,0,1))**1.1; L=np.zeros(len(T)); R=np.zeros(len(T))
    for f in fs:
        for h_,a in((1,1),(2,.34),(3,.16),(4,.06)):
            for s,c in((-.6,0),(.6,1)):
                w=np.sin(2*np.pi*(f*h_+s*h_*.5)*T+.9*np.sin(2*np.pi*.11*T+h_)+rng.uniform(0,6))*a
                if c: R+=w
                else: L+=w
    return np.stack([L,R],1)*e[:,None]/len(fs)
N={n:146.83*2**(s/12) for n,s in dict(D=0,Eb=1,E=2,F=3,G=5,A=7,Bb=8,B=9,C=10,d=12,eb=13,e=14,f=15,g=17,a=19,bb=20,c=22,dd=24).items()}
def piece(chords,line,bar,name,pg,lg):
    Lt=int(SR*bar*len(chords)); ext=int(SR*6); y=np.zeros((Lt+ext,2))
    for i,ch in enumerate(chords):
        p=pad([N[n]/2 for n in ch],bar*1.5); o=int(i*bar*SR); y[o:o+len(p)]+=p*pg
        b=modal(3.2,N[ch[0]]/4,[(1,1,1),(2,.3,1.5)],1.5); y[o:o+len(b)]+=b[:,None]*.5
    for beat,n,g in line:
        o=int(beat*bar/8*SR); s=pluck(N[n],3.4,.3+.5*g); pan=.35+.3*((beat*7)%5)/4
        for dly,gg in((0,1),(.375,.30),(.75,.15)):
            k=o+int(dly*bar/2*SR); k%=Lt; y[k:k+len(s)]+=np.stack([s*(1-pan),s*pan],1)*g*gg*lg; pan=1-pan
    y[:ext]+=y[Lt:]; save(y[:Lt],name,.62,'music',3)     # wrap tails for a seamless loop
ch=[('D','A','F'),('Bb','F','D'),('G','D','Bb'),('A','E','C'),('D','A','F'),('F','C','A'),('Eb','Bb','G'),('A','E','C')]
ln=[(0,'d',.8),(3,'a',.5),(4,'f',.6),(7,'e',.4),(8,'d',.7),(11,'f',.5),(14,'bb',.55),(16,'a',.7),(19,'g',.5),(20,'d',.5),(24,'e',.7),(27,'c',.45),(30,'a',.5),(32,'f',.8),(35,'a',.5),(36,'dd',.7),(39,'c',.45),(40,'a',.7),(43,'f',.5),(46,'g',.5),(48,'eb',.75),(51,'g',.5),(52,'bb',.6),(56,'a',.7),(59,'e',.5),(62,'c',.4)]
piece(ch,ln,6.4,'menu',.5,1.1)
ch2=[('D','A','D'),('D','A','F'),('Bb','F','D'),('Bb','F','D'),('G','D','Bb'),('Eb','Bb','G'),('A','E','C'),('A','E','C')]
ln2=[(0,'D',.6),(6,'A',.35),(11,'f',.4),(16,'d',.5),(22,'Bb',.35),(29,'a',.35),(32,'G',.5),(37,'d',.35),(40,'eb',.5),(46,'bb',.3),(50,'a',.45),(57,'e',.35),(61,'c',.3)]
piece(ch2,ln2,8,'match',.55,.8)
