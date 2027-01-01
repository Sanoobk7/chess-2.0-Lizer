"""Adds every Vietnamese letter to the two pixel fonts by drawing the marks on
the same pixel grid as the base letters. Run from the project root."""
import unicodedata, sys
from fontTools.ttLib import TTFont
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.recordingPen import DecomposingRecordingPen
MARKS={ # rows top to bottom; body font (2 px strokes), title font (3 px strokes)
 'body':{'\u0301':["..##","##.."],'\u0300':["##..","..##"],'\u0309':["##.","..#",".#."],'\u0303':[".##.#","#.##."],
         '\u0302':[".##.","#..#"],'\u0306':["#..#",".##."],'\u0323':["##","##"],'horn':["##",".#","#."]},
 'title':{'\u0301':["...###","..###.","###..."],'\u0300':["###...",".###..","...###"],'\u0309':["####.","...##",".##.."],'\u0303':[".###..##","##..###."],
         '\u0302':["..###..","##...##"],'\u0306':["##...##",".#####."],'\u0323':["###","###"],'horn':[".###","..##",".##."]}}
def raster(font,ch,u):          # letter -> set of (x,y) pixels, y up from the baseline
    gs=font.getGlyphSet(); pen=DecomposingRecordingPen(gs); gs[font.getBestCmap()[ord(ch)]].draw(pen)
    polys=[];cur=[]
    for op,a in pen.value:
        if op=='moveTo': cur=[a[0]]
        elif op=='lineTo': cur.append(a[0])
        elif op in('closePath','endPath'): polys.append(cur)
        else: raise ValueError(op)
    px=set()
    for y in range(-8,24):
        for x in range(-2,40):
            X,Y=(x+.5)*u,(y+.5)*u; w=0
            for p in polys:
                for i in range(len(p)):
                    (x0,y0),(x1,y1)=p[i-1],p[i]
                    if (y0<=Y)!=(y1<=Y) and X<x0+(Y-y0)*(x1-x0)/(y1-y0): w+=1 if y1>y0 else -1
            if w: px.add((x,y))
    return px
def stamp(px,rows,left,top):
    for r,row in enumerate(rows):
        for c,q in enumerate(row):
            if q=='#': px.add((left+c,top-r))
def build(path,kind,u):
    f=TTFont(path); M=MARKS[kind]; letters=sorted({unicodedata.normalize('NFC',b+m+t) for b in 'aeiouyAEIOUY' for m in('','\u0302','\u0306','\u031b') for t in('','\u0301','\u0300','\u0309','\u0303','\u0323')}|set('đĐ'))
    letters=[c for c in letters if len(c)==1 and ord(c)>127 and c not in 'ĕĬĭĔŏŎŭŬîÎûÛŷŶ']
    done=0
    for c in letters:
        d=unicodedata.normalize('NFD',c) if c not in 'đĐ' else {'đ':'d','Đ':'D'}[c]; base,marks=d[0],d[1:]
        px=raster(f,base,u); upper=base.isupper(); body={p for p in px}
        if base=='i' and any(m!='\u0323' for m in marks):      # drop the dot under another mark
            px={p for p in raster(f,'\u0131',u)} if 0x131 in f.getBestCmap() else {p for p in px if p[1]<=max(q[1] for q in raster(f,'n',u))}
        top=max(y for _,y in px); xs=[x for x,y in px if y>=0]; L,R=min(xs),max(xs)
        if c in 'đĐ':
            stem=[x for x,y in px if y==top]; w=len(M['\u0302'][0])
            if c=='đ': [px.add((x,top-1-(kind=='title')+k-0)) for x in range(min(stem)-2-(kind=='title'),max(stem)+2) for k in range(0,1+(kind=='title'))]
            else: [px.add((x,top//2+k)) for x in range(L-2,L+(3 if kind=='body' else 5)) for k in range(0,1+(kind=='title'))]
        cursor=top+2; adv=f['hmtx'][f.getBestCmap()[ord(base)]][0]
        if '\u031b' in marks:
            rows=M['horn']; stamp(px,rows,R+(1 if kind=='body' else 0),top+(1 if not upper else 0)); adv+=u*(2 if kind=='body' else 4)
        for m in [m for m in marks if m in('\u0302','\u0306')]+[m for m in marks if m in('\u0301','\u0300','\u0309','\u0303')]:
            rows=M[m]; w=len(rows[0]); n=len(rows); left=L+round((R-L+1-w)/2+.01); stamp(px,rows,left,cursor+n-1); cursor+=n+1
        if '\u0323' in marks:
            rows=M['\u0323']; w=len(rows[0]); low=min(y for _,y in px); left=L+(R-L+1-w)//2; stamp(px,rows,left if low>=0 else R+1,-2 if low>=0 else -2)
        pen=TTGlyphPen(None)
        for y in sorted({y for _,y in px}):                   # one rectangle per horizontal run
            row=sorted(x for x,Y in px if Y==y); s=row[0]; prev=s
            for x in row[1:]+[None]:
                if x is None or x!=prev+1:
                    x0,x1,y0,y1=s*u,(prev+1)*u,y*u,(y+1)*u; pen.moveTo((x0,y0)); pen.lineTo((x0,y1)); pen.lineTo((x1,y1)); pen.lineTo((x1,y0)); pen.closePath(); s=x
                prev=x
        name='viet%04X'%ord(c); g=pen.glyph(); 
        if name not in f.getGlyphOrder(): f.setGlyphOrder(f.getGlyphOrder()+[name])
        f['glyf'].glyphs[name]=g; g.recalcBounds(f['glyf']); f['hmtx'].metrics[name]=(adv,g.xMin)
        for t in f['cmap'].tables:
            if t.isUnicode(): t.cmap[ord(c)]=name
        done+=1
    for t in('GSUB','GPOS','GDEF'):
        if t in f: del f[t]
    f['maxp'].numGlyphs=len(f.getGlyphOrder()); f['post'].formatType=3.0; f.save(path); print(path,done,'letters')
build('assets/fonts/body.ttf','body',75); build('assets/fonts/title.ttf','title',50)
