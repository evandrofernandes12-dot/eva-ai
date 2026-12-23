# Deixa as armaduras dos personagens da fusão mais finas (usado por jogo.py e quadro.py de cada um).
# O campo depende só da POSIÇÃO na pose de repouso (não dos pesos): a peça de fora continua por fora.
import bpy,numpy as np
S,K,KT=.85,.42,.55      # corpo, folga da placa nos membros, folga no tronco
def ss(x,a,b): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def enc(r,r0,k): return (S*np.minimum(r,r0)+k*np.maximum(0,r-r0))/r
def campo(P,capa=False):
    P=np.asarray(P,float); x,y,z=P.T; ax=np.abs(x); sg=np.where(x<0,-1.,1.)
    # tronco
    cy=np.interp(z,[.95,1.07,1.2,1.31,1.5],[.043,.007,0,0,.03]); r=np.hypot(x/.165,(y-cy)/.115)+1e-9; f=enc(r,1,KT); fx=f
    if capa is not False: b=ss(y,*capa); fx=f+(.96-f)*b      # capa: mantém a largura
    T=np.stack([x*fx,cy+(y-cy)*f,z],1)
    # pernas
    ly=np.interp(z,[.086,.542,.971],[.088,.036,.036]); r0=np.interp(z,[.1,.45,.62,.9],[.062,.062,.090,.090]); dx=ax-.114; dy=y-ly; r=np.hypot(dx,dy)+1e-9; f=enc(r,r0,K+.10*ss(z,.45,.8)); lx=ax+(dx*(f-1))*ss(ax,0,.05)
    if capa is not False: lx=lx+(ax*.96-lx)*b
    L=np.stack([sg*lx,ly+dy*f,z],1)
    # pé: só estreita
    q=1-(1-S)*.7; F=np.stack([sg*(ax+dx*(q-1)*ss(ax,0,.05)),y,z],1); a=ss(z,.09,.17)[:,None]; L=F*(1-a)+L*a
    # braços
    r0=np.interp(ax,[.25,.44,.50,.7],[.062,.060,.050,.045]); dy=y-.068; dz=z-1.456; r=np.hypot(dy,dz)+1e-9; f=enc(r,r0,K); f=f+(1-f)*ss(ax,.67,.72); A=np.stack([x,.068+dy*f,1.456+dz*f],1)
    # cabeça
    q=1-(1-S)*.4; C=np.array((0,.015,1.6)); H=C+(P-C)*q
    a=ss(z,.62,.98)[:,None]; N=L*(1-a)+T*a
    a=(ss(ax,.15,.27)*ss(z,1.12,1.28))[:,None]; N=N*(1-a)+A*a
    a=(ss(z,1.50,1.60)*(1-ss(ax,.15,.24)))[:,None]; return N*(1-a)+H*a
def pecas(me):
    n=len(me.vertices); pai=list(range(n))
    def ac(i):
        while pai[i]!=i: pai[i]=pai[pai[i]]; i=pai[i]
        return i
    key={}
    for i,v in enumerate(me.vertices): pai[ac(i)]=ac(key.setdefault(tuple(round(c,5) for c in v.co),i))
    for e in me.edges: a,b=e.vertices; pai[ac(a)]=ac(b)
    return np.array([ac(i) for i in range(n)])
CAPA={'Lobo_Corpo':(.125,.165),'Lobo_Pelo':(.125,.165),'Urso_Corpo':(.125,.165),'Urso_Pelo':(.125,.165),'Cavalo_Capa':(.0,.01)}
def afina():
    for o in list(bpy.data.objects):
        if o.type!='MESH' or not o.vertex_groups or o.name.startswith('Rosto'): continue
        me=o.data; n=len(me.vertices); P=np.zeros(n*3); me.vertices.foreach_get('co',P); P=P.reshape(-1,3); N=campo(P,CAPA.get(o.name,False))
        if o.name=='Cavalo_Corpo':      # cavalinhos do ombro: inteiros, só menores (senão achatam)
            R=pecas(me)
            for r in np.unique(R):
                m=R==r; c=P[m].mean(0)
                if m.sum()>250 and abs(c[0])>.2 and c[2]>1.56: b=np.array((c[0],c[1],P[m][:,2].min())); N[m]=campo(b[None])[0]+(P[m]-b)*.78+np.array((0,0,.004)); print('cavalinho',m.sum())
        if o.name=='Lobo_Corpo':        # aljava e flechas: rígidas, só encostam nas costas mais finas
            R=pecas(me); m=np.zeros(n,bool)
            for r in np.unique(R):
                q=R==r
                if P[q][:,1].min()>.16 and P[q][:,2].min()>1.0: m|=q
            b=np.array((.045,.215,1.33)); N[m]=campo(b[None],CAPA[o.name])[0]+(P[m]-b)*.94; print('aljava',m.sum())
        if me.shape_keys:
            for kb in me.shape_keys.key_blocks: Q=np.zeros(n*3); kb.data.foreach_get('co',Q); kb.data.foreach_set('co',(N+(Q.reshape(-1,3)-P)).ravel())
        me.vertices.foreach_set('co',N.ravel()); me.update(); print('AFINOU',o.name,round(float(np.abs(N-P).max()),3))
    bpy.context.view_layer.update()
