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
PC=pesoperto(CAL)
def junta(*D):
    v=[];f=[];w=[]
    for a,b,c in D: k=len(v); v+=list(a); f+=[tuple(i+k for i in q) for q in b]; w+=c
    return np.array(v),f,w
def incha(D,e): return D[0]+normais(D)*e,D[1],D[2]
# ---- eixos
TO=Eixo(TUN,(0,.03,0),(0,0,1),(0,-1,0),.88,1.5,.5,lambda p:abs(p[0])<.235)
AR=Eixo(TUN,(0,.065,1.456),(1,0,0),(0,0,1),.24,.71,.3,lambda p:p[0]>.2)
PE=Eixo(junta(CAL,BOT),(.114,.045,0),(0,0,1),(0,-1,0),.1,.9,.3,lambda p:p[0]>.0)
FO=Eixo(BOT,(.114,.0,.02),(0,-1,0),(0,0,1),-.06,.14,.3,lambda p:p[0]>0 and p[2]<.14)
a_=lambda s:1-abs(s)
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
def bola(nome,c,r,mat,osso,n=(0,-1,0),seg=12,an=5,ach=.45,lado='C'):
    n=np.array(n,float); n/=np.linalg.norm(n); a=np.cross(n,(0,0,1)); a/=np.linalg.norm(a); b=np.cross(a,n); v=[];uv=[];f=[]
    for j in range(an+1):
        h=math.pi/2*j/an
        for k in range(seg): t=2*math.pi*k/seg; v.append(np.array(c)+(a*math.cos(t)+b*math.sin(t))*r*math.cos(h)+n*r*ach*math.sin(h)); uv.append((math.cos(t)*r*(1-j/an*.98),math.sin(t)*r*(1-j/an*.98)))
    for j in range(an):
        for k in range(seg): f.append((j*seg+k,(j+1)*seg+k,(j+1)*seg+(k+1)%seg,j*seg+(k+1)%seg)[::-1])
    return malha(nome,v,f,[mat],osso,uv,lado)
QU=Eixo(junta(CAL,recorta(TUN,lambda p:abs(p[0])<.24)),(0,.03,0),(0,0,1),(0,-1,0),.80,1.02,.5)
XC=J['lowerarm_l'][0]; XM=J['hand_l'][0]; KN=J['calf_l'][2]
class EixoC(Eixo):   # eixo com raio por função r(ang,t)
    def __init__(s,A,d,frente,fr): s.A=np.array(A,float); s.d=np.array(d,float); s.f=np.array(frente,float); s.l=np.cross(s.f,s.d); s.fr=fr
    def r(s,ang,t): return s.fr(ang,t)
def folha3(nome,P,Nn,larg,mat,osso,lado='C',quilha=.35,esp=.0,recorte=None):
    """folha/pena de metal: linha P (3D), normais Nn, larguras; crista no meio e espessura"""
    P=[np.array(p,float) for p in P]; n=len(P); v=[];uv=[];f=[];L=0
    for i,p in enumerate(P):
        d=P[min(i+1,n-1)]-P[max(i-1,0)]; d/=np.linalg.norm(d)+1e-9; nn=np.array(Nn[i] if hasattr(Nn[0],'__len__') else Nn,float); nn=nn-d*(nn@d); nn/=np.linalg.norm(nn)+1e-9; b=np.cross(d,nn); w=larg[i]/2; L+=np.linalg.norm(p-P[i-1]) if i else 0
        for s,h in((-1,0),(0,quilha),(1,0),(0,-quilha*.6)): v.append(p+b*s*w+nn*h*w); uv.append((s*w if h>=0 else .5*w,L))
    for i in range(n-1):
        for k in range(4): f.append((i*4+k,i*4+(k+1)%4,(i+1)*4+(k+1)%4,(i+1)*4+k))
    return malha(nome,v,f,[mat],osso if not callable(osso) else [osso(x) for x in v],uv,lado)
def folha(nome,ax,pts,larg,mat,osso,off=.03,lado='C',n=8,quilha=.35):
    """folha deitada sobre o corpo; pts em (ângulo, t); larg função de q 0..1"""
    P=[];Nn=[]
    q0=np.linspace(0,1,len(pts)); 
    for i in range(n+1):
        q=i/n; a=np.interp(q,q0,[p[0] for p in pts]); t=np.interp(q,q0,[p[1] for p in pts]); p=ax.p(a,t,off(q) if callable(off) else off); P.append(p); d=p-(ax.A+ax.d*((p-ax.A)@ax.d)); Nn.append(d/np.linalg.norm(d))
    return folha3(nome,P,Nn,[larg(i/n) for i in range(n+1)],mat,osso,lado,quilha)
gota=lambda w,pico=.35: (lambda q: w*(np.sin(math.pi*min(1,q/pico*.5))**.8 if q<pico else max(.02,(1-((q-pico)/(1-pico)))**.8)))
