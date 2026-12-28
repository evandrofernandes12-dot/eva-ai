# Mago Fênix Flamejante: peças do corpo, elmo, saia, asas e cajado
from corpo import *
for i,p in enumerate(TUN[0]):
    x=abs(p[0])
    if x>.23: k=float(np.interp(x,[.23,.32,.44,.52,.72],[1,.92,.86,.72,.62])); TUN[0][i]=(p[0],.065+(p[1]-.065)*k,1.456+(p[2]-1.456)*k)
PT=pesoperto(TUN)
# ---- roupa de baixo
malha('tunica',*recorta(TUN,lambda p:p[2]>.9)[:2],['pano'],recorta(TUN,lambda p:p[2]>.9)[2])
malha('calca',*recorta(CAL,lambda p:p[2]>.33)[:2],['vinho'],recorta(CAL,lambda p:p[2]>.33)[2])
B2=incha(BOT,.004); malha('botas',*B2[:2],['couro'],B2[2])
H=recorta(PELE,lambda p:p[0]>.66); H=incha(H,.004); malha('luva',*H[:2],['couro'],H[2],lado='L')
NK=incha(recorta(PELE,lambda p:abs(p[0])<.2 and p[2]<1.66 and p[2]>1.42),.006); malha('pescoco',*NK[:2],['preto'],NK[2])
# ---- peito: couraça vermelha com friso dourado, costelas em V e a fênix de fogo
placa('peitoral',TO,-70,70,lambda s:1.470-.030*a_(s)**.7,lambda s:1.25-.075*a_(s),lambda s,v:.018+.010*math.sin(math.pi*v),PT,nu=13,nv=6,quilha=.010,borda=.045,mats=('rubro','ouro'))
for k in range(3):
    t=1.245-.075*k; w=62-3*k
    placa('abd%d'%k,TO,-w,w,lambda s,t=t:t+.005-.05*a_(s),lambda s,t=t:t-.085-.075*a_(s),lambda s,v,k=k:.013-.001*k+.006*v,PT,nu=9,nv=2,quilha=.007,borda=.035,bv=.09,mats=('rubro','ouro'))
for q in(-1,1): placa('flanco%d'%q,TO,min(q*58,q*112),max(q*58,q*112),lambda s:1.30,lambda s:.98,lambda s,v:.007,PT,nu=5,nv=6,mats=('couro','ouro'),borda=.06,bv=.03)
placa('costas',TO,106,254,lambda s:1.475,lambda s:.98,lambda s,v:.010,PT,nu=9,nv=7,mats=('pano','ouro'),borda=.035,bv=.03)
O_=.046
folha('fen_corpo',TO,[(0,1.445),(0,1.36),(0,1.205)],gota(.062,.30),'brasa',PT,O_)
for s in(-1,1):   # asas da fênix no peito
    for k in range(7):
        z0=1.395-.013*k; a1=s*(47-4.8*k); z1=1.462-.034*k
        folha('fen_asa%d%d'%(s,k),TO,[(s*3,z0-.02),(s*(15-k),z0-.012+.004*k),(a1*.75,(z0+z1)/2-.004),(a1,z1)],lambda q,k=k:(.030-.0015*k)*max(.04,min(1,.55+q*1.6)*(1-max(0,(q-.45)/.55))**.75),'brasa',PT,lambda q,k=k:.040-.0012*k+.010*(1-q),n=6)
# tiras cruzadas finas na barriga
for s in(-1,1): fita('tira%d'%s,TO,[(s*100,1.29),(s*50,1.205),(0,1.13),(-s*55,1.10),(-s*110,1.12)],.020,.006,'couro',PT,.032)
# costas: chama dourada na espinha com ramos em V
folha('esp0',TO,[(180,1.47),(180,1.30),(180,1.02)],gota(.070,.30),'brasa',PT,.022,n=12)
for s in(-1,1):
    for k in range(5): z=1.42-.075*k; folha('esp%d%d'%(s,k),TO,[(180+s*4,z-.05),(180+s*16,z-.015),(180+s*(30-2*k),z+.045)],gota(.026,.4),'ouro',PT,.022,n=5)
# ---- gola alta, aberta na frente
NEI=EixoC((0,.045,0),(0,0,1),(0,-1,0),lambda a,t:(.098+.05*abs(math.sin(math.radians(a))))*(1+max(0,1.56-t)*1.5))
def gp(P): k=float(np.clip((1.60-P[2])/.12,0,1))*.6; return {'spine_03':.4+k,'neck_01':.6-k} if k<.59 else {'spine_03':1.0}
placa('gola',NEI,38,322,lambda s:1.585+.055*(1-s*s)**.5+.02*abs(s)**6,lambda s:1.465-.02*abs(s),lambda s,v:.030*(1-v)**1.4+.006,gp,nu=17,nv=4,mats=('rubro','ouro'),borda=.03,bv=.10,esp=.010)
placa('gola2',NEI,95,265,lambda s:1.565+.02*a_(s),lambda s:1.468,lambda s,v:.030*(1-v)**1.4+.016,gp,nu=9,nv=3,mats=('cobre','ouro'),borda=.05,bv=.12)
# ---- elmo em forma de fênix
from elmo import grade,espelhado
HC=np.array((0,.012,0)); ZB=1.725; ZT=1.870
def relmo(a,t):
    c,s=math.cos(math.radians(a)),math.sin(math.radians(a)); r=1/math.sqrt((c/(.122 if c>0 else .128))**2+(s/.100)**2)
    if t>ZB: return max(.004,r*math.sqrt(max(0,1-((t-ZB)/(ZT-ZB))**2.3)))
    return r*(1-.10*((ZB-t)/.18)**1.5)
EL=EixoC(HC,(0,0,1),(0,-1,0),relmo); FR=('cobre','ouro')
v=[];f=[]
for j in range(9):   # fundo escuro
    t=1.52+(1.845-1.52)*j/8
    for k in range(16): v.append(EL.p(k*22.5,t,-.020 if t<1.82 else -.03))
for j in range(8):
    for k in range(16): f.append((j*16+k,j*16+(k+1)%16,(j+1)*16+(k+1)%16,(j+1)*16+k))
malha('rosto',v,f,['preto'],'Head',[(x[0],x[2]) for x in v])
for s in(-1,1): placa('cupula%d'%s,EL,min(0,s*180),max(0,s*180),lambda q:ZT-.0005,lambda q:1.722,lambda q,v:.002+.004*v,'Head',nu=14,nv=7,mats=FR,borda=.02,bv=.04,relevo=.0015,esp=.004)
for k,(t0,t1,o) in enumerate(((1.600,1.530,.004),(1.670,1.585,.009),(1.745,1.655,.013))): placa('nuca%d'%k,EL,96,264,lambda s,t=t0:t,lambda s,t=t1:t-.022*a_(s),lambda s,v,o=o:o+.016*v**2,'Head',nu=11,nv=2,mats=FR,borda=.03,bv=.12)
# cabeça da ave: testa de cobre e bico de ouro, curvo, que desce até a altura da boca
BI=[[(0,-.040,1.874),(.020,-.040,1.870),(.040,-.038,1.858),(.056,-.034,1.844)],
    [(0,-.098,1.852),(.020,-.096,1.848),(.040,-.088,1.834),(.060,-.074,1.814)],
    [(0,-.140,1.814),(.019,-.137,1.809),(.036,-.124,1.792),(.052,-.104,1.766)],
    [(0,-.172,1.774),(.013,-.168,1.769),(.023,-.155,1.752),(.030,-.136,1.722)],
    [(0,-.198,1.732),(.011,-.194,1.728),(.020,-.183,1.712),(.026,-.165,1.684)],
    [(0,-.209,1.688),(.008,-.206,1.686),(.014,-.197,1.676),(.018,-.183,1.660)],
    [(0,-.200,1.636),(.003,-.199,1.636),(.006,-.195,1.636),(.008,-.190,1.636)]]
grade(malha,'testa',espelhado(BI[:5]),FR,'Head',nu=15,nv=12,borda=.006,centro=(0,-.05,1.66))
BC=[[(0,-.128,1.836),(.004,-.127,1.834),(.008,-.126,1.830),(.012,-.124,1.826)],[(0,-.163,1.800),(.012,-.158,1.792),(.022,-.148,1.776),(.031,-.133,1.752)]]+BI[3:]
grade(malha,'bico',espelhado(BC),('ouro','brasa'),'Head',nu=15,nv=16,borda=.004,off=.005,centro=(0,-.06,1.66))
grade(malha,'palato',espelhado([[(x*(k/3)*.92,y+.006,z+.006) for k,(x,y,z) in enumerate([r[3]]*4)] for r in BI[3:]]),('preto','preto'),'Head',nu=5,nv=6,aba=False,relevo=0,centro=(0,-.25,1.70))
folha3('fio_bico',[(0,-.150,1.832),(0,-.176,1.792),(0,-.196,1.758),(0,-.210,1.716),(0,-.215,1.684),(0,-.206,1.640)],[(0,-1,.8),(0,-1,.6),(0,-1,.4),(0,-1,.2),(0,-1,0),(0,-1,-.3)],[.004,.014,.013,.010,.007,.002],'brasa','Head',quilha=.7)
folha3('narina',[(.017,-.186,1.752),(.022,-.186,1.738),(.024,-.189,1.724)],(.8,-1,.3),[.002,.008,.002],'preto','Head','L',quilha=.3)
# joia na testa com chama
folha3('chama_testa',[(0,-.092,1.872),(0,-.122,1.850),(0,-.146,1.822)],[(0,-.6,1),(0,-.8,1),(0,-1,1)],[.004,.030,.003],'brasa','Head',quilha=.5)
v=[(.031,-.142,1.730),(.050,-.130,1.750),(.080,-.100,1.757),(.070,-.108,1.732),(.047,-.128,1.718)]; malha('olho',v,[(0,1,2,3,4)],['olho'],'Head',[(0,0),(.01,.01),(.02,.01),(.02,0),(.01,-.005)],'L',False)
# sobrancelhas que viram pontas de asa
b0=[(.012,-.166,1.782),(.036,-.142,1.796),(.066,-.104,1.814),(.100,-.044,1.840),(.142,.050,1.905)]; b1=[(.016,-.172,1.768),(.043,-.151,1.774),(.077,-.114,1.788),(.112,-.048,1.814),(.145,.048,1.898)]; b2=[(.022,-.162,1.752),(.047,-.143,1.751),(.076,-.110,1.762),(.108,-.045,1.788),(.146,.046,1.890)]
grade(malha,'sobrancelha',[b0,b1,b2],('ouro','brasa'),'Head','L',nu=12,nv=4,borda=.004,off=.003)
# bochechas de penas de metal em camadas
placa('bochecha',EL,22,104,lambda s:1.712+.020*(s+1)/2,lambda s:1.522+.050*((s+1)/2)**.8,lambda s,v:.004,'Head','L',nu=8,nv=5,mats=FR,borda=.05,bv=.05)
BO=[[[(.040,-.128,1.708),(.066,-.106,1.722),(.094,-.060,1.742),(.118,-.005,1.756),(.160,.062,1.782)],
     [(.040,-.132,1.676),(.071,-.109,1.682),(.104,-.060,1.694),(.128,-.008,1.716),(.162,.059,1.774)],
     [(.050,-.120,1.640),(.069,-.107,1.638),(.102,-.064,1.648),(.128,-.020,1.680),(.163,.056,1.766)]],
    [[(.043,-.118,1.668),(.072,-.098,1.668),(.098,-.058,1.676),(.120,-.008,1.686),(.162,.046,1.688)],
     [(.041,-.120,1.622),(.071,-.101,1.620),(.102,-.060,1.624),(.128,-.014,1.642),(.164,.043,1.679)],
     [(.046,-.108,1.592),(.064,-.097,1.580),(.096,-.062,1.580),(.126,-.024,1.604),(.165,.040,1.670)]],
    [[(.040,-.106,1.606),(.066,-.088,1.602),(.092,-.052,1.602),(.114,-.008,1.606),(.150,.030,1.594)],
     [(.032,-.108,1.566),(.062,-.089,1.556),(.091,-.054,1.553),(.116,-.014,1.566),(.152,.027,1.585)],
     [(.030,-.102,1.540),(.050,-.088,1.521),(.082,-.056,1.516),(.110,-.022,1.534),(.153,.024,1.575)]]]
BO=[[[(x*1.0,y,z+.004) for x,y,z in r] for r in g] for g in BO]
for k,g in enumerate(BO): grade(malha,'boch%d'%k,g,('cobre','ouro') if k!=1 else ('ouro','brasa'),'Head','L',nu=12,nv=6,borda=.005,off=.006-.004*k)
for k,(z0,z1) in enumerate(((1.738,1.800),(1.690,1.712),(1.640,1.640))): folha3('pb%d'%k,[(.098,-.045,z0),(.122,.000,z0+(z1-z0)*.35),(.150,.055,z0+(z1-z0)*.8),(.172,.100,z1+.012)],(1,-.35,0),[.020,.034,.028,.002],'brasa','Head','L',quilha=.18)
bola('rebite',EL.p(74,1.742,.016),.017,'ouro','Head',n=(1,-.35,0),lado='L',seg=12,an=3); bola('rebite2',EL.p(74,1.742,.022),.009,'brasa','Head',n=(1,-.35,0),lado='L',seg=8,an=3,ach=.7)
# ---- ombreiras
def omb(P): x=P[0]; k=float(np.clip((x-.17)/.09,0,1)); return {b:q for b,q in{'clavicle_l':(1-k)*.7,'spine_03':(1-k)*.3,'upperarm_l':k}.items() if q>.01}
def asa_omb(P,s,v):   # bordas de fora viram pontas para cima e para fora
    P=np.array(P); k=max(0,v-.45)/.55; P=P+np.array((.035,0,.060))*k**1.6*(1-.75*abs(s)**1.5); return P
placa('ombreira',AR,-104,104,lambda s:.150+.028*abs(s),lambda s:.268+.060*a_(s)-.012*abs(s),lambda s,v:.030+.022*math.sin(math.pi*min(1,v*1.1)),omb,'L',nu=13,nv=6,borda=.045,bv=.07,quilha=.010,extra=asa_omb)
folha3('barbatana',[(.150,.045,1.535),(.158,.050,1.585),(.166,.052,1.635),(.160,.050,1.685)],(0,-1,.0),[.105,.095,.055,.002],'cobre',omb,'L',quilha=.18)
folha3('barbatana_b',[(.150,.030,1.535),(.160,.034,1.590),(.170,.036,1.645),(.162,.036,1.700)],(0,-1,.0),[.030,.026,.016,.002],'ouro',omb,'L',quilha=.5)
for k in range(4):
    t=.250+.044*k; placa('lame%d'%k,AR,-100+4*k,100-4*k,lambda s,t=t:t,lambda s,t=t:t+.062+.035*a_(s),lambda s,v,k=k:.022+(.050-.006*k)*v**1.3,'upperarm_l','L',nu=9,nv=2,borda=.045,bv=.16,quilha=.004)
c=np.array(TO.p(43,1.425,.052)); bola('broche',c,.034,'ouro',{'x':1} and 'spine_03',n=(.45,-1,.12),lado='L',seg=14,ach=.35); bola('broche2',c+np.array((.45,-1,.12))*.008,.017,'brasa','spine_03',n=(.45,-1,.12),lado='L',seg=8,an=3,ach=.6)
# ---- braços
placa('avambraco',AR,-178,178,lambda s:XC+.030-.080*a_(s)**1.2,lambda s:XM-.030,lambda s,v:.011+.020*(1-v)**2.0,'lowerarm_l','L',nu=16,nv=6,borda=.028,bv=.05,quilha=.005)
placa('punho',AR,-178,178,lambda s:XM-.050,lambda s:XM+.010+.030*a_(s),lambda s,v:.013+.011*v,'lowerarm_l','L',nu=14,nv=2,borda=.03,bv=.18)
for k in range(3): fita('faixa%d'%k,AR,[(a,.545-.022*k) for a in(-180,-90,0,90,180)],.012,.006,'couro','upperarm_l' if .545-.022*k<XC else 'lowerarm_l',.004,'L',n=12)
# ---- cinto em V e pedra
placa('cinto',TO,-178,178,lambda s:1.035+.012*a_(s)**6,lambda s:.955-.050*max(0,1-abs(s)*5)-.045*max(0,abs(s)*5-4),lambda s,v:.026+.006*v,'pelvis',nu=27,nv=3,borda=.010,bv=.16,mats=('cobre','ouro'))
placa('cinto_frente',TO,-30,30,lambda s:1.050-.025*abs(math.sin(s*math.pi*1.5)),lambda s:.955-.055*a_(s),lambda s,v:.040,'pelvis',nu=9,nv=3,borda=.07,bv=.12,quilha=.012)
c=TO.p(0,1.0,.062); folha3('pedra',[c+np.array((0,0,.036)),c+np.array((0,-.003,.012)),c+np.array((0,-.003,-.006)),c+np.array((0,0,-.044))],(0,-1,0),[.003,.046,.046,.003],'brasa','pelvis',quilha=.45)
# ---- saia em camadas
def saia(P,m=.85):
    k=float(np.clip((.94-P[2])/.42,0,1))*m; e=float(np.clip(P[0]/.14*.5+.5,0,1)); return {b:x for b,x in{'pelvis':1-k,'thigh_l':k*e,'thigh_r':k*(1-e)}.items() if x>.01}
def lat(P): k=float(np.clip((.94-P[2])/.36,0,1))*.8; return {'pelvis':1-k,('thigh_l' if P[0]>0 else 'thigh_r'):k} if k>.01 else {'pelvis':1.0}
# painel da frente comprido, em ponta, com risco dourado
placa('tabardo',QU,-21,21,lambda s:.975,lambda s:.40-.13*a_(s),lambda s,v:.026+.045*v+.004*math.cos(s*math.pi*2)*v,saia,nu=9,nv=9,mats=('pano','ouro'),borda=.075,bv=.022,relevo=.003)
placa('escudete',QU,-17,17,lambda s:.965,lambda s:.735-.105*a_(s),lambda s,v:.044+.014*v,saia,nu=7,nv=5,mats=('cobre','ouro'),borda=.08,bv=.04,quilha=.008)
def frio(nome,pts,w=.007,off=.0,lado='C',o0=.030,o1=.045,osso=saia): folha(nome,QU,pts,lambda q:w*(1 if q<.85 else max(.1,(1-q)/.15)),'ouro',osso,lambda q:o0+o1*((.975-np.interp(q,np.linspace(0,1,len(pts)),[p[1] for p in pts]))/.62)+.004,lado,n=8,quilha=.4)
for s in(-1,1): frio('fr%d'%s,[(s*3,.60),(s*12,.53),(s*4,.45),(0,.33)]); frio('fs%d'%s,[(s*13,.66),(s*8,.57),(s*13,.50)])
# casaco: painéis longos ao lado e atrás, barra em diagonal (mais curta na frente)
placa('casaco',QU,40,177,lambda s:.975,lambda s:.27+.19*np.clip((-s-.15)/.85,0,1)**1.2-.05*np.clip((s-.2)/.8,0,1),lambda s,v:.018+.105*v**1.15+.010*math.cos(s*math.pi*4.5)*v,lat,'L',nu=17,nv=9,mats=('pano','ouro'),borda=.028,bv=.030,relevo=.003,esp=.006)
for a in(118,150): frio('fc%d'%a,[(a,.80),(a-4,.62),(a+2,.44),(a-1,.33)],.008,lado='L',o0=.022,o1=.118,osso=lat)
# camadas de placas em ponta (penas de cobre) no quadril
for k,(t0,t1,o,a0,a1) in enumerate(((.965,.80,.040,32,104),(.875,.665,.052,36,112),(.775,.535,.066,42,118))):
    placa('camada%d'%k,QU,a0,a1,lambda s,t=t0:t,lambda s,t=t1:t-.075*a_(s)**1.1,lambda s,v,o=o,k=k:o+.045*v,lat,'L',nu=9,nv=3,borda=.05,bv=.07,quilha=.008)
    placa('camadb%d'%k,QU,a1-18,a1+34,lambda s,t=t0:t-.015,lambda s,t=t1:t-.02-.065*a_(s)**1.1,lambda s,v,o=o:o-.010+.045*v,lat,'L',nu=7,nv=3,borda=.07,bv=.07,quilha=.006)
placa('escudete_t',QU,154,206,lambda s:.965,lambda s:.70-.12*a_(s)**1.2,lambda s,v:.036+.045*v,saia,nu=9,nv=5,mats=('cobre','ouro'),borda=.075,bv=.04,quilha=.008)
folha('chama_t',QU,[(180,.92),(180,.80),(180,.63)],gota(.055,.35),'brasa',saia,lambda q:.050+.035*q,n=8)
# ---- pernas
def joelho(P): k=float(np.clip((P[2]-(KN-.02))/.10,0,1))*.75; return {'thigh_l':k,'calf_l':1-k} if k>.01 else {'calf_l':1.0}
placa('joelheira',PE,-80,80,lambda s:KN+.045+.095*a_(s),lambda s:KN-.035-.080*a_(s),lambda s,v:.014+.022*math.sin(math.pi*min(1,v*1.05)),joelho,'L',nu=9,nv=5,quilha=.014,borda=.08)
folha('joia',PE,[(0,KN+.095),(0,KN+.02),(0,KN-.075)],gota(.036,.45),'brasa',joelho,lambda q:.052+.004*math.sin(math.pi*q),'L',n=6)
for k in range(2):
    t=KN-.050-.050*k; placa('canela%d'%k,PE,-88,88,lambda s,t=t:t-.012*a_(s),lambda s,t=t:t-.060-.070*a_(s),lambda s,v,k=k:.017-.002*k+.010*v,'calf_l','L',nu=9,nv=2,quilha=.011,borda=.055,bv=.14)
placa('greva',PE,-150,150,lambda s:KN-.12,lambda s:.105+.02*abs(s),lambda s,v:.011+.007*v,'calf_l','L',nu=15,nv=6,quilha=.012,borda=.035,bv=.05)
folha('fg',PE,[(-34,.36),(-30,.24),(-24,.13)],lambda q:.007,'ouro','calf_l',.021,'L',n=5); folha('fg2',PE,[(34,.36),(30,.24),(24,.13)],lambda q:.007,'ouro','calf_l',.021,'L',n=5)
for k in range(5):
    t=-.045+.036*k; placa('escarpe%d'%k,FO,-88,88,lambda s,t=t:t-.004,lambda s,t=t:t+.046+(.012 if k<4 else .02)*a_(s),lambda s,v,k=k:.010+.004*v,'foot_l' if k<3 else 'ball_l','L',nu=7,nv=2,borda=.05,bv=.14,quilha=.003)
placa('biqueira',FO,-88,88,lambda s:.098,lambda s:.158,lambda s,v:.013-.075*max(0,v-.25)**2.2,'ball_l','L',nu=7,nv=4,borda=.05,bv=.06)
placa('tornozelo',PE,-150,150,lambda s:.170,lambda s:.10-.015*a_(s),lambda s,v:.016+.014*v,'foot_l','L',nu=11,nv=2,borda=.04,bv=.14)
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
g=nt.nodes.new('ShaderNodeMath'); g.operation='GREATER_THAN'; g.inputs[1].default_value=.5; nt.links.new(ti.outputs[1],g.inputs[0]); nt.links.new(g.outputs[0],bs.inputs['Alpha']); nt.links.new(ti.outputs[0],bs.inputs['Base Color']); nt.links.new(ti.outputs[0],bs.inputs['Emission Color']); bs.inputs['Emission Strength'].default_value=.6; bs.inputs['Roughness'].default_value=.7; M['penas']=PENAM
# elmo: asas de fogo nas têmporas, crista de plumas em pé e cauda na nuca
EP=Penas()
for cam,(n_,comp,lg,col) in enumerate(((9,.250,.050,2),(8,.175,.044,1),(6,.105,.036,0))):
    for i in range(n_):
        q=i/(n_-1); a=math.radians(-22+88*q); P=EL.p(66+34*(1-q),1.700+.062*q,.020+.006*cam); d=np.array((.26+.10*q,math.cos(a),math.sin(a))); L=comp*(.62+.46*math.sin(math.pi*(.14+.66*q)))
        EP.pena(P,d,(1,-.15,0),L,lg,col+(i%2 if col==2 else 0),-.16,4,-.10)
        if cam==0: EP.pena(P-np.array((.006,0,0)),d,(-1,.15,0),L*.97,lg,col,-.16,4,.10)
for k in range(4):   # diadema de chamas de frente
    a=math.radians(9+19*k); EP.pena((.006+.010*k,-.070+.006*k,1.848-.007*k),(math.sin(a),.30,math.cos(a)),(.1,-1,.3),.185-.022*k,.050,2+k%2,-.04,4,.05); EP.pena((.004+.010*k,-.078+.006*k,1.846-.007*k),(math.sin(a+.12),.26,math.cos(a+.12)),(.1,-1,.3),.105-.012*k,.040,k%2,-.04,3,.05)
for k in range(8):   # crista: da testa para trás, cada pluma mais deitada
    q=k/7; P=np.array((.004,-.088+.190*q,1.852+.028*math.sin(math.pi*min(1,q*1.25))-.040*max(0,q-.6)/.4)); a=math.radians(58-62*q); L=.150+.125*math.sin(math.pi*(.15+.7*q)); d=np.array((.03,math.cos(a),math.sin(a)))
    EP.pena(P,d,(1,0,0),L,.056,2+k%2,.22,5,.02); EP.pena(P,d+np.array((.24,0,0)),(1,-.3,.6),L*.80,.046,1+k%2,.20,4,.05)
    EP.pena(P,d+np.array((.10,0,-.05)),(.5,-.8,.6),L*.55,.040,k%2,.10,3,.05)
for k in range(4): EP.pena((.010+.022*k,.112-.006*k,1.800-.012*k),(.06+.10*k,.42,-1),(.25*k,1,.3),.245-.022*k,.056,2+k%2,.0,4,.10); EP.pena((.010+.022*k,.118-.006*k,1.800),(.05+.10*k,.50,-1),(.25*k,1,.3),.15-.01*k,.046,k%2,.0,3,.10)
o_=malha('penas_elmo',EP.v,EP.f,['penas'],'Head',EP.uv,'L')
# asa esquerda: braço em arco (sai das costas, abre e sobe até o gancho); penas para fora e para baixo
RAIZ=np.array((.055,.175,1.37))
BX=[(.055,1.37),(.15,1.335),(.26,1.355),(.355,1.45),(.410,1.59),(.420,1.73),(.385,1.85),(.315,1.915),(.250,1.900)]
bt=np.linspace(0,1,len(BX))
def braco(u):
    import numpy as np
    x=np.interp(u,bt,[p[0] for p in BX]); z=np.interp(u,bt,[p[1] for p in BX]); return np.array((x,.175+.22*x+.10*max(0,x-.1),z))
def bsu(u): return (braco(max(0,u-.05))+2*braco(u)+braco(min(1,u+.05)))/4
def leque(u): return math.radians(np.interp(u,[0,.15,.35,.55,.75,.9,1],[2,10,28,48,66,84,100]))
def diru(u,ab=0): a=leque(u)+ab; return np.array((math.sin(a),.16+.10*u,-math.cos(a)))
NF=np.array((-.22,-1,0.)); NF/=np.linalg.norm(NF); AS=Penas()
for i in range(17):   # longas
    u=.05+.88*i/16; L=np.interp(u,[0,.12,.3,.5,.68,.85,1],[.30,.44,.66,.80,.72,.50,.28])*rng.uniform(.93,1.07); AS.pena(bsu(u)+(0,.012+.002*(i%2),0),diru(u,rng.normal(0,.03)),NF,L,.120 if L>.4 else .09,2+i%2,.10,5,.05)
for lado,sg in((-1,1),(1,-1)):   # frente e costas
    for cam,(n_,fr,lg,col,off) in enumerate(((19,.60,.100,1,.010),(21,.40,.085,1,.020),(24,.25,.070,0,.028),(26,.145,.055,0,.034))):
        for i in range(n_):
            u=.02+.95*i/(n_-1); L=fr*np.interp(u,[0,.12,.3,.5,.68,.85,1],[.36,.52,.70,.80,.74,.56,.36])*rng.uniform(.9,1.1)+.03; b=bsu(u); AS.pena(b+NF*-lado*(off-.004*(cam)*0)+(0,.010,0),diru(u,rng.normal(0,.05)),NF*-lado,L,lg*rng.uniform(.9,1.1),col,.08,3,.07)
for i in range(30):   # penugem no topo do braço
    u=.03+.94*i/29; b=bsu(u); t=bsu(min(1,u+.03))-bsu(max(0,u-.03)); t/=np.linalg.norm(t)
    for s in(-1,1): AS.pena(b+np.array((0,s*.018,0)),-t*.3+diru(u)*.9,(0,s,.2),.095,.050,0,.0,2,.10)
for k in range(5): AS.pena(bsu(.93+.017*k),(-1+.1*k,.0,.25+.16*k),NF*(1 if k%2 else -1),.12-.012*k,.048,1+k%2,.75,4,.02)   # gancho da ponta
ASA=AS.obj('Asa_l'); 
for x in ASA.data.vertices: x.co=x.co-V(RAIZ)
ASA.location=RAIZ
tub=tubo('osso_asa',[bsu(u)-RAIZ for u in np.linspace(0,1,14)],[.040*(1-.62*u)+.004 for u in np.linspace(0,1,14)],'penas',{} and '' or 'spine_03',seg=7); PECAS.pop(); tub.vertex_groups.clear()
for l in tub.data.uv_layers['UV'].data: l.uv=(.10+.03*(l.uv[0]*20%1),.75-.35*min(1,l.uv[1]/1.0))
tub.location=RAIZ
# ---------- cajado (Z para cima, punho na origem)
CJ=[]
def cj(o,ult=True): PECAS.pop(); o.vertex_groups.clear(); CJ.append(o); return o
Zs=np.linspace(-.66,.62,16); cj(tubo('haste',[(.0035*math.sin(z*17),.0035*math.cos(z*17),z) for z in Zs],[.0150+.0022*math.sin(z*60) for z in Zs],'madeira','x',seg=9,up=(0,1,0)))
for z in(-.075,.075,.50,.60): cj(tubo('anel',[(0,0,z-.008),(0,0,z-.004),(0,0,z+.004),(0,0,z+.008)],[.016,.022,.022,.016],'ouro','x',seg=10,up=(0,1,0)))
for s in(0,1):   # trança que abre em volta do fogo
    P=[];r=[]
    for i in range(22):
        q=i/21; z=.60+.30*q; ab=.020*abs(math.sin(math.pi*min(1,q/.33)))*(q<.33)+.050*math.sin(math.pi*np.clip((q-.33)/.67,0,1))**.9*(q>=.33); a=math.pi*s+math.pi*min(q/.33,1); P.append((math.cos(a)*(ab+.004),math.sin(a)*(ab+.004)*(1 if q<.33 else 0),z)); r.append(.0095*(1-.35*q))
    cj(tubo('tranca%d'%s,P,r,'madeira','x',seg=7,up=(0,1,0)))
cj(tubo('nucleo',[(0,0,z) for z in(.710,.735,.775,.815,.855,.885)],[.002,.018,.030,.026,.012,.001],'olho','x',seg=8,up=(0,1,0)))
# fênix no alto
cj(tubo('ave',[(0,0,.875),(0,0,.90),(0,-.004,.935),(0,-.008,.970),(0,-.012,1.0),(0,-.020,1.022),(0,-.034,1.034),(0,-.052,1.030),(0,-.066,1.018)],[.008,.018,.032,.030,.018,.0145,.017,.010,.001],'brasa','x',seg=9,up=(0,1,0)))
FX=Penas()
for s in(-1,1):
    for cam in(0,1):
        for i in range(9):
            q=i/8; P=np.array((s*(.018+.075*math.sin(q*1.45)),.004,.965+.085*q**1.3)); a=math.radians(np.interp(q,[0,.4,1],[118,62,14]) - 6*cam); L=np.interp(q,[0,.35,.7,1],[.065,.120,.165,.175])*(1 if cam==0 else .58); FX.pena(P+np.array((0,-.006 if cam else .004,0)),(s*math.sin(a),.05,math.cos(a)),(0,-1,0),L,.036-.006*cam,(2+i%2) if cam==0 else 1,-.16,4,.03)
for k in range(5): a=(k-2)*.33; FX.pena((0,.0,1.035),(math.sin(a)*.6,.55,.75),(1,0,0) if k%2 else (0,-1,.4),.050,.014,2,0,2,.1)
for k in range(9): a=(k-4)*.16; FX.pena((0,.004,.925),(math.sin(a),.12,-math.cos(a)),(0,-1,0),.10,.028,2+k%2,0,3,.03)
for k in range(12): a=k*math.pi/6; FX.pena((math.cos(a)*.022,math.sin(a)*.022,.962),(math.cos(a)*.35,math.sin(a)*.35,-1),(math.cos(a),math.sin(a),0),.06,.026,1,0,2,.05)
# ponta de fogo em baixo
cj(tubo('cristal',[(0,0,z) for z in(-.62,-.68,-.745,-.80,-.875)],[.004,.022,.034,.022,.001],'olho','x',seg=6,up=(0,1,0)))
for k in range(9): a=k*2*math.pi/9; FX.pena((math.cos(a)*.030,math.sin(a)*.030,-.80+.02*(k%3)),(math.cos(a)*.10,math.sin(a)*.10,1),(math.cos(a),math.sin(a),0),.17+.05*(k%3),.042,2+k%2,0,3,.08)
FXO=FX.obj('Cajado_Penas')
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
print('TRIANGULOS corpo',tri,'asa',tq(ASA)+tq(tub),'cajado',sum(map(tq,CJ))+tq(FXO),sorted(TT.items(),key=lambda x:-x[1])[:14])
for n_,o,l in PECAS: o.parent=ARMO; md=o.modifiers.new('A','ARMATURE'); md.object=ARMO
