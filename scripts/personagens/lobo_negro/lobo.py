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
NK=recorta(PELE,lambda p:abs(p[0])<.2 and p[2]<1.66 and p[2]>1.42); NK=incha(NK,.006); malha('pescoco',*NK[:2],['preto'],NK[2])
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
# ---- cabeça de lobo
w=imp('pets/lobo.glb'); wa=[o for o in w if o.type=='ARMATURE'][0]
wa.animation_data_clear()
for b in wa.pose.bones: b.matrix_basis.identity()
jb=wa.pose.bones['Unterkiefer_012']; jb.rotation_mode='XYZ'
import os
for ex in(0,1,2):
    pass
bpy.context.view_layer.update()
jw=(wa.matrix_world@jb.matrix); eixoY=mathutils.Matrix.Rotation(math.radians(-20),4,'Y'); pv=jw.translation.copy()
jb.matrix=wa.matrix_world.inverted()@(mathutils.Matrix.Translation(pv)@eixoY@mathutils.Matrix.Translation(-pv)@jw); bpy.context.view_layer.update()
dg=bpy.context.evaluated_depsgraph_get()
ESC=.96; CAB=np.array((.0,-.035,1.665)); PIV=np.array((-.93,.02,.255)); INC=math.radians(3)
def poe(v):
    v=(np.array(v)-PIV)*ESC; v=np.array((v[1]*-1.12,v[0],v[2])); c,s=math.cos(INC),math.sin(INC); y=v[1]*c-v[2]*s*-1*-1; 
    return np.array((v[0],v[1]*c+v[2]*s*-1,v[2]*c+v[1]*s))+CAB
TX={}
for o in w:
    if o.type!='MESH' or o.name.startswith(('Plane','Object_12')): continue
    e=o.evaluated_get(dg); me=e.to_mesh(); vs=np.array([o.matrix_world@x.co for x in me.vertices]); ul=me.uv_layers.active.data
    bones=[g.name for g in o.vertex_groups]
    def ok(p): return p[0]<(-.80 if o.name!='Object_7' else -.72) and p[2]>(.03 if p[0]<-.9 else .12)
    v=[];uv=[];f=[];mp={}
    for p in me.polygons:
        if not all(ok(vs[i]) for i in p.vertices): continue
        c=[]
        for li,i in zip(p.loop_indices,p.vertices):
            k=(i,tuple(round(x,5) for x in ul[li].uv))
            if k not in mp: mp[k]=len(v); v.append(poe(vs[i])); uv.append(tuple(ul[li].uv))
            c.append(mp[k])
        f.append(tuple(c))
    nm={'Object_9':'cabeca','Object_7':'cab_pelo','Object_11':'olhos','Object_13':'dentes'}[o.name]
    im=None
    for nd_ in o.data.materials[0].node_tree.nodes:
        if nd_.type=='TEX_IMAGE' and im is None: im=nd_.image
    if nm=='cabeca':   # orelhas maiores
        Z=np.array(v); 
        for s_ in(-1,1):
            k_=[i for i,p in enumerate(Z) if p[0]*s_>.02 and p[2]>1.775]; b_=Z[k_][Z[k_][:,2]<1.79].mean(0) if len(k_) else None
            for i in k_: v[i]=b_+(Z[i]-b_)*np.array((1.25,1.1,1.5))
        print('topo',Z[:,2].max(),len(k_))
    TX[nm]=(im,o.data.materials[0].copy()); q=malha(nm,v,f,[{'cabeca':'lobo','cab_pelo':'lobo','olhos':'olho','dentes':'osso'}[nm]],'Head',uv); print(nm,len(f),im and im.name)
for o in w: bpy.data.objects.remove(o)
