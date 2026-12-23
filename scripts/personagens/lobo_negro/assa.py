from mat import *
from PIL import Image
import sys
import faulthandler; faulthandler.enable()
RES=2048
col=bpy.context.scene.collection
def limpa(o,dist):
    b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b,verts=b.verts,dist=dist); b.to_mesh(o.data); b.free()
def reduz(o,r):
    md=o.modifiers.new('d','DECIMATE'); md.ratio=r
    while o.modifiers.find('d')>0: bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_move_up(modifier='d')
    bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier='d')
D={n:o for n,o,l in PECAS}
limpa(D['botas'],.006); reduz(D['luva'],.62); reduz(D['pescoco'],.3); reduz(D['botas'],.6); reduz(D['dentes'],.5)
# ---------- arco dragão (mesmo encaixe do Arco.glb: grip na origem, corda em -X, comprimento 1)
zz=[0,.05,.09,.13,.17,.22,.27,.32,.37,.42,.46,.49,.515,.53]; xx=[0,.012,.032,.056,.066,.052,.022,-.014,-.052,-.086,-.104,-.102,-.082,-.056]; ra=[.013,.013,.020,.030,.029,.020,.016,.0145,.013,.0115,.010,.0085,.006,.002]
ARC=[]
def arco_p(*a,**k): o=tubo(*a,**k); PECAS.pop(); ARC.append(o); return o
for s in(1,-1):
    P=[(x,0,z*s*.95) for x,z in zip(xx,zz)]; arco_p('limbo',P,ra,'metal','x',seg=10,achat=(.62,1.0),up=(0,1,0)) 
    for z,l,dx,dz,r in((.085,.075,.9,.5,.010),(.115,.10,.75,.75,.012),(.15,.115,.55,1.0,.012),(.185,.10,.4,1.1,.010),(.23,.075,.5,1.0,.008),(.30,.05,.6,.9,.006),(.12,.06,-.7,.8,.009),(.17,.055,-.6,.9,.008),(.40,.035,.7,.8,.005)):
        for y in((-1,1) if z<.2 else (0,)):
            p=np.array((np.interp(z,zz,xx),y*.009,z*s*.95)); d=np.array((dx,y*.22,dz*s)); d/=np.linalg.norm(d); c=np.array((dx*.35,0,s*.9))
            arco_p('espinho',[p,p+d*l*.35,p+d*l*.7+c*l*.08,p+d*l+c*l*.25],[r,r*.75,r*.42,.0008],'borda','x',seg=6,achat=(.6,1),up=(0,1,0))
arco_p('punhoarco',[(x,0,z) for x,z in((.010,-.048),(.001,-.02),(.001,.02),(.010,.048))],.0165,'couro','x',seg=10,up=(0,1,0),achat=(.8,1))
ts=.46*.95; cr=arco_p('corda',[(-.108,0,-ts),(-.112,0,-ts*.5),(-.113,0,0),(-.112,0,ts*.5),(-.108,0,ts)],.0022,'osso','x',seg=4,up=(0,1,0))
def une(objs,nome):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]
    if len(objs)>1: bpy.ops.object.join()
    objs[0].name=nome; return objs[0]
# ---------- UV do atlas
FORA={'tiras','cab_pelo','olhos'}; BASE=[(n,o,l) for n,o,l in PECAS if n not in FORA and l!='R']
ESCU={'cabeca':2.3,'dentes':1.6,'tunica':.45,'calca':.6,'botas':.6,'luva':.9,'pescoco':.45,'manto':.25,'pelame':.25,'juba':.25,'costas':.35,'saiatras':.45,'peitoral':1.35,'broche':1.8,'fecho':1.8,'fivela':1.2,'alj_dentro':.3}
def caixa_uv(me):
    # projeta por eixo dominante (suavizado pelos vizinhos), em metros; ilhas = faces vizinhas no mesmo eixo
    F=[tuple(p.vertices) for p in me.polygons]; Nf=np.array([p.normal for p in me.polygons]); P=np.array([x.co for x in me.vertices]); av={}
    key={}; 
    for i,p in enumerate(P): key.setdefault(tuple(np.round(p,4)),len(key))
    vk=[key[tuple(np.round(p,4))] for p in P]
    for i,f in enumerate(F):
        for q in f: av.setdefault(vk[q],[]).append(i)
    S=Nf.copy()
    for _ in range(4):
        T=S.copy()
        for i,f in enumerate(F):
            for q in f:
                for j in av[vk[q]]: T[i]+=S[j]*.3
        S=T/(np.linalg.norm(T,axis=1,keepdims=True)+1e-9)
    ax=np.abs(S).argmax(1)*2+(np.take_along_axis(S,np.abs(S).argmax(1)[:,None],1)[:,0]>0)
    co=np.zeros((len(me.loops),2))
    for i,p in enumerate(me.polygons):
        k=ax[i]//2; e=[(1,2),(0,2),(0,1)][k]; sg=1 if (ax[i]%2)^(k==1) else -1
        for li,q in zip(p.loop_indices,p.vertices): co[li]=(P[q][e[0]]*sg+ax[i]*3.0,P[q][e[1]])   # ilhas de eixos diferentes ficam longe
    return co
def atlas(o,n):
    me=o.data; a=me.uv_layers.new(name='ATLAS'); me.uv_layers.active=a
    if n in('cabeca','dentes','tunica','calca','botas','luva','pescoco','manto','pelame','juba','costas','saiatras'):
        co=caixa_uv(me)
        if n not in('cabeca','dentes'): # UV métrica para os materiais
            me.uv_layers['UV'].data.foreach_set('uv',co.ravel())
    else: co=np.zeros(len(me.loops)*2); me.uv_layers['UV'].data.foreach_get('uv',co); co=co.reshape(-1,2)
    me.uv_layers['ATLAS'].data.foreach_set('uv',(co*ESCU.get(n,1.0)).ravel())
for n,o,l in BASE: atlas(o,n)
for o in ARC: atlas(o,'arco')
def junta_grupo(nome,L):
    for o in L:
        o['g']=nome
    return une(L,nome)
C=junta_grupo('centro',[o for n,o,l in BASE if l=='C']); E=junta_grupo('esq',[o for n,o,l in BASE if l=='L']); A=junta_grupo('arco',ARC)
bpy.ops.object.select_all(action='DESELECT')
for o in(C,E,A): o.select_set(True); o.data.uv_layers.active=o.data.uv_layers['ATLAS']
bpy.context.view_layer.objects.active=C; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True,margin_method='FRACTION',margin=.0022,shape_method='CONCAVE'); bpy.ops.object.mode_set(mode='OBJECT')
ARMO.data.pose_position='REST'
sc=cena(64,64,8); sc.cycles.use_denoising=False; sc.render.bake.margin=6; sc.render.bake.use_clear=False
for n,o,l in PECAS:
    if n in FORA or l=='R':
        try: o.hide_render=True
        except ReferenceError: pass
imgs={}
def assa(nome,tipo,cor):
    im=bpy.data.images.new(nome,RES,RES,float_buffer=False); im.colorspace_settings.name='sRGB' if cor else 'Non-Color'; imgs[nome]=im
    ms={s.material for o in(C,E,A) for s in o.material_slots if s.material}
    vol=[]
    for m in ms:
        nt=m.node_tree; t=nt.nodes.new('ShaderNodeTexImage'); t.image=im; nt.nodes.active=t; vol.append((nt,t))
        if tipo!='NORMAL':
            b=[x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'][0]; out=[x for x in nt.nodes if x.type=='OUTPUT_MATERIAL'][0]; em=nt.nodes.new('ShaderNodeEmission'); i=b.inputs[tipo]
            if i.is_linked: nt.links.new(i.links[0].from_socket,em.inputs[0])
            else: v_=i.default_value; em.inputs[0].default_value=tuple(v_) if hasattr(v_,'__len__') else (v_,v_,v_,1)
            nt.links.new(em.outputs[0],out.inputs[0]); vol.append((nt,em,b,out))
    for o in(C,E,A):
        for q in(C,E,A): q.hide_render=(q is A)!=(o is A)
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
        t0=time.time(); bpy.ops.object.bake(type='NORMAL' if tipo=='NORMAL' else 'EMIT',margin=6,use_clear=False); print('assa',nome,o.name,round(time.time()-t0,1),flush=True)
    for x in vol:
        if len(x)==4: x[0].links.new(x[2].outputs[0],x[3].inputs[0])
        x[0].nodes.remove(x[1])
    im.filepath_raw=os.path.abspath(nome+'.png'); im.file_format='PNG'; im.save()
assa('t_cor','Base Color',True); assa('t_rug','Roughness',False); assa('t_met','Metallic',False); assa('t_nor','NORMAL',False)
r=np.array(Image.open('t_rug.png').convert('L'));m=np.array(Image.open('t_met.png').convert('L')); Image.fromarray(np.dstack([np.full_like(r,255),r,m])).save('t_orm.png')
for q_ in('t_cor','t_orm','t_nor'): Image.open(q_+'.png').convert('RGB').save(q_+'.jpg',quality=91,subsampling=0)
# ---------- pelo: junta a textura do pelo da cabeça à direita das mechas
im=TX['cab_pelo'][0]; im.filepath_raw=os.path.abspath('fella.png'); im.file_format='PNG'; im.save(); F=Image.open('fella.png').convert('RGBA').resize((1024,1024),Image.LANCZOS); f=np.array(F).astype(float)/255; lin=f[...,:3]**2.2; lin=lin**1.25*np.array([.075,.077,.09]); f[...,:3]=np.clip(lin,0,1)**(1/2.2)
J_=Image.new('RGBA',(2048,1024)); J_.paste(Image.open('pelo.png'),(0,0)); J_.paste(Image.fromarray((f*255).astype('uint8'),'RGBA'),(1024,0)); J_.save('t_pelo.png')
for n,k in(('tiras',0),('cab_pelo',.5)):
    d=D[n].data.uv_layers['UV'].data
    for x in d: u,v_=x.uv; x.uv=((u%1.0 if n=='cab_pelo' else u)*.5+k,v_)
# ---------- materiais finais
def mfin(nome,cor,orm=None,nor=None,alfa=False):
    x=bpy.data.materials.new(nome); x.use_nodes=True; nt=x.node_tree; b=nt.nodes['Principled BSDF']; L=nt.links
    def T(f,ns): t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.abspath(f)); t.image.colorspace_settings.name='Non-Color' if ns else 'sRGB'; return t
    t=T(cor,False); L.new(t.outputs[0],b.inputs['Base Color'])
    if alfa: g=nt.nodes.new('ShaderNodeMath'); g.operation='GREATER_THAN'; g.inputs[1].default_value=.5; L.new(t.outputs[1],g.inputs[0]); L.new(g.outputs[0],b.inputs['Alpha']); b.inputs['Roughness'].default_value=.72; b.inputs['Specular IOR Level'].default_value=.25; x.use_backface_culling=False
    else: x.use_backface_culling=True
    if orm: s=nt.nodes.new('ShaderNodeSeparateColor'); L.new(T(orm,True).outputs[0],s.inputs[0]); L.new(s.outputs[1],b.inputs['Roughness']); L.new(s.outputs[2],b.inputs['Metallic'])
    if nor: n_=nt.nodes.new('ShaderNodeNormalMap'); L.new(T(nor,True).outputs[0],n_.inputs[1]); L.new(n_.outputs[0],b.inputs['Normal'])
    return x
MF=mfin('lobo_armadura','t_cor.jpg','t_orm.jpg','t_nor.jpg'); MP=mfin('lobo_pelo_f','t_pelo.png',alfa=True)
for n,o,l in list(PECAS):
    if l=='R': bpy.data.objects.remove(o)
Dr=E.copy(); Dr.data=E.data.copy(); col.objects.link(Dr)
for x in Dr.data.vertices: x.co.x*=-1
Dr.data.flip_normals()
for g in Dr.vertex_groups: g.name='#'+troca(g.name)
for g in Dr.vertex_groups: g.name=g.name[1:]
for o in(C,E,Dr,A):
    o.hide_render=False; me=o.data; me.uv_layers.active=me.uv_layers['ATLAS']; me.uv_layers.remove(me.uv_layers['UV']); me.uv_layers[0].name='UV'; me.materials.clear(); me.materials.append(MF); me.polygons.foreach_set('material_index',[0]*len(me.polygons))
CORPO=une([C,E,Dr],'Lobo_Corpo'); PELO=[D['tiras'],D['cab_pelo']]
for o in PELO: o.hide_render=False; o.data.materials.clear(); o.data.materials.append(MP)
PELO=une(PELO,'Lobo_Pelo'); OL=D['olhos']; OL.name='Lobo_Olhos'; OL.hide_render=False
A.name='Arco_Lobo'
# corda puxada: shape key
A.shape_key_add(name='Basis'); 
for g in list(A.vertex_groups): A.vertex_groups.remove(g)
for md in list(A.modifiers): A.modifiers.remove(md)
k=A.shape_key_add(name='puxar')
for i,x in enumerate(A.data.vertices):
    c=x.co
    if abs(c.y)<.004 and abs(c.x+.111)<.007 and abs(c.z)<ts*1.01 : f_=1-abs(c.z)/ts; k.data[i].co.x=c.x-.52*f_-.03*(1-f_)
    else: q=min(1,abs(c.z)/.5); k.data[i].co.x=c.x-.045*q**2; k.data[i].co.z=c.z*(1-.05*q)
ARMO.data.pose_position='POSE'
for o in list(bpy.data.objects):
    if o not in(ARMO,CORPO,PELO,OL,A): bpy.data.objects.remove(o)
for o in(CORPO,PELO,OL,A): print(o.name,sum(len(p.vertices)-2 for p in o.data.polygons),'tri')
bpy.ops.outliner.orphans_purge(do_recursive=True); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('lobo.blend'))
