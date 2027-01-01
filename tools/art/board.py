"""Board, frame, background, effects, UI panels, glyphs, logo and app icon."""
import numpy as np, sys, math
from PIL import Image
from palette import *
OUT=sys.argv[1]; rng=np.random.default_rng(20)
T=42
BAYER=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16
def save(a,n): Image.fromarray(a.astype(np.uint8)).save(f'{OUT}/{n}.png')
def rgba(w,h): return np.zeros((h,w,4),np.uint8)
def smooth(w,h,cell,seed):
    r=np.random.default_rng(seed); g=r.random((h//cell+3,w//cell+3)); y,x=np.mgrid[0:h,0:w]/cell
    i,j=y.astype(int),x.astype(int); fy,fx=y-i,x-j; fy=fy*fy*(3-2*fy); fx=fx*fx*(3-2*fx)
    return (g[i,j]*(1-fx)+g[i,j+1]*fx)*(1-fy)+(g[i+1,j]*(1-fx)+g[i+1,j+1]*fx)*fy
# ---- squares -------------------------------------------------------------
def tile(ramp,seed):
    r=np.random.default_rng(seed); n=.6*smooth(T,T,11,seed)+.4*smooth(T,T,5,seed+99)
    idx=np.full((T,T),3); idx[n>.66]=4; idx[n<.30]=2          # large quiet clusters, no noise
    idx[0,:]=4; idx[:,0]=4; idx[1,1:-1]=np.maximum(idx[1,1:-1],3); idx[-1,:]=1; idx[:,-1]=1; idx[0,0]=5; idx[-1,0]=2; idx[0,-1]=2
    if r.random()<.3:                                          # hairline crack from an edge
        x,y=int(r.integers(6,T-6)),T-2; 
        for _ in range(int(r.integers(5,11))):
            idx[y,x]=1; 
            if x+1<T-1: idx[y,x+1]=max(idx[y,x+1],4)
            y-=1; x=int(np.clip(x+r.integers(-1,2),3,T-4))
    if r.random()<.35:
        y,x=int(r.integers(4,T-7)),int(r.integers(4,T-7)); idx[y,x:x+2]=1; idx[y+1,x:x+2]=4
    q=np.array(ramp,float); out=q[idx]; inner=np.zeros((T,T),bool); inner[2:-2,2:-2]=True; soft=inner&((idx==2)|(idx==4)); out[soft]=(out[soft]*.42+q[3]*.58); return out
b=np.zeros((T*8,T*8,3))
for r in range(8):
    for f in range(8): b[r*T:r*T+T,f*T:f*T+T]=tile(LIGHT_STONE if (r+f)%2==0 else DARK_STONE,r*8+f+5)
# Warm light falls from the upper left, cool from the lower right: a two-step ordered-dither tint.
y,x=np.mgrid[0:T*8,0:T*8]; w=(x+y)/(T*16.)
b=b*(1+np.array([.035,.01,-.03])*(1-2*w)[...,None])
FR=12; B=T*8+2*FR
fr=np.zeros((B,B,4)); fr[...,3]=255; br=np.array(BRONZE)
e=np.minimum.reduce([np.arange(B)[None].repeat(B,0),np.arange(B)[:,None].repeat(B,1),B-1-np.arange(B)[None].repeat(B,0),B-1-np.arange(B)[:,None].repeat(B,1)])
yy,xx=np.mgrid[0:B,0:B]; tl=(xx+yy)<B-1
idx=np.full((B,B),1); idx[e==0]=0; idx[(e==1)&tl]=4; idx[(e==1)&~tl]=2; idx[e==2]=2; idx[(e>=3)&(e<=9)]=1; idx[e==10]=np.where(tl,2,4)[e==10]; idx[e==11]=0
fr[...,:3]=br[idx]
for cy in (0,B-FR):                                            # corner bosses
    for cx in (0,B-FR):
        for a in range(FR):
            for c in range(FR):
                d=abs(a-5.5)+abs(c-5.5)
                if d<=5.5: fr[cy+a,cx+c,:3]=br[5 if (a+c<8) else 4 if a+c<12 else 3]
                if 4.5<d<=6.5: fr[cy+a,cx+c,:3]=br[0]
fr[FR:-FR,FR:-FR,:3]=b
save(np.clip(fr,0,255),'board/board')
# ---- background: a dark hall, warm light from below left, cool from above right
W,H=480,960; y,x=np.mgrid[0:H,0:W]; yy=y/H; xx=x/W
warm=np.exp(-(((xx-.12)/.55)**2+((yy-1.02)/.30)**2)); cool=np.exp(-(((xx-.9)/.55)**2+((yy+.02)/.30)**2))
lv=.55*warm+.55*cool; q=np.floor(lv*7+BAYER[y%4,x%4])/7
bg=np.array(INK[0])+q[...,None]*(np.where((warm>cool)[...,None],np.array([118,58,40]),np.array([48,52,120]))-np.array(INK[0]))*.75
for cx,side in ((40,0),(440,1),(128,0),(352,1)):              # colonnade
    hw=17 if cx in(40,440) else 10; s=1.5 if hw==17 else 1.25
    for X in range(cx-hw,cx+hw):
        k=(X-cx)/hw; t=s*(1-.35*abs(k)) 
        bg[:,X]*=t
        if X in(cx-hw,): bg[:,X]=bg[:,X]*1.0+np.array([26,20,34])*(1-yy[:,X,None]*.3)
        if (X-cx+hw)%6==0: bg[:,X]*=.82
st=rng.random((H,W)); mask=(st>.9992)&(yy<.3); bg[mask]=[116,126,180]; mask=(st<.0006)&(yy>.72); bg[mask]=[196,120,66]
save(np.clip(bg,0,255),'board/background')
# ---- markers (white, tinted in engine) -----------------------------------
def ring(size,fn):
    a=rgba(size,size); yy,xx=np.mgrid[0:size,0:size]; m=fn(xx-(size-1)/2,yy-(size-1)/2); a[m]=(255,255,255,255); return a
save(ring(T,lambda x,y:np.hypot(x,y)<4.6),'effects/dot')
save(ring(T,lambda x,y:(np.abs(x)+np.abs(y)<7.2)&(np.abs(x)+np.abs(y)>2.4)),'effects/diamond')
def brackets(n,t,ins):
    a=rgba(T,T)
    for sx in(0,1):
        for sy in(0,1):
            for i in range(n):
                for j in range(t):
                    for X,Y in((ins+i,ins+j),(ins+j,ins+i)): a[(T-1-Y) if sy else Y,(T-1-X) if sx else X]=255
    return a
save(brackets(11,3,1),'effects/capture'); c=brackets(11,3,1)
for s in range(-5,6):                                          # notched capture for borrowed moves
    for k in range(6-abs(s)):
        for Y,X in((k,T//2+s),(T-1-k,T//2+s),(T//2+s,k),(T//2+s,T-1-k)): c[Y,X]=255
save(c,'effects/capture_borrowed')
save(brackets(8,2,0),'effects/select')
a=rgba(T,T); a[:]=(255,255,255,255); save(a,'effects/fill')
# last move: thin inner frame; hatched threat (pattern, not only colour)
a=rgba(T,T); a[1:3,1:-1]=255; a[-3:-1,1:-1]=255; a[1:-1,1:3]=255; a[1:-1,-3:-1]=255; save(a,'effects/frame')
a=rgba(T,T); yy,xx=np.mgrid[0:T,0:T]; a[((xx+yy)%7<2)&(xx>1)&(yy>1)&(xx<T-2)&(yy<T-2)]=255; save(a,'effects/hatch')
# radiance: 4-frame floor light, quantised rings with ordered dither
F=4; a=rgba(T*3*F,T*3)
for f in range(F):
    yy,xx=np.mgrid[0:T*3,0:T*3]; c0=(T*3-1)/2; d=np.maximum(np.abs(xx-c0),np.abs(yy-c0))*.45+np.hypot(xx-c0,yy-c0)*.55
    l=np.clip(1-d/(T*(1.36+.05*math.sin(f*math.pi/2))),0,1); l=np.floor(l*6+BAYER[yy%4,xx%4]*.9)/6
    a[:,f*T*3:(f+1)*T*3,:3]=255; a[:,f*T*3:(f+1)*T*3,3]=np.clip(l*150,0,255)
save(a,'effects/radiance')
# conduit: animated link between lender and borrower, drawn along +x, 42 px long
a=rgba(T*F,9)
for f in range(F):
    for X in range(T):
        p=(X-f*3)%12; h_=1 if p<7 else 0
        if h_:
            a[4,f*T+X]=(255,255,255,255); a[3,f*T+X]=a[5,f*T+X]=(255,255,255,120 if p in(0,6) else 200)
        if p==3: a[2,f*T+X]=a[6,f*T+X]=(255,255,255,255)
save(a,'effects/conduit')
# contact shadow
a=rgba(34,14); yy,xx=np.mgrid[0:14,0:34]; d=((xx-16.5)/16)**2+((yy-6.5)/6)**2; a[d<1]=(10,6,18,90); a[d<.62]=(10,6,18,130); save(a,'effects/shadow')
# impact burst 6 frames 64px
n=6;S=64;a=rgba(S*n,S); yy,xx=np.mgrid[0:S,0:S]-31.5; ang=np.arctan2(yy,xx); rr=np.hypot(xx,yy)
for f in range(n):                                             # flash, then rays flying outward
    inner=[0,7,14,20,25,28][f]; outer=[11,20,26,29,31,31.5][f]; w_=[.5,.26,.16,.10,.07,.05][f]
    k=np.abs(((ang+math.pi/8)%(math.pi/4))-math.pi/8); long_=(np.round((ang+math.pi)/(math.pi/4)).astype(int)%2==0)
    m=(rr>=inner)&(rr<np.where(long_,outer,outer*.78))&((k*rr<w_*13*(1-(rr-inner)/(outer-inner+1e-6)*.8)) if f else True)
    if f in(1,2): m|=(rr<[0,9,15][f])&(rr>[0,6,13][f])
    a[:,f*S:(f+1)*S][m]=(255,255,255,255)
save(a,'effects/burst')
a=rgba(5,5); a[2,:]=255; a[:,2]=255; a[1:4,1:4]=255; save(a,'effects/spark')
a=rgba(3,3); a[:]=255; save(a,'effects/shard')
a=rgba(64,64); yy,xx=np.mgrid[0:64,0:64]; l=np.clip(1-np.hypot(xx-31.5,yy-31.5)/31,0,1); l=np.floor(l*5+BAYER[yy%4,xx%4]*.9)/5; a[...,:3]=255; a[...,3]=l*200; save(a,'effects/halo')
# ---- glyphs --------------------------------------------------------------
G={'pawn':""".....##.....
....####....
....####....
.....##.....
....####....
.....##.....
.....##.....
....####....
...######...
..########..
..########..
............""",'knight':""".....#......
....###.....
..######....
.##.#####...
.########...
.###.####...
.#..#####...
...######...
...#####....
..########..
..########..
............""",'bishop':""".....##.....
....##......
...##..#....
...#..###...
...#.####...
...######...
....####....
.....##.....
....####....
..########..
..########..
............""",'rook':""".##..##..##.
.##..##..##.
.##########.
..########..
...######...
...######...
...######...
...######...
..########..
.##########.
.##########.
............""",'queen':""".....##.....
#....##....#
##..####..##
##..####..##
.##########.
.##########.
..########..
...######...
..########..
.##########.
.##########.
............""",'king':""".....##.....
...######...
.....##.....
.###.##.###.
############
############
.##########.
..########..
..########..
.##########.
.##########.
............""",
'menu':"""............
.##########.
.##########.
............
............
.##########.
.##########.
............
............
.##########.
.##########.
............""",'undo':"""...#........
..##........
.########...
##########..
.########.#.
..##....###.
...#.....##.
.........##.
........###.
..########..
..######....
............""",'eye':"""............
...######...
..########..
.##......##.
##..####..##
##..####..##
##..####..##
.##......##.
..########..
...######...
............
............""",'book':"""............
.####..####.
#####.#####.
#..##.##..#.
#####.#####.
#..##.##..#.
#####.#####.
#..##.##..#.
#####.#####.
.####.####..
.....#......
............""",'close':"""............
.##......##.
.###....###.
..###..###..
...######...
....####....
....####....
...######...
..###..###..
.###....###.
.##......##.
............""",'list':"""............
.##.#######.
.##.#######.
............
.##.#######.
.##.#######.
............
.##.#######.
.##.#######.
............
............
............""",'rest':"""..########..
...#....#...
...#....#...
....####....
.....##.....
.....##.....
....#..#....
...#.##.#...
...######...
..########..
............
............""",'flip':"""....####....
..##....##..
.#........#.
.#......#.#.
........###.
.........#..
..#.........
.###........
.#.#......#.
.#........#.
..##....##..
....####....""",'flag':""".##.........
.#######....
.#########..
.##########.
.#########..
.#######....
.##.........
.##.........
.##.........
.##.........
.##.........
............"""}
for k,g in G.items():
    rows=g.split('\n'); assert len(rows)==12 and all(len(r)==12 for r in rows),(k,[len(r) for r in rows],len(rows)); a=rgba(12,12)
    for y_,r in enumerate(rows):
        for x_,ch in enumerate(r):
            if ch=='#': a[y_,x_]=255
    save(a,f'ui/glyph_{k}')
# faction emblems 20px: sun and crescent (shape coded, not only colour)
def emblem(sol):
    a=rgba(20,20); R=SOL_TRIM if sol else LUNA_TRIM; c=9.5
    for y in range(20):
        for x in range(20):
            X,Y=x-c,y-c; d=math.hypot(X,Y); t=(-X-Y)/14+.5; col=R[int(np.clip(1+t*4,1,5))]
            if sol: on=d<5.2 or ((abs(X)<1.2 or abs(Y)<1.2) and 6.2<d<9.6) or (abs(abs(X)-abs(Y))<1.2 and 6.6<d<9.2)
            else: on=d<8.6 and math.hypot(X-3.6,Y+2.4)>6.6
            if on: a[y,x]=(*col,255)
    return a
save(emblem(1),'ui/emblem_sol'); save(emblem(0),'ui/emblem_luna')
# ---- nine-patch panels (24px, 8px margins) -------------------------------
def panel(fill,edge,hi,lo,cut=3,S=24):
    a=rgba(S,S)
    for y in range(S):
        for x in range(S):
            m=min(x,S-1-x)+min(y,S-1-y)
            if m<cut: continue
            e_=min(x,S-1-x,y,S-1-y); c=fill
            if e_==0 or m==cut: c=edge
            elif e_==1 or m==cut+1: c=hi if x+y<S-1 else lo
            a[y,x]=(*c,255)
    return a
save(panel(INK[2],INK[0],BRONZE[3],BRONZE[2]),'ui/panel')
save(panel(INK[3],INK[0],INK[5],INK[2]),'ui/button'); save(panel(INK[2],INK[0],INK[2],INK[4]),'ui/button_pressed'); save(panel(INK[2],INK[0],INK[3],INK[3]),'ui/button_disabled')
save(panel(BRONZE[3],SOL_LINE,BRONZE[5],BRONZE[2]),'ui/button_gold'); save(panel(BRONZE[2],SOL_LINE,BRONZE[1],BRONZE[4]),'ui/button_gold_pressed')
save(panel(INK[1],INK[0],INK[3],INK[3]),'ui/strip')
save(panel((0x3c,0x26,0x28),SOL_LINE,BRONZE[4],BRONZE[3]),'ui/plate_sol'); save(panel((0x22,0x23,0x44),LUNA_LINE,LUNA_BODY[4],LUNA_BODY[3]),'ui/plate_luna')
save(panel(INK[3],INK[0],INK[1],INK[4],2,16),'ui/track'); save(panel(BRONZE[4],SOL_LINE,BRONZE[5],BRONZE[3],2,16),'ui/knob')
# ---- logo ----------------------------------------------------------------
L={'C':["..#####.",".#######","###...##","###.....","###.....","###.....","###.....","###.....","###...##",".#######","..#####."],
'H':["###..###"]*4+["########"]*3+["###..###"]*4,
'E':["########","########","###.....","###.....","######..","######..","###.....","###.....","###.....","########","########"],
'S':[".######.","########","###...##","###.....","#######.",".#######","......##",".....###","##...###","########",".######."],
'2':[".######.","########","##...###",".....###","....###.","...###..","..###...",".###....","###.....","########","########"],
'0':[".######.","########","###..###","###..###","###..###","###..###","###..###","###..###","###..###","########",".######."],
'.':["..."]*8+["###"]*3}
def word(txt,k,ramps,line):
    w=sum(len(L[c][0])+2 for c in txt)-2; m=np.zeros((11,w),bool); who=np.zeros((11,w),int); x=0
    for i,c in enumerate(txt):
        g=np.array([[q=='#' for q in r] for r in L[c]]); m[:,x:x+g.shape[1]]=g; who[:,x:x+g.shape[1]]=i; x+=g.shape[1]+2
    M=m.repeat(k,0).repeat(k,1); who=who.repeat(k,0).repeat(k,1); h_,w_=M.shape; a=rgba(w_+4,h_+5); P=np.zeros((h_+5,w_+4),bool); P[1:h_+1,1:w_+1]=M
    Q=np.zeros((h_+7,w_+6),bool); Q[1:h_+6,1:w_+5]=P
    for y in range(h_+5):
        for x in range(w_+4):
            if P[y,x]:
                r=ramps[(x-1)*len(ramps)//w_] if len(ramps)>1 else ramps[0]; t=(y-1)/h_; i=5 if t<.12 else 4 if t<.45 else 3 if t<.5 else 2 if t<.58 else 3 if t<.86 else 2
                if not P[max(0,y-1),x]: i=5
                elif not P[y+1,x]: i=1
                a[y,x]=(*r[i],255)
            else:
                nb=Q[y:y+3,x:x+3].any() or (y>0 and Q[y-1:y+2,x:x+3].any()) or (y>1 and Q[y-2:y+1,x+1:x+2].any())
                if nb: a[y,x]=(*line,255)
    return a
c=word('CHESS',4,[SOL_TRIM],SOL_LINE); save(c,'ui/logo_chess')
n=word('2.0',4,[[(0x2c,0x2a,0x58),LUNA_BODY[2],LUNA_BODY[4],LUNA_GEM[2],LUNA_GEM[3],(255,255,255)]],LUNA_LINE); save(n,'ui/logo_two')
