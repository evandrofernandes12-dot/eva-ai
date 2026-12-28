import os
from modelo import *
def solda(D):
    v,f,w=D; k={};mp=[];nv=[];nw=[]
    for i,x in enumerate(v):
        c=tuple(np.round(x,4)); 
        if c not in k: k[c]=len(nv); nv.append(x); nw.append(w[i])
        mp.append(k[c])
    F=[t for t in(tuple(mp[i] for i in c) for c in f) if len(set(t))==len(t)]; return np.array(nv),F,nw
def normais(D):
    v,f,_=D; n=np.zeros_like(v)
    for c in f:
        q=np.cross(v[c[1]]-v[c[0]],v[c[2]]-v[c[0]]); 
        for i in c: n[i]+=q
    return n/(np.linalg.norm(n,axis=1,keepdims=True)+1e-9)
TUN,CAL,PELE,BOT=map(solda,(TUN,CAL,PELE,BOT)); PT=pesoperto(TUN)
# mangas menos largas (o avambraço fica por cima)
for i,p in enumerate(TUN[0]):
    x=abs(p[0])
    if x>.23:
        k=float(np.interp(x,[.23,.32,.44,.52,.72],[1,.88,.84,.70,.62])); TUN[0][i]=(p[0],.065+(p[1]-.065)*k,1.456+(p[2]-1.456)*k)
PC=pesoperto(CAL)
def junta(*D):
    v=[];f=[];w=[]
    for a,b,c in D: k=len(v); v+=list(a); f+=[tuple(i+k for i in q) for q in b]; w+=c
    return np.array(v),f,w
def incha(D,e): return D[0]+normais(D)*e,D[1],D[2]
# ---- roupa de baixo
T2=recorta(TUN,lambda p:p[2]>.9 and (abs(p[0])>.15 or p[2]>1.40)); malha('tunica',*T2[:2],['tecido'],T2[2])
malha('calca',*recorta(CAL,lambda p:p[2]>.33)[:2],['tecido'],recorta(CAL,lambda p:p[2]>.33)[2])
B2=incha(BOT,.004); malha('botas',*B2[:2],['couro'],B2[2])
H=recorta(PELE,lambda p:p[0]>.66); H=incha(H,.004); malha('luva',*H[:2],['couro'],H[2],lado='L')
tubo('pescoco',[(0,.045,1.44),(0,.035,1.48),(0,.026,1.505),(0,.023,1.532)],[.088,.078,.071,.067],'preto',lambda P:{'neck_01':1.0} if P[2]>1.47 else {'spine_03':1.0},seg=14,up=(1,0,0))
# ---- eixos
TO=Eixo(TUN,(0,.03,0),(0,0,1),(0,-1,0),.88,1.5,.5,lambda p:abs(p[0])<.235)
AR=Eixo(TUN,(0,.065,1.456),(1,0,0),(0,0,1),.24,.71,.3,lambda p:p[0]>.2)
PE=Eixo(junta(CAL,BOT),(.114,.045,0),(0,0,1),(0,-1,0),.1,.9,.3,lambda p:p[0]>.0)
FO=Eixo(BOT,(.114,.0,.02),(0,-1,0),(0,0,1),-.06,.14,.3,lambda p:p[0]>0 and p[2]<.14)
a_=lambda s:1-abs(s)
# ---- peito
placa('peitoral',TO,-66,66,lambda s:1.475-.055*a_(s)**.7,lambda s:1.27-.045*a_(s),lambda s,v:.022+.012*math.sin(math.pi*v),PT,nu=13,nv=6,quilha=.014,borda=.06)
for k in range(4):
    t=1.285-.062*k; w=54-3*k
    placa('abd%d'%k,TO,-w,w,lambda s,t=t:t-.02*a_(s),lambda s,t=t:t-.085-.05*a_(s),lambda s,v,k=k:.016-.001*k+.008*v,PT,nu=9,nv=2,quilha=.010,borda=.05,bv=.16)
for q in(-1,1): placa('flanco%d'%q,TO,min(q*50,q*108),max(q*50,q*108),lambda s:1.27,lambda s:.98,lambda s,v:.009,PT,nu=5,nv=6,mats=('couro','couro'),borda=.08,bv=.03)
placa('costas',TO,104,256,lambda s:1.46,lambda s:.98,lambda s,v:.010,PT,nu=9,nv=7,mats=('couro','couro'),borda=.05,bv=.03)
def fita(nome,ax,pts,larg,esp,mat,osso,off,lado='C',n=20,dobra=None):
    P=[];Nn=[]
    for i in range(n+1):
        x=i/n*(len(pts)-1); k=min(int(x),len(pts)-2); q=x-k; a=pts[k][0]*(1-q)+pts[k+1][0]*q; t=pts[k][1]*(1-q)+pts[k+1][1]*q
        o=off(i/n) if callable(off) else off; p=ax.p(a,t,o); P.append(p); d=p-(ax.A+ax.d*t); Nn.append(d/np.linalg.norm(d))
    v=[];uv=[];f=[];L=0
    for i,p in enumerate(P):
        d=P[min(i+1,n)]-P[max(i-1,0)]; d/=np.linalg.norm(d); b=np.cross(d,Nn[i]); b/=np.linalg.norm(b); L+=np.linalg.norm(p-P[i-1]) if i else 0
        for s,h in((-1,-1),(-1,.6),(-.8,1),(.8,1),(1,.6),(1,-1)): v.append(p+b*s*larg/2+Nn[i]*h*esp/2); uv.append((s*larg/2*(1 if h>-1 else 1.3),L))
    for i in range(n):
        for k in range(5): f.append((i*6+k,(i+1)*6+k,(i+1)*6+k+1,i*6+k+1))
    return malha(nome,v,f,[mat],osso if not callable(osso) else [osso(x) for x in v],uv,lado)
fita('tiraA',TO,[(-52,1.455),(0,1.315),(66,1.15),(125,1.02)],.040,.007,'marrom',PT,.050)
fita('tiraB',TO,[(52,1.455),(0,1.315),(-66,1.15),(-125,1.02)],.040,.007,'marrom',PT,.045)
def bola(nome,c,r,mat,osso,n=(0,-1,0),seg=12,an=5,ach=.45,lado='C'):
    n=np.array(n,float); n/=np.linalg.norm(n); a=np.cross(n,(0,0,1)); a/=np.linalg.norm(a); b=np.cross(a,n); v=[];uv=[];f=[]
    for j in range(an+1):
        h=math.pi/2*j/an
        for k in range(seg): t=2*math.pi*k/seg; v.append(np.array(c)+(a*math.cos(t)+b*math.sin(t))*r*math.cos(h)+n*r*ach*math.sin(h)); uv.append((math.cos(t)*r*(1-j/an*.98),math.sin(t)*r*(1-j/an*.98)))
    for j in range(an):
        for k in range(seg): f.append((j*seg+k,(j+1)*seg+k,(j+1)*seg+(k+1)%seg,j*seg+(k+1)%seg)[::-1])
    return malha(nome,v,f,[mat],osso,uv,lado)
bola('fecho',TO.p(0,1.315,.055),.024,'prata','spine_03')
bola('broche',TO.p(-36,1.432,.066),.036,'prata','spine_03',n=(.45,-1,.12),lado='L')
# ---- cinto, fivela, saia
fita('cinto',TO,[(-180,1.0),(-90,1.0),(0,.99),(90,1.0),(180,1.0)],.052,.010,'marrom','pelvis',.030,n=28)
fita('cinto2',TO,[(-180,.985),(-90,.96),(0,.945),(90,.95),(180,.985)],.034,.008,'couro','pelvis',.034,n=28)
c=TO.p(0,.99,.044); r=.036; tubo('fivela',[c+np.array((math.cos(t)*r,0,math.sin(t)*r*1.05)) for t in np.linspace(0,2*math.pi,17)],.0065,'prata','pelvis',seg=6,fecha=False,up=(0,1,0))
def saia(P):
    k=float(np.clip((.95-P[2])/.3,0,1))*.8; e=float(np.clip(P[0]/.12*.5+.5,0,1)); return {b:x for b,x in{'pelvis':1-k,'thigh_l':k*e,'thigh_r':k*(1-e)}.items() if x>.01}
HP=.93
rr=lambda a:.0
QU=Eixo(junta(CAL,recorta(TUN,lambda p:abs(p[0])<.24)),(0,.03,0),(0,0,1),(0,-1,0),.80,1.02,.5)
def ondas(P,s,v): return P
placa('tabardo',QU,-44,44,lambda s:.97,lambda s:.70-.03*a_(s),lambda s,v:.020+.018*v+.006*math.cos(s*math.pi*4)*(.3+v),saia,nu=17,nv=5,mats=('tecido','couro'),borda=.04,relevo=.002,bv=.03)
placa('escama',QU,-24,24,lambda s:.80,lambda s:.665-.085*a_(s),lambda s,v:.046+.012*v,saia,nu=7,nv=4,mats=('couro','metal'),borda=.09,quilha=.008)
placa('saiatras',QU,120,240,lambda s:.97,lambda s:.74,lambda s,v:.016+.02*v+.005*math.cos(s*math.pi*5)*v,saia,nu=15,nv=5,mats=('tecido','couro'),borda=.04,bv=.03)
def quad(P): return {'pelvis':.45,'thigh_l':.55}
for k,(t0,t1,o) in enumerate(((.965,.845,.040),(.875,.765,.040),(.80,.655,.038))):
    placa('tasset%d'%k,QU,-128+6*k,-40-4*k,lambda s,t=t0:t,lambda s,t=t1:t-.035*(1-abs(s*.7+.3)),lambda s,v,o=o,k=k:o+.02*v+.004*(2-k),quad,'L',nu=7,nv=2,borda=.06,bv=.10,quilha=.006)
# ---- braços
for k in range(4):
    t=.262+.05*k; placa('lame%d'%k,AR,-98,98,lambda s,t=t:t,lambda s,t=t:t+.066+.014*a_(s),lambda s,v,k=k:.016+.013*v-.001*k,'upperarm_l','L',nu=8,nv=2,borda=.05,bv=.14)
XC=J['lowerarm_l'][0]; XM=J['hand_l'][0]
placa('avambraco',AR,-178,178,lambda s:XC+.045-.055*a_(s)**1.3,lambda s:XM-.035,lambda s,v:.012+.024*(1-v)**2.2,'lowerarm_l','L',nu=16,nv=6,borda=.03,bv=.05,quilha=.004)
placa('punho',AR,-178,178,lambda s:XM-.05,lambda s:XM+.012+.012*a_(s),lambda s,v:.013+.010*v,'lowerarm_l','L',nu=14,nv=2,borda=.03,bv=.18)
# ---- pernas
KN=J['calf_l'][2]
def joelho(P): 
    k=float(np.clip((P[2]-(KN-.02))/.10,0,1))*.75; return {'thigh_l':k,'calf_l':1-k} if k>.01 else {'calf_l':1.0}
placa('joelheira',PE,-82,82,lambda s:KN+.055+.075*a_(s),lambda s:KN-.045-.055*a_(s),lambda s,v:.014+.024*math.sin(math.pi*min(1,v*1.05)),joelho,'L',nu=9,nv=5,quilha=.012,borda=.07)
for k in range(2):
    t=KN-.045-.052*k; placa('canela%d'%k,PE,-86,86,lambda s,t=t:t-.01*a_(s),lambda s,t=t:t-.075-.055*a_(s),lambda s,v,k=k:.017-.002*k+.008*v,'calf_l','L',nu=9,nv=2,quilha=.010,borda=.06,bv=.14)
placa('greva',PE,-108,108,lambda s:KN-.13,lambda s:.105+.02*abs(s),lambda s,v:.012+.006*v,'calf_l','L',nu=11,nv=6,quilha=.012,borda=.05,bv=.05)
for t in(.40,.31,.22): fita('correia%d'%(t*100),PE,[(100,t),(180,t+.006),(260,t)],.024,.006,'marrom','calf_l',.007,'L',n=8)
for k in range(5):
    t=-.045+.036*k; placa('escarpe%d'%k,FO,-88,88,lambda s,t=t:t-.004,lambda s,t=t:t+.046+(.012 if k<4 else .02)*a_(s),lambda s,v,k=k:.010+.004*v,'foot_l' if k<3 else 'ball_l','L',nu=7,nv=2,borda=.05,bv=.14,quilha=.003)
placa('biqueira',FO,-88,88,lambda s:.098,lambda s:.158,lambda s,v:.013-.075*max(0,v-.25)**2.2,'ball_l','L',nu=7,nv=4,borda=.05,bv=.06)
placa('tornozelo',PE,-95,95,lambda s:.165,lambda s:.10-.015*a_(s),lambda s,v:.016+.012*v,'foot_l','L',nu=9,nv=2,borda=.05,bv=.14)
# ---- elmo de aço em forma de lobo (só vira o enfeite da tiara)
_antes={p[0] for p in PECAS}
from elmo import grade,espelhado
class EixoC(Eixo):   # eixo com raio por função r(ang,t)
    def __init__(s,A,d,frente,fr): s.A=np.array(A,float); s.d=np.array(d,float); s.f=np.array(frente,float); s.l=np.cross(s.f,s.d); s.fr=fr
    def r(s,ang,t): return s.fr(ang,t)
HC=np.array((0,.012,0)); ZB=1.725; ZT=1.866
def relmo(a,t):
    c,s=math.cos(math.radians(a)),math.sin(math.radians(a)); r=1/math.sqrt((c/(.122 if c>0 else .128))**2+(s/.100)**2)
    if t>ZB: return max(.004,r*math.sqrt(max(0,1-((t-ZB)/(ZT-ZB))**2.3)))
    return r*(1-.10*((ZB-t)/.18)**1.5)
EL=EixoC(HC,(0,0,1),(0,-1,0),relmo); FR=('metal','borda')
v=[];f=[]
for j in range(9):   # fundo escuro
    t=1.52+(1.845-1.52)*j/8
    for k in range(16): v.append(EL.p(k*22.5,t,-.020 if t<1.82 else -.03))
for j in range(8):
    for k in range(16): f.append((j*16+k,j*16+(k+1)%16,(j+1)*16+(k+1)%16,(j+1)*16+k))
malha('fundo',v,f,['preto'],'Head',[(x[0],x[2]) for x in v])
for s in(-1,1): placa('cupula%d'%s,EL,min(0,s*180),max(0,s*180),lambda q:ZT-.0005,lambda q:1.722,lambda q,v:.002+.004*v,'Head',nu=14,nv=7,mats=FR,borda=.02,bv=.04,relevo=.0015,esp=.004)
for k,(t0,t1,o) in enumerate(((1.600,1.530,.004),(1.670,1.585,.009),(1.745,1.655,.013))): placa('nuca%d'%k,EL,92,268,lambda s,t=t0:t,lambda s,t=t1:t-.012*a_(s),lambda s,v,o=o:o+.014*v**2,'Head',nu=11,nv=2,mats=FR,borda=.03,bv=.12)
placa('lateral',EL,78,112,lambda s:1.735,lambda s:1.530,lambda s,v:.003,'Head','L',nu=4,nv=4,mats=FR,borda=.06,bv=.03)
# focinho: viseira inteiriça da testa até o nariz
FO_=[[(0,-.045,1.868),(.022,-.045,1.864),(.045,-.042,1.852),(.062,-.038,1.838)],
     [(0,-.100,1.842),(.022,-.098,1.838),(.044,-.090,1.826),(.064,-.078,1.808)],
     [(0,-.136,1.800),(.019,-.133,1.796),(.037,-.121,1.780),(.054,-.104,1.758)],
     [(0,-.156,1.766),(.015,-.153,1.762),(.029,-.142,1.744),(.038,-.126,1.712)],
     [(0,-.184,1.745),(.014,-.182,1.740),(.027,-.173,1.720),(.035,-.158,1.680)],
     [(0,-.211,1.731),(.014,-.209,1.726),(.026,-.203,1.706),(.033,-.192,1.665)],
     [(0,-.231,1.719),(.012,-.229,1.715),(.022,-.226,1.697),(.028,-.218,1.662)],
     [(0,-.241,1.692),(.009,-.240,1.690),(.016,-.236,1.680),(.021,-.229,1.661)]]
FO_=[[(x*(1.0 if k<2 else 1.18),y,z) for x,y,z in r] for k,r in enumerate(FO_)]
grade(malha,'focinho',espelhado(FO_),FR,'Head',nu=17,nv=20,borda=.006,centro=(0,-.05,1.66))
grade(malha,'palato',espelhado([[(x*(k/3)*.94,y,z+.007) for k,(x,y,z) in enumerate([r[3]]*4)] for r in FO_[2:]]),('preto','preto'),'Head',nu=5,nv=6,aba=False,relevo=0,centro=(0,-.18,1.75))
folha3_=lambda *a,**k:folha3(*a,**k)
def crista(nome,P,l,h,mat,lado='C'):   # filete saliente
    v=[];uv=[];f=[];L=0;P=[np.array(p,float) for p in P]
    for i,p in enumerate(P):
        d=P[min(i+1,len(P)-1)]-P[max(i-1,0)]; d/=np.linalg.norm(d); n=p-np.array((0,.0,1.70)); n-=d*(n@d); n/=np.linalg.norm(n); b=np.cross(d,n); L+=np.linalg.norm(p-P[i-1]) if i else 0; w=l[i]/2
        for s_,h_ in((-1,-.3),(0,1),(1,-.3)): v.append(p+b*s_*w+n*h*h_); uv.append((s_*w,L))
    for i in range(len(P)-1):
        for k in range(2): f.append((i*3+k,(i+1)*3+k,(i+1)*3+k+1,i*3+k+1))
    return malha(nome,v,f,[mat],'Head',uv,lado)
crista('fio',[r[0] for r in FO_[1:7]],[.006,.024,.020,.014,.012,.005],.005,'borda')
for k in range(3): crista('ruga%d'%k,[(.006,-.168-.018*k,1.758-.010*k),(.020,-.160-.018*k,1.746-.010*k),(.034,-.142-.018*k,1.716-.010*k)],[.003,.008,.002],.004,'borda','L')
bola('nariz',(0,-.232,1.708),.019,'couro','Head',n=(0,-1,.30),seg=12,ach=.75)
# presas e dentes
tubo('presa',[(.021,-.226,1.668),(.022,-.229,1.650),(.021,-.226,1.632),(.019,-.219,1.618)],[.0070,.0060,.0036,.0004],'osso','Head','L',seg=7)
for k in range(5): p=np.array((.026+.0022*k,-.208-(-.013)*k,1.668+.002*k)); tubo('dente%d'%k,[p,p+(0,-.001,-.010),p+(-.001,0,-.018+.001*k)],[.0048,.0034,.0004],'osso','Head','L',seg=5)
# sobrancelhas bravas
b0=[(.008,-.166,1.768),(.034,-.142,1.784),(.064,-.106,1.802),(.096,-.050,1.822),(.124,.022,1.846)]; b1=[(.012,-.173,1.755),(.041,-.153,1.765),(.074,-.118,1.780),(.107,-.056,1.802),(.127,.020,1.841)]; b2=[(.018,-.164,1.743),(.044,-.147,1.746),(.074,-.115,1.759),(.104,-.054,1.783),(.128,.018,1.836)]
grade(malha,'sobrancelha',[b0,b1,b2],FR,'Head','L',nu=10,nv=4,borda=.005,off=.003)
v=[(.032,-.140,1.735),(.047,-.131,1.748),(.069,-.108,1.752),(.060,-.114,1.732),(.045,-.128,1.724)]; malha('olhos',v+[(-x,y,z) for x,y,z in v],[(0,1,2,3,4),(9,8,7,6,5)],['olho'],'Head',[(0,0)]*10,liso=False)
# bochechas: três camadas que varrem para trás, como o pelo do lobo
BO=[[[(.040,-.128,1.708),(.066,-.106,1.722),(.094,-.060,1.742),(.118,-.005,1.756),(.160,.062,1.782)],
     [(.040,-.132,1.676),(.071,-.109,1.682),(.104,-.060,1.694),(.128,-.008,1.716),(.162,.059,1.774)],
     [(.050,-.120,1.640),(.069,-.107,1.638),(.102,-.064,1.648),(.128,-.020,1.680),(.163,.056,1.766)]],
    [[(.043,-.118,1.668),(.072,-.098,1.668),(.098,-.058,1.676),(.120,-.008,1.686),(.162,.046,1.688)],
     [(.041,-.120,1.622),(.071,-.101,1.620),(.102,-.060,1.624),(.128,-.014,1.642),(.164,.043,1.679)],
     [(.046,-.108,1.592),(.064,-.097,1.580),(.096,-.062,1.580),(.126,-.024,1.604),(.165,.040,1.670)]],
    [[(.040,-.106,1.606),(.066,-.088,1.602),(.092,-.052,1.602),(.114,-.008,1.606),(.150,.030,1.594)],
     [(.032,-.108,1.566),(.062,-.089,1.556),(.091,-.054,1.553),(.116,-.014,1.566),(.152,.027,1.585)],
     [(.030,-.102,1.540),(.050,-.088,1.521),(.082,-.056,1.516),(.110,-.022,1.534),(.153,.024,1.575)]]]
for k,g in enumerate(BO): grade(malha,'bochecha%d'%k,g,FR,'Head','L',nu=12,nv=6,borda=.006,off=.006-.004*k)
# orelhas
b=np.array((.060,.000,1.835)); tp=np.array((.098,.020,1.958)); ex=np.array((.95,.18,-.25)); ex/=np.linalg.norm(ex); ey=np.array((-.15,1.,-.1)); ey/=np.linalg.norm(ey); G_=[];D_=[]
for q in(0,.25,.5,.75,1): 
    w=.043*(1-q)**.85*(1+.25*math.sin(math.pi*q))+.001; c=b+(tp-b)*q+np.array((.010*math.sin(math.pi*q),0,0)); G_.append([c+ex*w*math.cos(a)+ey*w*.75*math.sin(a) for a in np.radians((-15,25,65,115,155,195))]); D_.append([c+ex*w*x*.9+ey*w*.18 for x in(-1,-.3,.3,1)])
grade(malha,'orelha',G_,FR,'Head','L',nu=12,nv=8,borda=.006,centro=tuple(b+(tp-b)*.4))
grade(malha,'orelha_d',D_,('couro','couro'),'Head','L',nu=4,nv=5,aba=False,relevo=0,centro=(.07,.3,1.88))
bola('rebite',EL.p(82,1.735,.018),.012,'prata','Head',n=(1,-.1,0),lado='L',seg=10,an=3)
# ---- elmo fino (tiara): só o arco na testa com a cabecinha do bicho; rosto e cabelo aparecem
import tiara
_n=[p for p in PECAS if p[0] not in _antes]
TIARA=tiara.emblema(PECAS,_n,('cupula','focinho','palato','fio','ruga','nariz','presa','sobrancelha','olhos','bochecha0','bochecha1','orelha'),(0,-.097,1.776),(.215,.175,.215))
EB=EixoC((0,.012,0),(0,0,1),(0,-1,0),tiara.rt)
def folha3(nome,P,Nn,larg,mat,osso,lado='C',quilha=.35):
    P=[np.array(p,float) for p in P]; n=len(P); v=[];uv=[];f=[];L=0
    for i,p in enumerate(P):
        d=P[min(i+1,n-1)]-P[max(i-1,0)]; d/=np.linalg.norm(d)+1e-9; nn=np.array(Nn[i] if hasattr(Nn[0],'__len__') else Nn,float); nn=nn-d*(nn@d); nn/=np.linalg.norm(nn)+1e-9; b=np.cross(d,nn); w=larg[i]/2; L+=np.linalg.norm(p-P[i-1]) if i else 0
        for s,h in((-1,0),(0,quilha),(1,0),(0,-quilha*.6)): v.append(p+b*s*w+nn*h*w); uv.append((s*w if h>=0 else .5*w,L))
    for i in range(n-1):
        for k in range(4): f.append((i*4+k,i*4+(k+1)%4,(i+1)*4+(k+1)%4,(i+1)*4+k))
    return malha(nome,v,f,[mat],osso,uv,lado,False)
placa('arco_t',EB,-181,181,lambda s:1.772+.006*abs(s)-.010*max(0,1-abs(s)/.16),lambda s:1.757+.006*abs(s)-.013*max(0,1-abs(s)/.16),lambda s,v:.003+.003*math.sin(math.pi*v),'Head',nu=41,nv=3,borda=.006,bv=.20,mats=FR)
for k,(a0,a1,z0,z1,w) in enumerate(((17,60,1.774,1.797,.016),(20,76,1.768,1.784,.015),(18,58,1.760,1.750,.012))):   # lâminas que varrem para trás, como o pelo
    folha3('lam_t%d'%k,[EB.p(a0+(a1-a0)*t,z0+(z1-z0)*t**1.5,.006+.008*t) for t in(0,.12,.27,.45,.63,.82,1)],[(math.sin(math.radians(a0+(a1-a0)*t)),-math.cos(math.radians(a0+(a1-a0)*t)),0) for t in(0,.12,.27,.45,.63,.82,1)],[w*.5,w*.8,w,w,w*.78,w*.42,.0008],'borda' if k==1 else 'metal','Head','L',quilha=.22)
bola('reb_t',EB.p(100,1.768,.006),.009,'borda','Head',n=(1,.15,0),lado='L',seg=10,an=3)
TIARA+=['arco_t','lam_t0','lam_t1','lam_t2','reb_t']
# ---- gola de couro
NEI=EixoC((0,.045,0),(0,0,1),(0,-1,0),lambda a,t:(.098+.05*abs(math.sin(math.radians(a))))*(1+max(0,1.56-t)*1.5))
def gp(P): k=float(np.clip((1.60-P[2])/.12,0,1))*.6; return {'spine_03':.4+k,'neck_01':.6-k} if k<.59 else {'spine_03':1.0}
placa('golinha',NEI,-178,178,lambda s:1.520+.050*abs(s)**1.2,lambda s:1.462-.012*a_(s),lambda s,v:.024*(1-v)**1.2+.004,gp,nu=21,nv=3,mats=('couro','borda'),borda=.012,bv=.10,esp=.008)
