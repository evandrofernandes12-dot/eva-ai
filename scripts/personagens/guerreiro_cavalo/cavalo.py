from corpo import *
for i,p in enumerate(TUN[0]):
    x=abs(p[0])
    if x>.23: k=float(np.interp(x,[.23,.32,.44,.52,.72],[1,.92,.86,.72,.62])); TUN[0][i]=(p[0],.065+(p[1]-.065)*k,1.456+(p[2]-1.456)*k)
PT=pesoperto(TUN)
# ---- roupa de baixo: cota de malha e pernas de aço
def put(n,D,m,l='C'): return malha(n,*D[:2],[m],D[2],lado=l)
put('tunica',recorta(TUN,lambda p:p[2]>.9),'malha'); put('calca',recorta(CAL,lambda p:p[2]>.33),'malha'); put('botas',incha(BOT,.004),'aco')
put('luva',incha(recorta(PELE,lambda p:p[0]>.66),.005),'aco','L')
tubo('pescoco',[(0,.045,1.44),(0,.035,1.48),(0,.022,1.52),(0,.020,1.572)],[.088,.078,.069,.064],'preto',lambda P:{'neck_01':1.0} if P[2]>1.47 else {'spine_03':1.0},seg=14,up=(1,0,0))
# ---- peito
placa('couraca',TO,-112,112,lambda s:1.36,lambda s:1.045-.02*a_(s),lambda s,v:.012+.010*math.sin(math.pi*v),PT,nu=17,nv=6,quilha=.006,borda=.02,bv=.04,mats=('aco','ouro'))
placa('peitoral',TO,-74,74,lambda s:1.478-.030*a_(s)**.7,lambda s:1.27-.075*a_(s)**1.2,lambda s,v:.026+.010*math.sin(math.pi*v),PT,nu=13,nv=6,quilha=.010,borda=.035,bv=.05,mats=('prata','ouro'))
placa('costas',TO,106,254,lambda s:1.478,lambda s:1.04,lambda s,v:.012,PT,nu=9,nv=7,mats=('prata','ouro'),borda=.035,bv=.03)
placa('colar',TO,-52,52,lambda s:1.480-.030*a_(s)**.7,lambda s:1.452-.085*a_(s)**1.3,lambda s,v:.040,PT,nu=11,nv=3,mats=('prata','ouro'),borda=.05,bv=.16,quilha=.008)
folha('ag_corpo',TO,[(0,1.375),(0,1.31),(0,1.165)],gota(.052,.28),'ouro',PT,.050)
c=np.array(TO.p(0,1.383,.062)); bola('ag_cab',c,.017,'ouro',PT,seg=8,an=3,ach=.9); folha3('ag_bico',[c+(0,-.010,.006),c+(.012,-.018,.002),c+(.024,-.016,-.010)],(0,-1,0),[.012,.009,.001],'ouro',PT)
for s in(-1,1):   # asas da águia no peito, em U, com penas caindo para fora
    arco=lambda q,s=s:(s*(4+36*q**.8),1.305+.030*q+.125*q**2.2)
    folha('ag_arco%d'%s,TO,[arco(q) for q in np.linspace(0,1,7)],lambda q:.024*(1-.55*q),'ouro',PT,.050,n=9,quilha=.6)
    for cam,(n_,cp,lg) in enumerate(((10,.092,.022),(8,.048,.019))):
        for k in range(n_):
            q=.04+.96*k/(n_-1); a,z=arco(q); L=cp*(.62+.55*math.sin(math.pi*min(1,.25+q*.62))); an=math.radians(20+46*q)
            folha('ag_p%d%d%d'%(s,cam,k),TO,[(a,z),(a+s*math.sin(an)*L*165,z-math.cos(an)*L*.5),(a+s*math.sin(an)*L*300,z-math.cos(an)*L)],lambda q,lg=lg:1.55*lg*max(.05,min(1,.6+q)*(1-max(0,(q-.6)/.4))**.6),'ouro',PT,lambda q,cam=cam:.041+.005*cam+.004*(1-q),n=4,quilha=.22)
for s in(-1,1):   # tiras de aço da barriga em V
    for k in range(2): fita('tira%d%d'%(s,k),TO,[(s*106,1.27-.07*k),(s*55,1.19-.07*k),(0,1.125-.07*k)],.018,.008,'ouro' if k==0 else 'prata',PT,.026,n=12)
# ---- gola
NEI=EixoC((0,.045,0),(0,0,1),(0,-1,0),lambda a,t:(.098+.05*abs(math.sin(math.radians(a))))*(1+max(0,1.56-t)*1.5))
def gp(P): k=float(np.clip((1.60-P[2])/.12,0,1))*.6; return {'spine_03':.4+k,'neck_01':.6-k} if k<.59 else {'spine_03':1.0}
placa('gola',NEI,-178,178,lambda s:1.520+.055*abs(s)**1.2,lambda s:1.462-.012*a_(s),lambda s,v:.026*(1-v)**1.2+.006,gp,nu=21,nv=3,mats=('aco','ouro'),borda=.012,bv=.12,esp=.010)
# ---- elmo grego aberto: o rosto é o do próprio herói
HC=np.array((0,.012,0)); ZB=1.725; ZT=1.880
def relmo(a,t):
    c,s=math.cos(math.radians(a)),math.sin(math.radians(a)); r=1/math.sqrt((c/(.130 if c>0 else .134))**2+(s/.106)**2)
    if t>ZB: return max(.004,r*math.sqrt(max(0,1-((t-ZB)/(ZT-ZB))**2.3)))
    return r*(1-.07*((ZB-t)/.18)**1.5)
EL=EixoC(HC,(0,0,1),(0,-1,0),relmo)
for s in(-1,1): placa('cupula%d'%s,EL,min(0,s*180),max(0,s*180),lambda q:ZT-.0005,lambda q:1.735,lambda q,v:.002+.004*v,'Head',nu=14,nv=7,mats=('prata','ouro'),borda=.02,bv=.04,relevo=.0015,esp=.004)
placa('nuca',EL,84,276,lambda s:1.745,lambda s:1.545-.018*a_(s),lambda s,v:.005+.034*v**3,'Head',nu=13,nv=6,mats=('prata','ouro'),borda=.03,bv=.05)
placa('bochecha',EL,24,98,lambda s:1.716+.012*(s+1)/2,lambda s:1.535+.030*((s+1)/2)**.8,lambda s,v:.007+.004*math.sin(math.pi*v)-.004*max(0,-s)*v,'Head','L',nu=8,nv=6,borda=.07,bv=.05,mats=('prata','ouro'),
    extra=lambda P,s,v:np.array(P)+np.array((-.012*max(0,-s)*max(0,v-.35),0,0)))
# máscara de ouro da testa: arcos sobre os olhos e nasal curto
placa('testa',EL,-84,84,lambda s:1.782-.012*abs(s)-.018*max(0,.25-abs(s))*4*0,lambda s:1.722-.040*max(0,1-abs(s)/.10)-.006*math.sin(math.pi*min(1,abs(s)/.45)),lambda s,v:.009+.005*v,'Head',nu=25,nv=3,borda=.014,bv=.10,mats=('ouro','ouro'))
for s in(-1,1): folha('arabesco%d'%s,EL,[(s*6,1.742),(s*24,1.768),(s*46,1.752),(s*66,1.764)],lambda q:.012*(1-.7*q),'ouro','Head',.018,n=8,quilha=.6)
folha3('cristao',[EL.p(0,z,.010) for z in(1.705,1.74,1.78,1.82,1.855)]+[(0,-.03,1.895)],[(0,-1,z) for z in(0,.05,.2,.5,1,2)],[.006,.026,.032,.028,.026,.022],'ouro','Head',quilha=.6)
c=np.array((0,-.062,1.905)); bola('botao',c,.024,'ouro','Head',n=(0,-1,.5),seg=12,ach=.5); placa_=None
# trilho do penacho e penacho de crina
TR=[(0,-.066,1.872),(0,-.03,1.893),(0,.02,1.898),(0,.075,1.875),(0,.115,1.825),(0,.140,1.765)]
tubo('trilho',TR,[.014]*6,'ouro','Head',seg=6,achat=(1.5,.8),up=(1,0,0))
def pt_(P): k=float(np.clip((1.70-P[2])/.18,0,1)); return {'Head':1-k*.75,'neck_01':k*.35,'spine_03':k*.40} if k>.02 else {'Head':1.0}
CX=np.array([(0,-.058,1.905),(0,-.070,1.965),(0,-.040,2.025),(0,.025,2.055),(0,.100,2.035),(0,.165,1.965),(0,.205,1.865),(0,.222,1.755),(0,.225,1.650),(0,.222,1.555),(0,.218,1.450)])
CR=[.018,.036,.050,.056,.056,.052,.046,.042,.036,.026,.003]
tubo('crina',CX,CR,'crina',pt_,seg=12,achat=(.95,1.0),up=(1,0,0))
for i in range(5):   # raiz da crina presa no trilho
    q=TR[i+1]; e=CX[min(3+i,9)]; tubo('raiz%d'%i,[q,(np.array(q)+e)/2,e],[.022,.034,.030],'crina',pt_,seg=8,up=(1,0,0))
# ---- ombreiras
def omb(P): x=P[0]; k=float(np.clip((x-.17)/.09,0,1)); return {b:q for b,q in{'clavicle_l':(1-k)*.7,'spine_03':(1-k)*.3,'upperarm_l':k}.items() if q>.01}
def aba(P,s,v): P=np.array(P); k=max(0,v-.50)/.50; return P+np.array((.030,0,.020))*k**1.6
placa('ombreira',AR,-108,108,lambda s:.142+.028*abs(s),lambda s:.285+.035*a_(s)-.012*abs(s),lambda s,v:.032+.024*math.sin(math.pi*min(1,v*1.1)),omb,'L',nu=13,nv=6,borda=.04,bv=.07,extra=aba,mats=('prata','ouro'))
folha3('barbatana',[(.150,.030,1.520),(.158,.034,1.575),(.166,.036,1.635),(.160,.036,1.700)],(-1,-.2,0),[.115,.105,.065,.002],'prata',omb,'L',quilha=.10)
folha3('barbatana_o',[(.156,.030,1.520),(.164,.034,1.580),(.172,.036,1.645),(.164,.036,1.712)],(-1,-.2,0),[.135,.123,.078,.002],'ouro',omb,'L',quilha=.05)
for k in range(4):
    t=.262+.042*k; placa('lame%d'%k,AR,-104+4*k,104-4*k,lambda s,t=t:t,lambda s,t=t:t+.060+.018*a_(s),lambda s,v,k=k:.024+(.046-.006*k)*v**1.4,'upperarm_l','L',nu=9,nv=2,borda=.04,bv=.16,quilha=.003,mats=('prata','ouro'))
c=np.array(TO.p(43,1.425,.060)); nv_=(.45,-1,.12); bola('broche',c,.040,'ouro','spine_03',n=nv_,lado='L',seg=16,ach=.28); bola('broche1',c+np.array(nv_)*.006,.031,'prata','spine_03',n=nv_,lado='L',seg=14,an=3,ach=.30); bola('broche2',c+np.array(nv_)*.012,.013,'gema','spine_03',n=nv_,lado='L',seg=8,an=3,ach=.6)
# ---- busto do cavalo no ombro (Quaternius, CC0)
_n=imp('animais/ua/Horse_White.glb')
for o in _n:
    if o.type=='ARMATURE': o.data.pose_position='REST'
bpy.context.view_layer.update(); hq=[o for o in _n if o.type=='MESH'][0]
b=bmesh.new(); b.from_mesh(hq.data); b.transform(hq.matrix_world); mh=[m.name for m in hq.data.materials]
bmesh.ops.remove_doubles(b,verts=b.verts,dist=.0005)
bmesh.ops.bisect_plane(b,geom=b.verts[:]+b.edges[:]+b.faces[:],plane_co=(0,-1.95,3.55),plane_no=(0,-.62,.78),clear_inner=True)
bmesh.ops.triangulate(b,faces=b.faces[:]); 
for v in b.verts: v.co=((v.co.x)*.098,(v.co.y+2.35)*.092,(v.co.z-3.45)*.105)
me_=bpy.data.meshes.new('hz'); b.to_mesh(me_); b.free(); oz=bpy.data.objects.new('hz',me_); bpy.context.scene.collection.objects.link(oz); bpy.context.view_layer.objects.active=oz; oz.select_set(True)
md=oz.modifiers.new('s','SMOOTH'); md.factor=.5; md.iterations=2; md=oz.modifiers.new('d','SUBSURF'); md.levels=1; md2=oz.modifiers.new('r','DECIMATE'); md2.ratio=.42
for m_ in('s','d','r'): bpy.ops.object.modifier_apply(modifier=m_)
HZ=np.array([v.co for v in oz.data.vertices]); HF=[tuple(p.vertices) for p in oz.data.polygons]; HM=[mh[p.material_index] for p in oz.data.polygons]; HMI=[2 if 'Eye' in m else 1 if m=='Hair' else 0 for m in HM]
for o in _n+[oz]: bpy.data.objects.remove(o)
print('CAVALO',len(HF),HZ.min(0).round(3),HZ.max(0).round(3))
_g=math.radians(-26); _c,_s=math.cos(_g),math.sin(_g); HZ=HZ@np.array(((1,0,0),(0,_c,-_s),(0,_s,_c))).T; HZ=HZ-np.array((0,0,HZ[:,2].min())); print('CAV2',HZ.min(0).round(3),HZ.max(0).round(3))
def busto(R,c,esc=1.): return HZ@np.array(R).T*esc+np.array(c)
gz=math.radians(62); Rz=np.array(((math.cos(gz),-math.sin(gz),0),(math.sin(gz),math.cos(gz),0),(0,0,1)))   # olha para fora e um pouco para a frente
put_=busto(Rz,(.250,.055,1.568),1.45); malha('cavalinho',put_,HF,['cavalo','crina','olho'],{} and '' or [omb((.235,0,0))]*len(put_),None,'L',True,HMI)
placa('base_cav',AR,-46,46,lambda s:.175,lambda s:.295,lambda s,v:.058+.022*math.sin(math.pi*v),omb,'L',nu=7,nv=4,mats=('prata','ouro'),borda=.09,bv=.10)
# ---- braços
placa('avambraco',AR,-178,178,lambda s:XC+.045-.055*a_(s)**1.2,lambda s:XM-.030,lambda s,v:.011+.016*(1-v)**2.0,'lowerarm_l','L',nu=16,nv=6,borda=.028,bv=.05,quilha=.004,mats=('prata','ouro'))
placa('guarda',AR,-52,52,lambda s:XC+.010-.045*a_(s),lambda s:XM-.075+.045*a_(s),lambda s,v:.026+.030*(1-v)**1.5+.010*abs(s),'lowerarm_l','L',nu=8,nv=5,borda=.07,bv=.05,quilha=.008,mats=('prata','ouro'))
for k in range(2): folha('chev%d'%k,AR,[(-34,XC+.075+.045*k),(0,XC+.028+.045*k),(34,XC+.075+.045*k)],lambda q:.013,'ouro','lowerarm_l',.052-.010*k,'L',n=6)
placa('cotovelo',AR,-178,178,lambda s:XC-.052,lambda s:XC+.050,lambda s,v:.010+.026*math.sin(math.pi*v),lambda P:{'upperarm_l':1-float(np.clip((P[0]-XC+.03)/.06,0,1)),'lowerarm_l':float(np.clip((P[0]-XC+.03)/.06,0,1))},'L',nu=14,nv=4,borda=.02,bv=.08,mats=('prata','ouro'))
placa('punho',AR,-178,178,lambda s:XM-.052,lambda s:XM+.012+.026*a_(s),lambda s,v:.013+.012*v,'lowerarm_l','L',nu=14,nv=2,borda=.03,bv=.18,mats=('prata','ouro'))
placa('dorso',AR,-60,60,lambda s:XM+.006,lambda s:XM+.085+.012*a_(s),lambda s,v:.012,'hand_l','L',nu=6,nv=3,borda=.07,bv=.10,mats=('prata','ouro'))
# ---- cinto de couro com rebites e saiote de placas
placa('cinto',TO,-178,178,lambda s:1.045,lambda s:.965,lambda s,v:.024+.004*math.sin(math.pi*v),'pelvis',nu=27,nv=3,borda=.008,bv=.10,mats=('couro','couro'),relevo=.004)
for a in range(-165,180,30): bola('reb%d'%a,TO.p(a,1.005,.030),.013,'ouro' if a%60==15 else 'prata','pelvis',n=TO.p(a,1.005,1)-TO.p(a,1.005,0),seg=8,an=2,ach=.5)
c=TO.p(0,1.0,.040); bola('fivela',c,.036,'ouro','pelvis',seg=14,ach=.35); bola('fivela2',np.array(c)+(0,-.007,0),.017,'gema','pelvis',seg=8,an=3,ach=.7)
def saia(P,m=.85):
    k=float(np.clip((.94-P[2])/.42,0,1))*m; e=float(np.clip(P[0]/.14*.5+.5,0,1)); return {b:x for b,x in{'pelvis':1-k,'thigh_l':k*e,'thigh_r':k*(1-e)}.items() if x>.01}
def lat(P): k=float(np.clip((.94-P[2])/.36,0,1))*.8; return {'pelvis':1-k,('thigh_l' if P[0]>0 else 'thigh_r'):k} if k>.01 else {'pelvis':1.0}
placa('tabardo',QU,-15,15,lambda s:.975,lambda s:.50-.05*a_(s),lambda s,v:.022+.030*v,saia,nu=7,nv=7,mats=('couro','ouro'),borda=.09,bv=.022,relevo=.003)
for k,(t0,t1,o,a0,a1,pt) in enumerate(((.975,.72,.022,20,150,.115),(.965,.79,.038,40,132,.105))):
    placa('fralda%d'%k,QU,a0,a1,lambda s,t=t0:t,lambda s,t=t1,pt=pt:t-pt*a_(s)**1.15,lambda s,v,o=o:o+.055*v,lat,'L',nu=13,nv=5,borda=.035,bv=.05,quilha=.010,mats=('aco' if k==0 else 'prata','ouro'))
for k in range(5):   # espiga dourada na placa do quadril
    for s in(-1,1): folha('esp%d%d'%(s,k),QU,[(86+s*1,.735+.032*k),(86+s*7,.750+.032*k),(86+s*(13+k),.785+.034*k)],lambda q:.018*max(.05,math.sin(math.pi*min(1,.3+q*.7))),'ouro',lat,lambda q,k=k:.094-.010*k,'L',n=4)
folha('esp_h',QU,[(86,.93),(86,.80),(86,.705)],gota(.016,.6),'ouro',lat,lambda q:.054+.045*q,'L',n=5)
placa('fralda_t',QU,152,208,lambda s:.975,lambda s:.74-.08*a_(s),lambda s,v:.020+.03*v,saia,nu=7,nv=4,mats=('aco','ouro'),borda=.05,bv=.05)
# ---- pernas
def joelho(P): k=float(np.clip((P[2]-(KN-.02))/.10,0,1))*.75; return {'thigh_l':k,'calf_l':1-k} if k>.01 else {'calf_l':1.0}
placa('coxa',PE,-125,125,lambda s:.86-.05*abs(s),lambda s:KN+.075,lambda s,v:.010+.004*math.sin(math.pi*v),'thigh_l','L',nu=13,nv=6,quilha=.008,borda=.03,bv=.035,mats=('aco','aco'))
placa('joelheira',PE,-82,82,lambda s:KN+.085+.055*a_(s)**.8,lambda s:KN-.030-.070*a_(s),lambda s,v:.016+.024*math.sin(math.pi*min(1,v*1.05)),joelho,'L',nu=9,nv=5,quilha=.012,borda=.07,mats=('prata','ouro'))
placa('asa_joelho',PE,58,122,lambda s:KN+.085,lambda s:KN-.065,lambda s,v:.030+.014*math.sin(math.pi*v),joelho,'L',nu=5,nv=4,borda=.09,mats=('prata','ouro'),quilha=.006)
for k in range(3):
    t=KN-.055-.042*k; placa('canela%d'%k,PE,-92,92,lambda s,t=t:t-.010*a_(s),lambda s,t=t:t-.054-.062*a_(s),lambda s,v,k=k:.019-.002*k+.010*v,'calf_l','L',nu=9,nv=2,quilha=.011,borda=.045,bv=.15,mats=('prata','ouro'))
placa('greva',PE,-180,180,lambda s:KN-.10,lambda s:.110+.015*abs(s),lambda s,v:.011+.005*math.sin(math.pi*v)+.006*v**3,'calf_l','L',nu=17,nv=7,quilha=.008,borda=.012,bv=.04,mats=('prata','ouro'))
for k in range(5):
    t=-.045+.036*k; placa('escarpe%d'%k,FO,-96,96,lambda s,t=t:t-.004,lambda s,t=t:t+.046+(.006 if k<4 else .01)*a_(s),lambda s,v,k=k:.011+.004*v,'foot_l' if k<3 else 'ball_l','L',nu=7,nv=2,borda=.05,bv=.14,mats=('prata','aco'))
placa('biqueira',FO,-96,96,lambda s:.098,lambda s:.152,lambda s,v:.014-.050*max(0,v-.25)**2.2,'ball_l','L',nu=7,nv=5,borda=.05,bv=.06,mats=('prata','ouro'))
placa('tornozelo',PE,-178,178,lambda s:.175,lambda s:.095-.015*a_(s),lambda s,v:.016+.016*v,'foot_l','L',nu=13,nv=2,borda=.02,bv=.14,mats=('prata','ouro'))
# ---- capa branca com barra dourada e emblema (malha à parte: ganha a forma "voar")
CAPA=[]
def cp(u,z,off=0.):
    v=np.clip((1.455-z)/1.2,0,1); w=.165+.215*v**.85; y=.168+.075*min(1,v*2.2)+.085*v**1.6-.075*abs(u)**2.2*(1-.45*v); y+=.030*math.cos(u*math.pi*4.5)*min(1,v*1.5)*(.6+.4*v)
    return np.array((u*w,y+off,z))
def pcapa(P): 
    k=float(np.clip((1.40-P[2])/.50,0,1)); q=float(np.clip((.92-P[2])/.45,0,1))*.42; e=float(np.clip(P[0]/.16*.5+.5,0,1)); return {b:x for b,x in{'spine_03':1-k,'pelvis':k-q if k>q else 0,'thigh_l':q*e,'thigh_r':q*(1-e)}.items() if x>.01}
us=[-1,-.94]+list(np.linspace(-.94,.94,29)[1:-1])+[.94,1]; vs=[0,.02]+list(np.linspace(.02,.968,15)[1:-1])+[.968,1]; v=[];uv=[];f=[];fm=[]
for j,q in enumerate(vs):
    for u in us: zb=.30+.26*abs(u)**1.1; z=1.455-q*(1.455-zb); p=cp(u,z); v.append(p); uv.append((u*(.15+.165*q),-1.2*q))
U=len(us)
for j in range(len(vs)-1):
    for i in range(U-1): f.append((j*U+i,j*U+i+1,(j+1)*U+i+1,(j+1)*U+i)); fm.append(1 if i in(0,U-2) or j in(0,len(vs)-2) else 0)
malha('capa',v,f,['pano','ouro'],[pcapa(p) for p in v],uv,'C',True,fm)
def cf(nome,pts,larg,off=.012,n=6,q_=.4):
    P=[]; q0=np.linspace(0,1,len(pts))
    for i in range(n+1): q=i/n; P.append(cp(np.interp(q,q0,[p[0] for p in pts]),np.interp(q,q0,[p[1] for p in pts]),off))
    folha3('capa_'+nome,P,(0,1,0),[larg(i/n) for i in range(n+1)],'ouro',pcapa,quilha=q_)
cf('haste',[(0,1.30),(0,1.10),(0,.90),(0,.80)],lambda q:.030*(1-.2*q) if q<.98 else .003,.016,10)
cf('seta1',[(-.30,.985),(-.12,.90),(0,.800)],lambda q:.022*(.5+.5*q),.014); cf('seta2',[(.30,.985),(.12,.90),(0,.800)],lambda q:.022*(.5+.5*q),.014)
for s in(-1,1):
    ar=lambda q,s=s:(s*(.06+.62*q),1.235+.03*q+.135*q**2)
    cf('arco%d'%s,[ar(q) for q in np.linspace(0,1,6)],lambda q:.028*(1-.5*q),.020,8,.6)
    for cam,(n_,c_,lg) in enumerate(((11,.215,.046),(9,.130,.042),(7,.070,.036))):
        for k in range(n_): q=.03+.95*k/(n_-1); u,z=ar(q); L=c_*(.70+.45*math.sin(math.pi*min(1,.3+q*.55))); an=math.radians(4+30*q); cf('p%d%d%d'%(s,cam,k),[(u,z),(u+s*math.sin(an)*L*2.4,z-L*.5),(u+s*math.sin(an)*L*4.2,z-L*math.cos(an))],lambda q,lg=lg:lg*max(.05,min(1,.6+q)*(1-max(0,(q-.55)/.45))**.6),.008+.005*cam,4,.22)
    cf('volta%d'%s,[(s*.62,1.00),(s*.52,.95),(s*.44,.87),(s*.36,.78)],lambda q:.034*(1-.9*q),.012)
    cf('ramo%d'%s,[(s*.05,1.05),(s*.22,1.03),(s*.20,.97),(s*.06,.93)],lambda q:.016*(1-.6*q),.012)
# ---------- penas (malha com textura alfa)
class Penas:
    def __init__(s): s.v=[];s.f=[];s.uv=[]
    def pena(s,P,d,n,L,larg,col,curva=0.,seg=4,arq=.06):
        """P raiz, d direção, n normal da face, curva: quanto a ponta dobra para baixo (fração de L)"""
        P=np.array(P,float); d=np.array(d,float); d/=np.linalg.norm(d); n=np.array(n,float); n-=d*(n@d); n/=np.linalg.norm(n); b=np.cross(d,n); k=len(s.v); fl=rng.random()<.5
        c=np.array((0,0,-1.)); c-=d*(c@d); c/=np.linalg.norm(c)+1e-9
        for i in range(seg+1):
            t=i/seg; p=P+d*L*t+c*curva*L*t*t+n*arq*L*math.sin(math.pi*t*.9)
            for q in(-1,1): s.v.append(p+b*q*larg/2+n*(-.10*larg)); s.uv.append(((col+(.01 if (q<0)!=fl else .99))/4,1-t))
        for i in range(seg): s.f.append((k+2*i,k+2*i+1,k+2*i+3,k+2*i+2))
    def obj(s,nome,mat='penas'): o=malha(nome,s.v,s.f,[mat],'spine_03',s.uv); PECAS.pop(); o.vertex_groups.clear(); return o
PENAM=bpy.data.materials.new('penas'); PENAM.use_nodes=True; nt=PENAM.node_tree; bs=nt.nodes['Principled BSDF']; ti=nt.nodes.new('ShaderNodeTexImage'); ti.image=bpy.data.images.load(os.path.abspath('pena.png')) if (os:=__import__('os')) else None
g=nt.nodes.new('ShaderNodeMath'); g.operation='GREATER_THAN'; g.inputs[1].default_value=.5; nt.links.new(ti.outputs[1],g.inputs[0]); nt.links.new(g.outputs[0],bs.inputs['Alpha']); nt.links.new(ti.outputs[0],bs.inputs['Base Color']); nt.links.new(ti.outputs[0],bs.inputs['Emission Color']); bs.inputs['Emission Strength'].default_value=.05; bs.inputs['Roughness'].default_value=.7; M['penas']=PENAM
# asa esquerda: braço em arco (sai das costas, abre e sobe até o gancho); penas para fora e para baixo
RAIZ=np.array((.130,.185,1.43))
BX=[(.130,1.43),(.190,1.455),(.262,1.52),(.325,1.62),(.362,1.74),(.365,1.86),(.335,1.955),(.285,2.005),(.235,2.000)]
bt=np.linspace(0,1,len(BX))
def braco(u):
    import numpy as np
    x=np.interp(u,bt,[p[0] for p in BX]); z=np.interp(u,bt,[p[1] for p in BX]); return np.array((x,.185+.24*(x-.13)+.10*max(0,x-.2),z))
def bsu(u): return (braco(max(0,u-.05))+2*braco(u)+braco(min(1,u+.05)))/4
def leque(u): return math.radians(np.interp(u,[0,.15,.35,.55,.75,.9,1],[24,30,42,56,70,84,98]))
def diru(u,ab=0): a=leque(u)+ab; return np.array((math.sin(a),.16+.10*u,-math.cos(a)))
NF=np.array((-.22,-1,0.)); NF/=np.linalg.norm(NF); AS=Penas()
for i in range(17):   # longas
    u=.05+.88*i/16; L=np.interp(u,[0,.12,.3,.5,.68,.85,1],[.30,.44,.66,.80,.72,.50,.28])*rng.uniform(.93,1.07); AS.pena(bsu(u)+(0,.012+.002*(i%2),0),diru(u,rng.normal(0,.03)),NF,L,.120 if L>.4 else .09,2,.10,5,.05)
for lado,sg in((-1,1),(1,-1)):   # frente e costas
    for cam,(n_,fr,lg,col,off) in enumerate(((19,.60,.100,1,.010),(21,.40,.085,1,.020),(24,.25,.070,0,.028),(26,.145,.055,0,.034))):
        for i in range(n_):
            u=.02+.95*i/(n_-1); L=fr*np.interp(u,[0,.12,.3,.5,.68,.85,1],[.36,.52,.70,.80,.74,.56,.36])*rng.uniform(.9,1.1)+.03; b=bsu(u); AS.pena(b+NF*-lado*(off-.004*(cam)*0)+(0,.010,0),diru(u,rng.normal(0,.05)),NF*-lado,L,lg*rng.uniform(.9,1.1),col,.08,3,.07)
for i in range(30):   # penugem no topo do braço
    u=.03+.94*i/29; b=bsu(u); t=bsu(min(1,u+.03))-bsu(max(0,u-.03)); t/=np.linalg.norm(t)
    for s in(-1,1): AS.pena(b+np.array((0,s*.018,0)),-t*.3+diru(u)*.9,(0,s,.2),.095,.050,0,.0,2,.10)
for k in range(4): AS.pena(bsu(.95+.016*k),(-1+.1*k,.0,-.15+.25*k),NF*(1 if k%2 else -1),.10-.012*k,.045,0,.5,4,.02)
nd=(.12,1,.1)
for r_,m_,o_,sg_ in((.050,'ouro',0,18),(.040,'prata',.008,16),(.016,'gema',.018,8)): bola('disco_'+m_,(.130,.222+o_,1.43),r_,m_,'spine_03',n=nd,lado='L',seg=sg_,an=3,ach=.30)
ASA=AS.obj('Asa_l'); 
for x in ASA.data.vertices: x.co=x.co-V(RAIZ)
ASA.location=RAIZ
tub=tubo('osso_asa',[bsu(u)-RAIZ for u in np.linspace(0,1,14)],[.040*(1-.62*u)+.004 for u in np.linspace(0,1,14)],'penas',{} and '' or 'spine_03',seg=7); PECAS.pop(); tub.vertex_groups.clear()
for l in tub.data.uv_layers['UV'].data: l.uv=(.10+.03*(l.uv[0]*20%1),.75-.35*min(1,l.uv[1]/1.0))
tub.location=RAIZ
# asinhas douradas do elmo e fios do penacho (penas com pele)
EP=Penas()
for cam,(n_,comp,lg) in enumerate(((8,.215,.044),(7,.150,.040),(6,.095,.034))):
    for i in range(n_):
        q=i/(n_-1); a=math.radians(4+84*q); P=EL.p(66+30*(1-q),1.722+.055*q,.018+.006*cam); d=np.array((.16+.10*q,math.cos(a),math.sin(a))); L=comp*(.66+.46*math.sin(math.pi*(.12+.60*q)))
        EP.pena(P,d,(1,-.15,0),L,lg,0,-.22,4,-.10)
        if cam==0: EP.pena(P-np.array((.006,0,0)),d,(-1,.15,0),L*.97,lg,0,-.22,4,.10)
malha('penas_elmo',EP.v,EP.f,['penas'],'Head',EP.uv,'L')
FI=Penas()
def mecha(P,Nn,larg):
    k=len(FI.v); n=len(P)
    for i,p in enumerate(P):
        d=P[min(i+1,n-1)]-P[max(i-1,0)]; d/=np.linalg.norm(d)+1e-9; b=np.cross(d,Nn[i]); b/=np.linalg.norm(b)+1e-9
        for q in(-1,1): FI.v.append(p+b*q*larg/2); FI.uv.append((.75+(.01 if q<0 else .99)/4,1-i/(n-1)))
    for i in range(n-1): FI.f.append((k+2*i,k+2*i+1,k+2*i+3,k+2*i+2))
for i in range(40):
    fi=rng.uniform(0,2*math.pi); a0=rng.integers(0,6); a1=min(10,a0+rng.integers(4,7)); P=[];Nn=[]
    for t in np.linspace(a0,a1,8):
        j=min(int(t),9); fr=t-j; c=CX[j]*(1-fr)+CX[j+1]*fr; r=(CR[j]*(1-fr)+CR[j+1]*fr); d=CX[j+1]-CX[j]; d/=np.linalg.norm(d); a=np.array((1.,0,0)); b=np.cross(d,a); n_=a*math.cos(fi)+b*math.sin(fi); q=(t-a0)/(a1-a0); P.append(c+n_*(r+.004+.016*q**2*rng.uniform(.6,1.3))-np.array((0,0,.03*q**2))); Nn.append(n_)
    mecha(P,Nn,rng.uniform(.040,.062))
malha('penas_crina',FI.v,FI.f,['penas'],[pt_(np.array(p)) for p in FI.v],FI.uv,'C')
# ---------- espada alada (Z para cima, punho na origem; lâmina larga no eixo X)
CJ=[]
def cj(o): PECAS.pop(); o.vertex_groups.clear(); CJ.append(o); return o
cj(tubo('cabo',[(0,0,z) for z in np.linspace(-.105,.085,13)],[.0145+.0018*(i%2) for i in range(13)],'couro','x',seg=9,up=(0,1,0)))
cj(tubo('pomo',[(0,0,z) for z in(-.165,-.158,-.145,-.128,-.112,-.102)],[.004,.018,.026,.026,.018,.014],'ouro','x',seg=12,up=(0,1,0)))
Lz=[.115,.150,.172,.195,.235,.40,.70,.93,1.03,1.115]; Lw=[.036,.050,.070,.050,.042,.043,.041,.038,.030,.001]   # meia largura
v=[];uv=[];f=[];fm=[]
for z,w in zip(Lz,Lw):
    e=.0085*min(1,w/.03)
    for x,y in((-w,0),(-w*.62,-e*.75),(-w*.30,-e),(-w*.12,-e*.45),(w*.12,-e*.45),(w*.30,-e),(w*.62,-e*.75),(w,0),(w*.62,e*.75),(w*.30,e),(w*.12,e*.45),(-w*.12,e*.45),(-w*.30,e),(-w*.62,e*.75)): v.append((x,y,z)); uv.append((x+(.2 if y>0 else 0),z))
for j in range(len(Lz)-1):
    for i in range(14): f.append((j*14+i,j*14+(i+1)%14,(j+1)*14+(i+1)%14,(j+1)*14+i)); fm.append(1 if i in(3,10) and j<6 else 0)
cj(malha('lamina',v,f,['lamina','ouro'],'x',uv,'C',False,fm))
cj(tubo('miolo',[(0,0,z) for z in(.075,.085,.105,.130,.150,.200)],[.014,.024,.030,.026,.018,.001],'ouro','x',seg=10,achat=(1.15,.75),up=(0,1,0)))
for s in(-1,1):
    for y in(-1,1): cj(bola('gema_e',(0,y*.016,.108),.017,'gema','x',n=(0,y,0),seg=10,an=3,ach=.7)) if s>0 else None
    for k in range(5):   # asas da guarda
        q=k/4; L=.158-.020*k; z0=.122-.011*k; P=[(s*(.010+L*t),0,z0+.034*math.sin(t*2.6)-(.026+.007*k)*t**2) for t in np.linspace(0,1,6)]
        cj(folha3('ga%d'%k,P,(0,-1,0),[.031*max(.05,min(1,.5+t*1.2)*(1-max(0,(t-.6)/.4))**.6) for t in np.linspace(0,1,6)],'ouro','x',quilha=.55-.06*k))
# ---------- escudo lendário (frente em -Y, ponta para baixo, centro na origem)
ES=[]
def es(o): PECAS.pop(); o.vertex_groups.clear(); ES.append(o); return o
def meia(z): return .245*(1-max(0,(-z-.02)/.42)**1.9) if z<-.02 else .245+.012*math.sin(z*9)
def ep(u,z,off=0): w=meia(z)*u; return np.array((w,-(.085*(1-(w/.27)**2)*(1-.55*(z/.45)**2))-off,z))
topo_=lambda u:.335+.045*abs(u)**2-.0+.035*max(0,1-abs(u)*4)
us=[-1,-.90]+list(np.linspace(-.90,.90,13)[1:-1])+[.90,1]; vs=[0,.055]+list(np.linspace(.055,.95,11)[1:-1])+[.95,1]; U=len(us); W=len(vs)
v=[];uv=[];f=[];fm=[]
for tr in(0,1):
    for q in vs:
        for i,u in enumerate(us): z=topo_(u)*(1-q)-.435*q; bd=i in(0,1,U-2,U-1) or q in(0,.055,.95,1); v.append(ep(u,z,(.010 if bd else 0)-(.022 if tr else 0))); uv.append((u*meia(z)+tr*.7,z))
for tr in(0,1):
    k=tr*U*W
    for j in range(W-1):
        for i in range(U-1): c=(k+j*U+i,k+j*U+i+1,k+(j+1)*U+i+1,k+(j+1)*U+i); f.append(c[::-1] if tr==0 else c); fm.append((1 if (i in(0,U-2) or j in(0,W-2)) else 0) if tr==0 else 2)
an=[i for i in range(U)]+[j*U+U-1 for j in range(1,W)]+[(W-1)*U+i for i in range(U-2,-1,-1)]+[j*U for j in range(W-2,0,-1)]
kb=len(v); per=0.
for i_,a in enumerate(an+an[:1]):   # borda com vértices próprios: não pode dividir a textura com a frente
    if i_: per+=float(np.linalg.norm(np.array(v[a])-np.array(v[an[i_-1]])))
    v+=[v[a],v[a+U*W]]; uv+=[(2+per,0),(2+per,.022)]
for i_ in range(len(an)): q=kb+2*i_; f.append((q,q+2,q+3,q+1)); fm.append(1)
es(malha('escudo',v,f,['prata','ouro','couro'],'x',uv,'C',True,fm))
hz=HZ.copy(); hz=np.stack([-(HZ[:,1]+.0)*2.0-.02,HZ[:,0]*1.0-.004,HZ[:,2]*1.75-.105],1)   # perfil do cavalo em relevo, olhando para o lado
hz[:,2]+=.03; sf=np.array([ep(np.clip(x/max(.05,meia(z)),-1,1),z)[1] for x,z in zip(hz[:,0],hz[:,2])]); hz[:,1]=np.minimum(hz[:,1],.010)+sf
es(malha('cav_escudo',hz,HF,['cavalo','crina','olho'],'x',None,'C',True,HMI))
def ef(nome,pts,larg,off=.010,n=6,q_=.5):
    P=[]; q0=np.linspace(0,1,len(pts))
    for i in range(n+1): q=i/n; x=np.interp(q,q0,[p[0] for p in pts]); z=np.interp(q,q0,[p[1] for p in pts]); P.append(ep(x/max(.03,meia(z)),z,off))
    es(folha3(nome,P,(0,-1,0),[larg(i/n) for i in range(n+1)],'ouro','x',quilha=q_))
for s in(-1,1):
    ar=lambda q,s=s:(s*(.030+.140*q),-.15+.05*q+.31*q**2)
    ef('ea%d'%s,[ar(q) for q in np.linspace(0,1,6)],lambda q:.026*(1-.5*q),.016,8)
    for cam,(n_,c_,lg) in enumerate(((9,.130,.042),(7,.075,.036))):
        for k in range(n_): q=.02+.95*k/(n_-1); x,z=ar(q); L=c_*(.72+.4*math.sin(math.pi*min(1,.2+q*.6)))*(1-.35*q); an_=math.radians(8+48*q); ef('ep',[(x,z),(x+s*math.sin(an_)*L*.55,z-math.cos(an_)*L*.5),(x+s*math.sin(an_)*L,z-math.cos(an_)*L)],lambda q,lg=lg:lg*max(.05,min(1,.6+q)*(1-max(0,(q-.55)/.45))**.6),.008+.005*cam,4,.24)
ef('epo',[(0,-.12),(0,-.24),(0,-.385)],gota(.040,.3),.012,8)
bola_=es(bola('egema',ep(0,.268,.006),.024,'ouro','x',seg=14,ach=.4)); es(bola('egema2',ep(0,.268,.013),.013,'gema','x',seg=8,an=3,ach=.7))
FXO=None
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
tq=lambda o:sum(len(p.vertices)-2 for p in o.data.polygons)
print('TRIANGULOS corpo',tri,'asa',tq(ASA)+tq(tub),'espada',sum(map(tq,CJ)),'escudo',sum(map(tq,ES)),sorted(TT.items(),key=lambda x:-x[1])[:14])
for n_,o,l in PECAS: o.parent=ARMO; md=o.modifiers.new('A','ARMATURE'); md.object=ARMO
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
