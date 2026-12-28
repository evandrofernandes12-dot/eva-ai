# Peças curvas dos elmos: malha lisa que passa por uma grade de pontos de controle, com friso e espessura.
import numpy as np
def _cr(P,x):
    n=len(P); i=min(int(x),n-2); t=x-i; p=lambda k:(P[k] if 0<=k<n else (2*P[0]-P[1] if k<0 else 2*P[-1]-P[-2]))
    a,b,c,d=p(i-1),p(i),p(i+1),p(i+2); return .5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3)
def espelhado(R): return [[(-x,y,z) for x,y,z in r[:0:-1]]+[tuple(p) for p in r] for r in R]
def grade(malha,nome,C,mats,osso,lado='C',nu=16,nv=10,borda=.006,esp=.004,relevo=.002,off=0,centro=(0,.02,1.70),aba=True):
    C=np.array(C,float); R,K,_=C.shape
    S=lambda u,v:_cr(np.array([_cr(C[r],u*(K-1)) for r in range(R)]),v*(R-1))
    Lu=np.mean([np.linalg.norm(np.diff(C[r],axis=0),axis=1).sum() for r in range(R)]); Lv=np.mean([np.linalg.norm(np.diff(C[:,k],axis=0),axis=1).sum() for k in range(K)])
    bu,bv=min(.2,borda/Lu),min(.2,borda/Lv); us=[0,bu]+list(np.linspace(bu,1-bu,nu)[1:-1])+[1-bu,1]; vs=[0,bv]+list(np.linspace(bv,1-bv,nv)[1:-1])+[1-bv,1]; U,W=len(us),len(vs)
    P=np.array([[S(u,v) for u in us] for v in vs]); du=np.gradient(P,axis=1); dv=np.gradient(P,axis=0); N=np.cross(du,dv); N/=np.linalg.norm(N,axis=2,keepdims=True)+1e-12
    inv=((P-np.array(centro))*N).sum()<0
    if inv: N=-N
    bd=np.zeros((W,U),bool); bd[:2]=bd[-2:]=True; bd[:,:2]=bd[:,-2:]=True; Q=P+N*(off+relevo*bd[...,None])
    a=np.concatenate([np.zeros((W,1)),np.cumsum(np.linalg.norm(np.diff(P,axis=1),axis=2),1)],1); a-=a[:,-1:]/2; b=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=2).mean(1))])
    v=list(Q.reshape(-1,3)); uv=[(a[j,i],-b[j]) for j in range(W) for i in range(U)]; f=[];fm=[]
    for j in range(W-1):
        for i in range(U-1):
            c=(j*U+i,j*U+i+1,(j+1)*U+i+1,(j+1)*U+i); f.append(c[::-1] if inv else c); fm.append(1 if i in(0,U-2) or j in(0,W-2) else 0)
    if aba:
        an=list(range(U))+[j*U+U-1 for j in range(1,W)]+[(W-1)*U+i for i in range(U-2,-1,-1)]+[j*U for j in range(W-2,0,-1)]; c0=len(v); L=len(an); NN=N.reshape(-1,3); m=np.mean(v,0)
        for k in an: q=m-v[k]; q/=np.linalg.norm(q)+1e-9; v.append(v[k]-NN[k]*esp+q*.0015); uv.append((uv[k][0]+np.sign(uv[k][0])*.004,uv[k][1]))
        for k in range(L): c=(an[(k+1)%L],an[k],c0+k,c0+(k+1)%L); f.append(c[::-1] if inv else c); fm.append(1)
    return malha(nome,v,f,list(mats),osso if not callable(osso) else [osso(x) for x in v],uv,lado,True,fm)
