from base import *
import numpy as np, bmesh
from mathutils.bvhtree import BVHTree
rng=np.random.default_rng(7)
MATS=['metal','borda','couro','marrom','bronze','tecido','prata','lobo','pelo','preto','olho','osso']
CORV={'metal':(.13,.135,.15),'borda':(.33,.34,.37),'couro':(.035,.032,.034),'marrom':(.13,.07,.04),'bronze':(.28,.19,.11),'tecido':(.03,.031,.038),'prata':(.5,.5,.53),'lobo':(.05,.052,.062),'pelo':(.035,.037,.048),'preto':(.004,.004,.005),'olho':(1,.12,.0),'osso':(.6,.55,.45)}
M={}
for m in MATS:
    x=bpy.data.materials.new(m); x.use_nodes=True; p=x.node_tree.nodes['Principled BSDF']; p.inputs['Base Color'].default_value=(*CORV[m],1)
    p.inputs['Metallic'].default_value={'metal':.8,'borda':.9,'bronze':.8,'prata':.9}.get(m,0); p.inputs['Roughness'].default_value={'metal':.38,'borda':.3,'prata':.3,'bronze':.4,'couro':.6,'marrom':.55}.get(m,.85)
    if m=='olho': p.inputs['Emission Color'].default_value=(1,.09,.0,1); p.inputs['Emission Strength'].default_value=1.6
    M[m]=x
# ---------- base do jogo
n=imp('herois/A1.gltf'); ARMO=[o for o in n if o.type=='ARMATURE'][0]; ARMO.name='Armature'
N={o.name:o for o in n if o.type=='MESH'}
bpy.context.view_layer.update()
def dados(o):
    mw=o.matrix_world; v=np.array([mw@x.co for x in o.data.vertices]); f=[tuple(p.vertices) for p in o.data.polygons]
    nm=[g.name for g in o.vertex_groups]; w=[{nm[g.group]:g.weight for g in x.groups if g.weight>.01} for x in o.data.vertices]; return v,f,w
TUN=dados(N['Tunica']); CAL=dados(N['Calca']); PELE=dados(N['SuperHero_Male']); BOT=dados(N['Botas'])
J={b.name:np.array(ARMO.matrix_world@b.head_local) for b in ARMO.data.bones}
for o in N.values(): bpy.data.objects.remove(o)
PECAS=[]   # (nome,obj,lado) lado: 'C' centro, 'L' esquerda (espelha depois)
def malha(nome,v,f,mats,w,uv=None,lado='C',liso=True,fmat=None):
    me=bpy.data.meshes.new(nome); me.from_pydata([tuple(x) for x in v],[],f); o=bpy.data.objects.new(nome,me); bpy.context.scene.collection.objects.link(o)
    for m in mats: me.materials.append(M[m])
    if fmat is not None: me.polygons.foreach_set('material_index',fmat)
    me.polygons.foreach_set('use_smooth',[liso]*len(f))
    l=me.uv_layers.new(name='UV')
    if uv is not None:
        for p in me.polygons:
            for li in p.loop_indices: l.data[li].uv=uv[me.loops[li].vertex_index]
    g={}
    if isinstance(w,str): w=[{w:1.0}]*len(v)
    if callable(w): w=[w(x) for x in v]
    for i,d in enumerate(w):
        for k,x in d.items():
            if k not in g: g[k]=o.vertex_groups.new(name=k)
            g[k].add([i],x,'REPLACE')
    o['uvok']=uv is not None; PECAS.append((nome,o,lado)); return o
def recorta(D,cond):
    v,f,w=D; k=[c for c in f if all(cond(v[i]) for i in c)]; us=sorted({i for c in k for i in c}); mp={a:b for b,a in enumerate(us)}
    return v[us],[tuple(mp[i] for i in c) for c in k],[w[i] for i in us]
# ---------- superfícies em volta de um eixo
class Eixo:
    def __init__(s,D,A,d,frente,t0,t1,rmax,cond=None,passo=5,nt=60,suave=2):
        s.A=np.array(A,float); s.d=np.array(d,float); s.f=np.array(frente,float); s.l=np.cross(s.f,s.d) ; s.t0,s.t1=t0,t1
        if cond: D=recorta(D,cond)
        bv=BVHTree.FromPolygons([tuple(x) for x in D[0]],D[1]); na=360//passo; s.na=na; s.nt=nt; T=np.full((na,nt),np.nan)
        for i in range(na):
            a=math.radians(i*passo); dr=math.cos(a)*s.f+math.sin(a)*s.l
            for j in range(nt):
                o=s.A+s.d*(t0+(t1-t0)*j/(nt-1)); r=bv.ray_cast(V(o+dr*rmax),V(-dr),rmax)
                if r[0] is not None: T[i,j]=rmax-r[3]
        md=np.nanmedian(T,0); md=np.where(np.isnan(md),np.nanmedian(T),md); T=np.where(np.isnan(T),md[None],T)
        for _ in range(suave):
            T=(np.roll(T,1,0)+np.roll(T,-1,0)+2*T)/4; Q=np.pad(T,((0,0),(1,1)),'edge'); T=(Q[:,2:]+Q[:,:-2]+2*T)/4
        s.T=T
    def r(s,ang,t):
        x=(ang%360)/360*s.na; y=np.clip((t-s.t0)/(s.t1-s.t0)*(s.nt-1),0,s.nt-1.001); i=int(x)%s.na; k=(i+1)%s.na; j=int(y); fx=x-int(x); fy=y-j; T=s.T
        return (T[i,j]*(1-fx)+T[k,j]*fx)*(1-fy)+(T[i,j+1]*(1-fx)+T[k,j+1]*fx)*fy
    def p(s,ang,t,off=0,r=None):
        a=math.radians(ang); return s.A+s.d*t+(math.cos(a)*s.f+math.sin(a)*s.l)*((s.r(ang,t) if r is None else r)+off)
def placa(nome,ax,a0,a1,topo,base,off,osso,lado='C',nu=9,nv=4,mats=('metal','borda'),esp=.008,borda=.09,relevo=.003,quilha=0,extra=None,bv=None):
    """placa curva sobre o corpo; topo/base: função de s(-1..1) -> t; off(s,v) em metros"""
    e=borda; e2=bv if bv is not None else borda; us=[0,e]+list(np.linspace(e,1-e,nu)[1:-1])+[1-e,1]; vs=[0,e2]+list(np.linspace(e2,1-e2,nv)[1:-1])+[1-e2,1]
    U,W=len(us),len(vs); v=[];uv=[]; fm=[]; f=[]
    am=(a0+a1)/2
    for j,q in enumerate(vs):
        for i,u in enumerate(us):
            s=2*u-1; t=topo(s)*(1-q)+base(s)*q; a=a0+(a1-a0)*u; bd=i in(0,U-1) or j in(0,W-1)
            o=off(s,q)+(relevo if (bd or i in(1,U-2) or j in(1,W-2)) else 0)+quilha*(1-abs(s))
            P=ax.p(a,t,o); 
            if extra: P=extra(P,s,q)
            v.append(P); uv.append((math.radians(a-am)*max(ax.r(a,t),.03),-t))
    for j in range(W-1):
        for i in range(U-1):
            f.append((j*U+i,j*U+i+1,(j+1)*U+i+1,(j+1)*U+i)); fm.append(1 if (i in(0,U-2) or j in(0,W-2)) else 0)
    # aba de espessura para dentro
    anel=[i for i in range(U)]+[j*U+U-1 for j in range(1,W)]+[(W-1)*U+i for i in range(U-2,-1,-1)]+[j*U for j in range(W-2,0,-1)]
    c0=len(v); C=ax.A+ax.d*np.mean([topo(0),base(0)])
    for k in anel:
        P=np.array(v[k]); t=(P-ax.A)@ax.d; dr=P-(ax.A+ax.d*t); dr/=np.linalg.norm(dr)+1e-9; cc=np.mean(v[:U*W],0); q=cc-P; q-=dr*(q@dr); q/=np.linalg.norm(q)+1e-9
        v.append(P-dr*esp+q*.002); uv.append((uv[k][0]*1.0+np.sign(uv[k][0])*.006,uv[k][1]))
    L=len(anel)
    for k in range(L): f.append((anel[(k+1)%L],anel[k],c0+k,c0+(k+1)%L)); fm.append(1)
    return malha(nome,v,f,list(mats),osso if not callable(osso) else [osso(x) for x in v],uv,lado,True,fm)
def tubo(nome,pts,raios,mat,osso,lado='C',seg=8,fecha=True,achat=(1,1),up=(0,0,1)):
    pts=[np.array(p,float) for p in pts]; n=len(pts); v=[];uv=[];f=[]; L=0
    for i,p in enumerate(pts):
        d=pts[min(i+1,n-1)]-pts[max(i-1,0)]; d/=np.linalg.norm(d); a=np.cross(d,up); 
        if np.linalg.norm(a)<1e-3: a=np.cross(d,(1,0,0))
        a/=np.linalg.norm(a); b=np.cross(a,d); r=raios[i] if hasattr(raios,'__len__') else raios
        if i: L+=np.linalg.norm(p-pts[i-1])
        for k in range(seg+1): t=2*math.pi*k/seg; v.append(p+a*math.cos(t)*r*achat[0]+b*math.sin(t)*r*achat[1]); uv.append((k/seg*2*math.pi*max(np.max(raios),.004),L))
    S=seg+1
    for i in range(n-1):
        for k in range(seg): f.append((i*S+k,i*S+k+1,(i+1)*S+k+1,(i+1)*S+k))
    if fecha:
        for i,inv in((0,1),(n-1,0)):
            c=len(v); v.append(pts[i]); uv.append((0,uv[i*S][1]))
            for k in range(seg): f.append((c,i*S+k+1,i*S+k) if inv else (c,i*S+k,i*S+k+1))
    return malha(nome,v,f,[mat],osso,uv,lado)
def pesoperto(D,k=4):
    from mathutils.kdtree import KDTree
    kd=KDTree(len(D[0])); [kd.insert(V(x),i) for i,x in enumerate(D[0])]; kd.balance()
    def g(P):
        r={}; S=0
        for c,i,d in kd.find_n(V(P),k):
            q=1/(d+.01); S+=q
            for b,x in D[2][i].items(): r[b]=r.get(b,0)+q*x
        r={b:x/S for b,x in r.items() if x/S>.02}; r=dict(sorted(r.items(),key=lambda z:-z[1])[:4]); s=sum(r.values()); return {b:x/s for b,x in r.items()}
    return g
