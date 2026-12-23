from lobo import *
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
planta(MA,dm,3300,lambda P:.105,.040,.42)
# pelame das costas (capa de lobo até o joelho)
def larg(z): return np.interp(z,[.40,.50,.62,.78,.95,1.10,1.30,1.47],[.012,.055,.10,.125,.115,.12,.17,.20])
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
v=[];f=[];wv=[];Z=np.linspace(1.47,.42,22);X=np.linspace(-1,1,9)
for z in Z:
    for s in X: x=s*larg(z); v.append((x,costas(x,z)-.02*abs(s)**3,z)); wv.append(wp(z,x))
for j in range(21):
    for i in range(8): f.append((j*9+i,j*9+i+1,(j+1)*9+i+1,(j+1)*9+i)[::1])
PL=(np.array(v),f,wv); 
if normais(PL)[100][1]<0: PL=(PL[0],[c[::-1] for c in PL[1]],PL[2])
malha('pelame',*PL[:2],['pelo'],PL[2])
planta(PL,lambda P:(P[0]*1.2,.05,-1),3900,lambda P:.125,.042,.30)
for s in(-1,1):
    for z in np.linspace(1.40,.46,34): x=s*larg(z)*.96; mecha((x,costas(x,z)-.015,z),(s*.7,.7,0),(s*.35,0,-1),.12*rng.uniform(.8,1.2),.05,wp(z,x),.2)
# juba: da nuca ao manto
v=[];f=[];wv=[];ng=15;nz=8
for j in range(nz):
    q=max(0,(j-2)/(nz-3)); z=1.812-.352*q+(.016 if j==0 else .010 if j==1 else 0)
    for i in range(ng):
        h_=40 if j>2 else 10; a=math.radians(h_+(360-2*h_)*i/(ng-1)); r=np.interp(q,[0,.25,.6,1],[.082,.120,.128,.165])*(.05 if j==0 else .6 if j==1 else 1); v.append((math.sin(a)*r*1.0,.035+.02*q-math.cos(a)*r*1.05,z)); k=float(np.clip((q-.35)/.5,0,1)); wv.append({b:x for b,x in{'Head':(1-k),'neck_01':k*.5,'spine_03':k*.5}.items() if x>.01})
for j in range(nz-1):
    for i in range(ng-1): f.append((j*ng+i,j*ng+i+1,(j+1)*ng+i+1,(j+1)*ng+i))
JU=(np.array(v),f,wv); nn=normais(JU)[ng*4+7]
if nn[1]<0: JU=(JU[0],[c[::-1] for c in f],wv)
malha('juba',*JU[:2],['pelo'],JU[2]); planta(JU,lambda P:(P[0]*.8,1.0,-.35) if P[2]>1.80 else (P[0]*.8,.25 if P[1]>.03 else -.1,-1),3900,lambda P:.06 if P[2]>1.77 else .105,.038,.26)
# pelo curto no alto e atrás da cabeça e nas bochechas
CO=[o for n_,o,l in PECAS if n_=='cabeca'][0]; dc=(np.array([tuple(x.co) for x in CO.data.vertices]),[tuple(p.vertices) for p in CO.data.polygons],[{'Head':1.0}]*len(CO.data.vertices)); yo=float(np.mean([x.co.y for n_,o,l in PECAS if n_=='olhos' for x in o.data.vertices])); zo=float(np.mean([x.co.z for n_,o,l in PECAS if n_=='olhos' for x in o.data.vertices])); print('olho',yo,zo)
def cabf(p): 
    if p[2]>zo+.085: return False   # orelhas
    return p[1]>yo+.045 and (p[2]>zo+.02 or abs(p[0])>.05)
planta(dc,lambda P:(np.sign(P[0])*.35,1.0,-.55 if P[2]<zo+.03 else -.1),6500,lambda P:.05+.05*min(1,max(0,(P[1]-yo-.04)/.08)),.026,.30,cabf)
# abas de couro do pescoço
for s_ in(1,):
    pts=[(.062,-.085,1.625),(.098,-.050,1.63),(.120,-.065,1.52),(.085,-.120,1.455),(.055,-.118,1.50)]; v=[np.array(p) for p in pts]; n0=np.array((.5,-.8,.1)); n0/=np.linalg.norm(n0); v2=v+[p+n0*.008 for p in v]; m=5
    malha('aba',v2,[tuple(range(5,10))]+[(i,(i+1)%5,5+(i+1)%5,5+i) for i in range(5)],['marrom'],'neck_01',[((p@np.array((1,0,0))),p[2]) for p in v2],'L',False)
# ---------- aljava nas costas
a=np.array((.215,.292,1.565)); b=np.array((-.125,.285,1.085)); d=b-a; Lq=np.linalg.norm(d)
P=[a+d*t for t in(0,.02,.12,.125,.5,.875,.88,.98,1)]
tubo('aljava',[a+d*t for t in np.linspace(.1,.9,6)],[.053,.053,.052,.050,.049,.048],'marrom','spine_03',seg=14,fecha=False)
tubo('alj_boca',[a+d*t for t in(.0,.012,.13,.142)],[.059,.062,.060,.056],'bronze','spine_03',seg=14,fecha=False)
tubo('alj_fundo',[a+d*t for t in(.86,.872,.985,1.0,1.002)],[.052,.056,.055,.050,.001],'bronze','spine_03',seg=14,fecha=False)
tubo('alj_dentro',[a+d*t for t in(.05,.004)],[.052,.057],'preto','spine_03',seg=14,fecha=True)
e1=np.cross(d,(0,1,0));e1/=np.linalg.norm(e1);e2=np.cross(e1,d/Lq); dn=-d/Lq
for k in range(9):
    t=k*2.4; r=.036*math.sqrt((k+.4)/9); o=e1*math.cos(t)*r+e2*math.sin(t)*r; tip=.12+rng.uniform(0,.03); w_=dn+o*1.2; w_/=np.linalg.norm(w_); p0=a+o+d*.03
    tubo('haste%d'%k,[p0,p0+w_*(tip+.05)],.0032,'marrom','spine_03',seg=5)
    for m in range(3):
        g=t+m*2.094; s=e1*math.cos(g)+e2*math.sin(g); q0=p0+w_*(tip-.045); v=[q0,q0+w_*.082,q0+w_*.075+s*.017,q0+w_*.004+s*.017]; malha('pena%d%d'%(k,m),v,[(0,1,2,3)],['marrom'],'spine_03',[(0,0),(.08,0),(.08,.017),(0,.017)],liso=False)
# ---------- pelo -> malha com textura alfa
PELOM=bpy.data.materials.new('pelo_tiras'); PELOM.use_nodes=True; nt=PELOM.node_tree; bs=nt.nodes['Principled BSDF']; ti=nt.nodes.new('ShaderNodeTexImage'); ti.image=bpy.data.images.load(os.path.abspath('pelo.png')); nt.links.new(ti.outputs[0],bs.inputs['Base Color']); 
cr=nt.nodes.new('ShaderNodeMath'); cr.operation='GREATER_THAN'; cr.inputs[1].default_value=.5; nt.links.new(ti.outputs[1],cr.inputs[0]); nt.links.new(cr.outputs[0],bs.inputs['Alpha']); bs.inputs['Roughness'].default_value=.55
M['pelo_tiras']=PELOM; tr=malha('tiras',PV,PF,['pelo_tiras'],PW,PU); tr.data.normals_split_custom_set_from_vertices([V(x).normalized() for x in PN])
# cabeça: textura original escurecida
def tex_lobo(m,im,alfa):
    nt=M[m].node_tree if m in M else None; bs=nt.nodes['Principled BSDF']; t=nt.nodes.new('ShaderNodeTexImage'); t.image=im; h=nt.nodes.new('ShaderNodeGamma'); h.inputs[1].default_value=1.25; g=nt.nodes.new('ShaderNodeVectorMath'); g.operation='MULTIPLY'; g.inputs[1].default_value=(.052,.053,.062); nt.links.new(t.outputs[0],h.inputs[0]); nt.links.new(h.outputs[0],g.inputs[0]); nt.links.new(g.outputs[0],bs.inputs['Base Color'])
    if alfa: nt.links.new(t.outputs[1],bs.inputs['Alpha'])
tex_lobo('lobo',TX['cabeca'][0],False); M['lobo_pelo']=bpy.data.materials.new('lobo_pelo'); M['lobo_pelo'].use_nodes=True; tex_lobo('lobo_pelo',TX['cab_pelo'][0],True)
for n_,o,l in PECAS:
    if n_=='cab_pelo': o.data.materials.clear(); o.data.materials.append(M['lobo_pelo'])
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
