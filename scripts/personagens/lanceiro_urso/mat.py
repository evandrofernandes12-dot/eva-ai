# materiais procedurais (UV em metros) -> usados para assar o atlas
from urso import *
def G(m):
    x=M[m]; nt=x.node_tree; nt.nodes.clear(); L=nt.links; o=nt.nodes.new('ShaderNodeOutputMaterial'); b=nt.nodes.new('ShaderNodeBsdfPrincipled'); L.new(b.outputs[0],o.inputs[0]); uv=nt.nodes.new('ShaderNodeUVMap'); uv.uv_map='UV'
    def N(t,**k):
        n=nt.nodes.new('ShaderNode'+t)
        for a,v in k.items():
            if a.startswith('i_'): 
                q=a[2:]; q=int(q) if q.isdigit() else q
                if hasattr(v,'outputs'): L.new(v.outputs[0],n.inputs[q])
                elif isinstance(v,tuple) and hasattr(v[0],'outputs'): L.new(v[0].outputs[v[1]],n.inputs[q])
                else: n.inputs[q].default_value=v
            else: setattr(n,a,v)
        return n
    return nt,L,b,(uv,0),N
def rampa(N,f,stops):
    r=N('ValToRGB',i_0=f); e=r.color_ramp.elements
    while len(e)<len(stops): e.new(.5)
    for x,(p,c) in zip(e,stops): x.position=p; x.color=(*c,1) if len(c)==3 else c
    return r
g3=lambda x:(x,x,x)
def mult(N,a,b): return N('VectorMath',operation='MULTIPLY',i_0=a,i_1=b)
def fim(L,N,b,cor,rug,met,alt,forca,dist,ao=.09,aomin=.25):
    a=N('AmbientOcclusion',samples=8); a.inputs['Distance'].default_value=ao; r=rampa(N,(a,1),[(.0,g3(aomin)),(.75,g3(1))]); c=mult(N,cor,r); L.new(c.outputs[0],b.inputs['Base Color'])
    if hasattr(rug,'outputs'): L.new(rug.outputs[0],b.inputs['Roughness'])
    else: b.inputs['Roughness'].default_value=rug
    b.inputs['Metallic'].default_value=met
    if alt is not None: bp=N('Bump',i_Height=alt); bp.inputs['Strength'].default_value=forca; bp.inputs['Distance'].default_value=dist; L.new(bp.outputs[0],b.inputs['Normal'])
def metal(m,c0,c1,grav,rug=(.28,.55),met=.85):
    nt,L,b,uv,N=G(m); obj=N('NewGeometry')
    n1=N('TexNoise',i_Vector=uv,i_Scale=22.,i_Detail=6.); 
    cor=rampa(N,n1,[(.3,c0),(.7,c1)])
    ds=N('TexNoise',i_Vector=uv,i_Scale=26.,i_Detail=2.); dv=N('VectorMath',operation='SCALE',i_0=(ds,1)); dv.inputs['Scale'].default_value=.045; pv=N('VectorMath',operation='ADD',i_0=uv,i_1=dv)
    gn=N('TexNoise',i_Vector=uv,i_Detail=0.); gn.inputs['Scale'].default_value=grav; sn=N('Math',operation='SINE',i_0=N('Math',operation='MULTIPLY',i_0=gn,i_1=46.)); ab=N('Math',operation='ABSOLUTE',i_0=sn); ln=rampa(N,ab,[(.10,g3(0)),(.42,g3(1))])   # gravura em arabesco
    ms=N('TexNoise',i_Vector=uv,i_Scale=7.); mk=rampa(N,ms,[(.54,g3(0)),(.62,g3(.7))])
    li=N('Mix',data_type='RGBA'); L.new(mk.outputs[0],li.inputs[0]); li.inputs[6].default_value=(1,1,1,1); L.new(ln.outputs[0],li.inputs[7]); LI=(li,2)
    mp=N('Mapping',i_Vector=uv,i_Scale=(400.,18.,1.)); rs=N('TexNoise',i_Vector=mp,i_Scale=1.,i_Detail=3.); rr=rampa(N,rs,[(.35,g3(.82)),(.65,g3(1.15))])
    esc=N('Mix',data_type='RGBA'); L.new(li.outputs[2],esc.inputs[0]); esc.inputs[6].default_value=(.50,.50,.53,1); esc.inputs[7].default_value=(1,1,1,1)
    c=mult(N,mult(N,cor,(esc,2)),rr); ru=rampa(N,n1,[(.3,g3(rug[1])),(.7,g3(rug[0]))])
    h=N('Math',operation='ADD',i_0=LI,i_1=N('Math',operation='MULTIPLY',i_0=rs,i_1=.25)); h=N('Math',operation='ADD',i_0=h,i_1=N('Math',operation='MULTIPLY',i_0=n1,i_1=.5))
    fim(L,N,b,c,ru,met,h,.55,.0025)
def couro(m,c0,c1,esc=120.,rug=(.42,.7)):
    nt,L,b,uv,N=G(m); n1=N('TexNoise',i_Vector=uv,i_Scale=16.,i_Detail=8.); cor=rampa(N,n1,[(.3,c0),(.72,c1)]); v=N('TexVoronoi',feature='DISTANCE_TO_EDGE',i_Vector=uv); v.inputs['Scale'].default_value=esc; q=rampa(N,v,[(0,g3(0)),(.25,g3(1))]); h=N('Math',operation='ADD',i_0=N('Math',operation='MULTIPLY',i_0=q,i_1=.4),i_1=n1)
    fim(L,N,b,cor,rampa(N,n1,[(.3,g3(rug[1])),(.7,g3(rug[0]))]),0,h,.5,.002)
def emi(m,f): 
    nt=M[m].node_tree; b=[n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'][0]; k=nt.nodes.new('ShaderNodeVectorMath'); k.operation='SCALE'; k.inputs['Scale'].default_value=f; nt.links.new(b.inputs['Base Color'].links[0].from_socket,k.inputs[0]); nt.links.new(k.outputs[0],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=1
metal('metal',(.27,.30,.35),(.50,.545,.61),26.,(.26,.46),.80); metal('borda',(.52,.55,.60),(.80,.83,.88),40.,(.20,.36),.85)
metal('lamina',(.36,.50,.62),(.66,.80,.92),46.,(.10,.24),.60)
couro('couro',(.030,.032,.040),(.085,.090,.108),240.); couro('marrom',(.070,.030,.018),(.19,.085,.050),300.)
nt,L,b,uv,N=G('tecido'); v_=N('TexVoronoi',feature='DISTANCE_TO_EDGE',i_Vector=uv); v_.inputs['Scale'].default_value=150.; q_=rampa(N,v_,[(0,(.26,.28,.32)),(.18,(.11,.12,.145)),(.4,(.016,.017,.022))]); fim(L,N,b,q_,.45,.6,N('Math',operation='MULTIPLY',i_0=v_,i_1=-1.),.8,.004)
nt,L,b,uv,N=G('prata'); v=N('TexVoronoi',i_Vector=uv); v.inputs['Scale'].default_value=170.; fim(L,N,b,rampa(N,v,[(.1,(.78,.81,.86)),(.6,(.16,.18,.22))]),.3,.8,rampa(N,v,[(0,g3(1)),(.6,g3(0))]),.9,.004)
nt,L,b,uv,N=G('pelo'); fim(L,N,b,rampa(N,N('TexNoise',i_Vector=N('Mapping',i_Vector=N('TexCoord'),i_Scale=(120.,120.,8.)),i_Scale=1.),[(.3,(.34,.36,.41)),(.7,(.62,.64,.69))]),.85,0,None,0,0,.02,.8)
for m_,c0,c1 in(('preto',(.010,.010,.012),(.024,.024,.028)),('osso',(.42,.36,.24),(.75,.7,.58))):
    nt,L,b,uv,N=G(m_); fim(L,N,b,rampa(N,N('TexNoise',i_Scale=30.),[(0,c0),(1,c1)]),.8,0,None,0,0)
# urso: textura do pet sem as manchas; focinho e contorno dos olhos escuros (atributo "escuro")
nt,L,b,uv,N=G('urso'); t=N('TexImage',i_Vector=uv); t.image=bpy.data.images.load(os.path.abspath('urso_pele.png')); cl=rampa(N,t,[(.15,(.36,.38,.43)),(.5,(.66,.68,.72)),(.85,(.90,.91,.93))]); at=N('Attribute'); at.attribute_name='escuro'; mx=N('Mix',data_type='RGBA'); L.new(at.outputs['Fac'],mx.inputs[0]); L.new(cl.outputs[0],mx.inputs[6]); mx.inputs[7].default_value=(.018,.018,.022,1); k_=N('VectorMath',operation='SCALE',i_0=(mx,2)); k_.inputs['Scale'].default_value=1.; fim(L,N,b,k_,.6,0,(t,0) if False else t,.35,.002,.05,.35)
for n_,o in [(n,o) for n,o,l in PECAS if n in('cabeca','cab_fivela')]+[('cab_escudo',x) for x in ES if x.name.startswith('cab_escudo') and not '_o' in x.name[4:].replace('_escudo','')]:
    a=o.data.attributes.new('escuro','FLOAT','POINT'); nz=hv[hv[:,1].argmin()]; e=[ov[ov[:,0]*s>0].mean(0) for s in(-1,1)]
    for i,p in enumerate(hv):
        d=1-np.clip((np.linalg.norm((p-nz)*np.array((.8,1,1.0)))-.040)/.022,0,1)
        for c in e: d=max(d,1-np.clip((np.linalg.norm(p-c)-.026)/.024,0,1))
        a.data[i].value=float(d)
def brilha(m,c,f):
    nt,L,b,uv,N=G(m); b.inputs['Base Color'].default_value=(*[x*.5 for x in c],1); b.inputs['Emission Color'].default_value=(*c,1); b.inputs['Emission Strength'].default_value=f; b.inputs['Roughness'].default_value=.3
brilha('gelo',(.25,.72,1.),1.6); brilha('olho',(.05,.33,1.),.9)
