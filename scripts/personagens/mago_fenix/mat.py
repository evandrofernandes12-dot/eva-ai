# materiais procedurais (UV em metros) -> usados para assar o atlas
from fenix import *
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
    ms=N('TexNoise',i_Vector=uv,i_Scale=7.); mk=rampa(N,ms,[(.46,g3(0)),(.54,g3(.8))])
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
metal('cobre',(.20,.028,.010),(.52,.105,.030),30.,(.3,.5),.75); metal('ouro',(.55,.20,.045),(.95,.46,.12),40.,(.22,.4),.85)
metal('rubro',(.13,.007,.006),(.34,.022,.012),26.,(.28,.5),.55); couro('couro',(.055,.012,.008),(.15,.032,.018),260.); couro('madeira',(.045,.014,.009),(.17,.05,.025),60.)
def pano(m,c0,c1):
    nt,L,b,uv,N=G(m); n1=N('TexNoise',i_Vector=uv,i_Scale=12.,i_Detail=6.); w1=N('TexWave',i_Vector=uv,i_Scale=130.); fim(L,N,b,rampa(N,n1,[(.3,c0),(.7,c1)]),.75,0,N('Math',operation='ADD',i_0=N('Math',operation='MULTIPLY',i_0=w1,i_1=.2),i_1=n1),.5,.006)
pano('pano',(.17,.010,.008),(.36,.026,.014)); pano('vinho',(.045,.006,.006),(.11,.014,.012))
nt,L,b,uv,N=G('preto'); fim(L,N,b,rampa(N,N('TexNoise',i_Scale=30.),[(0,(.004,.002,.002)),(1,(.010,.005,.004))]),.95,0,None,0,0)
nt,L,b,uv,N=G('brasa'); mp=N('Mapping',i_Vector=uv,i_Scale=(160.,14.,1.)); fim(L,N,b,rampa(N,N('TexNoise',i_Vector=mp,i_Scale=1.,i_Detail=3.),[(.30,(.95,.20,.02)),(.5,(1,.42,.05)),(.72,(1,.72,.18))]),.35,.5,None,0,0,.03,.4); emi('brasa',.45)
nt,L,b,uv,N=G('olho'); mp=N('Mapping',i_Vector=uv,i_Scale=(60.,20.,1.)); fim(L,N,b,rampa(N,N('TexNoise',i_Vector=mp,i_Scale=1.),[(.35,(1,.45,.06)),(.6,(1,.85,.40))]),.4,0,None,0,0,.01,1); emi('olho',1.)
