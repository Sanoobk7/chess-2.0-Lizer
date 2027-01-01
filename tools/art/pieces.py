"""Renders the twelve chess pieces to pixel sprites.

Pieces are modelled as signed distance fields (one world unit = one pixel),
lit by a single upper-left key light plus a faint rim from behind, and every
pixel is snapped to a six-step hue-shifted ramp. No anti-aliasing is used; a
cleanup pass removes orphan pixels so shading reads as deliberate clusters.
"""
import numpy as np, sys
from PIL import Image
from palette import *
W,H=40,54; BASE=9           # sprite size; y of the ground line from the bottom
TILT=np.radians(27)
def v(*a): return np.array(a,float)
# --- primitives: p is (n,3); y is up, z towards the viewer ------------------
def sphere(p,c,r): return np.linalg.norm(p-v(*c),axis=1)-r
def ellipsoid(p,c,r):
    q=(p-v(*c))/v(*r); k=np.linalg.norm(q,axis=1); return (k-1)*min(r)
def capsule(p,a,b,r0,r1=None):
    a,b=v(*a),v(*b); r1=r0 if r1 is None else r1; ab=b-a
    t=np.clip(((p-a)@ab)/(ab@ab),0,1); return np.linalg.norm(p-a-t[:,None]*ab,axis=1)-(r0+(r1-r0)*t)
def radial(p,n):            # radius in the xz plane; n>0 gives an n-sided prism
    if not n: return np.hypot(p[:,0],p[:,2])
    a=np.arctan2(p[:,0],p[:,2]); s=2*np.pi/n; a=(a+s/2)%s-s/2
    return np.hypot(p[:,0],p[:,2])*np.cos(a)/np.cos(np.pi/n)
def frustum(p,y0,y1,r0,r1,n=0,rnd=0.0):
    r=radial(p,n); q=np.stack([r,p[:,1]],1); a,b=v(r0-rnd,y0+rnd),v(r1-rnd,y1-rnd)
    t=np.clip((q[:,1]-a[1])/max(1e-6,b[1]-a[1]),0,1); side=(r-(a[0]+(b[0]-a[0])*t))*((b[1]-a[1])/np.hypot(*(b-a)))
    cap=np.maximum(a[1]-q[:,1],q[:,1]-b[1]); ins=np.minimum(np.maximum(side,cap),0)
    return ins+np.hypot(np.maximum(side,0),np.maximum(cap,0))-rnd
def torus(p,y,R,r,n=0): return np.hypot(radial(p,n)-R,p[:,1]-y)-r
def box(p,c,b,rnd=0):
    q=np.abs(p-v(*c))-v(*b)+rnd; return np.linalg.norm(np.maximum(q,0),axis=1)+np.minimum(q.max(1),0)-rnd
def octa(p,c,r,sy=1.0):
    q=np.abs(p-v(*c)); q[:,1]/=sy; return (q.sum(1)-r)*0.55
def poly(p,pts,th,rnd=1.5,zc=0):  # extruded polygon in the xy plane, rounded
    pts=np.array(pts,float); d=np.full(len(p),1e9); s=np.ones(len(p)); q=p[:,:2]
    for i in range(len(pts)):
        a,b=pts[i],pts[i-1]; e=b-a; w=q-a; t=np.clip((w@e)/(e@e),0,1); d=np.minimum(d,((w-t[:,None]*e)**2).sum(1))
        c=np.stack([q[:,1]>=a[1],q[:,1]<b[1],e[0]*w[:,1]>e[1]*w[:,0]],1); s=np.where(c.all(1)|(~c).all(1),-s,s)
    d2=s*np.sqrt(d)+rnd; dz=np.abs(p[:,2]-zc)-th+rnd
    return np.minimum(np.maximum(d2,dz),0)+np.hypot(np.maximum(d2,0),np.maximum(dz,0))-rnd
def rotz(p,c,deg):
    a=np.radians(deg); q=p-v(*c); return np.stack([q[:,0]*np.cos(a)+q[:,1]*np.sin(a),-q[:,0]*np.sin(a)+q[:,1]*np.cos(a),q[:,2]],1)+v(*c)
def smin(a,b,k=2.0): h_=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h_)+a*h_-k*h_*(1-h_)
def crescent(p,c,R,th):     # opens upward
    d=np.hypot(p[:,0]-c[0],p[:,1]-c[1])-R; e=np.hypot(p[:,0]-c[0],p[:,1]-c[1]-R*.62)-R*.86
    return np.maximum(np.maximum(d,-e),np.abs(p[:,2]-c[2])-th)
BODY,TRIM,GEM=0,1,2
class M:  # a model is a list of (material, sdf)
    def __init__(s): s.parts=[]
    def add(s,m,f): s.parts.append((m,f)); return s
    def eval(s,p):
        d=np.stack([f(p) for _,f in s.parts],1); i=d.argmin(1); return d[np.arange(len(p)),i],np.array([m for m,_ in s.parts])[i]
def foot(m,r,n,top):        # shared base: trim ring, body step, trim ring
    k=8 if n else 0
    m.add(TRIM,lambda p:frustum(p,0,2.6,r,r-.4,k,.5)); m.add(BODY,lambda p:frustum(p,2.6,5.4,r-1.4,r-3.2,k,.5)); m.add(TRIM,lambda p:torus(p,6,r-4,.9,k))
def model(kind,sol):
    m=M(); n=0 if sol else 6
    if kind=='pawn':
        foot(m,8.2,n,0)
        m.add(BODY,lambda p:smin(frustum(p,5,13.5,4.6,2.5,n),torus(p,5.5,3.4,1.2,n),2))
        m.add(TRIM,lambda p:frustum(p,13,14.8,4.5,4.1,n,.4))
        if sol: m.add(BODY,lambda p:sphere(p,(0,18.8,0),4.9))
        else: m.add(BODY,lambda p:octa(p,(0,19.6,0),5.9,1.15))
    if kind=='rook':
        foot(m,10.6,n,0)
        m.add(BODY,lambda p:frustum(p,5,20,7.3,5.9,n)); m.add(TRIM,lambda p:frustum(p,19.3,21.2,7.2,8.2,n,.4))
        def crown(p):
            d=frustum(p,21,29 if sol else 30,8.3,8.9 if sol else 9.6,n); d=np.maximum(d,-frustum(p,23.4,33,5.9,6.3,0))
            a=np.arctan2(p[:,0],p[:,2]); k=6; s=2*np.pi/k; off=0 if sol else s/2; t=(a+off+s/2)%s-s/2
            gap=np.maximum(np.abs(t)*np.hypot(p[:,0],p[:,2])-(1.6 if sol else 1.9),24.4-p[:,1]); return np.maximum(d,-gap)
        m.add(BODY,crown); m.add(GEM,lambda p:box(p,(0,12.5,6.6),(1.1,2.3,1.2)))
    if kind=='bishop':
        foot(m,9.6,n,0)
        m.add(BODY,lambda p:smin(frustum(p,5,18,5.2,2.8,n),torus(p,6,3.8,1.2,n),2)); m.add(TRIM,lambda p:frustum(p,17.3,19.2,5.4,4.9,n,.4))
        def mitre(p):
            d=ellipsoid(p,(0,25.2,0),(5.6,7.4,5.6)) if sol else np.maximum(frustum(p,19,24.5,3.6,6.3,n),-1e9)
            if not sol: d=np.minimum(d,frustum(p,24.5,35.5,6.3,.6,n))
            q=rotz(p,(2.6,28,0),-38); cut=box(q,(2.6,31,0),(1.15,6.0,9)); return np.maximum(d,-cut)
        m.add(BODY,mitre)
        m.add(GEM,lambda p:sphere(p,(0,33.6,0),1.7)) if sol else m.add(GEM,lambda p:sphere(p,(-1.2,24.0,5.2),1.25))
    if kind=='queen':
        foot(m,11,n,0)
        m.add(BODY,lambda p:smin(frustum(p,5,23,6.4,3.2,n),torus(p,6,4.8,1.3,n),2)); m.add(TRIM,lambda p:frustum(p,21.6,23.6,5.7,5.3,n,.4))
        m.add(BODY,lambda p:np.maximum(frustum(p,23.4,31,4.4,8.2,n),-frustum(p,28.6,34,5.6,7.6,0)))
        for i in range(8):
            a=2*np.pi*(i+(.5 if sol else 0))/8; x,z=np.sin(a),np.cos(a)
            if sol: m.add(TRIM,lambda p,x=x,z=z:sphere(p,(x*8.1,32.6,z*8.1),1.75))
            else: m.add(TRIM,lambda p,x=x,z=z:capsule(p,(x*7.6,30,z*7.6),(x*9.3,35.6,z*9.3),1.5,.35))
        m.add(BODY,lambda p:ellipsoid(p,(0,31,0),(4.8,3.6,4.8))); m.add(GEM,lambda p:sphere(p,(0,35.8,0),2.3) if sol else octa(p,(0,36.2,0),3.0,1.4))
    if kind=='king':
        foot(m,11.4,n,0)
        m.add(BODY,lambda p:smin(frustum(p,5,24,6.9,4.0,n),torus(p,6,5.2,1.3,n),2)); m.add(TRIM,lambda p:frustum(p,22.6,24.8,6.4,6.0,n,.4))
        m.add(BODY,lambda p:frustum(p,24.6,31.6,5.2,7.6,n)); m.add(TRIM,lambda p:frustum(p,31,33,8.0,7.6,n,.4))
        m.add(BODY,lambda p:ellipsoid(p,(0,32.6,0),(6.2,3.0,6.2)))
        if sol:
            m.add(TRIM,lambda p:box(p,(0,39.6,0),(1.35,5.4,1.2),.3)); m.add(TRIM,lambda p:box(p,(0,40.4,0),(5.2,1.35,1.2),.3)); m.add(GEM,lambda p:sphere(p,(0,40.4,.9),1.9))
        else:
            m.add(TRIM,lambda p:capsule(p,(0,34,0),(0,45.2,0),1.35,.5)); m.add(TRIM,lambda p:crescent(p,(0,41.0,0),6.0,1.4)); m.add(GEM,lambda p:octa(p,(0,40.9,1.2),2.6,1.4))
        m.add(GEM,lambda p:sphere(p,(0,28,6.6),1.3))
    if kind=='knight':
        foot(m,10.2,n,0)
        if sol:
            head=[(-6.2,5),(-5.2,9.5),(-1.6,14),(-2.6,16.6),(-7.4,15.4),(-10,17.0),(-10.2,20.2),(-7.2,24.2),(-4.6,29.2),(-2.2,31.2),(-2.0,34.8),(1.2,31.8),(5.4,28.8),(7.6,23),(8.0,16),(7.4,10),(7.2,5)]
            mane=[(0.2,32.5),(3.4,31.8),(7.6,28.2),(9.8,22),(10,14.5),(8.6,7),(6.6,7),(7,14),(6.4,21),(4.0,27)]
        else:
            head=[(-6.4,5),(-4.2,10),(-1.2,14.2),(-3.0,16),(-8.6,14.0),(-10.8,16.6),(-9.4,20.6),(-5.0,27.5),(-3.4,31),(-2.4,36.4),(1.6,31.4),(6.4,27.4),(8.2,18),(7.2,5)]
            mane=[(1.2,33),(4.4,34.4),(5.2,30.6),(9.0,30.4),(8.2,26.2),(11.4,25),(9.4,20.6),(11.6,18),(9.0,14.4),(10.4,10.6),(7.4,7),(6.4,14),(6.0,22),(3.6,28)]
        m.add(BODY,lambda p:poly(p,head,4.3 if sol else 4.0,2.6 if sol else 1.5)); m.add(TRIM,lambda p:poly(p,mane,2.6,1.0 if sol else .5))
        m.add(GEM,lambda p:sphere(p,(-3.6,23.6,4.2),1.3)); m.add(TRIM,lambda p:frustum(p,5.6,7.6,7.6,7.2,n,.4))
    return m
KEY=v(-.55,.68,.52); KEY/=np.linalg.norm(KEY); RIM=v(.82,.25,-.5); RIM/=np.linalg.norm(RIM)
def render(kind,sol):
    m=model(kind,sol); ys,xs=np.mgrid[0:H,0:W]; n=W*H
    sx=(xs.ravel()-W/2+.5); sy=(H-BASE-ys.ravel()-.5)
    d=v(0,-np.sin(TILT),-np.cos(TILT)); u=v(0,np.cos(TILT),-np.sin(TILT))
    # keep pieces at their modelled height: undo the cosine foreshortening
    p=np.outer(sx,v(1,0,0))+np.outer(sy/np.cos(TILT)*.96,v(0,1,0))*1.0; p=p-d*60; t=np.zeros(n); hit=np.zeros(n,bool)
    p0=p.copy()
    for _ in range(150):
        dist,_m=m.eval(p0+t[:,None]*d); hit=dist<.03; t=np.where(hit|(t>130),t,t+dist*.75)
    P=p0+t[:,None]*d; _,mat=m.eval(P); e=.25
    N=np.stack([m.eval(P+v(*(e*(i==k) for k in range(3))))[0]-m.eval(P-v(*(e*(i==k) for k in range(3))))[0] for i in range(3)],1); N/=np.linalg.norm(N,axis=1)[:,None]+1e-9
    ao=np.ones(n)
    for k,s in ((1.2,.45),(2.6,.28),(4.5,.16)): ao-=s*np.clip(k-m.eval(P+N*k)[0],0,k)/k
    sh=np.ones(n); tt=np.full(n,1.0)          # hard self-shadow towards the key light
    for _ in range(40):
        dd=m.eval(P+N*.5+KEY*tt[:,None])[0]; sh=np.where(dd<.05,0,sh); tt+=np.maximum(dd,.3)
    lam=np.clip(N@KEY,0,1); hlf=KEY-d; hlf/=np.linalg.norm(hlf); spec=np.clip(N@hlf,0,1)**22; rim=np.clip(N@RIM,0,1)**2
    L=.20+.62*lam*(.35+.65*sh)+.10*np.clip(N[:,1],0,1); L=L*np.clip(ao,.35,1)+rim*(.16 if sol else .30); L=np.where(mat==TRIM,L*1.02+spec*.55*sh,L+spec*(.28 if sol else .5)*sh)
    L=np.where(mat==GEM,.45+.45*lam+spec*.5,L)
    cuts=v(.17,.30,.47,.66,.86) if sol else v(.17,.30,.48,.68,.92)
    idx=np.digitize(L,cuts).reshape(H,W); mat=mat.reshape(H,W); hit=hit.reshape(H,W)
    for _ in range(2):                        # cluster cleanup
        new=idx.copy()
        for y in range(1,H-1):
            for x in range(1,W-1):
                if not hit[y,x] or mat[y,x]==GEM: continue
                nb=[idx[y+a,x+b] for a,b in((0,1),(1,0),(0,-1),(-1,0)) if hit[y+a,x+b] and mat[y+a,x+b]==mat[y,x]]
                if len(nb)>=3 and idx[y,x] not in nb: new[y,x]=max(set(nb),key=nb.count)
        idx=new
    ramps=[SOL_BODY,SOL_TRIM,SOL_GEM] if sol else [LUNA_BODY,LUNA_TRIM,LUNA_GEM]; line=SOL_LINE if sol else LUNA_LINE
    out=np.zeros((H,W,4),np.uint8); gem=np.zeros((H,W,4),np.uint8)
    for y in range(H):
        for x in range(W):
            if hit[y,x]:
                out[y,x]=(*ramps[mat[y,x]][idx[y,x]],255)
                if mat[y,x]==GEM: gem[y,x]=(255,255,255,255)
            elif any(0<=y+a<H and 0<=x+b<W and hit[y+a,x+b] for a,b in((0,1),(1,0),(0,-1),(-1,0))): out[y,x]=(*line,255)
    return Image.fromarray(out),Image.fromarray(gem)
if __name__=='__main__':
    dst=sys.argv[1]
    for sol in (True,False):
        for k in ('pawn','knight','bishop','rook','queen','king'):
            im,g=render(k,sol); nm=f"{'sol' if sol else 'luna'}_{k}"; im.save(f'{dst}/{nm}.png')
