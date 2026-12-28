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
tubo('pescoco',[(0,.045,1.44),(0,.035,1.48),(0,.022,1.52),(0,.020,1.572)],[.088,.078,.069,.064],'tecido',lambda P:{'neck_01':1.0} if P[2]>1.47 else {'spine_03':1.0},seg=14,up=(1,0,0))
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

# ---- peito: couraça facetada, gorjal, broches
placa('peitoral',TO,-68,68,lambda s:1.478-.050*a_(s)**.7,lambda s:1.255-.050*a_(s),lambda s,v:.020+.014*math.sin(math.pi*v),PT,nu=13,nv=6,quilha=.016,borda=.05)
placa('peitoral2',TO,-46,46,lambda s:1.425-.035*a_(s),lambda s:1.30-.075*a_(s),lambda s,v:.029+.014*math.sin(math.pi*v),PT,nu=9,nv=5,quilha=.016,borda=.07)
for k in range(4):
    t=1.262-.060*k; w=56-3*k
    placa('abd%d'%k,TO,-w,w,lambda s,t=t:t-.02*a_(s),lambda s,t=t:t-.083-.045*a_(s),lambda s,v,k=k:.015-.001*k+.008*v,PT,nu=9,nv=2,quilha=.010,borda=.05,bv=.16)
for q in(-1,1): placa('flanco%d'%q,TO,min(q*50,q*108),max(q*50,q*108),lambda s:1.27,lambda s:.98,lambda s,v:.008,PT,nu=5,nv=6,mats=('tecido','tecido'),borda=.08,bv=.03)
placa('costas',TO,104,256,lambda s:1.46,lambda s:.98,lambda s,v:.010,PT,nu=9,nv=7,mats=('metal','borda'),borda=.05,bv=.03)
def bo(nome,c,r,n,lado='C',osso='spine_03'):
    n=np.array(n,float); n/=np.linalg.norm(n); a=np.cross(n,(0,0,1)); a/=np.linalg.norm(a); b=np.cross(a,n); c=np.array(c)
    bola(nome,c,r,'prata',osso,n=tuple(n),lado=lado,seg=18,ach=.30)
    tubo(nome+'a',[c+(a*math.cos(t)+b*math.sin(t))*r for t in np.linspace(0,2*math.pi,19)],.0055,'borda',osso,lado,seg=6,fecha=False,up=tuple(n))
    for k in range(6):   # floco de neve em relevo
        t=k*math.pi/3; d=a*math.cos(t)+b*math.sin(t); tubo(nome+'f',[c+n*r*.30,c+d*r*.45+n*r*.29,c+d*r*.85+n*r*.17],[.0042,.0034,.0016],'borda',osso,lado,seg=5)
bo('broche',TO.p(43,1.437,.052),.046,(.55,-1,.16),'L')
# ---- cinto com rebites e placa com cabeça de urso
fita('cinto',TO,[(-180,1.0),(-90,1.0),(0,.99),(90,1.0),(180,1.0)],.056,.010,'marrom','pelvis',.028,n=28)
for a in range(-160,170,20):
    if abs(a)>25: P=TO.p(a,1.0-.01*(1-abs(a)/180),.036); d=P-np.array((0,.03,P[2])); bola('rebite',P,.0085,'borda','pelvis',n=tuple(d/np.linalg.norm(d)),seg=7,an=2)
def saia(P):
    k=float(np.clip((.95-P[2])/.3,0,1))*.8; e=float(np.clip(P[0]/.12*.5+.5,0,1)); return {b:x for b,x in{'pelvis':1-k,'thigh_l':k*e,'thigh_r':k*(1-e)}.items() if x>.01}
QU=Eixo(junta(CAL,recorta(TUN,lambda p:abs(p[0])<.24)),(0,.03,0),(0,0,1),(0,-1,0),.80,1.02,.5)
zf=[1.045,1.035,1.0,.95,.90,.865]; wf=[.036,.062,.066,.060,.040,.004]
v=[];uv=[];f=[];fm=[]
for z,w in zip(zf,wf):
    for u,o in((-1,0),(-.86,.010),(-.80,.004),(0,.012),(.80,.004),(.86,.010),(1,0)): c=(TO if z>.98 else QU).p(0,max(z,.90),.050); v.append((w*u,c[1]-o+.10*(w*u)**2*8,z)); uv.append((w*u,z))
for j in range(5):
    for i in range(6): f.append((j*7+i,(j+1)*7+i,(j+1)*7+i+1,j*7+i+1)); fm.append(1 if i in(0,1,4,5) or j==0 or j==4 else 0)
malha('fivela',v,f,['metal','borda'],saia,uv,'C',True,fm)
# ---- saia: malha de aço, tiras de couro cravejado com pontas de metal, placas do quadril
placa('tabardo',QU,-31,31,lambda s:.97,lambda s:.70,lambda s,v:.022+.012*v,saia,nu=9,nv=5,mats=('tecido','tecido'),borda=.04,relevo=.0,bv=.03)
for k in range(-2,3):
    c=k*8.6; placa('tira%d'%k,QU,c-3.9,c+3.9,lambda s:.93,lambda s,k=k:.625-.015*(2-abs(k)),lambda s,v:.030+.016*v,saia,nu=3,nv=6,mats=('marrom','couro'),borda=.12,bv=.02,relevo=.002)
    zb=.625-.015*(2-abs(k)); placa('ponta%d'%k,QU,c-4.4,c+4.4,lambda s,zb=zb:zb+.012,lambda s,zb=zb:zb-.012-.040*a_(s),lambda s,v:.052,saia,nu=3,nv=2,mats=('borda','borda'),borda=.1,quilha=.006)
    for z in np.arange(.66,.90,.034): bola('cravo',QU.p(c,z,.034+.016*(.93-z)/.31),.0062,'borda',saia,seg=6,an=2)
placa('saiatras',QU,112,248,lambda s:.97,lambda s:.74,lambda s,v:.014+.02*v,saia,nu=13,nv=4,mats=('tecido','tecido'),borda=.04,bv=.03)
def quad(P): return {'pelvis':.45,'thigh_l':.55}
for k,(t0,t1,o) in enumerate(((.972,.865,.040),(.895,.775,.038),(.81,.665,.035))):
    placa('tasset%d'%k,QU,24+3*k,122-5*k,lambda s,t=t0:t,lambda s,t=t1:t-.035*(1-abs(s*.7+.2)),lambda s,v,o=o,k=k:o+.02*v+.004*(2-k),quad,'L',nu=8,nv=2,borda=.05,bv=.10,quilha=.008)
# ---- braços
for k in range(4):
    t=.250+.048*k; placa('lame%d'%k,AR,-100,100,lambda s,t=t:t,lambda s,t=t:t+.064+.014*a_(s),lambda s,v,k=k:.020+.013*v-.002*k,'upperarm_l','L',nu=8,nv=2,borda=.05,bv=.14)
XC=J['lowerarm_l'][0]; XM=J['hand_l'][0]
fita('corr_b',AR,[(a,.445) for a in(-180,-90,0,90,180)],.026,.007,'marrom','upperarm_l',.010,'L',n=16)
placa('avambraco',AR,-178,178,lambda s:XC+.060-.03*a_(s)**1.3,lambda s:XM-.035,lambda s,v:.012+.014*(1-v)**2.2,'lowerarm_l','L',nu=16,nv=6,borda=.03,bv=.05,quilha=.004)
placa('avambraco2',AR,-52,52,lambda s:XC+.085-.03*a_(s),lambda s:XM-.050+.02*a_(s),lambda s,v:.022+.004*math.sin(math.pi*v),'lowerarm_l','L',nu=7,nv=5,borda=.07,bv=.06,quilha=.006)
placa('punho',AR,-178,178,lambda s:XM-.05,lambda s:XM+.012+.012*a_(s),lambda s,v:.013+.010*v,'lowerarm_l','L',nu=14,nv=2,borda=.03,bv=.18)
# ---- pernas
KN=J['calf_l'][2]
placa('coxa',PE,-88,88,lambda s:.80,lambda s:KN+.085+.03*a_(s),lambda s,v:.014+.006*v,'thigh_l','L',nu=10,nv=4,quilha=.008,borda=.05,bv=.06)
fita('corr_c',PE,[(a,.665) for a in(80,130,180,230,280)],.026,.007,'marrom','thigh_l',.010,'L',n=10)
def joelho(P): 
    k=float(np.clip((P[2]-(KN-.02))/.10,0,1))*.75; return {'thigh_l':k,'calf_l':1-k} if k>.01 else {'calf_l':1.0}
placa('joelheira',PE,-84,84,lambda s:KN+.075+.060*a_(s),lambda s:KN-.035-.040*a_(s),lambda s,v:.016+.026*math.sin(math.pi*min(1,v*1.05)),joelho,'L',nu=9,nv=5,quilha=.014,borda=.08)
placa('greva',PE,-112,112,lambda s:KN-.075,lambda s:.105+.02*abs(s),lambda s,v:.013+.006*v,'calf_l','L',nu=11,nv=7,quilha=.014,borda=.05,bv=.04)
placa('canela',PE,-40,40,lambda s:KN-.11,lambda s:.17-.03*a_(s),lambda s,v:.022+.004*v,'calf_l','L',nu=5,nv=5,quilha=.012,borda=.09,bv=.05)
for t in(.40,.33,.26,.19): fita('correia%d'%(t*100),PE,[(104,t),(180,t+.006),(256,t)],.026,.006,'marrom','calf_l',.007,'L',n=8)
for k in range(5):
    t=-.045+.036*k; placa('escarpe%d'%k,FO,-88,88,lambda s,t=t:t-.004,lambda s,t=t:t+.046+(.012 if k<4 else .02)*a_(s),lambda s,v,k=k:.010+.004*v,'foot_l' if k<3 else 'ball_l','L',nu=7,nv=2,borda=.05,bv=.14,quilha=.003)
placa('biqueira',FO,-88,88,lambda s:.098,lambda s:.158,lambda s,v:.013-.075*max(0,v-.25)**2.2,'ball_l','L',nu=7,nv=4,borda=.05,bv=.06)
placa('tornozelo',PE,-95,95,lambda s:.165,lambda s:.10-.015*a_(s),lambda s,v:.016+.012*v,'foot_l','L',nu=9,nv=2,borda=.05,bv=.14)
# ---- cabeça de urso (pets/urso.glb): máscara que cobre a cabeça
w=imp('pets/urso.glb'); wa=[o for o in w if o.type=='ARMATURE'][0]; wa.animation_data_clear()
for b in wa.pose.bones: b.matrix_basis.identity()
bpy.context.view_layer.update(); jb=[b for b in wa.pose.bones if b.name.startswith('RigJaw')][0]; jw=wa.matrix_world@jb.matrix; pv=jw.translation.copy()
jb.matrix=wa.matrix_world.inverted()@(mathutils.Matrix.Translation(pv)@mathutils.Matrix.Rotation(math.radians(float(os.environ.get('ABRE','-18'))),4,'X')@mathutils.Matrix.Translation(-pv)@jw); bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get()
ESC=np.array((.55,.62,.55)); PIV=np.array((0,-1.29,1.255)); CAB=np.array((0,-.138,1.692)); HB={}
for o in w:
    if o.type!='MESH' or o.name.startswith(('Ico','Object_8')): continue
    me=o.evaluated_get(dg).to_mesh(); vs=np.array([o.matrix_world@x.co for x in me.vertices]); ul=me.uv_layers.active.data; v=[];uv=[];f=[];mp={}
    for p in me.polygons:
        if vs[list(p.vertices)][:,1].max()>-.90: continue
        c=[]
        for li,i in zip(p.loop_indices,p.vertices):
            k=(i,tuple(round(x,5) for x in ul[li].uv))
            if k not in mp: mp[k]=len(v); v.append(vs[i]-PIV); uv.append(tuple(ul[li].uv))
            c.append(mp[k])
        f.append(tuple(c))
    HB[o.name]=(np.array(v),f,uv,[n_.image for n_ in o.data.materials[0].node_tree.nodes if n_.type=='TEX_IMAGE']); print(o.name,len(v),len(f),np.array(v).min(0),np.array(v).max(0))
for o in w: bpy.data.objects.remove(o)
hv,hf,huv,him=HB['Object_9']
for s_ in(-1,1):
    k_=[i for i,p_ in enumerate(hv) if p_[0]*s_>.10 and p_[2]>.165]; b_=hv[k_][hv[k_][:,2]<.20].mean(0)
    for i in k_: hv[i]=b_+(hv[i]-b_)*np.array((.80,.9,.78)); ov,of,ouv,oim=HB['Object_10']
def cab(nome,c,e,osso,giro=0,lado='C'):
    k=np.array(e)*np.array((1,1,1)); q=malha(nome,hv*k+np.array(c),hf,['urso'],osso,huv,lado); a=malha(nome+'_o',ov*k*np.array((1,1.0,1))+np.array(c),of,['olho'],osso,ouv,lado); return q,a
# ---- capacete de aço aberto: aparece o rosto do próprio herói
from elmo import grade,espelhado
class EixoC(Eixo):   # eixo com raio por função r(ang,t)
    def __init__(s,A,d,frente,fr): s.A=np.array(A,float); s.d=np.array(d,float); s.f=np.array(frente,float); s.l=np.cross(s.f,s.d); s.fr=fr
    def r(s,ang,t): return s.fr(ang,t)
def folha3(nome,P,Nn,larg,mat,osso,lado='C',quilha=.35):
    P=[np.array(p,float) for p in P]; n=len(P); v=[];uv=[];f=[];L=0
    for i,p in enumerate(P):
        d=P[min(i+1,n-1)]-P[max(i-1,0)]; d/=np.linalg.norm(d)+1e-9; nn=np.array(Nn[i] if hasattr(Nn[0],'__len__') else Nn,float); nn=nn-d*(nn@d); nn/=np.linalg.norm(nn)+1e-9; b=np.cross(d,nn); w=larg[i]/2; L+=np.linalg.norm(p-P[i-1]) if i else 0
        for s,h in((-1,0),(0,quilha),(1,0),(0,-quilha*.6)): v.append(p+b*s*w+nn*h*w); uv.append((s*w if h>=0 else .5*w,L))
    for i in range(n-1):
        for k in range(4): f.append((i*4+k,i*4+(k+1)%4,(i+1)*4+(k+1)%4,(i+1)*4+k))
    return malha(nome,v,f,[mat],osso,uv,lado,False)
HC=np.array((0,.012,0)); ZB=1.725; ZT=1.880; FR=('metal','borda')
def relmo(a,t):
    c,s=math.cos(math.radians(a)),math.sin(math.radians(a)); r=1/math.sqrt((c/(.130 if c>0 else .134))**2+(s/.106)**2)
    if t>ZB: return max(.004,r*math.sqrt(max(0,1-((t-ZB)/(ZT-ZB))**2.3)))
    return r*(1-.07*((ZB-t)/.18)**1.5)
EC=EixoC(HC,(0,0,1),(0,-1,0),relmo)
for s in(-1,1): placa('cupula%d'%s,EC,min(0,s*180),max(0,s*180),lambda q:ZT-.0005,lambda q:1.757,lambda q,v:.002+.004*v,'Head',nu=14,nv=7,mats=FR,borda=.02,bv=.04,relevo=.0015,esp=.004)
for k,(t0,t1,o) in enumerate(((1.620,1.545,.004),(1.685,1.605,.010),(1.768,1.670,.015))): placa('nuca%d'%k,EC,86,274,lambda s,t=t0:t,lambda s,t=t1:t-.010*a_(s),lambda s,v,o=o:o+.016*v**2,'Head',nu=13,nv=2,mats=FR,borda=.03,bv=.12)
placa('bochecha',EC,25,98,lambda s:1.734+.014*(s+1)/2,lambda s:1.525+.045*((s+1)/2)**.8,lambda s,v:.008+.004*math.sin(math.pi*v)-.004*max(0,-s)*v,'Head','L',nu=8,nv=6,borda=.07,bv=.05,mats=FR,extra=lambda P,s,v:np.array(P)+np.array((-.012*max(0,-s)*max(0,v-.35),0,0)))
placa('bochecha2',EC,42,92,lambda s:1.706+.010*(s+1)/2,lambda s:1.565+.035*((s+1)/2),lambda s,v:.017+.004*math.sin(math.pi*v),'Head','L',nu=6,nv=4,borda=.08,bv=.07,mats=FR)
placa('testa',EC,-88,88,lambda s:1.808-.020*abs(s),lambda s:1.745-.036*max(0,1-abs(s)/.09)-.006*math.sin(math.pi*min(1,abs(s)/.45)),lambda s,v:.010+.006*v,'Head',nu=25,nv=3,borda=.014,bv=.10,mats=('metal','borda'))
for a in(34,50,66): bola('cravo_e',EC.p(a,1.777,.017),.0075,'borda','Head',n=(math.sin(math.radians(a)),-math.cos(math.radians(a)),.1),lado='L',seg=7,an=2)
# trilho no alto e medalhão do urso na testa
folha3('trilho_e',[EC.p(0,z,.006) for z in(1.80,1.835,1.862)]+[(0,-.03,1.892),(0,.03,1.893),(0,.085,1.868),(0,.125,1.815),(0,.146,1.750)],[(0,-1,z) for z in(.2,.6,1.4)]+[(0,0,1),(0,.2,1),(0,1,1),(0,1,.4),(0,1,.1)],[.016,.030,.034,.034,.034,.032,.028,.016],'borda','Head',quilha=.7)
c=EC.p(0,1.798,.018); bola('medalha',c,.036,'metal','Head',n=(0,-1,.18),seg=16,an=3,ach=.25); n_=np.array((0,-1,.18)); n_/=np.linalg.norm(n_); e2=np.cross((1,0,0),n_)
tubo('medalha_a',[c+(np.array((1,0,0))*math.cos(t)+e2*math.sin(t))*.036 for t in np.linspace(0,2*math.pi,19)],.0050,'borda','Head',seg=6,fecha=False,up=tuple(n_))
cab('cab_elmo',(0,c[1]-.028,1.796),np.array((.115,.095,.115)),'Head')
# lâminas de gelo nas têmporas, como as da lança
for k,(a,z,L,g) in enumerate(((72,1.772,.185,40),(80,1.742,.160,20),(88,1.712,.125,2))):
    g=math.radians(g); P=EC.p(a,z,.018); d=np.array((.22,math.cos(g),math.sin(g))); d/=np.linalg.norm(d); folha3('gelo_e%d'%k,[P-d*.018,P+d*L*.12,P+d*L*.40,P+d*L*.75,P+d*L],(1,-.2,0),[.014,.036,.044,.026,.001],'lamina','Head','L',quilha=.30)
bola('rebite_e',EC.p(78,1.742,.018),.020,'prata','Head',n=(1,-.25,0),lado='L',seg=12,an=3)
cf=TO.p(0,.985,.050); cab('cab_fivela',(0,cf[1]-.034,.985),np.array((.150,.110,.150)),'pelvis')
# ---------- pelo em tiras
PV=[];PF=[];PU=[];PW=[];PN=[]
def mecha(P,n,c,L,larg,w,lev=.35,seg=2):
    n=np.array(n,float);n/=np.linalg.norm(n); c=np.array(c,float); c-=n*(c@n); c/=np.linalg.norm(c)+1e-9; c=c+rng.normal(0,.16,3); c/=np.linalg.norm(c)
    b=np.cross(c,n)+n*rng.uniform(-.35,.35); b/=np.linalg.norm(b); k=len(PV); q=rng.integers(4); fl=rng.random()<.5
    for i in range(seg+1):
        t=i/seg; p=np.array(P)-n*.004+c*L*t+n*L*lev*(t-.62*t*t)*1.5; 
        for s in(-1,1): PV.append(p+b*s*larg/2*(1-.25*t)); PU.append(((q+(.02 if (s<0)!=fl else .98))/4,1-t)); PW.append(w); PN.append(tuple(n*.8+c*.25+b*s*.35))
    for i in range(seg): PF.append((k+2*i,k+2*i+1,k+2*i+3,k+2*i+2))
def planta(D,dirf,dens,L,larg,lev=.35,filtro=None,seg=2):
    v,f,w=D; n=normais(D); A=[]
    T=[(c[0],c[i],c[i+1]) for c in f for i in range(1,len(c)-1)]
    for a,b,c in T: A.append(np.linalg.norm(np.cross(v[b]-v[a],v[c]-v[a]))/2)
    A=np.array(A); N=int(A.sum()*dens)
    for k in rng.choice(len(T),N,p=A/A.sum()):
        a,b,c=T[k]; r=rng.random(2); r=r if r.sum()<1 else 1-r; q=np.array([1-r.sum(),r[0],r[1]]); P=q[0]*v[a]+q[1]*v[b]+q[2]*v[c]; 
        if filtro and not filtro(P): continue
        nn=q[0]*n[a]+q[1]*n[b]+q[2]*n[c]; ww={}
        for z,i in zip(q,(a,b,c)):
            for g,x in w[i].items(): ww[g]=ww.get(g,0)+z*x
        ww=dict(sorted(ww.items(),key=lambda z:-z[1])[:4]); s=sum(ww.values()); ww={g:x/s for g,x in ww.items()}
        l=L(P) if callable(L) else L; mecha(P,nn,dirf(P),l*rng.uniform(.75,1.25),larg*rng.uniform(.8,1.2),ww,lev,seg)
# manto nos ombros: casca do próprio corpo, inchada
def manto(p):
    x=abs(p[0]); 
    if x>.305: return False
    if p[1]<.03: return p[2]>(1.40 if x>.12 else 9) if x<.22 else p[2]>1.405
    return p[2]>(1.30 if x<.22 else 1.41)
MA=incha(recorta(TUN,manto),.030); malha('manto',*MA[:2],['pelo'],MA[2])
def dm(P):
    x=P[0]; s=np.sign(x) if abs(x)>.01 else 0
    if abs(x)>.19: return (s*1.0,-.15*np.sign(.06-P[1]),-.1)
    return (s*.55,-.25 if P[1]<.03 else .3,-1.0)
planta(MA,dm,3400,lambda P:.125,.058,.40)
# pelame das costas (capa de lobo até o joelho)
def larg(z): return np.interp(z,[.34,.42,.55,.75,.95,1.10,1.30,1.47],[.012,.065,.125,.165,.165,.165,.195,.205])
def costas(x,z):
    zc=max(z,.90); ang=180+math.degrees(math.atan2(x,.17)); y=max((TO if zc>1.0 else QU).p(ang,min(zc,1.48))[1],.12)+ .038
    return y+np.interp(z,[.4,.7,.95,1.25,1.40,1.47],[.075,.075,.055,.045,.025,-.005])
def wp(z,x):
    pts=[(1.42,'spine_03'),(1.24,'spine_02'),(1.10,'spine_01'),(.96,'pelvis')]
    if z>=1.42: return {'spine_03':1.0}
    if z>.96:
        for (a,A),(b,B) in zip(pts,pts[1:]):
            if z>=b: k=(z-b)/(a-b); return {A:k,B:1-k}
    k=float(np.clip((.90-z)/.35,0,1))*.5; return {'pelvis':1-k,'thigh_l':k/2,'thigh_r':k/2} if k>.01 else {'pelvis':1.0}
v=[];f=[];wv=[];Z=np.linspace(1.47,.36,22);X=np.linspace(-1,1,9)
for z in Z:
    for s in X: x=s*larg(z); v.append((x,costas(x,z)-.02*abs(s)**3,z)); wv.append(wp(z,x))
for j in range(21):
    for i in range(8): f.append((j*9+i,j*9+i+1,(j+1)*9+i+1,(j+1)*9+i)[::1])
PL=(np.array(v),f,wv); 
if normais(PL)[100][1]<0: PL=(PL[0],[c[::-1] for c in PL[1]],PL[2])
malha('pelame',*PL[:2],['pelo'],PL[2])
planta(PL,lambda P:(P[0]*1.2,.05,-1),3300,lambda P:.155,.060,.24)
for s in(-1,1):
    for z in np.linspace(1.40,.40,38): x=s*larg(z)*.96; mecha((x,costas(x,z)-.015,z),(s*.7,.7,0),(s*.35,0,-1),.12*rng.uniform(.8,1.2),.05,wp(z,x),.2)
# crina branca: sai do alto do capacete e desce pela nuca até o manto
v=[];f=[];wv=[];TR=[(-.045,1.888),(.000,1.898),(.050,1.892),(.100,1.856),(.138,1.795),(.158,1.725),(.172,1.650),(.184,1.560),(.192,1.470)]; LA_=[.008,.016,.022,.028,.036,.050,.075,.115,.160]
for (y,z),w in zip(TR,LA_):
    for s_ in(-1,-.5,0,.5,1): v.append((s_*w,y-.030*s_*s_*(w/.05)**.5,z-(.010*s_*s_ if z>1.8 else 0))); k=float(np.clip((1.70-z)/.20,0,1)); wv.append({b:x for b,x in{'Head':1-k,'neck_01':k*.4,'spine_03':k*.6}.items() if x>.01})
for j_ in range(len(TR)-1):
    for i_ in range(4): f.append((j_*5+i_,j_*5+i_+1,(j_+1)*5+i_+1,(j_+1)*5+i_))
JU=(np.array(v),f,wv)
if normais(JU)[22][1]<0: JU=(JU[0],[c[::-1] for c in f],wv)
malha('juba',*JU[:2],['pelo'],JU[2]); planta(JU,lambda P:(P[0]*3,1.0,.25) if P[2]>1.80 else (P[0]*1.5,.40,-1),9500,lambda P:.105 if P[2]>1.77 else .125,.044,.62)
# gola de pelo em volta do pescoço
v=[];f=[];wv=[];ng=19
for j_,(r,z) in enumerate(((.115,1.555),(.142,1.515),(.182,1.462))):
    for i_ in range(ng): a=math.radians(34+292*i_/(ng-1)); v.append((math.sin(a)*r*1.05,.035+.01*j_-math.cos(a)*r,z)); k=j_/2; wv.append({b:x for b,x in{'neck_01':1-k,'spine_03':k}.items() if x>.01})
for j_ in range(2):
    for i_ in range(ng-1): f.append((j_*ng+i_,j_*ng+i_+1,(j_+1)*ng+i_+1,(j_+1)*ng+i_))
GO=(np.array(v),f,wv)
if normais(GO)[ng+9][1]<0: GO=(GO[0],[c[::-1] for c in f],wv)
malha('gola',*GO[:2],['pelo'],GO[2]); planta(GO,lambda P:(P[0]*1.2,.15 if P[1]>.03 else -.25,-1),5200,.110,.050,.40)
OM=incha(recorta(TUN,lambda p:p[1]>.05 and .12<abs(p[0])<.30 and p[2]>1.34),.034); planta(OM,lambda P:(np.sign(P[0])*.5,.35,-1),4200,lambda P:.13,.058,.30)
# ---- barras de pelo (cotovelo, joelho, quadril) dos dois lados
def espelha(k,kf):
    n=len(PV)-k
    for i in range(k,k+n): p=np.array(PV[i])*(-1,1,1); PV.append(p); PU.append(PU[i]); PN.append(tuple(np.array(PN[i])*(-1,1,1))); PW.append({tr_(b):x for b,x in PW[i].items()})
    for q in list(PF[kf:]): PF.append(tuple(i+n for i in q)[::-1])
tr_=lambda s:s[:-2]+('_r' if s.endswith('_l') else '_l') if s.endswith(('_l','_r')) else s
def barra(ax,ts,a0,a1,off,L,passo,w,d,lev=.5,larg_=.030):
    k,kf=len(PV),len(PF)
    for t in ts:
        for a in np.arange(a0,a1,passo): a_2=a+rng.uniform(-2,2); tt=t(a_2) if callable(t) else t; P=ax.p(a_2,tt,off); c=ax.A+ax.d*tt; n=P-c; n/=np.linalg.norm(n); mecha(P,n,np.array(d,float),L*rng.uniform(.8,1.2),larg_,w if isinstance(w,dict) else w(P),lev)
    espelha(k,kf)
barra(AR,(XC+.005,XC+.022,XC+.040),0,360,.012,.062,15,{'lowerarm_l':1.0},(-1,0,-.12),.75)
barra(PE,(KN-.040,KN-.058,KN-.076),0,360,.014,.085,14,{'calf_l':1.0},(0,0,-1),.55)
barra(QU,(lambda a:.700-.02*(1-abs((a-73)/45)),lambda a:.685-.02*(1-abs((a-73)/45))),30,116,.030,.075,6,{'pelvis':.45,'thigh_l':.55},(0,0,-1),.25)
barra(PE,(.115,.128),95,265,.008,.055,14,{'foot_l':1.0},(0,.2,-1),.4)
PELOM=bpy.data.materials.new('pelo_tiras'); PELOM.use_nodes=True; nt=PELOM.node_tree; bs=nt.nodes['Principled BSDF']; ti=nt.nodes.new('ShaderNodeTexImage'); ti.image=bpy.data.images.load(os.path.abspath('pelo.png')); nt.links.new(ti.outputs[0],bs.inputs['Base Color'])
cr=nt.nodes.new('ShaderNodeMath'); cr.operation='GREATER_THAN'; cr.inputs[1].default_value=.5; nt.links.new(ti.outputs[1],cr.inputs[0]); nt.links.new(cr.outputs[0],bs.inputs['Alpha']); bs.inputs['Roughness'].default_value=.7
M['pelo_tiras']=PELOM; tr=malha('tiras',PV,PF,['pelo_tiras'],PW,PU); tr.data.normals_split_custom_set_from_vertices([V(x).normalized() for x in PN])
# ---------- armas: lança dupla de gelo (ponta em +Z, punho na origem) e escudo do urso (frente em -Y)
LA=[];ES=[]
def tira(L,o): PECAS.pop(); o.vertex_groups.clear(); L.append(o); return o
def lamina(z0,z1):
    s=1 if z1>z0 else -1; H=abs(z1-z0); pf=[(0,.020),(.03,.034),(.07,.086),(.095,.060),(.16,.036),(.24,.046),(.42,.066),(.58,.060),(.80,.034),(.93,.014),(1,.0008)]
    v=[];uv=[];f=[];fm=[]
    for lado_ in(-1,1):
        k=len(v)
        for t,h in pf:
            z=z0+s*H*t-(s*.030 if abs(t-.07)<.001 else 0); e=.013*min(1,(1-t)*3+.04)
            for x,y in((-h,0),(-h*.62,e*.75),(-h*.12,e*.72),(0,e*1.0),(h*.12,e*.72),(h*.62,e*.75),(h,0)): v.append((x,lado_*y,z)); uv.append((x+lado_*.2,z))
        for j in range(len(pf)-1):
            for i in range(6): c=(k+j*7+i,k+j*7+i+1,k+(j+1)*7+i+1,k+(j+1)*7+i); f.append(c if (lado_*s)<0 else c[::-1]); fm.append(1 if i in(0,5) else 0)
    tira(LA,malha('lamina',v,f,['lamina','borda'],'x',uv,'C',False,fm))
    for lado_ in(-1,1):   # runas de gelo
        for q in range(8):
            t=.20+.075*q; z=z0+s*H*t; h=np.interp(t,[p[0] for p in pf],[p[1] for p in pf])*.44; y=lado_*.0150; g=.0042; tr_1=[((-h,-.35),(h,.35)),((-h,.35),(h,-.1)),((0,-.5),(0,.5)),((-h,0),(0,.5)),((0,.5),(h,0))]; esc=[(0,2),(1,2),(3,4),(0,1),(2,3,4),(1,2),(2,3),(0,4)][q]
            for e_ in esc:
                (x0,a0),(x1,a1)=tr_1[e_]; p0=np.array((x0,z+a0*.030)); p1=np.array((x1,z+a1*.030)); d=p1-p0; d/=np.linalg.norm(d); n=np.array((-d[1],d[0]))*g/2
                c=[p0-n,p1-n,p1+n,p0+n]; f_=(0,1,2,3) if lado_<0 else (3,2,1,0); tira(LA,malha('runa',[(a[0],y,a[1]) for a in c],[f_],['gelo'],'x',[(0,0)]*4,'C',False))
lamina(1.06,1.64); lamina(-.20,-.70)
def anel(z,r,h,mat='borda'): tira(LA,tubo('anel',[(0,0,z-h),(0,0,z-h*.6),(0,0,z+h*.6),(0,0,z+h)],[r*.8,r,r,r*.8],mat,'x',seg=12,up=(0,1,0)))
tira(LA,tubo('haste',[(0,0,z) for z in np.linspace(-.21,1.07,12)],.0145,'marrom','x',seg=10,up=(0,1,0)))
for z0,z1 in((.86,1.08),(-.22,-.10)):
    tira(LA,tubo('luva_m',[(0,0,z) for z in np.linspace(z0,z1,5)],[.018,.020,.019,.021,.024],'metal','x',seg=12,up=(0,1,0)))
    for z in np.linspace(z0,z1,4): anel(z,.026,.010)
tira(LA,tubo('pega',[(0,0,z) for z in np.linspace(-.075,.085,9)],[.0165,.0180]*4+[.0165],'couro','x',seg=10,up=(0,1,0)))
R_=.335
def ey(r): return -.085*(1-(r/R_)**2)
v=[];uv=[];f=[];fm=[]; rs=[0,.10,.20,.27,.295,.300,.325,.335]; al=[0,0,0,0,0,.012,.014,.004]; NS=40
for tr in(0,1):
    for r,h in zip(rs,al):
        for k in range(NS): t=2*math.pi*k/NS; v.append((r*math.cos(t),ey(r)-(h if tr==0 else -.016),r*math.sin(t))); uv.append((r*math.cos(t)+tr*.8,r*math.sin(t)))
for tr in(0,1):
    b_=tr*len(rs)*NS
    for j in range(len(rs)-1):
        for k in range(NS):
            c=(b_+j*NS+k,b_+j*NS+(k+1)%NS,b_+(j+1)*NS+(k+1)%NS,b_+(j+1)*NS+k); c=c if tr==0 else c[::-1]
            f.append(c if j else (c[0],c[2],c[3])); fm.append((1 if j>=4 else 0) if tr==0 else 2)
kb=len(v)
for k in range(NS+1): t=2*math.pi*k/NS; v+=[(R_*math.cos(t),ey(R_)-.004,R_*math.sin(t)),(R_*math.cos(t),ey(R_)+.016,R_*math.sin(t))]; uv+=[(2+R_*t,0),(2+R_*t,.02)]
for k in range(NS): q=kb+2*k; f.append((q,q+1,q+3,q+2)); fm.append(1)
tira(ES,malha('escudo',v,f,['metal','borda','couro'],'x',uv,'C',True,fm))
def disco(nome,pts,mat,off,ql=.010):   # losango em relevo sobre o escudo: ponta, lados, base
    c=np.mean(pts,0); P=[(x,ey(min(R_,math.hypot(x,z)))-off*.3,z) for x,z in pts]+[(c[0],ey(min(R_,math.hypot(*c)))-off-ql,c[1])]; n=len(pts); F=[(i,(i+1)%n,n) for i in range(n)]
    a=np.cross(np.array(P[1])-P[0],np.array(P[n])-P[0]); F=F if a[1]<0 else [q[::-1] for q in F]; tira(ES,malha(nome,P,F,[mat],'x',[(p[0],p[2]) for p in P],'C',False))
for k in range(8):   # estrela de gelo: 4 pontas grandes e 4 pequenas
    t=math.pi/2+k*math.pi/4; d=np.array((math.cos(t),math.sin(t))); n=np.array((-d[1],d[0])); G_=k%2==0; r1=.395 if G_ else .290; w_=.040 if G_ else .026
    disco('ponta_e',[d*.10,d*.20+n*w_,d*r1,d*.20-n*w_],'borda' if G_ else 'lamina',.012,.014)
    for s in(-1,1): disco('ramo',[d*.215,d*.255+n*s*.050,d*.285+n*s*.075,d*.245+n*s*.030],'borda',.006,.005)
for k in range(24):
    t=2*math.pi*(k+.5)/24; d=np.array((math.cos(t),math.sin(t))); r=.313; tira(ES,bola('crv',(d[0]*r,ey(r)-.014,d[1]*r),.008,'prata','x',seg=6,an=2))
for k in range(16):   # runas em volta
    t=2*math.pi*(k+.5)/16; d=np.array((math.cos(t),math.sin(t))); n=np.array((-d[1],d[0])); g=.0030
    for a_1,b_1 in((( .262,-.012),(.284,.012)),((.262,.012),(.284,-.004)))[:1+k%2]:
        p0=d*a_1[0]+n*a_1[1]; p1=d*b_1[0]+n*b_1[1]; e=p1-p0; e/=np.linalg.norm(e); m_=np.array((-e[1],e[0]))*g; c=[p0-m_,p1-m_,p1+m_,p0+m_]; P=[(x,ey(math.hypot(x,z))-.0025,z) for x,z in c]; a=np.cross(np.array(P[1])-P[0],np.array(P[2])-P[0]); tira(ES,malha('runa_e',P,[(0,1,2,3) if a[1]<0 else (3,2,1,0)],['gelo'],'x',[(0,0)]*4,'C',False))
bpy.context.view_layer.update()
q,a=cab('cab_escudo',(0,-.175,.005),np.array((.36,.30,.36)),'x'); PECAS.pop(); tira(ES,q); a.vertex_groups.clear(); ES.append(a)
for o in(q,): 
    for x in o.data.vertices: x.co.y=min(x.co.y,ey(min(R_,math.hypot(x.co.x,x.co.z)))+.008)   # não atravessa o escudo
# ---------- espelha o lado esquerdo
troca=lambda s:s[:-2]+('_r' if s.endswith('_l') else '_l') if s.endswith(('_l','_r')) else s
for n_,o,l in list(PECAS):
    if l!='L': continue
    q=o.copy(); q.data=o.data.copy(); q.name=n_+'_r'; bpy.context.scene.collection.objects.link(q)
    for x in q.data.vertices: x.co.x*=-1
    q.data.flip_normals()
    for g in q.vertex_groups: g.name='#'+troca(g.name)
    for g in q.vertex_groups: g.name=g.name[1:]
    PECAS.append((n_+'_r',q,'R'))
tri=0; TT={}
for n_,o,l in PECAS: k=sum(len(p.vertices)-2 for p in o.data.polygons); tri+=k; TT[n_]=k
print('TRIANGULOS',tri,sorted(TT.items(),key=lambda x:-x[1])[:14])
for n_,o,l in PECAS:
    o.parent=ARMO; md=o.modifiers.new('A','ARMATURE'); md.object=ARMO
# rosto do herói só para as fotos
ROSTO=[]
_r=imp('herois/G1.gltf')
for o in _r:
    if o.type=='MESH' and o.name.split('.')[0] in('SuperHero_Male','Eyes','Eyebrows'):
        o.parent=ARMO; o.matrix_parent_inverse.identity()
        for md in o.modifiers:
            if md.type=='ARMATURE': md.object=ARMO
        ROSTO.append(o); o.name='Rosto_'+o.name
for o in _r:
    if o not in ROSTO: bpy.data.objects.remove(o)
