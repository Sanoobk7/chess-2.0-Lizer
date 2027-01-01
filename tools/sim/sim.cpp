// Chess 2.0 design laboratory.
// Independent C++ implementation of the rules, used (a) to compare candidate
// rulesets by self-play and (b) to cross-check the GDScript engine by perft.
// Build: g++ -O3 -march=native -std=c++20 -pthread sim.cpp -o sim
#include <cstdio>
#include <array>
#include <cstdlib>
#include <cstring>
#include <cstdint>
#include <cmath>
#include <string>
#include <vector>
#include <map>
#include <thread>
#include <atomic>
#include <mutex>
#include <random>
#include <algorithm>
#include <sstream>
#include <iostream>
using namespace std;
typedef uint64_t u64;
enum { E=0,P=1,N=2,B=3,R=4,Q=5,K=6 };

struct Rules {
    bool rest=false;       // last-moved piece may not move next turn
    bool restPawn=true;    // does rest apply to pawns
    bool restKing=false;   // does rest apply to kings
    int  lend=0;           // 0 none, 1 spent piece lends to neighbours, 2 every piece lends (static accord)
    bool diag=false;       // neighbours include diagonals
    bool pawnBorrow=false; // pawns can borrow
    bool mutate=false;     // capturer becomes the captured type
};
static Rules ruleset(const string&n){
    Rules r;
    if(n=="classic")return r;
    if(n=="accord"){r.lend=2;return r;}
    if(n=="accord8"){r.lend=2;r.diag=true;return r;}
    if(n=="rest"){r.rest=true;return r;}
    if(n=="restnp"){r.rest=true;r.restPawn=false;return r;}
    if(n=="mutate"){r.mutate=true;return r;}
    if(n=="glow"){r.rest=true;r.lend=1;return r;}
    if(n=="glow8"){r.rest=true;r.lend=1;r.diag=true;return r;}
    if(n=="glownp"){r.rest=true;r.lend=1;r.restPawn=false;return r;}
    if(n=="glow8np"){r.rest=true;r.lend=1;r.diag=true;r.restPawn=false;return r;}
    if(n=="glow8pb"){r.rest=true;r.lend=1;r.diag=true;r.pawnBorrow=true;return r;}
    if(n=="lendonly"){r.lend=1;return r;}
    if(n=="lendonly8"){r.lend=1;r.diag=true;return r;}
    fprintf(stderr,"unknown ruleset %s\n",n.c_str()); exit(1);
}
struct Move { int8_t f,t,promo; uint8_t fl; }; // fl: 1 ep, 2 castle, 4 double, 8 borrowed
static inline bool same(Move a,Move b){return a.f==b.f&&a.t==b.t&&a.promo==b.promo;}
struct Pos {
    int8_t b[64]; int8_t stm,ep,king[2],last[2]; uint8_t cr; int16_t half; // cr: 1 WK 2 WQ 4 BK 8 BQ
};
static int STEP[64][8]; // neighbour square per direction or -1
static int KN[64][9];
static const int DF[8]={0,1,0,-1,1,1,-1,-1}, DR[8]={1,0,-1,0,1,-1,-1,1};
static u64 ZP[13][64],ZS,ZE[65],ZC[16],ZL[2][65];
static void init(){
    mt19937_64 g(7);
    for(auto&a:ZP)for(auto&x:a)x=g(); ZS=g(); for(auto&x:ZE)x=g(); for(auto&x:ZC)x=g(); for(auto&a:ZL)for(auto&x:a)x=g();
    static const int kf[8]={1,2,2,1,-1,-2,-2,-1},kr[8]={2,1,-1,-2,-2,-1,1,2};
    for(int s=0;s<64;s++){int f=s&7,r=s>>3;
        for(int d=0;d<8;d++){int a=f+DF[d],c=r+DR[d];STEP[s][d]=(a<0||a>7||c<0||c>7)?-1:c*8+a;}
        int n=0;for(int d=0;d<8;d++){int a=f+kf[d],c=r+kr[d];if(a>=0&&a<8&&c>=0&&c<8)KN[s][n++]=c*8+a;}KN[s][n]=-1;}
}
static inline int tp(int8_t p){return p<0?-p:p;}
static inline int sd(int8_t p){return p>0?0:1;}
static u64 key(const Pos&p,const Rules&r){
    u64 h=p.stm?ZS:0; for(int s=0;s<64;s++)if(p.b[s])h^=ZP[p.b[s]+6][s];
    h^=ZE[p.ep+1]^ZC[p.cr]; if(r.rest||r.lend==1)h^=ZL[0][p.last[0]+1]^ZL[1][p.last[1]+1]; return h;
}
static bool lends(int t){return t>=N&&t<=Q;}
static bool borrows(int t,const Rules&r){return (t>=N&&t<=Q)||(r.pawnBorrow&&t==P);}
// bitmask of types whose movement the piece on s may use (bit t)
static inline int powers(const Pos&p,const Rules&r,int s){
    int t=tp(p.b[s]),m=1<<t; if(!r.lend||!borrows(t,r))return m;
    int c=sd(p.b[s]),n=r.diag?8:4;
    if(r.lend==1){int l=p.last[c]; if(l<0||!lends(tp(p.b[l])))return m;
        for(int d=0;d<n;d++)if(STEP[s][d]==l)return m|(1<<tp(p.b[l])); return m;}
    for(int d=0;d<n;d++){int q=STEP[s][d]; if(q>=0&&p.b[q]&&sd(p.b[q])==c&&lends(tp(p.b[q])))m|=1<<tp(p.b[q]);}
    return m;
}
static bool attacked(const Pos&p,const Rules&r,int s,int by){
    int sg=by?-1:1;
    // base attacks
    for(int i=0;KN[s][i]>=0;i++)if(p.b[KN[s][i]]==sg*N)return true;
    for(int d=0;d<8;d++){int q=STEP[s][d]; if(q<0)continue;
        if(p.b[q]==sg*K)return true;
        // pawn: a white pawn attacks upward, so it sits below s
        if(d>=4&&p.b[q]==sg*P){int dr=DR[d]; if((by==0&&dr==-1)||(by==1&&dr==1))return true;}
        for(;q>=0;q=STEP[q][d])if(p.b[q]){int8_t x=p.b[q]; if(x==sg*Q||x==sg*(d<4?R:B))return true; break;}}
    if(!r.lend)return false;
    // borrowed attacks
    for(int i=0;KN[s][i]>=0;i++){int8_t x=p.b[KN[s][i]]; if(x&&sd(x)==by&&(powers(p,r,KN[s][i])&(1<<N)))return true;}
    for(int d=0;d<8;d++)for(int q=STEP[s][d];q>=0;q=STEP[q][d])if(p.b[q]){
        int8_t x=p.b[q]; if(sd(x)==by&&(powers(p,r,q)&((1<<Q)|(1<<(d<4?R:B)))))return true; break;}
    return false;
}
static inline bool inCheck(const Pos&p,const Rules&r,int c){return attacked(p,r,p.king[c],c^1);}
static int gen(const Pos&p,const Rules&r,Move*out,bool caps){
    int n=0,c=p.stm,fw=c?-1:1;
    auto addp=[&](int f,int t,int fl){int rk=t>>3; if(rk==0||rk==7){for(int x:{Q,N,R,B})out[n++]={(int8_t)f,(int8_t)t,(int8_t)x,(uint8_t)fl};}else out[n++]={(int8_t)f,(int8_t)t,0,(uint8_t)fl};};
    for(int s=0;s<64;s++){ if(!p.b[s]||sd(p.b[s])!=c)continue; int t=tp(p.b[s]);
        if(r.rest&&p.last[c]==s&&(t!=P||r.restPawn)&&(t!=K||r.restKing))continue;
        int pw=powers(p,r,s); u64 seen=0;
        auto put=[&](int q,int fl){ if(seen>>q&1)return; seen|=1ull<<q; if(t==P)addp(s,q,fl); else out[n++]={(int8_t)s,(int8_t)q,0,(uint8_t)fl};};
        if(t==P){int f=s&7,rk=s>>3,u=s+8*fw;
            for(int df=-1;df<=1;df+=2){if(f+df<0||f+df>7)continue;int q=u+df; if(p.b[q]&&sd(p.b[q])!=c)put(q,0); else if(q==p.ep&&!p.b[q])put(q,1);}
            if(!p.b[u]&&(!caps||u>>3==0||u>>3==7)){put(u,0); if(!caps&&rk==(c?6:1)&&!p.b[u+8*fw])put(u+8*fw,4);}
            pw&=~(1<<P);}
        for(int pass=0;pass<2;pass++){ int m=pass==0?(pw&(1<<t)):(pw&~(1<<t)); int fl=pass?8:0;
            if(m&(1<<N))for(int i=0;KN[s][i]>=0;i++){int q=KN[s][i]; if(p.b[q]?sd(p.b[q])!=c:!caps)put(q,fl);}
            for(int d=0;d<8;d++){ if(!(m&((1<<Q)|(1<<(d<4?R:B)))))continue;
                for(int q=STEP[s][d];q>=0;q=STEP[q][d]){ if(p.b[q]){if(sd(p.b[q])!=c)put(q,fl);break;} if(!caps)put(q,fl);}}
            if(m&(1<<K))for(int d=0;d<8;d++){int q=STEP[s][d]; if(q>=0&&(p.b[q]?sd(p.b[q])!=c:!caps))put(q,0);}
        }
        if(t==K&&!caps){int h=c?56:0; if(s==h+4&&(p.cr>>(c*2)&3)&&!attacked(p,r,s,c^1)){
            if((p.cr>>(c*2)&1)&&!p.b[h+5]&&!p.b[h+6]&&!attacked(p,r,h+5,c^1))out[n++]={(int8_t)s,(int8_t)(h+6),0,2};
            if((p.cr>>(c*2)&2)&&!p.b[h+3]&&!p.b[h+2]&&!p.b[h+1]&&!attacked(p,r,h+3,c^1))out[n++]={(int8_t)s,(int8_t)(h+2),0,2};}}
    }
    return n;
}
static inline void make(Pos&p,const Rules&r,Move m){
    int c=p.stm; int8_t x=p.b[m.f],v=p.b[m.t]; p.half++; if(v||tp(x)==P)p.half=0;
    p.b[m.f]=0; if(v&&p.last[c^1]==m.t)p.last[c^1]=-1;
    if(m.fl&1){int cs=m.t+(c?8:-8); if(p.last[c^1]==cs)p.last[c^1]=-1; p.b[cs]=0;}
    if(m.promo)x=c?-m.promo:m.promo; else if(r.mutate&&v&&tp(x)!=K)x=c?-tp(v):tp(v);
    p.b[m.t]=x; p.ep=-1; if(m.fl&4)p.ep=(m.f+m.t)/2;
    if(m.fl&2){int h=c?56:0; if(m.t==h+6){p.b[h+5]=p.b[h+7];p.b[h+7]=0;}else{p.b[h+3]=p.b[h];p.b[h]=0;}}
    if(tp(x)==K){p.king[c]=m.t;p.cr&=~(3<<(c*2));}
    auto cl=[&](int s){if(s==0)p.cr&=~2;if(s==7)p.cr&=~1;if(s==56)p.cr&=~8;if(s==63)p.cr&=~4;}; cl(m.f);cl(m.t);
    p.last[c]=(tp(x)==K&&!r.restKing)?-1:m.t; p.stm^=1;
}
static int legal(const Pos&p,const Rules&r,Move*out){
    Move t[512];int n=gen(p,r,t,false),k=0; for(int i=0;i<n;i++){Pos q=p;make(q,r,t[i]);if(!inCheck(q,r,p.stm))out[k++]=t[i];} return k;
}
static Pos fromFen(const string&f){ // extended: board stm castling ep half lastW lastB
    Pos p; memset(&p,0,sizeof p); istringstream is(f); string b,s,c,e,lw="-",lb="-"; int h=0; is>>b>>s>>c>>e>>h>>lw>>lb;
    int r=7,x=0; for(char ch:b){if(ch=='/'){r--;x=0;}else if(isdigit(ch))x+=ch-'0';else{int t=string(" pnbrqk").find(tolower(ch));int q=r*8+x++;p.b[q]=isupper(ch)?t:-t;if(t==K)p.king[isupper(ch)?0:1]=q;}}
    p.stm=s=="b"; for(char ch:c){if(ch=='K')p.cr|=1;if(ch=='Q')p.cr|=2;if(ch=='k')p.cr|=4;if(ch=='q')p.cr|=8;}
    auto sq=[](const string&z){return z=="-"?-1:(z[1]-'1')*8+z[0]-'a';}; p.ep=sq(e);p.half=h;p.last[0]=sq(lw);p.last[1]=sq(lb); return p;
}
static const char*START="rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 - -";
static u64 perft(const Pos&p,const Rules&r,int d){Move m[512];int n=legal(p,r,m); if(d<=1)return n; u64 s=0; for(int i=0;i<n;i++){Pos q=p;make(q,r,m[i]);s+=perft(q,r,d-1);} return s;}
static string str(Move m){string s;s+=char('a'+(m.f&7));s+=char('1'+(m.f>>3));s+=char('a'+(m.t&7));s+=char('1'+(m.t>>3));if(m.promo)s+=" pnbrq"[(int)m.promo];return s;}

// ------------------------------------------------------------------ search
static int VAL[7]={0,100,310,325,520,960,0};
static int eval(const Pos&p){
    int s=0,mat=0; for(int i=0;i<64;i++)if(p.b[i]&&tp(p.b[i])>P&&tp(p.b[i])<K)mat+=VAL[tp(p.b[i])];
    bool eg=mat<2800; int adv=0;
    for(int i=0;i<64;i++){int8_t x=p.b[i]; if(!x)continue; int t=tp(x),c=sd(x),f=i&7,r=c?7-(i>>3):i>>3;
        int cf=min(f,7-f),cr=min(r,7-r),v=VAL[t]; adv+=c?-VAL[t]:VAL[t];
        switch(t){case P:v+=eg?r*r*3:(r-1)*4+(cf==3?(r-1)*7:0)-(cf==0?4:0);break; case N:v+=(cf+cr)*7-(r==0?12:0);break; case B:v+=(cf+cr)*4-(r==0?12:0);break;
            case R:v+=r==6?16:cf*2;break; case Q:v+=(cf+cr)*2;break; case K:v+=eg?(cf+cr)*9:(r==0?(f==6||f==2||f==1?28:0):-28*r);break;}
        s+=c?-v:v;}
    if(eg&&abs(adv)>250){int wk=p.king[0],bk=p.king[1],lk=adv>0?bk:wk; int d=max(abs((wk&7)-(bk&7)),abs((wk>>3)-(bk>>3))); int lf=min(lk&7,7-(lk&7)),lr=min(lk>>3,7-(lk>>3)); int z=(6-lf-lr)*12+(7-d)*9; s+=adv>0?z:-z;}
    return (p.stm?-s:s)+8;
}
static const int MATE=30000,INF=32000;
struct TTE{u64 k;int16_t s;int8_t d,fl;Move m;};
struct Search {
    Rules r; vector<TTE> tt; vector<u64> path; u64 nodes=0; u64 limit=0; Move killers[64][2]; int hist[13][64];
    Search():tt(1<<18){memset(hist,0,sizeof hist);}
    bool rep(u64 k,int half){int n=path.size(); for(int i=n-2;i>=0&&i>=n-half-1;i-=1)if(path[i]==k)return true; return false;}
    int q(const Pos&p,int a,int b,int ply){ nodes++;
        bool ck=inCheck(p,r,p.stm); if(ply>40)return eval(p); int st=-INF;
        if(!ck){st=eval(p); if(st>=b)return st; if(st>a)a=st;}
        Move m[512];int n=gen(p,r,m,!ck); int sc[512];
        for(int i=0;i<n;i++)sc[i]=VAL[tp(p.b[m[i].t])]*16-VAL[tp(p.b[m[i].f])]+(m[i].promo==Q?9000:0);
        int best=st,any=0;
        for(int i=0;i<n;i++){int j=i;for(int k=i+1;k<n;k++)if(sc[k]>sc[j])j=k;swap(m[i],m[j]);swap(sc[i],sc[j]);
            if(!ck&&st+VAL[tp(p.b[m[i].t])]+(m[i].promo?900:0)+150<a)continue;
            Pos x=p;make(x,r,m[i]); if(inCheck(x,r,p.stm))continue; any=1; int s=-q(x,-b,-a,ply+1); if(s>best){best=s;if(s>a){a=s;if(a>=b)break;}}}
        if(ck&&!any)return -MATE+ply; return best;}
    int ab(const Pos&p,int d,int a,int b,int ply){
        u64 k=key(p,r); if(ply){ if(p.half>=100||rep(k,p.half))return 0; }
        bool ck=inCheck(p,r,p.stm); if(ck)d++; if(d<=0)return q(p,a,b,ply); nodes++;
        TTE&t=tt[k&(tt.size()-1)]; Move hm{-1,0,0,0}; if(t.k==k){hm=t.m; if(ply&&t.d>=d){int s=t.s; if(s>MATE-200)s-=ply; else if(s<-MATE+200)s+=ply; if(t.fl==0||(t.fl==1&&s>=b)||(t.fl==2&&s<=a))return s;}}
        Move m[512];int n=gen(p,r,m,false),sc[512];
        for(int i=0;i<n;i++){ if(same(m[i],hm))sc[i]=1<<28; else if(p.b[m[i].t]||m[i].promo)sc[i]=(1<<24)+VAL[tp(p.b[m[i].t])]*16-VAL[tp(p.b[m[i].f])]+(m[i].promo==Q?9000:0);
            else if(ply<64&&(same(m[i],killers[ply][0])||same(m[i],killers[ply][1])))sc[i]=1<<22; else sc[i]=hist[p.b[m[i].f]+6][m[i].t];}
        int best=-INF,cnt=0,oa=a; Move bm{-1,0,0,0}; path.push_back(k);
        for(int i=0;i<n;i++){int j=i;for(int z=i+1;z<n;z++)if(sc[z]>sc[j])j=z;swap(m[i],m[j]);swap(sc[i],sc[j]);
            Pos x=p;make(x,r,m[i]); if(inCheck(x,r,p.stm))continue; cnt++; int s;
            bool quiet=!p.b[m[i].t]&&!m[i].promo;
            if(cnt==1)s=-ab(x,d-1,-b,-a,ply+1); else {int red=(d>=3&&cnt>6&&quiet&&!ck)?1:0; s=-ab(x,d-1-red,-a-1,-a,ply+1); if(s>a&&(red||s<b))s=-ab(x,d-1,-b,-a,ply+1);}
            if(s>best){best=s;bm=m[i];if(s>a){a=s;if(a>=b){if(quiet&&ply<64){if(!same(killers[ply][0],m[i])){killers[ply][1]=killers[ply][0];killers[ply][0]=m[i];}hist[p.b[m[i].f]+6][m[i].t]=min(1<<20,hist[p.b[m[i].f]+6][m[i].t]+d*d);}break;}}}}
        path.pop_back(); if(!cnt)return ck?-MATE+ply:0;
        int ss=best; if(ss>MATE-200)ss+=ply; else if(ss<-MATE+200)ss-=ply; t={k,(int16_t)ss,(int8_t)d,(int8_t)(best<=oa?2:best>=b?1:0),bm}; return best;}
    // score every legal root move; margin>0 gives exact scores within margin of best
    Move pick(const Pos&p,int depth,int margin,mt19937&g,const vector<Move>*allowed,int*outScore=nullptr,double*crit=nullptr){
        memset(killers,0,sizeof killers); Move m[512];int n; if(allowed){n=allowed->size();for(int i=0;i<n;i++)m[i]=(*allowed)[i];}else n=legal(p,r,m);
        shuffle(m,m+n,g); vector<pair<int,int>> sc(n); for(int i=0;i<n;i++)sc[i]={0,i}; int best=0;
        path.push_back(key(p,r));
        for(int d=1;d<=depth;d++){ best=-INF; for(auto&z:sc){Pos x=p;make(x,r,m[z.second]); int a=best-margin-1; if(a<-INF)a=-INF;
                int s=-ab(x,d-1,-INF,-a,1); z.first=s; if(s>best)best=s;} stable_sort(sc.begin(),sc.end(),[](auto&x,auto&y){return x.first>y.first;}); if(abs(best)>MATE-200)break; }
        path.pop_back(); if(outScore)*outScore=best; if(crit&&n>1)*crit=sc[0].first-sc[1].first;
        int k=0; while(k<n&&sc[k].first>=best-margin)k++; if(!k)k=1; return m[sc[margin?g()%k:0].second]; }
};
static bool insufficient(const Pos&p){int w=0,b=0;for(int i=0;i<64;i++){int t=tp(p.b[i]);if(t==P||t==R||t==Q)return false;if(t==N||t==B){if(p.b[i]>0)w++;else b++;}}return w+b<=1;}
struct Res{int out;int plies;int why;int borrowed;int caps;double br;int crit; int moved[7]; int kfirst; vector<array<int,6>> feats;};
// agents: depth and "classical" flag (thinks under classical rules, filtered to legal moves)
static Res play(const Rules&r,int dW,int dB,bool clW,bool clB,int varPlies,unsigned seed,bool feats){
    mt19937 g(seed); static thread_local Search S[2]; static thread_local Search C[2]; Rules cl;
    for(auto&s:S){s.r=r;s.path.clear();fill(s.tt.begin(),s.tt.end(),TTE{});} if(clW||clB)for(auto&s:C){s.r=cl;s.path.clear();fill(s.tt.begin(),s.tt.end(),TTE{});}
    const char*ff=getenv("SIM_FEN"); Pos p=fromFen(ff?ff:START); map<u64,int> cnt; cnt[key(p,r)]++; Res z{}; z.kfirst=-1; double br=0;
    for(int ply=0;;ply++){ Move m[512];int n=legal(p,r,m); z.plies=ply;
        if(!n){bool ck=inCheck(p,r,p.stm); z.out=ck?(p.stm?1:-1):0; z.why=ck?0:1; break;}
        if(insufficient(p)){z.why=2;break;} if(p.half>=100){z.why=3;break;} if(cnt[key(p,r)]>=3){z.why=4;break;} if(ply>=400){z.why=5;break;}
        br+=n; int c=p.stm; bool cll=c?clB:clW; int d=c?dB:dW; vector<Move> al(m,m+n); Search&s=cll?C[c]:S[c]; int sc; double cr=0;
        // the classical thinker may only consider moves that exist in its own rules, unless there is none
        if(cll){Move cm[512]; Pos cp=p; cp.last[0]=cp.last[1]=-1; int k=inCheck(cp,cl,c^1)?0:legal(cp,cl,cm); vector<Move> f; for(auto&x:al)for(int i=0;i<k;i++)if(same(cm[i],x))f.push_back(x); if(!f.empty())al=f;}
        Move mv=s.pick(p,d,ply<varPlies?30:0,g,&al,&sc,&cr); if(cr>100)z.crit++;
        if(mv.fl&8)z.borrowed++; if(p.b[mv.t]||(mv.fl&1))z.caps++; z.moved[tp(p.b[mv.f])]++;
        if(feats&&ply>10&&ply%4==0){array<int,6>f{};for(int i=0;i<64;i++){int t=tp(p.b[i]);if(t>=P&&t<=Q)f[t]+=p.b[i]>0?1:-1;} bool quiet=!inCheck(p,r,c)&&!p.b[mv.t]; if(quiet)z.feats.push_back(f);}
        u64 k=key(p,r); for(auto&x:S)x.path.push_back(k); if(clW||clB)for(auto&x:C)x.path.push_back(key(p,cl)); make(p,r,mv); cnt[key(p,r)]++; }
    z.br=br/max(1,z.plies); return z; }

int main(int c,char**v){ init(); string cmd=c>1?v[1]:"";
    if(cmd=="perft"){Rules r=ruleset(v[2]);int d=atoi(v[3]);string f=c>4?v[4]:START;Pos p=fromFen(f);for(int i=1;i<=d;i++)printf("%d %llu\n",i,(unsigned long long)perft(p,r,i));return 0;}
    if(cmd=="fixtures"){ // rules count seed: random positions as "fen;perft1;perft2;incheck"
        Rules r=ruleset(v[2]); int want=atoi(v[3]); mt19937 g(atoi(v[4])); auto sq=[](int s){return s<0?string("-"):string{char('a'+(s&7)),char('1'+(s>>3))};};
        while(want>0){Pos p=fromFen(START); int stop=4+g()%110,full=1; for(int i=0;i<stop;i++){Move m[512];int n=legal(p,r,m); if(!n)break; vector<int> cap; for(int j=0;j<n;j++)if((m[j].fl&8)||m[j].promo||(m[j].fl&3))cap.push_back(j); int k=(!cap.empty()&&g()%3==0)?cap[g()%cap.size()]:g()%n; make(p,r,m[k]); if(!p.stm)full++;}
            string f; for(int rk=7;rk>=0;rk--){int e=0;for(int x=0;x<8;x++){int8_t a=p.b[rk*8+x]; if(!a){e++;continue;} if(e){f+=char('0'+e);e=0;} char ch=" pnbrqk"[tp(a)]; f+=a>0?toupper(ch):ch;} if(e)f+=char('0'+e); if(rk)f+='/';}
            string cs; for(int i=0;i<4;i++)if(p.cr>>i&1)cs+="KQkq"[i]; if(cs.empty())cs="-";
            printf("%s %c %s %s %d %d %s %s;%llu;%llu;%d\n",f.c_str(),p.stm?'b':'w',cs.c_str(),sq(p.ep).c_str(),p.half,full,sq(p.last[0]).c_str(),sq(p.last[1]).c_str(),(unsigned long long)perft(p,r,1),(unsigned long long)perft(p,r,2),inCheck(p,r,p.stm)); want--; }
        return 0;}
    if(cmd=="divide"){Rules r=ruleset(v[2]);int d=atoi(v[3]);Pos p=fromFen(c>4?v[4]:START);Move m[512];int n=legal(p,r,m);for(int i=0;i<n;i++){Pos q=p;make(q,r,m[i]);printf("%s %llu\n",str(m[i]).c_str(),(unsigned long long)(d>1?perft(q,r,d-1):1));}return 0;}
    if(cmd=="play"||cmd=="transfer"||cmd=="handicap"){ // handicap: aware depth, classical depth // play rules games dW dB varPlies seed [values]
        Rules r=ruleset(v[2]); int G=atoi(v[3]),dW=atoi(v[4]),dB=atoi(v[5]),vp=c>6?atoi(v[6]):10; unsigned seed=c>7?atoi(v[7]):1;
        if(c>8){istringstream is(v[8]);for(int i=1;i<=5;i++){is>>VAL[i];is.ignore();}}
        bool hc=cmd=="handicap",tr=hc||cmd=="transfer"; atomic<int> nx{0}; mutex mu; vector<Res> all(G); vector<thread> th;
        for(unsigned t=0;t<thread::hardware_concurrency();t++)th.emplace_back([&]{for(;;){int i=nx++;if(i>=G)return; bool clW=tr&&(i&1),clB=tr&&!(i&1); int a=dW,b=dB; if(hc&&clW)swap(a,b); all[i]=play(r,a,b,clW,clB,vp,seed*100003+i,!tr);}}); for(auto&t:th)t.join();
        double w=0,d=0,l=0,pl=0,br=0,bo=0,ca=0,cr=0,aw=0; int why[6]={},gb=0; double mv[7]={}; vector<int> pls;
        for(int i=0;i<G;i++){auto&z=all[i]; if(z.out>0)w++;else if(z.out<0)l++;else d++; if(tr){int aware=(i&1)?-z.out:z.out; aw+=aware>0?1:aware==0?.5:0;} pl+=z.plies;pls.push_back(z.plies);br+=z.br;bo+=z.borrowed;gb+=z.borrowed>0;ca+=z.caps;cr+=z.crit;why[z.why]++;for(int t=1;t<7;t++)mv[t]+=z.moved[t];}
        sort(pls.begin(),pls.end()); double T=pl; double e=(w+.5*d)/G,se=sqrt(max(1e-9,(w*(1-e)*(1-e)+d*(.5-e)*(.5-e)+l*e*e)/G/G));
        printf("%-10s G=%d d=%d/%d W %.1f%% D %.1f%% L %.1f%% | white score %.1f%% +-%.1f | plies mean %.0f med %d | branch %.1f | borrowed/game %.2f in %.0f%% games | caps %.1f | only-move %.0f%%\n",v[2],G,dW,dB,100*w/G,100*d/G,100*l/G,100*e,196*se,pl/G,pls[G/2],br/G,bo/G,100.*gb/G,ca/G,100*cr/T);
        printf("   ends: mate %d stalemate %d insuff %d fifty %d rep %d cap %d | move share P%.0f N%.0f B%.0f R%.0f Q%.0f K%.0f\n",why[0],why[1],why[2],why[3],why[4],why[5],100*mv[1]/T,100*mv[2]/T,100*mv[3]/T,100*mv[4]/T,100*mv[5]/T,100*mv[6]/T);
        if(tr)printf("   RULE-AWARE score vs CLASSICAL THINKER: %.1f%%\n",100*aw/G);
        else { // logistic regression for piece values (pawn = 1)
            double b[6]={}; for(int it=0;it<3000;it++){double gr[6]={};double cnt=0;for(auto&z:all)for(auto&f:z.feats){double s=0;for(int t=1;t<6;t++)s+=b[t]*f[t];double y=z.out>0?1:z.out<0?0:.5,e=y-1/(1+exp(-s));for(int t=1;t<6;t++)gr[t]+=e*f[t];cnt++;}for(int t=1;t<6;t++)b[t]+=1.5*(gr[t]/max(1.,cnt)-0.0005*b[t]);}
            double u=(b[2]+b[3])/6; printf("   fitted values (minor=3): P %.2f N %.2f B %.2f R %.2f Q %.2f\n",b[1]/u,b[2]/u,b[3]/u,b[4]/u,b[5]/u); }
        return 0;}
    if(cmd=="openings"){ // rules depth: exact score of every first move, in centipawns for White
        Rules r=ruleset(v[2]); int d=atoi(v[3]); Pos p=fromFen(START); Move m[512]; int n=legal(p,r,m); vector<pair<int,string>> o(n); atomic<int> nx{0}; vector<thread> th;
        for(int t=0;t<4;t++)th.emplace_back([&]{for(;;){int i=nx++; if(i>=n)return; Search s; s.r=r; memset(s.killers,0,sizeof s.killers); Pos q=p; make(q,r,m[i]); int sc=0; for(int k=1;k<d;k++)sc=-s.ab(q,k,-INF,INF,1); o[i]={sc,str(m[i])};}}); for(auto&t:th)t.join();
        sort(o.rbegin(),o.rend()); printf("%s depth %d:",v[2],d); for(auto&x:o)printf(" %s %+d",x.second.c_str(),x.first); puts(""); return 0;}
    fprintf(stderr,"usage: sim perft|divide <rules> <depth> [fen] | openings <rules> <depth> | fixtures <rules> <count> <seed> | play|transfer|handicap <rules> <games> <dW> <dB> [varplies seed values]\n"); return 1; }
